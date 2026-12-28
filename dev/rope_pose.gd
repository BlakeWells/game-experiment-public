extends "res://dev/ropes.gd"
## Development only: pictures of the four climbing poses on the rope.


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.hour = 12.0
	await wait(0.4)
	game.building.ropes["apt_2504"] = true
	game.balcony_of = "apt_2504"
	game.resume(Game.BALCONY, 312.0)
	await wait(0.4)
	await press(KEY_S)
	await wait(0.2)
	for i in 4:
		game.climb._step = i
		game.climb.lower = 40.0
		await wait(0.15)
		await RenderingServer.frame_post_draw
		var whole := get_viewport().get_texture().get_image()
		var at := game.screen.to_screen(game.survivor.position)
		var part := whole.get_region(Rect2i(clampi(int(at.x) - 130, 0, whole.get_width() - 260), clampi(int(at.y) - 260, 0, whole.get_height() - 420), 260, 420))
		part.save_png("%s/pose_%d.png" % [OS.get_cmdline_user_args()[0], i])
	get_tree().quit()
