class_name Kick
extends RefCounted
## One kick at a time, for anything that can be kicked. Call `update` every picture: it is true once, when
## the foot lands. `shaken` is how far to draw the thing out of its place.

## The movement, its pictures, and the one in which the foot lands.
const CLIP := "kick"
const PICTURES := [0, 1, 1, 2, 3, 3, 4, 5]
const LANDS := 3
const TAKES := 0.62
## How far the foot reaches. Whoever stands closer steps back first.
const LEG := 44.0
## Below this much rest a kick only counts in part, and so it does with a bad leg.
const TIRED := 0.25
const WEAK := 0.55
const NOISE := 1.0
const SHAKES := 0.24

var shaken := 0.0
var _game: Game
var _at := Vector2.ZERO
var _shake := 0.0


func start(game: Game, at: Vector2) -> void:
	if _game or not game.survivor.is_free():
		return
	_game = game
	_at = at
	var survivor := game.survivor
	var side := signf(at.x - survivor.world_x) if at.x != survivor.world_x else survivor.facing
	var space := game.level.space_around(survivor.world_x)
	var spot := survivor.world_x
	if absf(at.x - spot) < LEG:
		spot = clampf(at.x - side * LEG, space.x, space.y)
	survivor.facing = side
	var kick := {clip = CLIP, time = TAKES, pictures = PICTURES}
	survivor.act([kick] if spot == survivor.world_x else [{clip = "start", time = 0.08 + absf(spot - survivor.world_x) / 160.0, backwards = true, x = spot}, kick])


func update(delta: float) -> bool:
	_shake = maxf(0.0, _shake - delta / SHAKES)
	shaken = roundf(2.0 * _shake * sin(_shake * TAU * 1.5))
	if _game == null:
		return false
	var survivor := _game.survivor
	if not survivor.is_acting() or _game.is_seized():
		_game = null
	elif survivor._clip == CLIP and survivor.frame - Wardrobe.CLIPS[CLIP][0] == LANDS:
		_game.noise_meter.add(NOISE)
		_game.noise.emit(_at, NOISE)
		_game.sounds.play("kick", _game, _at.x, 0.9)
		Stats.practise(_game, "kick")
		_game = null
		_shake = 1.0
		return true
	return false


## How much a kick counts right now.
static func strength(game: Game) -> float:
	return Careers.much("kick") * (WEAK if game.needs.levels.rest < TIRED or game.body.lame() > 0.1 else 1.0)
