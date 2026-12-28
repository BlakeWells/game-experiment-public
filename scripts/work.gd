class_name Work
extends RefCounted
## Something that takes a while and is done blow by blow: chopping, hammering. Call `update` every picture; it
## gives the seconds that were worked. `struck` is true in the picture in which a blow lands.

## The movements, their pictures, and the one in which the blow lands.
const CHOP := {clip = "chop", pictures = [0, 0, 1, 1, 2, 3, 3, 4], lands = 3, every = 0.9, noise = 0.9, arm = 38.0}
const HAMMER := {clip = "throw", pictures = [2, 3, 3, 5, 6, 6, 7], lands = 5, every = 0.75, noise = 0.6, arm = 30.0}

var struck := false
var _game: Game
var _how := {}
var _at := Vector2.ZERO
var _held := false
var _landed := false
var _swinging := false
var _side := 1.0


## `held` works only as long as E or the left button is down. Otherwise it goes on until the survivor moves.
func start(game: Game, at: Vector2, how: Dictionary, held: bool) -> void:
	if _game or not game.survivor.is_free():
		return
	_game = game
	_at = at
	_how = how
	_held = held
	_swinging = false
	var survivor := game.survivor
	var space := game.level.space_around(survivor.world_x)
	var side := signf(at.x - survivor.world_x) if absf(at.x - survivor.world_x) > 4.0 else survivor.facing
	if at.x - side * how.arm < space.x or at.x - side * how.arm > space.y:
		side = -side
	var spot := clampf(at.x - side * how.arm, space.x, space.y)
	var far := absf(spot - survivor.world_x)
	if far > 3.0:
		survivor.facing = signf(spot - survivor.world_x)
	survivor.act([{clip = "walk", time = 0.05 + far / 110.0, x = spot, rounds = 0.1 + far / 90.0}, {clip = "idle", time = 0.02, pictures = [0]}])
	_side = side


func is_going() -> bool:
	return _game != null


func stop() -> void:
	if _game and _game.survivor.is_acting() and not _game.is_seized():
		_game.survivor.let_go()
	_game = null


func update(delta: float) -> float:
	struck = false
	if _game == null:
		return 0.0
	var survivor := _game.survivor
	var let_go := _held and not Input.is_physical_key_pressed(KEY_E) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if let_go or survivor.direction != 0.0 or _game.is_seized() or _game.is_busy_elsewhere():
		stop()
		return 0.0
	if not survivor.is_acting():
		survivor.facing = _side
		survivor.act([{clip = _how.clip, time = _how.every, pictures = _how.pictures}])
		_swinging = true
		_landed = false
	if not _swinging:
		return 0.0
	if not _landed and survivor._clip == _how.clip and survivor.frame - Wardrobe.CLIPS[_how.clip][0] == _how.lands:
		_landed = true
		struck = true
		Stats.practise(_game, "blow")
		_game.noise_meter.add(_how.noise)
		_game.noise.emit(_at, _how.noise)
		_game.sounds.play(_how.get("sound", "chop" if _how.clip == "chop" else "hammer"), _game, _at.x, minf(0.8, 0.2 + _how.noise))
	return delta / Careers.much("chop") if _how.clip == "chop" else delta
