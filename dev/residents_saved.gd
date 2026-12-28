extends "res://dev/alife.gd"
## Development only: civilians whom the soldiers find, see Rescue. After `--`: a part to run only that, or a folder for
## pictures.

const CHECKS := ["found", "strays", "rope", "climbs", "fight", "flies", "infected", "lost", "keeps", "doors", "lift", "behind", "goes_up", "runs", "sent_home", "dead", "armed", "guards", "gone", "listed", "helps"]
const CAMP := "hall_26_north"

var folder := ""
var james: Soldier
var conner: Soldier
var one: Civilian


func _ready() -> void:
	SaveGame.file = "user://rescue_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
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
	for node: Node in [squad, game.flight, game.factions, mimic, alife]:
		node.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	folder = what if "/" in what else ""
	for part: String in _parts():
		if what == "" or folder or part in what.split(","):
			seed(5)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _parts() -> Array:
	return CHECKS


## The camp stands on floor 26, both men are up, and somebody lives three hundred steps down the hall.
func _set_up(place := CAMP, x := 700.0, more := {}) -> void:
	game.resume(game.APARTMENT, 1200.0)
	_clear_all()
	mimic.settle()
	mimic.state = Mimic.State.AWAY
	game.clock.hour = 12.0
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 60.0
	squad._last = -1.0
	for extra: Soldier in squad._all.duplicate(): # reinforcements of the part before
		if not extra.look in ["james", "conner"]:
			squad._all.erase(extra)
			extra.queue_free()
	james = squad._all[0]
	conner = squad._all[1]
	squad.men.assign([james, conner])
	game.building.camp = true
	game.building.army_rope = true
	squad._go(Squad.Task.CAMP)
	squad.sweep._next_at = INF
	squad._wary = 0.0
	squad.rescue.with.clear()
	squad.rescue.infected.clear()
	squad.rescue.wanted.clear()
	squad.rescue.sent.clear()
	squad.rescue._up = {}
	squad.rescue._check = {}
	squad.rescue._next_check.clear()
	squad.test_line.start_over()
	squad.screening.end()
	squad.cleared = {}
	squad.test_kit.start_over()
	var at := 0
	for man: Soldier in [james, conner]:
		man.does = Soldier.Does.STANDS
		man.kit = Soldier.FULL.duplicate()
		for id: String in man.needs.levels:
			man.needs.levels[id] = 1.0
		man.enter(Building.place(place), x + 60.0 * at)
		man.facing = 1.0
		man.start(Soldier.Does.STANDS)
		at += 1
	squad.pilot.enter(Squad.ROOF, squad.door_x() - 120.0)
	squad.pilot.start(Soldier.Does.STANDS)
	game.place_called(Building.place(place))
	one = put("test_%d" % randi(), "survivors", place, x + 260.0, {name = "Dana Reed", room = "2403", does = "settles", home = "", pack = ["water"], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, temper = 0.3, papers = true}.merged(more, true)) as Civilian
	one.facing = -1.0


## Both at once, in steps, without waiting for real time.
func goes(seconds: float, until := Callable(), it_lives := false) -> bool:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(STEP / 180.0)
		if it_lives:
			mimic._live(STEP)
		squad._process(STEP)
		alife._process(STEP)
		gone += STEP
		if OS.has_environment("DBG") and fmod(gone, 2.0) < STEP:
			print("   %4.0f %s | %s %d %s | %s %d %s | %s %d %s %s" % [gone, Squad.Task.keys()[squad.task], Building.short(james.place), james.x, Soldier.Does.keys()[james.does], Building.short(conner.place), conner.x, Soldier.Does.keys()[conner.does], Building.short(one.place), one.x, Soldier.Does.keys()[one.does], one.pose])
		if until.is_valid() and until.call():
			return true
	return not until.is_valid()


func with_them() -> bool:
	return squad.rescue.has(one)


func sampled() -> bool:
	return with_them() and squad.rescue.with[one.id_of()].sampled


