class_name WatchDock
extends Control
## One of the two panels beside the picture while somebody is watched: tabs at the top, and below them a page of blocks from
## WatchPages that scrolls. A page is rebuilt a few times a second, and only while it is shown.
##
## A block is a dictionary with `sort`: head, text, row, bar, line, who, buttons, chart, bars, circle or gap. A new kind needs a line
## in _measure and one in _draw_block. Whatever can be clicked is put into `_hits` while it is drawn.

const TAB := 13.0
const AWAY := 13.0
const LINE := 11.0
const EDGE := 6.0
const LABEL := 62.0
const TIME := 34.0
const EVERY := 0.25
const FACE := 16.0
const CHART := 36.0
const RADIUS := 74.0
const STEP := 33.0
const GOOD := Color("a9cf8a")
const BAD := Color("e08a78")
const WARN := Color("d9925f")
const INK := BagScreen.INK
const DIM := BagScreen.DIM

## [[name, key], ...]
var tabs := []
var page := ""
var scroll := 0.0
## Fills the page: gets its name, returns blocks.
var fills := Callable()
var pointer := Vector2(-1, -1)
## The arrow in the corner, on the outer side, calls it.
var puts_away := Callable()
var is_right := false
var _blocks := []
var _hits := []
var _tall := 0.0
var _at := -INF


func _init(with: Array, first: String, by: Callable) -> void:
	tabs = with
	page = first
	fills = by
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func turn_to(which: String) -> void:
	page = which
	scroll = 0.0
	refresh()


## Look it up again at once.
func refresh() -> void:
	_at = -INF


func show_page(box: Rect2, mouse: Vector2) -> void:
	position = box.position
	size = box.size
	pointer = mouse - box.position
	var now := Time.get_ticks_msec() / 1000.0
	if now - _at > EVERY:
		_at = now
		_blocks = fills.call(page)
		_tall = 0.0
		for one: Dictionary in _blocks:
			_measure(one)
			_tall += one.high
	scroll = clampf(scroll, 0.0, _most())
	queue_redraw()


func _most() -> float:
	return maxf(0.0, _tall - (size.y - TAB - 6.0))


func roll(by: float) -> void:
	scroll = clampf(scroll + by * STEP, 0.0, _most())


## True when something there was clicked.
func press(at: Vector2) -> bool:
	for i in range(_hits.size() - 1, -1, -1):
		if _hits[i][0].has_point(at):
			_hits[i][1].call()
			refresh()
			return true
	return false


## Each as wide as its words need, and the rest is shared.
func _tab(i: int) -> Rect2:
	var wide := tabs.map(func(one: Array) -> float: return Words.width("%d %s" % [one[1], one[0]]))
	var more: float = (size.x - 2.0 - AWAY - wide.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)) / tabs.size()
	var from := 1.0 if is_right else 1.0 + AWAY
	for k in i:
		from += wide[k] + more
	return Rect2(floorf(from), 1.0, floorf(from + wide[i] + more) - floorf(from) - 1.0, TAB)


# --- how high each block is ----------------------------------------------------------------------------------------------

## Room for the hour in front of a line, and for the day before it if there is one.
static func time_of(one: Dictionary) -> float:
	return maxf(TIME, Words.width(one.time) + 6.0)


func _inner() -> float:
	return size.x - EDGE * 2.0 - 4.0


func _measure(one: Dictionary) -> void:
	match one.sort:
		"head": one.high = 17.0
		"gap": one.high = one.get("much", 5.0)
		"text":
			one.lines = Words.wrap(one.words, _inner() - one.get("indent", 0.0))
			one.high = one.lines.size() * LINE + 1.0
		"row":
			one.lines = Words.wrap(one.words, _inner() - LABEL)
			one.high = one.lines.size() * LINE + 1.0
		"bar": one.high = 12.0
		"line": # who said it or when it was above the words
			one.lines = Words.wrap(one.words, _inner() - (time_of(one) if one.get("name", "") == "" else 5.0))
			one.high = one.lines.size() * LINE + (LINE if one.get("name", "") else 0.0) + (0.0 if one.get("tight", false) else 4.0)
		"who": one.high = FACE + 3.0
		"buttons": one.high = 17.0
		"chart": one.high = CHART + 15.0
		"charts": one.high = CHART + 15.0
		"bars": one.high = one.rows.size() * 12.0 + 3.0
		"circle": one.high = RADIUS * 2.0 + 44.0


# --- drawing --------------------------------------------------------------------------------------------------------------

func _write(at: Vector2, words: String, color := INK) -> void:
	draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _write_right(at: Vector2, words: String, color := INK) -> void:
	_write(at - Vector2(Words.width(words), 0), words, color)


static func short(words: String, room: float) -> String:
	if Words.width(words) <= room:
		return words
	while words and Words.width(words + "..") > room:
		words = words.left(-1)
	return words.strip_edges() + ".."


