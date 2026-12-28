class_name ParasiteBody
extends Node2D
## How a Parasite looks and moves: one small picture for the body, and thin limbs that are drawn by code. Everything is a set of
## loose points. Alive, springs pull them to where they belong, so the body lags behind, sways and squashes; its feet stay where they
## were set down until the next step. Dead, nothing pulls any more, and the same points fall and slide like a ragdoll.
##
## All spots are in the place, `y` up is negative, and 0 is the floor where it is even. Parasite says what it does, see `Way`.

## What there is to choose from: the picture, which look counts is LOOK. A limb is [where on the body, seen from its middle and
## facing right, how long the upper and lower half are, how far ahead its foot stands, whether it is on the far side].
const LOOKS := {
	"hand": {picture = preload("res://art/parasite_hand.png"), ink = [Color("8c959b"), Color("59636b")], stands = 13.0, thick = 2, limbs = [
		[Vector2(6, 0), 10.0, 12.0, 19.0, true], [Vector2(-3, 1), 10.0, 11.0, -13.0, true],
		[Vector2(9, 2), 9.0, 11.0, 15.0, false], [Vector2(3, 4), 9.0, 11.0, 6.0, false], [Vector2(-5, 4), 9.0, 12.0, -10.0, false], [Vector2(-9, 3), 8.0, 11.0, -18.0, false]]},
	"face": {picture = preload("res://art/parasite_face.png"), ink = [Color("a39d86"), Color("6a6655")], stands = 17.0, thick = 1, limbs = [
		[Vector2(5, 5), 13.0, 16.0, 18.0, true], [Vector2(-3, 6), 13.0, 16.0, 4.0, true], [Vector2(-8, 5), 13.0, 16.0, -14.0, true],
		[Vector2(8, 6), 12.0, 16.0, 13.0, false], [Vector2(1, 8), 12.0, 16.0, -4.0, false], [Vector2(-7, 7), 13.0, 16.0, -20.0, false]]},
	"spine": {picture = preload("res://art/parasite_spine.png"), ink = [Color("b3aa8e"), Color("6f6652")], stands = 10.0, thick = 1, limbs = [
		[Vector2(4, 1), 7.0, 10.0, 12.0, true], [Vector2(-1, 1), 7.0, 10.0, 3.0, true], [Vector2(-5, 1), 7.0, 10.0, -6.0, true], [Vector2(-10, 1), 7.0, 9.0, -15.0, true],
		[Vector2(5, 4), 7.0, 9.0, 10.0, false], [Vector2(1, 4), 7.0, 9.0, 1.0, false], [Vector2(-4, 4), 7.0, 9.0, -8.0, false], [Vector2(-9, 4), 7.0, 9.0, -17.0, false]]},
}
const LOOK := "face"
const EDGE := Color("0b0c0f")

## STANDS on its feet, IN_AIR, HOLDS on to something, LIMP.
enum Way {STANDS, IN_AIR, HOLDS, LIMP}

## The two points of the body are so far apart.
const LONG := 14.0
## How hard the springs pull, and how fast that calms down.
const PULLS := 520.0
const CALMS := 24.0
const FALLS := 900.0
const STEP := 1.0 / 75.0
const ROUNDS := 4
## A foot that is so far from where it belongs is set down anew, in so many seconds and so high.
const STRIDE := 9.0
const STEPS_FOR := 0.075
const LIFTS := 5.0
## Flat under a door it is only so high.
const FLAT := 0.3
## At most so often a second its picture slips, as in mimic.gdshader.
const HZ := 2.6
const SLICES := 4

static var look := LOOK

var way := Way.STANDS
## Where its middle belongs, how it is turned, how fast it moves on by itself, and which way it looks.
var at := Vector2.ZERO
var turn := 0.0
var speed := Vector2.ZERO
var facing := 1.0
## From 0 to 1: pressed to the floor, ready to leap, and how badly its picture slips.
var flat := 0.0
var crouch := 0.0
var torn := 0.15
## How much of it is through the gap already, from 0 to 1.
var gone := 0.0
## What it holds on to: how far around that its limbs reach.
var girth := Vector2(11, 13)
## The floor at x, and the walls and shut doors around it.
var floor_at := func(_x: float) -> float: return 0.0
var space := Vector2(-INF, INF)
## Blood of its own on it, by spots on the picture.
var stains: Array[Vector2] = []

