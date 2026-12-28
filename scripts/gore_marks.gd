class_name GoreMarks
extends Node2D
## What a kill by a convert leaves in a place, for good: drops all over the floor and the wall, blood that ran down there, pools,
## guts, and whatever was torn off. Scars keeps it, see Scars.gore: [hour, specks, runs, pools, guts, skull, legs]. Everything
## is counted in the place. There are two of these for each kill: one for all that is flat, behind whatever stands there, and one
## for what lies on top.

enum {HOUR, SPECKS, RUNS, POOLS, GUTS, SKULL, LEGS}
## No more drops than this from one kill.
const MOST_SPECKS := 420
const MOST_RUNS := 26
## How fast blood runs down a wall, and how flat a pool is.
const RUNS_AT := 9.0
const FLAT := 5.0
## Guts: the edge, in the shade, the tube, where light falls on it, and wet.
const GUT := [Color("1e070a"), Color("55191d"), Color("8a3536"), Color("b2605a"), Color("f0c8b8")]
const EDGE_AHEAD := 4
const SKULL_ART := [".bbbbbb..", "bbbbbbbb.", "bbbbbbbbb", "brrbbrrbb", "brrbbrrbb", ".bbrbbbb.", ".bbbbbb..", ".brbrbr..", ".rbrbrb.."]

var of: Array
var with: GoreMarks
var _is_flat := true
var _traces: Traces
var _legs: Sprite2D


static func nothing(hour: float) -> Array:
	return [hour, [], [], [], [], [], []]


func _init(gore: Array, is_flat: bool, traces: Traces) -> void:
	of = gore
	_is_flat = is_flat
	_traces = traces
	visibility_layer = PixelRenderer.ART
	if not is_flat:
		z_index = 1
		show_legs()


## Somebody's legs lie there: [look, x, mirrored]. A body as any other, see Corpse.lie_down.
func show_legs() -> void:
	if of[LEGS].is_empty() or _legs:
		return
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	var left := KillFigure.left_of(ShotLook.read(of[LEGS][0]).about, "legs")
	_legs = Sprite2D.new()
	_legs.texture = left.picture
	_legs.flip_h = of[LEGS][2]
	_legs.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	_legs.position = Vector2(of[LEGS][1], of[LEGS][3] - left.picture.get_height() / 2.0)
	if left.picture.get_width() % 2:
		_legs.position.x += 0.5
	add_child(_legs)


func _process(delta: float) -> void:
	if not _is_flat:
		set_process(false)
		return
	var moves := false
	for run: Array in of[RUNS]: # [x, y, how long, how long in the end, how wide]
		if run[2] < run[3]:
			run[2] = minf(run[2] + RUNS_AT * delta * (0.4 + 0.6 * fposmod(run[0] * 0.37, 1.0)), run[3])
			moves = true
	for pool: Array in of[POOLS]: # [x, y, radius, how much it grows in a second, radius in the end]
		if pool[2] < pool[4]:
			pool[2] = minf(pool[2] + pool[3] * delta, pool[4])
			moves = true
	if moves:
		queue_redraw()
	else:
		set_process(false)


## Guts have run out in front of whoever lies there. `with` is the other one of the two.
func lies_on_top() -> void:
	if get_parent() and with:
		get_parent().move_child.call_deferred(with, -1)
		with.queue_redraw()
		if with.of[GUTS]: # or the floor shines through them
			with.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER


## Something is new. It runs and grows by itself from there.
func changed() -> void:
	if _legs and of[LEGS].is_empty(): # somebody has cleaned up
		_legs.queue_free()
		_legs = null
	set_process(true)
	queue_redraw()


func _draw() -> void:
	var dry := Color.WHITE.lerp(Scars.DRY, clampf((_traces.now() - of[HOUR]) / Scars.DRIES, 0.0, 1.0))
	var red := KillFigure.RED.map(func(one: Color) -> Color: return one * dry)
	if not _is_flat:
		for line: PackedVector2Array in of[GUTS]:
			draw_gut(self, line, dry)
		if of[SKULL]:
			draw_skull(self, of[SKULL][0], dry)
		return
	for pool: Array in of[POOLS]:
		for y in range(-int(FLAT), int(FLAT) + 1):
			var wide := int(pool[2] * sqrt(maxf(0.0, 1.0 - y * y / (FLAT * FLAT + 1.0))) + 2.0 * sin(y * 2.3 + pool[0]))
			if wide > 0:
				draw_rect(Rect2(pool[0] - wide, pool[1] + y, wide * 2, 1), red[1])
				if wide > 9 and absi(y) < 3:
					draw_rect(Rect2(pool[0] - wide + 5, pool[1] + y, wide * 2 - 10, 1), red[2])
	for run: Array in of[RUNS]:
		draw_rect(Rect2(run[0], run[1], run[4], roundf(run[2])), red[1])
		draw_rect(Rect2(run[0], run[1] + roundf(run[2]) - 1.0, run[4], 2), red[2])
	for speck: Array in of[SPECKS]: # [x, y, wide, high, color]
		draw_rect(Rect2(speck[0], speck[1], speck[2], speck[3]), red[speck[4]])


## A piece of gut along these spots: a thick wet tube, pinched here and there. Where it lies
## over itself the later part has a dark edge, so that one sees the loops.
static func draw_gut(on: CanvasItem, line: PackedVector2Array, tint := Color.WHITE) -> void:
	var curve := PackedVector2Array()
	for i in line.size() - 1:
		for k in 3:
			curve.append(line[i].lerp(line[i + 1], k / 3.0).round())
	var colors := GUT.map(func(one: Color) -> Color: return one * tint)
	for i in curve.size() + EDGE_AHEAD:
		if i < curve.size():
			_bead(on, curve[i], 6, colors[0])
		var k := i - EDGE_AHEAD
		if k < 0:
			continue
		var at := curve[k]
		_bead(on, at, 4, colors[1]) # in the shade below
		if k % 8: # and pinched here and there
			on.draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 2)), colors[2])
		if k % 8 in [2, 3, 4, 5]:
			on.draw_rect(Rect2(at - Vector2(1, 2), Vector2(2, 1)), colors[3])
		if k % 16 == 3:
			on.draw_rect(Rect2(at - Vector2(1, 2), Vector2.ONE), colors[4]) # wet


## A round spot, an even number of pixels wide.
static func _bead(on: CanvasItem, at: Vector2, wide: int, color: Color) -> void:
	var from := at - Vector2.ONE * (wide / 2.0)
	on.draw_rect(Rect2(from + Vector2(0, 1), Vector2(wide, wide - 2)), color)
	on.draw_rect(Rect2(from + Vector2(1, 0), Vector2(wide - 2, wide)), color)


static func draw_skull(on: CanvasItem, where: Vector2, tint := Color.WHITE) -> void:
	var from := where.round() - Vector2(5, 5)
	for y in SKULL_ART.size():
		for x in SKULL_ART[y].length():
			if SKULL_ART[y][x] != ".":
				on.draw_rect(Rect2(from + Vector2(x, y), Vector2.ONE), (KillFigure.RED[1] if SKULL_ART[y][x] == "r" else (KillFigure.RED[3] if (x * 7 + y * 5) % 6 == 0 else KillFigure.BONE[1])) * tint)
