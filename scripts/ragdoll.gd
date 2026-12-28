class_name Ragdoll
extends RefCounted
## A body that nothing holds up any more. It is thirteen spots on sticks, with joints that bend only as far as real ones, and it
## keeps the speed it had: whoever ran tumbles on, whoever was hit is thrown back, and arms and legs come after the rest. All of
## the fall is worked out when it begins, always the same for the same beginning. So it is known early where the body comes to
## lie, and showing it costs next to nothing, see Tumble.
##
## Everything is counted as if they faced right: x ahead of where they stood, y down from the line of their feet. What one sees
## is an array of numbers by the names in the enum below, called a `shape`. The angles are those of Doll in radians, and for the
## arms the way they point.

enum {X, Y, TRUNK, HEAD, THIGH, SHIN, FOOT, FAR_THIGH, FAR_SHIN, FAR_FOOT, UPPER, FORE, FAR_UPPER, FAR_FORE, SIZE}
enum {HIPS, NECK, SKULL, KNEE, ANKLE, TOE, FAR_KNEE, FAR_ANKLE, FAR_TOE, ELBOW, PALM, FAR_ELBOW, FAR_PALM, SPOTS}

## A person of 124 pixels falls about this fast in real life.
const FALLS := 820.0
const STEP := 1.0 / 75.0
## So many steps for each shape that is kept.
const KEEPS := 2
const LASTS := 2.7
const ROUNDS := 4
## How far each spot stays off the floor, and how heavy it is.
const THICK := [9.0, 8.0, 8.0, 6.0, 5.0, 2.0, 6.0, 5.0, 2.0, 5.0, 9.0, 5.0, 9.0]
const HEAVY := [5.0, 5.0, 2.0, 2.0, 1.2, 0.6, 2.0, 1.2, 0.6, 1.0, 0.7, 1.0, 0.7]
## How much of a hit each of them gets.
const FEELS := [0.55, 1.0, 0.9, 0.2, 0.05, 0.0, 0.15, 0.05, 0.0, 0.8, 0.6, 0.8, 0.6]
## What the floor takes from whoever slides on it, and from whoever lands on it.
const SLIDES := 0.62
const LANDS := 0.45
const BOUNCES := 0.12
## So far behind the hips a back goes.
const BACK := 13.0
## Nobody who is hit harder than this keeps their knees straight.
const KNOCKS_OUT := 280.0
const TOE_AT := Vector2(9, 8)
const SKULL_AT := Vector2(3, -13)
## The joints: [from, joint, to, the least and the most it bends in degrees, how it is bent in somebody who curls up].
## Counted from where the piece before it points; for hips and shoulders that is down along the trunk.
const JOINTS := [
	[HIPS, NECK, SKULL, -50.0, 55.0, -28.0],
	[NECK, HIPS, KNEE, -132.0, 22.0, -92.0], [HIPS, KNEE, ANKLE, 2.0, 148.0, 108.0], [KNEE, ANKLE, TOE, -85.0, -5.0, -20.0],
	[NECK, HIPS, FAR_KNEE, -132.0, 22.0, -70.0], [HIPS, FAR_KNEE, FAR_ANKLE, 2.0, 148.0, 92.0], [FAR_KNEE, FAR_ANKLE, FAR_TOE, -85.0, -5.0, -20.0],
	[HIPS, NECK, ELBOW, -205.0, 75.0, -80.0], [NECK, ELBOW, PALM, -148.0, -2.0, -112.0],
	[HIPS, NECK, FAR_ELBOW, -205.0, 75.0, -105.0], [NECK, FAR_ELBOW, FAR_PALM, -148.0, -2.0, -95.0],
]
## Those of the arms.
const HIPS_OF_LEGS := [1, 4]
const UP_TO := -52.0
const SINKS := 0.035
const ARMS := [7, 8, 9, 10]
## They still hold themselves up for a moment, and in the end a convert draws in arms and legs like an insect.
const HOLDS_FOR := 0.3
const HOLDS := 0.08
const CURLS_FROM := Vector2(0.75, 1.7)
const CURLS := 0.03
## Its claws and feet jerk once or twice more.
const TWITCHES := [[0.95, 1.35, PALM], [1.3, 1.8, FAR_ANKLE], [1.6, 2.1, FAR_PALM]]
const JERK := 90.0

## One shape for every STEP * KEEPS seconds, and when the trunk first hits the floor.
var shapes: Array[PackedFloat32Array] = []
var lands_at := -1.0
## How hard: pixels a second.
var lands_with := 0.0