func joins() -> bool:
	return goes(60.0, func() -> bool: return sampled() and squad.rescue._check.is_empty())


func shot(called: String) -> void:
	if folder == "":
		return
	game.resume(one.place, clampf(minf(one.x, james.x) - 60.0, 100.0, game.building.width(one.place) - 100.0))
	game.survivor.crouching = false
	for i in 60: # nobody lives on meanwhile, they are only drawn
		for man: Soldier in [james, conner, one]:
			man.show_himself(1.0 / 60.0)
		await get_tree().process_frame
	await picture(called)
	game.resume(game.APARTMENT, 1200.0) # else they turn to the survivor


func _found() -> void:
	_set_up()
	check("they stop whoever they see", goes(20.0, func() -> bool: return not squad.rescue._check.is_empty()))
	check("who has the hands up", goes(3.0, func() -> bool: return one.pose == "hands_up"))
	await shot("rescue_halt")
	check("then comes the needle: he draws, and the arm is held out", goes(30.0, func() -> bool: return james.does == Soldier.Does.DRAWS and one.pose == "gives_arm"))
	goes(3.0)
	check("an arm's length apart", absf(absf(james.x - one.x) - Rescue.ARM) < 12.0)
	await shot("rescue_needle")
	check("a look at the tube", goes(20.0, func() -> bool: return james.does == Soldier.Does.TESTS))
	check("from then on they belong to them", goes(20.0, sampled))
	check("and they think well of who took them in", [james, conner].any(func(man: Soldier) -> bool: return one.mind.opinions.of(Alife.id_of(man)) > 20.0))
	check("a ration", one.kit.rations == 1 and james.kit.rations == 2)
	game.clock.advance(4.1)
	check("three hours later it is known", goes(60.0, func() -> bool: return with_them() and squad.rescue.with[one.id_of()].clean))
	check("Wells tells what they found", "resident is with us" in squad.whom_they_found())


func _strays() -> void:
	_set_up()
	joins()
	goes(5.0)
	one.data.temper = 0.0
	squad.rescue.wanders_off(one)
	var about: Dictionary = squad.rescue.with[one.id_of()]
	check("somebody wanders off", about.get("wanders", 0.0) > 0.0)
	check("and is called back", goes(20.0, func() -> bool: return about.get("called", 0) > 0))
	await shot("rescue_call")
	check("and comes", goes(20.0, func() -> bool: return absf(one.x - james.x) < Rescue.STRAYS - 40.0 or absf(one.x - squad.test_line.spot_of(one.id_of())) < 20.0))
	one.data.temper = 1.0
	about.calls_in = 0.0
	squad.rescue.wanders_off(one)
	about.to = one.x + (420.0 if one.x > james.x else -420.0)
	one.mind.senses.ears = 0.0
	check("whoever does not hear is fetched", goes(40.0, func() -> bool: return about.get("fetched", false)))
	check("and comes along", goes(20.0, func() -> bool: return (absf(one.x - james.x) < 160.0 or absf(one.x - squad.test_line.spot_of(one.id_of())) < 20.0) and about.get("wanders", 0.0) <= 0.0))


func _rope() -> void:
	_set_up()
	joins()
	game.building.shaft_rope = true
	squad._go(Squad.Task.CHECKPOINT)
	var below := Building.place(Squad.SHAFT[2])
	check("down the shaft, and whoever is with them waits in the camp", goes(120.0, func() -> bool: return james.place == below and conner.place == below) and one.place == Building.place(CAMP))
	squad._go(Squad.Task.SEARCH)
	game.building.checkpoint = false
	squad._doors_left = 0
	squad.sweep.floor_now = 0
	squad._packs = true
	goes(240.0, func() -> bool: return james.place == Squad.ROOF)
	check("without a result nobody goes up to the roof with them", james.place == Squad.ROOF and goes(20.0) and one.place != Squad.ROOF)
	squad.rescue.with[one.id_of()].clean = true
	check("with a clean one they do", goes(240.0, func() -> bool: return one.place == Squad.ROOF))


