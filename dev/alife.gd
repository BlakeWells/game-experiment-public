extends "res://dev/soldiers.gd"
## Development only: people who live in the building on their own. The game brings none, so the two groups and everybody
## in them are made up here and only exist in this check. After `--`: a part to run only that, or a folder for pictures.

const PARTS := ["empty", "knows", "learns", "talks", "guest", "war", "hunts", "soldiers", "monster", "passes", "horror", "hours", "keeps"]
const HALL := "hall_24_south"
const FLAT := "apt_2408"
var alife: Alife


func _ready() -> void:
	SaveGame.file = "user://alife_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if what and not what in PARTS:
		await _pictures_of(what)
	for part: String in PARTS:
		if what == "" or what == part:
			seed(11)
			_clear_all()
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _clear_all() -> void:
	for group: Faction in game.factions.all.values():
		for i in range(group.members.size() - 1, -1, -1):
			if not is_instance_valid(group.members[i]) or group.members[i] is Folk:
				group.members.remove_at(i)
	for one in alife.people:
		one.queue_free()
	alife.people.clear()
	alife.bands.clear()
	alife.outcomes.clear()
	alife._signs.clear()
	alife._lights.clear()
	alife._held = null
	alife._talked.clear()
	for one: Corpse in game.carrion.all().filter(func(it: Carrion.Remains) -> bool: return it.made).map(func(it: Carrion.Remains) -> Corpse: return it.body):
		one.get_parent().remove_child(one)
	game.traces.marks.clear()
	game.traces.strange.clear()
	game.bullets.clear()
	game.bullets.scars.all.clear()
	mimic.settle()
	mimic.hurt_until = 0.0
	mimic.wounds = 0.0
	mimic._beaten = false
	mimic._takes_home.clear()
	mimic.state = Mimic.State.AWAY
	squad._go(Squad.Task.AWAY)
	game.clock.day = 4
	game.clock.hour = 13.0
	for id: String in ["test_a", "test_b"]:
		game.factions.all[id] = Faction.new(id, {name = id, feels = {"mimics": -1.0, ("test_b" if id == "test_a" else "test_a"): -1.0}})


func put(called: String, side: String, place: String, x: float, more := {}) -> Folk:
	var one := alife.add({id = called, name = called, faction = side}.merged(more, true))
	alife._comes(one)
	one.enter(Building.place(place), x)
	game.place_called(one.place)
	return one


func it_at(place: String, x: float, state := Mimic.State.LISTEN) -> void:
	mimic.settle()
	mimic.place = Building.place(place)
	mimic.x = x
	mimic.state = state


## Only the people and what flies. The monster stands still unless `it_lives`.
func live(seconds: float, until := Callable(), it_lives := false) -> float:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(STEP / 180.0)
		if it_lives:
			mimic._live(STEP)
		game.bullets.update(STEP)
		alife._process(STEP)
		gone += STEP
		if until.is_valid() and until.call():
			break
	return gone


func _empty() -> void:
	var about := Factions.read()
	check("the game itself brings nobody, only the map or its maker does", about.people.is_empty())
	check("five groups, and the monster is everybody's enemy", about.factions.size() == 5 and about.factions.military.roster.size() == 3 and game.factions.of("mimics").is_hostile_to("anybody") and game.factions.of("father") == game.factions.of("mimics"))
	var more := Factions.read({factions = {"military": {feels = {"survivors": -1.0}}, "new": {name = "New"}}, people = [{name = "X"}]})
	check("a map changes one feeling and keeps the others, adds a group and a person", more.factions.military.feels.survivors == -1.0 and more.factions.military.feels.mimics == -1.0 and more.factions.military.short == "Task Force Bataan" and more.factions.has("new") and more.people.size() == 1)
	var a := game.factions.of("test_a")
	a.think("military", -0.6)
	check("feelings change, and are kept", a.is_hostile_to("military") and game.factions.to_save().feels.test_a.military == -0.6)


