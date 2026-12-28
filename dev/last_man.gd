extends "res://dev/residents_saved.gd"
## Development only: what one soldier does when the other one is dead, see LastMan. After `--`: a part to run only that, or a
## folder for pictures.


func _parts() -> Array:
	if OS.has_environment("PART"): # with a folder, for the pictures of one of them
		return [OS.get_environment("PART")]
	return ["wells", "backs_out", "day", "strip", "nurse", "in_her_hands", "dressed", "told", "words", "flare", "three", "two_left"]


## Floor 26 is done, and there is power.
func _at_work(place := CAMP) -> void:
	_set_up(place)
	squad.fallen.clear()
	squad.last_man.from_save({})
	squad.leaves_for_good = false
	game.medics.cases.clear()
	game.flight._not_before = 0.0
	squad.landed_with = 2
	game.building.chained = true
	squad.sweep.start_over()
	squad.objectives.start_over()
	squad.sweep.secured = {Sweep.TOP: true, 26: true}
	squad.sweep._make_theirs(26)
	squad.sweep.floors = [26]
	squad.sweep._round_at = INF
	squad.objectives.twice[26] = true
	game.building.rope_work = 10.0
	squad._generator().start_for(game, Building.place(Building.GENERATORS[26][0]))
	while true: # nobody has to see to the box first
		var box := squad.sweep.box_to_mend(26)
		if box:
			box.set_on(true)
		elif Building.HALLS[26].all(func(hall: String) -> bool: return game.is_loaded(Building.place(hall))):
			break


func _wells() -> void:
	_at_work()
	alife.remove(one)
	squad._lose(james)
	check("he has a day", squad.last_man.is_on() and absf(game.flight.hours_left() - 24.0) < 0.01 and not squad.leaves_for_good)
	goes(12.0)
	check("and says so", squad.last_man._has_said)
	check("Wells goes on to the next floor", goes(700.0, func() -> bool: return squad.sweep.secured.has(25)))
	print("      ", squad.objectives.words())
	game.clock.hour = 23.0
	check("at night as well", squad.objectives.is_day() and not squad.is_bedtime(conner))
	_at_work("hallway")
	squad._go(Squad.Task.SEARCH)
	_it_comes()
	goes(1.0)
	squad._lose(james)
	check("after a loss he only falls back to the camp", goes(12.0, func() -> bool: return squad.task == Squad.Task.FALL_BACK) and squad._to_camp)


func _it_comes() -> void:
	mimic.state = Mimic.State.PURSUE
	mimic.place = conner.place
	mimic.x = conner.x + 500.0
	for man: Soldier in [james, conner]:
		man.facing = 1.0
	squad._contact(conner)


func _backs_out() -> void:
	_at_work("hallway")
	alife.remove(one)
	squad.sweep.secured[25] = true
	squad.sweep.floors = [26]
	squad._go(Squad.Task.SEARCH)
	_it_comes()
	goes(1.0)
	squad._lose(conner)
	check("Rynn runs for the helicopter", goes(12.0, func() -> bool: return squad.task == Squad.Task.FALL_BACK) and not squad._to_camp)
	mimic.settle()
	mimic.state = Mimic.State.AWAY
	mimic.place = ""
	game.building.shaft_rope = true
	check("and gets there", goes(200.0, func() -> bool: return james.place == Squad.ROOF and squad.task == Squad.Task.POST))
	var words := squad.objectives.all().map(func(what: Dictionary) -> String: return what.what)
	check("he only does doors where they have been (%s)" % [words], words.all(func(what: String) -> bool: return what in LastMan.FOR_THE_MEDIC) and "doors" in words)
	game.clock.advance(0.15)
	squad._rest_until = 0.0
	check("then he goes down again for whoever he can reach", goes(300.0, func() -> bool: return squad.task == Squad.Task.SEARCH and james.place != Squad.ROOF))
	check("as far as 25 and back", goes(900.0, func() -> bool: return 25 in squad.sweep.floors))
	print("      ", squad.objectives.words())