## Somebody with them is seen going down to the next floor, and the medic goes after them on the rope.
func _climbs() -> void:
	_set_up()
	joins()
	game.building.shaft_rope = true
	var below := Building.place(Squad.SHAFT[2])
	game.place_called(below)
	one.enter(below, Squad.SHAFT[3] + 60.0)
	var id := one.id_of()
	var changes := [0, james.does]
	check("Rynn climbs after whoever went down to the next floor", goes(60.0, func() -> bool:
		one.enter(below, Squad.SHAFT[3] + 60.0)
		if squad.rescue.with.has(id):
			squad.rescue.with[id].wanders = 100.0
		if james.place != below:
			james.mind.senses.be_told(id, below, one.x)
			james.mind.senses._of(id).has_it = false
		changes[0] += int(james.does != changes[1])
		changes[1] = james.does
		return james.place == below))
	check("without starting over and over (%d changes)" % changes[0], changes[0] < 12)
	_set_up()
	var stood := [0, 0]
	goes(6.0, func() -> bool: # two plans at once, whatever they are
		stood[1 if james._calms > 0.0 else 0] += 1
		james.start(Soldier.Does.CLIMBS)
		james.show_himself(0.0)
		james.start(Soldier.Does.WALKS)
		james.show_himself(0.0)
		return false)
	check("whoever is pulled to and fro stands still soon (%s)" % [stood], stood[1] > stood[0])


func _fight() -> void:
	_set_up()
	joins()
	goes(4.0)
	mimic.state = Mimic.State.PURSUE
	mimic.place = one.place
	mimic.x = maxf(one.x, james.x) + 420.0
	squad._go(Squad.Task.CONTACT)
	for man: Soldier in [james, conner]:
		man.facing = 1.0
	one.mind.senses.be_told(Mind.IT, mimic.place, mimic.x, 1.0)
	goes(0.2)
	check("in a fight the soldiers are between them and it", goes(8.0, func() -> bool: return one.kneels and one.x < minf(james.x, conner.x) + 5.0))
	await shot("rescue_fight")
	mimic.state = Mimic.State.AWAY


func _flies() -> void:
	for i in 4: # they may walk off into a flat before anybody has seen them
		_set_up()
		if joins():
			break
	for man: Soldier in [james, conner, one]:
		man.enter(Squad.ROOF, squad.door_x() - 300.0)
	var id := one.id_of()
	var called := one.called
	squad._go(Squad.Task.BOARD)
	goes(1.0)
	check("nobody boards without a result", alife.person(id) != null)
	squad.rescue.with[id].clean = true
	goes(30.0, func() -> bool: return alife.person(id) == null)
	check("they board the helicopter with them", called in squad.rescue.flown and alife.person(id) == null)


func _infected() -> void:
	_set_up()
	one.memory.was_held = true
	joins()
	game.clock.advance(4.1)
	check("whoever was in its arms is found out", goes(60.0, func() -> bool: return squad.rescue.is_infected(one)))
	check("and is their enemy", alife.is_hostile(james, one) and not with_them())


func _lost() -> void:
	_set_up()
	joins()
	var id := one.id_of()
	one.enter(Building.place("apt_2403"), 500.0)
	one.mind.senses.forget()
	one.mind.senses.ears = 0.0
	game.building.camp = false
	check("whoever is gone for good is given up", goes(90.0, func() -> bool: return not squad.rescue.with.has(id)))
	check("and lives on in their own way", one.living().job or alife.band_of(one).wants != Band.Wants.REST or alife.band_of(one)._until > 0.0)
	game.building.camp = true


