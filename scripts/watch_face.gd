class_name WatchFace
extends Control
## The time in the corner of the screen, only there while a watch is worn. The line under the
## numbers fills up once every minute of the game.

const FACE := Vector2(62, 27)
const DIGIT := Vector2(8, 14)
const CASE := Color("23262b")
const EDGE := Color("5b626c")
const GLASS := Color("8fa3a0")
const INK := Color("161b1c")
const PALE := Color(0.09, 0.11, 0.11, 0.1)
## Which strokes make each digit: top, upper left, upper right, middle, lower left, lower right, bottom.
const STROKES := ["1110111", "0010010", "1011101", "1011011", "0111010", "1101011", "1101111", "1010010", "1111111", "1111011"]

var _hour := 0.0
var _alarm := false


## `corner` is the top right of the screen.
func show_time(clock: DayClock, watch: Item, shown: bool, corner: Vector2, zoom: float) -> void:
	visible = watch != null and shown
	_alarm = watch != null and (watch.alarm_on or watch.ringing > 0.0)
	_hour = clock.hour
	scale = Vector2.ONE * zoom
	position = (corner - Vector2(FACE.x + 12.0, -10.0) * zoom).round()
	queue_redraw()


## Whether a point of the window is on it.
func is_at(point: Vector2) -> bool:
	return visible and Rect2(position, FACE * scale).has_point(point)


func _draw() -> void:
	draw_rect(Rect2(14, -4, 34, FACE.y + 8), CASE) # the strap
	draw_rect(Rect2(Vector2.ZERO, FACE), EDGE)
	draw_rect(Rect2(Vector2.ONE, FACE - Vector2(2, 2)), CASE)
	draw_rect(Rect2(4, 3, FACE.x - 8, FACE.y - 6), GLASS)
	var minutes := _hour * 60.0
	var x := 9.0
	for number: int in [int(_hour) / 10, int(_hour) % 10, int(minutes) % 60 / 10, int(minutes) % 10]:
		_digit(Vector2(x, 5), number)
		x += DIGIT.x + 2.0
		if x == 29.0:
			draw_rect(Rect2(x, 9, 2, 2), INK)
			draw_rect(Rect2(x, 14, 2, 2), INK)
			x += 4.0
	if _alarm: # a small bell
		draw_rect(Rect2(54, 5, 1, 1), INK)
		draw_rect(Rect2(53, 6, 3, 2), INK)
		draw_rect(Rect2(52, 8, 5, 1), INK)
	draw_rect(Rect2(9, 21, 42, 1), PALE)
	draw_rect(Rect2(9, 21, floorf(42.0 * fmod(minutes, 1.0)), 1), INK)


func _digit(at: Vector2, number: int) -> void:
	var half := DIGIT.y / 2.0
	var lines := [
		Rect2(1, 0, DIGIT.x - 2, 2), Rect2(0, 1, 2, half - 1), Rect2(DIGIT.x - 2, 1, 2, half - 1),
		Rect2(1, half - 1, DIGIT.x - 2, 2), Rect2(0, half, 2, half - 1), Rect2(DIGIT.x - 2, half, 2, half - 1),
		Rect2(1, DIGIT.y - 2, DIGIT.x - 2, 2),
	]
	for i in lines.size():
		if STROKES[number][i] == "1":
			draw_rect(Rect2(at + lines[i].position, lines[i].size), INK)
