class_name LooseBody
extends Node2D
## A convert with an open face, drawn in pieces that hang on springs instead of in fixed pictures. It throws itself ahead, and
## head and arms come after: they swing back when it starts, on ahead when it stops, and every bullet jerks what it hits. So no
## two steps of a charge look the same. When it dies, Ragdoll goes on from precisely this moment.

## How far it runs with two steps, in pixels, and how far it falls into each of them.
const STRIDE := 158.0
## Springs by part, in the order of ORDER: how stiff, and how soon they come to rest (1 is without a swing).
const TRUNK := Vector2(90.0, 0.42)
const HEAD := Vector2(70.0, 0.2)
const LEGS := Vector2(700.0, 0.8)
const UPPER := Vector2(46.0, 0.2)
const FORE := Vector2(60.0, 0.16)
## What a change of speed does to them: degrees a second for each pixel a second.
const SWINGS := {"trunk": -0.35, "head": -0.9, "upper": 1.5, "fore": 2.1}
## Now and then a step goes wrong: so often, for so long.
const TRIPS := Vector2(0.7, 1.9)
const TRIPS_FOR := 0.34
const JERKS := {"trunk": 260.0, "head": 620.0, "upper": 700.0, "fore": 900.0}
const MOST := 900.0
## Poses of Doll, and where the arms point in degrees, 90 is down.
const PANTS := [0, 26, 22, -30, 24, 0, 16, 46, 22]
const PANTS_ARMS := [84.0, 70.0, 96.0, 78.0]
const REELS := [-3, -12, -16, -26, 14, 0, 16, 40, 20]
const REELS_ARMS := [120.0, 60.0, 70.0, 10.0]
const RUNS_ARMS := [18.0, -14.0, 52.0, 4.0]
## With a body in its claws: trunk and head in degrees and how high the hips are above the ankles, while it stands, is bent all the
## way down, and pulls. A pull straightens it by the last of them.
const STANDS_THERE := Vector3(24, 24, 47)
const BENT := Vector3(84, 58, 31)
const PULLS := Vector3(42, 34, 42)
const HEAVES := Vector3(-13, -20, 3)
## The feet from the hips while it stands bent, and how far behind and ahead of them they go in steps back.
const PLANTED := [15.0, 1.0]
const STEPS := Vector2(-15, 23)
const ON_FLOOR := 0.62
const LIFTS := 7.0
const HANGS := [Vector2(20, 27), Vector2(25, 24)]

var figure := KillFigure.new()
var speed := 0.0
var _one: Convert
var _turns := PackedFloat32Array()
var _speeds := PackedFloat32Array()
var _way := 0.0
var _time := 0.0
var _x := NAN
var _trips := 0.0
var _next_trip := 1.0
var _facing := 1.0
var _dressed := false
var _dice := RandomNumberGenerator.new()
var _stained := -1
var _stands: Array[Vector2] = [Vector2(PLANTED[0], 0.0), Vector2(PLANTED[1], 0.0)]
var _low: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]


func _init(one: Convert) -> void:
	_one = one
	_dice.randomize()
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	add_child(figure)
	visible = false


## Only what one sees of it changes, so it is only for those that are seen.
func is_wanted() -> bool:
	return is_lugging() or Cast.of("convert", "loose") > 0.0 and not _one is TurnedSoldier and _one.stage == 4 and _one.does in [Convert.Does.HUNTS, Convert.Does.STUNNED] and _one.low() <= 0.0 and not _one.yields.is_on()


## With a body in its claws, or bent down to one.
func is_lugging() -> bool:
	return _one.does == Convert.Does.DRAGS and is_instance_valid(_one.own.lug) and _one.own.lug.part != Lugged.Part.OVER and _one.low() <= 0.0 and not _one.yields.is_on()


func put_away() -> void:
	visible = false
	_x = NAN
	_turns.clear()


