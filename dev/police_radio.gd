extends "res://dev/police.gd"
## Development only: the two-way radio of the police, from the part on floor 23 to the soldiers at their door (see PoliceRadio).
## After `--`: a part to run only that. "film" is only for --write-movie <file.avi> --fixed-fps 30, in a window.

const STEPS := ["doors", "part", "fetch", "shifts", "apart", "carrier", "gone", "repair", "calls", "refuses", "reinforced", "here", "link", "blocked", "skipped", "gives", "errand", "desk", "seat", "asks", "takes_over", "saves"]
const STORE := "maintenance_23"

var radio: PoliceRadio


func _ready() -> void:
	SaveGame.file = "user://police_radio_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if what == "door_film":
		_starts_over()
		await _door_film()
	if what == "film":
		_starts_over()
		await _film()
	for part: String in _all_parts():
		if what == "" or what == part:
			seed(5)
			_starts_over()
			print("--- ", part)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _all_parts() -> Array:
	return STEPS


## Noon of the fourth day, everybody at home, the radio broken, the spare where it belongs, and no soldiers.
func _starts_over() -> void:
	squad_waits = true
	_set_up(4)
	alife.police_radio = PoliceRadio.new(game)
	radio = alife.police_radio
	game.building.barricade_shut = true
	game.building.floor_22_shut = false
	game.building.exit_shut = false
	game.flight.broken = false
	game.flight._not_before = 0.0
	game.flight._until = 0.0
	squad.wants_men = false
	game.flight.team = Flight.FOR_FLARE
	game.flight._go(Flight.State.GONE)
	game.flight._back_at = INF
	while game.inventory.has(PoliceRadio.PART):
		game.inventory.use_up(PoliceRadio.PART)
	for one: Officer in [first, second, third]:
		while one.loses(PoliceRadio.PART):
			pass
	for heap: Stash in _heaps():
		heap._fill()
		for i in heap.items.size():
			if heap.items[i] and heap.items[i].id == PoliceRadio.PART:
				heap.items[i] = null
	var free := _heaps().filter(func(heap: Stash) -> bool: return null in heap.items)
	free[0].items[free[0].items.find(null)] = Item.new(PoliceRadio.PART)


func _heaps() -> Array:
	return game.place_called(Building.place(STORE)).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse)


func _spares() -> int:
	return _heaps().reduce(func(sum: int, heap: Stash) -> int: return sum + heap.items.filter(func(item: Item) -> bool: return item != null and item.id == PoliceRadio.PART).size(), 0)


## A team stands in the building, camp and all, without plans of its own.
func _soldiers_come() -> Soldier:
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 60.0
	squad._go(Squad.Task.CAMP)
	squad.sweep._next_at = INF
	squad.rescue._check = {}
	game.building.camp = true
	var man: Soldier = squad._all[0]
	squad.men.assign([man])
	man.does = Soldier.Does.STANDS
	man.enter(Building.place("hall_26_north"), 900.0)
	return man


func _works_again() -> void:
	radio.fit()
	radio.fitted_at -= 20.0
	radio.work(20.0)


func _part() -> void:
	var room := game.place_called(Building.place(STORE))
	check("the part lies in the maintenance room on 23, behind a locked door", room != null and _spares() == 1 and game.building.floor_of(Building.place(STORE)) == 23 and game.is_locked(STORE))
	check("it has a name (%s)" % Item.ALL[PoliceRadio.PART].name, Item.ALL.has(PoliceRadio.PART))
	check("the radio stands in their checkpoint", radio.desk().get("place", "") == post and game.place_called(post).find_child(PoliceRadio.MARKER, true, false) != null and game.place_called(post).has_node("RadioDesk"))
	check("they say what they need", "23" in first.words().need and "23" in radio.words())
	game.clock.day = 1
	check("not on the first day", not _starts(first, "clear_radio_way") or not (first.living() as Duty).can_go(first, first.living().job, Deeds.of("clear_radio_way")))
	game.clock.day = 4