func _keeps() -> void:
	for i in 4: # as in _flies
		_set_up()
		if joins():
			break
	var kept := squad.rescue.to_save()
	kept = str_to_var(var_to_str(kept))
	squad.rescue.with.clear()
	one.enter(Building.place("hall_24_east"), 300.0)
	squad.rescue.from_save(kept)
	goes(0.2)
	check("a saved game keeps them together", with_them() and one.place == james.place)
	one.needs.levels.food = 0.9
	alife.pass_hours(6.0)
	check("and so does a long sleep", with_them() and one.place == james.place)


## Only Rynn walks, by hand, and goes the way that `legs` says: [place, x where he comes in, x where he goes to]. Returns how
## often the one behind him was not there some seconds later.
func _leads_through(legs: Array, waits := 9.0) -> int:
	var left := 0
	for leg: Array in legs:
		if leg[0] != "":
			game.sounds.play_from(james.place, "door", game, james.x, 0.4)
			game.place_called(Building.place(leg[0]))
			james.enter(Building.place(leg[0]), leg[1])
		var gone := 0.0
		var there := false
		var beside := 0.0
		while gone < 60.0 and beside < 2.0:
			beside = beside + STEP if there and one.place == james.place and absf(one.x - james.x) < 260.0 else 0.0
			if not there:
				for bar: SideDoor in game.building._bars(james.place, james.x, leg[2]):
					bar.locked = false
					bar.is_open = true
					bar.amount = 1.0
				there = james.walk_to(leg[2], Soldier.WALKS, STEP)
				if there:
					james.start(Soldier.Does.STANDS)
					gone = 60.0 - waits
			game.clock.advance(STEP / 180.0)
			squad.rescue._mind_ways()
			squad.rescue.with[one.id_of()].wanders_in = 99.0
			alife._process(STEP)
			gone += STEP
		if one.place != james.place or absf(one.x - james.x) > 260.0:
			left += 1
			print("      left behind: he is in %s %d, they are in %s %d (%s, knows %s)" % [Building.short(james.place), james.x, Building.short(one.place), one.x, Soldier.Does.keys()[one.does], one.mind.senses.last_known(james.id_of())])
	return left


## From the hall into a flat and out again, round the corner, down the stairs, into another flat.
func _tour() -> Array:
	var legs := []
	var flat: Array = Building.ROOMS["apt_2603"]
	var width := game.building.width(Building.place("apt_2603"))
	legs.append(["", 0.0, flat[2]])
	legs.append(["apt_2603", flat[3], width * 0.4 if flat[3] > width * 0.5 else width * 0.6])
	legs.append(["", 0.0, flat[3]])
	legs.append([CAMP, flat[2], 700.0])
	game.building.chained = false
	var at := Building.place(CAMP)
	for next: String in ["stairs_26", "hall_25_west", "hall_24_north", "apt_2401"]:
		var way := Walking.find(game, at, legs[-1][2], Building.place(next), 300.0, ["apt_2401"])
		if way.is_empty():
			print("      no way to ", next)
		for one_way: Array in way:
			legs.append(["", 0.0, one_way[1]])
			legs.append([Building.short(one_way[0]), one_way[2], one_way[2]])
			at = one_way[0]
	return legs


func _doors() -> void:
	_set_up()
	joins()
	goes(4.0)
	conner.enter(Squad.ROOF, squad.door_x())
	squad.task = Squad.Task.SEARCH
	game.building.camp = false # else they wait there
	squad.sweep.solo = false
	var legs := _tour()
	print("      ", legs)
	check("whoever follows a soldier comes along through every door", _leads_through(legs) == 0)


## With the elevator repaired and running: the numbers above its doors show where he got off.
func _lift() -> void:
	_set_up()
	joins()
	goes(4.0)
	conner.enter(Squad.ROOF, squad.door_x())
	squad.task = Squad.Task.SEARCH
	game.building.camp = false
	squad.sweep.solo = false
	game.building.shaft_rope = false
	game.building.lift_work = Building.LIFT_TAKES
	for number: int in game.building.live:
		game.building.live[number] = true
	for section: String in game.building.plugs:
		game.building.plugs[section] = true
	var top: Array = Building.SHAFT_AT[26]
	var low: Array = Building.SHAFT_AT[23]
	check("behind him into the elevator, three floors down", _leads_through([["", 0.0, top[1]], [low[0], low[1], low[1]]]) == 0)


