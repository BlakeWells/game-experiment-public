extends "res://dev/waiting.gd"
## Development only: the soldiers leave, and everybody with a clean test leaves with them, wherever they wait. After `--`: parts
## to run only those.

const LEAVES := ["roof", "below", "far", "both", "restock", "more", "full", "asleep", "cop", "alone", "chased", "timed", "pilot", "skips", "untested", "four", "restock_full", "me"]

var began := {}


func _parts() -> Array:
	return LEAVES


## So many people with a clean test. With `up` they are at the fire already.
func _tested(many: int, up: bool) -> void:
	_people(many)
	for other in all:
		squad.rescue.with[other.id_of()].merge({sampled = true, clean = true, up = up, result_at = 0.0}, true)
		if up:
			other.enter(Squad.ROOF, squad.rescue._spot_at_fire(other))
	squad.pilot.enter(Squad.ROOF, squad.door_x() - 40.0)
	squad.pilot.start(Soldier.Does.STANDS)
	began = {}
	for other in all:
		began[other.id_of()] = other.called
	squad.rescue.flown.clear()


func _step(seconds: float, until := Callable()) -> bool:
	var gone := 0.0
	while gone < seconds:
		if goes(5.0, until):
			if until.is_valid():
				return true
		game.flight._process(5.0)
		gone += 5.0
	return false


func _left() -> Array:
	return began.keys().filter(func(id: String) -> bool: return alife.person(id) != null).map(func(id: String) -> String:
		var other := alife.person(id)
		return "%s %s %d %s%s" % [other.called, Building.short(other.place), other.x, Soldier.Does.keys()[other.does], "" if squad.rescue.has(other) else " on their own"])


## Until they are off.
func _departs(called: String, seconds := 600.0) -> void:
	var off := _step(seconds, func() -> bool: return squad.task == Squad.Task.AWAY)
	check("%s: they take off" % called, off)
	check("%s: nobody with a clean test is left behind %s" % [called, _left()], _left().is_empty())


func _roof() -> void:
	_tested(4, true)
	goes(10.0)
	game.flight.stay(1.4)
	_departs("at the fire")


func _below() -> void:
	_tested(4, false)
	goes(10.0)
	game.flight.stay(1.35)
	_departs("in the camp on 26")


func _far() -> void:
	_tested(5, false)
	game.building.posts[24] = true
	game.building.shaft_rope = true
	squad.sweep.secured[24] = true
	squad.sweep.camp_floor = 24
	var at: Array = Checkpoint.of(24)
	for man: Soldier in [james, conner]:
		man.enter(at[0], at[1] + 40.0)
	for other in all:
		other.enter(at[0], at[1] + 200.0)
		for man: Soldier in [james, conner]:
			other.mind.senses.be_told(man.id_of(), man.place, man.x)
			man.mind.senses.be_told(other.id_of(), other.place, other.x)
	goes(10.0)
	game.flight.stay(1.35)
	_departs("in the camp on 24")
	squad.sweep.camp_floor = 26


func _both() -> void:
	_tested(5, true)
	for other: Civilian in all.slice(0, 2):
		squad.rescue.with[other.id_of()].up = false
		other.enter(Building.place(CAMP), 900.0)
	goes(10.0)
	game.flight.stay(1.35)
	_departs("some up, some below")


func _restock() -> void:
	_tested(4, true)
	goes(5.0)
	squad.wants_men = true
	_departs("they fetch more men")


func _more() -> void:
	_tested(4, false)
	goes(5.0)
	squad.wants_men = true
	_departs("they fetch more men, people in the camp")


## Two more than there are seats: she flies the first ones out and comes back.
func _full() -> void:
	_tested(8, true)
	game.flight.stay(1.35)
	var off := _step(1500.0, func() -> bool: return squad.task == Squad.Task.AWAY)
	print("      off %s, flown %d, left %s" % [off, squad.rescue.flown.size(), _left()])
	check("everybody who finds no seat is told or fetched later %s" % [_left()], _left().is_empty())


