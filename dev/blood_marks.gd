extends Node
## Development only: saves a picture of each place with blood in it: -- folder [place:x ...]. By flashlight, which
## the survivor holds up from a little to the left.

const SPOTS := ["hall_25_south:760", "hall_24_east:560", "hall_24_north:1080", "hall_25_east:620", "hall_24_west:680", "hall_23_east:1200", "hall_23_north:1160", "apt_2406:260", "stairs_low:520", "hall_24_south:1130", "hallway:1130", "roof_access:560"]


func _ready() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	game.keys_work = false
	game.clock.running = false
	game.help.visible = false
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.clothes_changed.emit()
	game.flashlight.on = true
	var given := OS.get_cmdline_user_args()
	var missing := 0
	for spot: String in given.slice(1) if given.size() > 1 else SPOTS:
		var place := spot.get_slice(":", 0)
		var x := float(spot.get_slice(":", 1))
		game._enter("res://scenes/%s.tscn" % place, "Wall")
		game.survivor.place(x - 150.0)
		game.survivor.facing = 1.0
		game.aim = Vector2(x + 20.0, 240)
		game.level.set_power(true)
		for node: Node in game.level.get_children():
			if node is Sprite2D and (node.texture.resource_path.get_file().begins_with("blood_") or node.texture.resource_path.get_file().begins_with("hand_")):
				var art: String = node.texture.resource_path.get_file().get_basename()
				if Things.called(art) == "":
					missing += 1
					print("WRONG no words for ", art)
		RenderingServer.render_loop_enabled = false # needs --fixed-fps 60, and no particles on the graphics card
		for k in 25:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [given[0], place])
	print("ok blood marks" if missing == 0 else "WRONG %d" % missing)
	get_tree().quit()