func _knows() -> void:
	alife.are_still = true
	var one := put("one", "test_a", HALL, 700.0)
	var other := put("other", "test_b", HALL, 500.0)
	it_at("hall_24_west", 600.0)
	one.facing = 1.0
	other.facing = -1.0
	live(2.0)
	check("nobody knows what they have not noticed", one.mind.news().is_empty() and other.mind.news().is_empty())
	one.facing = -1.0
	one.set_light(true)
	live(2.0)
	check("turned round and with a light they see them", one.mind.senses.has("other") and one.mind.senses.last_known("other").how == "saw")
	other.enter(Building.place("hall_24_west"), 300.0)
	live(1.5)
	var known := one.mind.senses.last_known("other")
	check("gone, they think of where that was, or of where they saw them go", not one.mind.senses.has("other") and (known.place == Building.place(HALL) or known.how == "went"))
	var sure := one.mind.sure_of("other")
	game.clock.advance(3.0)
	check("and are less sure after hours (%.2f to %.2f)" % [sure, one.mind.sure_of("other")], one.mind.sure_of("other") < sure * 0.4)
	alife.noise(Building.place(HALL), 1000.0, 1.0, null)
	check("a sound tells them where, and not who", one.mind.senses.last_known("somebody").how == "heard" and absf(one.mind.senses.last_known("somebody").x - 1000.0) < 60.0)
	alife.noise(Building.place("hall_26_north"), 400.0, 0.4, null)
	check("steps two floors up they do not hear", one.mind.senses.last_known("somebody").place == Building.place(HALL))
	game.traces.add_strange(Building.place(HALL), 620.0, "ooze", 1.0, 0.0)
	alife._signs.clear()
	one.facing = -1.0 # that noise turned them round
	live(1.0)
	check("slime tells them that something was here", one.mind.senses.last_known("mimic").get("how", "") == "found" and other.mind.senses.last_known("mimic").is_empty())
	alife.are_still = false


func _learns() -> void:
	alife.are_still = true
	var one := put("one", "test_a", HALL, 700.0)
	one.facing = 1.0
	one.set_light(true)
	check("they begin with nothing learned", not Mind.LESSONS.keys().any(one.mind.knows_that) and squad.men[0].mind.knows_that("light"))
	alife.noise(one.place, one.x, 1.5, one)
	it_at(HALL, 900.0)
	live(7.0)
	check("they watch it burn in their light, and wonder", one.mind.lessons.get("light", 0.0) > 0.0 and not one.mind.knows_that("light"))
	game.clock.advance(1.0)
	one.enter(HALL if HALL.begins_with("res") else one.place, 700.0)
	one.facing = 1.0
	it_at(HALL, 900.0)
	live(7.0)
	check("the second time they understand", one.mind.knows_that("light"))
	mimic._hole = {way = []}
	live(1.5)
	mimic._hole = {}
	check("they see it come out of the ceiling, and remember", one.mind.knows_that("holes"))
	check("they were loud, and it came. Twice, and they know", one.mind.lessons.get("noise", 0.0) > 0.3 and not one.mind.knows_that("noise"))
	check("that hall scares them now", one.mind.fears(one.place) > 0.3 and one.mind.fears(Building.place("hallway")) == 0.0)
	alife.are_still = false


func _talks() -> void:
	alife.are_still = true
	var one := put("one", "test_a", HALL, 700.0)
	var other := put("other", "test_a", HALL, 760.0)
	one.mind.senses.be_told("mimic", Building.place("hallway"), 400.0)
	one.mind.learn("holes", 1.0)
	other.mind.found.clear()
	alife._let_them_talk()
	check("beside each other they pass on what they know", other.mind.senses.last_known("mimic").get("how", "") == "told" and other.mind.knows_that("holes"))
	check("and say it to the survivor as well", other.lines().any(func(line: String) -> bool: return "floor 25" in line))
	var foe := put("foe", "test_b", HALL, 800.0)
	alife._let_them_talk()
	check("but never to an enemy", foe.mind.news().is_empty())
	alife.are_still = false


