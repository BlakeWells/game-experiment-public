extends "res://dev/points.gd"
## Development only: the two soldiers and what they do when nobody looks. Time is stepped through by hand, so that
## days pass in seconds. After `--`: "search", "contact", "rest", "steps", "spy" or a folder for pictures.

const STEP := 0.05
var squad: Squad
var mimic: Mimic


func _ready() -> void:
	SaveGame.file = "user://soldiers_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else "search"
	if what in ["search", "contact", "rest", "steps", "spy"]:
		seed(5)
		game.clock.running = false
		squad.set_process(false)
		game.flight.set_process(false)
		game.factions.set_process(false)
		mimic.set_process(false)
		await call("_" + what)
	else:
		await _pictures()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Lets `seconds` go by, or fewer when `until` is true.
func run(seconds: float, until := Callable()) -> float:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(STEP / 180.0)
		mimic._live(STEP)
		game.flight._process(STEP)
		squad._process(STEP)
		game.alife.its_sight.take(STEP)
		game.alife.teams.run(STEP)
		gone += STEP
		if until.is_valid() and until.call():
			break
	return gone


func open_stairs() -> void:
	game.building.chained = false
	game.building.hook_up = true
	game.building.roof_open = true
	var gate := game.place_called(Building.place("stairs_25")).get_node("ChainGate") as StairGate
	gate.locked = false
	gate.is_open = true
	gate.amount = 1.0


func at(day: int, hour: float) -> void:
	game.clock.day = day
	game.clock.hour = hour
	squad._last = -1.0
	squad._go(Squad.Task.AWAY)
	squad._back_at = 0.0
	game.flight.broken = false
	game.flight._back_at = 0.0
	game.flight._not_before = 0.0
	game.flight.stay(Flight.STAYS)
	game.flight._held_until = 0.0
	game.flight._last = -1.0
	game.flight.begins = true
	game.flight._go(Flight.State.LANDED)
	run(0.2)


func _search() -> void:
	game.building.chained = true
	game.building.escape_shut = true
	at(14, 8.5)
	run(1400.0, func() -> bool: return squad.task == Squad.Task.SEARCH)
	check("on day 14 they set out", squad.task == Squad.Task.SEARCH)
	run(800.0, func() -> bool: return squad.task == Squad.Task.CAMP)
	run(120.0, func() -> bool: return squad.task == Squad.Task.CAMP and squad.sweep.box_to_mend(26) == null)
	check("they make their camp and start the generator", squad.is_waiting() and game.building.camp and game.building.has_power(Building.place("hall_26_north")))
	squad.sweep.floors = Sweep.FLOORS.duplicate()
	squad.sweep._next_at = game.traces.now() + 40.0
	squad.knocked.clear()
	var places := {}
	var low := 1.0
	var gone := 0.0
	while gone < 200.0 and squad.task == Squad.Task.CAMP:
		gone += run(0.5)
		for man in squad.men:
			places[Building.short(man.place)] = true
			low = minf(low, man.needs.levels.values().min())
	check("and stay there (%d s)" % gone, not squad.men.any(func(man: Soldier) -> bool: return man.place == Squad.ROOF))
	check("no need of theirs got low", low > 0.4)
	squad.come_to("apt_2504")
	var knocks := false
	gone = 0.0
	while (squad.task != Squad.Task.CHECKPOINT or squad.knocked.is_empty()) and gone < 500.0:
		gone += run(0.5)
		knocks = knocks or squad._door == "apt_2504" and squad.leader().does == Soldier.Does.LISTENS
	print("      %d s, doors %s, chained %s, knocks %s, in %s" % [gone, squad.knocked, game.building.chained, knocks, squad.men[0].place])
	check("they rope down the shaft to whoever answered", knocks and game.building.chained)
	check("nobody shows a card there: they wait at their table", squad.task == Squad.Task.CHECKPOINT and game.building.checkpoint and squad.knocked.has("apt_2504"))
	run(8.0)
	squad._post_until = game.traces.now()
	run(800.0, func() -> bool: return squad.task == Squad.Task.CAMP)
	check("for some hours, then they go back up", not game.building.checkpoint and squad.task == Squad.Task.CAMP and not game.building.shaft_rope)
	game.flight.stay(1.5) # the evening of the third day
	run(900.0, func() -> bool: return squad.task in [Squad.Task.AWAY, Squad.Task.POST])
	check("in the evening they take it all along", not game.building.camp and not game.building.army_rope and squad.men.all(func(man: Soldier) -> bool: return man.place == Squad.ROOF or not man.is_out()))