func move(delta: float) -> void:
	if not _dressed:
		_dressed = true
		figure.dress(_one.looks() if not _one is TurnedSoldier else TurnedPieces.about_of(_one.career), true)
	if _stained != _one.stains.size():
		_stained = _one.stains.size()
		figure.bloody = 0
		figure.stain(mini(_stained * 2, KillFigure.SPLASHES.size()))
	visible = true
	var facing := _one.facing if _one.facing else 1.0
	var was := speed
	var moved := 0.0 if is_nan(_x) else (_one.x - _x) * facing
	_x = _one.x
	if absf(moved) > 60.0: # it was put somewhere
		moved = 0.0
	if delta > 0.0:
		speed = lerpf(speed, moved / delta, 1.0 - exp(-delta * 24.0))
	if facing != _facing: # what hung behind hangs ahead now
		_facing = facing
		for i in range(8, _speeds.size()):
			_speeds[i] = -_speeds[i]
	scale.x = facing
	_time += delta
	if is_lugging():
		_lugs(_one.own.lug, moved, delta)
		return
	_way += absf(moved)
	var wants := _wants(delta)
	if _turns.is_empty():
		_turns = wants.duplicate()
		_speeds.resize(_turns.size())
		_speeds.fill(0.0)
	var steps := maxi(1, ceili(delta / 0.017))
	for i in _turns.size():
		var spring := _spring(i)
		_speeds[i] = clampf(_speeds[i] + _swings(i) * (speed - was), -MOST, MOST)
		var stiff := sqrt(spring.x)
		for step in steps:
			_speeds[i] += (spring.x * (wants[i] - _turns[i]) - 2.0 * spring.y * stiff * _speeds[i]) * delta / steps
			_turns[i] += _speeds[i] * delta / steps
	_turns[0] = clampf(_turns[0], -45.0, 75.0)
	_turns[1] = clampf(_turns[1], _turns[0] - 60.0, _turns[0] + 60.0)
	for i in [8, 10]: # an elbow bends one way only
		_turns[i + 1] = clampf(_turns[i + 1], _turns[i] - 145.0, _turns[i] - 2.0)
	figure.stand_as(_pose(), _ways())
	figure.disturb(_one._torn() + (0.35 if _one.does == Convert.Does.STUNNED and _one._for < 0.4 else 0.0), delta)


# --- with a body in its claws -------------------------------------------------------------------------------------------------