## The front and the back of the body, then a knee and a foot for each limb.
var _at := PackedVector2Array()
var _was := PackedVector2Array()
## By limb: [from, to, seconds left] of a step, or [].
var _steps := []
var _planted := PackedVector2Array()
var _left := 0.0
var _time := randf() * 9.0
var _rests := 0.0


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func limbs() -> Array:
	return LOOKS[look].limbs


## Everything where it belongs at once: it was not seen before.
func place_at(spot: Vector2) -> void:
	at = spot
	var all := limbs()
	_at.resize(2 + all.size() * 2)
	_was.resize(_at.size())
	_planted.resize(all.size())
	_steps.clear()
	_at[0] = spot + _along()
	_at[1] = spot - _along()
	for i in all.size():
		_steps.append([])
		_planted[i] = _rest(i)
		_set_limb(i, _planted[i])
	_was = _at.duplicate()


func middle() -> Vector2:
	return (_at[0] + _at[1]) / 2.0 if _at else at


func angle() -> float:
	return (_at[0] - _at[1]).angle() if facing >= 0.0 else (_at[1] - _at[0]).angle()


func is_at_rest() -> bool:
	return _rests > 0.6


## Something hits it from the side: `push` is a speed.
func be_hit(push: Vector2) -> void:
	for i in _at.size():
		_was[i] -= push * STEP * (1.0 if i > 1 else randf_range(0.6, 1.4))


## From now on nothing holds it up. `push` is what the last shot gave it.
func die(push: Vector2) -> void:
	if way == Way.LIMP:
		return
	way = Way.LIMP
	for i in _at.size():
		_was[i] = _at[i] - (speed * 0.5 + push * randf_range(0.5, 1.2) + Vector2(randf_range(-60, 60), randf_range(-90, 20))) * STEP


func live(delta: float) -> void:
	if _at.size() != 2 + limbs().size() * 2:
		place_at(at)
	_time += delta
	_left = minf(_left + delta, 0.12)
	while _left >= STEP:
		_left -= STEP
		if way == Way.LIMP:
			_falls()
		else:
			_lives()
	queue_redraw()


func _along() -> Vector2:
	return Vector2(LONG / 2.0 * facing, 0.0).rotated(turn)


func _spot_on(root: Vector2) -> Vector2:
	var mid := middle()
	var ahead := (_at[0] - _at[1]).normalized()
	return mid + ahead * root.x + Vector2(-ahead.y, ahead.x) * facing * root.y * lerpf(1.0, FLAT, flat)


func _rest(i: int) -> Vector2:
	var limb: Array = limbs()[i]
	var x: float = at.x + limb[3] * facing * (1.0 + 0.35 * flat + 0.2 * crouch)
	return Vector2(x, floor_at.call(x))


# --- alive -----------------------------------------------------------------------------------------------------------------

func _lives() -> void:
	var goes := at
	if way == Way.STANDS:
		var breath := sin(_time * 5.0) * 0.8
		goes.y -= lerpf(LOOKS[look].stands + breath, 4.0, maxf(flat, crouch * 0.55))
	for i in 2:
		var to := goes + _along() * (1.0 if i == 0 else -1.0)
		var now := (_at[i] - _was[i]) / STEP
		var pull := (to - _at[i]) * PULLS - (now - speed) * CALMS
		_was[i] = _at[i]
		_at[i] += (now + pull * STEP) * STEP
	_keep_length(0, 1, LONG)
	for i in limbs().size():
		match way:
			Way.STANDS: _set_limb(i, _walks(i))
			Way.IN_AIR: _set_limb(i, _trails(i))
			Way.HOLDS: _set_limb(i, _holds(i))


## One foot after the other: those beside a foot in the air have to wait.
func _walks(i: int) -> Vector2:
	var step: Array = _steps[i]
	if step:
		step[2] -= STEP
		var part := 1.0 - maxf(0.0, step[2]) / STEPS_FOR
		var x := lerpf(step[0].x, step[1].x, part)
		if step[2] <= 0.0:
			_steps[i] = []
			_planted[i] = Vector2(step[1].x, floor_at.call(step[1].x))
			return _planted[i]
		return Vector2(x, lerpf(step[0].y, step[1].y, part) - sin(part * PI) * LIFTS * (1.0 - flat * 0.7))
	var rest := _rest(i)
	var off := _planted[i].distance_to(rest)
	var fast := absf(speed.x)
	var turns_with := i % 2 == int(_time * maxf(4.0, fast / 14.0)) % 2
	if off > STRIDE * 3.0 or off > STRIDE and turns_with or fast < 5.0 and off > 3.0 and turns_with:
		var ahead := rest.x + signf(speed.x) * minf(STRIDE * 0.9, fast * STEPS_FOR) + speed.x * STEPS_FOR
		_steps[i] = [_planted[i], Vector2(ahead, floor_at.call(ahead)), STEPS_FOR]
	return _planted[i]


