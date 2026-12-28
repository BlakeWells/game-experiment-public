class_name ItemWheel
extends RefCounted
## The ring of choices around an item. Point at a part and click, or hold the right button, move and let go.

const INNER := 21.0
const OUTER := 42.0
## Room the ring and its words need on each side.
const ROOM := Vector2(136, 66)

var middle := Vector2.ZERO
var item: Item
## Each is [words, what to do].
var choices: Array = []
var _opened_at := Vector2.ZERO


func _init(what: Item, all: Array, at: Vector2, within: Rect2) -> void:
	item = what
	choices = all
	middle = at.clamp(within.position + ROOM, within.end - ROOM).floor()
	_opened_at = at


## The number of the choice pointed at, or -1.
func over(at: Vector2) -> int:
	var away := at - middle
	if away.length() < INNER or away.length() > OUTER + 16.0:
		for i in choices.size():
			if _plate(i).has_point(at):
				return i
		return -1
	return int(fposmod(away.angle() + PI / 2.0 + _part() / 2.0, TAU) / _part()) % choices.size()


## True once the mouse has clearly moved since the ring opened, so letting go is meant as a choice.
func has_moved(at: Vector2) -> bool:
	return at.distance_to(_opened_at) > 12.0


## Where to point for a choice.
func spot_of(words: String) -> Vector2:
	for i in choices.size():
		if choices[i][0] == words:
			return middle + _way(i) * (INNER + OUTER) / 2.0
	return Vector2(-1, -1)


## `on` is a screen with `_write` and `_picture`.
func draw(on: Variant, pointer: Vector2) -> void:
	var chosen := over(pointer)
	on.draw_circle(middle, OUTER + 2.0, Color(0.03, 0.035, 0.045, 0.96))
	for i in choices.size():
		var ring := PackedVector2Array()
		var from := i * _part() - PI / 2.0 - _part() / 2.0 + 0.04
		var to := from + _part() - 0.08
		for step in 13:
			ring.append(middle + Vector2.from_angle(lerpf(from, to, step / 12.0)) * OUTER)
		for step in 13:
			ring.append(middle + Vector2.from_angle(lerpf(to, from, step / 12.0)) * INNER)
		on.draw_colored_polygon(ring, BagScreen.GOOD if i == chosen else Color("2b3038"))
		var plate := _plate(i)
		on.draw_rect(plate, Color(0.03, 0.035, 0.045, 0.96))
		on.draw_rect(plate, BagScreen.GOOD if i == chosen else BagScreen.LINE, false, 1.0)
		on._write(plate.position + Vector2(5, 11), choices[i][0], BagScreen.INK if i == chosen else BagScreen.DIM)
	on._picture(item, Rect2(middle - Vector2(20, 20), Vector2(40, 40)), false)


func _part() -> float:
	return TAU / choices.size()


func _way(i: int) -> Vector2:
	return Vector2.from_angle(i * _part() - PI / 2.0)


## The words sit just outside their part of the ring.
func _plate(i: int) -> Rect2:
	var way := _way(i)
	var wide := BagScreen.FONT.get_string_size(choices[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 10.0
	var at := middle + way * (OUTER + 6.0)
	var side := 0.5 if absf(way.x) < 0.2 else (0.0 if way.x > 0.0 else 1.0)
	return Rect2(floorf(at.x - wide * side), floorf(at.y - 8.0 + way.y * 6.0), wide, 15)