func _day() -> void:
	_at_work()
	check("one of the residents is tested", joins())
	squad.rescue.with[one.id_of()].clean = true
	var other := put("test_other", "survivors", CAMP, 900.0, {name = "Ed Moss", room = "2402", does = "settles", home = "", papers = true, temper = 0.0})
	squad.rescue._take_along(other, conner)
	squad._lose(conner)
	goes(20.0)
	check("the clean one is taken up to the fire", goes(400.0, func() -> bool: return squad.rescue.is_up(one)))
	squad.sweep._next_at = INF
	while game.flight.hours_left() > 1.0:
		game.clock.advance(0.1)
		goes(0.3)
	squad.rescue.with[other.id_of()].merge({clean = false, result_at = INF}, true) # his blood is not done in time
	check("he stays for the whole day", squad.is_out() and game.flight.hours_left() > 0.5)
	check("then he takes off", goes(500.0, func() -> bool: return squad.task == Squad.Task.AWAY))
	check("with whoever was there and clean", one.called in squad.rescue.flown and not other.called in squad.rescue.flown and squad.rescue.with.is_empty())
	check("for good", not squad.last_man.is_on() and not squad.is_whole())


func _strip() -> void:
	_at_work()
	squad.sweep._next_at = INF
	squad._lose(james)
	check("the kit is lost with Rynn", squad.test_kit.is_lost())
	check("a strip has to do", goes(60.0, func() -> bool: return with_them() and squad.rescue.with[one.id_of()].clean))
	check("and Wells walks them up", goes(400.0, func() -> bool: return squad.rescue.is_up(one)))


func _nurse_set_up() -> void:
	_at_work()
	squad.sweep._next_at = INF
	one.data.work = "Nurse, Ward 6"
	joins()
	squad.rescue.with[one.id_of()].result_at = game.traces.now()
	goes(40.0, func() -> bool: return squad.rescue.nurse() == one)


func _nurse() -> void:
	_nurse_set_up()
	check("a nurse works for them once she is clean", squad.rescue.nurse() == one and Medics.is_medic(one))
	goes(5.0)
	squad._lose(james)
	conner.needs.levels.health = 0.4
	conner.kit.bandages = 2
	check("without Rynn she sees to Wells", goes(60.0, func() -> bool: return game.medics.patient_of(one) == conner))
	var had: int = conner.kit.bandages + squad.supplies.stock.bandages + squad.supplies.lies(26, "bandages")
	check("who holds still", goes(12.0, func() -> bool: return conner.is_on_knee()))
	goes(20.0, func() -> bool: return one.does == Soldier.Does.WORKS)
	await _shows("nurse_treats")
	check("until it is dressed (%d%%)" % (conner.needs.levels.health * 100.0), goes(60.0, func() -> bool: return conner.needs.levels.health >= Medics.HEALS_TO - 0.01))
	goes(5.0)
	check("with one of their bandages", conner.kit.bandages + squad.supplies.stock.bandages + squad.supplies.lies(26, "bandages") == had - 1)
	check("and stays in the camp", not squad.rescue.is_up(one) and one.place == conner.place)


func _in_her_hands() -> void:
	_nurse_set_up()
	var her := one
	squad._lose(james)
	squad.test_kit.at = TestKit.At.WITH
	squad.test_kit.holder = "conner"
	one = put("test_%d" % randi(), "survivors", CAMP, conner.x + 200.0, {name = "Ed Moss", room = "2402", does = "settles", home = "", papers = true, temper = 0.0}) as Civilian
	check("without Rynn she draws the blood", goes(80.0, func() -> bool: return squad.rescue._check and squad.rescue._check.man == her and squad.rescue._check.has("since")))
	goes(2.0)
	await _shows("nurse_draws")
	check("and that counts", goes(40.0, sampled))


func _dressed() -> void:
	_at_work()
	alife.remove(one)
	Careers.chosen = "nurse"
	conner.needs.levels.health = 0.4
	squad.rescue.with.clear()
	conner.kit.bandages = 1
	check("a player who is a nurse may dress a wound", conner.can_dress() and not james.can_dress())
	game.resume(conner.place, conner.x - 60.0)
	conner.dress()
	goes(0.2)
	check("he holds still for it", conner.is_on_knee() and Handwork.is_going_on())
	if Handwork.is_going_on():
		Handwork.current.on_done.call()
		Handwork.current.stop()
	await get_tree().process_frame
	goes(0.3)
	check("and is well after that", is_equal_approx(conner.needs.levels.health, Medics.HEALS_TO) and not conner.kneels)
	Careers.chosen = "office"
	game.resume(game.APARTMENT, 1200.0)


