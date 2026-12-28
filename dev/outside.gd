extends Node
## Development only: pictures of the balcony, smoking and the window.
var game: Game
var out: String


func save(file: String, after := 0.0) -> void:
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, file])


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.keys_work = false
	game.help.visible = false
	game.clock.running = false
	out = OS.get_cmdline_user_args()[0]
	game.survivor.place(925.0)
	game.survivor.crouching = true
	await save("b_desk", 0.4)
	game.survivor.crouching = false
	game.survivor.place(955.0)
	await get_tree().create_timer(0.6).timeout
	game.use_nearest()
	game.survivor.place(1040.0)
	await save("b_door", 0.3)
	game.use_nearest()
	for i in 5:
		await save("b_go%d" % i, 0.2)
	await save("b_lean", 2.4)
	game._light_up()
	await save("b_match", 0.9)
	await save("b_exhale", 2.0)
	while game.smoking._step != Smoking.Step.DRAWING:
		await get_tree().process_frame
	await save("b_drag", 1.0)
	game.clock.day = 2
	game.clock.hour = 13.0
	await save("b_noon", 3.0)
	game.clock.hour = 18.4
	await save("b_dusk", 0.5)
	game.stop_looking()
	for i in 4:
		await save("b_in%d" % i, 0.25)
	await save("b_home", 0.8)
	get_tree().quit()