## Every door on their own floor before the furniture, every door on the next one before floor 23, both of them together.
func _doors() -> void:
	var rounds := alife.door_rounds
	var duty := first.living() as Duty
	rounds.checked.clear()
	game.building.post_shut = true
	_rests(third)
	check("the doors to check: %s, %s" % [DoorRounds.doors(20), DoorRounds.doors(21)], DoorRounds.doors(20).size() > 5 and DoorRounds.doors(21).size() > 5 and not Police.post() in DoorRounds.doors(20))
	check("the furniture waits for that", Deeds.of("clear_post").plan(duty, first).is_empty() and rounds.floor_now(duty) == 20)
	game.clock.day = 1
	check("on the first day too", _starts(first, "check_doors") and duty.can_go(first, duty.job, Deeds.of("check_doors")))
	game.clock.day = 4
	check("whoever holds the post stays", Deeds.of("check_doors").plan(third.living(), third).is_empty())
	_goes_round(20)
	check("then the furniture", not Deeds.of("clear_post").plan(duty, first).is_empty() and Deeds.of("check_doors").plan(duty, first).is_empty())
	game.building.post_shut = false
	check("then the next floor, and floor 23 waits", rounds.floor_now(duty) == 21 and Deeds.of("clear_radio_way").plan(duty, first).is_empty())
	_goes_round(21)
	check("then floor 23", rounds.floor_now(duty) == 0 and not Deeds.of("clear_radio_way").plan(duty, first).is_empty())
	var kept := rounds.to_save()
	alife.door_rounds = DoorRounds.new(game)
	alife.door_rounds.from_save(JSON.parse_string(JSON.stringify(kept)))
	check("and that is saved", alife.door_rounds.is_secure(20) and alife.door_rounds.is_secure(21))
	rounds = alife.door_rounds
	rounds.again(20)
	check("a floor can be checked again", rounds.floor_now(duty) == 20 and rounds.left(20).size() == DoorRounds.doors(20).size())
	duty.skips = 0.5
	Deeds.of("check_doors").at_once(duty, first, Deeds.of("check_doors").plan(duty, first))
	check("and unseen: %s" % rounds.words(20), rounds.left(20).size() == DoorRounds.doors(20).size() - 4)
	rounds.checked.clear()
	check("without a way to them they go on after a day", rounds.holds_up(duty, 21))
	game.clock.day = 6
	check("   and do", not rounds.holds_up(duty, 21))


func _goes_round(number: int) -> void:
	var rounds := alife.door_rounds
	var said := {}
	var inside := {}
	var apart := [0.0] # a function keeps its own copy of a number
	var from := radio.now()
	for i in 40:
		if rounds.is_secure(number):
			break
		if first.living().job.get("deed", "") != "check_doors":
			_starts(first, "check_doors")
		goes(60.0, func() -> bool:
			if first.living().job.get("deed", "") == "check_doors":
				said[Behavior.of(game, first).doing] = true
				if Building.ROOMS.has(Building.short(first.place)):
					inside[Building.short(first.place)] = true
			apart[0] = maxf(apart[0], absf(first.x - second.x) if first.place == second.place else 0.0)
			return rounds.is_secure(number) or first.living().job.get("deed", "") != "check_doors")
	var what := {}
	for room: String in DoorRounds.doors(number):
		what[room] = rounds.checked.get(room, {}).get("what", "")
	check("floor %d in %.1f hours: %s" % [number, radio.now() - from, what], rounds.is_secure(number) and not "no way" in what.values())
	check("   they looked into %s" % [inside.keys()], what.keys().all(func(room: String) -> bool: return (what[room] == "empty") == inside.has(room) or room == Police.post()))
	check("   %s" % [said.keys()], said.keys().any(func(words: String) -> bool: return words == "Checking floor %d, 1 of %d doors" % [number, what.size()]))
	check("   both of them, at most %.0f px apart" % apart[0], apart[0] > 0.0 and apart[0] < 700.0)


