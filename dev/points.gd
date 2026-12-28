extends "res://dev/looks.gd"
## Development only: whatever the mouse touches is picked, small things before large ones, and the wheel goes through
## everything there. After `--`: a folder for pictures.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	for floor_number in game.building.live:
		game.building.live[floor_number] = true
	for hall in game.building.plugs:
		game.building.plugs[hall] = true
	await _bench()
	await _kitchen()
	await _sinks()
	await _me()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.level.set_power(true)
	for light in game.level.find_children("*", "PixelLight", true, false):
		light.switched_on = true
	game.survivor.place(x)
	await wait(0.3)


func wheel(down := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.05)


func click_there() -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = game._mouse
		Input.parse_input_event(e)
		await wait(0.05)


func words() -> Array:
	return game.pointing.rows.map(func(one: Dictionary) -> String: return one.words)


func _bench() -> void:
	await go("apt_2504", 1070.0)
	var laptop: Laptop
	for node in game.level.get_children():
		if node is Laptop:
			laptop = node
	await point_at(laptop.global_position + laptop.mark_at, 0.4)
	print("      laptop: %s %s" % [game.pointing.title, words()])
	check("the mouse on a laptop picks the laptop, not the bench", game.pointing.thing == laptop and game.hovered == laptop)
	check("and what it stands on comes after it", game.pointing.rows.size() > 2 and game.pointing.rows[-1].of != game.pointing.title)
	await picture("point_label")
	await wheel()
	await wheel()
	check("the wheel scrolls", game.pointing.picked == 2 and game.label.visible and game.label.count == words().size())
	await picture("point_scrolled")
	await look_at(laptop.global_position + laptop.mark_at, 0.8)
	check("looking closely keeps it", game.attention.focused == laptop)
	await picture("point_card")
	right_mouse(false)
	await wait(0.3)
	for x: float in [980.0, 1140.0]:
		await look_at(Vector2(x, 262), 0.6)
		print("      at %d: %s %s" % [x, game.pointing.title, words()])
		await picture("point_at_%d" % x)
		right_mouse(false)
		await wait(0.3)


func _kitchen() -> void:
	await go("office_apartment", 560.0)
	for node in game.level.get_children():
		if node is Interactable and not node is Fitting and node.grab.x > 0.0 and node.is_known() and node.prompt() != "" and absf(node.global_position.x - 560.0) < 84.0 and node.name != &"InFridge":
			await point_at(Pointing.grab_of(node).get_center(), 0.3)
			var is_there := game.pointing.rows.any(func(one: Dictionary) -> bool: return one.thing == node) or game.pointing.thing == node or node is Stash and words().any(func(line: String) -> bool: return line.contains(node.what))
			check("%s can be picked: %s %s" % [node.name, game.pointing.title, words()], is_there)
	var stash: Stash
	for node in game.level.get_children():
		if node is Stash and not node.on_floor and node.items.any(func(item: Item) -> bool: return item != null) and stash == null:
			stash = node
	game.survivor.place(stash.global_position.x)
	await point_at(stash.global_position + stash.mark_at, 0.4)
	print("      %s" % [words()])
	await click_there()
	await point_at(stash.global_position + stash.mark_at, 0.3)
	print("      %s" % [words()])
	var box := game.bag_screen.searched()
	check("a click opens it beside everything carried, with the search bar first", box == stash and not game.bag_screen.is_known())
	await picture("search_bar")
	await wait(2.4)
	check("then everything in it is seen", game.bag_screen.is_known())
	await picture("search_box")
	var many := stash.items.count(null)
	await click_on(stash.items.find_custom(func(item: Item) -> bool: return item != null), stash.items)
	check("a click takes a thing: %s" % game.bag_screen._message, stash.items.count(null) == many + 1)
	game.inventory.hands[1] = Item.new("can")
	await wait(0.1)
	await click_on(1, game.inventory.hands)
	await picture("search_put")
	check("something is put in", stash.items.any(func(item: Item) -> bool: return item != null and item.id == "can"))
	game.bag_screen._press("Take all")
	await wait(0.1)
	check("all of it can be taken at once", stash.items.count(null) == stash.items.size() and not game.bag_screen.visible)


func click_on(i: int, list: Array) -> void:
	for one: Array in game.bag_screen.spots():
		if is_same(one[0], list) and one[1] == i:
			for down: bool in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = game.bag_screen.on_screen((one[3] as Rect2).get_center())
				Input.parse_input_event(e)
				await wait(0.05)