## `go` is called when it is clicked.
func _hit(box: Rect2, go: Callable, is_tab := false) -> bool:
	if not is_tab: # below them nothing can be clicked
		box = box.intersection(Rect2(0, TAB + 2.0, size.x, size.y))
	_hits.append([box, go])
	return box.has_point(pointer)


func _draw() -> void:
	_hits.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.06, 0.075, 0.95))
	var y := TAB + 5.0 - roundf(scroll)
	for one: Dictionary in _blocks:
		if y + one.high > TAB and y < size.y:
			_draw_block(one, Vector2(EDGE, y))
		y += one.high
	draw_rect(Rect2(0, 0, size.x, TAB + 2.0), Color(0.055, 0.06, 0.075, 1.0)) # whatever scrolls goes below the tabs
	var corner := Rect2(size.x - AWAY if is_right else 1.0, 1.0, AWAY - 1.0, TAB)
	var arrow := ">" if is_right else "<"
	draw_rect(corner, Color(BagScreen.LINE, 0.5 if _hit(corner, puts_away, true) else 0.22))
	_write(Vector2(roundf(corner.get_center().x - Words.width(arrow) / 2.0), 10.0), arrow, INK)
	for i in tabs.size():
		var box := _tab(i)
		var is_on: bool = tabs[i][0] == page
		var over := _hit(box, turn_to.bind(tabs[i][0]), true)
		draw_rect(box, Color(BagScreen.LINE, 0.75 if is_on else (0.5 if over else 0.22)))
		var words: String = "%d %s" % [tabs[i][1], tabs[i][0]]
		if Words.width(words) > box.size.x:
			words = tabs[i][0]
		_write(Vector2(roundf(box.get_center().x - Words.width(words) / 2.0), 10.0), words, INK if is_on else DIM)
	if _most() > 0.0:
		var room := size.y - TAB - 6.0
		draw_rect(Rect2(size.x - 3.0, TAB + 3.0 + room * scroll / _tall, 2, room * room / _tall), DIM)
	draw_rect(Rect2(Vector2.ZERO, size), BagScreen.LINE, false, 1.0)


func _draw_block(one: Dictionary, at: Vector2) -> void:
	var wide := _inner()
	match one.sort:
		"head":
			_write(at + Vector2(0, 11), one.words, DIM)
			var x := Words.width(one.words) + 5.0
			var right: String = one.get("right", "")
			if x + Words.width(right) > wide:
				right = ""
			_write_right(at + Vector2(wide, 11), right, DIM)
			draw_rect(Rect2(at + Vector2(x, 7), Vector2(maxf(0.0, wide - x - (Words.width(right) + 5.0 if right else 0.0)), 1)), Color(BagScreen.LINE, 0.7))
		"text":
			for i in one.lines.size():
				_write(at + Vector2(one.get("indent", 0.0), 9.0 + i * LINE), one.lines[i], one.get("color", INK))
		"row":
			_write(at + Vector2(0, 9), one.label, DIM)
			for i in one.lines.size():
				_write(at + Vector2(maxf(LABEL, Words.width(one.label) + 5.0), 9.0 + i * LINE), one.lines[i], one.get("color", INK))
		"bar": _draw_bar(one, at, wide)
		"line": _draw_line(one, at, wide)
		"who": _draw_who(one, at, wide)
		"buttons":
			var x := at.x
			for each: Array in one.all:
				var box := Rect2(x, at.y + 1.0, Words.width(each[0]) + 8.0, 12.0)
				var over := _hit(box, each[2])
				draw_rect(box, Color(BagScreen.LINE, 0.75 if each[1] else (0.5 if over else 0.25)))
				_write(box.position + Vector2(4, 9), each[0], INK if each[1] else DIM)
				x += box.size.x + 2.0
		"chart": _draw_chart(one, Rect2(at, Vector2(wide, one.high - 4.0)))
		"charts":
			var each := floorf((wide - 8.0) / 2.0)
			for i in one.all.size():
				_draw_chart(one.all[i], Rect2(at + Vector2(i * (each + 8.0), 0), Vector2(each, one.high - 4.0)))
		"bars": _draw_bars(one, at, wide)
		"circle": _draw_circle(one, at, wide)


func _draw_bar(one: Dictionary, at: Vector2, wide: float) -> void:
	var words: String = one.get("words", "%d%%" % roundi(one.value * 100.0))
	var room := wide - LABEL - 4.0 - maxf(26.0, Words.width(words))
	_write(at + Vector2(0, 9), short(one.label, LABEL - 3.0), DIM)
	draw_rect(Rect2(at + Vector2(LABEL, 4), Vector2(room, 4)), Color(BagScreen.LINE, 0.5))
	draw_rect(Rect2(at + Vector2(LABEL, 4), Vector2(room * clampf(one.value, 0.0, 1.0), 4)), one.get("color", INK))
	_write_right(at + Vector2(wide, 9), words, INK)