## All of the way, one step after the other.
func _fetch() -> void:
	_rests(third)
	check("the furniture is in the way, and they start on it", _starts(first, "clear_radio_way") and not _starts(first, "force_store"))
	_starts(first, "clear_radio_way")
	var spells := 0
	while game.building.barricade_shut and spells < 14:
		if _starts(first, "clear_radio_way"):
			goes(420.0, func() -> bool: return not game.building.barricade_shut or first.living().job.is_empty())
		if game.clock.hour > 20.0:
			game.clock.hour = 12.0
		spells += 1
	check("in %d spells the stairs are free" % spells, not game.building.barricade_shut and spells > 1)
	check("both of them went", second.place == first.place)
	first.gets(Toolbox.BOX)
	check("then the steel door, for which a toolbox is no short cut", _starts(first, "force_store") and not first.living().may_pick(STORE))
	first.loses(Toolbox.BOX)
	radio.pries_for = 4.0 # or it takes days
	var tries := 0
	var from := radio.now()
	while game.is_locked(STORE) and tries < 12:
		goes(420.0, func() -> bool: return not game.is_locked(STORE) or first.living().job.is_empty())
		if game.is_locked(STORE):
			_starts(first, "force_store")
		tries += 1
	check("which takes them %.1f hours together, in %d turns" % [radio.now() - from, tries], radio.now() - from > radio.pries_for * 0.45)
	check("which they force", not game.is_locked(STORE))
	check("then the shelves", _starts(first, "fetch_part"))
	goes(300.0, func() -> bool: return PoliceRadio.PART in first.pack)
	check("they have it, and it is gone from the shelf", PoliceRadio.PART in first.pack and _spares() == 0)
	check("they bring it home", _starts(first, "fit_part"))
	goes(900.0, func() -> bool: return radio.stage != PoliceRadio.Stage.BROKEN)
	check("and put it in", radio.stage == PoliceRadio.Stage.FITTED and first.place == post and not PoliceRadio.PART in first.pack)
	_starts(first, "repair_radio")
	first.living().job.there = true
	check("it can be read what they use and who brought it: %s. %s" % [Behavior.of(game, first).doing, Behavior.of(game, first).why], "part from floor 23, 0%" in Behavior.of(game, first).doing and first.called in Behavior.of(game, first).why)


## Days at the steel door by themselves, with nothing in the building that hunts them: they work for hours, and eat and sleep at home in between.
func _shifts() -> void:
	game.building.barricade_shut = false
	var spells := []
	var slept := false
	var longest := 0.0
	var did := ""
	var began := radio.now()
	var at := INF
	while game.is_locked(STORE) and radio.now() - began < 120.0:
		goes(5.0)
		var works: bool = first.place == Building.place("hall_23_south") and first.living().job.get("deed", "") == "force_store" and first.living().job.get("there", false)
		if works and at == INF:
			at = radio.now()
		elif not works and at < INF:
			spells.append("%s for %.1f h, %d%%" % ["%05.2f" % fposmod(at, 24.0), radio.now() - at, 100.0 * radio.pried / radio.pries_for])
			longest = maxf(longest, radio.now() - at)
			at = INF
		var line := "%s %s: %s" % [Building.short(first.place), Soldier.Does.keys()[first.does], alife.band_of(first).words().get_slice(", home", 0).right(40)]
		if not works and line.get_slice(" ", 0) != did.get_slice(" ", 0):
			did = line
			print("   %05.2f %s, rest %.2f" % [fposmod(radio.now(), 24.0), line, first.needs.levels.rest])
		slept = slept or game.building.floor_of(first.place) == Police.FLOOR and first.does == Soldier.Does.SLEEPS
	print("   ", spells)
	check("the door is open after %.0f hours, in %d spells, the longest %.1f hours" % [radio.now() - began, spells.size(), longest], not game.is_locked(STORE) and spells.size() > 1 and longest < 16.0)
	check("they sleep at home in between, and are fine: %s" % [first.needs.levels], slept and first.needs.levels.food > 0.2 and first.needs.levels.water > 0.2)


## Two at one job never stand face to face inside each other, and it can be read how much of it is done.
func _apart() -> void:
	_rests(third)
	_starts(first, "clear_radio_way")
	_stand_apart("the small heap", first, second, 90.0, 0)
	game.building.barricade_shut = false
	first.living().stop()
	first.enter(Building.place("hall_23_south"), 900.0)
	second.enter(first.place, 840.0)
	_starts(first, "force_store")
	_stand_apart("the steel door", first, second, 150.0, 2)