func _guest() -> void:
	var one := put("one", "test_a", FLAT, 700.0, {home = FLAT, gun = "p12"})
	game.resume(Building.place(FLAT), 900.0)
	one.facing = 1.0
	one.mind.senses.be_told("player", Building.place(FLAT), 900.0, 1.0)
	var band := alife.band_of(one)
	for i in 3:
		one.mind.senses._of("player").has_it = true
		band._warn_wait = 0.0
		band._mind_guest()
	check("whoever walks into their home is told to leave, three times", one._said.has("warns") and not alife.is_hostile(one, game.survivor))
	one.mind.senses._of("player").has_it = true
	band._warn_wait = 0.0
	band._mind_guest()
	check("and then they mean it", alife.is_hostile(one, game.survivor))
	game.resume(Mimic.APARTMENT, 1200.0)


func _war() -> void:
	var ends := {a = 0, b = 0, runs = 0, long = 0.0, lies = 0, marks = 0}
	for turn in 6:
		_clear_all()
		for i in 2:
			put("a%d" % i, "test_a", HALL, 300.0 + 50.0 * i, {gun = "p12", band = "a", brave = 0.8, home = FLAT}).facing = 1.0
			put("b%d" % i, "test_b", HALL, 850.0 + 50.0 * i, {gun = "p12", band = "b", brave = 0.8}).facing = -1.0
		var a := alife.bands[0]
		var b := alife.bands[1]
		ends.long += live(120.0, func() -> bool: return alife.outcomes.size() > 0 or not a.is_alive() or not b.is_alive())
		ends.a += a.members.filter(func(one: Folk) -> bool: return not one.is_out()).size()
		ends.b += b.members.filter(func(one: Folk) -> bool: return not one.is_out()).size()
		ends.marks += int(game.bullets.scars.fight_in(Building.place(HALL)) > 0.0)
		ends.runs += int(a.wants == Band.Wants.FLEE) + int(b.wants == Band.Wants.FLEE)
		ends.lies += game.carrion._all.filter(func(one: Carrion.Remains) -> bool: return one.id.begins_with("folk:")).size()
	print("      %s" % ends)
	check("two groups who hate each other shoot, and some die or run", ends.a + ends.b + ends.runs > 3)
	check("it does not end in a moment (%.0f s)" % (ends.long / 6.0), ends.long / 6.0 > 3.0)
	check("and leaves its marks", ends.marks > 2)
	check("whoever dies lies there with what they had", ends.lies >= ends.a + ends.b)


func _hunts() -> void:
	var hunter := put("hunter", "test_a", "hall_24_west", 400.0, {gun = "p12", brave = 1.0, aim = 1.0, does = "hunts", rounds = 6})
	var victim := put("victim", "test_b", "apt_2404", 700.0, {home = "apt_2404"})
	var band := alife.band_of(hunter)
	check("the flat is locked, and its people get in and out", game.is_locked("apt_2404") and not Walking.find(game, victim.place, victim.x, Building.place(HALL), 300.0, ["apt_2404"]).is_empty())
	hunter.mind.senses.be_told("victim", victim.place, victim.x)
	band._think = 0.0
	band._choose()
	check("told where somebody they hate lives, they set out (%s)" % band.words(), band.wants == Band.Wants.HUNT)
	var gone := live(260.0, func() -> bool: return game.building.doors[victim.place] == 0)
	check("and break the door (%.0f s)" % gone, game.building.doors[victim.place] == 0)
	gone = live(120.0, func() -> bool: return band.home == "apt_2404")
	print("      %s\n      %s" % ["\n      ".join(alife.doing()), alife.outcomes])
	check("the flat is theirs afterwards (%.0f s)" % gone, band.home == "apt_2404" and alife.holder_of(Building.place("apt_2404")) == band)


