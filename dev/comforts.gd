extends Node
## Development only: watches TV, drinks whisky and makes the survivor see things, and checks what that does.
## Saves pictures in the folder that follows after `--`.
var game: Game
var bad := 0
var noises: Array = []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func press(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


func look_at(point: Vector2, seconds: float) -> void:
	_button(true)
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		var e := InputEventMouseMotion.new()
		e.position = game.screen.to_screen(point)
		Input.parse_input_event(e)


## The middle of a spot of the room, as it really looks on screen.
func color_at(point: Vector2) -> Color:
	await RenderingServer.frame_post_draw
	var at := game.screen.to_screen(point).round()
	return get_viewport().get_texture().get_image().get_pixel(int(at.x), int(at.y))


func _button(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = down
	Input.parse_input_event(e)


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.clock.hour = 21.5
	game.help.visible = false
	game.noise.connect(func(from: Vector2, loudness: float) -> void: noises.append([from, loudness]))
	await wait(1.0)
	await _television()
	await _whisky()
	await _visions()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _television() -> void:
	var s := game.survivor
	var tv := game.level.get_node("Television") as Television
	game.level.set_power(true)
	s.place(790.0)
	s.facing = 1.0
	await wait(0.3)
	check("the TV is what E is about at the shelf", game._selected() == tv)
	await press(KEY_E)
	await wait(1.2)
	check("it turns on, and can be heard", tv.is_running() and noises == [[tv.global_position, 0.3]])
	check("watching it calms", tv.is_watched(s) and game.needs.rate("sanity") + Television.SOOTHES > 0.05)
	var before: float = game.needs.levels.sanity
	await wait(3.4)
	check("sanity rises slowly, and it is heard again", game.needs.levels.sanity > before and game.needs.levels.sanity < before + 0.01 and noises.size() == 2)
	s.place(745.0)
	await wait(0.4)
	var lamp := game.level.get_node("CeilingLamp") as PixelLight
	lamp.switched_on = false
	await wait(0.3)
	var on := await color_at(tv.global_position + Vector2(-15, 4))
	await picture("tv_on")
	(game.level.get_node("TvGlow") as PixelLight).switched_on = false
	await wait(0.3)
	var off := await color_at(tv.global_position + Vector2(-15, 4))
	(game.level.get_node("TvGlow") as PixelLight).switched_on = true
	check("the picture can be seen (%.2f against %.2f)" % [on.get_luminance(), off.get_luminance()], on.get_luminance() > off.get_luminance() + 0.08)
	var quickest := 0.0
	var turns := 0
	var last := tv._color.get_luminance()
	var way := 0.0
	tv._time = Television.NOTICE_EVERY - Television.NOTICE_LASTS - 1.5
	for i in 60:
		await wait(0.05)
		var now := tv._color.get_luminance()
		quickest = maxf(quickest, absf(now - last))
		if signf(now - last) != way and absf(now - last) > 0.002:
			way = signf(now - last)
			turns += 1
		last = now
	check("its light only changes softly (%.3f at most, %d turns in 3 s)" % [quickest, turns], quickest < 0.05 and turns <= 3)
	check("a notice comes up", tv.is_showing_notice())
	await picture("tv_notice")
	lamp.switched_on = true
	s.place(1000.0)
	s.facing = -1.0
	await wait(0.2)
	check("from the other side of the room it does not", not tv.is_watched(s))
	s.place(830.0)
	s.facing = 1.0
	await wait(0.2)
	check("nor with the back to it", not tv.is_watched(s))
	noises.clear()
	game.level.set_power(false)
	await wait(4.4)
	check("without power it is off and silent", not tv.is_running() and noises.is_empty())
	s.place(802.0)
	await wait(0.2)
	await press(KEY_E)
	await press(KEY_E)
	check("and turning it on says why", game.thought.text == "No power.")
	game.level.set_power(true)
	await press(KEY_E)
	await wait(0.1)
	check("E turns it off", not tv.is_running())


func _whisky() -> void:
	var needs := game.needs
	var stash := game.level.get_node("KitchenCabinets") as Stash
	check("there is whisky in the kitchen", stash.items.any(func(item: Item) -> bool: return item != null and item.id == "whisky"))
	var bottle := Item.new("whisky")
	game.inventory.pockets[1] = bottle
	needs.levels.sanity = 0.3
	needs.levels.water = 0.6
	game.bag_screen.open()
	await wait(0.2)
	var spot := [game.inventory.pockets, 1]
	for choice: Array in game.bag_screen._choices(game.bag_screen.spots().filter(func(one: Array) -> bool: return one[0][one[1]] == bottle)[0]):
		if choice[0] == "Take a sip":
			(choice[1] as Callable).call()
	await wait(2.2)
	check("a sip helps and leaves the rest", needs.levels.sanity > 0.41 and needs.levels.water < 0.575 and bottle.sips == 5 and game.inventory.pockets[1] == bottle)
	check("one sip is not enough to get drunk", needs.drink.drunk() == 0.0 and game.unsteady_aim() == game.aim)
	needs.levels.sanity = 0.6
	var steady := needs.slowness()
	game.bag_screen._use_up(spot)
	game.bag_screen._use_up(spot)
	await wait(0.2)
	check("three are, and the hands get slower", needs.drink.drunk() > 0.3 and needs.slowness() > steady + 0.15)
	check("the aim sways", game.unsteady_aim().distance_to(game.aim) > 0.5)
	await picture("whisky")
	for i in 3:
		game.bag_screen._use_up(spot)
	check("the last sip leaves an empty bottle", game.inventory.pockets[1].id == "bottle")
	game.bag_screen.close()
	needs.drink.blood = 3.0
	needs.levels.water = 0.9
	needs.levels.sanity = 0.9
	needs.pass_time(2.0)
	check("hours later the hangover has not begun", needs.drink.hangover == 0.0 and needs.drink.drunk() > 0.0)
	needs.pass_time(2.5)
	var water := needs.rate("water")
	check("then it does", needs.drink.hangover > 6.0 and needs.drink.drunk() == 0.0 and needs.reason("water") == "Hungover")
	needs.pass_time(9.0)
	check("and it passes", needs.drink.hangover == 0.0 and is_equal_approx(needs.rate("water") * 2.0, water))


func _visions() -> void:
	var s := game.survivor
	var vision := game.vision
	var needs := game.needs
	var health: float = needs.levels.health
	s.place(720.0)
	needs.levels.sanity = 0.5
	vision.wait = 0.05
	await wait(0.6)
	check("a clear mind makes nothing up", vision.kind == Vision.Kind.NONE and vision.wait == 0.05 and not vision.is_in_group("interactables"))
	game._test(KEY_7)
	vision.wait = 0.3
	await wait(1.0)
	check("a mind that is gone does", vision.kind != Vision.Kind.NONE)
	vision._end()
	noises.clear()
	check("a thing on the floor", vision.appear(Vision.Kind.THING))
	await wait(1.0)
	s.facing = signf(vision.position.x - s.world_x)
	await wait(0.2)
	await picture("vision_thing")
	await look_at(vision.position + vision.mark_at, 2.5)
	check("is gone when looked at closely", vision.kind == Vision.Kind.NONE and game.thought.text == "Nothing there.")
	_button(false)
	await wait(0.5)
	vision.appear(Vision.Kind.THING)
	s.place(vision.position.x - 6.0)
	await wait(0.3)
	game._chosen = vision
	var carried := game.inventory.pockets.duplicate()
	await press(KEY_E)
	check("and when reached for", vision.kind == Vision.Kind.NONE and game.inventory.pockets == carried)
	var knocked := false
	for x: float in [720.0, 900.0, 1100.0, 1300.0]:
		s.place(x)
		await wait(0.1)
		knocked = knocked or vision.appear(Vision.Kind.KNOCK)
		if knocked:
			break
	await wait(2.3)
	check("a knock from a wall", knocked and vision._doors().all(func(door: float) -> bool: return absf(door - vision.position.x) > Vision.NO_DOOR) and game.thought.text == "Did somebody knock?")
	await picture("vision_knock")
	vision._end()
	var door := (game.level.get_node("ToHallway") as Node2D).global_position.x
	s.place(door - 120.0)
	s.facing = 1.0
	await wait(0.3)
	check("a shadow at the door, without a light behind it", vision.appear(Vision.Kind.SHADOW) and not vision._has_light_under(door))
	await wait(1.0)
	await picture("vision_shadow")
	game.resume("res://scenes/hallway.tscn", 700.0)
	await wait(0.3)
	check("nothing follows to another place", vision.kind == Vision.Kind.NONE and vision.modulate.a == 0.0)
	check("nobody heard any of it and nobody is hurt", noises.is_empty() and game.body.injuries.is_empty() and needs.levels.health >= health - 0.01)