func _me() -> void:
	await go("hall_24_south", 700.0)
	var inventory := game.inventory
	var body := game.body
	inventory.hands[0] = Item.new("open_beans")
	inventory.pockets = [Item.new("batteries"), Item.new("bandage"), Item.new("phone"), null]
	await _on_me()
	check("on oneself: inventory, medical, phone, nothing else", mine() == ["Open my inventory", "Medical", "Open my phone"])
	await _do("Open my inventory")
	check("the inventory opens", game.bag_screen.visible and game.bag_screen.page == null)
	game.bag_screen.close()
	await _do("Open my phone")
	check("the phone opens", game.bag_screen.visible and game.bag_screen.page is PhonePage)
	game.bag_screen.close()
	inventory.pockets[2] = null
	body.hurt("left_arm", "cut")
	await _on_me()
	check("no phone, no line for it; a scratch changes no order", mine() == ["Open my inventory", "Medical"])
	body.hurt("right_leg", "sprain")
	for kind: String in ["burn", "deep", "shot", "cut", "deep"]:
		body.hurt("left_leg", kind)
	await _on_me()
	check("badly hurt, medical comes first: %s" % game.pointing.rows.filter(func(one: Dictionary) -> bool: return one.of == "")[0].more, mine() == ["Medical", "Open my inventory"])
	await look_at(game.survivor.position + Vector2(0, -20), 0.6)
	await picture("point_me")
	right_mouse(false)
	await wait(0.2)
	await _do("Medical")
	var screen := game.body_screen
	check("medical opens at the worst limb, the worst wound first", screen.visible and screen.chosen == "left_leg" and (body.at("left_leg").filter(func(one: Body.Injury) -> bool: return one.name() == screen.rows()[1][2])[0] as Body.Injury).kind == "shot")
	await picture("medical_top")
	var offered := {}
	for i in 40:
		for row: Array in screen._rows_shown():
			if row[0] == "step":
				offered[[row[2], row[3]]] = true
		await wheel()
	await picture("medical_end")
	var all := {}
	for injury in body.at("left_leg"):
		for step in injury.steps():
			all[[injury, step]] = true
	check("with the wheel every step of every wound is reached (%d of %d)" % [offered.size(), all.size()], offered.size() == all.size())
	screen.chosen = "left_arm"
	await wait(0.4)
	await picture("medical_arm")
	for row: Array in screen._rows_shown():
		if row[0] == "step" and row[3] == "bandage":
			game._mouse = screen.on_screen((row[1] as Rect2).get_center())
			await click_there()
			break
	check("a click there starts the bandage", Handwork.current is WoundWork and (Handwork.current as WoundWork).injury.part == "left_arm" and (Handwork.current as WoundWork).step == "bandage")
	var rolls := inventory.count("bandage")
	Handwork.current.finish()
	await wait(1.5)
	check("and it is bandaged", "bandage" in body.at("left_arm")[0].done and inventory.count("bandage") == rolls - 1)
	body.injuries.clear()
	screen.chosen = ""
	game.traces.grime = 0.9
	await wait(0.3)
	await picture("medical_fine")
	screen.close()
	game.traces.grime = 0.0


## The lines about oneself, without what stands behind.
func mine() -> Array:
	return game.pointing.rows.filter(func(one: Dictionary) -> bool: return one.of == "").map(func(one: Dictionary) -> String: return one.words)


func _on_me() -> void:
	await point_at(game.survivor.position + Vector2(0, -20), 0.4)
	print("      %s %s" % [game.pointing.title, words()])


## Turns the wheel to a line about oneself and clicks.
func _do(what: String) -> void:
	await _on_me()
	for i in 6:
		if (game.pointing.row().words as String).begins_with(what):
			break
		await wheel()
	await click_there()
	await wait(0.4)


## Whatever part of a sink the mouse is on, drinking is offered, and first of all at the tap itself.
func _sinks() -> void:
	for room: String in ["office_apartment", "apt_2504", "apt_2502", "apt_2603"]:
		for called: String in ["SinkTap", "KitchenTap", "Tap1", "Tap2"]:
			var tap := game.place_called(Building.place(room)).get_node_or_null(called) as Faucet
			if tap == null:
				continue
			await go(room, tap.position.x + 30.0)
			for off: Vector2 in [Vector2.ZERO, Vector2(0, 14), Vector2(-6, 20)]:
				await point_at(tap.global_position + off, 0.3)
				check("%s %s %s: %s %s" % [room, called, off, game.pointing.title, words()], words().any(func(line: String) -> bool: return line.begins_with("Drink")))
	await go("office_apartment", 100.0)
	var tap := game.level.get_node("SinkTap") as Faucet
	game.needs.levels.water = 0.3
	await point_at(tap.global_position + Vector2(0, 10), 0.4)
	for i in 20:
		if (game.pointing.row().words as String).begins_with("Drink"):
			break
		await wheel()
	await picture("point_sink")
	await click_there()
	await wait(4.0)
	check("choosing it drinks", game.needs.levels.water > 0.5)
