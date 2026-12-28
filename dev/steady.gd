extends Node
## Development only: walks at a steady pace and saves consecutive screen frames.
var game: Game
var n := 0


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.keys_work = false
	game.help.visible = false
	game._enter("res://scenes/hallway.tscn", "OutsideMyDoor")
	game.clock.hour = 17.8
	game.survivor.place(560.0)
	game.label.modulate.a = 0.0
	process_priority = -1


func _process(_delta: float) -> void:
	game.survivor.direction = 1.0
	n += 1
	var now := n
	await RenderingServer.frame_post_draw
	if now > 60 and now <= 90:
		get_viewport().get_texture().get_image().save_png("%s/s%02d.png" % [OS.get_cmdline_user_args()[0], now - 61])
	if now > 91:
		get_tree().quit()
