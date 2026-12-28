class_name ItsProgress
extends RefCounted
## Whatever the Mimic is after, it must not stand in one spot for ever, turn to and fro there, or go in and out of the same hole
## (Mimic.progress). While it is busy with something that should lead somewhere this looks at where it gets to. When that is
## nowhere for too long, it drops what it was after, leaves that be for a while, and goes somewhere else.
## Every step counts here, also those in which it only turns around.

## What should lead somewhere. In all other states it stands for a reason: it watches, sleeps, eats.
const GOES_ON := [Mimic.State.ROAM, Mimic.State.GO, Mimic.State.SEARCH, Mimic.State.LISTEN, Mimic.State.TRACK, Mimic.State.PURSUE, Mimic.State.HUNT, Mimic.State.STALK, Mimic.State.VISIT,
	Mimic.State.LEAVE, Mimic.State.OFF, Mimic.State.LURE, Mimic.State.WITHDRAW, Mimic.State.UNPLUG, Mimic.State.SLIPS]
## So many pixels to either side are one spot, and so many seconds it may stay there, in however many of these states.
const SPOT := 60.0
const STANDS := 40.0
## So many places one after the other that are only two, within so many seconds, are a loop.
const LOOP := 7
const LOOP_WITHIN := 150.0
## On a trail it notices sooner. Whoever slips to and fro through a door in front of it leaves new marks all the time, and for so many
## hours it takes up no trail of theirs.
const LOOP_ON_TRAIL := 5
const LETS_TRAIL_BE := 0.5
## Hours in which it leaves people be that it could not get at, unless they are right before it.
const LETS_BE := 0.15
## Seconds without taking up any trail, or it would be back at the same one at once.
const RESTS := 20.0

var stood := 0.0
## How often it had to get out of something, and the last time in words, for the console and for tests.
var times := 0
var last := ""
var _trails := {}
var _place := ""
var _x := 0.0
var _went := []
var _clock := 0.0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func mind(delta: float) -> void:
	_clock += delta
	if _it.place != _place:
		_place = _it.place
		_x = _it.x
		stood = 0.0
		_went.append([_place, _clock])
		if _went.size() > LOOP:
			_went.pop_front()
		if _is_loop():
			_gets_out("in and out")
		return
	if absf(_it.x - _x) > SPOT:
		_x = _it.x
		stood = 0.0
	elif _it.state == Mimic.State.BANG or _it._hole or _is_at_work(): # that ends by itself, and what comes after it counts on
		return
	elif not _it.state in GOES_ON:
		stood = 0.0
	else:
		stood += delta
		if stood > STANDS:
			_gets_out("standing")


## Nobody is right there whom it chases or fights, and it goes back and forth between the same two.
func _is_loop() -> bool:
	var many := LOOP_ON_TRAIL if _it.state == Mimic.State.TRACK else LOOP
	var first := _went.size() - many
	if first < 0 or _clock - _went[first][1] > LOOP_WITHIN or not _it.state in GOES_ON or _it._chase > 0.0:
		return false
	for i in range(first, _went.size() - 2):
		if _went[i][0] != _went[i + 2][0]:
			return false
	return true


## It stands there for a reason: it breaks a welded grille, has a rest in its nest, or the survivor is right before it.
func _is_at_work() -> bool:
	return _it.state == Mimic.State.SLIPS and _game.building.is_welded(_it.hunt.room) or _it.place == _it.nest and _it.state in [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.OFF] or _it._chase > 0.0 and _it.is_here()


## Whether it has had enough of the trail of this one for now.
func lets_be(who: String) -> bool:
	return _game.traces.now() < _trails.get(who, -INF)


func _gets_out(how: String) -> void:
	times += 1
	last = "%s, %s in %s" % [how, Mimic.State.keys()[_it.state], Building.short(_it.place)]
	stood = 0.0
	_went.clear()
	_place = ""
	var was := _it.state
	if was in [Mimic.State.TRACK, Mimic.State.ROAM] and _it._trail_of: # it goes over from the one to the other and back
		_trails[_it._trail_of] = _game.traces.now() + LETS_TRAIL_BE
	if was == Mimic.State.ROAM and _it._to_blood:
		_it.finds_shut(_it._goal_in)
	match was:
		Mimic.State.PURSUE:
			var them := _it._quarry()
			if them:
				_it.senses.lose(them.who)
		Mimic.State.TRACK:
			_it._read_to[_it._trail_of] = _game.traces.count
		Mimic.State.SLIPS:
			_it.hunt._gives_less_for(_it.hunt.room)
			_it.hunt.sleepers.looked_into(_it.hunt.room)
		Mimic.State.VISIT:
			_it.calls.visit.end()
	_it._cuts = []
	_it._angry_at_men = 0.0
	_it._seeks_for = -1.0
	_it._after_men = false
	_it._ambushes = false
	_it._lured = false
	_it._to_blood = false
	_it._looks = 0
	_it._way_for = []
	_it.sure = 0.0
	_it.calm = maxf(_it.calm, RESTS)
	_it._leaves_men_until = maxf(_it._leaves_men_until, _game.traces.now() + LETS_BE)
	_goes_elsewhere()


## Another hall on its floor, not the one here, or out of the room or the duct it is in: by whichever way there is, and through a
## door that is shut if there is no other.
func _goes_elsewhere() -> void:
	var halls: Array = Building.HALLS.get(_game.building.floor_of(_it.place), []).map(func(hall: String) -> String: return Building.place(hall))
	halls.shuffle()
	for hall: String in halls:
		if hall == _it.place or not GameMap.has(Building.short(hall)):
			continue
		var to := _game.building.width(hall) * randf_range(0.3, 0.7)
		if _it._route(_it.place, _it.x, hall, to, true).is_empty() and _it._route(_it.place, _it.x, hall, to).is_empty():
			continue
		_it._goal_in = hall
		_it._goal = to
		_it.state = Mimic.State.ROAM
		if not _game.building.is_hall(_it.place) and not Building.is_duct(_it.place) and _it._route(_it.place, _it.x, hall, to, true).is_empty():
			_it._shut_in = true # only by breaking out
			_it.state = Mimic.State.LEAVE
		return
	_it._next_walk()