func _stand_apart(what: String, one: Civilian, other: Civilian, seconds: float, turns: int) -> void:
	var worst := INF
	var doubles := 0
	var idle := 0.0
	var said := {}
	var worked := {}
	goes(60.0, func() -> bool: return one.living().job.get("there", false) and one.does == Soldier.Does.WORKS or other.does == Soldier.Does.WORKS)
	var from: float = Deeds.of(one.living().job.deed).done(one.living(), one, one.living().job)
	for i in int(seconds / 0.5):
		goes(0.5)
		if one.living().job.is_empty():
			break
		var works := [one, other].filter(func(who: Civilian) -> bool: return who.does == Soldier.Does.WORKS)
		doubles += int(works.size() > 1)
		idle += 0.5 if works.is_empty() else 0.0
		for who: Civilian in works:
			worked[who.called] = true
			said[Behavior.of(game, who).doing] = true
		if works and one.does != Soldier.Does.WALKS and other.does != Soldier.Does.WALKS:
			var face := signf(other.x - one.x) == one.facing and signf(one.x - other.x) == other.facing
			worst = minf(worst, absf(one.x - other.x) - (1000.0 if face else 0.0))
	check("%s: never closer than %.0f px, never face to face" % [what, worst], worst > 40.0)
	check("   %s" % [said.keys().slice(-2)], said.size() > 0 and said.keys().all(func(words: String) -> bool: return words.ends_with("%")))
	check("   it goes on, %.1f to %.1f percent" % [from * 100.0, Deeds.of(one.living().job.deed).done(one.living(), one, one.living().job) * 100.0], one.living().job.is_empty() or Deeds.of(one.living().job.deed).done(one.living(), one, one.living().job) > from)
	if turns:
		check("   one at a time (%d), both of them, nobody works for %.0f s" % [doubles, idle], doubles == 0 and worked.size() == turns and idle < seconds * 0.1)


func _carrier() -> void:
	first.gets(PoliceRadio.PART)
	radio.was_found(first)
	first.enter(Building.place("hall_22_south"), 500.0)
	second.enter(first.place, 560.0)
	alife.lose(first, mimic)
	var bodies: Array = game.place_called(second.place).get_children().filter(func(node: Node) -> bool: return node is Corpse)
	check("the one who carries it dies, and the part stays with the body", bodies.any(func(body: Corpse) -> bool: return body.items.any(func(item: Item) -> bool: return item != null and item.id == PoliceRadio.PART)))
	check("they do not have it any more", not radio.has_part() and not radio.is_gone)
	check("the other one takes it off him", _starts(second, "strip_body"))
	goes(60.0, func() -> bool: return PoliceRadio.PART in second.pack)
	check("and carries it on", PoliceRadio.PART in second.pack and _starts(second, "fit_part"))
	var stopped := goes(120.0)
	check("the other one goes on living without errors (%.0f s): %s" % [stopped, alife.band_of(second).words()], second.is_out())


func _gone() -> void:
	game.building.barricade_shut = false
	alife.band_of(first).break_in(STORE)
	for heap: Stash in _heaps():
		for i in heap.items.size():
			if heap.items[i] and heap.items[i].id == PoliceRadio.PART:
				heap.items[i] = null
	check("somebody took it, and they do not know that", _starts(first, "fetch_part"))
	goes(400.0, func() -> bool: return radio.is_gone)
	check("they find out there", radio.is_gone and "before us" in radio.words())
	check("and do not go again", not _starts(first, "fetch_part") and not radio.keeps_them())
	first.gets(PoliceRadio.PART)
	check("unless somebody brings it", _starts(first, "fit_part") and radio.keeps_them())


func _repair() -> void:
	radio.fit()
	var began := radio.now()
	var stints := 0
	while radio.stage != PoliceRadio.Stage.WORKS and stints < 20:
		if _starts(first, "repair_radio"):
			if stints == 0:
				check("one of them at a time", Deeds.of("repair_radio").plan(third.living(), third).is_empty())
			goes(400.0, func() -> bool: return radio.stage == PoliceRadio.Stage.WORKS or first.living().job.is_empty())
		else: # another of them sits there
			goes(200.0, func() -> bool: return radio.stage == PoliceRadio.Stage.WORKS)
		stints += 1
	check("%d hours of work, not less (%.1f h in %d stints)" % [PoliceRadio.TAKES, radio.now() - began, stints], radio.stage == PoliceRadio.Stage.WORKS and radio.now() - began >= PoliceRadio.TAKES - 0.05 and radio.now() - began < PoliceRadio.TAKES * 1.4)


