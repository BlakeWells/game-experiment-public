extends "res://dev/belongings.gd"
## Development only: whether the light on the floor has the shape of the window it comes through. Give a folder for pictures of one
## window of each kind.

## The place, where the window is, and the hour.
const SEEN := {
	"hall": ["hall_22_east", 540.0, 15.0], "luxury": ["hall_26_north", 1040.0, 10.0], "bedroom": ["flat_guard", 110.0, 14.0],
	"balcony": ["flat_guard", 1115.0, 14.0], "bathroom": ["flat_guard", 514.0, 14.0], "building_site": ["site_north", 960.0, 14.0], "roof": ["roof", 900.0, 14.0],
}


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	_every_window()
	for called: String in SEEN if OS.get_cmdline_user_args() else {}:
		game._show(Building.place(SEEN[called][0]))
		game.survivor.place(SEEN[called][1] - 115.0)
		game.clock.hour = SEEN[called][2]
		for node: Node in game.level.get_children():
			if node is WindowBlinds:
				node.raised = true
			elif node is SlitWindow:
				node.is_open = true
		await wait(1.5)
		await picture(called)
	print("%d WRONG in total" % bad)
	get_tree().quit()


## The sun only gets through the holes in the picture of the wall, so every pane needs one.
func _every_window() -> void:
	for file in DirAccess.get_files_at("res://scenes"):
		if not file.ends_with(".tscn"):
			continue
		var level := (load("res://scenes/" + file) as PackedScene).instantiate()
		if level is Level and not level.outdoors:
			var wall := level.get_node_or_null("Wall") as Sprite2D
			for node: Node in level.get_children():
				if node is WindowLight:
					for pane: Vector2 in node.panes:
						var x := int((pane.x + pane.y) / 2.0 + node.position.x - wall.position.x)
						var image := wall.texture.get_image()
						var open := range(image.get_height()).filter(func(y: int) -> bool: return y < level.floor_top and image.get_pixel(x, y).a < 0.5)
						if open.size() < 15:
							check("%s: %s has a hole in the wall at %d" % [file, node.name, x], false)
		level.free()
	check("every pane was looked at", true)
