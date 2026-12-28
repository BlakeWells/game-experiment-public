extends Node
## Development only: looks closely with a real mouse button, walks into the dangers of the hallway and saves pictures.
var game: Game
var bad := 0
var noises: Array[float] = []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func right_mouse(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = down
	Input.parse_input_event(e)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Walks right until past `x`.
func walk_to(x: float, run := false) -> void:
	key(KEY_SHIFT, run)
	key(KEY_D, true)
	var left := 12.0
	while game.survivor.world_x < x and left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
	key(KEY_D, false)
	key(KEY_SHIFT, false)
	await wait(0.3)


## Points at a spot of the room for a while, also when the camera moves. The real mouse stays where it is.
func point_at(point: Vector2, seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		var e := InputEventMouseMotion.new()
		e.position = game.screen.to_screen(point)
		Input.parse_input_event(e)


func look_at(point: Vector2, seconds: float) -> void:
	right_mouse(true)
	await point_at(point, seconds)


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func _ready() -> void:
	if DisplayServer.get_name() == "headless": # there the screen has 64 pixels, and a card on it covers everything
		get_window().size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.clock.running = false
	game.clock.hour = 21.5
	game.help.visible = false
	game.noise.connect(func(_at: Vector2, loudness: float) -> void: noises.append(loudness))
	var s := game.survivor
	game._enter("res://scenes/hallway.tscn", "OutsideMyDoor")
	var wire := game.level.get_node("Tripwire") as Tripwire
	var ceiling := game.level.get_node("LooseCeiling") as LooseCeiling
	game.level.set_power(true)
	s.place(345.0)
	await wait(0.3)
	await picture("look_label")
	check("an unseen wire is not offered", not wire in game._in_reach())
	await look_at(wire.global_position + wire.mark_at, 1.8)
	check("looking closely finds the wire", wire.noticed and game.attention.has_made_out(wire))
	check("and hides the usual label", not game.label.visible)
	check("the eyes rest on it", game.attention.focused == wire)
	await picture("look_wire")
	right_mouse(false)
	await wait(0.4)
	check("letting go brings the room back", game.attention.amount == 0.0)
	await walk_to(450.0)
	check("a known wire is stepped over", not wire.spent and noises.is_empty())
	wire.noticed = false
	s.place(360.0)
	await wait(0.1)
	await walk_to(450.0)
	check("an unknown one is not", wire.spent and noises == [Tripwire.LOUD])
	await wait(0.5)
	await picture("look_tripped")
	noises.clear()
	s.place(1330.0)
	await wait(0.3)
	await look_at(ceiling.global_position + ceiling.mark_at, 1.8)
	check("looking up finds the ceiling", ceiling.noticed)
	await picture("look_ceiling")
	right_mouse(false)
	await walk_to(1450.0)
	check("which holds at a walk", not ceiling.spent)
	s.place(1240.0)
	await wait(0.1)
	await walk_to(1450.0, true)
	await wait(0.8)
	check("but not at a run", ceiling.spent and game.body.at("head").size() == 1 and noises == [0.8])
	await picture("look_fallen")
	# Cluttered: the suitcase stands beside the escape plan.
	s.place(856.0)
	await wait(0.3)
	var picked := {}
	for path: String in ["InSuitcase", "LookPlan"]:
		var thing := game.level.get_node(path) as Interactable
		s.facing = signf(thing.global_position.x + thing.mark_at.x - s.world_x)
		await look_at(thing.global_position + thing.mark_at, 1.6)
		picked[path] = game.attention.focused == thing
		await picture("look_" + path)
		right_mouse(false)
		await wait(0.4)
		check("letting go keeps %s picked" % path, picked[path] and game._selected() == thing)
	# The mouse alone: pointing shows the label, clicking walks there.
	var cabinet := game.level.get_node("LookCase") as Interactable
	s.place(700.0)
	await point_at(cabinet.global_position, 0.8)
	check("pointing at the case shows its label from afar", game.hovered == cabinet and game.label.visible and not game.can_reach(cabinet))
	check("the cursor opens around it", game.cursor.look == Cursor.Look.FAR)
	await picture("look_hover")
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	var until := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < until:
		if game.thought.text == cabinet.lines[0]:
			break
		await get_tree().process_frame
	check("clicking walks there and uses it", game.can_reach(cabinet) and game.thought.text == cabinet.lines[0])
	await picture("look_clicked")
	game.level.set_power(false)
	(game.level.get_node("Blockade") as Blockade).free() # the machine is right behind it
	s.space = game.level.space_around(1545.0)
	s.place(1545.0)
	s.facing = 1.0
	await wait(0.3)
	var machine := game.level.get_node("LookVending") as BrokenMachine
	await look_at(machine.global_position, 0.5)
	check("in the dark it takes longer", not machine._saw_glass)
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	key(KEY_F, true)
	key(KEY_F, false)
	await look_at(machine.global_position, 1.8)
	check("the flashlight helps", machine._saw_glass)
	await picture("look_dark")
	right_mouse(false)
	await wait(0.4)
	var rest: float = game.needs.levels.rest
	game.needs.levels.rest = 0.05
	check("tired eyes are slow", game.needs.alertness() < 0.35)
	await look_at(machine.global_position, 0.35)
	check("and take longer to make something out", not game.attention.has_made_out(machine))
	right_mouse(false)
	game.needs.levels.rest = rest
	machine.second_use(game)
	check("whoever saw the glass is not cut", game.body.at("right_arm").is_empty() and game.inventory.has("water"))
	var heap := Stash.new()
	heap.on_floor = true
	heap.holds = PackedStringArray(["cloth"])
	heap.position = Vector2(s.world_x + s.look_side() * 40.0, 322)
	game.level.add_child(heap)
	await look_at(heap.global_position, 1.2)
	var found := game.attention.has_made_out(heap)
	heap.queue_free()
	await look_at(Vector2(s.world_x + s.look_side() * 60.0, 250), 0.3)
	check("something that disappears while looking is forgotten", found and game.attention._made_out.keys().all(func(thing: Variant) -> bool: return is_instance_valid(thing)))
	right_mouse(false)
	await wait(0.3)
	game.bag_screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	check("in the bag it is a hand", game.cursor.look == Cursor.Look.HAND)
	game.bag_screen.close()
	game._mouse_rests = 10.0
	await get_tree().process_frame
	await get_tree().process_frame
	# Without a window there is no mouse to hide.
	check("left alone it goes away", game.cursor.look == Cursor.Look.NONE and (DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_HIDDEN))
	if OS.get_cmdline_user_args():
		var sheet := Image.create_empty(19 * 8 * 6, 19 * 8, false, Image.FORMAT_RGBA8)
		for i in 6:
			sheet.blit_rect(game.cursor._make(i + 1, 8)[0].get_image(), Rect2i(0, 0, 152, 152), Vector2i(i * 152, 0))
		sheet.save_png("%s/cursors.png" % OS.get_cmdline_user_args()[0])
	print("WRONG in total: ", bad)
	get_tree().quit()