## The height of the floor there, up is less, and things that something can come to lie on: [from x, to x, their top].
var floor_at := func(_x: float) -> float: return 0.0
var tops: Array = []
## The walls, and closed doors.
var space := Vector2(-INF, INF)
var curls := true
## The hands are cuffed behind the back, and stay there.
var bound := false
## How much further than a back sticks out what they carry on it.
var _pack := 0.0
## The same for the other side.
var _belly := 0.0
## How much further a head sticks out behind and ahead than that of a person.
var _head_out := Vector2.ZERO
## How well they still hold themselves up, from 0 to 1.
var _firm := 1.0
var is_over := false

var _at := PackedVector2Array()
var _was := PackedVector2Array()
var _sticks := []
var _starts := PackedFloat32Array()
var _offs := {}
var _jerks := []
var _steps := 0
var _still := 0.0
var _rest := 0.0
var _pins := {}
var _calm := 0.5


## All of it at once. `cut` is that of Doll for these clothes. `speed` is what the whole body has, `blows` are [push, how much of it goes up].
func fall(cut: Dictionary, shape: PackedFloat32Array, speed: Vector2, blows: Array, dice: RandomNumberGenerator) -> void:
	begin(cut, shape, speed, blows, dice)
	while not is_over:
		go_on(30)


func begin(cut: Dictionary, shape: PackedFloat32Array, speed: Vector2, blows: Array, dice: RandomNumberGenerator) -> void:
	_offs = {trunk = (cut.neck as Vector2).angle(), thigh = (cut.knee as Vector2).angle(), shin = (cut.ankle as Vector2).angle(),
		far_thigh = (cut.far_knee as Vector2).angle(), far_shin = (cut.far_ankle as Vector2).angle()}
	for spot: Vector2 in cut.trunk[2]:
		_pack = maxf(_pack, -spot.x - BACK)
		_belly = clampf(spot.x - BACK, _belly, 12.0)
	for blow: Array in blows:
		if absf(blow[0]) > KNOCKS_OUT:
			_firm = 0.35
	_head_out = cut.get("sticks_out", Vector2.ZERO)
	_at = _spots(cut, shape)
	for pair: Array in [[HIPS, NECK], [NECK, SKULL], [HIPS, KNEE], [KNEE, ANKLE], [ANKLE, TOE], [HIPS, FAR_KNEE], [FAR_KNEE, FAR_ANKLE], [FAR_ANKLE, FAR_TOE], [NECK, ELBOW], [ELBOW, PALM], [NECK, FAR_ELBOW], [FAR_ELBOW, FAR_PALM]]:
		_sticks.append([pair[0], pair[1], _at[pair[0]].distance_to(_at[pair[1]]), HEAVY[pair[1]] / (HEAVY[pair[0]] + HEAVY[pair[1]])])
	for joint: Array in JOINTS:
		_starts.append(_bent(joint))
	_was = _at.duplicate()
	for i in SPOTS:
		var by := speed
		if i in [ANKLE, TOE, FAR_ANKLE, FAR_TOE] and _at[i].y > -16.0: # the foot on the floor stays behind: that is what trips them
			by *= 0.25
		for blow: Array in blows:
			by += Vector2(blow[0], -blow[1]) * FEELS[i]
		by += Vector2(dice.randf_range(-22.0, 22.0), dice.randf_range(-16.0, 10.0))
		_was[i] = _at[i] - by * STEP
	for one: Array in TWITCHES if curls else []:
		if dice.randf() < 0.75:
			_jerks.append([dice.randf_range(one[0], one[1]), one[2], Vector2(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.2, -0.5)) * JERK])
	shapes.append(shape.duplicate())


## So many steps more.
func go_on(steps: int) -> void:
	for turn in steps:
		if is_over:
			return
		_steps += 1
		var now := _steps * STEP
		for jerk: Array in _jerks:
			if now >= jerk[0] and now < jerk[0] + STEP:
				_was[jerk[1]] -= jerk[2] * STEP
		_step(now)
		if _steps % KEEPS == 0:
			shapes.append(_shape())
			var moves := 0.0
			for spot in SPOTS:
				moves = maxf(moves, _at[spot].distance_to(_was[spot]) / STEP)
			_still = _still + STEP * KEEPS if moves < 9.0 else 0.0
			is_over = now >= LASTS or _still > 0.2 and now > (CURLS_FROM.y + 0.3 if curls else 0.8)


