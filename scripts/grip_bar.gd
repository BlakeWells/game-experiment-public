class_name GripBar
extends Control
## Something is on the survivor's face, or all around them: E and Q in turns get it off, see Parasites.wriggle. Between the two keys is how far
## they are, below that the time they have left. The key that is next stands up, the other one is pressed in. Nothing in here blinks.

const WIDE := 92.0
const HIGH := 8.0
const KEY_BOX := 17.0
const INK := Color("e6dfd2")
const EDGE := Color("0c0d10")
const FULL := Color("b9382f")
const LOST := Color("4a1a18")
const TIME := Color("9aa3a6")

var _amount := 0.0
var _left := 1.0
var _next := 0


## `at` is the point on screen that it goes above.
func show_grip(all: Parasites, at: Vector2, zoom: float) -> void:
	var now := all.wriggles()
	visible = not now.is_empty()
	if not visible:
		return
	_amount = lerpf(_amount, clampf(now[0], 0.0, 1.0), 0.45)
	_left = clampf(now[1], 0.0, 1.0)
	_next = KEY_Q if all._last_key == KEY_E else KEY_E
	scale = Vector2.ONE * zoom
	position = (at - Vector2(WIDE / 2.0, 0) * zoom).round()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1, -1, WIDE + 2, HIGH + 2), EDGE)
	draw_rect(Rect2(0, 0, WIDE, HIGH), LOST)
	var full := roundf(WIDE * _amount)
	draw_rect(Rect2(0, 0, full, HIGH), FULL)
	draw_rect(Rect2(0, 0, full, 2), FULL.lightened(0.25))
	for i in range(1, 4):
		draw_rect(Rect2(roundf(WIDE * i / 4.0), 0, 1, HIGH), Color(EDGE, 0.55))
	draw_rect(Rect2(0, HIGH + 3, WIDE, 2), Color(EDGE, 0.8))
	draw_rect(Rect2(0, HIGH + 3, roundf(WIDE * _left), 2), TIME)
	_key(Vector2(-KEY_BOX - 6, (HIGH - KEY_BOX) / 2.0), "E", _next == KEY_E)
	_key(Vector2(WIDE + 6, (HIGH - KEY_BOX) / 2.0), "Q", _next == KEY_Q)


func _key(at: Vector2, letter: String, is_next: bool) -> void:
	at = at.round() + Vector2(0, 0 if is_next else 3)
	if is_next:
		draw_rect(Rect2(at + Vector2(0, 3), Vector2(KEY_BOX, KEY_BOX)), Color("6b655b"))
	draw_rect(Rect2(at, Vector2(KEY_BOX, KEY_BOX)), INK if is_next else INK.darkened(0.45))
	var wide := ThingLabel.FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(ThingLabel.FONT, at + Vector2(ceilf((KEY_BOX - wide) / 2.0), 12), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, EDGE)