## For the next turn of a test only: everybody is alive again.
func back_to_life() -> void:
	mimic.hurt_until = 0.0
	mimic.wounds = 0.0
	mimic.calm = 0.0
	squad.men.clear()
	squad.fallen.clear()
	squad._held = null
	for man in squad._all:
		man.does = Soldier.Does.ABOARD
		man.needs.levels.health = 1.0
		man.comes_to = 0.0
		man.resupply()
		squad.men.append(man)
	squad.pilot.does = Soldier.Does.ABOARD


func _contact() -> void:
	var won := 0
	var missed := 0
	var died := [0, 0]
	var fled := 0
	var held := 0
	var flown := 0
	var times := []
	for turn in 16:
		mimic.abilities = {"charge": true} if turn >= 8 else {}
		mimic.wounds = 0.0
		mimic._beaten = false
		mimic._broke_off = false
		mimic.hurt_until = 0.0
		back_to_life()
		open_stairs()
		mimic._angry_at_men = 0.0
		mimic._with_men = 0.0
		mimic.settle() # not where they land
		at(14, 10.0)
		for man in squad.men:
			man.needs.levels.health = 1.0
		squad._rest_until = 0.0
		mimic.settle()
		mimic.place = Building.place("hall_24_east")
		run(0.1)
		var hall: String = ["hall_26_north", "hall_25_west", "hall_26_west", "stairs_25"][turn % 4]
		run(40.0, func() -> bool: return squad.task == Squad.Task.SEARCH)
		for i in 2:
			squad.men[1 - i].enter(Building.place(hall), 760.0 + i * 60.0)
		mimic.place = Building.place(hall)
		mimic.x = 380.0
		mimic.state = Mimic.State.ROAM
		var health := 0.0
		var shots := 0
		var flashes := 0
		var gone := 0.0
		var pursued := false
		var seen := [Squad.Task.keys()[squad.task]]
		var stunned := false
		while gone < 420.0 and squad.task != Squad.Task.AWAY and not (squad.task == Squad.Task.POST and gone > 5.0):
			gone += run(0.05)
			pursued = pursued or mimic.state == Mimic.State.PURSUE
			if mimic.is_stunned() and not stunned:
				flashes += 1
			stunned = mimic.is_stunned()
			var name_of: String = Squad.Task.keys()[squad.task]
			if seen[-1] != name_of:
				seen.append("%s %d" % [name_of, gone])
				seen.append(name_of)
		for man in squad._all:
			health += 1.0 - man.needs.levels.health
		died[0 if turn < 8 else 1] += squad.fallen.size()
		missed += 1 if not "CONTACT" in seen else 0 # it kept away from them, or they never noticed
		won += 1 if "CONTACT" in seen and not "FALL_BACK" in seen and squad.men.size() == 2 else 0
		held += 1 if health > 0.1 else 0
		fled += 1 if "FALL_BACK" in seen else 0
		flown += 1 if squad.task == Squad.Task.AWAY else 0
		times.append(gone)
		print("      %s: %s   flashbangs %d, pursued %s, caught %s, mimic %s in %s" % [hall, " ".join(seen.filter(func(word: String) -> bool: return " " in word)), flashes, pursued, health > 0.1, Mimic.State.keys()[mimic.state], Building.short(mimic.place)])
		await get_tree().process_frame
	mimic.abilities = {}
	print("      did not meet %d, won %d, fell back %d, caught %d, flew %d, dead %d before it learned to charge and %d after" % [missed, won, fled, held, flown, died[0], died[1]])
	check("they win now and then", won >= 2)
	check("but not always", fled + died[0] + died[1] >= 1)
	check("most of them live through it", died[0] + died[1] <= 16)
	back_to_life()
	check("it is alive", mimic.state != Mimic.State.AWAY)
	# It cannot get to them: they wait and go back to their day.
	game.building.chained = true # or the noise of the helicopter brings it up
	mimic.settle()
	mimic._angry_at_men = 0.0
	at(14, 10.0)
	squad._rest_until = game.traces.now() + 9.0
	squad._go(Squad.Task.FALL_BACK)
	run(12.0)
	check("they hold the helicopter", squad.task == Squad.Task.HOLD)
	var waited := run(300.0, func() -> bool: return squad.task != Squad.Task.HOLD)
	check("for a while, then go on (%d s)" % waited, squad.task == Squad.Task.POST and waited > 60.0)


