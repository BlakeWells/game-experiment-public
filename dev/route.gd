extends "res://dev/flats.gd"
## Development only: plays the first way through the building with real keys, from the bed on, with the mimic
## living as usual. After `--`: the folder for pictures, then 1 for the lockpicks, the gate, 2502 and its
## cameras, or 2 for the stairs down to floor 24 and back.
var began := 0


func _ready() -> void:
	began = Time.get_ticks_msec()
	seed(4)
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await wait(0.8)
	var part := OS.get_cmdline_user_args().slice(1)
	await go("ToHallway", "hallway")
	if part.is_empty() or "1" in part:
		await _left()
	if "2" in part:
		await _right()
	print("the mimic is in %s, %s, body %s" % [Building.short(game.mimic.place), Mimic.State.keys()[game.mimic.state], game.needs.levels])
	print("WRONG in total: ", bad)
	get_tree().quit()


func done(what: String, ok: bool) -> void:
	check("%5.1f s  %s (%s, %.0f)%s" % [(Time.get_ticks_msec() - began) / 1000.0, what, Building.short(game.level.scene_file_path), game.survivor.world_x, "" if ok else "  thought: " + game.thought.text], ok)


func thing(named: String) -> Interactable:
	return game.level.get_node(named) as Interactable


## Walks until `near` away from `x`, and says where it got stuck if it did.
func walk(x: float, near := 14.0) -> bool:
	await until(is_ready, 6.0)
	var s := game.survivor
	var place := game.level
	var still := 0.0
	var last := s.world_x
	var side := signf(x - s.world_x)
	var k := KEY_D if side > 0.0 else KEY_A
	await key(k, true)
	while game.level == place and (x - s.world_x) * side > near and still < 1.5:
		var delta := get_process_delta_time()
		await get_tree().process_frame
		if still > 0.3 and not Input.is_physical_key_pressed(k): # let go when another window took the focus
			await key(k, true)
		still = still + delta if absf(s.world_x - last) < 0.01 else 0.0
		last = s.world_x
	await key(k, false)
	if still >= 1.5: # what holds it up
		print("   state %s, speed %.1f, key held %s, ready %s, wiping %s, mimic %s %s at %.0f, focus %s" % [Survivor.State.keys()[s.state], s.velocity, Input.is_physical_key_pressed(k), is_ready(), game.wiping.on if "on" in game.wiping else "?", Mimic.State.keys()[game.mimic.state], Building.short(game.mimic.place), game.mimic.x, get_window().has_focus()])
		done("stuck on the way to %.0f" % x, false)
	await until(func() -> bool: return absf(s.velocity) < 1.0, 2.0)
	return still < 1.5


## Walks to a thing and chooses it, with X if something else is nearer.
func reach_for(named: String) -> bool:
	var it := thing(named)
	var x := game.survivor.world_x
	await walk(x + signf(it.global_position.x - x) * it.distance_from(x), it.reach * (0.9 if it is SideDoor else 0.6))
	await until(is_ready)
	if it.distance_from(game.survivor.world_x) > it.reach: # walked past something small
		await walk(it.global_position.x, 34.0)
	for i in 8:
		if game._selected() == it:
			return true
		await press(KEY_X)
		await wait(0.1)
	done("%s cannot be chosen, but %s, while %s%s" % [named, game._selected(), Survivor.State.keys()[game.survivor.state], ", looking" if game._looking else ""], false)
	return false


## The first thing here that holds an item.
func holder(id: String) -> String:
	for node in game.level.get_children():
		if node is Stash and node.reach > 0.0 and node.items.any(func(item: Item) -> bool: return item != null and _is(item, id)):
			return node.name
	return ""


## Cards as "keycard:apt_2506".
func _is(item: Item, id: String) -> bool:
	return id == (item.id + ":" + item.room if item.room else item.id)


func use(named: String) -> bool:
	if not await reach_for(named):
		return false
	await press(KEY_E)
	return true


func go(door: String, to: String) -> bool:
	await use(door)
	var there := await until(func() -> bool: return Building.short(game.level.scene_file_path) == to and not game._travelling, 5.0)
	await wait(0.3)
	done("%s leads to %s" % [door, to], there)
	await picture("route_" + to)
	return there


## Up or down the steps, and out of the picture at their end.
func over_stairs(key: Key, to: String) -> void:
	await walk(-40.0 if key == KEY_A else 960.0)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == to)
	await wait(0.6)
	done("the stairs lead to %s" % to, Building.short(game.level.scene_file_path) == to)


