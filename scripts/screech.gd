class_name Screech
extends RefCounted
## Whenever it sees somebody for certain, it stands still and screeches at them. Whoever is close cannot do anything for
## half a second. Somebody it has really lost and then finds again is screeched at again.
## The mimic says every frame what it sees, see `mind`. The picture of it is in `upscale.gdshader`, the arms over the head
## in Survivor.cringe, and what is left in the ears in Sounds.deafen.

## Seconds it stands there. Longer than the stun, so whoever runs at once gets away from it.
const LASTS := 1.3
const STUNS := 0.5
## From how near that is, and from how far the picture still shakes.
const STUNS_FROM := 180.0
const SHAKES_FROM := 700.0
## Out of its sight for so long, somebody counts as lost. A flicker of the light does not.
const LOST_AFTER := 8.0
## Never twice within this time, whoever it is.
const RESTS := 6.0
## Nobody hears what it is up to while it hides, sleeps, flees, or has something in its hands.
const SILENT := [Mimic.State.AWAY, Mimic.State.GRAB, Mimic.State.HURT, Mimic.State.SLEEP, Mimic.State.SPY, Mimic.State.LURE,
	Mimic.State.CRAWL, Mimic.State.KNOCK, Mimic.State.WARN, Mimic.State.FLEE, Mimic.State.CHARGE, Mimic.State.LAY, Mimic.State.WITHDRAW, Mimic.State.WRECK, Mimic.State.LASH]
## Seconds until the rings have left the picture, and until the head is clear again.
const RINGS := 1.6
const DAZED := 1.7
## It never jumps: how much of being dazed comes and goes in a second.
const COMES := 7.0
const SURVIVOR := "survivor"

## Seconds left of standing there.
var left := 0.0
var _rests := 0.0
## Seconds since it saw each of them last.
var _unseen := {}
var _looks_at := 0.0
## What the picture shows: seconds since it began, how strong, and how dazed the survivor is.
var _rings := INF
var _strong := 0.0
var _dazed := 0.0
var _shown := 0.0
var _mimic: Mimic
var _game: Game


func _init(mimic: Mimic, game: Game) -> void:
	_mimic = mimic
	_game = game


func is_on() -> bool:
	return left > 0.0


func forget() -> void:
	left = 0.0
	_rests = 0.0
	_unseen.clear()


## True while it does nothing but screech. `sees_survivor` is certain, not only a suspicion.
func mind(delta: float, sees_survivor: bool) -> bool:
	left = maxf(0.0, left - delta)
	_rests = maxf(0.0, _rests - delta)
	for who: String in _unseen:
		_unseen[who] += delta
	if _mimic.state in SILENT:
		left = 0.0
		return false
	if not _mimic.looks_human() and not Building.is_duct(_mimic.place):
		if sees_survivor:
			_meet(SURVIVOR, _game.survivor.world_x)
		for man in _game.alife.everybody():
			if _sees(man):
				_meet(Alife.id_of(man), man.x)
	if left > 0.0:
		_mimic._play("scream")
		_mimic._face(_looks_at)
	return left > 0.0


func _meet(who: String, at_x: float) -> void:
	var is_new: bool = _unseen.get(who, INF) > LOST_AFTER
	_unseen[who] = 0.0
	if is_new and _rests <= 0.0 and _mimic._screams <= 0.0: # else it has just screamed at them
		_looks_at = at_x
		left = LASTS
		cry()


## Not at anybody it sees: for one of its own.
func howls(at_x: float) -> void:
	if not _mimic.state in SILENT and not _mimic.looks_human():
		_looks_at = at_x
		left = LASTS
	cry()


func _sees(man: Soldier) -> bool:
	return man.is_out() and man.is_awake() and man.place == _mimic.place and _mimic.senses.has(man.id_of())


## The sound, what it does to the picture, and to whoever is close.
func cry() -> void:
	_rests = RESTS
	_mimic._time = 0.0
	_game.hint_from(_mimic.place, _mimic.x, 1.6)
	_game.sounds.play_shot(_mimic.place, "screech", _game, _mimic.x, 1.0)
	_game.squad.hear_it(_mimic.place, _mimic.x)
	_game.alife.noise(_mimic.place, _mimic.x, 1.0, _mimic)
	if not _mimic.is_here() or _game.is_between_places():
		return
	var survivor := _game.survivor
	var gap := _mimic.gap()
	_rings = 0.0
	_strong = smoothstep(SHAKES_FROM, STUNS_FROM, gap)
	if gap > STUNS_FROM or survivor.is_hidden() or _game.building.is_barred(_mimic.place, _mimic.x, survivor.world_x):
		return
	_dazed = 1.0
	_game.sounds.deafen()
	survivor.cringe(_mimic.x, STUNS)


## Every frame, wherever it is.
func show(delta: float) -> void:
	_rings += delta
	_dazed = maxf(0.0, _dazed - delta / DAZED)
	_shown = move_toward(_shown, _dazed, delta * COMES)
	if _mimic.state == Mimic.State.AWAY:
		_rings = INF
	if _rings >= RINGS:
		_game.screen.cry_out(Vector2.ZERO, RINGS, 0.0, _shown * PixelLight.restless)
		return
	var from: Vector2 = _mimic.position + Vector2(0.0, Mimic.FEET - Mimic.TALL / 2.0) + (Mimic.MOUTH_LOW if _mimic._level() and _mimic._level().low else Mimic.MOUTH) * Vector2(_mimic.facing, 1.0)
	_game.screen.cry_out(from, _rings, _strong * PixelLight.restless, _shown * PixelLight.restless)
