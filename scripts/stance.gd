class_name Stance
extends RefCounted
## How somebody holds themselves in the moment they die, as a shape of Ragdoll, so that the fall goes on from there: on their
## feet, in the middle of a step, with a gun raised, on their knees, in handcuffs, on all fours below a fallen ceiling, on the
## floor, or in the grip of the Mimic.

## Poses of Doll, and both palms from the near shoulder.
const STANDS := [0, 0, 0, 0, 0, 0, 0, 0, 0]
const STAGGERS := [-2, -10, -12, -14, 8, 0, 10, 22, 12]
const KNEELS := [1, 6, 6, -80, 8, 0, 6, 92, 80]
const CROUCHES := [2, 30, 14, -48, 34, 0, -22, 56, 16]
const LIES := [3, -88, -84, -104, -76, -84, -96, -58, -70]
const HANGS := [0, 3, 24, 4, 14, 34, -5, 8, 30]
const DOWN_AT_SIDES := [Vector2(3, 31), Vector2(7, 30)]
const LIMP := [Vector2(1, 34), Vector2(-2, 34)]
const ON_WOUND := [Vector2(9, 13), Vector2(12, 17)]
const AIMS := [Vector2(34, -4), Vector2(38, -1)]
const CROUCHED := [Vector2(14, 26), Vector2(18, 24)]
## How fast they were, in pixels a second.
const WALKS := 62.0
const RUNS := 185.0


## {shape, speed}. `figure` has their clothes on already. `up` is how far off the ground the Mimic holds them.
static func of(one: Soldier, figure: KillFigure, up := 0.0) -> Dictionary:
	var on_head := one._game.parasites.struggle_of(one)
	if on_head and up <= 0.0 and on_head.has_shape():
		return on_head.now_as()
	var folk := one as Folk
	var side := one.facing if one.facing else 1.0
	var pose: Array = STANDS
	var hands: Array = DOWN_AT_SIDES
	var speed := 0.0
	var does := one.did_just_now()
	var lies: bool = does in [Soldier.Does.DOWN, Soldier.Does.SLEEPS]
	if up > 0.0:
		pose = HANGS
		hands = LIMP
	elif folk and folk.yields.is_on() and not lies:
		pose = folk.yields._now(0.0)[1] if folk.yields.is_down() else STANDS
		hands = [folk.yields.near, folk.yields.far]
	elif lies:
		pose = LIES
		hands = ON_WOUND.map(func(palm: Vector2) -> Vector2: return palm.rotated(deg_to_rad(LIES[Doll.TRUNK]))) if does == Soldier.Does.DOWN else [Vector2(24, 8), Vector2(26, -4)]
	elif one.low() > 0.5 or one.is_on_knee():
		pose = KNEELS if one.is_on_knee() else CROUCHES
		hands = AIMS if does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS] else CROUCHED
	else:
		match does:
			Soldier.Does.WALKS:
				var runs := folk._kind == "run" if folk else one._clip == "run"
				speed = RUNS if runs else WALKS
				var stride: float = Folk.STRIDES[folk._kind] if folk else (150.0 if runs else 80.0)
				pose = _step(one._way / stride * TAU, runs)
				var swings := sin(one._way / stride * TAU) * (12.0 if runs else 7.0)
				hands = [Vector2(6.0 + swings, 28.0 - 10.0 * float(runs)), Vector2(8.0 - swings, 28.0 - 10.0 * float(runs))]
			Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS:
				hands = AIMS
			Soldier.Does.FLINCHES, Soldier.Does.HELD, Soldier.Does.FALLS:
				pose = STAGGERS
				hands = ON_WOUND
	figure.doll.bend(pose)
	figure.near = hands[0]
	figure.far = hands[1]
	figure.near_turn = figure.near.angle()
	figure.far_turn = figure.far.angle()
	figure.tilts = figure.doll.trunk_turn
	figure.update()
	var ways := []
	for arm: Array in [figure._near, figure._far]:
		for i in 2:
			ways.append(arm[i].rotation + arm[i].get_meta("turned", 0.0))
	var shape := figure.shape_now(pose, ways)
	shape[Ragdoll.Y] -= up
	var bed := InBed.of(one._game, one.place, one.x, folk) if does == Soldier.Does.SLEEPS and folk else {}
	return {shape = shape, speed = speed, bed = bed, side = bed.facing if bed else side}


## The same for a turned soldier, by its picture.
static func of_turned(one: TurnedSoldier, figure: KillFigure) -> Dictionary:
	var runs := one._clip in ["run", "stalk"]
	var pose: Array = CROUCHES if one.low() > 0.5 else _step(one._way / TurnedSoldier.STEPS.run * TAU, one._clip == "run") if runs else STAGGERS
	var ways := [95.0, 80.0, 70.0, 50.0] if runs else [60.0, 15.0, 40.0, -10.0]
	figure.doll.bend(pose)
	return {shape = figure.shape_now(pose, ways.map(func(way: float) -> float: return deg_to_rad(way))), speed = (RUNS if one._clip == "run" else WALKS) if runs else 0.0}


## In the middle of a step. `turn` is how far along in it, from 0 to TAU.
static func _step(turn: float, runs: bool) -> Array:
	var wide := 36.0 if runs else 20.0
	var pose := [0, 14 if runs else 3, 4 if runs else 0]
	for leg in 2:
		var thigh := -wide * sin(turn + PI * leg) - (10.0 if runs else 2.0)
		var shin := thigh + (50.0 if runs else 24.0) * maxf(0.0, -cos(turn + PI * leg)) + 6.0
		pose.append_array([thigh, shin, shin * 0.6])
	return pose
