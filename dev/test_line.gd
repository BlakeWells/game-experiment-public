extends "res://dev/residents_saved.gd"
## Development only: the line for the blood test, see TestLine. After `--`: a part to run only that, or a folder for pictures.

const IN_LINE := ["line", "guards", "survivor", "favour", "sleeps", "dull", "clever", "cleverest", "warned", "watches", "furious", "keeps_line", "seen_first", "full", "from_the_roof", "officer"]
const ME := TestLine.PLAYER

var two: Civilian
var three: Civilian


func _parts() -> Array:
	return IN_LINE


func _more(called: String, x: float) -> Civilian:
	var other := put("test_%d" % randi(), "survivors", CAMP, x, {name = called, room = "2404", does = "settles", home = "", pack = ["water"], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, temper = 0.3, papers = true}) as Civilian
	other.facing = -1.0
	return other


## Three residents whom they have taken in already.
func _three() -> void:
	GameMap.now.get("cast", {}).erase("convert")
	_set_up()
	squad.seats.start_over()
	two = _more("Ann Lowe", 1010.0)
	three = _more("Ben Ortiz", 1060.0)
	for other: Civilian in [one, two, three]:
		squad.rescue._go_along(other)
		squad.rescue._take_along(other, james)
		for man: Soldier in [james, conner]:
			man.mind.senses.be_told(other.id_of(), other.place, other.x)
			other.mind.senses.be_told(man.id_of(), man.place, man.x)


func _about(other: Civilian) -> Dictionary:
	return squad.rescue.with.get(other.id_of(), {})


func _i_am_known() -> void:
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
	squad.screening.begin()
	squad.seats.moves(ME, false) # they have only just seen me


func _line() -> void:
	_three()
	check("the first one gives blood", goes(60.0, func() -> bool: return _about(one).sampled))
	check("and only that one", goes(30.0) and not _about(two).sampled and not _about(three).sampled)
	check("the box stands on the table", goes(60.0, func() -> bool: return squad.test_kit.is_on_table(26)))
	goes(40.0)
	print("      %s, medic %d" % [[one, two, three].map(func(other: Civilian) -> int: return int(other.x)), james.x])
	check("the others stand in line beside it, in their order", absf(two.x - squad.test_line.spot_of(two.id_of())) < 20.0 and two.x < three.x)
	await shot("line")
	game.clock.advance(1.05)
	check("then it is known", goes(60.0, func() -> bool: return _about(one).clean))
	check("and the next one goes", goes(60.0, func() -> bool: return _about(two).sampled) and not _about(three).sampled)
	check("Wells takes the first one up, not the medic", goes(60.0, func() -> bool: return squad.rescue.walks_up(conner)) and not squad.rescue.walks_up(james))
	check("to the helicopter", goes(120.0, func() -> bool: return squad.rescue.is_up(one)))
	check("and the medic is still there", james.place == Building.place(CAMP))


func _guards() -> void:
	_three()
	goes(60.0, func() -> bool: return squad.test_kit.is_on_table(26))
	check("the camp stays and the helicopter waits", squad.test_line.holds_camp() and squad.test_line.holds_craft())
	squad.sweep._next_at = 0.0
	squad.sweep.secured = {27: true, 26: true}
	squad.sweep.floors = [26]
	squad.sweep._since = {26: game.traces.now() - 30.0}
	game.building.live[26] = false # no box to mend
	check("Wells goes on alone", goes(60.0, func() -> bool: return squad.task == Squad.Task.SEARCH and squad.sweep.solo))
	check("to look round", squad.sweep.is_scouting())
	check("the medic guards the hall", goes(60.0, func() -> bool: return conner.place != james.place) and squad.test_line.guards(james))
	goes(20.0)
	check("and stays there", james.place == Building.place(CAMP) and squad.rests_on() == 26 and [one, two, three].all(func(other: Civilian) -> bool: return other.place == james.place))
	game.clock.advance(1.1)
	check("called back for whoever is clean", goes(60.0, func() -> bool: return _about(one).clean) and squad.sweep.floor_now == 0)
	check("he walks them up", goes(240.0, func() -> bool: return squad.rescue.walks_up(conner)))


