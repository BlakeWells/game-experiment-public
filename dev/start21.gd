extends "res://dev/flats.gd"
## Development only: a new game that begins on floor 21, and what is around it. After `--`: the
## folder for pictures.


func begin(who: Dictionary) -> void:
	if game:
		game.queue_free()
		await wait(0.2)
	Careers.next = who
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	game.mimic.set_process(false)
	await wait(0.4)


func here() -> String:
	return Building.short(game.level.scene_file_path)


func _ready() -> void:
	Flats.starts_at = Flats.HOME_DOOR # new games begin on floor 25 for now
	SaveGame.file = "user://start21_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	get_window().unfocusable = true
	for career: String in Careers.PLAYED.filter(func(id: String) -> bool: return not Careers.ALL[id].has("begins")):
		await begin({chosen = career, seed = 90 + career.length()})
		await _home(career)
	await begin({chosen = "office", seed = 4711})
	await _around()
	await _saved()
	Careers.begin({})
	SaveGame.forget(SaveGame.file)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _home(career: String) -> void:
	var level := game.level
	var good: bool = here() == Flats.HOME and level.floor_number == 21 and level.place_name == "Apartment 2103" and Flats.file_of(Flats.HOME) == Flats.flat_of(career)
	check("%s wakes up in 2103 (%s, floor %d)" % [career, level.place_name, level.floor_number], good)
	check("%s has light and a line there" % career, level.power and game.building.has_power(Building.place(Flats.HOME)) and game.building.has_line(Building.place(Flats.HOME)))
	check("%s has the card of that door" % career, game.inventory.has_card(Flats.HOME))
	await picture("home_" + career)
	var out := level.get_node("ToHallway") as RoomDoor
	game.survivor.place(out.position.x)
	out.use(game)
	check("%s comes out into the north hall of 21" % career, await until(func() -> bool: return here() == "hall_21_north" and is_ready(), 6.0) and absf(game.survivor.world_x - 289.0) < 20.0)
	await picture("hall_" + career)
	var back := game.level.get_node("To2103") as LockedDoor
	check("%s: the door says so, and is open (%s)" % [career, back.prompt()], back.prompt() == "Go home" and not back.locked)
	back.use(game)
	check("%s gets back in" % career, await until(func() -> bool: return here() == Flats.HOME and is_ready(), 6.0))


func _around() -> void:
	var building := game.building
	var hall := game.place_called(Building.place("hallway"))
	var old := hall.get_node_or_null("To2503") as LockedDoor
	check("2503 is a locked door like the others", old != null and old.locked and old.pins == 3 and Building.short(old.leads_to) == "apt_2503" and not hall.has_node("OutsideMyDoor"))
	check("somebody else's flat is behind it", Flats.where.has("apt_2503") and Flats.where.apt_2503 != Flats.HOME and game.place_called(Building.place("apt_2503")).place_name == "Apartment 2503")
	check("the plug is in the north hall of 21, not in that of 25", building.plugs[Building.place("hall_21_north")] and not building.plugs[Building.place("hallway")])
	check("the water on 21 is harmless as long as its boxes are empty", ["hall_21_east", "hall_21_south"].all(func(one: String) -> bool: return not building.has_power(game.place_called(Building.place(one)).scene_file_path)))
	var next := game.place_called(Building.place(Loot.next_door()))
	var held := []
	for node in next.get_children():
		if node is Stash:
			held.append_array(Array(node.holds))
	check("next door stands open and has what one needs first (%s)" % [held], not game.place_called(Building.place("hall_21_east")).get_node("To2106") is LockedDoor and (held.has("lockpick") or held.count("scrap_metal") > 1) and held.has("electric_scrap") and held.has("screwdriver"))
	var mine := game.place_called(Building.place(Flats.HOME))
	check("a thin wall to 2102, and none to 2502", mine.has_node("Thin_apt_2102") and not mine.has_node("WallHole") and game.place_called(Building.place("apt_2102")).has_node("Thin_office_apartment"))
	var duct := game.place_called(Building.place("duct_21"))
	check("the grille at home leads into the duct of 21 and back", (mine.get_children().filter(func(node: Node) -> bool: return node is Vent)[0] as Vent).leads_to == Building.place("duct_21") and (duct.get_node("Out_office_apartment") as Vent).leads_to == Building.place(Flats.HOME) and duct.has_node("To_office_apartment") and not duct.has_node("Out_apt_2103"))


func _saved() -> void:
	var kept := SaveGame.collect(game)
	check("a save knows which door is home", kept.career.home == "apt_2103")
	SaveGame.pending = kept.duplicate(true)
	game.queue_free()
	await wait(0.2)
	Careers.next = {}
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await wait(0.4)
	check("and goes on there", here() == Flats.HOME and game.level.floor_number == 21 and Building.ROOMS[Flats.HOME][0] == "2103")
	var before := kept.duplicate(true)
	before.career.erase("home")
	before.career.where = Flats.where.duplicate()
	before.career.where["apt_2103"] = before.career.where["apt_2503"]
	before.career.where.erase("apt_2503")
	before.places = {}
	before.plugs = {}
	before.doors = {}
	SaveGame.pending = before
	game.queue_free()
	await wait(0.2)
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await wait(0.4)
	check("a game from before goes on behind 2503", here() == Flats.HOME and game.level.floor_number == 25 and Building.ROOMS[Flats.HOME][0] == "2503" and game.place_called(Building.place("hallway")).has_node("OutsideMyDoor"))