## The same, but he has a long start.
func _behind() -> void:
	_set_up()
	joins()
	goes(4.0)
	conner.enter(Squad.ROOF, squad.door_x())
	squad.task = Squad.Task.SEARCH
	game.building.camp = false
	squad.sweep.solo = false
	var flat: Array = Building.ROOMS["apt_2603"]
	one.x = clampf(flat[2] - 420.0, 60.0, 3000.0)
	james.x = flat[2] - 60.0
	goes(0.0)
	check("also from far behind", _leads_through(_tour().slice(1, 4), 14.0) == 0)


## Clean: one of the soldiers walks them up to the helicopter and comes back.
func _goes_up() -> void:
	_set_up()
	joins()
	squad.rescue.with[one.id_of()].clean = true
	check("one of them sets out with whoever is clean", goes(40.0, func() -> bool: return not squad.rescue._up.is_empty()))
	check("up the rope to the fire", goes(120.0, func() -> bool: return squad.rescue.is_up(one)) and one.place == Squad.ROOF)
	check("and he comes back down", goes(120.0, func() -> bool: return squad.rescue._up.is_empty()) and [james, conner].all(func(man: Soldier) -> bool: return man.place == Building.place(CAMP)))
	check("they wait up there", goes(30.0) and with_them() and one.place == Squad.ROOF and absf(one.x - RoofCamp.FIRE_AT) < 260.0)
	await shot("rescue_up")
	var kept: Dictionary = str_to_var(var_to_str(squad.rescue.to_save()))
	squad.rescue.with.clear()
	one.enter(Building.place(CAMP), 300.0)
	squad.rescue.from_save(kept)
	goes(0.2)
	check("also in a saved game", squad.rescue.is_up(one) and one.place == Squad.ROOF)
	var called := one.called
	var id := one.id_of()
	squad.rescue.leave()
	check("and fly out", called in squad.rescue.flown and alife.person(id) == null)


## No ID: half of them run, and are shot. The dice decide, so it is tried until both have happened.
func _without_id(runs: bool) -> bool:
	for i in 12:
		seed(i)
		_set_up(CAMP, 700.0, {papers = false, home = "" if runs else "apt_2603"})
		goes(20.0, func() -> bool: return squad.rescue.wanted.has(one.id_of()) or squad.rescue._check.get("step", -1) == Rescue.Step.QUESTION)
		if squad.rescue.wanted.has(one.id_of()) == runs:
			return true
	return false


func _runs() -> void:
	check("some of those without an ID run", _without_id(true))
	check("and are enemies from then on", alife.is_hostile(james, one) and not with_them())
	check("they run from the soldiers", goes(1.5) and alife.band_of(one).wants == Band.Wants.FLEE)
	await shot("rescue_runs")
	check("and are shot at", goes(40.0, func() -> bool: return one.does == Soldier.Does.DEAD or not one.is_out() or james.does == Soldier.Does.SHOOTS or conner.does == Soldier.Does.SHOOTS))
	var dead := 0
	for i in 8:
		_without_id(true)
		goes(40.0, func() -> bool: return one.does == Soldier.Does.DEAD or not one.is_out())
		dead += int(one.does == Soldier.Does.DEAD or not one.is_out())
	print("      shot: %d of 8" % dead)