func _calls() -> void:
	_works_again()
	check("without soldiers they call the ship", radio.may_call() and _starts(first, "call_radio"))
	goes(60.0, func() -> bool: return radio.called_at > -INF)
	var after := game.flight._back_at - radio.now()
	check("a team comes within three hours (%.2f h)" % after, game.flight.is_called() and after > 0.5 and after <= 3.0)
	check("of four men", game.flight.team == 4)
	check("they do not call again meanwhile, and say so", not radio.may_call() and "on its way" in radio.words() and radio.keeps_them())
	game.flight.set_process(false)
	game.clock.advance(after + 0.02)
	for i in 400:
		game.flight._process(0.5)
		if game.flight.state == Flight.State.LANDED:
			break
	check("and it lands (%s)" % Flight.State.keys()[game.flight.state], game.flight.state == Flight.State.LANDED)


func _refuses() -> void:
	_works_again()
	game.flight.broken = true
	radio.call_them(first)
	check("without a helicopter nobody comes", not game.flight.is_called() and "nobody answers" in radio.words())
	check("they do not wait for it for ever", not radio.may_call() and not radio.keeps_them())
	game.clock.advance(PoliceRadio.CALLS_EVERY + 0.1)
	check("and try again the next day", radio.may_call())
	game.flight.broken = false


## Two soldiers are here for a flare. They ask how bad it is, fly out with whoever is clean, and come back as four.
func _reinforced() -> void:
	var man := _soldiers_come()
	_works_again()
	squad.landed_with = 2
	game.flight.team = Flight.FOR_FLARE
	game.flight.stay(60.0)
	first.mind.senses.notice(Mind.IT, first.place, first.x + 200.0)
	check("with it near they call it bad", radio.is_bad(first) and squad.could_fetch_men())
	radio.call_them(first)
	check("so the two soldiers want more men, and do not come down now", squad.wants_men and squad.must_restock() and not radio.wants_link())
	squad._leaves_to_restock()
	squad._go(Squad.Task.AWAY)
	squad._fly()
	game.flight.lasts = 60.0
	game.flight._process(0.1)
	check("they are back in three hours (%.2f h)" % (game.flight._back_at - radio.now()), absf(game.flight._back_at - radio.now() - 3.0) < 0.1 and squad.task == Squad.Task.AWAY)
	game.clock.advance(3.1)
	game.flight._process(0.1)
	game.flight._process(20.0)
	squad._process(0.1)
	check("as four men (%s)" % [squad.men.map(func(one: Soldier) -> String: return one.called)], squad.is_out() and squad.men.size() + squad.vanguard.men.size() == 4 and squad.landed_with == 4 and not squad.wants_men and man in squad.men) # two of them are on their way down already


func _here() -> void:
	var man := _soldiers_come()
	_works_again()
	first.mind.lessons.erase("faces")
	man.mind.lessons["faces"] = 1.0
	check("with soldiers in the building they call them", radio.may_call() and _starts(first, "call_radio"))
	goes(60.0, func() -> bool: return radio.has_contact)
	check("who answer at once, and nobody else is sent", radio.has_contact and game.flight._back_at == 0.0)
	check("what the soldiers know of the monster the police know now", first.mind.knows_that("faces") or first.mind.lessons.get("faces", 0.0) > 0.0)
	goes(60.0)
	check("all of it was said", radio._air.is_empty())
	radio._talks_at = 0.0
	goes(3.0)
	check("they talk again every few hours", radio._talks_at > radio.now() + 2.0)
	check("the police go on with their rounds while the soldiers are far away", not _starts(first, "hold_post") and (first.living() as Duty).holds_floor())
	squad.for_police = true
	man.enter(Building.place("hall_21_north"), 500.0)
	check("and are at the post once those are one floor away", _starts(first, "hold_post"))
	squad.for_police = false


