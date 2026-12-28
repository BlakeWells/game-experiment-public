class_name SeatList
extends RefCounted
## Who gets into the helicopter, and when (`game.squad.seats`). It has eight seats besides the one of the pilot, and the soldiers
## who came with it need theirs: six are free with two of them, four with four. Whom they saw first is first, in the line for the
## blood test (TestLine) and here.
##
## As soon as there are as many people with a clean test on the roof as there are free seats, the pilot flies them out, and
## comes back for the next ones (Flight.shuttle). The soldiers stay and go on. The last flight is the one that the soldiers
## leave with, or the one that the survivor gets into, see Helicopter.

const ALL := 8
## Seconds between two looks, and that she waits for those who have been called to the door.
const LOOKS := 0.5
const WAITS := 40.0
## When the soldiers have to leave and there are more people with a clean test than seats, she flies some of them out first. That may
## make all of them so many hours late.
const LATE := 8.0
const CALLS := ["\"All seats taken! Get in! I fly you to the ship and come back for the rest!\"", "\"That's a full load! Everybody by the fire, on board! Three hours, then I'm back!\""]
const TELLS := ["Valkyrie-Two to ground team. Full load. I lift now and I'm back in three hours.", "Valkyrie-Two to ground team. Every seat is taken. Taking them home. Back in three hours."]
const BACK := "Valkyrie-Two to ground team. I'm back on the roof. Empty seats. Bring me the next ones."

## By id, "player" for the survivor: the hour at which the first of the soldiers saw them. Whoever missed their turn stands
## there with a later one.
var seen := {}
## They are getting in, for so many seconds now.
var is_loading := false
## How many are in it for this flight.
var boarded := 0
var _for := 0.0
var _looks_in := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


## Seats that are left for others than the soldiers.
func spare() -> int:
	return ALL - _squad.men.size() - _squad.vanguard.men.size()


## More people with a clean test than seats: one flight more, before the soldiers leave with the last ones.
func flies_first() -> bool:
	var flight := _game.flight
	if flight.broken or _squad.leaves_for_good or _squad._chased or not _squad.pilot.can_fly() or flight.hours_left() < -LATE:
		return false
	return _squad.rescue.people().filter(func(one: Folk) -> bool: return one.is_fit() and _squad.rescue.may_go_up(one)).size() > spare() - boarded


## Those with a clean test who wait up there, the first one first.
func ready() -> Array:
	var all := _squad.rescue.people().filter(func(one: Folk) -> bool: return one.place == Squad.ROOF and _squad.rescue.may_go_up(one) and not Medics.is_nurse(one))
	all.sort_custom(func(a: Folk, b: Folk) -> bool: return at(a.id_of()) < at(b.id_of()))
	return all


## Whether that one is among those who still find a seat.
func has_seat(one: Folk) -> bool:
	return one in ready().slice(0, maxi(0, spare() - boarded)) or Medics.is_nurse(one)


func at(id: String) -> float:
	return seen.get(id, INF)


## One of the soldiers has this one in front of him.
func notes(id: String) -> void:
	if not seen.has(id):
		seen[id] = _game.traces.now()


## Puts them in the order in which they were seen. Nobody whom the soldiers have not seen yet goes before somebody whom they have.
func sort(ids: Array[String]) -> void:
	var was := ids.duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool: return at(a) < at(b) or at(a) == at(b) and was.find(a) < was.find(b))


## Somebody goes first, or has missed their turn and goes last.
func moves(id: String, first: bool) -> void:
	var all := seen.values().filter(func(hour: float) -> bool: return hour < INF)
	seen[id] = (all.min() if all else _game.traces.now()) - 0.01 if first else _game.traces.now()


func run(delta: float) -> void:
	_looks_in -= delta
	if _looks_in <= 0.0:
		_looks_in = LOOKS
		_look_round()
	var pilot := _squad.pilot
	if _game.flight.is_landed() and not pilot.is_out() and pilot.does == Soldier.Does.ABOARD and _squad.task != Squad.Task.BOARD: # she is back
		pilot.enter(Squad.ROOF, _squad.door_x() + 30.0)
		pilot.start(Soldier.Does.STANDS)
		_squad.radio.calls(BACK, pilot, "all", true)
	if is_loading:
		_load(delta)
	elif _can_fly() and ready().size() >= spare():
		is_loading = true
		_for = 0.0
		_squad._shout(CALLS.pick_random(), pilot)
		_squad.radio.calls(TELLS.pick_random(), pilot, "all", true)


func _look_round() -> void:
	for man in _squad.everybody():
		if not man.is_out() or not man.is_awake():
			continue
		if not seen.has(TestLine.PLAYER) and _squad._sees_survivor(man):
			seen[TestLine.PLAYER] = _game.traces.now()
		for one: Folk in _game.alife.alive():
			if one is Civilian and one.place == man.place and not seen.has(one.id_of()) and man.mind.senses.has(one.id_of()):
				seen[one.id_of()] = _game.traces.now()


func _can_fly() -> bool:
	var flight := _game.flight
	return flight.is_open() and not flight.broken and _squad.pilot.can_fly() and _squad.pilot.is_out() and _squad.pilot.place == Squad.ROOF and not _squad.is_wary() \
		and _squad.task in [Squad.Task.POST, Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.CHECK, Squad.Task.ESCORT] and not _squad._packs and not _squad.must_restock() and (flight.hours_left() > Flight.SHUTTLES_FOR or flies_first()) and not _squad.test_kit.is_with(_squad.pilot)


## Rescue lets them run to the door meanwhile. She gets in last.
func _load(delta: float) -> void:
	_for += delta
	var pilot := _squad.pilot
	if not _game.flight.is_landed() or _game.flight.broken or not pilot.can_fly() or not pilot.is_out() or _squad.task == Squad.Task.BOARD:
		is_loading = false
		return
	if _for < WAITS and boarded < spare() and not ready().is_empty():
		return
	if pilot.does == Soldier.Does.BOARDS:
		if pilot._for > 0.7:
			pilot.start(Soldier.Does.ABOARD)
			lifts()
			_game.event_log.note("saved", "The helicopter flies out full, and comes back in three hours", Squad.ROOF)
			_game.flight.shuttle()
	elif pilot.walk_to(_squad.door_x(), Soldier.HURRIES, delta):
		pilot.start(Soldier.Does.BOARDS)


## This one runs to the door now.
func calls_in(one: Folk) -> bool:
	return is_loading and boarded < spare() and one in ready().slice(0, spare() - boarded)


## Somebody sits in it now.
func takes() -> void:
	boarded += 1


## It is off with them.
func lifts() -> void:
	boarded = 0
	is_loading = false


## Hours went by at once: every full load is off and back.
func skip() -> void:
	is_loading = false
	if _can_fly() and ready().size() + boarded >= spare():
		for one: Folk in ready().slice(0, maxi(0, spare() - boarded)):
			_squad.rescue.boards(one)
		_squad.pilot.start(Soldier.Does.ABOARD)
		lifts()
		_game.flight.shuttle()


## A new stay: nobody has a place in the line any more.
func start_over() -> void:
	seen.clear()
	is_loading = false
	boarded = 0


func to_save() -> Dictionary:
	return {seen = seen.duplicate(), boarded = boarded}


func from_save(kept: Dictionary) -> void:
	start_over()
	seen = kept.get("seen", {}).duplicate()
	boarded = kept.get("boarded", 0)
