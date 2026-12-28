extends "res://dev/flats.gd"
## Development only: the Mimic comes out of the broken elevator on floor 20 and climbs back up. After `--`: the folder for
## pictures, and `film` for one every 1/15 s of game time.

var film := OS.get_cmdline_user_args().has("film")


func _ready() -> void:
	SaveGame.file = "user://shaft_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	get_window().unfocusable = true
	Careers.next = {chosen = "office", seed = 77}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(0.4)
	game.clock.running = false
	for number: int in [20, 21]:
		game.building.live[number] = true
		for hall: String in Building.HALLS[number]:
			game.building.plugs[Building.place(hall)] = true
	for one: Folk in game.alife.alive().filter(func(some: Folk) -> bool: return film or not some is Officer):
		one.place = Building.place("hall_26_west")
	if film:
		await _film()
	else:
		_learns()
		await _goes()
		await _by_itself()
	print("DONE")
	get_tree().quit()


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.6)


func _put(hall: String, x: float) -> void:
	var it := game.mimic
	it.settle()
	it.place = Building.place(hall)
	it.x = x
	it._floor = game.building.floor_of(it.place)
	it.state = Mimic.State.ROAM


func _learns() -> void:
	var it := game.mimic
	var shaft := it.hunt.shaft
	_put("hall_21_north", 300.0)
	var to_20 := func() -> bool: return not it._route(it.place, it.x, ItsShaft.hall(20), 385.0).is_empty()
	check("no way down at first", not to_20.call())
	shaft._then = 0.0
	it.senses.notice("somebody", Building.place("hall_20_north"), 800.0, "heard")
	check("it takes somebody to be on 20", shaft._wants_down())
	game.clock.day = 2
	shaft._then = game.traces.now() - 40.0
	shaft.mind()
	check("too early on day 2 (%s)" % shaft.words(), not shaft.can)
	game.clock.day = 4
	it.senses.notice("somebody", Building.place("hall_20_north"), 800.0, "heard")
	shaft._then = game.traces.now() - 6.0
	shaft.mind()
	check("not after 6 hours", not shaft.can)
	shaft._then = game.traces.now() - 7.0
	shaft.mind()
	check("on day 4, after 13 hours (%s)" % shaft.words(), shaft.can and to_20.call())
	game.building.shaft_rope = true
	check("not while soldiers have their rope in there", not to_20.call())
	game.building.shaft_rope = false
	game.building.lift_at = 21
	check("not past the cabin", not to_20.call())
	game.building.lift_at = 24
	check("people still get nowhere", Walking.find(game, Building.place("hall_21_north"), 400.0, ItsShaft.hall(20), 400.0, [Walking.LIFT]).is_empty())
	check("nor anybody else who asks the building", game.building.route(Building.place("hall_21_north"), 400.0, ItsShaft.hall(20), 400.0).is_empty())


func _goes() -> void:
	var it := game.mimic
	var shaft := it.hunt.shaft
	await go("hall_20_north", 1500.0)
	var officer: Folk = game.alife.alive().filter(func(some: Folk) -> bool: return some is Officer)[0]
	officer.place = ItsShaft.hall(20) # behind the steel door of their base they hear nothing of it
	officer.x = 1000.0
	_put("hall_21_north", 600.0)
	it.set_process(false)
	var hidden := 0.0
	var time := 0.0
	var warned := false
	while it.place != ItsShaft.hall(20) or shaft.is_on():
		if shaft.is_on():
			if shaft.do(0.05) and shaft.is_hidden():
				hidden += 0.05
			warned = warned or not game.alife.grille_watch.at.is_empty()
		else:
			it._move(700.0, ItsShaft.hall(20), 80.0, 0.05)
		time += 0.05
		if time > 60.0:
			break
	check("it gets down (%.1f s, %s at %.0f)" % [time, it.place, it.x], it.place == ItsShaft.hall(20) and it._floor == 20)
	check("hidden in the shaft for a while (%.1f s)" % hidden, hidden > 14.0 and hidden < 22.0)
	check("an officer in the hall is warned by the noise", warned)
	check("the doors stay open", shaft.has_come)
	check("not again for three days", not is_way_from_21())
	check("but back up", not it._route(it.place, it.x, Building.place("hall_21_north"), 700.0).is_empty())
	var kept := shaft.to_save()
	shaft.from_save(kept)
	check("a save knows it", shaft.can and shaft.has_come)
	time = 0.0
	while it.place != Building.place("hall_21_north") or shaft.is_on():
		if not shaft.do(0.05) and it.place != Building.place("hall_21_north"):
			it._move(700.0, Building.place("hall_21_north"), 80.0, 0.05)
		time += 0.05
		if time > 60.0:
			break
	check("it gets up again (%.1f s, %s)" % [time, it.place], it.place == Building.place("hall_21_north"))


## With nobody helping it: it sets out, climbs down, looks round on 20 and comes back up in the end.
func _by_itself() -> void:
	var it := game.mimic
	var shaft := it.hunt.shaft
	await go("hall_26_west", 300.0)
	_put("hall_21_north", 300.0)
	shaft.next_at = 0.0
	it.senses.notice("somebody", Building.place("hall_20_north"), 800.0, "heard")
	var tries := 0
	while not shaft.sets_out() and tries < 100:
		tries += 1
	check("it sets out for 20 (%d)" % tries, tries < 100)
	it.set_process(true)
	Engine.time_scale = 8.0
	check("it gets there", await until(func() -> bool: return it.place == ItsShaft.hall(20) and not shaft.is_on(), 60.0))
	it._visit = 0.0
	it._floor = it.lives_on
	it.state = Mimic.State.LEAVE
	check("and home again (%s, %s)" % [it.place, Mimic.State.keys()[it.state]], await until(func() -> bool: return it.place == ItsShaft.hall(21) and not shaft.is_on(), 60.0))
	Engine.time_scale = 1.0


func is_way_from_21() -> bool:
	var it := game.mimic
	var was := it.place
	it.place = Building.place("hall_21_north")
	var way := it.hunt.shaft.is_way()
	it.place = was
	return way


## Frame by frame, so that it runs evenly however slowly the pictures come. Run it with --fixed-fps 15.
func _film() -> void:
	var it := game.mimic
	var shaft := it.hunt.shaft
	var number := 0
	var goes_up := OS.get_cmdline_user_args().has("up")
	await go("hall_21_north" if goes_up else "hall_20_north", 520.0 if goes_up else 250.0)
	game.survivor.facing = 1.0
	_put("hall_21_north" if goes_up else "hall_20_north", 665.0 if goes_up else 385.0)
	it.set_process(false)
	shaft.can = true
	if goes_up:
		shaft.begin()
	else:
		shaft.at = 20
		shaft.step = ItsShaft.Step.CLIMBS
		shaft.time = ItsShaft.CLIMBS - 1.5
	for i in 190:
		if i < 175 and shaft.is_on() and (not goes_up or shaft.step == ItsShaft.Step.IN):
			shaft.do(1.0 / 15.0)
		elif goes_up:
			break
		else:
			it._play("idle")
			it._time += 1.0 / 15.0
			it._show()
		await get_tree().process_frame
		await picture("film_%03d" % number)
		number += 1