## From here on it is worked out from one picture to the next, for somebody who is dragged about, see Lugged.
func lies_still() -> void:
	_was = _at.duplicate()
	_steps = int(LASTS / STEP)
	lands_at = 0.0
	_starts.clear()
	for joint: Array in JOINTS:
		_starts.append(_bent(joint))


## All of it gets this speed, in pixels a second, and has not hit the floor yet. From here on it is worked out with `live`.
func toss(speed: Vector2) -> void:
	for i in SPOTS:
		_was[i] = _at[i] - speed * (1.12 if i in [NECK, SKULL] else 0.95) * STEP
	_steps = int(LASTS / STEP)
	_calm = 0.0
	_still = 0.0
	lands_at = -1.0


func spot(which: int) -> Vector2:
	return _at[which]


func is_still() -> bool:
	return _still > 0.15


## So much later. `pins` are the spots that somebody holds, and where to.
func live(delta: float, pins: Dictionary) -> PackedFloat32Array:
	_rest += minf(delta, 0.1)
	var many := int(_rest / STEP)
	_rest -= many * STEP
	var from := {}
	for i: int in pins:
		from[i] = _at[i]
	for turn in many:
		shapes = [_shape()]
		_pins.clear()
		for i: int in pins:
			_pins[i] = (from[i] as Vector2).lerp(pins[i], (turn + 1.0) / many)
		_step(LASTS)
		_calm -= STEP
		if _calm > 0.0: # nothing leaps up only because it lay a little too deep
			for i in SPOTS:
				_was[i] = _was[i].lerp(_at[i], 0.5)
		var moves := 0.0
		for i in SPOTS:
			moves = maxf(moves, _at[i].distance_to(_was[i]) / STEP)
		_still = _still + STEP if moves < 12.0 else 0.0
	return between(shapes[0], _shape(), _rest / STEP)


func _step(now: float) -> void:
	var keeps := 0.996 if lands_at < 0.0 else lerpf(0.99, 0.94, smoothstep(0.2, 1.0, now - lands_at))
	for i in SPOTS:
		var by := (_at[i] - _was[i]) * keeps
		_was[i] = _at[i]
		_at[i] += by.limit_length(900.0 * STEP) + Vector2(0.0, FALLS * STEP * STEP)
	var holds := HOLDS * _firm * (1.0 - now / HOLDS_FOR) if now < HOLDS_FOR else 0.0
	var pulls := CURLS * smoothstep(CURLS_FROM.x, CURLS_FROM.y, now) if curls else 0.0
	var on_back := _at[NECK].x < _at[HIPS].x
	if holds > 0.0 or pulls > 0.0 and on_back: # with the face down everything stays where it is
		for i in JOINTS.size():
			var joint: Array = JOINTS[i]
			_bend(joint, (_starts[i] if holds > 0.0 else deg_to_rad(joint[5])) - _bent(joint), maxf(holds, pulls))
	if bound:
		for i in ARMS:
			_bend(JOINTS[i], _starts[i] - _bent(JOINTS[i]), 0.6)
	if not curls and on_back and lands_at >= 0.0: # no leg stays up in the air
		for i in HIPS_OF_LEGS:
			var bent := _bent(JOINTS[i])
			if bent < deg_to_rad(UP_TO) and _pins.is_empty():
				_bend(JOINTS[i], deg_to_rad(UP_TO) - bent, SINKS)
	for turn in ROUNDS:
		for stick: Array in _sticks:
			var a: int = stick[0]
			var b: int = stick[1]
			var gap := _at[b] - _at[a]
			var long := gap.length()
			if long < 0.001:
				continue
			gap *= (long - stick[2]) / long
			_at[a] += gap * stick[3]
			_at[b] -= gap * (1.0 - stick[3])
		if turn % 2 == 0:
			for joint: Array in JOINTS:
				var bent := _bent(joint)
				var fits := clampf(bent, deg_to_rad(joint[3]), deg_to_rad(joint[4]))
				if fits != bent:
					_bend(joint, fits - bent, 0.5)
		for i in SPOTS:
			_keep_out(i, now, turn == ROUNDS - 1)
		for i: int in _pins:
			_at[i] = _pins[i]


