extends "res://dev/flats.gd"
## Development only: the main electrical room on floor 26. What each cabinet carries, the board with a lamp for each floor,
## repairs by the survivor and a soldier, the Mimic that looks for the room and breaks it, and what is saved. `-- <folder or ->`, and one part: `room mains board repair mimic light others sleep kept`.

const PARTS := ["room", "mains", "board", "repair", "mimic", "light", "others", "sleep", "kept"]
var mains: MainPower
var it: Mimic


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.2)


func _begin() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	mains = game.mains
	it = game.mimic
	it.set_process(false)
	it.state = Mimic.State.AWAY
	game.clock.running = false


func _ready() -> void:
	SaveGame.file = "user://main_power_%d_test.save" % OS.get_process_id()
	Menu.shown = true
	var only := OS.get_cmdline_user_args().slice(1)
	for part: String in PARTS:
		if only and not part in only:
			continue
		await _begin()
		print("-- ", part)
		await call("_" + part)
		remove_child(game)
		game.free()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _lit() -> Array:
	return game.building.live.keys().filter(func(one: int) -> bool: return game.building.live[one])


func _start(number: int) -> void:
	game.building.generator_of(number).start_for(game, Building.place(Building.GENERATORS[number][0]))


func _room() -> void:
	await go("hall_26_west", 934.0)
	await picture("door")
	(game.level.get_node("ToMachine") as RoomDoor).use(game)
	check("one gets in", await until(func() -> bool: return game.level.scene_file_path == MainPower.path() and game.survivor.is_free(), 8.0))
	check("three cabinets, each its own", [0, 1, 2].all(func(which: int) -> bool: return mains.cabinet(which) != null and mains.cabinet(which).number == which))
	_start(26)
	for x: int in [300, 610, 960, 1330, 1620]:
		game.survivor.place(x)
		await wait(0.3)
		await picture("room_%d" % x)
	mains.blows = [0, 0, MainPower.BLOWS]
	mains._changed()
	mains._show(2, false)
	game.survivor.place(960)
	await wait(0.3)
	await picture("broken_lit")
	mains.blows = [MainPower.BLOWS, 4, 0]
	mains._changed()
	game.flashlight.on = true
	mains._show(0, false)
	mains._show(1, false)
	game.survivor.place(610)
	await wait(0.3)
	await picture("broken")
	var hall := "hall_26_north"
	check("others find the way", not game.building.route(Building.place(hall), 800.0, MainPower.path(), 1500.0).is_empty())


func _mains() -> void:
	check("only floor 25 has light at the start (%s)" % [_lit()], _lit() == [25])
	for number: int in Building.GENERATORS:
		if number != 25:
			_start(number)
	var all := _lit()
	check("with its generator every floor has (%s)" % [all], all.size() == Building.GENERATORS.size())
	for which in 3:
		mains.break_at_once(which)
		check("without cabinet %d its floors are dark (%s)" % [which, _lit()], _lit() == all.filter(func(number: int) -> bool: return MainPower.cabinet_for(number) > which))
	check("the elevator runs on the generator alone, but for 26", game.building.moves_lift(25) and not game.building.moves_lift(26))
	mains.mend(0)
	check("repaired, 26 and 25 have power", _lit() == [26, 25] and game.building.moves_lift(26))


## The board with a lamp for each floor.
func _board() -> void:
	await go(MainPower.ROOM, 1330.0)
	var board := game.level.get_node("MainBoard") as MainBoard
	check("a lamp burns for the one generator that runs %s" % [BoardRemarks.running(game)], BoardRemarks.running(game) == [25])
	_start(26)
	await wait(0.3)
	check("and for the next (%s)" % [board._shown], board._shown == [true, true, false, false, false, false, false])
	await picture("board")
	game.blackout.begin()
	await until(func() -> bool: return not game.water_works, 6.0)
	check("the explosion takes no power (%s)" % [_lit()], _lit() == [26, 25])


func _repair() -> void:
	_start(23)
	mains.break_at_once(1)
	await go(MainPower.ROOM, 730.0)
	var one := mains.cabinet(1)
	one.use(game)
	check("without parts it says so (%s)" % game.thought.text, "scrap" in game.thought.text and not Handwork.is_going_on())
	game.inventory.pockets[0] = Item.new("electric_scrap")
	await until(is_ready)
	one.use(game)
	check("it begins", Handwork.is_going_on())
	await wait(0.5)
	await picture("work")
	await key(KEY_E, true)
	check("held, it gets done", await until(func() -> bool: return not mains.is_broken(1), 14.0))
	await key(KEY_E, false)
	check("the part is used up and floor 23 is lit again", not game.inventory.has("electric_scrap") and game.building.live[23])


## Lets it live without the picture. True once `done`.
func live(seconds: float, done: Callable) -> bool:
	var end := seconds
	while end > 0.0:
		for i in 6:
			game.clock.advance(0.05 / game.clock.seconds_per_hour)
			it._live(0.05)
			game.converts.turning.stop_all() if game.converts.turning.has_method("stop_all") else null
			end -= 0.05
			if done.call():
				return true
		await get_tree().process_frame
	return false


