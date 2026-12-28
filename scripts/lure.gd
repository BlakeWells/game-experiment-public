class_name Lure
extends RefCounted
## How a convert keeps the survivor around (`convert.lure`). It walks up, begins to talk, comes along when they walk on and begins
## again with something else, and meanwhile the Mimic is on its way. The face opens when that is there, when the survivor
## runs or hides, when they were rude twice, or when it has run out of patience. See LureTalk for what it says.
##
## It says a few things that cannot be true. `slips` has those that it has said so far, and whoever puts a finger on the right
## one has unmasked it without a fight: it stands there, lets them go, and does not come again for a while.

## Conversations that it begins at one meeting, and seconds from one to the next.
const TALKS := 3
const AGAIN := Vector2(7.0, 11.0)
## Between two things that it says meanwhile, and between two calls for the Mimic.
const HOLDS := Vector2(6.0, 9.0)
const CALLS_IT := 12.0
## Pixels between the Mimic and itself from which on it does not have to wait any more, and seconds that it still talks then.
const IT_IS_NEAR := 600.0
const LETS_IT_COME := 1.5
## Pixels a second from which somebody runs.
const RUNS := 150.0
## Seconds that it walks after whoever went out of sight without running.
const TRAILS := 16.0
## After a first no it comes again after so many seconds.
const RETURNS := 6.0
## Hours until it tries again: with those who walked off, and with those who have seen what it is.
const TRIES_AGAIN := Vector2(0.15, 0.4)
const OUTWITTED := 2.0

## What it can be wrong about. The same words for everybody, see LureTalk.doubts.
const KINDS := ["time", "place", "who", "story"]

var talks := 0
var slips := {}
## What it wants to talk about next, for a check, or "" for anything.
var subject := ""
var outwitted := false
var _had := []
## It opens a talk right now, by itself.
var begins := false
var _next := 1.0
var _line_in := 0.0
var _call_in := 0.0
var _trails := 0.0
var _ran := false
var _was := NAN
var _it: Convert
var _game: Game


func _init(it: Convert, game: Game) -> void:
	_it = it
	_game = game


## Another meeting.
func begin() -> void:
	talks = 0
	slips.clear()
	outwitted = false
	_had.clear()
	_next = 1.0
	_line_in = HOLDS.x
	_call_in = 0.0
	_trails = 0.0
	_ran = false
	_was = NAN


## It has made them out, and nothing keeps it from trying. Whoever knows what it is is not tricked at once again.
func may() -> bool:
	var now := _game.traces.now()
	return now >= _it.memory.get("talks_from", -INF) and (now >= _it.asks_from or not _it.memory.get("known", false)) and (_it._sees_survivor() or _it._hears_survivor_near())


## A conversation begins, whoever began it.
func talks_now() -> void:
	talks += 1
	_next = randf_range(AGAIN.x, AGAIN.y)
	_line_in = randf_range(HOLDS.x, HOLDS.y)


## In place of what a convert does otherwise, from when it has made them out.
func run(delta: float) -> void:
	_mind_steps(delta)
	if _it._met_here:
		_call_it(delta)
	if not _it._is_aware():
		_look_for_them(delta)
		return
	_it._lost = 0.0
	_trails = 0.0
	var at: float = _it.mind.senses.last_known("player").x
	var gap := absf(at - _it.x)
	if _it._met_here and (_it._saw_in or gap > Convert.RAN and _ran) or _it._saw_in and gap < Convert.RAN:
		_it.open_up()
		return
	if _it._met_here and _is_it_here() and gap < Convert.RAN and _it._for > LETS_IT_COME:
		_it.open_up()
		return
	if _it.is_talking():
		_it._play("idle")
		_it.look_at_survivor()
		if not _is_it_here():
			_it._for = 0.0
		return
	if _it._met_here:
		_say_something(delta)
	if gap > Convert.TALKS_FROM:
		_it.walk_to(at + signf(_it.x - at) * Convert.TALKS_FROM * 0.9, _it.WALKS if gap < Convert.RAN else ConvertHunt.CATCHES_UP, delta)
		if not _it._met_here and gap < 300.0:
			_it._met_here = true
			_game.speech.say(_it.line("calls"), _it)
		return
	_it._met_here = true
	_it._play("idle")
	_it.look_at_survivor()
	_next -= delta
	if _next <= 0.0 and talks < TALKS and _game.survivor.is_free() and Conversation.current(_game) == null:
		_it.memory.asked = true
		begins = true
		_it.use(_game)
		begins = false
	elif _it._for > Cast.of("convert", "patience"): # they said nothing for so long
		_it.open_up()


