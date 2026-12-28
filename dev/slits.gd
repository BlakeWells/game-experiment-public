extends "res://dev/points.gd"
## Development only: the narrow bathroom windows. After `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://slits_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.4)
	game.clock.running = false
	game.clock.hour = 10.0
	for room: String in ["office_apartment", "apt_2504", "apt_2603"]:
		var x: float = (game.place_called(Building.place(room)).get_node("Slit") as Node2D).position.x
		game._enter(Building.place(room), "Slit")
		game.survivor.place(x + 12.0)
		await wait(0.8)
		var slit := game.level.get_node("Slit") as SlitWindow
		await picture("slit_shut_" + room)
		slit.use(game)
		await wait(0.9)
		check("%s: it opens and lets the day in (%.2f)" % [room, slit._light.open], slit._light.open == 1.0 and slit.prompt() == "Shut the window")
		await picture("slit_open_" + room)
		check("it can be used from where one stands", game.can_reach(slit))
	var cold := game.climate._pushes.duplicate()
	await wait(1.2)
	SaveGame.write(game)
	check("it is saved", str(SaveGame.read()).contains("is_open") and cold != null)
	print("WRONG in total: %d" % bad)
	get_tree().quit()
