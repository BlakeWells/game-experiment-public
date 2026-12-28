extends "res://dev/flats.gd"
## Development only: takes the pictures of the flats for the page where a career is picked, without anybody in them.
## After `--`: a folder, and which ones if not all. They belong into art/menu/flat_<id>.png.

## Where one sees best who lives there.
const SPOTS := {"office": 1150.0, "police": 1010.0, "nurse": 960.0, "gamer": 640.0, "hacker": 1560.0, "pilot": 480.0, "soldier": 760.0, "criminal": 2010.0}


func _ready() -> void:
	get_window().unfocusable = true
	var only := Array(OS.get_cmdline_user_args().slice(1))
	for career: String in only if only else SPOTS.keys():
		Careers.next = {chosen = career, seed = 5}
		game = load("res://scenes/main.tscn").instantiate()
		game.mimic.comes = false
		add_child(game)
		game.help.visible = false
		await wait(0.3)
		for light in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = light.kind != PixelLight.Kind.DOOR_GAP
		for door in game.level.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is BunkerDoor):
			door.locked = false
			door.is_open = true
		game.survivor.place(SPOTS[career])
		game.survivor.visible = false
		await wait(1.4)
		game.set_process(false) # else it limits the view to what one sees from there, and shows its signs again
		for node: Node in game.find_children("*", "CanvasItem", true, false):
			if node.get_viewport() == get_viewport() and node != game.screen:
				node.visible = false
		game.screen.limit_view(Vector4(-9999, -9998, 9998, 9999))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var taken := get_viewport().get_texture().get_image()
		taken.resize(640, 360, Image.INTERPOLATE_NEAREST) # the window is drawn larger than the art
		taken.get_region(Rect2i(83, 152, 474, 170)).save_png("%s/flat_%s.png" % [OS.get_cmdline_user_args()[0], career])
		game.queue_free()
		await wait(0.2)
	Careers.begin({})
	get_tree().quit()