## Something said or done: when, by whom, and the words.
func _draw_line(one: Dictionary, at: Vector2, wide: float) -> void:
	var fades: float = one.get("fades", 1.0)
	var y := at.y + 9.0
	if one.get("name", "") == "":
		_write(Vector2(at.x, y), one.time, Color(DIM, fades))
		for line: String in one.lines:
			_write(Vector2(at.x + time_of(one), y), line, Color(one.get("color", INK), fades))
			y += LINE
		return
	var named := Words.width(one.name)
	if one.has("go"):
		var box := Rect2(at.x + 5.0, at.y, named, LINE)
		if _hit(box, one.go):
			draw_rect(Rect2(at.x + 5.0, y + 1.0, named, 1), one.color)
	draw_rect(Rect2(at + Vector2(0, 1), Vector2(2, one.high - 5.0)), Color(one.color, fades))
	_write(Vector2(at.x + 5.0, y), one.name, Color(one.color, fades))
	_write(Vector2(at.x + 9.0 + named, y), short(one.get("to", ""), wide - named - 16.0 - Words.width(one.time)), Color(DIM, fades))
	_write_right(Vector2(at.x + wide, y), one.time, Color(DIM, fades))
	for line: String in one.lines:
		y += LINE
		_write(Vector2(at.x + 5.0, y), line, Color(INK, fades))


func face(who: Variant, box: Rect2) -> void:
	draw_rect(box, Color("1c2027"))
	var got: Array = who.portrait() if is_instance_valid(who) and who is Person else []
	if got:
		draw_texture_rect_region(got[0], box.grow(-1.0), got[1])
	else:
		var letter := "M" if who is Mimic else ("Y" if who is Survivor else ("P" if who is Parasite else "+"))
		_write(Vector2(roundf(box.get_center().x - Words.width(letter) / 2.0), roundf(box.get_center().y + 4.0)), letter, DIM)


func _draw_who(one: Dictionary, at: Vector2, wide: float) -> void:
	var box := Rect2(at, Vector2(wide, FACE + 1.0))
	if _hit(box, one.go):
		draw_rect(box, Color(BagScreen.LINE, 0.4))
	face(one.who, Rect2(at, Vector2(FACE, FACE)))
	var x := at.x + FACE + 4.0
	_write_right(Vector2(at.x + wide, at.y + 7.0), one.right, DIM)
	_write(Vector2(x, at.y + 7.0), short(one.name, wide - FACE - 8.0 - Words.width(one.right)), INK)
	var i := 0
	for level: Array in one.levels: # [value, color]
		draw_rect(Rect2(at.x + wide - 60.0 + i * 20.0, at.y + 12.0, 18, 3), Color(BagScreen.LINE, 0.5))
		draw_rect(Rect2(at.x + wide - 60.0 + i * 20.0, at.y + 12.0, 18.0 * clampf(level[0], 0.0, 1.0), 3), level[1])
		i += 1
	_write(Vector2(x, at.y + 16.0), short(one.words, wide - FACE - 8.0 - (62.0 if one.levels else 0.0)), DIM)


func _draw_bars(one: Dictionary, at: Vector2, wide: float) -> void:
	var most := 0.0001
	var label := 40.0
	for row: Array in one.rows: # [label, value, words, color]
		most = maxf(most, row[1])
		label = maxf(label, minf(110.0, Words.width(row[0]) + 6.0))
	for i in one.rows.size():
		var row: Array = one.rows[i]
		var y: float = at.y + i * 12.0
		_write(Vector2(at.x, y + 9.0), short(row[0], label - 4.0), INK)
		var long := maxf(1.0, roundf((wide - label - 44.0) * row[1] / most)) if row[1] > 0.0 else 0.0
		draw_rect(Rect2(at.x + label, y + 2.0, long, 7), row[3])
		_write(Vector2(at.x + label + long + 4.0, y + 9.0), row[2], INK)


