extends "res://dev/pistol.gd"
## Development only: a film of pistol shots into walls, furniture and the floor, with and without the silencer. Run with
## `--write-movie <file.avi> --fixed-fps 60`. After `--`: a folder for single pictures of one shot.


func _ready() -> void:
	SaveGame.file = "user://pistol_film.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.4)
	game.clock.running = false
	game.clock.hour = 12.0
	await go("apt_2504", 1010.0)
	pistol = Item.new("p12:12")
	game.inventory.pockets = [pistol, null, null, null]
	await tap(KEY_1)
	await held(MOUSE_BUTTON_RIGHT, true)
	var first := true
	for quiet: bool in [false, true]:
		pistol.silenced = quiet
		pistol.rounds = 12
		for off: Vector2 in [Vector2(230, 235), Vector2(170, 150), Vector2(260, 200), Vector2(-150, 200), Vector2(-160, 260), Vector2(180, 305)]:
			await at(Vector2(game.survivor.world_x + off.x, off.y))
			await wait(1.0)
			await pull()
			if off.x == 230.0 and OS.get_cmdline_user_args():
				for i in 24:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [OS.get_cmdline_user_args()[0], "quiet" if quiet else "open", i])
			await wait(0.5)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(1.0)
	get_tree().quit()