func _sent_home() -> void:
	check("others stay and are questioned", _without_id(false))
	goes(2.0)
	await shot("rescue_question")
	check("then a strip", goes(20.0, func() -> bool: return one.pose == "gives_arm"))
	check("clean, but nobody takes them along", goes(20.0, func() -> bool: return squad.rescue.sent.has(one.id_of())) and not with_them())
	check("nobody shoots at them yet", not alife.is_hostile(james, one))
	var about: Dictionary = squad.rescue.sent[one.id_of()]
	check("they go home", goes(120.0, func() -> bool: return one.place == Building.place("apt_2603")))
	check("and stay there", goes(60.0) and one.place == Building.place("apt_2603"))
	game.clock.advance(1.6)
	goes(0.3)
	check("after that nobody waits any longer", about.banned and not alife.is_hostile(james, one))
	one.enter(Building.place(CAMP), james.x + 200.0 * james.facing) # where he looks
	check("seen outside again, they are shot", goes(5.0, func() -> bool: return alife.is_hostile(james, one)) and goes(40.0, func() -> bool: return one.does == Soldier.Does.DEAD or james.does == Soldier.Does.SHOOTS or conner.does == Soldier.Does.SHOOTS))
	_without_id(false)
	one.memory.was_held = true
	check("the strip finds whoever is infected", goes(30.0, func() -> bool: return squad.rescue.is_infected(one)))


## Three out of four have an ID, and the dead have it in their pockets.
func _dead() -> void:
	var with_one := 0
	var all := Residents.all()
	for each: Dictionary in all:
		with_one += int(Residents.has_id(each))
	print("      %d of %d residents have an ID" % [with_one, all.size()])
	check("about three out of four", absf(float(with_one) / all.size() - 0.75) < 0.15)
	_set_up()
	alife.lose(one, null)
	var body := game.place_called(Building.place(CAMP)).get_children().filter(func(node: Node) -> bool: return node is Corpse).back() as Corpse
	var card := body.items.filter(func(item: Item) -> bool: return item != null and item.id == "other_id")
	check("it is still in the pocket", card.size() == 1 and card[0].title() == "ID of Dana Reed" and card[0].icon() != null)
	if folder:
		game.resume(Building.place(CAMP), 900.0)
		game.inventory.pockets[1] = Item.new("other_id:" + str(all[3].name))
		game.bag_screen.open(null, true)
		game.bag_screen._inspected = game.inventory.pockets[1]
		game.bag_screen.queue_redraw()
		await wait(0.4)
		await picture("rescue_id")


## A gun in their hands is enough, before anybody asks for anything. One in the pocket is not. The police may.
func _armed() -> void:
	_set_up(CAMP, 700.0, {gun = "shotgun"})
	check("they shoot at whoever carries a shotgun", goes(10.0, func() -> bool: return alife.is_hostile(james, one)))
	check("at once", goes(10.0, func() -> bool: return one.does == Soldier.Does.DEAD or not one.is_out() or james.does == Soldier.Does.SHOOTS or conner.does == Soldier.Does.SHOOTS))
	_set_up(CAMP, 700.0, {gun = "p12"})
	check("not at a pistol in the pocket", goes(4.0) and not alife.is_hostile(james, one))
	_set_up(CAMP, 700.0, {gun = "shotgun"})
	one.data.faction = "police"
	one.faction = "police"
	check("not at the police", goes(4.0) and not squad.rescue.wanted.has(one.id_of()))