## In a leap its limbs are behind it at first, and reach ahead once it comes down.
func _trails(i: int) -> Vector2:
	var limb: Array = limbs()[i]
	var reach: float = limb[1] + limb[2] - 3.0
	var root := _spot_on(limb[0])
	var back := -speed.normalized()
	var comes_down := smoothstep(-160.0, 120.0, speed.y)
	var fan: float = (i - (limbs().size() - 1) / 2.0) / limbs().size() * 2.2
	var to := back.rotated(fan * 0.5).lerp(Vector2(facing, 0.25).rotated(fan), comes_down).normalized() * reach
	_planted[i] = _at[3 + i * 2].lerp(root + to, 0.22)
	return _planted[i]


## Around whatever it has hold of, always a little busy.
func _holds(i: int) -> Vector2:
	var many := limbs().size()
	var round_ := lerpf(-0.35, 1.35, float(i) / (many - 1)) * PI + sin(_time * 7.0 + i * 1.9) * 0.22
	var to := at + Vector2(cos(round_) * girth.x * facing, sin(round_) * girth.y)
	_planted[i] = _at[3 + i * 2].lerp(to, 0.25)
	return _planted[i]


## The knee goes where both halves of the limb fit, always outwards and up.
func _set_limb(i: int, foot: Vector2) -> void:
	var limb: Array = limbs()[i]
	var root := _spot_on(limb[0])
	var gap := (foot - root).limit_length(limb[1] + limb[2] - 0.5)
	foot = root + gap
	var long := maxf(1.0, gap.length())
	var a := clampf((limb[1] * limb[1] - limb[2] * limb[2] + long * long) / (2.0 * long), -limb[1], limb[1])
	var out := sqrt(maxf(0.0, limb[1] * limb[1] - a * a)) * lerpf(1.0, 0.35, flat)
	var side := Vector2(gap.y, -gap.x) / long
	var wants := Vector2(signf(limb[3]) * facing * 0.7, -1.0) if way == Way.STANDS else root - middle() + Vector2(0, -0.2)
	if side.dot(wants) < 0.0:
		side = -side
	for spot: Array in [[2 + i * 2, root + gap / long * a + side * out], [3 + i * 2, foot]]:
		_was[spot[0]] = _at[spot[0]]
		_at[spot[0]] = spot[1]


# --- dead ------------------------------------------------------------------------------------------------------------------

func _falls() -> void:
	var moves := 0.0
	for i in _at.size():
		var by := (_at[i] - _was[i]) * 0.992
		moves = maxf(moves, by.length() / STEP)
		_was[i] = _at[i]
		_at[i] += by.limit_length(900.0 * STEP) + Vector2(0.0, FALLS * STEP * STEP)
	_rests = _rests + STEP if moves < 16.0 else 0.0
	if _rests > 0.6:
		_was = _at.duplicate()
		return
	var all := limbs()
	for turn_ in ROUNDS:
		_keep_length(0, 1, LONG)
		for i in all.size():
			var limb: Array = all[i]
			var root := _spot_on(limb[0])
			var knee := _at[2 + i * 2]
			var gap := knee - root
			var off: Vector2 = gap * (1.0 - limb[1] / maxf(0.1, gap.length()))
			_at[2 + i * 2] -= off * 0.85
			for k in 2: # the body feels it a little
				_at[k] += off * 0.075
			_keep_length(2 + i * 2, 3 + i * 2, limb[2])
			# Dead limbs curl up towards the belly.
			var belly := middle() + Vector2(0, 5)
			_at[3 + i * 2] += (belly - _at[3 + i * 2]).limit_length(0.12)
		for i in _at.size():
			_keep_out(i, turn_ == ROUNDS - 1)


func _keep_length(a: int, b: int, long: float) -> void:
	var gap := _at[b] - _at[a]
	var now := gap.length()
	if now < 0.01:
		gap = Vector2(0.1, 0.0)
		now = 0.1
	gap *= (now - long) / now / 2.0
	_at[a] += gap
	_at[b] -= gap