## The floor, the walls, and whatever stands there. `last` is when it also takes speed.
func _keep_out(i: int, now: float, last: bool) -> void:
	var thick: float = THICK[i]
	if i == NECK and _pack > 0.0: # they lie on it
		thick += _pack * clampf(-sin(_turned()), 0.0, 1.0)
	if i == SKULL and _head_out:
		var turned := sin((_at[SKULL] - _at[NECK]).angle() - SKULL_AT.angle())
		thick += _head_out.x * maxf(0.0, -turned) + _head_out.y * maxf(0.0, turned)
	if _belly > 0.0 and i in [HIPS, NECK]:
		thick += _belly * clampf(sin(_turned()), 0.0, 1.0)
	var spot := _at[i]
	if spot.x < space.x + thick or spot.x > space.y - thick:
		spot.x = clampf(spot.x, space.x + thick, space.y - thick)
		_was[i].x = lerpf(spot.x, _was[i].x, 0.3)
	var ground: float = floor_at.call(spot.x) - thick
	for top: Array in tops: # only from above: they stand in front of it, and fall onto it
		if _is_over(top) and spot.x > top[0] and spot.x < top[1] and _was[i].y <= top[2] - thick + 3.0:
			ground = minf(ground, top[2] - thick)
	if spot.y >= ground:
		var speed := (spot - _was[i]) / STEP
		spot.y = ground
		if last:
			if lands_at < 0.0 and i in [HIPS, NECK]:
				lands_at = now
				lands_with = speed.y
			var takes := SLIDES * FALLS * STEP + LANDS * maxf(0.0, speed.y - 20.0)
			_was[i] = spot - Vector2(move_toward(speed.x, 0.0, takes), -maxf(0.0, speed.y - 60.0) * BOUNCES) * STEP
	_at[i] = spot


## Only whoever comes down on it with all of the trunk stays up there. Half beside it they would hang on it head down.
func _is_over(top: Array) -> bool:
	return minf(_at[HIPS].x, _at[NECK].x) > top[0] + 4.0 and maxf(_at[HIPS].x, _at[NECK].x) < top[1] - 4.0


## How far the trunk is turned: a quarter to the left on the back, and to the right on the belly.
func _turned() -> float:
	return (_at[NECK] - _at[HIPS]).angle() - _offs.trunk


## How far a joint is bent, from -PI to PI around the middle of what it can.
func _bent(joint: Array) -> float:
	var before := _at[joint[1]] - _at[joint[0]]
	if joint[0] == NECK and joint[1] == HIPS or joint[0] == HIPS and joint[2] == SKULL:
		pass
	elif joint[0] == HIPS and joint[1] == NECK: # an arm hangs down along the trunk
		before = -before
	var middle := deg_to_rad((joint[3] + joint[4]) / 2.0)
	return wrapf((_at[joint[2]] - _at[joint[1]]).angle() - before.angle() - middle, -PI, PI) + middle


func _bend(joint: Array, by: float, part: float) -> void:
	var on: Vector2 = _at[joint[1]]
	var outer: int = joint[2]
	var inner: int = joint[0]
	var turns_out: float = HEAVY[outer] * _at[outer].distance_squared_to(on)
	var turns_in: float = HEAVY[inner] * _at[inner].distance_squared_to(on)
	var share := turns_out / maxf(0.01, turns_out + turns_in)
	var out := (_at[outer] - on).rotated(by * part * (1.0 - share)) + on - _at[outer]
	var in_ := (_at[inner] - on).rotated(-by * part * share) + on - _at[inner]
	# None of it may push the whole body anywhere.
	var all: Vector2 = (out * HEAVY[outer] + in_ * HEAVY[inner]) / (HEAVY[outer] + HEAVY[inner] + HEAVY[joint[1]])
	_at[outer] += out - all
	_at[inner] += in_ - all
	_at[joint[1]] -= all


# --- shapes ----------------------------------------------------------------------------------------------------------------

static func _spots(cut: Dictionary, shape: PackedFloat32Array) -> PackedVector2Array:
	var at := PackedVector2Array()
	at.resize(SPOTS)
	at[HIPS] = Vector2(shape[X], shape[Y])
	at[NECK] = at[HIPS] + (cut.neck as Vector2).rotated(shape[TRUNK])
	at[SKULL] = at[NECK] + SKULL_AT.rotated(shape[HEAD])
	for leg: Array in [["", THIGH, KNEE], ["far_", FAR_THIGH, FAR_KNEE]]:
		at[leg[2]] = at[HIPS] + (cut[leg[0] + "knee"] as Vector2).rotated(shape[leg[1]])
		at[leg[2] + 1] = at[leg[2]] + (cut[leg[0] + "ankle"] as Vector2).rotated(shape[leg[1] + 1])
		at[leg[2] + 2] = at[leg[2] + 1] + TOE_AT.rotated(shape[leg[1] + 2])
	var long: Vector2 = cut.get("arm", Vector2(Arms.UPPER, Arms.FORE))
	for arm: Array in [[UPPER, ELBOW], [FAR_UPPER, FAR_ELBOW]]:
		at[arm[1]] = at[NECK] + Vector2.from_angle(shape[arm[0]]) * long.x
		at[arm[1] + 1] = at[arm[1]] + Vector2.from_angle(shape[arm[0] + 1]) * (long.y + Arms.PALM)
	return at