## With somebody at the camp Rynn stays and keeps watch, and Conner goes on alone. Without them nobody stands guard.
func _guards() -> void:
	for i in 4: # as in _flies
		_set_up()
		if joins():
			break
	var told := {}
	var watches := 0.0
	var alone := 0.0
	var both_gone := 0.0
	squad.sweep.secured[26] = true
	game.building.rope_work = 10.0
	squad.sweep.floors = [26]
	squad.sweep._next_at = 0.0
	for i in 600:
		goes(1.0)
		told[squad.objectives.now.get("what", "")] = true
		if not with_them() or squad.rescue.is_up(one) or not squad.rescue._up.is_empty():
			break
		watches += float(james.does in [Soldier.Does.GUARDS, Soldier.Does.TESTS, Soldier.Does.DRAWS, Soldier.Does.WORKS] and james.place == one.place)
		alone += float(conner.place != james.place)
		both_gone += float(conner.place != one.place and james.place != one.place)
	print("      orders %s, Rynn with them %d s, Conner away %d s, nobody there %d s, %s" % [told.keys(), watches, alone, both_gone, squad.objectives.words()])
	var all := maxf(1.0, alone)
	check("the medic stays with whoever is with them", watches > all * 0.6 and both_gone < 60.0)
	check("and Conner goes ahead meanwhile", alone > 200.0 and told.has("scout"))
	for i in 4:
		_set_up()
		if joins():
			break
	squad.sweep.floors = [26]
	squad.sweep.secured = {26: true}
	squad.sweep._scouted = {25: true}
	squad.sweep.engines[25] = "no way"
	squad.sweep._next_at = 0.0
	game.clock.hour = 9.0
	var doors := 0
	var stays := 0
	for i in 400:
		goes(1.0)
		doors = squad.knocked.keys().filter(func(room: String) -> bool: return game.building.floor_of(Building.place(Building.ROOMS[room][1])) == 25).size()
		if not squad.objectives.protects():
			break
		stays += int(james.place == one.place)
	print("      doors on 25: %d, camp on %d, Rynn stayed %d s, %s" % [doors, squad.sweep.camp_floor, stays, squad.objectives.words()])
	check("one floor at a time: nobody knocks on the next one while somebody waits here", doors == 0 and squad.sweep.camp_floor == 26 and stays > 100)
	squad.rescue.with.clear()
	squad.test_kit.start_over()
	var idle := 0.0
	for i in 900:
		goes(1.0)
		idle += float(squad.men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.GUARDS and squad.task == Squad.Task.CAMP))
	check("without anybody to protect nobody stands guard (%d s)" % idle, idle < 30.0)


## Somebody they are after was last seen through a door, and is not there any more. He looks once and does not go back and
## forth through that door.
func _gone() -> void:
	_set_up()
	var id := one.id_of()
	squad.rescue.wanted[id] = true
	one.enter(Building.place("apt_2403"), 400.0)
	for man: Soldier in [james, conner]:
		man.mind.senses.forget()
	conner.mind.senses.be_told(id, Building.place("hall_26_west"), 1270.0)
	conner.mind.senses.knows[id].sure = 0.0
	var doors := 0
	var was_there := false
	for i in 40:
		for part in 10:
			var was := conner.place
			goes(STEP)
			doors += int(conner.place != was)
			was_there = was_there or conner.place == Building.place("hall_26_west")
	print("      went through %d doors, there %s" % [doors, was_there])
	check("he looks where they were", was_there)
	check("and does not go in and out of that door", doors <= 2)


