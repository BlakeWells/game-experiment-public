extends "res://dev/flats.gd"
## Development only: the machine room of every floor. Its door, its generator with a spark plug and three pulls, which floor
## that feeds, where the elevator then stops, and that all of it is kept. Give a folder for pictures.


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.2)


func here() -> String:
	return Building.short(game.level.scene_file_path)


func arrives(room: String, longest := 8.0) -> bool:
	return await until(func() -> bool: return here() == room and not game._travelling and game.survivor.is_free(), longest)


func _begin() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false


func _ready() -> void:
	SaveGame.file = "user://generators_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	await _begin()
	await _rooms()
	await _pulls()
	await _elevator()
	await _mains_down()
	await _kept()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _lit() -> Array:
	return game.building.live.keys().filter(func(one: int) -> bool: return game.building.live[one])


func _rooms() -> void:
	check("only floor 25 has power", _lit() == [25])
	check("one for every floor", Building.GENERATORS.keys().all(func(number: int) -> bool: return Building.HALLS.has(number)) and Building.GENERATORS.size() == Building.HALLS.size())
	for number: int in Building.GENERATORS:
		var room: String = Building.GENERATORS[number][0]
		var about: Array = Building.ROOMS[room]
		await go(about[1], about[2])
		var door: RoomDoor = null
		for node in game.level.get_children():
			if node is RoomDoor and node.leads_to == Building.place(room):
				door = node
		check("floor %d has a door to it in %s" % [number, about[1]], door != null and absf(door.position.x - about[2]) < 1.0)
		await picture("door_%d" % number)
		if door == null:
			continue
		if door is LockedDoor:
			door.locked = false
		door.use(game)
		check("and one gets in", await arrives(room) and absf(game.survivor.world_x - about[3]) < 30.0)
		var engine := game.building.generator_of(number)
		check("the generator stands where the table says, and only that of 25 runs", engine != null and engine.get_parent() == game.level and engine.position.x == Building.GENERATORS[number][1] and engine.has_plug == (number == 25) and engine.running == (number == 25))
		game.survivor.place(engine.position.x + 60.0)
		game.level.set_power(true)
		await wait(0.2)
		await picture("machine_%d" % number)
		(game.level.get_node("ToHallway") as RoomDoor).use(game)
		check("and out again", await arrives(about[1]) and absf(game.survivor.world_x - about[2]) < 30.0)
		var hall: String = Building.HALLS[number][-1] # in the first hall of 25 a gate and furniture are in the way
		check("others find the way there from %s" % hall, not game.building.route(Building.place(hall), Building.WIDTHS[hall] * 0.5, Building.place(room), engine.position.x).is_empty())


## By hand, on the first floor below.
func _pulls() -> void:
	await go("machine_25", 300.0)
	var engine := game.building.generator_of(25)
	engine.take_plug()
	check("without it the floor is dark", not engine.running and _lit().is_empty())
	engine.use(game)
	check("without a plug it says so (%s)" % game.thought.text, not engine.has_plug and "spark plug" in game.thought.text)
	game.inventory.pockets[0] = Item.new("spark_plug")
	engine.use(game)
	check("a plug goes in", engine.has_plug and not game.inventory.has("spark_plug"))
	engine.second_use(game)
	check("and out again", not engine.has_plug and game.inventory.has("spark_plug"))
	engine.use(game)
	await wait(0.3)
	for i in Generator.PULLS:
		await until(is_ready)
		await key(KEY_E, true)
		await until(func() -> bool: return engine._pulled > i or engine.running, 3.0)
		await key(KEY_E, false)
	check("three pulls and it runs", engine.running and engine.second_prompt() == "")
	await wait(0.4)
	await picture("runs")
	engine.stop()


func _elevator() -> void:
	var floors: Array = Building.GENERATORS.keys()
	for number: int in floors:
		game.building.live[number] = true # lamps alone are not enough
	await go("hallway", 571.0)
	var lift := game.level.get_node("LookLift") as Lift
	await press(KEY_E)
	await wait(0.4)
	check("with light but no generator it is dead (%s)" % game.thought.text, lift._coming < 0.0 and "generator on floor 25" in game.thought.text)
	game.building.generator_of(25).start_for(game, Building.place("machine_25"))
	await press(KEY_E)
	await wait(0.4)
	check("with only the one here as well (%s)" % game.thought.text, lift._coming < 0.0 and "generator on floor 24" in game.thought.text)
	for number: int in floors:
		if number == 25:
			continue
		check("floor %d: not while its generator stands still" % number, not lift.runs(number))
		var engine := game.building.generator_of(number)
		engine.start_for(game, Building.place(Building.GENERATORS[number][0]))
		check("once it runs, the elevator goes there", lift.runs(number))
		engine.stop()
	game.building.generator_of(24).start_for(game, Building.place("machine_room"))
	await press(KEY_E)
	check("called, it comes", await until(func() -> bool: return lift.is_open(), 12.0))
	lift._pressed = 23
	lift.use(game)
	check("a floor without says why (%s)" % game.thought.text, not game._travelling and "generator on floor 23" in game.thought.text)
	lift._pressed = 24
	lift.use(game)
	check("and it rides to the one with", await arrives("hall_24_north", 12.0))


func _mains_down() -> void:
	for number: int in Building.GENERATORS:
		game.building.generator_of(number).stop()
	check("without them there is no power anywhere", _lit().is_empty())
	for number: int in Building.GENERATORS:
		var engine := game.building.generator_of(number)
		engine.start_for(game, Building.place(Building.GENERATORS[number][0]))
		check("that of floor %d feeds its own floor only" % number, _lit() == [number])
		game.mains.break_at_once(MainPower.cabinet_for(number))
		check("and not without its cabinet", _lit().is_empty() and game.building.is_engine_on(number))
		game.mains.mend(MainPower.cabinet_for(number))
		engine.stop()


func _kept() -> void:
	game.building.generator_of(23).start_for(game, Building.place("machine_23"))
	game.building.generator_of(21).has_plug = true
	check("saved", SaveGame.write(game))
	remove_child(game)
	game.free()
	SaveGame.pending = SaveGame.read()
	await _begin()
	check("opened again, 23 still runs and its floor has power", game.building.is_engine_on(23) and game.building.live[23] and not game.building.live[25])
	check("and the plug of 21 is still in", game.building.generator_of(21).has_plug and not game.building.is_engine_on(21))
