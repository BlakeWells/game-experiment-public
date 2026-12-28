extends "res://dev/flats.gd"
## Development only: pictures of everything worn over the mouth, outside by day, in a dark hallway by flashlight and at home.
## After `--`: a folder. A picture called m_<name>.png in it, as large as a clothing sheet, is tried on as well.

const WORN := ["n95", "face_mask", "rag_mask", "bandana", "sewn_mask", "gas_mask"]
## Place, where to stand, hour, whether the flashlight is on, what to call it.
const SHOTS := [["escape_25", 520.0, 17.8, false, "day"], ["hall_25_west", 700.0, 21.5, true, "dark"], ["office_apartment", 1400.0, 21.5, false, "home"]]


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	game.clock.running = false
	var folder: String = OS.get_cmdline_user_args()[0]
	var sheets := {}
	for id: String in WORN:
		sheets[id] = Wardrobe._sheet(id)
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("m_") and file.ends_with(".png"):
			sheets[file.trim_prefix("m_").trim_suffix(".png")] = Image.load_from_file(folder.path_join(file))
	var bare: Image = sheets.rag_mask
	game.inventory.worn[Item.SLOTS.find("top")] = Item.new("tee_black")
	game.inventory.worn[Item.SLOTS.find("jacket")] = null
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("rag_mask")
	for shot: Array in SHOTS:
		game._show(Building.place(shot[0]))
		game.clock.hour = shot[2]
		game.survivor.place(shot[1])
		game.flashlight.on = shot[3]
		RenderingServer.render_loop_enabled = false # nobody looks at it while it settles
		await wait(1.0)
		for id: String in sheets:
			Wardrobe._images["rag_mask"] = sheets[id]
			Wardrobe._images.erase("rag_mask turned")
			game.inventory.clothes_changed.emit()
			RenderingServer.render_loop_enabled = true
			await wait(0.3)
			await picture("mask_%s_%s" % [shot[4], id])
	Wardrobe._images["rag_mask"] = bare
	get_tree().quit()
