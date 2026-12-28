extends "res://dev/flats.gd"
## Development only: a picture of the survivor standing in each of the places named, with power and light.
## After `--`: a folder, then any number of place:x, such as apt_2501:1400.
## place:x:Node:0.5,0.6 uses that node there and takes a picture after each pause.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.4)
	for floor_number in game.building.live:
		game.building.live[floor_number] = true
	for hall in game.building.plugs:
		game.building.plugs[hall] = true
	for view in OS.get_cmdline_user_args().slice(1):
		var parts := view.split(":")
		game._show(Building.place(parts[0]))
		game.level.set_power(true)
		for light in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = true
		game.survivor.place(float(parts[1]))
		await wait(1.2)
		if parts.size() > 2: # place:x:Node:seconds,seconds: uses it, with a picture after each
			game.level.get_node(parts[2]).use(game)
			for pause in parts[3].split(","):
				await wait(float(pause))
				await picture("view_%s_%s_%s_%s" % [parts[0], parts[1], parts[2], pause])
			continue
		await picture("view_%s_%s" % [parts[0], parts[1]])
	get_tree().quit()