func _asleep() -> void:
	_tested(4, true)
	goes(5.0)
	for other in all:
		other.start(Soldier.Does.SLEEPS)
	game.flight.stay(1.35)
	_departs("asleep at the fire")


func _cop() -> void:
	_tested(3, true)
	var cop := put("cop_%d" % randi(), "police", "roof", 1800.0, Police.roster()[0].duplicate(true)) as Officer
	alife.ascent.has_joined = true
	squad.rescue.proven[cop.id_of()] = true
	began[cop.id_of()] = cop.called
	goes(5.0)
	game.flight.stay(1.35)
	_departs("a cop as well")


## Tested, but no longer with them, for whatever reason.
func _alone() -> void:
	_tested(3, true)
	for other in all:
		squad.rescue._let_go(other)
		squad.rescue.proven[other.id_of()] = true
	goes(5.0)
	game.flight.stay(1.35)
	_departs("on their own at the fire")


func _chased() -> void:
	_tested(4, true)
	goes(5.0)
	squad._chased = true
	squad.leaves_for_good = true
	squad._go(Squad.Task.BOARD)
	_departs("in a hurry", 120.0)
	squad.leaves_for_good = false


## The helicopter goes by the clock.
func _timed() -> void:
	_tested(4, true)
	goes(5.0)
	game.flight.stay(0.01)
	_departs("the time is up")


func _pilot() -> void:
	_tested(4, true)
	for man: Soldier in [james, conner]:
		man.start(Soldier.Does.DEAD)
	squad.men.clear()
	squad._go(Squad.Task.ALONE)
	squad._alone_until = 0.0
	game.flight.stay(1.0)
	_departs("only the pilot is left")


## The survivor sleeps meanwhile.
func _skips() -> void:
	_tested(4, true)
	goes(5.0)
	game.flight.stay(3.0)
	for i in 5:
		game.clock.advance(1.0)
		game.flight._process(0.1)
		squad._process(0.1)
		alife._process(0.1)
	check("hours at once: away (%s), nobody left %s" % [Squad.Task.keys()[squad.task], _left()], squad.task == Squad.Task.AWAY and _left().is_empty())


## Nobody without a result gets in, and nobody waits for them either.
func _untested() -> void:
	_tested(4, true)
	var late: Civilian = all[3]
	squad.rescue.with[late.id_of()].merge({clean = false, sampled = false, up = false}, true)
	began.erase(late.id_of())
	game.flight.stay(1.35)
	_departs("with somebody who had no test")
	check("whoever had no test stays behind", alife.person(late.id_of()) != null and not squad.rescue.proven.has(late.id_of()))


## Four soldiers leave four seats.
func _four() -> void:
	_tested(6, true)
	squad._musters(4)
	for i in squad.men.size():
		squad.men[i].enter(Squad.ROOF, squad.door_x() - 80.0 - 40.0 * i)
		squad.men[i].start(Soldier.Does.STANDS)
	squad._go(Squad.Task.POST)
	check("four seats are left (%d)" % squad.seats.spare(), squad.seats.spare() == 4)
	game.flight.stay(1.0)
	_departs("six people, four seats", 1500.0)


func _restock_full() -> void:
	_tested(8, true)
	goes(5.0)
	squad.wants_men = true
	_departs("they fetch more men, and there are too many", 1500.0)


## The survivor stands up there with a clean test: they call, wait a moment, and go.
func _me() -> void:
	_tested(2, true)
	game.resume(Squad.ROOF, 1500.0)
	squad.screening.stage = Screening.Stage.CLEAN
	squad.cleared = {day = game.clock.day}
	squad.screening._ready_at = game.traces.now()
	squad._go(Squad.Task.BOARD)
	goes(3.0)
	check("they call the survivor as well", squad.rescue._has_called_me)
	goes(30.0)
	check("and wait", squad.task == Squad.Task.BOARD)
	goes(40.0)
	check("but not for ever", squad.task == Squad.Task.AWAY)
