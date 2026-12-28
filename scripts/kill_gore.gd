class_name KillGore
extends Node2D
## Blood in the air during a kill by a convert, guts that hang and drag, and a skull that rolls. Everything is counted in the stage
## of ConvertKill, where the floor below their feet is at 0. Whatever lands stays there for good: on the floor around them, and
## on the wall behind them, where it runs down. See GoreMarks.

const WEIGHT := 520.0
## How much of it flies against the wall instead of falling on the floor, and after how many seconds it gets there.
const AT_WALL := 0.3
const GETS_THERE := Vector2(0.06, 0.4)
## How many of the drops on a wall run down, and how far.
const RUNS := 0.16
const RUNS_FOR := Vector2(6.0, 46.0)
## How finely one picture is divided for the guts, so that they hold together at any speed.
const LONGEST := 1.0 / 50.0

## Guts do not lie there like a rope: they slide into loops over each other, this wide and deep, in a heap that is higher in the
## middle. So much of the way there in each step.
const LOOPS := Vector2(10.0, 4.8)
const HEAPS := 5.0
const COILS := 0.09
const SETTLES := 24
## So far in front of the line of their feet, and how it is drawn then.
const NEARER := 10.0
const IN_FRONT := 4
## So far all the loops of one piece reach, next to how long it is.
const REACHES := 0.17

## Each is [where, how fast, size, color, where it lands, seconds until it is on the wall or INF].
var drops := []
var ropes := []
## [where, how fast], or empty.
var skull := []
var soaked: Soaked
var _marks: GoreMarks
var _level: Level
var _dice: RandomNumberGenerator
## The rows of the floor in which something can lie, and the lowest one of the wall.
var _floor := Vector2(-20, 20)
var _wall := -24.0


func _init(level: Level, marks: GoreMarks, dice: RandomNumberGenerator) -> void:
	_level = level
	_marks = marks
	_dice = dice
	visibility_layer = PixelRenderer.ART
	z_index = 1
	add_to_group("alive")


## Call it once the stage has its place.
func settle() -> void:
	var ground: float = (get_parent() as Node2D).position.y
	_floor = Vector2(_level.floor_top + 3.0, _level.floor_bottom - 3.0) - Vector2.ONE * ground
	_wall = _level.floor_top - 2.0 - ground


func spray(at: Vector2, way: Vector2, much: int, wide := 0.5) -> void:
	for i in much:
		var to_wall: bool = _dice.randf() < AT_WALL and not _level.outdoors
		drops.append([at + Vector2(_dice.randf_range(-2, 2), _dice.randf_range(-2, 2)), way.rotated(_dice.randf_range(-wide, wide)) * _dice.randf_range(0.35, 1.1), _dice.randi_range(1, 3), _dice.randi_range(1, 3),
			_somewhere_near(), _dice.randf_range(GETS_THERE.x, GETS_THERE.y) if to_wall else INF])


## A row of the floor, mostly near their feet.
func _somewhere_near() -> float:
	return clampf(_dice.randfn(6.0, 8.0), _floor.x, _floor.y)


## All around whoever lies or stands there, as when something heavy falls into it.
func ring(x: float, much: int, wide := 150.0) -> void:
	for i in much:
		var fast := _dice.randf_range(0.2, 1.0) * wide * (1.0 if i % 2 else -1.0)
		drops.append([Vector2(x + _dice.randf_range(-24, 24), -3.0), Vector2(fast, _dice.randf_range(-130, -30)), _dice.randi_range(1, 3), _dice.randi_range(1, 3), _somewhere_near(), INF])


func pool(x: float, grows: float, most: float) -> void:
	var at := to_place(Vector2(x, 8.0))
	_marks.of[GoreMarks.POOLS].append([roundf(at.x), roundf(at.y), 3.0, grows, most])
	soaked.pool(_level, roundf(at.x), roundf(at.y), 0.0, most)
	_marks.changed()