func _flare() -> void:
	for left: Soldier in [squad.called("conner")]:
		if squad._all.size() > 2:
			break
		_at_work()
		alife.remove(one)
		squad._lose(james)
		game.flight.stay(0.2)
		squad.last_man.until = game.traces.now() + 0.2
		check("he leaves", goes(600.0, func() -> bool: return squad.task == Squad.Task.AWAY))
		game.flight._process(20.0)
		game.clock.advance(3.0)
		game.flight._process(0.1)
		goes(0.2)
		check("nobody comes without being called", squad.task == Squad.Task.AWAY)
		check("for a day the ship has nobody else", not game.flight.call_in(0.0))
		game.flight._not_before = 0.0
		check("a call by radio is answered", game.flight.call_by_radio(0.0))
		game.flight._process(0.1)
		game.flight._process(20.0)
		goes(0.3)
		check("in place of the dead he brings two others (%s)" % [squad.men.map(func(man: Soldier) -> String: return man.called)], squad.men.size() == 3 and squad.leader() == conner and squad.men.all(func(man: Soldier) -> bool: return man.is_out() and man.place == Squad.ROOF))
	var kept := squad.to_save()
	var minds := alife.to_save()
	squad.from_save(str_to_var(var_to_str(kept)))
	alife.from_save(str_to_var(var_to_str(minds)))
	check("a saved game knows them", squad.men.size() == 3 and squad.men[0].called == Squad.PRIVATES[0][0] and squad.men[0].mind != null)
	if folder:
		game.resume(Squad.ROOF, squad.door_x() - 200.0)
		for i in 30:
			for man in squad.men:
				man.show_himself(1.0 / 60.0)
			await get_tree().process_frame
		await picture("three_on_the_roof")


## The team of three for some hours: nobody gets stuck or stays behind.
func _three() -> void:
	if squad._all.size() == 2:
		_flare()
	squad._rest_until = 0.0
	game.clock.hour = 8.5
	check("they set up their camp", goes(900.0, func() -> bool: return squad.task == Squad.Task.CAMP and squad.sweep.secured.has(26)))
	check("all three", squad.men.all(func(man: Soldier) -> bool: return man.place == Building.place(CAMP)))
	var least := INF
	var gone := 0.0
	while gone < 1500.0 and not squad.sweep.secured.has(25):
		goes(5.0)
		gone += 5.0
		if squad.task == Squad.Task.SEARCH and not squad.sweep.solo:
			least = minf(least, absf(squad.men[0].x - squad.men[1].x) if squad.men[0].place == squad.men[1].place else INF)
	check("they take 25 together (%d s)" % gone, squad.sweep.secured.has(25))
	print("      %s" % [squad.men.map(func(man: Soldier) -> String: return "%s %s %d %s" % [man.called, Building.short(man.place), man.x, Soldier.Does.keys()[man.does]])])
	squad.landed_with = 4
	squad._lose(squad.men[0])
	check("two who are left leave within a day as well", squad.last_man.is_on() and squad.men.size() == 2)
	var kept := squad.last_man.to_save()
	squad.last_man.from_save({})
	squad.last_man.from_save(kept)
	check("also in a saved game", squad.last_man.is_on() and squad.last_man.mourns())
	squad._lose(squad.men[0])
	check("one has his day again", squad.last_man.is_on())
	check("nobody brings a third load", squad._all.size() == 4)


func _shows(called: String) -> void:
	if folder == "":
		return
	game.resume(conner.place, conner.x - 60.0)
	for i in 60:
		for man: Soldier in squad.men + [one]:
			man.show_himself(1.0 / 60.0)
		await get_tree().process_frame
	await picture(called)
	game.resume(game.APARTMENT, 1200.0)


