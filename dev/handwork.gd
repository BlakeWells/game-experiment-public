extends "res://dev/belongings.gd"
## Development only: the things done by hand, with a mouse that moves like a hand: screws with every tool, batteries,
## cans, wounds. After `--`: a folder for pictures.

var pointer := Vector2.ZERO


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	await _vents()
	await _in_the_bag()
	await _wounds()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func work() -> Handwork:
	return Handwork.current


## Moves the hand to a place of the panel in small steps.
func go_to(spot: Vector2, steps := 6) -> void:
	var from := pointer
	for i in steps:
		pointer = from.lerp(spot, (i + 1.0) / steps)
		game._mouse = work().position + pointer * work().scale if work() else game._mouse
		await get_tree().process_frame


func button(which: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = game._mouse
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func drag(from: Vector2, to: Vector2, steps := 12) -> void:
	await go_to(from)
	await button(MOUSE_BUTTON_LEFT, true)
	await go_to(to, steps)
	await button(MOUSE_BUTTON_LEFT, false)


## Round and round until `enough`, so many turns in a second.
func circle(middle: Vector2, wide: float, turns: float, enough: Callable, from := 0.0) -> void:
	await go_to(middle + Vector2.from_angle(from) * wide)
	await button(MOUSE_BUTTON_LEFT, true)
	var angle := from
	var left := 20.0
	while left > 0.0 and work() and not enough.call():
		var delta := get_process_delta_time()
		left -= delta
		angle += turns * TAU * delta
		pointer = middle + Vector2.from_angle(angle) * wide
		game._mouse = work().position + pointer * work().scale
		await get_tree().process_frame
	if work():
		await button(MOUSE_BUTTON_LEFT, false)


func vent() -> Vent:
	return first(Vent) as Vent


func _vents() -> void:
	await go("office_apartment", -87.0)
	check("a tight grille needs something", vent().prompt() == "Try the grille")
	game.inventory.pockets = [Item.new("scrap_metal"), null, null, null]
	vent().use(game)
	await wait(0.5)
	var screws := work() as ScrewWork
	check("a strip of metal turns screws", screws != null and screws.tool == "scrap_metal")
	await circle(screws._center(0), 8.0, -2.5, func() -> bool: return screws.hint == "Slower")
	check("but slips when turned too fast, and bends", screws.hint == "Slower" and game.inventory.find("scrap_metal").bent == 1)
	await circle(screws._center(0), 8.0, -0.8, func() -> bool: return screws.out[0] >= 1.0)
	check("slowly it gets one out (%.1f)" % screws.out[0], screws.out[0] == 1.0)
	await picture("hand_metal")
	screws.stop()
	await wait(0.6)
	game.inventory.pockets = [Item.new("screwdriver"), null, null, null]
	vent().use(game)
	await wait(0.5)
	screws = work() as ScrewWork
	check("what is out stays out", screws.out[0] == 1.0 and screws.tool == "screwdriver")
	await circle(screws._center(1), 8.0, -1.7, func() -> bool: return screws.out[1] >= 1.0)
	await picture("hand_driver")
	screws.stop()
	await wait(0.6)
	game.inventory.pockets = [Item.new("power_driver"), null, null, null]
	vent().use(game)
	await wait(0.5)
	screws = work() as ScrewWork
	for i in [2, 3]:
		await go_to(screws._center(i))
		await button(MOUSE_BUTTON_LEFT, true)
		await until(func() -> bool: return screws.out[i] >= 1.0, 3.0)
		await picture("hand_power")
		await button(MOUSE_BUTTON_LEFT, false)
	check("the cordless one only has to be held", screws._next() == -1 and not vent().is_off())
	await drag(Vector2(60, 50), Vector2(66, 86))
	await picture("hand_off")
	check("then the grille comes off by hand", await until(func() -> bool: return vent().is_off() and not Handwork.is_going_on(), 2.0))
	await go("apt_2501", 1640.0)
	game.inventory.pockets = [null, null, null, null]
	check("a loose one: fingers or boots", vent().prompt() == "Work the last screw loose" and vent().second_prompt() == "Kick it in")
	vent().use(game)
	await wait(0.5)
	screws = work() as ScrewWork
	await go_to(screws._center(1))
	await button(MOUSE_BUTTON_LEFT, true)
	for i in 12:
		await go_to(screws._center(1) + Vector2(14 if i % 2 else -14, 0), 5)
	await picture("hand_fingers")
	await button(MOUSE_BUTTON_LEFT, false)
	check("wiggling gets the last screw out", screws._next() == -1)
	await drag(Vector2(60, 50), Vector2(60, 86))
	check("quietly", await until(func() -> bool: return vent().is_off(), 2.0))
	await wait(0.5)


func _in_the_bag() -> void:
	var bag := game.bag_screen
	var light := Item.new("flashlight")
	light.charge = 0.0
	game.inventory.pockets = [light, Item.new("batteries"), Item.new("beans"), null]
	bag.open()
	await wait(0.4)
	bag.change_batteries(light)
	await wait(0.3)
	var cells := work() as BatteryWork
	await picture("hand_torch")
	await drag(Vector2(60, 66), Vector2(100, 66))
	check("the lid slides off", cells._lid_off)
	for i in 2:
		await drag(cells.cells[0].at + Vector2(30, 4), Vector2(60, 100))
	check("the old ones come out", cells.cells.size() == 2)
	cells.cells[0].flipped = false
	cells.cells[1].flipped = false
	await drag(cells.cells[0].at + Vector2(30, 4), BatteryWork.SLOTS[0] + Vector2(32, 5))
	await picture("hand_batteries")
	await drag(cells.cells[1].at + Vector2(30, 4), BatteryWork.SLOTS[1] + Vector2(32, 5))
	check("the wrong way round nothing happens", light.charge == 0.0 and cells.hint.begins_with("Wrong"))
	await go_to(BatteryWork.SLOTS[1] + Vector2(32, 5))
	await button(MOUSE_BUTTON_RIGHT, true)
	await button(MOUSE_BUTTON_RIGHT, false)
	await picture("hand_glows")
	check("turned over, it works", await until(func() -> bool: return light.charge == 1.0, 2.0) and not game.inventory.has("batteries"))
	var beans: Item = game.inventory.pockets[2]
	bag.open_can(beans)
	check("no can without an opener", not Handwork.is_going_on() and bag._message == "I need a can opener.")
	var opener := Item.new("can_opener")
	opener.sips = 1
	game.inventory.pockets[3] = opener
	bag.open_can(beans)
	await wait(0.3)
	var can := work() as CanWork
	await circle(CanWork.MIDDLE, CanWork.RIM + 4.0, 1.6, func() -> bool: return can.hint == "Slower", -PI / 2.0)
	check("too fast, and the opener slips", can.hint == "Slower")
	for enough: float in [0.5, 1.0]:
		await circle(CanWork.MIDDLE, CanWork.RIM + 4.0, 0.5, func() -> bool: return can.round_it >= enough, can.round_it * TAU - PI / 2.0)
		await picture("hand_can_%d" % (enough * 2))
	await drag(CanWork.MIDDLE, CanWork.MIDDLE + Vector2(34, -10))
	await picture("hand_beans")
	check("the can is open, and the old opener gone", await until(func() -> bool: return game.inventory.has("open_beans"), 2.0) and not game.inventory.has("can_opener") and not game.inventory.has("beans"))
	bag.close()
	await wait(0.3)
	check("closing the bag leaves nothing behind", not Handwork.is_going_on())


func _wounds() -> void:
	game.inventory.pockets = [Item.new("disinfectant"), Item.new("sewing_kit"), Item.new("bandage"), Item.new("splint")]
	var deep := game.body.hurt("left_arm", "deep")
	var broken := game.body.hurt("left_leg", "fracture")
	game.body_screen.open()
	await wait(0.3)
	for step: String in ["press", "clean", "stitch", "bandage"]:
		var one := await _treat("left_arm", step)
		match step:
			"press":
				await go_to(WoundWork.SORE)
				await button(MOUSE_BUTTON_LEFT, true)
				await wait(2.0)
				await picture("hand_press")
				await until(func() -> bool: return step in deep.done, 4.0)
			"clean":
				await go_to(WoundWork.SORE - Vector2(24, 14))
				await button(MOUSE_BUTTON_LEFT, true)
				for i in 6:
					await go_to(WoundWork.SORE + Vector2(26 if i % 2 == 0 else -26, -14 + i * 5.5), 10)
					if i == 2:
						await picture("hand_clean")
			"stitch":
				await go_to(WoundWork.STITCHES[0])
				await button(MOUSE_BUTTON_LEFT, true)
				for spot: Vector2 in WoundWork.STITCHES:
					await go_to(spot, 6)
					if spot == WoundWork.STITCHES[4]:
						await picture("hand_stitch")
			"bandage":
				await circle(WoundWork.SORE, 24.0, 1.2, func() -> bool: return one._way > 1.6)
				await picture("hand_bandage")
				await circle(WoundWork.SORE, 24.0, 1.2, func() -> bool: return one._finished >= 0.0)
		if work():
			await button(MOUSE_BUTTON_LEFT, false)
		check("%s by hand" % step, await until(func() -> bool: return step in deep.done and not Handwork.is_going_on(), 2.0))
	var last := await _treat("left_leg", "splint")
	await drag(last._slats[0] + Vector2(30, 4), WoundWork.SLATS[0] + Vector2(30, 5))
	await drag(last._slats[1] + Vector2(30, 4), WoundWork.SLATS[1] + Vector2(30, 5))
	await circle(WoundWork.SORE, 24.0, 1.2, func() -> bool: return last._finished >= 0.0)
	await picture("hand_splint")
	check("two boards and a strip make a splint", await until(func() -> bool: return broken.is_treated(), 2.0))
	game.body_screen.close()


func _treat(part: String, step: String) -> WoundWork:
	var screen := game.body_screen
	screen.chosen = part
	for row: Array in screen.rows():
		if row[0] == "step" and row[3] == step:
			game._mouse = screen.on_screen((row[1] as Rect2).get_center())
			await button(MOUSE_BUTTON_LEFT, true)
			await button(MOUSE_BUTTON_LEFT, false)
	return work() as WoundWork
