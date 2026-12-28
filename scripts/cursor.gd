class_name Cursor
extends RefCounted
## The mouse, in the look of the game. In a room it is where the attention is: a faint broken ring that
## closes around things that can be used. With the bag or the body open it is the survivor's hand.
## A mouse left alone goes away.

enum Look { NONE, IDLE, FAR, NEAR, GAZE, HAND, GRIP }

const INK := Color("d8d4c8")
const EDGE := Color(0.03, 0.035, 0.045, 0.75)
## Seconds until it goes away in a room.
const LEAVES := 3.0
const SKIN := {"a": Color("d9ad84"), "b": Color("b98a63"), "c": Color("8a6146")}
const HAND := [
	".....a.......",
	"....aab.a....",
	"....aabaab...",
	".a..aabaabaa.",
	"aab.aabaabaab",
	"aab.aabaabaab",
	".aabaaaaaaaab",
	".aabaaaaaaaab",
	"..aaaaaaaaaab",
	"..aaaaaaaaab.",
	"...aaaaaaaab.",
	"...aaaaaaabc.",
	"....aaaaabc..",
	"....aaaaabc..",
]
const GRIP := [
	".............",
	".............",
	".............",
	"...aa.aa.....",
	"..aabaabaaa..",
	".aaabaabaabb.",
	".aabbabbabbab",
	"aabaaaaaaaaab",
	"aabaaaaaaaaab",
	"aaaaaaaaaaab.",
	".aaaaaaaaaab.",
	"..aaaaaaabc..",
	"...aaaaabc...",
	"...aaaaabc...",
]

var look := Look.NONE
var _zoom := 0
var _made := {}


func show_as(wanted: Look, zoom: int) -> void:
	var mode := Input.MOUSE_MODE_HIDDEN if wanted == Look.NONE else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
	if wanted == look and zoom == _zoom:
		return
	look = wanted
	_zoom = zoom
	if look == Look.NONE:
		return
	var key := Vector2i(look, zoom)
	if not _made.has(key):
		_made[key] = _make(look, zoom)
	Input.set_custom_mouse_cursor(_made[key][0], Input.CURSOR_ARROW, _made[key][1])


func _make(which: Look, zoom: int) -> Array:
	var small := Image.create_empty(19, 19, false, Image.FORMAT_RGBA8)
	var tip := Vector2(9, 9)
	match which:
		Look.HAND, Look.GRIP:
			_draw(small, HAND if which == Look.HAND else GRIP, SKIN)
			tip = Vector2(6, 2) if which == Look.HAND else Vector2(7, 7)
		_:
			_draw_ring(small, which)
	_add_edge(small)
	small.resize(19 * zoom, 19 * zoom, Image.INTERPOLATE_NEAREST)
	return [ImageTexture.create_from_image(small), (tip + Vector2(0.5, 0.5)) * zoom]


func _draw(on: Image, rows: Array, colors: Dictionary) -> void:
	for y in rows.size():
		for x: int in rows[y].length():
			if colors.has(rows[y][x]):
				on.set_pixel(x + 1, y + 1, colors[rows[y][x]])


## Four short arcs with a dot. They come together and close the nearer a thing is to being used.
func _draw_ring(on: Image, which: Look) -> void:
	var out: float = {Look.IDLE: 4.0, Look.FAR: 5.5, Look.NEAR: 5.5, Look.GAZE: 0.0}[which]
	var gap: float = {Look.IDLE: 0.62, Look.FAR: 0.4, Look.NEAR: 0.0, Look.GAZE: 1.0}[which]
	var strong: float = {Look.IDLE: 0.55, Look.FAR: 0.75, Look.NEAR: 1.0, Look.GAZE: 0.6}[which]
	for i in 72:
		var turn := TAU * i / 72.0
		if absf(sin(turn * 2.0)) > gap and out > 0.0:
			on.set_pixelv(Vector2i((Vector2(9, 9) + Vector2.from_angle(turn) * out).round()), Color(INK, strong))
	on.set_pixel(9, 9, Color(INK, minf(strong + 0.2, 1.0)))
	if which == Look.NEAR:
		for off: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			on.set_pixelv(Vector2i(9, 9) + off, INK)


## A dark edge keeps it visible on bright walls.
func _add_edge(on: Image) -> void:
	var before := on.duplicate() as Image
	for y in 19:
		for x in 19:
			if before.get_pixel(x, y).a > 0.0:
				continue
			for off: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at := Vector2i(x, y) + off
				if Rect2i(0, 0, 19, 19).has_point(at) and before.get_pixelv(at).a > 0.0:
					on.set_pixel(x, y, Color(EDGE, EDGE.a * before.get_pixelv(at).a))
					break