func _shape() -> PackedFloat32Array:
	var shape := PackedFloat32Array()
	shape.resize(SIZE)
	shape[X] = _at[HIPS].x
	shape[Y] = _at[HIPS].y
	shape[TRUNK] = wrapf((_at[NECK] - _at[HIPS]).angle() - _offs.trunk, -PI, PI)
	shape[HEAD] = wrapf((_at[SKULL] - _at[NECK]).angle() - SKULL_AT.angle(), -PI, PI)
	shape[THIGH] = wrapf((_at[KNEE] - _at[HIPS]).angle() - _offs.thigh, -PI, PI)
	shape[SHIN] = wrapf((_at[ANKLE] - _at[KNEE]).angle() - _offs.shin, -PI, PI)
	shape[FOOT] = wrapf((_at[TOE] - _at[ANKLE]).angle() - TOE_AT.angle(), -PI, PI)
	shape[FAR_THIGH] = wrapf((_at[FAR_KNEE] - _at[HIPS]).angle() - _offs.far_thigh, -PI, PI)
	shape[FAR_SHIN] = wrapf((_at[FAR_ANKLE] - _at[FAR_KNEE]).angle() - _offs.far_shin, -PI, PI)
	shape[FAR_FOOT] = wrapf((_at[FAR_TOE] - _at[FAR_ANKLE]).angle() - TOE_AT.angle(), -PI, PI)
	shape[UPPER] = (_at[ELBOW] - _at[NECK]).angle()
	shape[FORE] = (_at[PALM] - _at[ELBOW]).angle()
	shape[FAR_UPPER] = (_at[FAR_ELBOW] - _at[NECK]).angle()
	shape[FAR_FORE] = (_at[FAR_PALM] - _at[FAR_ELBOW]).angle()
	return shape


func lasts() -> float:
	return (shapes.size() - 1) * STEP * KEEPS


func at(now: float) -> PackedFloat32Array:
	var part := now / (STEP * KEEPS)
	var i := int(part)
	if i >= shapes.size() - 1:
		return shapes[-1]
	return between(shapes[i], shapes[i + 1], part - i)


static func between(one: PackedFloat32Array, other: PackedFloat32Array, part: float) -> PackedFloat32Array:
	var shape := one.duplicate()
	for i in SIZE:
		shape[i] = lerpf(one[i], other[i], part) if i < TRUNK else lerp_angle(one[i], other[i], part)
	return shape


# --- what lies there ----------------------------------------------------------------------------------------------------------

## How somebody lies there goes into the name of their picture, see ShotLook.key_of. The angles are counted in steps of Arms.STEP.
const NAME := "fell"

static func name_of(shape: PackedFloat32Array, slope := 0.0) -> String:
	var words := PackedStringArray([NAME])
	for i in range(TRUNK, SIZE):
		words.append(str(roundi(wrapf(shape[i] - slope, -PI, PI) / Arms.STEP)))
	return " ".join(words)


## The same for one of the people, with how much blood is on them and whether they are in handcuffs.
## `kind` is how a convert tore them apart, or "".
static func name_with(shape: PackedFloat32Array, slope: float, blood: int, cuffs: bool, kind := "") -> String:
	return ("%s %d %d %s" % [name_of(shape, slope), blood, int(cuffs), kind]).strip_edges()


## [how much blood, handcuffs, how they were torn apart] in such a name.
static func more_in(pose: String) -> Array:
	var words := pose.split(" ")
	return [words[SIZE - 1].to_int() if words.size() > SIZE - 1 else 0, words.size() > SIZE and words[SIZE] == "1", words[SIZE + 1] if words.size() > SIZE + 1 else ""]


static func is_name(pose: String) -> bool:
	return pose.begins_with(NAME + " ")


static func shape_of(pose: String) -> PackedFloat32Array:
	var words := pose.split(" ")
	var shape := PackedFloat32Array([0.0, 0.0])
	for i in range(1, mini(words.size(), SIZE - 1)):
		shape.append(words[i].to_int() * Arms.STEP)
	shape.resize(SIZE)
	return shape
