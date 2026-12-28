extends "res://dev/plugs.gd"
## Development only: the light of a floor from the generator to the last lamp, whoever sees to it, and that every place shows it,
## also one that nobody is in and one that is only watched. Officers: `dev/police.tscn -- lights`, soldiers: `dev/puddle.tscn -- lamps`.
## After `--`: a part to run only that, or a folder for pictures.

const LIGHTS := ["everywhere", "watched", "far_box", "links", "resident_light", "hall_light", "home_blinds", "visits", "board", "remarks", "change", "panel"]


func _checks() -> Array:
	return LIGHTS


func _plug(hall: String, on: bool) -> JunctionBox:
	var box := game.place_called(Building.place(hall)).get_node("JunctionBox") as JunctionBox
	if box.plug != on:
		if on:
			box.repair(game)
		else:
			box.set_on(false)
	return box


## Whether the lamps of a place burn as far as current goes: the place itself and each of its lamps.
func _is_fed(room: String) -> bool:
	var place := game.place_called(Building.place(room))
	return place.power and place.get_children().all(func(node: Node) -> bool: return not node is PixelLight or node.powered)


func _dark_lamps(room: String) -> Array:
	return game.place_called(Building.place(room)).get_children().filter(func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.leaves_dark()).map(func(node: Node) -> String: return str(node.name))


func _everywhere() -> void:
	_stands_still(23)
	_plug("hall_23_south", true)
	var home := game.place_called(Building.place("apt_2303"))
	var hall := Building.short(game.building.section_of(Building.place("apt_2303")))
	_plug(hall, true)
	check("all dark while the generator stands", not _is_fed(hall) and not home.power)
	_runs(23)
	check("places that were made before get light at once", _is_fed(hall) and _is_fed("apt_2303"))
	_plug(hall, false)
	check("without its plug a hall and its flats go dark, the next hall does not", not _is_fed(hall) and not _is_fed("apt_2303"))
	_plug(hall, true)
	game.mains.break_at_once(MainPower.cabinet_for(23))
	check("a broken cabinet takes the floor", not _is_fed(hall) and not game.building.live[23] and game.building.live[25])
	game.mains.mend(MainPower.cabinet_for(23))
	check("and gives it back", _is_fed(hall))


## Somebody is watched on a floor whose light comes on, while the survivor is somewhere else.
func _watched() -> void:
	_stands_still(23)
	_plug("hall_23_south", true)
	var one := one_who("settles", "hall_23_south", 500.0)
	game.resume(Building.place("hall_25_south"), 500.0)
	game.spectator.follow(one)
	await wait(0.3)
	check("it shows their hall, dark", game.spectator.shown_place() == one.place and not _is_fed("hall_23_south"))
	_runs(23)
	await wait(0.2)
	check("the lamps come on in the picture", _is_fed("hall_23_south") and game.place_called(one.place).is_inside_tree())
	_engine_of(23).stop()
	await wait(0.2)
	check("and go out again", not _is_fed("hall_23_south"))
	game.spectator.stop()
	await wait(0.2)
	check("back again it is as bright as it was", game.level.is_inside_tree() and game.level.power == game.building.has_power(game.level.scene_file_path))


## A plug that goes in somewhere else is no light where I am.
func _far_box() -> void:
	game.resume(Building.place("hall_25_south"), 500.0)
	mimic.state = Mimic.State.ROAM
	mimic.place = Building.place("hall_25_south")
	mimic.x = 700.0
	mimic.calm = 0.0
	mimic.roused = 0.0
	_plug("hall_23_south", false)
	_runs(23)
	_plug("hall_23_south", true)
	check("the Mimic beside me does not turn round for a box on another floor (%.2f)" % mimic.roused, mimic.roused < 0.1)
	mimic.state = Mimic.State.AWAY