func open_lock(named: String) -> void:
	var front := thing(named) as LockedDoor
	if front and front.is_front(): # these take a card
		var room := Building.short(front.leads_to)
		game.inventory.pockets[3] = Item.new("keycard:" + room)
		await use(named)
		await wait(0.3)
		done("%s takes its card" % named, not front.locked)
		return
	for i in 3:
		await use(named)
		if await until(func() -> bool: return panel() != null, 1.0):
			break
	if panel() == null:
		done("%s shows no lock" % named, false)
		return
	await wait(0.3)
	await picture("route_lock_" + named)
	var many: int = panel()._lock.sets_at.size()
	for i in 3:
		if panel():
			await pick_pins(many)
	await until(func() -> bool: return panel() == null, 2.0)
	done("%s: %d pins picked" % [named, many], panel() == null and not thing(named).get("locked"))


## The wire is only a few odd pixels until somebody looks closely, with the right mouse button.
func _spot_wire() -> void:
	var wire := thing("Tripwire") as Tripwire
	await walk(wire.position.x - 40.0, 6.0) # it overshoots when pictures are slow
	var e := InputEventMouseMotion.new()
	e.position = game.screen.to_screen(wire.position + Vector2(0, 14))
	Input.parse_input_event(e)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_RIGHT
		b.button_mask = MOUSE_BUTTON_MASK_RIGHT if down else 0
		b.position = e.position
		b.pressed = down
		Input.parse_input_event(b)
		if down:
			await until(func() -> bool: return wire.noticed, 4.0)
	done("a close look finds the wire", wire.noticed)
	await wait(0.6)
	await use("Tripwire")
	await wait(0.2)
	done("the wire is down, quietly", wire.spent and not wire._down.visible)


func _left() -> void:
	await _spot_wire()
	await go("To2504", "apt_2504")
	var bench := holder("lockpick")
	await use(bench)
	await wait(0.6)
	await picture("route_stash")
	var box := game.bag_screen.searched()
	for i in 80:
		if box == null or game.bag_screen.is_known():
			break
		await wait(0.05)
	if box:
		game.bag_screen._press("Take all")
	await wait(0.3)
	done("lockpicks taken", game.inventory.has("lockpick"))
	if game.bag_screen.visible:
		await press(KEY_ESCAPE)
	await wait(0.4)
	await go("ToHallway", "hallway")
	await open_lock("Gate")
	if not (thing("Gate") as Gate).is_open:
		await use("Gate")
		await wait(0.6)
	done("the gate is open", not (thing("Gate") as Gate).is_blocking())
	await picture("route_gate")
	await walk(-40.0)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == "hall_25_west")
	await wait(0.6)
	done("round the corner", Building.short(game.level.scene_file_path) == "hall_25_west")
	await picture("route_west")
	await open_lock("To2502")
	await go("To2502", "apt_2502")
	await use("Laptop1")
	await wait(1.0)
	var page := game.computer._shown as LaptopScreen
	done("the laptop opens", page != null and page.unlocked)
	await picture("route_laptop")
	if page == null:
		return
	await click(screen_point(page, Programs.title_of("cctv_26")))
	for i in 6:
		await wait(0.7)
		await picture("route_cam%d" % i)
		await click(screen_point(page, ">"))
	done("the cameras run", page.feed != null)
	await press(KEY_ESCAPE)
	await wait(0.5)
	done("and it closes", not game.computer.visible)
	for i in 4:
		var door := "InnerDoor%d" % (i + 1)
		if i == 3:
			await open_lock(door)
		if (thing(door) as SideDoor).is_blocking():
			await use(door)
			await wait(0.5)
	done("all rooms of 2502 are open", not (thing("InnerDoor4") as SideDoor).is_blocking())


func screen_point(page: LaptopScreen, button: String) -> Vector2:
	var box: Rect2 = page.buttons()[button]
	var picture_box: Control = game.computer._picture
	return picture_box.position + box.get_center() * (picture_box.size.x / DesktopScreen.SIZE.x)


func _right() -> void:
	await _spot_wire()
	(thing("Gate") as Gate).locked = false
	await use("Gate")
	await wait(0.6)
	await walk(-40.0)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == "hall_25_west")
	await wait(0.6)
	await go("ToStairs", "stairs_25")
	await over_stairs(KEY_D, "stairs_24")
	await go("ToHallway", "hall_24_west")
	await wait(1.0)
	await picture("route_24")
	await go("ToStairs", "stairs_24")
	await over_stairs(KEY_A, "stairs_25")
	await go("ToHallway", "hall_25_west")
