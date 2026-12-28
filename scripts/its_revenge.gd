class_name ItsRevenge
extends RefCounted
## Its converts are its children (Mimic.revenge). Whoever kills one of them, the Mimic feels it at once, wherever it is: it screams,
## drops what it was doing, and comes for everybody who was around.
## For KNOWS seconds it knows where those people are without any of its senses. That is the designer's own exception to the rule that nobody
## knows what they did not notice (27 Dec 2026). After that it has only their last known places, their trails, and its senses.
## It gets there on its own feet, by the usual ways.

const KNOWS := 10.0
## So many pixels on foot from the body still count as around it, on the same floor, also through doors.
const AROUND := 900.0
## Seconds until it calms down again. Another death begins them anew.
const LASTS := 240.0
## Whoever drives it off meanwhile has this many hours in which it only screams for the next ones, or it would run into the same guns
## again and again.
const RESTS := 3.0
## How far that scream carries: right through the building.
const LOUD := 1.8
## How much nearer than others those people count for it, how well it smells their trails, and how often it tries to get to the body.
const FIRST := 6000.0
const KEEN := 2.0
const TRIES := 2
const NEAR := 250.0
## With nobody there it looks around for so many seconds more.
const NOBODY := 40.0
## Seconds between two looks at who is around.
const LOOKS := 0.25
## In these it can not begin, and does as soon as it is over.
const BUSY := [Mimic.State.GRAB, Mimic.State.HURT, Mimic.State.BLIND, Mimic.State.CHARGE, Mimic.State.LASH]
## In these it is after somebody already.
const AT_IT := BUSY + [Mimic.State.PURSUE, Mimic.State.HUNT, Mimic.State.FLEE, Mimic.State.WITHDRAW, Mimic.State.BANG, Mimic.State.AWAY]

## Whom it wants, by id.
var prey := {}
var left := 0.0
var knows_for := 0.0
var rests_until := -INF
## For the console and for tests: how many it has felt die.
var felt := 0
var _place := ""
var _x := 0.0
var _waits := false
var _tries := 0
var _looks_in := 0.0
var _last: Convert
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func is_on() -> bool:
	return left > 0.0


func wants(who: String) -> bool:
	return is_on() and prey.has(who)


## One of its own is dead. A soldier falls first, and is a body only after that: he counts once.
func feels(one: Convert) -> void:
	if one == _last or _it.state == Mimic.State.AWAY:
		return
	_last = one
	felt += 1
	_game.say("Something far away has felt that. It screams.")
	if _it.is_hurt() or _it.state in [Mimic.State.FLEE, Mimic.State.WITHDRAW] or _game.traces.now() < rests_until or _it._is_too_bright_for_it(one.place):
		_scream(one.x)
		if _it.is_hurt() and _game.traces.now() >= rests_until: # it goes and looks once it is whole again, see ItsHunt.comes_back
			_it.hunt.goes_back = [one.place, one.x]
		return
	if not is_on():
		prey.clear()
	left = LASTS
	knows_for = KNOWS
	_place = one.place
	_x = one.x
	_tries = 0
	_looks_in = 0.0
	_waits = true
	_game.event_log.note("mimic", "The Mimic feels one of its converts die and comes for whoever is there", one.place)
	_look_round()
	_scream(one.x)
	_begins()


func mind(delta: float) -> void:
	if not is_on():
		return
	if _it.is_scared(): # somebody shot it off them for now
		return
	left -= delta
	if _it.is_hurt():
		left = 0.0
	if not is_on():
		return
	knows_for = maxf(0.0, knows_for - delta)
	if _it.place == _place and absf(_it.x - _x) < NEAR: # it has been there
		_tries = TRIES
		if prey.is_empty() and knows_for <= 0.0:
			left = minf(left, NOBODY)
	_looks_in -= delta
	if _looks_in > 0.0:
		return
	_looks_in = LOOKS
	if knows_for > 0.0:
		_look_round()
	elif not prey.is_empty() and prey.keys().all(_is_dead):
		left = 0.0
		return
	if _waits:
		_begins()
	elif not _it.state in AT_IT and prey.keys().any(func(who: String) -> bool: return who != "player" and _it.senses.has(who)):
		_it.attack_men()