## Every lamp on the ceiling of a place hangs on a switch, so that somebody can turn it on.
func _links() -> void:
	var loose := []
	for room: String in Building.ROOMS.keys() + Building.HALLS.values().reduce(func(all: Array, some: Array) -> Array: return all + some, []):
		if not ResourceLoader.exists(Building.place(room)) and not Flats.make(Building.place(room)):
			continue
		var place := game.place_called(Building.place(room))
		var held := {}
		for node: Node in place.get_children():
			if node is LightSwitch:
				for path: NodePath in node.lights:
					held[node.get_node(path)] = true
		for node: Node in place.get_children():
			if node is PixelLight and node.kind == PixelLight.Kind.LAMP and node.needs_power and not node.switched_on and not held.has(node):
				loose.append("%s %s" % [room, node.name])
	check("every lamp that is off can be switched on %s" % [loose], loose.is_empty())


## They only turn on what they need to see, and put it out before they sleep.
func _has_light(room: String) -> bool:
	return _is_fed(room) and game.place_called(Building.place(room)).get_children().any(func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.is_on())


## From a dead floor to lamps at home, all by themselves.
func _resident_light() -> void:
	var one := _dark_floor(23, "apt_2303")
	one.gets("spark_plug")
	game.clock.hour = 19.0
	for node: Node in game.place_called(Building.place("apt_2303")).get_children():
		if node is LightSwitch:
			node.turn(false)
	var did := _by_themselves(one, 900.0, func() -> bool: return _engine_of(23).running and _has_light("apt_2303"))
	check("somebody on 23 starts the generator and has light at home: %s, still dark %s" % [did, _dark_lamps("apt_2303")], _engine_of(23).running and _has_light("apt_2303"))


func _hall_light() -> void:
	var one := _dark_floor(23, "apt_2303")
	_runs(23)
	var hall := Building.short(game.building.section_of(Building.place("apt_2303")))
	var press := game.place_called(Building.place(hall)).get_node("LightSwitch") as LightSwitch
	(press.get_node(press.lights[0]) as PixelLight).switched_on = true
	(press.get_node(press.lights[-1]) as PixelLight).switched_on = false
	one.enter(Building.place(hall), press.position.x - 150.0)
	check("they press the switch although some lamps burn", do(one, "light") and _dark_lamps(hall).is_empty())
	press.turn(false)


func _blinds_of(room: String) -> Array:
	return game.place_called(Building.place(room)).get_children().filter(func(node: Node) -> bool: return node is WindowBlinds)


func _home_blinds() -> void:
	var one := one_who("settles", "apt_2303", 700.0, {}, "apt_2303")
	game.clock.hour = 11.0
	var all := _blinds_of("apt_2303")
	for node: WindowBlinds in all:
		node.raised = false
	for i in all.size():
		one.living().band.home = "apt_2303" # they may think of leaving in between
		do(one, "light")
	check("by day they pull up the blinds at home (%d)" % all.size(), all.all(func(node: WindowBlinds) -> bool: return node.raised))
	game.clock.hour = 21.0
	for i in all.size():
		one.living().band.home = "apt_2303" # they may think of leaving in between
		do(one, "light")
	check("and let them down at night (%.1f, %s)" % [game.clock.night(), all.map(func(node: WindowBlinds) -> bool: return node.raised)], all.all(func(node: WindowBlinds) -> bool: return not node.raised))


## In a flat of somebody else.
func _visits() -> void:
	var one := one_who("settles", "apt_2403", 700.0, {}, "apt_2303")
	var all := _blinds_of("apt_2403")
	for node: WindowBlinds in all:
		node.raised = false
	game.clock.hour = 11.0
	for i in all.size():
		do(one, "let_light_in")
	check("whoever searches a flat opens the blinds first (%d)" % all.size(), all.size() > 0 and all.all(func(node: WindowBlinds) -> bool: return node.raised))
	game.clock.hour = 21.0
	check("not at night", Deeds.of("let_light_in").plan(one.living(), one).is_empty())
	one.enter(Building.place(Flats.HOME), 700.0)
	game.clock.hour = 11.0
	check("my own stay as they are", Deeds.of("let_light_in").plan(one.living(), one).is_empty())