func _survivor() -> void:
	_three()
	goes(60.0, func() -> bool: return _about(one).sampled)
	_i_am_known()
	check("the survivor has to wait", squad.screening.can_draw(james) and squad.screening.draw_by(james) == "in_line" and squad.test_line.number_of(ME) == 3)
	print("      %s" % squad.test_line.in_words())
	check("about 9 hours", absf(squad.test_line.hours_until(ME) - 3.0 * Screening.TAKES) < 0.3)
	squad.rescue.with.erase(two.id_of())
	squad.rescue.with.erase(three.id_of())
	check("whoever leaves makes room", squad.test_line.number_of(ME) == 1)
	three.enter("", 0.0)
	two.enter(Building.place("hall_23_north"), 200.0)
	_about(one).result_at = game.traces.now()
	_about(one).clean = true
	_about(one).up = true
	goes(1.0)
	check("then it is their turn", squad.test_line.turn == ME)
	check("Wells goes to the door", goes(20.0, func() -> bool: return squad.test_line.at_door != ""))
	check("and knocks", goes(240.0, func() -> bool: return squad.test_line.has_knocked))
	check("the medic is not with him", james.place == Building.place(CAMP) and conner.place == Building.place(Building.ROOMS[Flats.HOME][1]))
	check("nobody else gets the box meanwhile", squad.test_line.may_give(ME))
	two.enter(Building.place(CAMP), 1010.0)
	squad.rescue._take_along(two, james)
	james.mind.senses.be_told(two.id_of(), two.place, two.x)
	check("they wait an hour", not squad.test_line.may_give(two.id_of()))
	game.clock.advance(1.05)
	check("then the next one goes", goes(60.0, func() -> bool: return _about(two).sampled))
	check("and the survivor is last", squad.test_line.number_of(ME) == 1 and squad.test_line.has(ME) and not squad.test_line.may_give(ME))


func _favour() -> void:
	_three()
	goes(60.0, func() -> bool: return _about(one).sampled)
	_i_am_known()
	squad.screening.draw_by(james)
	game.factions.all.military.standing = 0.0
	check("a stranger may not go first", james.can_skip_line() and james.skip_line() == "no_skipping" and squad.test_line.number_of(ME) == 3)
	game.factions.all.military.standing = 0.6
	check("a friend may", james.skip_line() == "skips_line" and squad.test_line.number_of(ME) == 1)
	check("which the others do not like", two.mind.opinions.of("player") < 0.0)
	check("not twice", not james.can_skip_line())
	game.factions.all.military.standing = 0.0


## Hours that go by at once.
func _sleeps() -> void:
	_three()
	goes(60.0, func() -> bool: return _about(one).sampled)
	_i_am_known()
	squad.screening.draw_by(james)
	check("the phone knows when", absf(squad.test_line.calls_in() - 3.0 * Screening.TAKES) < 0.3 and "my turn in" in PhoneAlert.test_words(game))
	game.clock.advance(2.3)
	squad.test_line.skip(2.3)
	check("after two hours the third one is at it", _about(two).sampled and _about(three).sampled and squad.test_line.number_of(ME) == 1 and absf(squad.test_kit.hours_left() - 0.7) < 0.15)
	game.clock.advance(0.8)
	squad.test_line.skip(0.8)
	check("then it is the survivor's turn", squad.test_line.turn == ME)


## A convert that shows an ID, with that much in its head.
## Soldiers know a convert at once by their goggles. How one stands in line only counts with that switched off, see Cast.
func _false_one(wits: int) -> Convert:
	_three()
	GameMap.now.get_or_add("cast", {}).get_or_add("convert", {}).seen_through = false
	goes(60.0, func() -> bool: return _about(one).sampled)
	for old: Convert in game.converts.alive():
		old.die()
	var it: Convert = game.converts.make()
	it.memory.wits = wits
	it.enter(Building.place(CAMP), 1150.0)
	it.start(Convert.Does.ROAMS)
	it.facing = -1.0
	for man: Soldier in [james, conner]:
		man.mind.senses.be_told(it.id_of(), it.place, it.x, 1.0)
		it.mind.senses.be_told(man.id_of(), man.place, man.x, 1.0)
		man.mind.senses._of(it.id_of()).has_it = true
		it.mind.senses._of(man.id_of()).has_it = true
	for i in 40:
		it.memory.erase("joins_at")
		if squad.test_line.takes_in(it, james):
			break
	return it


func _with(it: Convert, seconds: float, until := Callable()) -> bool:
	var gone := 0.0
	while gone < seconds:
		it.live(STEP)
		goes(STEP)
		gone += STEP
		if until.is_valid() and until.call():
			return true
	return not until.is_valid()


func _dull() -> void:
	var it := _false_one(2)
	check("a convert shows an ID", it.does == Convert.Does.WAITS)
	check("and gets in line", _with(it, 30.0, func() -> bool: return it.id_of() in squad.test_line.order))
	check("behind the others", squad.test_line.number_of(it.id_of()) == 3 and _with(it, 20.0) and absf(it.x - squad.test_line.spot_of(it.id_of())) < 30.0)
	await shot("false_one")
	squad.rescue.with.erase(two.id_of())
	squad.rescue.with.erase(three.id_of())
	_about(one).result_at = game.traces.now()
	_about(one).clean = true
	check("a dull one attacks when it is called", _with(it, 60.0, func() -> bool: return it.is_open()))
	it.die()