## The soldiers walk down to them by themselves, floor after floor.
func _link() -> void:
	for side: String in ["chained", "exit_shut", "barricade_shut", "post_shut", "floor_22_shut"]:
		game.building.set(side, false)
	var man := _soldiers_come()
	squad.sweep.secured[26] = 1
	_works_again()
	radio.call_them(first)
	check("they want to get to the police", radio.wants_link() and squad.objectives.all().any(func(one: Dictionary) -> bool: return one.what == "link"))
	radio.sets_out()
	squad.visit_police()
	check("they set out for the checkpoint", squad.for_police and squad.task == Squad.Task.SEARCH and squad._target[0] != "")
	squad._last = game.traces.now() # no hours at once
	squad_waits = false
	for one: Officer in [first, second, third]:
		alife.band_of(one).living.stop()
	var took := goes(700.0, func() -> bool: return alife.ascent.has_joined or squad.task != Squad.Task.SEARCH)
	print("   %.0f s, man in %s x%d, task %s" % [took, Building.short(man.place), man.x, Squad.Task.keys()[squad.task]])
	check("the soldier gets to floor 20", game.building.floor_of(man.place) == 20)
	goes(80.0, func() -> bool: return alife.ascent.has_joined)
	check("and they have found each other", alife.ascent.has_joined)
	goes(1.0)
	check("which is written down", radio.has_met)


func _blocked() -> void:
	game.building.post_shut = true
	for one: Officer in [first, second, third]:
		(one.living() as Duty)._look_at_floor()
	_soldiers_come()
	_works_again()
	radio.call_them(first)
	check("behind their furniture they talk, but nobody sets out", radio.has_contact and (not radio.wants_link() or not game.building.is_cut_off(Police.FLOOR)))
	check("they say that it is blocked", radio._air.any(func(line: Array) -> bool: return line[1] == RadioTalk.BLOCKED) == game.building.is_cut_off(Police.FLOOR))


## Nights and long sleeps go by at once.
func _skipped() -> void:
	radio.fit()
	for i in 4:
		game.clock.advance(3.0)
		alife.pass_hours(3.0)
	check("hours nobody sees count (%.1f h)" % radio.worked, radio.worked > 2.0 and radio.worked <= PoliceRadio.TAKES + 0.1)
	_soldiers_come()
	squad.sweep.secured[26] = 1
	for side: String in ["chained", "exit_shut", "barricade_shut", "post_shut", "floor_22_shut"]:
		game.building.set(side, false)
	radio.fitted_at -= 20.0
	radio.work(20.0)
	game.flight.team = Flight.FOR_CALL
	radio.call_them(first)
	radio.passes(1.0)
	check("after one hour they are not there", not alife.ascent.has_joined)
	radio.passes(1.0)
	check("after two they are", alife.ascent.has_joined)


func _gives() -> void:
	check("they do not ask for what I do not have", not first.has_radio_part_for_us())
	game.inventory.take([Item.new(PoliceRadio.PART)], 0)
	check("I can give it to them", first.has_radio_part_for_us() and first.take_radio_part() == "radio_part")
	check("it is theirs, and they are grateful", PoliceRadio.PART in first.pack and not game.inventory.has(PoliceRadio.PART) and first.mind.opinions.of("player") > 0.0)
	check("nobody takes a second one", not first.has_radio_part_for_us())


## Nina pays for it, whoever of them I hand it to.
func _errand() -> void:
	var nina := alife.quartermaster
	nina.done_at.clear()
	nina.open = ""
	check("it is what Nina asks for first", nina.next() == "radio")
	nina.accept("radio")
	game.inventory.take([Item.new(PoliceRadio.PART)], 0)
	check("given to somebody else it ends the errand", nina.open == "radio" and second.take_radio_part() == "radio_part" and nina.open == "")
	nina.done_at.clear()
	check("and she does not ask again while they have it", nina.next() != "radio" and radio.needs_part())


func _desk() -> void:
	var desk := game.place_called(post).get_node("RadioDesk") as RadioDesk
	check("without the part one looks at it", desk.prompt() == "Look at the radio")
	desk.use(game)
	check("and nothing changes", radio.stage == PoliceRadio.Stage.BROKEN)
	game.inventory.take([Item.new(PoliceRadio.PART)], 0)
	check("with it one can put it in", desk.prompt().begins_with("Put the part"))
	desk._fits(game, radio)
	check("it is in", radio.stage == PoliceRadio.Stage.FITTED and not game.inventory.has(PoliceRadio.PART) and not radio.officers().any(func(one: Officer) -> bool: return PoliceRadio.PART in one.pack))
	check("the work has a length: %s" % desk.prompt(), "%d hours" % PoliceRadio.TAKES in desk.prompt())
	_works_again()
	radio.fitted_at -= 20.0
	radio.work(20.0)
	check("then one calls", desk.prompt() == "Call for help")
	desk._calls(game, radio)
	check("and they come", game.flight.is_called() and desk.prompt() == "Listen to the radio")


