class_name GunHands
extends RefCounted
## Holds the gun with the survivor's own arms (see Arms): low in front of the body, up at the eyes, against the chest at
## a run, and with the other hand at the pocket for a magazine. No pictures are played. The gun is pulled to where it should
## be by springs, a shot kicks it out of there, and the arms follow.

## How stiff the springs are, up on a target and otherwise, and those that bring it back after a kick.
const PULLS := Vector2(15.0, 11.0)
const SETTLES := 17.0
## How fast the barrel follows the mouse.
const FOLLOWS := 19.0
## The springs move in steps of so many seconds, and after a long stop they do not catch up on more than this.
const STEP := 1.0 / 120.0
const LONGEST := 0.25
## How far the body goes back with a kick.
const KICKS_BODY := 0.01

## Where a magazine is held while rounds go into it, from the shoulder.
const IN_FRONT := Vector2(15, 24)

var _game: Game
var _pistol: Pistol
## The gun that is held: a line of Guns.ALL, where all the spots are.
var _kind: Dictionary
var _gun := Sprite2D.new()
var _magazine := Sprite2D.new()
var _at := Vector2(2, 30)
var _speed := Vector2.ZERO
var _turn := 1.4
var _turn_speed := 0.0
var _kick := Vector2.ZERO
var _kick_speed := Vector2.ZERO
var _kick_turn := 0.0
var _kick_turn_speed := 0.0
var _other := Guns.POCKET
var _other_speed := Vector2.ZERO
var _side := 1.0
var _was_out := false
var _steps := 0.0
var _lamp: GunLamp
var _silencer: Sprite2D


func _init(game: Game, pistol: Pistol) -> void:
	_game = game
	_pistol = pistol
	for one: Sprite2D in [_gun, _magazine]:
		one.centered = false
		one.material = game.survivor.arms._near[0].material
	game.survivor.arms.holds.add_child(_magazine)
	game.survivor.arms.holds.add_child(_gun)
	hold(pistol.kind)


## Another gun: it comes out from where that one is kept.
func hold(kind: Dictionary) -> void:
	_kind = kind
	for one: Sprite2D in [_gun, _magazine]:
		one.frame = 0
		one.texture = kind.picture
		one.hframes = kind.pictures
	_gun.offset = -kind.grip
	_magazine.offset = -kind.joint
	_magazine.frame = kind.alone
	_was_out = false
	if _lamp:
		_lamp.remove()
		_lamp = null
	if _silencer:
		_silencer.queue_free()
		_silencer = null
	if kind.has("silenced"):
		_silencer = Guns.silencer_on(kind, _gun.material)
		_game.survivor.arms.holds.add_child(_silencer)
	if kind.has("lamp"):
		_lamp = GunLamp.new(kind, _game.survivor.arms.holds, _gun.material, GunLamp.BOUNCES)


## Somebody else has the arms, see HeldLight.
func tuck(away: bool) -> void:
	_gun.visible = not away
	if _silencer:
		_silencer.visible = not away and _pistol.is_silenced()
	if _lamp:
		_lamp.put_away(away)
	_magazine.visible = _magazine.visible and not away


## The arms have it: only while the survivor stands, walks or runs.
func has_it() -> bool:
	return _game.survivor.is_armed()


## Its light is in the hands and not below something else.
func has_lamp() -> bool:
	return _lamp != null and _was_out and _pistol.gun() != null and _game.survivor.is_armed()


func shine(on: bool, strength: float) -> void:
	if _lamp:
		_lamp.is_on = on
		_lamp.strength = strength


## Where the light sits, in the room.
func glass() -> Vector2:
	var arms := _game.survivor.arms
	return _game.survivor.transform * (arms.position + (_at + _kick + _lamp.glass().rotated(_turn + _kick_turn)) * Vector2(arms.scale.x, 1.0))


## Down is positive.
func barrel_turn() -> float:
	return _turn + _kick_turn


func kick() -> void:
	var way := _turn
	_kick_speed += Vector2(_kind.kick.x, 0).rotated(way) + Vector2(0, _kind.kick.y)
	_kick_turn_speed += _kind.kicks_turn