func _clever() -> void:
	var it := _false_one(3)
	_with(it, 12.0)
	check("a clever one waits in line", it.does == Convert.Does.WAITS)
	squad.rescue.with.erase(two.id_of())
	squad.rescue.with.erase(three.id_of())
	_about(one).result_at = game.traces.now() + 0.1
	check("and slips away before its turn", _with(it, 30.0, func() -> bool: return it.does != Convert.Does.WAITS) and not it.is_open() and not squad.test_line.has(it.id_of()))
	it.die()


func _cleverest() -> void:
	var it := _false_one(4)
	_with(it, 12.0)
	check("the cleverest waits while both are there", it.does == Convert.Does.WAITS and not it.is_open())
	conner.enter(Building.place("hall_26_west") if GameMap.has("hall_26_west") else Squad.ROOF, 500.0)
	squad._go(Squad.Task.SEARCH)
	squad.sweep.solo = true
	squad.sweep._walks([26])
	it.mind.senses.forget()
	check("and attacks once the medic is alone", _with(it, 60.0, func() -> bool:
		it.mind.senses.be_told(james.id_of(), james.place, james.x)
		it.mind.senses._of(james.id_of()).has_it = true
		return it.is_open()))
	it.die()


func _warned() -> void:
	var it := _false_one(3)
	_with(it, 10.0)
	check("nobody can warn of what they do not know", not james.knows_false_one())
	it.memory.heard = {"Which flat did you say?": true}
	check("whoever has caught it in a lie can", james.knows_false_one())
	var before: float = game.factions.all.military.standing
	james.warn_of_false_one()
	check("that makes a friend", game.factions.all.military.standing > before)
	check("and it shows its face", it.is_open() and james.mind.knows_face(it.id_of()))
	it.die()


## Behind the grille in the ceiling, with all of them in sight.
func _it_watches() -> void:
	mimic.settle()
	mimic._beaten = false
	mimic.hurt_until = 0.0
	mimic.calm = 0.0
	mimic.fury = 0.0
	mimic.anger = 0.0
	mimic.mood.now = Vector2.ZERO
	mimic.state = Mimic.State.SPY
	mimic._spot = [Building.place(CAMP), 1000.0, Building.place(CAMP), 1000.0]
	mimic.place = Building.place(CAMP)
	mimic.x = 1000.0
	mimic._line_from = -INF
	mimic._splits_until = -INF
	_it_notices([james, conner, one, two, three])


func _it_notices(people: Array) -> void:
	mimic.senses.forget()
	for each: Soldier in people:
		mimic.senses.notice(each.id_of(), each.place, each.x)


func _watches() -> void:
	_three()
	goes(60.0, func() -> bool: return _about(one).sampled)
	var stayed := 0
	var struck := 0
	for i in 60:
		seed(i)
		_it_watches()
		mimic._mind_line(5.0)
		if not mimic._is_after_line():
			continue
		stayed += 1
		mimic._mind_line(5.0)
		if mimic.state != Mimic.State.SPY:
			check("it does not go for them while they are together", false)
		_it_notices([james, one, two, three]) # Wells has left
		mimic._mind_line(5.0)
		struck += int(mimic.state == Mimic.State.PURSUE)
	print("      watched %d of 60, attacked after they separated: %d" % [stayed, struck])
	check("it may watch the line", stayed > 15 and stayed < 50)
	check("and may attack once they separate", struck > 3 and struck < stayed)
	_it_watches()
	mimic.senses.forget()
	mimic._mind_line(5.0)
	check("whom it has not noticed it does not know of", not mimic._is_after_line() and mimic.state == Mimic.State.SPY)
	mimic.state = Mimic.State.AWAY


func _furious() -> void:
	_three()
	goes(60.0, func() -> bool: return _about(one).sampled)
	_it_watches()
	mimic.fury = 60.0
	mimic._mind_line(5.0)
	check("furious it attacks at once", mimic.state == Mimic.State.PURSUE)
	mimic.fury = 0.0
	mimic.state = Mimic.State.AWAY


func _keeps_line() -> void:
	_three()
	goes(60.0, func() -> bool: return _about(one).sampled)
	_i_am_known()
	squad.screening.draw_by(james)
	var kept: Dictionary = str_to_var(var_to_str(squad.test_line.to_save()))
	var before := squad.test_line.order.duplicate()
	squad.test_line.start_over()
	squad.test_line.from_save(kept)
	check("a saved game keeps the order", before.size() == 3 and squad.test_line.waiting() == before and squad.test_line.calls_in() > 2.5)