func _mind_steps(delta: float) -> void:
	if not _it._is_with_them() or not _it._sees_survivor():
		_was = NAN
		return
	var at := _game.survivor.world_x
	if not is_nan(_was) and delta > 0.0:
		_ran = absf(at - _was) / delta > RUNS and absf(at - _it.x) > absf(_was - _it.x)
	_was = at


## Out of sight. Whoever ran has understood, everybody else it goes after for a moment, as if there was nothing to it.
func _look_for_them(delta: float) -> void:
	_it._lost += delta
	if _it._lost <= Convert.RAN_FOR and not _it._saw_in:
		if _it._is_with_them():
			_it._play("idle")
		return
	if not _it._met_here:
		lets_go()
		return
	if _ran or _it._saw_in:
		_it.open_up()
		return
	var known := _it.mind.senses.last_known("player")
	if _trails == 0.0:
		_game.speech.say(LureTalk.lost(_it).pick_random(), _it)
	_trails += delta
	if known.is_empty() or _trails > TRAILS or known.place == _it.place and absf(known.x - _it.x) < 8.0 or not _it.own._walk(known.place, known.x, ConvertHunt.CATCHES_UP, delta):
		lets_go()


func lets_go() -> void:
	_it.memory.talks_from = _game.traces.now() + randf_range(TRIES_AGAIN.x, TRIES_AGAIN.y)
	_it.memory.erase("asked")
	_it._goal = []
	_it.start(Convert.Does.ROAMS)


func _say_something(delta: float) -> void:
	_line_in -= delta
	if _line_in <= 0.0:
		_line_in = randf_range(HOLDS.x, HOLDS.y)
		_game.speech.say(LureTalk.holds(_it).pick_random(), _it)


# --- the Mimic ----------------------------------------------------------------------------------------------------------------

## They are of one mind: it calls without a word.
func _call_it(delta: float) -> void:
	_call_in -= delta
	if _call_in <= 0.0 and not outwitted:
		_call_in = CALLS_IT
		var known := _it.mind.senses.last_known("player")
		if known:
			_game.mimic.is_called_over(known.place, known.x)


func _is_it_here() -> bool:
	var mimic := _game.mimic
	return mimic.place == _it.place and absf(mimic.x - _it.x) < IT_IS_NEAR and not mimic.state in [Mimic.State.AWAY, Mimic.State.SLEEP, Mimic.State.FLEE, Mimic.State.WITHDRAW] and not mimic.is_hurt()


# --- what it says -------------------------------------------------------------------------------------------------------------

func tree() -> Dictionary:
	var all := LureTalk.subjects(_it)
	var left := all.filter(func(one: String) -> bool: return not one in _had)
	var what: String = subject if subject in all else (left if left else all).pick_random()
	subject = ""
	_had.append(what)
	return LureTalk.tree(_it, what)


## They put their finger on something. True when it was what it got wrong.
func is_doubted(kind: String) -> bool:
	if not slips.has(kind) and not (kind == "place" and _it.said_where()):
		return false
	outwitted = true
	_it.memory.talks_from = _game.traces.now() + OUTWITTED
	_it.asks_from = maxf(_it.asks_from, _it.memory.talks_from)
	_it.start(Convert.Does.STAYS)
	return true