## On the chair, both hands at the set, and up again.
func _seat() -> void:
	game.resume(post, 1230.0)
	radio.fit()
	check("somebody begins", _starts(first, "repair_radio"))
	goes(60.0, func() -> bool: return first.desk_motion() == "solders")
	first.live(0.1)
	first.show_himself(0.1)
	check("seated at the desk (%s)" % first.desk_motion(), first._desk != null and first._desk.is_on() and first.facing == 1.0 and absf(first.x - radio.desk().x) < 3.0)
	for motion: String in DeskWork.MOTIONS:
		var jump := 0.0
		var most := 0.0
		var before := {}
		first._desk.go(motion)
		for i in int(DeskWork.MOTIONS[motion][-1][0] * 30.0):
			var now := DeskWork.moment(motion, i / 30.0)
			first._desk._doll.bend(DeskWork.pose_at(1.0, now))
			for hand: String in ["near", "far"]:
				var wrist: Vector2 = DeskWork._spot(now[hand]) - Vector2.from_angle(now[hand + "_turn"]) * Arms.PALM - first._desk._doll.shoulder
				most = maxf(most, (wrist - (Arms.FAR_SHOULDER if hand == "far" else Vector2.ZERO)).length())
				if before:
					jump = maxf(jump, now[hand].distance_to(before[hand]))
			before = now
		check("%s: hands reach (%.1f) and move smoothly (%.1f at most)" % [motion, most, jump], most <= Arms.UPPER + Arms.FORE + 1.0 and jump < 6.0)
	first.pose = ""
	first.start(Soldier.Does.STANDS)
	for i in 10:
		first.show_himself(0.1)
	check("and up again", not first._desk.is_on() and not first._desk.visible)


## What the survivor can ask whoever sits there, and that it is true.
func _asks() -> void:
	check("nobody sits there, so nobody is asked", not "How is the radio coming along?" in _offers())
	radio.fit()
	_starts(first, "repair_radio")
	goes(60.0, func() -> bool: return first.desk_motion() == "solders")
	check("one can ask", "How is the radio coming along?" in _offers() and not "Does your radio work?" in _offers())
	for worked: float in [0.0, 2.0, 3.5]:
		radio.worked = worked
		var talk := Dialogue.new(PoliceTalk.FACE, first)
		talk._show("hello")
		var got := talk._show("repair")
		print("   ", got.says, " ", got.answers)
		check("%d hours are left, and they say so" % radio.hours_left(), str(radio.hours_left()) in got.says and "Let me take over for a while." in got.answers)
	game.needs.levels.rest = 0.05
	check("nobody lends it to somebody who falls asleep", not first.may_lend_radio())
	game.needs.levels.rest = 1.0


func _offers() -> Array:
	var got := Dialogue.new(PoliceTalk.FACE, first)._show("hello")
	return got.answers


func _takes_over() -> void:
	radio.fit()
	radio.fitted_at -= 20.0
	game.resume(post, 1230.0)
	game.needs.levels.rest = 1.0
	_starts(first, "repair_radio")
	goes(60.0, func() -> bool: return first.desk_motion() == "solders")
	var desk := game.level.get_node("RadioDesk") as RadioDesk
	var before := radio.worked
	desk.use(game)
	check("not while somebody sits there", radio.worked == before and not radio.is_mine)
	first.lends_radio()
	await wait(0.3)
	check("it is theirs", radio.is_mine and Deeds.of("repair_radio").plan(third.living(), third).is_empty())
	goes(3.0)
	check("whoever sat there makes room (%.0f)" % (first.x - radio.desk().x), first.desk_motion() == "" and first.x < radio.desk().x - 40.0)
	await _until(func() -> bool: return game.survivor.desk.is_seated(), 6.0)
	check("the survivor sits down", game.survivor.desk.is_seated() and game.survivor.desk.visible and game.survivor.frame == DollArms.NOTHING)
	await _until(func() -> bool: return not radio.is_mine, 15.0)
	check("two hours of work (%.1f)" % (radio.worked - before), absf(radio.worked - before - RadioDesk.SHIFT) < 0.1)
	await wait(1.0)
	check("and stands again", not game.survivor.desk.is_on() and game.survivor.is_free())