func _soldiers() -> void:
	at(4, 13.0)
	squad._go(Squad.Task.SEARCH)
	game.factions.of("military").feels["test_a"] = -1.0
	game.factions.of("test_a").feels["military"] = -1.0
	for i in 2:
		squad.men[1 - i].enter(Building.place("hall_26_north"), 1000.0 + 60.0 * i)
		squad.men[i].start(Soldier.Does.STANDS)
		squad.men[i].facing = -1.0
	for man: Soldier in squad.men:
		man.mind.be_scared("somewhere", 0.6)
	check("what scares Rynn leaves Wells cold", squad.men[0].mind.fears("somewhere") > 0.3 and squad.men[1].mind.fears("somewhere") == 0.0)
	var one := put("one", "test_a", "hall_26_north", 600.0, {gun = "p12", brave = 1.0})
	one.facing = 1.0
	var before := game.bullets.fired
	var gone := 0.0
	while gone < 40.0 and one.is_fit():
		squad._process(STEP)
		alife._process(STEP)
		gone += STEP
	check("soldiers shoot at a group that they are at war with, and one alone runs from two of them", game.bullets.fired > before and (not one.is_fit() or one.place != Building.place("hall_26_north")))
	game.factions.of("military").feels.erase("test_a")


func _monster() -> void:
	var ends := {dead = 0, ran = 0, wounds = 0.0, shot = 0}
	for turn in 6:
		_clear_all()
		for i in 2:
			put("a%d" % i, "test_a", HALL, 500.0 + 60.0 * i, {gun = "p12", band = "a", brave = 0.3 + 0.12 * turn}).facing = 1.0
		it_at(HALL, 1000.0)
		mimic.wounds_bears = 25.0
		mimic.attack_men(true)
		var fired: int = game.bullets.fired
		live(90.0, func() -> bool: return not alife.bands[0].is_alive() or mimic.is_hurt(), true)
		ends.dead += alife.bands[0].members.filter(func(one: Folk) -> bool: return not one.is_out()).size()
		ends.ran += int(alife.bands[0].wants in [Band.Wants.FLEE, Band.Wants.HIDE])
		ends.wounds += mimic.wounds
		ends.shot += game.bullets.fired - fired
	print("      %s" % ends)
	check("it goes for them, and they shoot back or run", ends.shot > 0 and ends.wounds > 0.0 and ends.dead + ends.ran > 0)
	check("they do not all die every time", ends.dead < 12)