## Backwards, bent over what it holds. The claws are exactly where the ankles or wrists are, and the feet stay where they step.
func _lugs(lug: Lugged, moved: float, delta: float) -> void:
	lug.way -= moved
	var down := lug.bends()
	var hangs := lug.leans()
	# Straightening up is what moves it, so that comes a little before the speed.
	var heave := (0.5 - 0.5 * cos((lug.way + 4.0) / Lugged.PULL * TAU)) if lug.part == Lugged.Part.PULLS else 0.0
	var body := STANDS_THERE.lerp(BENT, down).lerp((PULLS + HEAVES * heave).lerp(BENT, lug.stays_low()), hangs * (1.0 - down))
	var breath := sin(_time * 5.5) * (1.0 - down)
	if _turns.is_empty():
		_turns.resize(12)
		_turns.fill(0.0)
		_turns[0] = STANDS_THERE.x
		_turns[1] = STANDS_THERE.y
		_speeds.resize(12)
		_speeds.fill(0.0)
	var wants := [body.x + breath * 2.0, body.y + breath * 4.0]
	var steps := maxi(1, ceili(delta / 0.017))
	for i in 2:
		var spring: Vector2 = [Vector2(260.0, 0.7), Vector2(120.0, 0.3)][i]
		for step in steps:
			_speeds[i] += (spring.x * (wants[i] - _turns[i]) - 2.0 * spring.y * sqrt(spring.x) * _speeds[i]) * delta / steps
			_turns[i] += _speeds[i] * delta / steps
	_turns[1] = clampf(_turns[1], _turns[0] - 60.0, _turns[0] + 60.0)
	var cycle := (STEPS.y - STEPS.x) / ON_FLOOR
	var walks := 1.0 if lug.part == Lugged.Part.PULLS else 0.0
	for leg in 2:
		var at := fposmod(lug.way / cycle + 0.5 * leg, 1.0)
		var foot := Vector2(lerpf(STEPS.x, STEPS.y, at / ON_FLOOR), 0.0)
		if at > ON_FLOOR:
			var part := (at - ON_FLOOR) / (1.0 - ON_FLOOR)
			foot = Vector2(lerpf(STEPS.y, STEPS.x, smoothstep(0.0, 1.0, part)), -LIFTS * sin(PI * part))
		_stands[leg] = _stands[leg].lerp(foot if walks else Vector2(PLANTED[leg], 0.0), 1.0 - exp(-delta * (30.0 if walks and lug.now > 0.25 else 9.0)))
		_step_to(leg, Vector2(_stands[leg].x, body.z + _stands[leg].y))
	var pose := _pose()
	figure.doll.bend(pose)
	var shoulder := figure.doll.shoulder
	var wrists := lug.wrists()
	var palms := PackedVector2Array()
	for i in 2:
		var from: Vector2 = shoulder + (Arms.FAR_SHOULDER if i else Vector2.ZERO)
		var free: Vector2 = shoulder + (HANGS[i] as Vector2) + Vector2(2.0 * breath, 0.0)
		var held := lug.hold() + Vector2(3.0 * i, 2.0 * i - (7.0 if lug.doll else 2.0) * heave)
		var there := to_local(wrists[i])
		var to := held
		match lug.part:
			Lugged.Part.BENDS: to = free.lerp(there, smoothstep(0.25, 1.0, down))
			Lugged.Part.LIFTS: to = _low[i].lerp(held, hangs)
			Lugged.Part.LOWERS: to = held.lerp(Vector2(held.x + 2.0, 6.0), down)
			Lugged.Part.RISES: to = _low[i].lerp(free, 1.0 - down)
		if lug.part in [Lugged.Part.BENDS, Lugged.Part.LOWERS]:
			_low[i] = to
		_reach_to(i, from, to)
		palms.append(to_global(_palm_of(i, from)))
	figure.swing(_ways())
	figure._solid()
	lug.holds(palms)
	figure.disturb(_one._torn() * 0.45, delta)


## Hip, knee and ankle, with the foot flat on the floor. `to` is from the hip.
func _step_to(leg: int, to: Vector2) -> void:
	var cut := figure.doll._cut
	var far := "far_" if leg else ""
	var knee: Vector2 = cut[far + "knee"]
	var ankle: Vector2 = cut[far + "ankle"]
	to -= (cut[far + "hip"] as Vector2) * Vector2(1.0, 0.0)
	var turns := _two(knee.length(), ankle.length(), to, -1.0)
	_turns[2 + leg * 3] = rad_to_deg(wrapf(turns.x - knee.angle(), -PI, PI))
	_turns[3 + leg * 3] = rad_to_deg(wrapf(turns.y - ankle.angle(), -PI, PI))
	_turns[4 + leg * 3] = clampf(-_stands[leg].y * 3.0, 0.0, 26.0)


func _reach_to(arm: int, from: Vector2, to: Vector2) -> void:
	var long := _arm()
	var turns := _two(long.x, long.y, to - from, 1.0)
	_turns[8 + arm * 2] = rad_to_deg(turns.x)
	_turns[9 + arm * 2] = rad_to_deg(turns.y)


func _palm_of(arm: int, from: Vector2) -> Vector2:
	var long := _arm()
	return from + Vector2.from_angle(deg_to_rad(_turns[8 + arm * 2])) * long.x + Vector2.from_angle(deg_to_rad(_turns[9 + arm * 2])) * long.y


## Upper arm, and forearm with the palm.
func _arm() -> Vector2:
	return figure.doll._cut.get("arm", Vector2(Arms.UPPER, Arms.FORE)) + Vector2(0.0, Arms.PALM)