func _keep_out(i: int, last: bool) -> void:
	var thick := 5.0 if i < 2 else 1.0
	var spot := _at[i]
	if spot.x < space.x + thick or spot.x > space.y - thick:
		spot.x = clampf(spot.x, space.x + thick, space.y - thick)
		_was[i].x = lerpf(spot.x, _was[i].x, 0.3)
	var ground: float = floor_at.call(spot.x) - thick
	if spot.y >= ground:
		var fast := (spot - _was[i]) / STEP
		spot.y = ground
		if last:
			_was[i] = spot - Vector2(move_toward(fast.x, 0.0, 900.0 * STEP + 0.25 * maxf(0.0, fast.y - 20.0)), -maxf(0.0, fast.y - 60.0) * 0.28) * STEP
	_at[i] = spot


# --- to be saved -------------------------------------------------------------------------------------------------------------

func shape() -> Array:
	return Array(_at).map(func(spot: Vector2) -> Array: return [roundf(spot.x), roundf(spot.y)])


func lie_as(kept: Array) -> void:
	_at.resize(kept.size())
	for i in kept.size():
		_at[i] = Vector2(kept[i][0], kept[i][1])
	_was = _at.duplicate()
	way = Way.LIMP
	_rests = 1.0


# --- the picture -------------------------------------------------------------------------------------------------------------

## How far a part of it has slipped right now. It holds still between two jumps.
func _slips(number: float) -> Vector2:
	var dice := fposmod(sin(floorf(_time * HZ) * 12.9 + number * 78.2) * 437.5, 1.0)
	if dice > 0.25 + 0.5 * torn or torn <= 0.02:
		return Vector2.ZERO
	return Vector2(roundf((fposmod(dice * 13.0, 1.0) - 0.5) * 12.0 * torn), roundf((fposmod(dice * 29.0, 1.0) - 0.5) * 4.0 * torn))


func _draw() -> void:
	if _at.is_empty() or gone > 0.97:
		return
	draw_set_transform(Vector2.ZERO)
	var all := limbs()
	for i in all.size():
		if all[i][4]:
			_draw_limb(i)
	var picture: Texture2D = LOOKS[look].picture
	var size := picture.get_size()
	var mid := middle().round()
	var tall := lerpf(1.0, FLAT, flat) * lerpf(1.0, 0.8, crouch) * (1.0 - gone * 0.8)
	var wide := (facing if facing else 1.0) * (1.0 - gone * 0.6)
	var high := size.y / SLICES
	for i in SLICES:
		draw_set_transform(mid + _slips(i + 20.0), snappedf(angle(), PI / 16.0), Vector2(wide, tall))
		draw_texture_rect_region(picture, Rect2(-size.x / 2.0, -size.y / 2.0 + i * high, size.x, high), Rect2(0, i * high, size.x, high))
	draw_set_transform(mid, snappedf(angle(), PI / 16.0), Vector2(wide, tall))
	for stain in stains:
		draw_rect(Rect2(stain, Vector2(3, 2)), Color("1a0d12"))
		draw_rect(Rect2(stain + Vector2(1, 1), Vector2(1, 3)), Color("3a1219"))
	for i in all.size():
		if not all[i][4]:
			_draw_limb(i)
	draw_set_transform(Vector2.ZERO)


func _draw_limb(i: int) -> void:
	var limb: Array = limbs()[i]
	var data: Dictionary = LOOKS[look]
	var slips := _slips(i + 1.0) * 0.6
	var root := (_spot_on(limb[0]) + slips).round()
	var knee := (_at[2 + i * 2] + slips).round()
	var foot := (_at[3 + i * 2] + slips).round()
	if gone > 0.0: # drawn in after the body
		var mid := middle()
		root = root.lerp(mid, gone).round()
		knee = knee.lerp(mid, gone).round()
		foot = foot.lerp(mid, gone).round()
	var ink: Color = data.ink[1] if limb[4] else data.ink[0]
	var thick: int = data.thick
	_line(root, knee, thick + 2, EDGE)
	_line(knee, foot, thick + 1, EDGE)
	_line(root, knee, thick, ink)
	draw_rect(Rect2(knee - Vector2(1, 1), Vector2(2, 2)), ink.lightened(0.12)) # the joint is thicker
	_line(knee, foot, 1, ink.darkened(0.12))


## Pixel for pixel, so that thin limbs never fall apart.
func _line(from: Vector2, to: Vector2, thick: int, ink: Color) -> void:
	var gap := to - from
	var many := int(maxf(absf(gap.x), absf(gap.y)))
	var off := Vector2.ONE * floorf((thick - 1) / 2.0)
	for i in many + 1:
		draw_rect(Rect2((from + gap * (float(i) / maxi(many, 1))).round() - off, Vector2(thick, thick)), ink)
