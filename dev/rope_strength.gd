extends "res://dev/ropes.gd"
## Development only: what each rope asks of the survivor's arms, at every level of strength, and whether somebody who came
## down one, or was pulled up, gets home again without any. After `--`: the folder for pictures.

## The hall outside home.
const HOMEWARDS := ["hallway"]


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	_ways_home()
	await _soldiers_ropes()
	await _hook_and_tin()
	await _pulled()
	await _sheets()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _strength(level: int) -> void:
	Stats.levels.strength = level
	game.body.injuries.clear()
	game.thought.text = ""


func _here() -> String:
	return Building.short(game.level.scene_file_path)


## Uses `what` with each level, starting anew at `from` each time. `down` says which rule holds.
func _try(called: String, from: String, node: String, to: String, down: bool, second := false) -> void:
	for level: int in [1, 2, 3, 4]:
		game._show(Building.place(from))
		await get_tree().process_frame
		var what := game.level.get_node(node) as Interactable
		game.survivor.place(what.position.x)
		await until(func() -> bool: return game.survivor.is_free() or DuctRiser.can_work(game) and game.level.low, 3.0)
		await wait(0.1)
		_strength(level)
		var words := what.second_prompt() if second else what.prompt()
		if second:
			what.second_use(game)
		else:
			what.use(game)
		var goes := level >= (2 if down else 4)
		await wait(0.1)
		if goes:
			await until(func() -> bool: return _here() == to and not game._travelling, 9.0)
		var hurt := game.body.injuries.size()
		var told: String = game.thought.text
		check("%s with %d: \"%s\", %s, %d injuries" % [called, level, words, _here(), hurt],
			_here() == (to if goes else from) and hurt == int(down and level == 2)
			and ("needs strength" in words) == not goes and ("hurt" in words) == (down and level == 2) and (goes or "takes strength %d" % (3 if down else 4) in told))


func _soldiers_ropes() -> void:
	game.building.army_rope = true
	var squad := game.squad
	game._show(Building.place("hall_26_north"))
	var rope := game.level.get_node("WindowRope") as ArmyRope
	for state: Array in [["a stranger", {}, Screening.Stage.NONE], ["known, no test", {day = game.clock.day}, Screening.Stage.DUE], ["test running", {day = game.clock.day}, Screening.Stage.WAITS], ["unclear", {day = game.clock.day}, Screening.Stage.AGAIN], ["positive", {day = game.clock.day}, Screening.Stage.POSITIVE], ["clean", {day = game.clock.day}, Screening.Stage.CLEAN]]:
		await until(func() -> bool: return game.survivor.is_free() and not game._travelling, 3.0)
		_strength(4)
		squad.cleared = state[1]
		squad.screening.stage = state[2]
		squad.screening._ready_at = game.traces.now() + 6.0
		game.survivor.place(rope.position.x)
		rope.use(game)
		await wait(0.2)
		check("up to the roof, %s: %s" % [state[0], "goes" if rope._busy else game.thought.text], rope._busy == (state[0] == "clean"))
	await until(func() -> bool: return _here() == "roof" and not game._travelling, 9.0)
	squad.screening.stage = Screening.Stage.DUE
	check("down again it is enough to be known", not squad.stops_at_rope(false) and squad.stops_at_rope(true))
	squad.screening.stage = Screening.Stage.CLEAN
	game.building.shaft_rope = true
	game.building.shaft_low = 23
	await _try("rope to the roof", "hall_26_north", "WindowRope", "roof", false)
	await _try("rope from the roof", "roof", "RoofRope", "hall_26_north", true)
	await _try("elevator shaft up", "hallway", "LookLift", "hall_26_north", false)
	await _try("elevator shaft down", "hallway", "LookLift", "hall_24_north", true, true)


func _node_of(place: String, kind: Variant) -> String:
	for node in game.place_called(Building.place(place)).get_children():
		if is_instance_of(node, kind) and not (node is Vent and node.kind != "drop"):
			return node.name
	return ""


func _hook_and_tin() -> void:
	game.building.hook_up = true
	await _try("hook up", "stairs_26", _node_of("stairs_26", HighVent), "site_west", false)
	await _try("hook down", "site_west", _node_of("site_west", HighVent), "stairs_26", true)
	game.building.duct_ropes["duct_24_east"] = true
	var ends := {}
	for duct: String in ["duct_24_east", "duct_25_east"]:
		for node in game.place_called(Building.place(duct)).get_children():
			if node is DuctRiser and node.shaft == "duct_24_east":
				ends[duct] = str(node.name)
	await _try("tin up", "duct_24_east", ends.duct_24_east, "duct_25_east", false)
	await _try("tin down", "duct_25_east", ends.duct_25_east, "duct_24_east", true)
	game.building.shafts["apt_2403"] = true
	await _try("shaft up", "apt_2403", _node_of("apt_2403", Shaft), "duct_25", false)
	var drop := ""
	for node in game.place_called(Building.place("duct_25")).get_children():
		if node is Vent and node.kind == "drop" and node.room == "apt_2403":
			drop = node.name
	game._show(Building.place("duct_25"))
	var vent := game.level.get_node(drop) as Vent
	_strength(1)
	check("with 1 the shaft can still be dropped down: %s" % vent.prompt(), vent.prompt() == "Drop down the shaft")
	_strength(2)
	vent.use(game)
	await until(func() -> bool: return _here() == "apt_2403" and not game._travelling, 5.0)
	check("with 2 the rope in it hurts", _here() == "apt_2403" and game.body.injuries.size() == 1)


