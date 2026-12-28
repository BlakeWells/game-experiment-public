extends Node
## Development only: marks in pictures where the mouse finds each thing of a place.
func _ready() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	game.keys_work = false
	game.clock.running = false
	game.clock.hour = 12.0
	game.help.visible = false
	var out: String = OS.get_cmdline_user_args()[0]
	for x: float in ([330.0, 850.0, 1400.0] if OS.get_cmdline_user_args().size() < 2 else [float(OS.get_cmdline_user_args()[1])]):
		game.survivor.place(x)
		for i in 12:
			await get_tree().process_frame
		var marks := Control.new()
		add_child(marks)
		for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
			if thing.reach == 0.0:
				continue
			var frame := ReferenceRect.new()
			frame.editor_only = false
			frame.border_color = Color.from_hsv(fmod(thing.get_index() * 0.37, 1.0), 0.8, 1.0)
			var spot := thing.global_position + thing.mark_at + thing.grab_at
			frame.position = game.screen.to_screen(spot - thing.grab)
			frame.size = game.screen.to_screen(spot + thing.grab) - frame.position
			var words := Label.new()
			words.text = thing.name
			words.add_theme_font_size_override("font_size", 11)
			frame.add_child(words)
			marks.add_child(frame)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/hover_%d.png" % [out, x])
		marks.queue_free()
	get_tree().quit()
