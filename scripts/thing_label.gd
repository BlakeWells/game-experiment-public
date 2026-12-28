class_name ThingLabel
extends Control
## The small label that says what E and R do, with a thin line down to the very thing it is about.
## Everything is drawn in whole pixels, in the same look as the bag. It stays faint on purpose: looking
## closely is what makes things clear.

const FONT := preload("res://art/pixel_font.fnt")
const ROW := 13.0
const DOTS := 6.0
const FAINT := 0.62
const CLEAR := 0.95
const DASH := 3
const SPACE := 3

## Which of the things in reach this is, and how many there are.
var index := 0
var count := 1
## Easier to read, because the mouse is on it.
var clear := false
var _lines: Array = []
var _box := Rect2()
var _mark := Vector2.INF
var _bend := 0.0


## `lines` holds pairs of a key and what it does. `mark` is the thing and `bend` where the line comes
## down and the label starts, both in the window. The label grows to the left or to the right of it.
func point(lines: Array, mark: Vector2, bend: Vector2, to_right: bool) -> void:
	_mark = (mark / scale).floor()
	_bend = floorf(bend.x / scale.x)
	var whole := _measure(lines)
	_place(lines, Vector2(_bend - 4.0 if to_right else _bend + 5.0 - whole.x, floorf(bend.y / scale.y) - whole.y))
	_bend = clampf(_bend, _box.position.x + 1.0, _box.end.x - 2.0)


## In the middle right above somebody's head, which needs no line.
func hang_over(lines: Array, head: Vector2) -> void:
	_mark = Vector2.INF
	var whole := _measure(lines)
	_place(lines, (head / scale - Vector2(whole.x / 2.0, whole.y)).floor())


## Without a line, for things that have no place in the room.
func rest_at(lines: Array, at: Vector2) -> void:
	_mark = Vector2.INF
	index = 0
	count = 1
	_place(lines, (at / scale).floor())


func _measure(lines: Array) -> Vector2:
	var wide := 0.0
	for line: Array in lines:
		wide = maxf(wide, FONT.get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	return Vector2(ceilf(wide) + (21.0 if lines[0][0] != "" else 9.0), lines.size() * ROW + 3.0 + (DOTS if count > 1 else 0.0))


func _place(lines: Array, at: Vector2) -> void:
	_lines = lines
	var whole := _measure(lines)
	var room := (get_viewport_rect().size / scale).floor() - whole - Vector2(4, 4)
	_box = Rect2(at.clamp(Vector2(4, 4), room.max(Vector2(4, 4))), whole)
	visible = true
	queue_redraw()


func _draw() -> void:
	var ink := CLEAR if clear else FAINT
	if _mark != Vector2.INF:
		_draw_line(Vector2.ONE, Color(0, 0, 0, 0.3))
		_draw_line(Vector2.ZERO, Color(BagScreen.INK, ink * 0.7))
	draw_rect(_box, Color(BagScreen.FILL, 0.6 if clear else 0.4))
	var at := _box.position + Vector2(3, 2)
	if count > 1:
		for i in count:
			draw_rect(Rect2(at + Vector2(1 + i * 5, 1), Vector2(3, 3)), Color(BagScreen.INK if i == index else BagScreen.LINE, ink))
		at.y += DOTS
	for line: Array in _lines:
		if line[0] == "": # too far away to touch
			draw_string(FONT, at + Vector2(2, 9), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.INK, ink))
			at.y += ROW
			continue
		draw_rect(Rect2(at, Vector2(11, 11)), Color(BagScreen.INK, 0.1))
		if line[0] == "mouse": # its right button
			draw_rect(Rect2(at + Vector2(2, 1), Vector2(7, 9)), Color(BagScreen.INK, ink * 0.45))
			draw_rect(Rect2(at + Vector2(6, 1), Vector2(3, 4)), Color(BagScreen.INK, ink))
			draw_rect(Rect2(at + Vector2(5, 1), Vector2(1, 5)), Color(BagScreen.FILL, ink))
		else:
			var wide := FONT.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(FONT, at + Vector2(ceilf((11.0 - wide) / 2.0), 9), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.INK, ink))
		draw_string(FONT, at + Vector2(15, 9), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.INK, ink))
		at.y += ROW


## Down from the label, across to the thing, and a small bracket around the spot.
func _draw_line(off: Vector2, color: Color) -> void:
	var side := signf(_bend - _mark.x)
	var foot := _mark.y if absf(_bend - _mark.x) > 5.0 else _mark.y - 5.0
	# Dashes are counted from the thing, so they do not crawl while the label moves.
	for y in range(int(_box.end.y), int(foot)):
		if posmod(int(foot) - y, DASH + SPACE) < DASH:
			draw_rect(Rect2(Vector2(_bend, y) + off, Vector2.ONE), color)
	if absf(_bend - _mark.x) > 5.0:
		for x in range(int(minf(_bend, _mark.x + side * 5.0)), int(maxf(_bend, _mark.x + side * 5.0)) + 1):
			if posmod(int(x - _mark.x), DASH + SPACE) < DASH:
				draw_rect(Rect2(Vector2(x, _mark.y) + off, Vector2.ONE), color)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := _mark + Vector2(x, y) * 4.0 + off
			draw_rect(Rect2(corner, Vector2.ONE), color)
			draw_rect(Rect2(corner - Vector2(x, 0), Vector2.ONE), color)
			draw_rect(Rect2(corner - Vector2(0, y), Vector2.ONE), color)
	draw_rect(Rect2(_mark + off, Vector2.ONE), color)