## Whoever is brought to the helicopter needs no strength at all.
func _pulled() -> void:
	game._show(Building.place("hall_26_north"))
	_strength(1)
	game.squad.task = Squad.Task.ESCORT
	var rope := game.level.get_node("WindowRope") as ArmyRope
	check("pulled up: %s" % rope.prompt(), rope.prompt() == "Let them pull me up")
	game.squad.task = Squad.Task.AWAY


func _sheets() -> void:
	for level: int in [1, 2, 3, 4]:
		game.building.ropes = {"apt_2504": true}
		game.balcony_of = "apt_2504"
		game.resume(Game.BALCONY, 312.0)
		await wait(0.4)
		_strength(level)
		if level == 2:
			await wait(0.2)
			await picture("strength_2_down")
		await press(KEY_S)
		await wait(0.2)
		if level == 1:
			check("sheets with 1: %s" % game.thought.text, game.climb == null and "takes strength 3" in game.thought.text)
			continue
		check("sheets with %d: on the rope" % level, game.climb != null)
		game.climb.lower = 150.0
		await key(KEY_W, true)
		await wait(0.6)
		await key(KEY_W, false)
		check("on the way %s" % ("up works too" if level == 4 else "there is only down"), (game.climb.lower < 149.0) == (level == 4))
		game.climb.lower = Climb.DOWN - 5.0
		game.climb.grip = 1.0
		await key(KEY_S, true)
		await until(func() -> bool: return game.climb == null, 5.0)
		await key(KEY_S, false)
		await wait(0.5)
		check("down at 2404, %d injuries" % game.body.injuries.size(), game.balcony_of == "apt_2404" and game.body.injuries.size() == int(level == 2))
		game.thought.text = ""
		await press(KEY_W)
		await wait(0.2)
		if level == 3:
			await picture("strength_3_up")
		check("up again %s" % ("goes" if level == 4 else "is refused: " + game.thought.text), (game.climb != null) == (level == 4) and (level == 4 or "takes strength 4" in game.thought.text))


## From each end of a rope there has to be a way home that needs no rope, no key, no tool and no electricity.
func _ways_home() -> void:
	var walls := game.building
	walls.post_shut = false # bare hands and two days get through the furniture above floor 20, from below too
	walls.barricade_shut = false # the same with this one
	# Not the room below the roof: up the hook gets only who can climb down again, and the elevator and the roof door go both ways.
	var ends := {"roof": "pulled up by the soldiers"}
	for hall: Array in Building.SHAFT_AT.values():
		ends[hall[0]] = "elevator shaft"
	for room: String in Building.BELOW.values():
		ends[room] = "sheets"
	for drop: Array in Building.DROPS:
		ends[drop[0]] = "shaft"
	for riser: Array in Building.RISERS:
		for end: String in [riser[0], riser[2]]:
			if end.begins_with("duct"):
				ends[end] = "tin"
	for short: String in ends:
		if walls.post_shut and walls.floor_of(short) == 20: # nobody gets there before the furniture is gone
			continue
		var way := _way_home(walls, short)
		check("home from %s (%s): %s" % [short, ends[short], " > ".join(way)], not way.is_empty())


func _way_home(walls: Building, from: String) -> Array:
	var spots := [[from, -1.0, [from]]]
	var done := {}
	while spots:
		var spot: Array = spots.pop_front()
		var here: String = spot[0]
		if here in HOMEWARDS:
			return spot[2]
		var key_of := "%s %d" % [here, spot[1]]
		if done.has(key_of):
			continue
		done[key_of] = true
		var links := walls.ways(Building.place(here)).duplicate()
		if here == "roof":
			links = [[Building.place("escape_26"), 0.0, 270.0, Building.Way.STAIRS]] # its ladder can always be let down from there
		for way: Array in links:
			var there := Building.short(way[0])
			if spot[1] >= 0.0 and walls.is_barred(Building.place(here), spot[1], way[1]):
				continue
			if way[3] == Building.Way.RISER or Building.is_shaft(Building.place(here), way[0]) or here != "roof" and way[3] == Building.Way.STAIRS and _is_shut(walls, way, here):
				continue
			if way[3] == Building.Way.VENT and not _by_vent(walls, way, here, there):
				continue
			if way[3] == Building.Way.DOOR and walls.is_hall(Building.place(here)) and not _lets_in(here, there):
				continue
			spots.append([there, way[2], spot[2] + [there]])
	return []


func _is_shut(walls: Building, way: Array, here: String) -> bool:
	return walls._is_chained(way, Building.place(here)) and not (here == "stairs_low" and Building.short(way[0]) == "hall_24_south") # from below that one just opens


func _by_vent(walls: Building, way: Array, here: String, there: String) -> bool:
	var in_tin := Building.is_duct(Building.place(here))
	var state := walls._vent_state(there if in_tin else here, way)
	return state != "blocked" if in_tin else state in ["open", "loose"]


## With kicks, if it has to be.
func _lets_in(hall: String, room: String) -> bool:
	for node in game.place_called(Building.place(hall)).get_children():
		if node is LockedDoor and Building.short(node.leads_to) == room:
			return not node.locked or node.sturdy > 0
	return true
