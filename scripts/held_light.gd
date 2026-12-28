class_name HeldLight
extends RefCounted
## A flashlight in the survivor's hand. The near arm holds it up and follows the beam, the other one swings along (see Arms).
## With a gun out the other hand holds it beside the barrel.

const PICTURE := preload("res://art/torches.png")
## Of one in the picture, and where the palm is in it.
const SIZE := Vector2(24, 12)
const GRIP := Vector2(4, 6)
## Where the palm is from the shoulder: straight ahead, with the upper arm hanging and the elbow at the side, and how much the arm
## goes along when the light points up or down.
const HOLDS := Vector2(23, 14)
const GOES_ALONG := 0.6
## Looking back over the shoulder.
const BEHIND := Vector2(-18, 15)
const HANGS := Vector2(4, 33)
## At rest it is a little ahead of the body, so one sees that there is one.
const RESTS := Vector2(12, 31)
const FOLLOWS := 16.0
const OTHER_FOLLOWS := 24.0
## By clip: in which part of it the far arm is all the way ahead, how far it swings, and how far the hand with the light goes the other
## way. While running both arms are bent: the far hand goes between two spots, ahead and behind.
const SWINGS := {"walk": [0.05, 0.66, Vector2(1.6, 0.8)], "sneak": [0.05, 0.25, Vector2(0.8, 0.5)], "run": [0.85, 0.0, Vector2(4.0, 2.6)]}
const RUNS := [Vector2(21, 9), Vector2(-7, 21)]
const RUNS_TURN := [-0.7, 1.5]
## At rest it goes up and down a little, once in so many seconds.
const BREATHES := 3.4
## The body goes up and down with every step, and this part of that never gets to the light.
const STEADY := 0.7
## The drawn cone begins so far ahead of where it comes from.
const STARTS := 11.0

var _game: Game
var _light := Sprite2D.new()
## What spills back from the glass onto the hand.
var _spill := PixelLight.new()
var _palm := Vector2(3, 28)
var _other := RESTS
var _turn := 1.2
var _other_turn := PI / 2.0
var _time := 0.0
var _stood := 0.0
var _side := 1.0


func _init(game: Game) -> void:
	_game = game
	sprite(_light, game.survivor.arms)
	_spill.kind = PixelLight.Kind.GLOW
	_spill.color = Color(1.0, 0.93, 0.8)
	_spill.reach = 11.0
	_spill.halo = 0.3
	_spill.energy = 0.0
	_spill.needs_power = false
	_spill.can_falter = false
	game.world.add_child(_spill)


static func sprite(light: Sprite2D, arms: Arms) -> void:
	light.texture = PICTURE
	light.hframes = 3
	light.centered = false
	light.offset = -GRIP
	light.material = arms._near[0].material
	light.visible = false
	arms.holds.add_child(light)


## What both hands do in the picture `number` of the Wardrobe: how much further the light is, where the other palm is, and its turn.
static func swing(number: int, time: float) -> Array:
	for clip: String in SWINGS:
		var there: Array = Wardrobe.CLIPS[clip]
		if number < there[0] or number >= there[0] + there[1]:
			continue
		var how: Array = SWINGS[clip]
		var turn: float = TAU * (float(number - there[0]) / there[1] - how[0])
		var ahead := cos(turn)
		var light := Vector2(-ahead * how[2].x, cos(turn * 2.0) * how[2].y)
		if clip == "run":
			var part := 0.5 + 0.5 * ahead
			return [light, (RUNS[1] as Vector2).lerp(RUNS[0], part), lerpf(RUNS_TURN[1], RUNS_TURN[0], part)]
		var hangs: float = PI / 2.0 - ahead * how[1]
		return [light, Vector2.from_angle(hangs) * HANGS.length() + Vector2(HANGS.x, 0), hangs - maxf(ahead, 0.0) * how[1] * 0.5]
	return [Vector2(0, sin(time * TAU / BREATHES) * 0.7), RESTS, PI / 2.0 - 0.15]


static func palm_at(angle: float) -> Vector2:
	return HOLDS.rotated(angle * GOES_ALONG)


## Whether it is in a hand now, burning, and the arms are free to hold it.
func is_out() -> bool:
	return _light.visible


## After the pistol, which has the arms first.
func update(delta: float) -> void:
	var survivor := _game.survivor
	var beam := _game.flashlight
	var with_gun := _game.pistol.is_ready() and not _game.pistol.is_old()
	_game.pistol.hands.tuck(not with_gun)
	survivor.arms.bends = 1.0
	var shines: bool = beam.on and not beam.from_gun and beam.kind.has("at") and not _game.inventory.hands_full and not (_game.pistol.is_ready() and _game.pistol.is_old())
	if shines and not with_gun:
		survivor.armed = true
	_spill.energy = move_toward(_spill.energy, 0.4 * minf(beam.kind.power, 1.0) * beam.strength if shines and survivor.is_armed() else 0.0, delta * 2.5)
	_spill.switched_on = _spill.energy > 0.01
	_spill.position = beam.at + beam.direction() * (STARTS - 6.0)
	if not shines or not survivor.is_armed():
		if _light.visible:
			survivor.arms.put_far_behind(survivor, false)
		_light.visible = false
		return
	var arms := survivor.arms
	_light.frame = beam.kind.at
	if with_gun:
		_palm = arms.far
		_turn = arms.near_turn
		_light.position = (arms.far + Vector2(1, 2)).round()
	else:
		if not _light.visible: # out of the pocket
			_palm = Vector2(3, 28)
			_turn = 1.2
		if _side != survivor.facing:
			_side = survivor.facing
			_palm.x = 4.0
		var way := beam.direction() * Vector2(survivor.facing, 1.0)
		_time += delta
		var moves := swing(survivor.frame, _time)
		var goal := palm_at(beam.angle) if way.x > 0.0 else BEHIND
		if way.x < 0.0: # the elbow stays low
			arms.bends = -1.0
		var near_it := 1.0 - exp(-delta * FOLLOWS)
		_palm.y += clampf(_stood - arms.position.y, -4.0, 4.0) * STEADY
		_stood = arms.position.y
		_palm = _palm.lerp(goal + moves[0], near_it)
		_turn = lerp_angle(_turn, way.angle(), near_it)
		var other_it := 1.0 - exp(-delta * OTHER_FOLLOWS)
		_other = _other.lerp(moves[1], other_it)
		_other_turn = lerp_angle(_other_turn, moves[2], other_it)
		arms.near = _palm
		arms.near_turn = snappedf(_turn, Arms.STEP)
		arms.far = _other
		arms.far_turn = _other_turn
		arms.update()
		_light.position = _palm.round()
	arms.put_far_behind(survivor, not with_gun)
	_light.rotation = snappedf(_turn, Arms.STEP)
	_light.visible = true


## The glass of it, in the room.
func glass() -> Vector2:
	var survivor := _game.survivor
	if not is_out():
		return survivor.shoulder()
	var arms := survivor.arms
	return survivor.transform * (arms.position + (_light.position + Vector2.from_angle(_turn) * (_game.flashlight.kind.long - STARTS)) * Vector2(arms.scale.x, 1.0))