## Met while they scout: name and address, and home again. When it is the turn of that floor they come first.
func _listed() -> void:
	_set_up("hall_24_north", 700.0, {home = "apt_2403", room = "2403"})
	var id := one.id_of()
	var rescue := squad.rescue
	squad.sweep.secured = {26: true, Sweep.TOP: true}
	squad.sweep.floors = []
	squad.sweep.camp_floor = 26
	squad.knocked.clear()
	squad.sweep._walks([24])
	check("while they scout, it is the turn of floor 26", squad.sweep.evacuates() == 26)
	check("the soldiers write down who lives where", goes(20.0, func() -> bool: return rescue.listed.has(id)) and rescue.listed[id].room == "apt_2403" and not with_them())
	check("they go home", goes(90.0, func() -> bool: return one.place == Building.place("apt_2403")))
	check("and stay in", goes(60.0) and one.place == Building.place("apt_2403") and rescue.must_stay_in(one))
	print("      ", Behavior.of(game, one).doing, " / ", squad.objectives.known_on(24))
	check("nobody shoots at them", not alife.is_hostile(james, one))
	squad._go(Squad.Task.SEARCH)
	squad.sweep._walks([24])
	rescue._next_check.clear()
	conner.enter(Building.place("hall_24_north"), 700.0)
	james.enter(Building.place("hall_24_north"), 640.0)
	conner.facing = 1.0
	one.enter(Building.place("hall_24_north"), 900.0)
	one.living().stop()
	one.living().job = {}
	alife.band_of(one).want(Band.Wants.REST)
	rescue.listed[id].until = 0.0 # they have waited long enough
	check("in the hall again, they are sent back in", goes(20.0, func() -> bool: return rescue.listed[id].until > 0.0) and goes(90.0, func() -> bool: return one.place == Building.place("apt_2403")))
	squad._go(Squad.Task.CAMP)
	game.building.posts[24] = true
	squad.sweep.secured[24] = true
	squad.sweep.floors = [26, 25]
	squad.sweep.camp_floor = 24
	for man: Soldier in [james, conner]:
		man.enter(Checkpoint.of(24)[0], Checkpoint.of(24)[1] + 40.0)
	squad.knocked.clear()
	squad.sweep.engines[24] = "no way"
	for hall: String in Building.HALLS[24]:
		squad.sweep.mended[hall] = true
	squad.sweep._leave(24)
	check("now it is the turn of floor 24", squad.sweep.evacuates() == 24)
	goes(20.0, func() -> bool: return squad._door != "")
	check("that flat comes first (%s)" % squad._door, squad._door == "apt_2403")
	check("they knock, and the door opens", goes(200.0, func() -> bool: return one.place == Building.place("hall_24_north")))
	check("and they go along", goes(40.0, with_them) and not rescue.listed.has(id))
	check("it counts as somebody at home", squad.knocked.get("apt_2403", "") == "home" or goes(20.0, func() -> bool: return squad.knocked.get("apt_2403", "") == "home"))
	check("then they give blood", goes(400.0, sampled))
	rescue.listed["nobody"] = {name = "Nobody Here", room = "apt_2406", until = 0.0, missed = 0}
	var kept: Dictionary = bytes_to_var(var_to_bytes(rescue.to_save()))
	rescue.listed.clear()
	rescue.from_save(kept)
	check("a saved game keeps the list", rescue.expects("apt_2406"))
	rescue.nobody_at("apt_2406")
	check("nobody answers once: they come back", rescue.expects("apt_2406"))
	rescue.nobody_at("apt_2406")
	check("and give up after the second time", not rescue.expects("apt_2406"))


## Wells falls back to the camp and does not get there. Whoever is in the camp already does not run on the spot, and comes.
func _helps() -> void:
	var longest := 0.0
	var comes := 0
	var tries := 0
	for turn in 6:
		seed(turn)
		_set_up()
		squad.sweep.secured[26] = true
		squad._go(Squad.Task.SEARCH)
		squad.sweep.solo = true
		var at: String = ["hall_25_south", "apt_2502"][turn % 2]
		conner.enter(Building.place(at), 500.0)
		conner.facing = 1.0
		mimic.settle()
		mimic.place = Building.place(at)
		mimic.x = 830.0
		mimic.state = Mimic.State.PURSUE
		var still := 0.0
		var last := INF
		var gone := 0.0
		var fell_back := false
		while gone < 40.0:
			goes(STEP, Callable(), true)
			gone += STEP
			still = still + STEP if james.does == Soldier.Does.WALKS and is_equal_approx(james.x, last) and james._clip == "run" else 0.0
			last = james.x
			longest = maxf(longest, still)
			fell_back = fell_back or squad.task == Squad.Task.FALL_BACK
			if fell_back and (james.place != Building.place(CAMP) or conner.place == Building.place(CAMP)):
				comes += 1
				break
		tries += int(fell_back)
	print("      fell back %d times, together again %d times, longest on the spot %.1f s" % [tries, comes, longest])
	check("nobody runs on the spot", longest < 0.6)
	check("and they get together again", tries > 0 and comes >= tries - 1)