## A piece of gut from one spot to another. Both are callables that say where they are, or invalid when that end is loose.
func rope(from: Callable, to: Callable, long: float, bits := 14) -> Dictionary:
	var spots := []
	for i in bits:
		var spot: Vector2 = (from.call() as Vector2).lerp(to.call() if to.is_valid() else from.call() + Vector2(0, 4), float(i) / (bits - 1))
		spots.append([spot, spot])
	var one := {from = from, to = to, step = long / (bits - 1), spots = spots, coil = coil(bits, long / (bits - 1), _dice), heap = NAN}
	ropes.append(one)
	return one


## How a piece lies there, around its middle. Its floor is at 0.
static func coil(bits: int, step: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var lies := PackedVector2Array()
	var turn := dice.randf() * TAU
	var way := 1.0 if dice.randf() < 0.5 else -1.0
	var around := 1.0 if dice.randf() < 0.5 else -1.0
	var wide := 1.0
	for i in bits:
		if i % 9 == 0:
			wide = dice.randf_range(0.6, 1.25)
			around = -around if dice.randf() < 0.3 else around
		var part := float(i) / maxi(1, bits - 1) - 0.5
		var x := part * bits * step * REACHES * way + LOOPS.x * wide * cos(turn)
		lies.append(Vector2(x, NEARER + LOOPS.y * wide * sin(turn) - HEAPS * exp(-x * x / 200.0) * (0.5 + part)))
		turn += around * step / (LOOPS.x * wide * 0.72)
	return lies


func to_place(spot: Vector2) -> Vector2:
	return (get_parent() as Node2D).transform * spot


func live(delta: float) -> void:
	var was := drops.size()
	for one: Array in drops:
		one[1].y += WEIGHT * delta
		one[0] += one[1] * delta
		one[5] -= delta
		if one[5] <= 0.0 and one[0].y < _wall:
			_hits_wall(one)
		elif one[0].y >= one[4] and one[1].y > 0.0:
			_lands(one)
	drops = drops.filter(func(one: Array) -> bool: return one[2] > 0)
	if drops.size() < was:
		_marks.changed()
	var steps := ceili(delta / LONGEST)
	if ropes and ropes.all(func(one: Dictionary) -> bool: return not one.to.is_valid()):
		visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
		z_index = IN_FRONT # nobody holds them any more: they lie before the body, as they stay
	for i in steps if ropes else 0:
		_swing(delta / steps)
	if skull:
		skull[1].y += WEIGHT * delta
		skull[0] += skull[1] * delta
		if skull[0].y > 2.0:
			skull[0].y = 2.0
			skull[1] = Vector2(skull[1].x * maxf(0.0, 1.0 - 2.0 * delta), -absf(skull[1].y) * 0.35 if absf(skull[1].y) > 40.0 else 0.0)
	queue_redraw()


## The faster it came, the longer it is drawn out.
func _lands(drop: Array) -> void:
	var at := to_place(Vector2(drop[0].x, drop[4])).round()
	var specks: Array = _marks.of[GoreMarks.SPECKS]
	if specks.size() < GoreMarks.MOST_SPECKS and at.x > _level.walk_from - 16.0 and at.x < _level.walk_to + 16.0:
		specks.append([at.x, at.y, drop[2] + mini(4, int(absf(drop[1].x) / 45.0)), 2 if drop[2] > 2 and _dice.randf() < 0.4 else 1, mini(drop[3], 2)])
		_soaks(specks[-1], true)
	drop[2] = 0


func _hits_wall(drop: Array) -> void:
	var at := to_place(drop[0]).round()
	drop[2] = -absi(drop[2])
	if at.x < _level.walk_from or at.x > _level.walk_to or at.y < _level.ceiling + 4.0 or Scars._is_glass(_level, at):
		return
	var specks: Array = _marks.of[GoreMarks.SPECKS]
	if specks.size() < GoreMarks.MOST_SPECKS:
		specks.append([at.x, at.y, -drop[2], maxi(1, -drop[2] - _dice.randi() % 2), mini(drop[3], 2)])
		_soaks(specks[-1], false, _dice.randf_range(RUNS_FOR.x, RUNS_FOR.y) if _dice.randf() < RUNS else 0.0)
	var runs: Array = _marks.of[GoreMarks.RUNS]
	if _dice.randf() < RUNS and runs.size() < GoreMarks.MOST_RUNS:
		runs.append([at.x, at.y, 1.0, minf(_dice.randf_range(RUNS_FOR.x, RUNS_FOR.y), _level.floor_top - at.y), 1 + _dice.randi() % 2])


## Whatever stands or lies there gets it too.
func _soaks(speck: Array, on_floor: bool, runs := 0.0) -> void:
	soaked.hit_by(_level, Vector2(speck[0], speck[1]), Vector2(speck[2], speck[3]), speck[4], on_floor, runs)


func _swing(delta: float) -> void:
	for one: Dictionary in ropes:
		var spots: Array = one.spots
		var down := 0
		var middle := 0.0
		for spot: Array in spots:
			if spot[0].y > 0.0:
				middle += spot[0].x
				down += 1
		if down:
			one.heap = middle / down if is_nan(one.heap) else lerpf(one.heap, middle / down, 0.05)
		var lie := []
		for i in spots.size():
			lie.append(false)
			var spot: Array = spots[i]
			var was: Vector2 = spot[0]
			spot[0] += (spot[0] - spot[1]) * 0.93 + Vector2(0, WEIGHT * delta * delta)
			spot[1] = was
			var lies: Vector2 = one.coil[i]
			if down > 3 and spot[0].y > lies.y - 8.0:
				spot[0] = Vector2(lerpf(was.x, one.heap + lies.x, COILS), lerpf(was.y, lies.y, COILS * 2.0))
				spot[1] = spot[0]
				lie[i] = true
			elif spot[0].y > lies.y:
				spot[0].y = lies.y
		for turn in 9:
			if one.from.is_valid():
				spots[0][0] = one.from.call()
			if one.to.is_valid():
				spots[-1][0] = one.to.call()
			for i in spots.size() - 1:
				if lie[i] and lie[i + 1]:
					continue
				var gap: Vector2 = spots[i + 1][0] - spots[i][0]
				var by: Vector2 = gap * (0.5 * (1.0 - one.step / maxf(gap.length(), 0.01)))
				spots[i][0] += by
				spots[i + 1][0] -= by


## It is over: what still hangs or flies lies there from now on.
func stays() -> void:
	for one: Array in drops:
		_lands(one)
	drops.clear()
	if ropes.any(func(one: Dictionary) -> bool: return one.spots.any(func(spot: Array) -> bool: return spot[0].y < 0.0)): # what still hangs comes down
		for one: Dictionary in ropes:
			one.from = Callable()
			one.to = Callable()
		for i in SETTLES:
			_swing(LONGEST)
	for one: Dictionary in ropes:
		_marks.of[GoreMarks.GUTS].append(PackedVector2Array(one.spots.map(func(spot: Array) -> Vector2: return to_place(Vector2(spot[0].x, clampf(spot[0].y, -14.0, NEARER + LOOPS.y * 1.5))))))
	ropes.clear()
	if skull:
		_marks.of[GoreMarks.SKULL].append(to_place(Vector2(skull[0].x, 2.0)))
		skull = []
	_marks.changed()
	_marks.lies_on_top()


func _draw() -> void:
	for one: Array in drops:
		var way: Vector2 = one[1] * 0.018 # drawn out along its way
		var at: Vector2 = one[0].round()
		draw_rect(Rect2(at, Vector2(mini(one[2], 2), one[2])), KillFigure.RED[one[3]])
		if way.length() > 2.0 and one[2] > 1:
			draw_rect(Rect2((at - way).round(), Vector2(1, 2)), KillFigure.RED[mini(one[3], 2)])
	for one: Dictionary in ropes:
		GoreMarks.draw_gut(self, PackedVector2Array(one.spots.map(func(spot: Array) -> Vector2: return spot[0])))
	if skull:
		GoreMarks.draw_skull(self, skull[0])
