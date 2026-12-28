extends Node
## Development only: plays locked doors, the gate, the junction box and the generator with real key events.
## After `--`: the folder for pictures, and 1 for doors only or 2 for the rest only.
var game: Game
var bad := 0
var heard := []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(what: Callable, seconds := 4.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func press(k: Key) -> void:
	await key(k, true)
	await key(k, false)


func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func is_ready() -> bool:
	return game.survivor.is_free()


func panel() -> Lockpick:
	for node in game.get_children():
		if node is Lockpick and not node.is_queued_for_deletion():
			return node
	return null


## Everything else in the hallway is out of reach, so only the thing under test answers the keys.
func add(node: Node2D, at: Vector2) -> void:
	node.position = at
	game.level.add_child(node)


func stand(x: float) -> void:
	await until(is_ready)
	game.survivor.place(x)
	game.survivor.space = game.level.space_around(x)
	await wait(0.15)


## Lifts the pin with W, slowly near its place, like a careful player.
func pick_pins(many: int) -> bool:
	var pick := panel()
	var goal := pick._lock.pins_set + many
	var down := false
	var end := Time.get_ticks_msec() + 14000
	while is_instance_valid(pick) and pick._lock.pins_set < goal and Time.get_ticks_msec() < end:
		var up: bool = not pick._dropped and pick._began and pick.tip() < pick._lock.sets_at[pick._lock.pins_set] - maxf(0.01, Lockpick.BY_KEYS * get_process_delta_time() * 0.9)
		if up != down:
			down = up
			await key(KEY_W, down)
		await get_tree().process_frame
	await key(KEY_W, false)
	return not is_instance_valid(pick) or pick._lock.pins_set >= goal


## Up in one go with the mouse, far past any height that sets.
func shove() -> void:
	var up := InputEventMouseMotion.new()
	up.relative = Vector2(0, -2000)
	Input.parse_input_event(up)
	await wait(0.1)


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game._show(Mimic.HALLWAY)
	game.level.set_power(true)
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		if game.level.is_ancestor_of(thing):
			thing.reach = 0.0
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	if not "2" in OS.get_cmdline_user_args():
		await _door()
		await _kicks()
	if not "1" in OS.get_cmdline_user_args():
		await _gate()
		await _box()
		await _generator()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _new_door(x: float, sturdy: int) -> LockedDoor:
	var leaf := Sprite2D.new()
	leaf.texture = load("res://art/door.png")
	leaf.centered = false
	leaf.visibility_layer = PixelRenderer.ART
	add(leaf, Vector2(x - 29, 143))
	var door := LockedDoor.new()
	door.pins = 2
	door.sturdy = sturdy
	door.leads_to = Building.place("hall_25_west") # front doors take cards instead
	add(door, Vector2(x, 232))
	door.leaf = door.get_path_to(leaf)
	return door


func _door() -> void:
	var s := game.survivor
	var door := _new_door(1060.0, 4)
	await stand(1060.0)
	check("locked, no pick: it can be tried and kicked", door.prompt() == "Try the door" and door.second_prompt() == "Kick")
	await press(KEY_E)
	await wait(0.2)
	check("it says so, and gives a hint once", "thin" in game.thought.text)
	await press(KEY_E)
	await wait(0.2)
	check("only once", game.thought.text == "Locked." and game.level.scene_file_path == Mimic.HALLWAY)
	var pick := Item.new("lockpick")
	game.inventory.in_bag()[0] = pick
	check("a pick in the bag is enough", door.prompt() == "Pick the lock")
	await press(KEY_E)
	check("E begins", panel() != null)
	await until(func() -> bool: return s._clip == "drink" and s.world_x != 1060.0 and panel()._began)
	await wait(0.4)
	check("beside the lock, towards it (%.0f)" % (door.lock.spot.x - s.world_x), absf(absf(door.lock.spot.x - s.world_x) - Lockpick.ARM) < 1.5 and signf(door.lock.spot.x - s.world_x) == s.facing)
	check("the first time there is one line about how", "warm" in game.thought.text)
	await picture("lock_begin")
	heard.clear()
	await key(KEY_W, true)
	await until(func() -> bool: return panel().tip() > door.lock.sets_at[0] - 0.05)
	await key(KEY_W, false)
	await picture("lock_warm")
	check("the first pin sets, quietly", await pick_pins(1) and heard == [Lockpick.CLICK])
	heard.clear()
	await shove()
	check("pushed too far it snaps back, louder, and bends the pick", pick.bent == 1 and heard == [Lockpick.SNAP] and door.lock.pins_set == 1)
	await wait(0.1)
	check("the clock and the room go on meanwhile", not get_tree().paused)
	await key(KEY_D, true)
	await until(func() -> bool: return panel() == null)
	await key(KEY_D, false)
	check("walking off stops it, what is set stays set", panel() == null and door.lock.pins_set == 1)
	await stand(1060.0)
	await press(KEY_E)
	await until(func() -> bool: return panel() and panel()._began)
	await press(KEY_ESCAPE)
	await wait(0.1)
	check("so does Esc", panel() == null and door.locked)
	await until(is_ready)
	await press(KEY_E)
	await until(func() -> bool: return panel() and panel()._began)
	var calm := panel().unsteady()
	game.needs.levels.sanity = 0.05
	var shaky := panel().unsteady()
	game.needs.levels.sanity = 0.8
	check("a bad state of mind makes the hand shake (%.3f, %.3f)" % [calm, shaky], calm < 0.005 and shaky > 0.03)
	check("the second pin opens it", await pick_pins(1) and not door.locked)
	check("then it is an ordinary door (%s)" % door.second_prompt(), door.prompt() == door.where and door.second_prompt() in ["", "Lock the door", "Unlock the door"])
	await until(is_ready)
	game._show(Mimic.APARTMENT)
	await wait(0.2)
	game._show(Mimic.HALLWAY)
	await wait(0.2)
	check("and still is after being away", is_instance_valid(door) and door.is_inside_tree() and not door.locked)
	check("the first pick stays in the lock it opened", not game.inventory.has("lockpick"))
	pick = Item.new("lockpick")
	game.inventory.in_bag()[0] = pick
	var other := _new_door(1060.0, 4)
	door.queue_free()
	await stand(1060.0)
	await press(KEY_E)
	await until(func() -> bool: return panel() and panel()._began)
	for i in 3:
		await shove()
		await key(KEY_S, true)
		await until(func() -> bool: return panel() == null or panel().height == 0.0)
		await key(KEY_S, false)
	check("three mistakes break the pick", pick.bent == 3 and not game.inventory.has("lockpick") and panel() == null)
	other.queue_free()
	await until(is_ready)


func _kicks() -> void:
	var s := game.survivor
	game.needs.levels.rest = 1.0
	var door := _new_door(1060.0, 3)
	for tired in [false, true]:
		if tired:
			door.queue_free()
			door = _new_door(1060.0, 3)
			game.needs.levels.rest = 0.1
		heard.clear()
		var shook := 0.0
		var kicks := 0
		while door.locked and kicks < 9:
			await stand(1040.0)
			await press(KEY_R)
			kicks += 1
			await until(func() -> bool: return heard.size() == kicks, 1.5)
			for i in 12:
				await get_tree().process_frame
				shook = maxf(shook, absf((door.get_node(door.leaf) as Sprite2D).offset.x))
			if kicks == 2 and not tired:
				await picture("lock_kick")
		check("%s: open after %d kicks, each heard by all" % ["tired" if tired else "rested", kicks], kicks == (6 if tired else 3) and heard.size() == kicks and heard.min() == 1.0 and door.broken)
		check("the door shakes a little", shook > 0.0 and shook <= 2.0)
	game.needs.levels.rest = 0.8
	door.queue_free()
	await until(is_ready)


func _gate() -> void:
	var s := game.survivor
	var gate := Gate.new()
	add(gate, Vector2(1100, 0))
	var walls := game.level.space_around(1000.0)
	check("a locked gate stops the survivor", walls.y < 1100.0)
	await stand(1060.0)
	s.facing = 1.0
	await wait(0.4)
	check("but not looks", game.sight.visible_at(1300.0) == 1.0)
	await picture("gate_closed")
	heard.clear()
	await press(KEY_R)
	await until(func() -> bool: return heard.size() > 0, 1.5)
	check("a kick only makes noise", heard == [1.0] and gate.locked and gate.second_prompt() == "Kick")
	game.inventory.pockets[0] = Item.new("lockpick")
	await stand(1060.0)
	await press(KEY_E)
	await until(func() -> bool: return panel() and panel()._began)
	await wait(0.4)
	await picture("gate_pick")
	check("the pick opens it", await pick_pins(2) and not gate.locked)
	await until(is_ready)
	await press(KEY_E)
	check("E swings it open", await until(func() -> bool: return gate.amount == 1.0) and game.level.space_around(1000.0).y > 1150.0)
	await picture("gate_open")
	await press(KEY_E)
	check("and closed again", await until(func() -> bool: return gate.amount == 0.0))
	var far := Gate.new()
	add(far, Vector2(1300, 0))
	far.break_open()
	check("something strong can force one", not far.locked and far.is_open)
	far.queue_free()
	gate.queue_free()
	game.inventory.pockets.fill(null)
	await get_tree().process_frame


func _box() -> void:
	var told := []
	var box := JunctionBox.new()
	box.plug = true
	box.changed.connect(func(on: bool) -> void: told.append(on))
	add(box, Vector2(1060, 215))
	await stand(1060.0)
	await press(KEY_E)
	check("E switches it off", not box.plug and told == [false])
	await press(KEY_E)
	check("and on again", box.plug and told == [false, true])
	await stand(1000.0)
	game.survivor.facing = 1.0
	await wait(0.6)
	await picture("box_plug")
	heard.clear()
	box.knock_out(game)
	await wait(0.12)
	await picture("box_struck")
	check("struck: loud, and it is broken", box.broken and not box.plug and heard == [JunctionBox.STRUCK] and told[-1] == false)
	box.knock_out(game)
	check("only once", told.size() == 3)
	await stand(1060.0)
	await press(KEY_E)
	await wait(0.2)
	check("without scrap or tools it says so", "electrical scrap" in game.thought.text and not box.plug)
	box.queue_free()
	await get_tree().process_frame


func _generator() -> void:
	var told := []
	var engine := Generator.new()
	engine.running_changed.connect(func(on: bool) -> void: told.append(on))
	add(engine, Vector2(1090, 292))
	await stand(1060.0)
	await press(KEY_E)
	await wait(0.2)
	check("generator: the plug is missing", "missing" in game.thought.text and not engine.has_plug)
	game.inventory.in_bag()[0] = Item.new("spark_plug")
	await press(KEY_E)
	check("it goes in and is used up", engine.has_plug and not game.inventory.has("spark_plug"))
	await key(KEY_E, true)
	await wait(0.3)
	await key(KEY_E, false)
	await until(is_ready)
	check("letting go too early does nothing", engine._pulled == 0 and not engine.running)
	heard.clear()
	for i in Generator.PULLS:
		await until(is_ready)
		await key(KEY_E, true)
		await wait(Generator.PULL_TAKES + 0.15)
		if i == 1:
			await picture("generator")
		await key(KEY_E, false)
	check("three long pulls start it", engine.running and told == [true] and heard.count(Generator.PULL_NOISE) == 3)
	heard.clear()
	await wait(3.3)
	check("it can be heard all the time (%d in 3.3 s)" % heard.size(), heard.size() in [2, 3] and heard.min() == Generator.HUMS)
	game._show(Mimic.APARTMENT)
	heard.clear()
	await wait(1.8)
	check("from another place it makes no rings here", heard.is_empty() and is_instance_valid(engine._hum))
	game._show(Mimic.HALLWAY)
	await stand(1060.0)
	await press(KEY_E)
	heard.clear()
	await wait(1.8)
	check("a second E switches it off", not engine.running and told == [true, false] and not Generator.HUMS in heard)
