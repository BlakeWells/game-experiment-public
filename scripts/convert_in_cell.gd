class_name ConvertInCell
extends RefCounted
## A convert that the police locked up like anybody else, see Holding. It plays its part and sits there, until it can't bear it any
## more: then the face comes open, and it throws itself at the bars. That is loud, and whoever comes can shoot it through them. If
## nobody does, it gets out.

## Hours in there until that happens. A few last longer than those hours for which newcomers are looked at, none a whole day.
const BEARS := Vector2(0.4, 4.6)
## Seconds of it that the door takes, seconds between two blows, and how loud they are.
const DOOR_TAKES := 70.0
const EVERY := 2.4
const LOUD := 1.1
## Seconds without anybody there until the face shuts again, and hours until the next time.
const RAGES := 45.0
const AGAIN := Vector2(0.3, 1.5)
## How often somebody comes in time and shoots it, in hours that nobody saw.
const SHOT_UNSEEN := 0.85

var _it: Convert
var _game: Game
var _battered := 0.0
var _next := 0.0
var _nobody := 0.0


func _init(it: Convert, game: Game) -> void:
	_it = it
	_game = game


## Whether bars hold it right now.
func holds() -> bool:
	return _game.alife.holding.is_behind_bars(_it)


## One step of it. False when it does what it does anywhere else.
func works(delta: float) -> bool:
	if not holds():
		_battered = 0.0
		return false
	if _it.does in [Convert.Does.DEAD, Convert.Does.KILLS, Convert.Does.STUNNED, Convert.Does.OPENS_UP]:
		_nobody = 0.0
		return false
	if _it.does == Convert.Does.HUNTS:
		_rages(delta)
	else:
		_sits()
	return true


func _sits() -> void:
	_it.stage = 0
	_it._play("idle")
	var about: Dictionary = _game.alife.holding.inside[_it.id_of()]
	if not about.has("opens"):
		about.opens = _game.traces.now() + randf_range(BEARS.x, BEARS.y)
	elif _game.traces.now() >= about.opens:
		about.opens = _game.traces.now() + randf_range(AGAIN.x, AGAIN.y)
		_it.open_up(_it._in_sight())


## At whoever is in there with it, or at the door.
func _rages(delta: float) -> void:
	_it.stage = 4
	var one := _it._in_sight()
	_nobody = 0.0 if one or _it._sees_survivor() else _nobody + delta
	if _nobody > RAGES:
		_it._close()
		return
	_it._prey = one
	_it._prey_id = one.id_of() if one else "player"
	if _it._touches_prey():
		_it._take()
		return
	var door := _game.alife.holding.door_of(_game.alife.holding.inside[_it.id_of()].cell)
	var mate := _it._prey if one and _it._is_clear_to(one.x) else null
	if not _it.walk_to(mate.x if mate else door.middle(), Convert.RUNS_AT, delta) and absf(_it.x - door.middle()) > Holding.FROM_BARS + 4.0:
		return
	_it._play("idle")
	_it.facing = signf(door.middle() - _it.x)
	_battered += delta
	_next -= delta
	if _next <= 0.0:
		_next = EVERY
		_game.sounds.play_from(_it.place, "kick", _game, _it.x, 1.0)
		_game.alife.noise(_it.place, _it.x, LOUD, _it, false, "bang")
	if _battered >= DOOR_TAKES:
		_game.sounds.play_from(_it.place, "door_breaks", _game, _it.x, 1.0)
		_game.alife.holding.breaks_out(_it)


## Hours at once. True as long as it is still in there, or dead.
func pass_hours() -> bool:
	if not holds():
		return false
	var about: Dictionary = _game.alife.holding.inside[_it.id_of()]
	if not about.has("opens"):
		about.opens = _game.traces.now() + randf_range(BEARS.x, BEARS.y) - (_game.traces.now() - about.since)
	if _game.traces.now() < about.opens:
		return true
	var by := _game.alife.holding.officers()
	if by and randf() < SHOT_UNSEEN:
		for one: Officer in by:
			one.mind.learn("faces", 1.0)
			one.mind.remember_face(_it.id_of(), one == by[0])
		_game.event_log.hurt(_it, "shot", by[0])
		_it.die()
		return true
	_game.alife.holding.breaks_out(_it)
	return false