func update(delta: float) -> void:
	var survivor := _game.survivor
	survivor.armed = _pistol.is_ready() and not _pistol.is_old()
	survivor.aims_to = 0.0
	if not survivor.is_armed():
		_was_out = false
		survivor.gun_lean = 0.0
		return
	if not _was_out: # out of the belt, or from the sling
		_was_out = true
		_at = _kind.kept[0]
		_turn = _kind.kept[1]
		_other = Guns.POCKET
		_speed = Vector2.ZERO
		_side = survivor.facing
	if _pistol.is_aiming():
		survivor.aims_to = _pistol.aims_to
		survivor.facing = _pistol.aims_to
	if _side != survivor.facing: # the body turned below it: close to the chest, and out again on this side
		_side = survivor.facing
		_at = _kind.turns[0]
		_other = _kind.turns[0] + _kind.supports
		_turn = _kind.turns[1]
		_speed = Vector2.ZERO
	var goal := _goal(delta)
	var pull := PULLS.x if _pistol.is_aiming() else PULLS.y
	var left := minf(delta, LONGEST)
	var settles: float = _kind.get("settles", SETTLES)
	while left > 0.0: # small steps, because springs fly apart when pictures come slowly
		var step := minf(left, STEP)
		left -= step
		_speed += ((goal[0] - _at) * pull * pull - _speed * 2.0 * pull * 0.88) * step
		_at += _speed * step
		_kick_speed += (-_kick * settles * settles - _kick_speed * 2.0 * settles * 0.62) * step
		_kick += _kick_speed * step
		_kick_turn_speed += (-_kick_turn * settles * settles - _kick_turn_speed * 2.0 * settles * 0.6) * step
		_kick_turn += _kick_turn_speed * step
	_turn = lerp_angle(_turn, goal[1], 1.0 - exp(-delta * (FOLLOWS if _pistol.is_aiming() else pull)))
	survivor.gun_lean = lerpf(survivor.gun_lean, (0.03 if _pistol.is_aiming() else 0.0) + _kick.x * _kind.get("kicks_body", KICKS_BODY), 1.0 - exp(-delta * 20.0))
	_show(delta)


## Where the grip should be and which way the barrel should point.
func _goal(delta: float) -> Array:
	var survivor := _game.survivor
	var fast := absf(survivor.velocity)
	_steps += fast * delta
	var bob := Vector2(sin(_steps * TAU / 64.0) * 1.0, absf(sin(_steps * TAU / 64.0)) * 1.6) * clampf(fast / 60.0, 0.0, 1.0)
	var breath := Vector2(0, sin(GameSpeed.seconds() * 1.9) * 0.7)
	var low := survivor.crouching
	match _pistol.does:
		Pistol.Does.AIMS:
			return [Vector2(_kind.reaches, 0).rotated(_pistol.angle) + Guns.turns_around(_kind, _pistol.angle) + bob * 0.4 + breath, _pistol.angle]
		Pistol.Does.SWAPS:
			return [_kind.works[0] + bob * 0.5 + breath, _kind.works[1]]
		Pistol.Does.FILLS, Pistol.Does.LOADS:
			return [_kind.fills[0] + bob * 0.5 + breath, _kind.fills[1]]
	if fast > Survivor.WALKS_BELOW:
		return [_kind.running[0] + bob * Vector2(3.0, 1.6), _kind.running[1]]
	return [(_kind.low if low else _kind.ready)[0] + bob * 1.3 + breath, (_kind.low if low else _kind.ready)[1] + bob.x * 0.03]


func _show(delta: float) -> void:
	var arms := _game.survivor.arms
	var at := _at + _kick
	var turn := snappedf(_turn + _kick_turn, Arms.STEP)
	arms.near = at
	arms.near_turn = turn
	_gun.position = at.round()
	_gun.rotation = turn
	_gun.frame = _pistol.picture()
	if _silencer:
		_silencer.visible = _gun.visible and _pistol.is_silenced()
		_silencer.position = _gun.position
		_silencer.rotation = turn
	if _lamp:
		_lamp.show_at(at, turn, _game.survivor.facing, delta)
	_magazine.visible = false
	# The other hand goes where it is needed, a little behind, like the gun.
	var job := Guns.Job.SWAPS if _pistol.does == Pistol.Does.SWAPS else Guns.Job.FILLS if _pistol.does == Pistol.Does.FILLS else Guns.Job.HOLDS
	var goes := Guns.other_hand(_kind, job, _pistol._for, _pistol._racks, _pistol._cycle, _at + _kick, _turn + _kick_turn)
	if _pistol.does == Pistol.Does.LOADS: # in front of the chest, and down a little with every round
		goes = [IN_FRONT + Vector2(0, 2.5 * _pistol.presses()), 20.0, true]
	if goes[2]:
		_carry_magazine(_other)
	var wanted: Vector2 = goes[0]
	_other = _other.lerp(wanted, 1.0 - exp(-delta * goes[1]))
	arms.far = _other if _other.distance_to(wanted) > 1.5 else wanted
	arms.far_turn = turn if _pistol.does != Pistol.Does.SWAPS else lerp_angle(turn, -0.9, 0.5)
	arms.put_far_behind(_game.survivor, false)
	arms.update()


func _carry_magazine(at: Vector2) -> void:
	_magazine.visible = true
	_magazine.position = (at + Vector2(1, 1)).round()
	_magazine.rotation = snappedf(_turn, Arms.STEP)


## Where the barrel ends, in the room.
func muzzle() -> Vector2:
	var arms := _game.survivor.arms
	return _game.survivor.transform * (arms.position + ((_at + _kick) + (Guns.muzzle(_kind, _pistol.is_silenced()) - _kind.grip).rotated(_turn + _kick_turn)) * Vector2(arms.scale.x, 1.0))


## Where the near shoulder is in the room, without leaning.
func shoulder() -> Vector2:
	var survivor := _game.survivor
	return survivor.position + survivor.near_shoulder()