func _stands(where: String, x: float) -> void:
	it.state = Mimic.State.ROAM
	it.place = Building.place(where)
	it.x = x
	it._floor = game.building.floor_of(it.place)
	it.calm = 0.0


func _mimic() -> void:
	await go("office_apartment", 1290.0)
	game.clock.day = 2
	game.clock.hour = 21.0
	_stands("hall_23_north", 600.0)
	var plan := it.sabotage
	plan.next_at = INF # the clock was turned since
	await live(0.5, func() -> bool: return false)
	var first := plan.next_at - game.traces.now()
	check("it goes in five to seven days (%.0f hours)" % first, first > 119.0 and first < 169.0 and not plan.wants() and not plan.knows_room)
	plan.spite = 1.0
	check("not on the second day, whatever it feels", not plan.wants())
	game.clock.day = 5
	plan.last_kill = game.traces.now()
	check("later light alone is enough", plan.wants())
	plan.spite = 0.0
	check("without a reason it waits", not plan.wants())
	plan.last_kill = game.traces.now() - 50.0
	check("two days without a kill are a reason", plan.wants())
	var trail := []
	var heard := [0]
	var began := await live(5.0, func() -> bool: return it.state == Mimic.State.WRECK)
	check("it sets out from floor 23", began)
	var found := await live(500.0, func() -> bool:
		if trail.is_empty() or trail[-1] != Building.short(it.place):
			trail.append(Building.short(it.place))
		return plan.knows_room)
	check("it looks for the room and finds it, by way of %s" % [trail], found)
	var power := game.level.power
	var sagged := [0.0]
	var broke := await live(300.0, func() -> bool:
		sagged[0] = maxf(sagged[0], 0.0 if mains._sags == INF else 1.0)
		return mains.is_broken(0) or it.state != Mimic.State.WRECK)
	check("it breaks one cabinet (in %s, %s)" % [Building.short(it.place), Mimic.State.keys()[it.state]], broke and mains.is_broken(0))
	check("at home the lamps sag and then go out, and one is told (%s)" % game.thought.text, power and sagged[0] > 0.1 and not game.level.power and "floor 26" in game.thought.text)
	var all := await live(200.0, func() -> bool: return mains.whole().is_empty() and it.state != Mimic.State.WRECK)
	check("then the others, and it leaves", all and not plan.is_on and _lit() == [])
	var next := plan.next_at - game.traces.now()
	check("the next time is days away (%.0f hours)" % next, next > 119.0 and next < 169.0)
	var home := await live(500.0, func() -> bool: return game.building.floor_of(it.place) == it.lives_on)
	check("and it goes home (%s)" % Building.short(it.place), home)


func _light() -> void:
	await go(MainPower.ROOM, 700.0)
	_stands(MainPower.ROOM, 420.0)
	game.clock.day = 6
	it.sabotage.next_at = game.traces.now()
	it.sabotage.begin()
	await picture("at_it")
	mains.strike(0)
	it.sabotage.feels_light()
	check("one beam does not stop it", it.sabotage.is_on)
	it.sabotage.feels_light()
	check("the second does", not it.sabotage.is_on and mains.whole().size() == 3 and it.sabotage.next_at > game.traces.now() + 11.0)
	it.set_process(true)
	_stands(MainPower.ROOM, 420.0)
	it.calm = 0.0
	game.survivor.place(1100.0)
	_start(26)
	it.sabotage.begin()
	await wait(3.6)
	await picture("beats")


func _others() -> void:
	for which in 3:
		mains.break_at_once(which)
	var man: Soldier = null
	var squad := game.squad
	for one in squad.men:
		man = one
		break
	if man == null and squad.has_method("arrive"):
		squad.call("arrive")
		man = squad.men[0] if squad.men else null
	if man:
		man.start(Soldier.Does.STANDS)
		man.enter(Building.place("hall_26_west"), 500.0)
		var done := [false]
		for i in 6000:
			game.clock.advance(0.05 / game.clock.seconds_per_hour)
			man.live(0.05)
			if squad.sweep.mends_mains(man, 0.05):
				done[0] = true
				break
		check("a soldier repairs all three and comes out (%s)" % Building.short(man.place), done[0] and mains.broken().is_empty() and man.place == Building.place("hall_26_west"))
	else:
		check("there is a soldier", false)


func _sleep() -> void:
	await go("office_apartment", 1290.0)
	game.clock.day = 6
	_stands("hall_23_north", 600.0)
	await live(0.2, func() -> bool: return false)
	it.sabotage.next_at = game.traces.now() + 3.0
	game.clock.advance(8.0)
	var dark := it.sabotage.pass_hours(8.0)
	check("while one sleeps it happens too", dark and not game.level.power and it.sabotage.knows_room)


func _kept() -> void:
	mains.break_at_once(2)
	it.sabotage.spite = 0.5
	it.sabotage.next_at = 321.0
	check("saved", SaveGame.write(game))
	remove_child(game)
	game.free()
	SaveGame.pending = SaveGame.read()
	await _begin()
	check("opened again, all of it is as it was", mains.is_broken(2) and it.sabotage.next_at == 321.0 and absf(it.sabotage.spite - 0.5) < 0.01 and _lit() == [25])