## Whoever sees it loses sanity by the second, whoever does not see it keeps theirs, and that takes courage.
func _horror() -> void:
	alife.are_still = true
	var one := put("one", "test_a", HALL, 700.0)
	var turned_away := put("turned_away", "test_a", HALL, 500.0)
	var its_own := put("its_own", "father", HALL, 720.0)
	for who: Folk in [one, turned_away, its_own]:
		who.needs.levels.sanity = 0.9
		who.facing = 1.0
	turned_away.facing = -1.0
	one.set_light(true)
	it_at(HALL, 900.0)
	live(1.5)
	var levels := func() -> Array: return [one, turned_away, its_own].map(func(who: Folk) -> float: return who.needs.levels.sanity)
	var before: Array = levels.call()
	live(10.0) # the hours take a little as well
	var after: Array = levels.call()
	check("10 seconds in view take 10 (%.1f)" % ((before[0] - after[0]) * 100.0), absf(before[0] - after[0] - 0.1) < 0.005)
	check("nothing from whoever looks the other way, or belongs to it", before[1] - after[1] < 0.002 and before[2] - after[2] < 0.002 and its_own.mind.senses.has("mimic"))
	mimic.turned = 0.0
	live(3.0)
	check("nothing while it passes for a person", after[0] - one.needs.levels.sanity < 0.002)
	mimic.turned = 1.0
	check("courage is whole for now", is_equal_approx(one.mind.nerve(), 0.5))
	one.needs.levels.sanity = 0.0
	check("and half of it is left without sanity", is_equal_approx(one.mind.nerve(), 0.25))
	one.start(Soldier.Does.SLEEPS)
	one.pass_time(7.5)
	check("a night of sleep gives some back (%.2f)" % one.needs.levels.sanity, one.needs.levels.sanity > 0.3)
	# the soldiers
	back_to_life()
	var man := squad.men[0]
	man.enter(Building.place(HALL), 700.0)
	man.start(Soldier.Does.STANDS)
	man.mind.senses.look("mimic", mimic.place, mimic.x, 1.0, 1.0, 100.0, 1.0)
	man.needs.levels.sanity = 0.9
	alife.its_sight.take(5.0)
	check("soldiers lose it as well (%.2f)" % man.needs.levels.sanity, absf(man.needs.levels.sanity - 0.85) < 0.001)
	var stands := squad._stands_for()
	for each in squad.men:
		each.needs.levels.sanity = 0.0
	check("and run sooner without any", is_equal_approx(squad._stands_for(), stands * 0.5))
	# the survivor
	alife.are_still = false
	var s := game.survivor
	it_at("hallway", 800.0)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	s.world_x = 700.0
	s.facing = 1.0
	s.looks_to = 0.0
	game.flashlight.on = true
	await wait(0.6)
	it_at("hallway", 800.0)
	alife.its_sight.take(0.0)
	check("the survivor sees it", alife.its_sight.is_in_view)
	game.needs.levels.sanity = 0.65
	alife.its_sight.take(10.0)
	check("and loses 10 in 10 seconds", absf(game.needs.levels.sanity - 0.55) < 0.001)
	mimic.turned = 0.0
	alife.its_sight.take(10.0)
	check("nothing while it passes for a person", absf(game.needs.levels.sanity - 0.55) < 0.001 and not alife.its_sight.is_in_view)
	mimic.turned = 1.0
	mimic.x = 300.0
	alife.its_sight.take(10.0)
	check("nor when it is behind them", absf(game.needs.levels.sanity - 0.55) < 0.001)
	mimic.state = Mimic.State.AWAY


func _hours() -> void:
	for i in 2:
		put("a%d" % i, "test_a", FLAT, 500.0, {gun = "p12", band = "a", home = FLAT, does = "loots"})
		put("b%d" % i, "test_b", "hall_23_south", 500.0, {gun = "p12", band = "b", does = "hunts"})
	var began := Time.get_ticks_msec()
	for day in 4:
		game.clock.advance(12.0)
		alife.pass_hours(12.0)
	print("      %d ms\n      %s" % [Time.get_ticks_msec() - began, "\n      ".join(alife.doing())])
	check("two days go by while nobody looks, and they have been about", alife.looted.size() > 0 and alife.people.any(func(one: Folk) -> bool: return one.mind.been.size() > 3))
	check("those who had no home found one, or are dead", alife.bands.all(func(band: Band) -> bool: return band.home != "" or not band.is_alive() or band.leader().mind.fear.size() > 0))
	check("nobody ever stands in the survivor's flat", alife.alive().all(func(one: Folk) -> bool: return one.place != Mimic.APARTMENT))


