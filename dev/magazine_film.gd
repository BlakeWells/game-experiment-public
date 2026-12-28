extends "res://dev/magazines.gd"
## Development only: shooting the magazine empty, pressing loose rounds in by hand, and shooting again, for --write-movie.

var _pointer := Polygon2D.new()


func _ready() -> void:
	SaveGame.file = "user://magazine_film.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	pistol = gun
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	game.help.visible = false
	_pointer.polygon = PackedVector2Array([Vector2.ZERO, Vector2(0, 17), Vector2(5, 13), Vector2(12, 12)])
	_pointer.z_index = 100
	var over := CanvasLayer.new()
	over.layer = 100
	over.add_child(_pointer)
	add_child(over)
	get_tree().process_frame.connect(func() -> void: _pointer.position = game._mouse)
	await go("apt_2504", 560.0)
	gun.rounds = 2
	_put(["bullets_45:6"])
	await tap(KEY_1)
	await at(Vector2(860, 250))
	await wait(0.6)
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.8)
	for i in 3:
		await pull()
		await wait(0.6)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.4)
	await tap(KEY_R)
	await wait(0.5)
	var work := Handwork.current as MagazineWork
	var size := work._size()
	var slips := true
	while is_instance_valid(work) and work._finished < 0.0:
		await _hand_to(work.rounds[0].at + size / 2.0, 6)
		if work.rounds[0].flipped:
			await wait(0.2)
			await held(MOUSE_BUTTON_RIGHT, true)
			await held(MOUSE_BUTTON_RIGHT, false)
			await wait(0.2)
		await held(MOUSE_BUTTON_LEFT, true)
		await _hand_to(work._seat() + size / 2.0, 7)
		if work.item.rounds == 2 and slips: # let go too early
			slips = false
			await _hand_to(work.hand + Vector2(0, 5), 4)
			await held(MOUSE_BUTTON_LEFT, false)
			await wait(0.6)
			continue
		await _hand_to(work.hand + Vector2(0, 16), 5)
		await _hand_to(work.hand + Vector2(16, 0), 4)
		await held(MOUSE_BUTTON_LEFT, false)
	await wait(0.9)
	await at(Vector2(860, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.8)
	await pull()
	await wait(0.8)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.5)
	get_tree().quit()
