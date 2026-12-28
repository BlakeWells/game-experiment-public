extends "res://dev/boxes.gd"
## Development only: the sleeping bags that somebody left in the halls. They are beds, they can be rolled up and taken
## along, and they stay gone. Give a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://bag_found_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _bags()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func beds() -> Array:
	return all(func(node: Node) -> bool: return node is Bed and node.portable)


func _bags() -> void:
	for place: Array in [["hallway", 74.0], ["hall_25_east", 184.0]]:
		await go(place[0], place[1])
		game.level.set_power(true)
		check("%s: the bag on the floor is a bed" % place[0], beds().size() == 1)
		var bed: Bed = beds()[0]
		await point_at(bed.global_position, 0.4)
		check("the mouse offers both: %s" % [game.pointing.rows.map(func(row: Dictionary) -> String: return row.words)], game.pointing.rows.any(func(row: Dictionary) -> bool: return row.words.begins_with("Sleep")) and game.pointing.rows.any(func(row: Dictionary) -> bool: return row.words == "Roll it up"))
		await picture("bag_" + place[0])
		game.needs.levels.rest = 0.3
		bed.use(game)
		await wait(0.2)
		check("one can sleep in it", game.bag_screen.visible and game.bag_screen.page is SleepPage)
		game.bag_screen.close()
		game.inventory.hands.fill(null)
		await wait(0.2)
		bed.second_use(game)
		await wait(0.2)
		check("or roll it up and take it", game.inventory.has("sleeping_bag") and beds().is_empty())
		game.inventory.lose("sleeping_bag")
	var kept := SaveGame.collect(game)
	SaveGame.apply(game, kept)
	await wait(0.4)
	await go("hallway", 74.0)
	check("and it stays gone in a saved game", beds().is_empty() and not game.level.has_node("SleepingBag"))