## Where two pieces that hang together point so that the end of the second is at `to`, or as near as it gets. `bend` says to
## which side the joint between them goes.
static func _two(one: float, other: float, to: Vector2, bend: float) -> Vector2:
	var gap := clampf(to.length(), absf(one - other) + 1.0, one + other - 0.1)
	var first := to.angle() + bend * acos(clampf((one * one + gap * gap - other * other) / (2.0 * one * gap), -1.0, 1.0))
	return Vector2(first, (to.normalized() * gap - Vector2.from_angle(first) * one).angle())


## Trunk, head, three pieces of each leg, and two of each arm, in degrees.
func _wants(delta: float) -> PackedFloat32Array:
	var runs := smoothstep(60.0, 180.0, speed)
	_next_trip -= delta * runs
	if _next_trip <= 0.0:
		_next_trip = _dice.randf_range(TRIPS.x, TRIPS.y)
		_trips = TRIPS_FOR
		for i in range(8, 12):
			_speeds[i] += _dice.randf_range(-420.0, 420.0)
	_trips = maxf(0.0, _trips - delta)
	var falls := sin(PI * _trips / TRIPS_FOR)
	var stands: Array = REELS if _one.does == Convert.Does.STUNNED and _one._for < 0.7 else PANTS
	var arms: Array = REELS_ARMS if stands == REELS else PANTS_ARMS
	var breath := sin(_time * 5.5)
	var turn := _way / STRIDE * TAU
	var step := sin(turn * 2.0)
	var wants := PackedFloat32Array()
	wants.append(lerpf(stands[1] + breath * 3.0, 33.0 + 6.0 * step + 24.0 * falls, runs))
	wants.append(lerpf(stands[2] + breath * 5.0, 4.0 + 9.0 * step - 12.0 * falls, runs))
	for leg in 2:
		var at := turn + PI * leg
		var thigh := -16.0 - 46.0 * sin(at)
		var shin := thigh + 22.0 + 50.0 * (1.0 - cos(at + 0.5)) * 0.9 # tucked up while it comes ahead
		wants.append(lerpf(stands[3 + leg * 3], thigh, runs))
		wants.append(lerpf(stands[4 + leg * 3], shin, runs))
		wants.append(lerpf(stands[5 + leg * 3], shin * 0.7, runs))
	for i in 4:
		var swing := (16.0 if i % 2 == 0 else 24.0) * sin(turn + PI * float(i > 1) + 0.6 * (i % 2))
		wants.append(lerpf(arms[i] + breath * 4.0, RUNS_ARMS[i] + swing + 30.0 * falls, runs))
	return wants


func _spring(i: int) -> Vector2:
	if i < 2:
		return TRUNK if i == 0 else HEAD
	return LEGS if i < 8 else (UPPER if i % 2 == 0 else FORE)


func _swings(i: int) -> float:
	if i < 2:
		return SWINGS.trunk if i == 0 else SWINGS.head
	return 0.0 if i < 8 else (SWINGS.upper if i % 2 == 0 else SWINGS.fore)


## A bullet from there. `hard` is 1 for a single one.
func jerk(from_x: float, hard: float) -> void:
	if _turns.is_empty():
		return
	var way := signf(_one.x - from_x) * _facing # 1 is ahead
	_speeds[0] += JERKS.trunk * way * hard
	_speeds[1] += JERKS.head * way * hard * _dice.randf_range(0.6, 1.3)
	for i in range(8, 12):
		_speeds[i] -= (JERKS.upper if i % 2 == 0 else JERKS.fore) * way * hard * _dice.randf_range(0.3, 1.2)


func _pose() -> Array:
	return [0.0, _turns[0], _turns[1], _turns[2], _turns[3], _turns[4], _turns[5], _turns[6], _turns[7]]


func _ways() -> Array:
	return [deg_to_rad(_turns[8]), deg_to_rad(_turns[9]), deg_to_rad(_turns[10]), deg_to_rad(_turns[11])]


## For Ragdoll. Also for one that is drawn in pictures right now: it stands there then.
func shape() -> PackedFloat32Array:
	if _turns.is_empty():
		var before := visible
		move(0.0)
		visible = before
	return figure.shape_now(_pose(), _ways())