func _board() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	_runs(25)
	_runs(21)
	game.mains.break_at_once(MainPower.cabinet_for(21))
	var on := GeneratorPanel.row(game, 25)
	var cut := GeneratorPanel.row(game, 21)
	var off := GeneratorPanel.row(game, 23)
	check("25 runs and gets light", on.runs and on.lit and on.carries)
	check("21 runs, but its cabinet is broken", cut.runs and not cut.carries and not cut.lit)
	check("23 stands still", not off.runs and not off.lit)
	game.clock.day += 1
	check("the hour meter counts (%s)" % GeneratorPanel.meter(GeneratorPanel.row(game, 25).hours), GeneratorPanel.meter(GeneratorPanel.row(game, 25).hours) == "Running 24 h")
	var kept := game.mains.to_save()
	game.mains.from_save(JSON.parse_string(JSON.stringify(kept)))
	check("and is saved", GeneratorPanel.meter(GeneratorPanel.row(game, 25).hours) == "Running 24 h")


func _in_room(x := 1300.0) -> Civilian:
	return one_who("settles", MainPower.ROOM, x, {cares = true}, "apt_2303")


func _remarks() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	_runs(25)
	_runs(23)
	game.mains.remarks = BoardRemarks.new()
	game.mains.remarks.setup(game)
	var one := _in_room()
	one.living().done_at.erase("hum 25")
	for i in 60:
		game.mains.remarks.update(0.1)
	check("whoever comes in knows then what runs", not one.living().is_due("hum 25", 1.0) and one.living().is_due("hum 22", 1.0))
	check("and says something about it", game.mains.remarks._said == [25, 23])
	var lines := {}
	for i in 60:
		lines[BoardRemarks.line(game, one, [25, 23])] = true
	print("      ", lines.keys())
	check("only what the board shows", lines.keys().all(func(line: String) -> bool: return "25" in line or "23" in line))
	var far := _in_room(150.0)
	for i in 60:
		game.mains.remarks.update(0.1)
	check("nobody reads it from the door", not game.mains.remarks._read.has(far.id_of()))


func _change() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	_runs(25)
	var one := _in_room()
	check("they see one go out: %s" % BoardRemarks.line(game, one, [25], [25, 23]), "23" in BoardRemarks.line(game, one, [25], [25, 23]))
	check("and one come on: %s" % BoardRemarks.line(game, one, [25, 20], [25]), "20" in BoardRemarks.line(game, one, [25, 20], [25]))
	check("nothing runs: %s" % BoardRemarks.line(game, one, []), BoardRemarks.line(game, one, []) != "")
	check("all run: %s" % BoardRemarks.line(game, one, MainBoard.FLOORS), BoardRemarks.line(game, one, MainBoard.FLOORS) != "")


## Up close, for pictures as well.
func _panel() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	for number: int in [26, 25, 23, 20]:
		_runs(number)
	game.mains.since[25] = game.traces.now() - 75.0
	game.mains.since[20] = game.traces.now() - 31.0
	game.mains.since[23] = game.traces.now() - 6.0
	game.mains.break_at_once(MainPower.cabinet_for(20))
	game.resume(MainPower.path(), 1310.0)
	await wait(0.6)
	var one := _in_room(1400.0)
	one.start(Soldier.Does.STANDS)
	(game.level.get_node("MainBoard") as MainBoard).use(game)
	await wait(0.4)
	check("it opens", game.get_children().any(func(node: Node) -> bool: return node is GeneratorPanel))
	game.mains.remarks._quiet = 0.0
	game.mains.remarks._said_at = -INF
	game.mains.remarks._say(one, BoardRemarks.running(game), null)
	await wait(0.8)
	await picture("panel")
	if DisplayServer.get_name() != "headless":
		game.resume(Building.place("apt_2406"), 1090.0)
		await wait(0.8)
		await picture("switch_2406")