func _until(is_so: Callable, longest: float) -> void:
	var from := Time.get_ticks_msec()
	while not is_so.call() and Time.get_ticks_msec() - from < longest * 1000.0:
		await get_tree().process_frame


## The lieutenant at the desk, a question, and then the survivor.
func _film() -> void:
	radio.fit()
	radio.worked = 2.1
	radio.fitted_at -= 20.0
	game.clock.running = true
	game.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT) # nothing else lays it out here
	game.size = get_window().size
	game.position = Vector2.ZERO
	game.resume(post, 1225.0)
	(game.level.get_node("Switch2") as LightSwitch).turn(true)
	game.needs.levels.rest = 1.0
	game.needs.levels.sanity = 1.0
	game.survivor.facing = 1.0
	var her: Officer = radio.officers().filter(func(one: Officer) -> bool: return "Kowalski" in one.called)[0]
	her.enter(post, radio.desk().x - 90.0)
	for one: Officer in radio.officers():
		if one != her:
			one.enter(Building.place("hall_20_north"), 300.0)
	_starts(her, "repair_radio")
	var from := Time.get_ticks_msec()
	alife.set_process(true)
	var steps := float(OS.get_environment("FILM")) if OS.get_environment("FILM") else 21.0
	await wait(steps)
	var talk := Dialogue.new(PoliceTalk.FACE, her)
	Conversation.open(game, her.position - Vector2(0, 110), her.called, talk.step, her)
	await wait(1.5)
	await _picks("How is the radio coming along?", 5.0)
	await _picks("Let me take over for a while.", 3.5)
	if Conversation.current(game):
		Conversation.current(game).close()
	await wait(11.0)
	print("filmed in %d s" % ((Time.get_ticks_msec() - from) / 1000))


## The two at the steel door, one with the crowbar.
func _door_film() -> void:
	_rests(third)
	game.building.barricade_shut = false
	game.clock.running = true
	game.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	game.size = get_window().size
	game.position = Vector2.ZERO
	var hall := Building.place("hall_23_south")
	game.resume(hall, 1010.0)
	game.survivor.facing = 1.0
	game.survivor.modulate.a = 0.0
	first.enter(hall, 1170.0)
	second.enter(hall, 1240.0)
	_starts(first, "force_store")
	radio.pried = radio.pries_for * 0.1
	for one: Officer in [first, second]:
		one.data.gun = "shotgun"
		one.kit.rounds = 8
	first.living().job.busy = 0.0
	alife.set_process(true)
	game.spectator.follow(first)
	game.spectator.press(KEY_TAB) # only the line at the top
	if game.spectator.has_goggles_on():
		game.spectator.switch_goggles()
	await wait(float(OS.get_environment("FILM")) if OS.get_environment("FILM") else 24.0)
	print("   ", [first, second].map(func(one: Officer) -> Array: return [one.data.gun, one.called, one.x, one.facing, Behavior.of(game, one).doing]))


func _picks(words: String, seconds: float) -> void:
	var box := Conversation.current(game)
	if box == null:
		print("WRONG no talk for ", words)
		return
	var which: int = box._answers.find(words)
	if box.topics():
		box.choose("Ask")
		await wait(1.0)
	if which < 0:
		print("WRONG not offered: ", words, " ", box._answers)
		return
	box.pick(which)
	await wait(seconds)


func _saves() -> void:
	check("without the part there is no work on it", not radio.work(9.0) and radio.worked == 0.0 and Deeds.of("repair_radio").plan(first.living(), first).is_empty() and Deeds.of("fit_part").plan(first.living(), first).is_empty())
	radio.fit("Somebody else")
	radio.fitted_at -= 4.0
	radio.work(4.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(radio.to_save()))
	var again := PoliceRadio.new(game)
	again.from_save(kept)
	check("and who brought the part", again.brought_by == "Somebody else")
	check("a saved game keeps the work", again.stage == PoliceRadio.Stage.FITTED and absf(again.worked - 4.0) < 0.1 and again.called_at == -INF)
	again = PoliceRadio.new(game)
	again.from_save({})
	check("an older one has a broken radio", again.needs_part() and again.called_at == -INF)
