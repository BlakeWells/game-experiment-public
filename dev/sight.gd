extends Node
## Development only: checks what the survivor sees, how well they can be seen, the noise meter and the name of
## the place. After `--`: the folder for pictures.
var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func put_mimic(x: float) -> void:
	var m := game.mimic
	m.arrive()
	m.place = game.level.scene_file_path
	m.x = x
	m._wait = 60.0


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	game.clock.running = false
	await wait(0.5)
	game._show(Mimic.HALLWAY)
	game.level.set_power(true)
	await _seeing()
	await _noise()
	await _exposed()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _seeing() -> void:
	var s := game.survivor
	var sight := game.sight
	var m := game.mimic
	s.place(700.0)
	s.facing = 1.0
	s.breath = 1.0
	s.wants_to_hold = true
	put_mimic(480.0)
	await wait(1.0)
	check("everything ahead is seen, and close behind too", sight.visible_at(980.0) == 1.0 and sight.visible_at(655.0) == 1.0)
	check("further behind nothing is", sight.visible_at(570.0) == 0.0)
	check("a mimic behind is not drawn", m.is_here() and m.self_modulate.a == 0.0)
	await picture("sight_behind")
	s.facing = -1.0
	await wait(0.1)
	check("the view comes round, it does not jump (%.2f)" % sight.open.x, sight.open.x > 0.0 and sight.open.x < 1.0)
	await wait(0.3)
	check("turned round, there it is", m.self_modulate.a == 1.0)
	await wait(0.5)
	check("and the other side is forgotten", sight.visible_at(850.0) == 0.0)
	await picture("sight_ahead")
	s.facing = 1.0
	m.x = 665.0
	await wait(1.0)
	check("something right behind is felt", m.self_modulate.a == 1.0 or m.state == Mimic.State.GRAB)
	s.seize(m.x)
	m.state = Mimic.State.GRAB
	await wait(0.3)
	check("held by it, nothing is hidden", sight.visible_at(200.0) > 0.9 or not game.is_seized())
	m.leave()
	s.let_go()

	game._show(Mimic.APARTMENT)
	var door: SideDoor
	for one: SideDoor in get_tree().get_nodes_in_group("side_doors"):
		if game.level.is_ancestor_of(one):
			door = one
	var side := 1.0 if door.middle() < 900.0 else -1.0
	s.place(door.middle() + side * 90.0)
	s.facing = -side
	door.is_open = false
	await wait(1.0)
	check("a closed door ends the view", sight.visible_at(door.middle() - side * 60.0) == 0.0 and sight.visible_at(door.middle() + side * 40.0) == 1.0)
	await picture("sight_door")
	door.is_open = true
	await wait(1.0)
	check("an open one does not", sight.visible_at(door.middle() - side * 60.0) == 1.0)
	door.is_open = false
	var closet: Closet
	for node in game.level.get_children():
		if node is Closet:
			closet = node
	s.place(closet.position.x)
	await wait(0.2)
	game.hide_in(closet)
	await wait(3.0)
	var x := s.world_x
	check("from the closet: a short way to both sides", s.is_hidden() and sight.visible_at(x - 150.0) == 1.0 and sight.visible_at(x + 150.0) == 1.0 and sight.visible_at(x - 260.0) == 0.0 and sight.visible_at(x + 260.0) == 0.0)
	check("nobody can see in", game.exposure() == 0.0)
	await picture("sight_closet")
	s.come_out()
	game._closet = null
	await wait(2.5)
	game._show(Game.BALCONY)
	s.place(300.0)
	await wait(0.5)
	check("outside everything is seen", sight.visible_at(20.0) == 1.0 and sight.visible_at(620.0) == 1.0)
	s.wants_to_hold = false


func _noise() -> void:
	var s := game.survivor
	var meter := game.noise_meter
	game._show(Mimic.HALLWAY)
	await wait(0.2)
	check("the name of the place is clear on arrival", await _until(func() -> bool: return game.place_label.ink > 0.85))
	check("and right", game.place_label.lines.slice(0, 2) == PackedStringArray(["North hall", "Floor 25"]) and game.level.floor_number == 25)
	s.breath = 1.0
	s.winded = false
	s.place(700.0)
	await wait(2.5)
	check("silent, the meter is gone", meter.level == 0.0 and not meter.visible)
	var peaks := []
	for way: Array in [[true, false], [false, false], [false, true]]:
		s.crouching = way[0]
		s.sprinting = way[1]
		s.place(900.0)
		await wait(0.6)
		s.direction = 1.0
		var peak := 0.0
		for i in 9:
			await wait(0.2)
			peak = maxf(peak, meter.level)
		peaks.append(peak)
		if way[1]:
			await picture("noise_meter")
		s.direction = 0.0
		await wait(1.0)
	s.crouching = false
	s.sprinting = false
	check("sneaking %.2f, walking %.2f, sprinting %.2f" % peaks, peaks[0] < 0.15 and peaks[1] > peaks[0] + 0.1 and peaks[2] > peaks[1] + 0.3)
	await wait(1.5)
	game.noise.emit(Vector2(400, 300), 1.0)
	await wait(0.15)
	check("noise from somewhere else does not count", meter.level == 0.0)
	s.breath = 0.0
	s.winded = true
	await wait(0.2)
	check("gasping does", meter.level > 0.15)
	s.breath = 1.0
	s.winded = false
	check("the name fades to faint", await _until(func() -> bool: return game.place_label.ink < 0.5))


func _until(what: Callable) -> bool:
	for i in 60:
		if what.call():
			return true
		await wait(0.1)
	return false


func _exposed() -> void:
	var s := game.survivor
	game.clock.hour = 23.0
	game.level.set_power(true)
	var lamp: PixelLight
	for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		if game.level.is_ancestor_of(light) and light.kind == PixelLight.Kind.LAMP and light.switched_on and light.flicker == 0.0:
			lamp = light
	s.place(lamp.global_position.x)
	await wait(0.2)
	var under := game.exposure()
	s.crouching = true
	await wait(0.2)
	var low := game.exposure()
	s.crouching = false
	game.level.set_power(false)
	await wait(0.2)
	var dark := game.exposure()
	game.flashlight.on = true
	check("seen under a lamp %.2f, crouching %.2f, in the dark %.2f, with the flashlight %.2f" % [under, low, dark, game.exposure()], under > 0.7 and low < under and low > 0.3 and dark < 0.15 and game.exposure() == 1.0)
	game.flashlight.on = false