## Whom they saw first is first, whoever asked for the test before.
func _seen_first() -> void:
	_three()
	squad.seats.start_over()
	squad.seats.seen = {three.id_of(): 1.0, one.id_of(): 2.0, two.id_of(): 3.0}
	check("the line goes by who was seen first", squad.test_line.waiting() == [three.id_of(), one.id_of(), two.id_of()])
	_i_am_known()
	squad.seats.seen[ME] = 1.5
	squad.test_line.joins(ME)
	check("I am second, although I asked last", squad.test_line.waiting()[1] == ME)
	squad.test_line._begin_turn(ME)
	squad.test_line._misses_turn()
	check("who misses their turn is last", squad.test_line.waiting()[-1] == ME)
	squad.seats.moves(ME, true)
	check("and with a favour first", squad.test_line.waiting()[0] == ME)


## Six people with a clean test: she flies them out and comes back, and the soldiers stay.
func _full() -> void:
	_three()
	var all := [one, two, three]
	for i in 4:
		var other := _more("Extra %d" % i, 1000.0 + 20.0 * i)
		all.append(other)
		squad.rescue._go_along(other)
		squad.rescue._take_along(other, james)
	squad.men.assign([james, conner])
	game.flight.lasts = 60.0
	game.flight.stay(60.0)
	check("with two of them six seats are left, with four of them four", squad.seats.spare() == 6)
	squad.seats.seen = {}
	for i in all.size():
		squad.seats.seen[all[i].id_of()] = float(i)
		squad.rescue.with[all[i].id_of()].merge({sampled = true, clean = true, up = true}, true)
		if i != 5:
			all[i].enter(Squad.ROOF, RoofCamp.FIRE_AT + 40.0 * i)
	squad.pilot.enter(Squad.ROOF, squad.door_x() + 30.0)
	squad.pilot.start(Soldier.Does.STANDS)
	all[6].enter(Squad.ROOF, RoofCamp.FIRE_AT)
	squad.rescue.with.erase(all[6].id_of())
	goes(5.0)
	check("with five she waits", game.flight.is_landed() and not squad.seats.is_loading)
	squad.rescue.with[all[6].id_of()] = {sampled = true, clean = true, result_at = 0.0, up = true, man = james}
	check("with six she calls them in", goes(5.0, func() -> bool: return squad.seats.is_loading))
	check("and flies", goes(60.0, func() -> bool: return game.flight.shuttles))
	check("with all six (%s)" % [squad.rescue.flown], squad.rescue.flown.size() == 6)
	check("the soldiers are still here", squad.is_out() and squad.task != Squad.Task.AWAY and squad.men.all(func(man: Soldier) -> bool: return man.is_out()))
	squad.from_save(str_to_var(var_to_str(squad.to_save())))
	check("a saved game knows that she is away", not squad.pilot.is_out() and squad.is_out())
	game.flight._go(Flight.State.GONE)
	game.flight.shuttles = true
	goes(10.0)
	check("and nobody takes it for the end", squad.is_out() and game.flight.is_called() and absf(game.flight._back_at - game.traces.now() - 3.0) < 0.3)
	game.flight._back_at = 0.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 60.0
	goes(2.0)
	check("then she is back", squad.pilot.is_out() and squad.pilot.place == Squad.ROOF and not game.flight.shuttles)


## Somebody who came up by themselves: down to the line first.
func _from_the_roof() -> void:
	_three()
	squad.pilot.enter(Squad.ROOF, squad.door_x())
	squad.pilot.start(Soldier.Does.STANDS)
	one.enter(Squad.ROOF, squad.door_x() - 200.0)
	squad.rescue.with.erase(one.id_of())
	squad.pilot.mind.senses.be_told(one.id_of(), one.place, one.x)
	check("the pilot sends them into the line", goes(30.0, func() -> bool: return squad.rescue.has(one)))
	check("nobody lets them in", not squad.rescue.may_go_up(one) and not squad.rescue.proves(one, 10.0))
	check("they go down to the camp (%s)" % one.place, goes(200.0, func() -> bool: return one.place == Building.place(CAMP)))


func _officer() -> void:
	_set_up()
	alife.remove(one)
	var cop := put("test_cop", "police", CAMP, james.x + 150.0, {name = "Frank Delgado", does = "patrols", home = "", woman = false}) as Officer
	alife.ascent.has_joined = true
	cop.start(Soldier.Does.STANDS)
	james.mind.senses.be_told(cop.id_of(), cop.place, cop.x)
	check("police have the same test", goes(90.0, func() -> bool: return _about(cop).get("sampled", false)))
	game.clock.advance(1.05)
	check("and are clean an hour later", goes(90.0, func() -> bool: return squad.rescue.may_go_up(cop)))
	check("back to their work with that", not squad.rescue.has(cop))
	alife.ascent.has_joined = false
