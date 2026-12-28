extends "res://dev/navy.gd"
## Development only: Reyes at work: which pictures belong to which work, and that she tends to the helicopter by day while
## nothing is near. After `--`: a folder for pictures, or "film" to only play it for `--write-movie`.

var her: Pilot


func _ready() -> void:
	SaveGame.file = "user://pilot_works_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	her = squad.pilot
	await wait(0.4)
	seed(7)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, game.alife, mimic]:
		one.set_process(false)
	at(7, 12.0)
	away()
	await go("roof", squad.door_x())
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = 7}
	if "film" in OS.get_cmdline_user_args():
		await _works("tail", squad.door_x() + Pilot.TAIL_AT, "fix", 6.0)
		await _works("wheel", squad.door_x() + Pilot.WHEEL_AT, "work", 5.0)
		squad.supplies.step = Supplies.Step.LOADS
		await _works("loads", squad.door_x() + Supplies.LOADS_AT, "load", 6.0)
		get_tree().quit()
		return
	await _works("tail", squad.door_x() + Pilot.TAIL_AT, "fix")
	await _works("wheel", squad.door_x() + Pilot.WHEEL_AT, "work")
	squad.task = Squad.Task.CAMP
	game.clock.hour = 17.8
	await wait(5.5) # until the fire is up
	her._lit_on = 7
	await _works("fire", RoofCamp.FIRE_AT + 40.0, "load", 2.0, -1.0)
	game.clock.hour = 12.0
	squad.supplies.step = Supplies.Step.LOADS
	await _works("loads", squad.door_x() + Supplies.LOADS_AT, "load")
	squad.supplies.step = Supplies.Step.THERE
	await _at_the_table()
	squad.supplies.step = Supplies.Step.NONE
	_by_herself()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _works(called: String, x: float, clip: String, seconds := 2.0, side := 1.0) -> void:
	game.survivor.place(x - 90.0 * side)
	her.enter(Squad.ROOF, x)
	her.start(Soldier.Does.STANDS)
	her.show_himself(0.01)
	her.start(Soldier.Does.WORKS)
	her.facing = side
	await _shows(seconds)
	check("%s: she works with %s" % [called, her._clip], her._clip == clip)
	check("%s: she looks at it" % called, her._body.flip_h == ((side < 0.0) != (clip in Soldier.LOOKS_BACK)))
	await picture("reyes_" + called)


func _shows(seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		seconds -= delta
		her._time += delta
		her._for += delta
		her.show_himself(delta)


func _at_the_table() -> void:
	game.building.camp = true
	game.building.checkpoint = true
	squad.task = Squad.Task.CHECKPOINT
	var number := squad.rests_on()
	var there := Checkpoint.of(number)
	var x := Checkpoint.table_x(number) + Supplies.STANDS_AT
	game._show(there[0])
	game.level.set_power(true)
	game.survivor.place(x - 150.0)
	game.survivor.facing = 1.0
	await wait(0.9)
	her.enter(there[0], x)
	her.start(Soldier.Does.WORKS)
	her.facing = -1.0
	await _shows(2.0)
	check("at the checkpoint she works with %s" % her._clip, her._clip == "load")
	await picture("reyes_table")


## Four hours of a quiet day, then of a night, and then with something about.
func _by_herself() -> void:
	at(7, 11.0)
	her.enter(Squad.ROOF, squad.door_x() - 120.0)
	her.resupply()
	var day := _spends()
	check("by day she looks after the helicopter at the tail and at the wheel: %s" % day, day.fix > 0.0 and day.work > 0.0)
	check("but most of the time she keeps watch", day.fix + day.work < 0.4)
	game.clock.hour = 20.5
	her._lit_on = game.clock.day
	her.start(Soldier.Does.STANDS)
	var night := _spends()
	check("not in the dark: %s" % night, night.fix + night.work == 0.0)
	game.clock.hour = 12.0
	her._turn = Pilot.TENDS_EVERY - 1
	her._beat = 0.0
	her._to_break = Pilot.WORKS
	her.needs.levels.water = 1.0
	her.needs.levels.food = 1.0
	for i in 130: # shorter than her shortest turn
		if her.does == Soldier.Does.WORKS:
			break
		her._time += 0.1
		her._for += 0.1
		her.have_day(0.1, false)
	check("she is at it: %s" % Soldier.Does.keys()[her.does], her.does == Soldier.Does.WORKS and her.is_tending())
	her.have_day(0.1, true)
	check("she drops it in danger: %s" % Soldier.Does.keys()[her.does], her.does != Soldier.Does.WORKS)


func _spends() -> Dictionary:
	var spent := {fix = 0.0, work = 0.0, load = 0.0}
	for i in 9000:
		her._for += 0.1
		her._time += 0.1
		her.have_day(0.1, false)
		if her.does in [Soldier.Does.DRINKS, Soldier.Does.EATS]: # nobody ends a meal here
			her.needs.levels.water = 1.0
			her.needs.levels.food = 1.0
			her.start(Soldier.Does.STANDS)
		if her.does == Soldier.Does.WORKS:
			spent[her.work_clip()] += 1.0 / 9000.0
	return spent