func _keeps() -> void:
	var one := put("one", "test_a", FLAT, 500.0, {gun = "p12", home = FLAT})
	one.mind.learn("holes", 1.0)
	one.mind.senses.be_told("mimic", Building.place("hallway"), 400.0)
	one.mind.opinions.remember("robbed", "player", "me", "", "", -90.0)
	alife.outcomes.append({place = Building.place(HALL), at = 90.0, won = "test_a", lost = "test_b", dead = 1})
	var kept := alife.to_save()
	_clear_all()
	one = put("one", "test_a", HALL, 100.0, {gun = "p12"})
	alife.from_save(bytes_to_var(var_to_bytes(kept)))
	check("a save brings back where they are, what they know and whom they hate", one.place == Building.place(FLAT) and one.mind.knows_that("holes") and one.mind.senses.last_known("mimic").x == 400.0 and alife.is_hostile(one, game.survivor) and alife.band_of(one).home == FLAT and alife.outcomes.size() == 1)
	alife.lose(one, null)
	kept = alife.to_save()
	var body := game.carrion.to_save()
	check("the dead stay dead", not one.is_out() and kept.people[0].does == Soldier.Does.DEAD and body.has("folk:one") and body["folk:one"].look.begins_with(Folk.LOOK))


## On its way to a noise it comes past somebody. It has to make up its mind about them, and one has to see that it does.
func _passes() -> void:
	var takes := {}
	var looks := 0
	for level: float in [0.9, 0.05]:
		takes[level] = 0
		for i in 10:
			_clear_all()
			var one := put("one%d" % i, "test_a", HALL, 700.0, {brave = 0.0, does = Living.WAYS.keys()[0]})
			one.set_light(true)
			one.facing = 1.0
			it_at(HALL, 300.0)
			mimic.wounds = 0.0
			mimic.hunger.level = level
			for name: String in ["kept_a", "kept_b"]: # with these it has what it needs
				if game.carrion.called(name) == null:
					game.carrion.leave(mimic.nest, 500.0, "", name)
				game.carrion.called(name).body.left = 1.0 if level < 0.5 else 0.0
				mimic._knows_food(game.carrion.called(name))
			mimic.senses.forget()
			mimic._come_down(Building.place(HALL), 1300.0)
			mimic._looks_over = 0.0
			alife.are_still = false
			var saw := [false, INF]
			live(12.0, func() -> bool:
				saw[1] = minf(saw[1], absf(one.x - mimic.x) if one.place == mimic.place else INF)
				saw[0] = saw[0] or mimic._looks_over > 0.0
				return mimic.state == Mimic.State.PURSUE or mimic.x > 1100.0, true)
			takes[level] += int(mimic.state == Mimic.State.PURSUE)
			looks += int(saw[0] or saw[1] > 220.0 and mimic.state != Mimic.State.PURSUE) # or they have run before it was near
	print("      goes for them, of 10: %s, stops to look at the others, or they are gone before: %d times" % [takes, looks])
	check("hungry it does not run past somebody", takes[0.9] >= 8)
	check("fed it lets most of them be", takes[0.05] <= 5)
	check("and then it stops and looks at them first", looks >= 20 - takes[0.9] - takes[0.05] - 1)


## Side views of everything they can do, in a lit hall.
func _pictures_of(to: String) -> void:
	_clear_all()
	alife.are_still = true
	game.building.live[25] = true
	game._show(Building.place("hall_25_south"))
	game._mind_power()
	game.survivor.world_x = 560.0
	var a := put("a", "test_a", "hall_25_south", 660.0, {career = "maintenance", gun = "p12"})
	var b := put("b", "test_b", "hall_25_south", 850.0, {career = "nurse", woman = true, gun = "p12"})
	var c := put("c", "test_b", "hall_25_south", 745.0, {career = "chef"})
	a.facing = 1.0
	b.facing = -1.0
	for step: Array in [["stands", Soldier.Does.STANDS, Soldier.Does.WORKS], ["aims", Soldier.Does.AIMS, Soldier.Does.DOWN], ["walks", Soldier.Does.WALKS, Soldier.Does.SLEEPS]]:
		a.start(step[1])
		b.start(step[1])
		c.start(step[2])
		c.comes_to = 99.0
		if step[0] == "aims":
			a.set_light(true)
		for i in 20:
			alife._process(0.05)
			if step[0] == "walks":
				a.walk_to(720.0, 78.0, 0.02)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, step[0]])
	alife.lose(c, null)
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/dead.png" % to)
