class_name BoardRemarks
extends RefCounted
## What people in the main electrical room read off the board there, see MainBoard. Everybody who comes near it knows from then on
## which generators run (whoever is short of a spark plug may go for one, see DeedsOfEngine.TakePlug), and one of them says it,
## once for each time they come in and again when a lamp on it changes.

## So far away one can still tell the lamps on it apart.
const READS := 620.0
## Seconds until somebody who came in has looked at it, and between two who say something about it.
const LOOKS_AFTER := 2.5
const APART := 9.0
## Hours after which it is worth saying again although nothing changed.
const AGAIN := 6.0
const EVERY := 0.5

var _game: Game
var _wait := 0.0
## By id: seconds in sight of it, and what it showed when they last looked.
var _near := {}
var _read := {}
var _quiet := 0.0
## What was said about it last, and when.
var _said := []
var _said_at := -INF


func setup(game: Game) -> void:
	_game = game


## The floors whose generator runs, from the top down.
static func running(game: Game) -> Array:
	return MainBoard.FLOORS.filter(func(number: int) -> bool: return MainBoard.runs(game, number))


func update(delta: float) -> void:
	_wait -= delta
	_quiet -= delta
	if _wait > 0.0:
		return
	var passed := EVERY - _wait
	_wait = EVERY
	var here := _game.alife.everybody().filter(func(one: Person) -> bool: return one.is_out() and one.place == MainPower.path())
	if here.is_empty():
		_near.clear()
		_read.clear()
		return
	var now := running(_game)
	var board := _x()
	for one: Person in here:
		var id := one.id_of()
		if absf(one.x - board) > READS or not _can_look(one):
			_near.erase(id)
			continue
		_near[id] = _near.get(id, 0.0) + passed
		if _near[id] < LOOKS_AFTER or _read.get(id, [-1]) == now:
			continue
		var before: Variant = _read.get(id)
		_read[id] = now
		_learns(one, now)
		if _quiet > 0.0 or before == null and _said == now and _game.traces.now() - _said_at < AGAIN: # somebody has just said it
			continue
		_say(one, now, before)


func _x() -> float:
	var board := _game.place_called(MainPower.path()).get_node_or_null("MainBoard") as Node2D
	return board.position.x if board else 0.0


func _can_look(one: Person) -> bool:
	return _game.dangers._is_calm(one) and (not one is Soldier or one.is_awake()) and not _game.speech.is_in_exchange(one) and (Conversation.current(_game) == null or Conversation.current(_game).with != one)


func _learns(one: Person, now: Array) -> void:
	var life: Living = one.living() if one is Civilian else null
	if life == null:
		return
	for number: int in now:
		life.did("hum %d" % number)
	if life is Duty and Building.GENERATORS.has((life as Duty).post_floor()):
		var on: bool = (life as Duty).post_floor() in now
		if on != ((life as Duty).engine == "runs"):
			(life as Duty).knows_engine("runs" if on else "")


func _say(one: Person, now: Array, before: Variant) -> void:
	_quiet = APART
	_said = now
	_said_at = _game.traces.now()
	_game.speech.say(line(_game, one, now, before), one)


## What somebody says about it. `before` is what it showed when they last looked, or null when they have just come in.
static func line(game: Game, one: Person, now: Array, before: Variant = null) -> String:
	if before != null:
		var on := now.filter(func(number: int) -> bool: return not number in before)
		var off: Array = before.filter(func(number: int) -> bool: return not number in now)
		if off:
			return ["There goes %d." % off[0], "%d just went out." % off[0]].pick_random()
		if on:
			return ["%d just came on." % on[0], "Look. Somebody started %d." % on[0]].pick_random()
	var theirs := _floor_of(one)
	var cut := now.filter(func(number: int) -> bool: return not game.mains.carries(number))
	if cut and randf() < 0.6:
		return "The generator on %d runs, but its cabinet in here is broken." % cut[0]
	if now.is_empty():
		return ["Not one generator is running.", "All dark. Not one of them runs."].pick_random()
	if now.size() == MainBoard.FLOORS.size():
		return "Every generator is running. I never thought I'd see that."
	if theirs in MainBoard.FLOORS and randf() < 0.6:
		if theirs in now:
			return "%d is running. That's %s." % [theirs, "us" if one is Officer or not one is Folk else "my floor"]
		return ("%d is down. That's our floor." if one is Officer or not one is Folk else "%d is out. That's my floor.") % theirs
	if now.size() == 1:
		return ["Only %d is running.", "%d still runs. Nothing else."].pick_random() % now[0]
	if now.size() >= 5:
		var dead := MainBoard.FLOORS.filter(func(number: int) -> bool: return not number in now)
		return "Everything runs except %s." % listed(dead)
	return ["%s are running. The rest is dead.", "Generators on %s. That's all."].pick_random() % listed(now)


static func listed(floors: Array) -> String:
	var all := floors.map(func(number: int) -> String: return str(number))
	return all[0] if all.size() == 1 else ", ".join(all.slice(0, -1)) + " and " + all[-1]


## The floor that somebody calls theirs, or 0.
static func _floor_of(one: Person) -> int:
	if not one is Civilian or one.living() == null:
		return 0
	var life: Living = one.living()
	return (life as Duty).post_floor() if life is Duty else (life.game.building.floor_of(life.home_path()) if life.home_path() else 0)


## The survivor looks at it up close: somebody beside them says it again.
func shows_to_me() -> void:
	if _quiet > 0.0 or _game.traces.now() - _said_at < 0.3:
		return
	for id: String in _read:
		var one := _game.alife.everybody().filter(func(who: Person) -> bool: return who.id_of() == id and who.is_out() and who.place == MainPower.path())
		if one and _can_look(one[0]):
			_say(one[0], running(_game), null)
			return