func _rest() -> void:
	at(1, 9.0)
	squad._rest_until = game.traces.now() + 9.0 # they stay up
	run(60.0)
	squad.men[1].kit.flashbangs = 1
	squad.men[0].needs.levels.food = 0.51
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	squad._go(Squad.Task.AWAY)
	squad.men[0].needs.levels.food = 0.1
	squad.from_save(kept.squad)
	check("saved and back", squad.task in [Squad.Task.POST, Squad.Task.CAMP] and absf(squad.men[0].needs.levels.food - 0.51) < 0.02 and squad.men[1].kit.flashbangs == 1)
	squad.from_save({})
	check("an older save does no harm", squad.task in [Squad.Task.POST, Squad.Task.CAMP])
	game.clock.advance(9.0)
	game.flight._process(0.05)
	squad._process(0.05)
	check("nine hours of sleep of the survivor pass for them too", squad.task in [Squad.Task.POST, Squad.Task.CAMP] and squad.men.all(func(man: Soldier) -> bool: return man.needs.levels.values().min() > 0.4))
	# In the dark.
	at(1, 23.0)
	run(70.0)
	check("goggles on guard at night", squad.men[0].sees == Soldier.Sees.NIGHT_VISION)
	squad.men[0].kit.battery = 0.05
	squad.men[0].live(0.05)
	check("the light on the gun once they run low", squad.men[0].sees == Soldier.Sees.GUN_LIGHT)
	run(200.0, func() -> bool: return squad.men[1].does == Soldier.Does.SLEEPS) # a bite before that
	check("one sleeps, one is up", squad.men[1].does == Soldier.Does.SLEEPS and squad.men[0].does != Soldier.Does.SLEEPS)
	mimic.settle()
	for i in 12: # about every third one does
		if mimic.state != Mimic.State.HURT:
			mimic.be_shot(0.0)
	check("a shot stops it for a moment only", mimic.state == Mimic.State.HURT and mimic._wait < 0.5)
	mimic.be_flashed(9.0)
	mimic.be_shot(0.0)
	check("and does not wake it from a flashbang", mimic.is_stunned() and mimic._wait > 8.0)


func _pictures() -> void:
	game.clock.seconds_per_hour = 180.0
	at(1, 9.0)
	run(60.0)
	await go("roof", 1500.0)
	game.survivor.place(1500.0)
	await wait(3.0)
	await picture("soldiers_roof")
	var man: Soldier = squad.everybody().filter(func(one: Soldier) -> bool: return one.place == Squad.ROOF).front() # one may be further down already
	check("they can be talked to", man.is_known() and man.prompt() == "Talk")
	man.use(game)
	game.clock.hour = 23.2
	squad._last = -1.0
	await wait(9.0)
	await picture("soldiers_night")
	# Watched from the survivor's home.
	game.clock.hour = 10.5
	squad._last = -1.0
	await go("office_apartment", 900.0)
	open_stairs()
	mimic.settle()
	game.spectator.next()
	await wait(0.6)
	check("the mimic is watched where it is", game.shown_place() == mimic.place and mimic.visible)
	await picture("watch_mimic")
	game.spectator.next()
	await wait(0.8)
	check("then James Rynn, wherever he is", game.shown_place() == squad.men[0].place and squad.men[0].visible)
	await picture("watch_james")
	game.clock.day = 14
	squad._go(Squad.Task.SEARCH)
	squad._doors_left = 3
	for i in 2:
		squad.men[i].enter(Building.place("hall_26_north"), 1000.0 + i * 60.0)
	await wait(6.0)
	await picture("watch_search")
	mimic.place = squad.men[0].place
	mimic.x = squad.men[0].x - 480.0 if squad.men[0].x > 700.0 else squad.men[0].x + 480.0
	mimic.state = Mimic.State.ROAM
	await wait(1.4)
	await picture("watch_fire")
	for i in 80:
		await wait(0.1)
		if squad._lit > 0.9:
			break
	await picture("watch_flash")
	await wait(1.5)
	await picture("watch_flee")
	game.spectator.stop()
	await wait(0.3)
	check("back to the survivor", game.shown_place() == game.level.scene_file_path and game.level.is_inside_tree() and game.survivor.visible)
	await picture("watch_ends")


## They go about their business on floor 26, with the helicopter waiting. None of that rouses the mimic again and again.
func _steps() -> void:
	at(14, 10.0)
	squad._rest_until = 0.0
	mimic.settle()
	mimic.met = 3
	run(60.0, func() -> bool: return squad.task == Squad.Task.SEARCH and squad.men[0].place != Squad.ROOF)
	mimic.place = Building.place("hall_25_east")
	mimic.state = Mimic.State.ROAM
	mimic.roused = 0.0
	var roused := 0
	var was := false
	var seen := {}
	var gone := 0.0
	while gone < 500.0 and squad.task == Squad.Task.SEARCH:
		gone += run(STEP)
		seen[mimic.state] = seen.get(mimic.state, 0.0) + STEP
		if (mimic.roused > 0.3) != was:
			was = not was
			roused += 1 if was else 0
	var words := []
	for state: int in seen:
		words.append("%s %d s" % [Mimic.State.keys()[state], seen[state]])
	print("      in %d s roused %d times, %s, on floor %d" % [gone, roused, ", ".join(words), game.building.floor_of(mimic.place)])
	check("they hardly bother it", roused <= 3)
	check("and are not taken for the survivor", not mimic.knows.has("player"))