## It was driven off.
func gives_up() -> void:
	if is_on():
		left = 0.0
		rests_until = _game.traces.now() + RESTS


## Its next walk while it is out for them: along the trail of one of them, or else to where it happened. True when it sets out.
func goes_on() -> bool:
	if not is_on() or _waits or _it.is_hurt() or _it.is_scared():
		return false
	_it.calm = 0.0
	for who: String in prey:
		if not _is_dead(who) and _it._take_up_trail(Mimic.SMELLS * KEEN, who):
			return true
	if _tries >= TRIES or not _it._way_to_there(_place, _x):
		return false
	_tries += 1
	_it.heard_in = _place
	_it.heard_x = _x
	_it.sure = 1.0
	_it.roused = 1.0
	_it.state = Mimic.State.GO # it breaks doors on the way
	return true


func words() -> String:
	return "%d people, for another %d seconds%s" % [prey.size(), left, ", knows where they are" if knows_for > 0.0 else ""] if is_on() else "nobody"


## Everybody who is around the body, and where those are now that were around it since.
func _look_round() -> void:
	for one: Soldier in _game.alife.everybody():
		if not one.is_out() or one.place == "":
			continue
		var who := one.id_of()
		if prey.has(who) or _is_around(one.place, one.x):
			prey[who] = true
			_it.senses.notice(who, one.place, one.x, "felt")
	var survivor := _game.survivor
	var here := _game.level.scene_file_path
	if not _game.building.knows(here) or not prey.has("player") and not _is_around(here, survivor.world_x):
		return
	prey["player"] = true
	_it.senses.notice("player", here, survivor.world_x, "felt")
	_it._know(here, survivor.world_x, 0.0)
	if _it.fury > 0.0 and _it.state in [Mimic.State.GO, Mimic.State.HUNT]:
		_it.heard_in = here
		_it.heard_x = survivor.world_x
		_it.sure = 1.0


func _is_around(where: String, at_x: float) -> bool:
	return where == _place and absf(at_x - _x) < AROUND or _game.building.floor_of(where) == _game.building.floor_of(_place) and _game.building.walk(_place, _x, where, at_x) < AROUND


func _is_dead(who: String) -> bool:
	return who != "player" and not _game.alife.everybody().any(func(one: Soldier) -> bool: return one.id_of() == who and one.is_out())


func _begins() -> void:
	if _it.state in BUSY:
		return
	_waits = false
	var screams := _it.screech.left
	_it._drop_all()
	_it.screech.left = screams
	_it._stunned = false
	_it._pounds_out = false
	_it._after_men = false
	_it._owes_look.clear()
	_it.ruse = ""
	_it.pressure = 0.0
	_it._annoy("woken")
	_it.hunt.respects_until = -INF
	if _nearest() == "player":
		_it._get_furious(_game.level.scene_file_path, _game.survivor.world_x)
	elif not _it.attack_men():
		if not goes_on():
			left = 0.0
			_it.state = Mimic.State.LISTEN
			_it._wait = 1.0
	_it._cuts = ["done"] # it does not take the time to put out their lights


func _nearest() -> String:
	var best := ""
	var least := INF
	for who: String in prey:
		var known := _it.senses.last_known(who)
		var far := INF if known.is_empty() else absf(known.x - _x) + (AROUND if known.place != _place else 0.0)
		if far < least:
			least = far
			best = who
	return best


func _scream(at_x: float) -> void:
	_it.screech.howls(at_x)
	_game.alife.noise(_it.place, _it.x, LOUD, _it)
