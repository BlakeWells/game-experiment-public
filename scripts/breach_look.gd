class_name BreachLook
extends DollArms
## Somebody shoots the lock out of a door with a shotgun and kicks it open: the barrel close to the lock, a shot, the pump, as
## often as it takes, then a step and a kick with the whole weight behind it, and the gun comes down again to cover the way in.
## Whatever they wear, see DollArms. This only shows it. DoorBreach says when, and does it to the door.

## Seconds until the barrel is at the lock, from one shot to the next, and from the last one until they step in.
const RAISES := 0.6
const BETWEEN := 1.0
const AFTER := 0.85
## From that step on: when the boot lands, and when all of it is over.
const LANDS := 0.56
const COVERS := 1.7
## So far from the lock they stand, and so far ahead they are at the end.
const STANDS := 87.0
const STEPS_IN := 42.0
## So much closer to the wall they get than people who walk past, see DoorPass.
const CLOSER := 13.0

## A pose of Doll, the grip of the gun from the near shoulder, and where the barrel points in degrees, down is more.
const CARRIES := [[0, 0, 0, 0, 0, 0, 0, 0, 0], Vector2(5, 23), 0.0]
const AIMS := [[2, 13, 10, 20, 34, 12, -34, -2, 0], Vector2(12, 3), 15.0]
const KICKS := [
	[0.0, AIMS],
	[0.2, [[12, 6, 4, 26, 44, 24, -28, 2, 0], Vector2(11, 9), -32.0]],
	[0.4, [[30, -4, 4, -96, 24, -10, -2, 12, 0], Vector2(9, 12), -52.0]],
	[LANDS, [[STEPS_IN, -15, 8, -108, -84, -88, 16, 20, 0], Vector2(10, 13), -56.0]],
	[0.68, [[STEPS_IN + 2, -12, 8, -102, -80, -84, 16, 20, 0], Vector2(10, 13), -54.0]],
	[0.95, [[STEPS_IN + 2, 14, 6, -34, 4, 0, 18, 36, 14], Vector2(11, 14), -8.0]],
	[1.25, [[STEPS_IN, 9, 4, -24, -2, 0, 14, 26, 8], Vector2(12, 8), 0.0]],
	[COVERS, [[STEPS_IN, 0, 0, 0, 0, 0, 0, 0, 0], Vector2(5, 23), 0.0]],
]
## A shot throws the chest back so many degrees.
const THROWS := 6.0
const FLASH := 0.13

var _kind: Dictionary = Guns.ALL.shotgun
var _gun := Sprite2D.new()
var _tips := Sprite2D.new()
var _fire := Node2D.new()
var _since := INF
var _muzzle := Vector2.ZERO
var lamp: GunLamp


func _init(body: Sprite2D) -> void:
	super(body)
	for one: Sprite2D in [_gun, _tips]:
		one.centered = false
		one.material = _near[0].material
		holds.add_child(one)
		one.add_to_group("alive") # only seen where the survivor can see
	_gun.texture = _kind.picture
	_gun.hframes = _kind.pictures
	_gun.offset = -_kind.grip
	_tips.offset = Vector2(-4, -4)
	_fire.draw.connect(_draw_fire)
	holds.add_child(_fire)
	lamp = GunLamp.new(_kind, holds, _gun.material)
	lamp._case.add_to_group("alive")


static func shot_at(number: int) -> float:
	return RAISES + number * BETWEEN


static func kicks_at(shots: int) -> float:
	return shot_at(shots - 1) + AFTER


static func lands_at(shots: int) -> float:
	return kicks_at(shots) + LANDS


static func lasts(shots: int) -> float:
	return kicks_at(shots) + COVERS


## The moment between two poses: [pose of Doll, grip, degrees].
static func moment(time: float, shots: int) -> Array:
	var from := kicks_at(shots)
	if time < from:
		return _between(CARRIES, AIMS, smoothstep(0.0, RAISES * 0.8, time))
	time = minf(time - from, COVERS)
	var i := 0
	while i < KICKS.size() - 2 and time >= KICKS[i + 1][0]:
		i += 1
	return _between(KICKS[i][1], KICKS[i + 1][1], smoothstep(KICKS[i][0], KICKS[i + 1][0], time))


static func _between(one: Array, next: Array, part: float) -> Array:
	var bent := []
	for k in one[0].size():
		bent.append(lerpf(one[0][k], next[0][k], part))
	return [bent, one[1].lerp(next[1], part), lerpf(one[2], next[2], part)]


## How far they have come up to the wall, in pixels.
static func closer(time: float, shots: int) -> float:
	return CLOSER * smoothstep(0.0, RAISES * 0.8, time) * (1.0 - smoothstep(1.25, COVERS, time - kicks_at(shots)))


## Draws them. `look` is their body without arms, `about` is like Folk.data, `ground` is where the floor is in the node that this is in.
func show_on(look: ArmedLook, about: Dictionary, key: String, side: float, ground: float, time: float, shots: int, stains: Array[Vector3], delta: float) -> void:
	if _worn != look.pieces:
		_dress(look)
		var inks := {"k": FolkArms.HAND_INK, "h": look.tones[0], "m": look.tones[1], "d": look.tones[2]}
		_near[2].texture = FolkArms._picture_from(FolkArms.TRIGGER, inks)
		_near[2].offset = Vector2(PALM, 0) - Vector2(3, 3)
		_tips.texture = FolkArms._picture_from(FolkArms.TIPS, inks)
	_since = INF
	for i in shots:
		if time >= shot_at(i):
			_since = time - shot_at(i)
	var kicked := exp(-_since * FolkArms.SETTLES) if _since < 1.0 else 0.0
	var now := moment(time, shots)
	now[0][Doll.TRUNK] -= THROWS * kicked
	now[0][Doll.HIPS] -= 2.0 * kicked
	_doll.dress(about, key)
	_doll.bend(now[0])
	_bleed(stains)
	tilts = _doll.trunk_turn
	var at: Vector2 = now[1] + (_kind.kick as Vector2) * FolkArms.KICKED * kicked
	var turn := snappedf(deg_to_rad(now[2] + _kind.kicks_turn * FolkArms.KICKED * kicked * 26.0), STEP)
	var cycle: float = _since - _kind.cycle.after
	near = at
	near_turn = turn
	far = Guns.other_hand(_kind, Guns.Job.HOLDS, time, true, cycle, at, turn)[0]
	far_turn = turn
	_gun.position = at.round()
	_gun.rotation = turn
	_gun.frame = Guns.pump_picture(_kind, cycle)
	_tips.position = far.round()
	_tips.rotation = turn
	_muzzle = at + (_kind.muzzle - _kind.grip as Vector2).rotated(turn)
	_fire.position = _muzzle.round()
	_fire.rotation = turn
	_fire.queue_redraw()
	lamp.show_at(at, turn, side, delta)
	_put(_doll.shoulder, side, ground - closer(time, shots))


## Where the barrel ends, in the node that this is in.
func muzzle() -> Vector2:
	return position + (holds.position + _muzzle) * scale


## Once for each shot, and gone evenly.
func _draw_fire() -> void:
	if _since > FLASH:
		return
	var glows := Color(1.0, 0.82, 0.5, 0.85 * (1.0 - _since / FLASH))
	for i in 9:
		var thick: int = [5, 7, 9, 7, 5, 3, 3, 1, 1][i]
		_fire.draw_rect(Rect2(i - 1, -thick / 2, 1, thick), glows)