## One thing over time: its name and what it is now, or was where the mouse is. {name, color, times, values, from, to, most, unit}
## with values from 0 to 1, or NAN where there are none.
func _draw_chart(one: Dictionary, box: Rect2) -> void:
	var plot := Rect2(box.position + Vector2(0, 12), Vector2(box.size.x, CHART - 5.0))
	draw_rect(plot, Color(1, 1, 1, 0.035))
	draw_rect(Rect2(plot.position.x, plot.end.y, plot.size.x, 1), Color(BagScreen.LINE, 0.9))
	draw_rect(Rect2(plot.position.x, roundf(plot.get_center().y), plot.size.x, 1), Color(BagScreen.LINE, 0.3))
	var span := maxf(0.001, one.to - one.from)
	var aims := NAN
	if one.has("aims"): # another chart of this page has the mouse on it
		aims = one.aims
	if Rect2(plot.position - Vector2(0, 12), plot.size + Vector2(0, 14)).has_point(pointer):
		aims = one.from + (pointer.x - plot.position.x) / plot.size.x * span
		_aims = aims
		_aims_at = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _aims_at < 80:
		aims = _aims
	var before := Vector2(NAN, NAN)
	var last := NAN
	var chosen := NAN
	var chosen_x := 0.0
	for i in one.times.size():
		var value: float = one.values[i]
		if one.times[i] < one.from:
			continue
		if is_nan(value):
			before = Vector2(NAN, NAN)
			continue
		var at := Vector2(plot.position.x + (one.times[i] - one.from) / span * plot.size.x, plot.end.y - clampf(value / one.most, 0.0, 1.0) * (plot.size.y - 1.0))
		if is_nan(before.x):
			draw_rect(Rect2(at.floor(), Vector2.ONE), one.color)
		else:
			draw_line(before, at, one.color, 1.0)
		before = at
		last = value
		if not is_nan(aims) and (is_nan(chosen) or absf(one.times[i] - aims) < absf(chosen_x - aims)):
			chosen = value
			chosen_x = one.times[i]
	var shows := last
	if not is_nan(chosen):
		shows = chosen
		var x := roundf(plot.position.x + (chosen_x - one.from) / span * plot.size.x)
		draw_rect(Rect2(x, plot.position.y, 1, plot.size.y), Color(INK, 0.5))
		draw_rect(Rect2(x - 1.0, roundf(plot.end.y - clampf(chosen / one.most, 0.0, 1.0) * (plot.size.y - 1.0)) - 1.0, 3, 3), INK)
	draw_rect(Rect2(box.position + Vector2(0, 3), Vector2(5, 5)), one.color)
	_write(box.position + Vector2(8, 9), one.name, DIM)
	var words := "-" if is_nan(shows) else (("%d%%" % roundi(shows * 100.0)) if one.unit == "%" else str(roundi(shows)))
	if not is_nan(chosen):
		words = WatchPages.clock(chosen_x) + "  " + words
	_write_right(Vector2(box.end.x, box.position.y + 9.0), words, INK)


var _aims := NAN
var _aims_at := -1000


## `middle`: {who, name} or {}, `all`: [{who, name, line, ring, worth, picks}], `chords`: [[i, k, color, thick]].
func _draw_circle(one: Dictionary, at: Vector2, wide: float) -> void:
	var center := (at + Vector2(wide / 2.0, RADIUS + 20.0)).round()
	var many: int = one.all.size()
	var spots: Array[Vector2] = []
	for i in many:
		spots.append((center + Vector2.from_angle(-PI / 2.0 + TAU * (i + (0.5 if many > 1 and many % 2 == 0 else 0.0)) / many) * RADIUS * Vector2(0.92, 1.0)).round())
	for chord: Array in one.get("chords", []):
		draw_line(spots[chord[0]], spots[chord[1]], chord[2], chord[3])
	if one.middle:
		for i in many:
			draw_line(center, spots[i], one.all[i].line, one.all[i].thick)
	for i in many:
		var each: Dictionary = one.all[i]
		var box := Rect2(spots[i] - Vector2(8, 8), Vector2(16, 16))
		var over := _hit(box.grow(3.0), each.picks)
		draw_rect(box.grow(2.0 if over or each.on else 1.0), INK if over or each.on else each.ring)
		face(each.who, box)
		var worth: String = each.worth
		var side := signf(spots[i].x - center.x) if absf(spots[i].x - center.x) > 20.0 else 0.0
		var y: float = spots[i].y + 4.0
		if side == 0.0:
			var up := spots[i].y < center.y
			var words: String = (each.name + " " + worth).strip_edges()
			_write(Vector2(roundf(spots[i].x - Words.width(words) / 2.0), spots[i].y + (-11.0 if up else 18.0)), words, INK if over or each.on else DIM)
			continue
		var room := (at.x + wide - spots[i].x if side > 0.0 else spots[i].x - at.x) - 11.0
		var lines := [short(each.name, room)] + ([worth] if worth else [])
		y -= (lines.size() - 1) * 5.0
		for k in lines.size():
			var x: float = spots[i].x + 11.0 if side > 0.0 else spots[i].x - 11.0 - Words.width(lines[k])
			_write(Vector2(x, y + k * 10.0), lines[k], (INK if over or each.on else DIM) if k == 0 else each.line)
	if one.middle:
		var box := Rect2(center - Vector2(13, 13), Vector2(26, 26))
		draw_rect(box.grow(1.0), INK)
		face(one.middle.who, box)