## Two of three: that is a loss as well. And everybody hears that they should stay at home.
func _told() -> void:
	_at_work()
	alife.remove(one)
	squad._lose(conner)
	check("one loss, and a day begins", squad.last_man.is_on() and squad.last_man.lost.name == "Wells")
	check("the pilot hears of it", goes(60.0, func() -> bool: return squad.last_man._has_said))
	check("then everybody else", goes(60.0, func() -> bool: return squad.last_man._calls == 1))
	var home := "apt_2603"
	var waits := put("test_waits", "survivors", home, 500.0, {name = "Ed Moss", room = "2603", does = "settles", home = home, papers = true, temper = 0.0}) as Civilian
	squad.last_man._calls = 0
	check("in their apartments (%s)" % game.room_calls.can_ring(Building.place(home)), squad.last_man.calls_everybody(0) and waits.memory.has("army_told"))
	check("who stay in", game.requests.is_told_inside(waits) and waits.living()._is_told_to_stay_in(waits))
	waits.memory.erase("army_told")
	waits.enter(Building.place(CAMP), james.x + 900.0)
	squad._go(Squad.Task.SEARCH)
	squad.last_man._shout_in(james)
	check("a shout reaches who is in the hall", waits.memory.has("army_told"))
	james.enter(Squad.ROOF, 1500.0) # else he takes them along
	squad._go(Squad.Task.POST)
	check("and sends them home", goes(90.0, func() -> bool: return waits.place == waits.living().home_path()))
	squad.last_man.are_back()
	check("until they are back", not game.requests.is_told_inside(waits))


## What is said in that day, and that everybody who should can say it.
func _words() -> void:
	for dead: String in ["james", "conner"]:
		_at_work()
		alife.remove(one)
		squad._lose(squad.called(dead))
		SmallTalk._grieved.clear()
		var all := LossTalk.exchanges(squad)
		var left := squad.men[0]
		check("%s has something to say about it (%d)" % [left.look, all.size()], all.size() >= 8 and all.all(func(lines: Array) -> bool: return lines.all(func(line: Array) -> bool: return line[0] in [left.look, "pilot"] and not "{" in line[1])))
		goes(600.0)
		print("      said: ", SmallTalk._grieved)
		check("and says it", SmallTalk._grieved.size() >= 3)
		one = put("test_%d" % randi(), "survivors", CAMP, left.x + 100.0, {name = "Dana Reed", room = "2402", does = "settles", home = "", papers = true, temper = 0.0}) as Civilian
		for talk: Array in LossTalk.WITH_PEOPLE:
			ServiceTalk.lines_of(game, one, left, talk)
			for what: String in talk[1].split(" ", false):
				ServiceTalk.holds(game, one, left, what)
		check("to the people here too", not ServiceTalk.fitting(game, one, left, "deep").filter(func(talk: Array) -> bool: return "just_lost" in talk[1]).is_empty())


func _two_left() -> void:
	_at_work()
	alife.remove(one)
	if squad._all.size() == 2:
		_flare()
	for man: Soldier in squad._all:
		if man.does == Soldier.Does.DEAD:
			man.does = Soldier.Does.STANDS
	squad._musters(4)
	for man: Soldier in squad.men:
		if not man.is_out():
			man.enter(squad.men[0].place, squad.men[0].x + 20.0)
	squad.landed_with = 4
	print("      %s" % [squad._all.map(func(man: Soldier) -> String: return "%s %s" % [man.look, Soldier.Does.keys()[man.does]])])
	check("four of them are here", squad.men.size() == 4 and not squad.last_man.is_on())
	squad._lose(squad.men[1])
	check("one dead of four, and they go on", squad.men.size() == 3 and not squad.last_man.is_on() and squad.last_man.mourns() and not squad.leaves_for_good)
	goes(20.0)
	check("and say so", squad.last_man._has_said)
	squad._lose(squad.men[1])
	check("the second one is half of them, and a day begins", squad.last_man.is_on() and squad.men.size() == 2 and not squad.last_man.backs_out() and absf(game.flight.hours_left() - 24.0) < 0.01)
	var ends := squad.last_man.until
	game.clock.advance(1.0)
	squad._lose(squad.men[0])
	check("the next one does not make the day longer", squad.last_man.until == ends)
