class_name SaidList
extends RefCounted
## Everything that was said lately, in full and the newest first, over the boxes of Speech. A click on a box or on the handle
## below them opens it, L does too, and the same again or Esc closes it. The wheel, the arrow keys and the bar on the right scroll. The
## game goes on meanwhile, and what somebody says then comes in at the top.

const WIDE := Vector2(196.0, 330.0)
## What the lines at the left edge and the watch need on both sides, how much of the height it takes at most, and where it begins.
const BESIDE := 165.0
const TALL := 0.62
const TOP := 8.0
const HEAD := 16.0
const PAD := 7.0
const ROW := 11.0
const GAP := 5.0
const STEP := 33.0
const BAR := 8.0

var is_open := false
var frame := Rect2()
var _scroll := 0.0
var _all := 0.0
## How many lines there were, so that new ones do not move what is being read.
var _count := 0
var _drags := false
## The heights of lines at this width: a line -> its words, wrapped.
var _wrapped := {}


func toggle(history: Array[Speech.Heard]) -> void:
	is_open = not is_open
	_scroll = 0.0
	_count = history.size()
	_drags = false
	_wrapped.clear()


func lay_out(room: Vector2, history: Array[Speech.Heard]) -> void:
	var wide := floorf(clampf(room.x - BESIDE * 2.0, minf(WIDE.x, room.x - 16.0), WIDE.y))
	if wide != frame.size.x:
		_wrapped.clear()
	frame.size.x = wide
	var all := 0.0
	var new := 0.0
	for i in history.size():
		all += _tall(history[i])
		if i >= _count:
			new += _tall(history[i])
	if _scroll > 0.0:
		_scroll += new
	_count = history.size()
	_all = all
	frame.size.y = floorf(minf(room.y * TALL, HEAD + all + PAD))
	frame.position = Vector2(floorf((room.x - wide) / 2.0), TOP)
	_scroll = clampf(_scroll, 0.0, most())


func most() -> float:
	return maxf(0.0, _all - _view().size.y)


func scroll(steps: float) -> void:
	_scroll = clampf(_scroll + steps * STEP, 0.0, most())


func close_box() -> Rect2:
	return Rect2(frame.end.x - 15.0, frame.position.y + 3.0, 11, 11)


## A click inside of it. True when that closes it.
func press(at: Vector2) -> bool:
	if at.y < frame.position.y + HEAD:
		return true
	if at.x > frame.end.x - BAR - 3.0 and most() > 0.0:
		_drags = true
		drag(at)
	return false


func drag(at: Vector2) -> void:
	if _drags:
		var view := _view()
		var bar := _bar_tall()
		_scroll = clampf((at.y - view.position.y - bar / 2.0) / maxf(1.0, view.size.y - bar), 0.0, 1.0) * most()


func let_go() -> void:
	_drags = false


func _view() -> Rect2:
	return Rect2(frame.position + Vector2(0, HEAD), frame.size - Vector2(0, HEAD + 3.0))


func _bar_tall() -> float:
	return maxf(12.0, _view().size.y * _view().size.y / maxf(_all, 1.0))


func lines_of(one: Speech.Heard) -> PackedStringArray:
	if not _wrapped.has(one):
		_wrapped[one] = Words.wrap(one.words, frame.size.x - PAD * 2.0 - BAR)
	return _wrapped[one]


func _tall(one: Speech.Heard) -> float:
	return ROW * (1 + lines_of(one).size()) + GAP


func draw(on: Speech, history: Array[Speech.Heard], now: float) -> void:
	on.draw_rect(frame, Color(BagScreen.FILL, 0.93))
	on.draw_rect(frame, BagScreen.LINE, false, 1.0)
	BagScreen._write_on(on, frame.position + Vector2(PAD, 11), "What I heard", BagScreen.DIM)
	var x := close_box().get_center().floor()
	for i in range(-3, 4):
		on.draw_rect(Rect2(x + Vector2(i, i), Vector2.ONE), BagScreen.INK)
		on.draw_rect(Rect2(x + Vector2(i, -i), Vector2.ONE), BagScreen.INK)
	var view := _view()
	var y := roundf(view.position.y - _scroll)
	for i in range(history.size() - 1, -1, -1):
		var one := history[i]
		var tall := _tall(one)
		if y > view.end.y:
			break
		if y + tall > view.position.y:
			_draw_one(on, one, y, view, now)
		y += tall
	if most() > 0.0:
		var bar := _bar_tall()
		var at := view.position.y + (view.size.y - bar) * _scroll / most()
		on.draw_rect(Rect2(view.end.x - 5.0, view.position.y, 2, view.size.y), Color(BagScreen.LINE, 0.6))
		on.draw_rect(Rect2(view.end.x - 6.0, roundf(at), 4, bar), BagScreen.DIM)


## Rows are shown whole or not at all, so that nothing sticks out of the frame.
func _draw_one(on: Speech, one: Speech.Heard, y: float, view: Rect2, now: float) -> void:
	var rows := lines_of(one)
	var left := view.position.x + PAD
	var top := maxf(y + 1.0, view.position.y)
	on.draw_rect(Rect2(view.position.x + 2.0, top, 2, minf(y + _tall(one) - GAP + 2.0, view.end.y) - top), one.color)
	if _fits(y, view):
		var when := Speech.age_words(now - one.at) if now - one.at < 3600.0 else "day %d" % one.day
		when = WatchPage.clock_words(one.hour) + "  " + when
		var right := view.end.x - BAR - Words.width(when)
		BagScreen._write_on(on, Vector2(right, y + 10.0), when, BagScreen.DIM)
		BagScreen._write_on(on, Vector2(left, y + 10.0), one.name, one.color)
		var from := one.source if one.source else one.room
		var at := left + Words.width(one.name) + 6.0
		if at + Words.width(from) < right - 6.0: # not worth cutting
			BagScreen._write_on(on, Vector2(at, y + 10.0), from, BagScreen.DIM)
	for i in rows.size():
		var row := y + ROW * (i + 1)
		if _fits(row, view):
			on.write_words(Vector2(left, row + 10.0), rows[i], one.color.lerp(BagScreen.INK, 0.6))


func _fits(y: float, view: Rect2) -> bool:
	return y >= view.position.y - 2.0 and y + ROW <= view.end.y + 1.0