## Whole days with the soldiers on floor 26: how the mimic spends them. And what it does with the survivor below its grille.
func _spy() -> void:
	var watched := 0.0
	var waited := 0.0
	var met := 0
	var rose := 0
	for turn in 5:
		seed(20 + turn)
		mimic._leaves_men_until = 0.0
		mimic._angry_at_men = 0.0
		mimic._beaten = false
		mimic.hurt_until = 0.0
		mimic.wounds = 0.0
		mimic.hunger.level = 0.3
		mimic.settle()
		at(1, 7.9)
		mimic.settle()
		mimic.met = 3
		mimic.place = Building.place(["hall_24_east", "hall_25_west", "apt_2406", "hallway", "hall_24_south"][turn])
		mimic.x = 500.0
		mimic.state = Mimic.State.ROAM
		game.mimic.hear_people(Building.place("hall_26_north"), 1000.0, 2.0)
		squad.go_down_today()
		var gone := 0.0
		var words := ["%s in %s, after men %s, to %s" % [Mimic.State.keys()[mimic.state], Building.short(mimic.place), mimic._after_men, mimic.heard_in]]
		var last := ""
		var was_up := false
		while gone < 1000.0:
			gone += run(0.25)
			watched += 0.25 if mimic.state == Mimic.State.SPY and not mimic._ambushes else 0.0
			waited += 0.25 if mimic.state == Mimic.State.SPY and mimic._ambushes else 0.0
			was_up = was_up or game.building.floor_of(mimic.place) == 26
			var now := "%s%s@%s" % [Mimic.State.keys()[mimic.state], "+" if mimic._ambushes else "", Building.short(mimic.place)]
			if now != last:
				words.append("%s %d" % [now, gone])
			last = now
			if squad.task == Squad.Task.CONTACT:
				met += 1
				words.append("CONTACT %d" % gone)
				run(60.0)
		rose += 1 if was_up else 0
		print("      %s" % "  ".join(words.slice(0, 14)))
		await get_tree().process_frame
	print("      of 28 hours it looked at them %.1f h, waited in the tin %.1f h, met them %d times" % [watched / 180.0, waited / 180.0, met])
	check("it goes up to them every time", rose == 5)
	check("and looks at them for a while, not all day", watched / 180.0 > 1.0 and watched / 180.0 < 14.0)
	check("sometimes it comes at them, not all the time", met >= 1 and met <= 14)
	# The survivor stands below it, and nobody else.
	at(3, 10.0)
	squad._go(Squad.Task.AWAY)
	game.flight._go(Flight.State.GONE)
	mimic._beaten = false
	mimic.hurt_until = 0.0
	mimic.hunger.level = 0.3
	mimic.settle()
	mimic.met = 3
	mimic._after_men = true
	mimic._go_and_look(mimic._spot_above(Building.place("hall_25_south"), 0.0))
	mimic._ambushes = true
	mimic._spy_until = game.traces.now() + 5.0
	mimic.place = mimic._spot[0]
	mimic.x = mimic._spot[1]
	run(1.0)
	check("it waits in the tin", mimic.state == Mimic.State.SPY)
	game.resume(Building.place("hall_25_south"), mimic._spot[3] + 150.0)
	run(3.0)
	check("and looks first", mimic.state == Mimic.State.SPY and mimic.looks_into(game.level.scene_file_path))
	var after := run(60.0, func() -> bool: return mimic.place == game.level.scene_file_path)
	check("then it comes down (%d s)" % after, mimic.place == game.level.scene_file_path and after > 3.0 and after < 40.0)
	print("      %s" % Mimic.State.keys()[mimic.state])
	# In the duct with it.
	mimic.settle()
	mimic._after_men = true
	mimic._go_and_look(mimic._spot_above(Building.place("hall_25_south"), 0.0))
	mimic._spy_until = game.traces.now() + 5.0
	mimic.place = mimic._spot[0]
	mimic.x = mimic._spot[1]
	run(1.0)
	game.resume(mimic.place, mimic.x - 170.0)
	game.survivor.velocity = 40.0
	mimic.hear(mimic.place, mimic.x - 170.0, Vent.CRAWL_NOISE) # tin gives everybody away
	mimic.hear(mimic.place, mimic.x - 140.0, Vent.CRAWL_NOISE)
	mimic.hear(mimic.place, mimic.x - 110.0, Vent.CRAWL_NOISE)
	after = run(30.0, func() -> bool: return mimic.state in [Mimic.State.HUNT, Mimic.State.STALK, Mimic.State.GRAB, Mimic.State.WATCH])
	print("      %s after %.1f s" % [Mimic.State.keys()[mimic.state], after])
	check("who crawls to it in there is noticed", mimic.state != Mimic.State.SPY)
