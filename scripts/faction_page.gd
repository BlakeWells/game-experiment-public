class_name FactionPage
extends RefCounted
## The page Factions of the test console: what each faction has and how that went. First all of them in one grid, a row for each
## faction and a column for each kind of thing, so that a column can be compared: all of it has the same height for the same
## number. A click on a row shows that faction alone, with larger curves and every single thing. See Stocks.

const TALL := 284.0
const LINE := 12.0
const LABEL := 92.0
const GAP := 6.0
## The curves of one faction, three in a row, and the room for the numbers beside them.
const CHART := 32.0
const ROOM := 24.0
const NAME := 112.0
## Real seconds between two counts.
const EVERY := 0.25
const NAMES := {"food": "Food", "water": "Water", "medical": "Medical", "rounds": "Rounds", "power": "Power", "gear": "Gear"}
const HOURS := [[6.0, "6 h"], [24.0, "1 day"], [72.0, "3 days"], [0.0, "All"]]
const INK := BagScreen.INK
const DIM := BagScreen.DIM

## One of Stocks.FACTIONS, or "" for all of them.
var faction := ""
## How far back the curves go, 0 for all of it.
var hours := 0.0
var scroll := 0
## By faction, what was counted last: {people, all, totals}.
var _counted := {}
var _counted_at := -INF
## The hour below the mouse, or NAN.
var _aims := NAN
var _game: Game
var _on: TestConsole


func _init(game: Game) -> void:
	_game = game


func high() -> float:
	return TALL


# --- what there is to show ---------------------------------------------------------------------------------------------------------

func count() -> void:
	_counted_at = Time.get_ticks_msec() / 1000.0
	var stocks := _game.records.stocks
	for one: String in Stocks.FACTIONS:
		_counted[one] = {people = stocks.people(one).size(), all = stocks.of(one), totals = stocks.totals(one)}


## Every thing that they have, kind by kind and the most of it first: [kind, name, how many, where].
func things() -> Array:
	var rows := []
	var all: Dictionary = _counted[faction].all
	for kind: String in Stocks.KINDS:
		var ids := all.keys().filter(func(id: String) -> bool: return Stocks.kind_of(id) == kind)
		ids.sort_custom(func(a: String, b: String) -> bool: return Stocks.many(all[a]) > Stocks.many(all[b]))
		for id: String in ids:
			var spots: Array = all[id].keys()
			spots.sort_custom(func(a: String, b: String) -> bool: return all[id][a] > all[id][b])
			rows.append([NAMES[kind], Item.ALL[id].name if Item.ALL.has(id) else id.replace("_", " "), Stocks.many(all[id]), ", ".join(spots.map(func(spot: String) -> String: return "%s %d" % [spot, all[id][spot]]))])
	return rows


func _span() -> Vector2:
	var times := _game.records.times
	if times.is_empty():
		return Vector2(0, 1)
	return Vector2(maxf(times[0], times[-1] - hours if hours else -INF), times[-1])


func _curve(of: String, kind: String) -> PackedInt32Array:
	return _game.records.stocks.curves.get(of, {}).get(kind, PackedInt32Array())


## The most that these had of it in the time that is shown, and at least 1.
func _most(those: Array, kind: String) -> int:
	var from := _span().x
	var times := _game.records.times
	var most := 1
	for of: String in those:
		var one := _curve(of, kind)
		for i in range(times.bsearch(from), mini(one.size(), times.size())):
			most = maxi(most, one[i])
		most = maxi(most, _counted[of].totals[kind])
	return most


## What they had where the mouse is, or what they have now.
func _value(of: String, kind: String) -> int:
	if is_nan(_aims):
		return _counted[of].totals[kind] if _counted[of].people else Stocks.NONE
	var at := _game.records.times.bsearch(_aims, false) - 1
	var one := _curve(of, kind)
	return one[at] if at >= 0 and at < one.size() else Stocks.NONE


static func _days(many: float) -> String:
	return "-" if is_inf(many) else ("%.1f days" % many if many < 10.0 else "%d days" % roundi(many))


# --- where it is -------------------------------------------------------------------------------------------------------------------

func choice(i: int, at: Vector2) -> Rect2:
	return Rect2(at + Vector2(5.0 + i * 66.0, 0), Vector2(63, 13))


func range_choice(i: int, at: Vector2) -> Rect2:
	return Rect2(at + Vector2(TestConsole.WIDE - 5.0 - (HOURS.size() - i) * 43.0 + 3.0, 0), Vector2(40, 13))


func row(i: int, at: Vector2) -> Rect2:
	var tall := floorf((TALL - 46.0 - 17.0) / Stocks.FACTIONS.size())
	return Rect2(at + Vector2(5.0, 46.0 + i * tall), Vector2(TestConsole.WIDE - 10.0, tall - 3.0))


## Where the curve of a kind is, in the grid or alone.
func plot(kind: int, line: int, at: Vector2) -> Rect2:
	if faction == "":
		var box := row(line, at)
		var wide := floorf((box.size.x - LABEL) / Stocks.KINDS.size())
		return Rect2(box.position + Vector2(LABEL + kind * wide, 14.0), Vector2(wide - GAP, box.size.y - 17.0))
	var each := floorf((TestConsole.WIDE - 10.0 + GAP) / 3.0)
	return Rect2(at + Vector2(5.0 + (kind % 3) * each, 46.0 + (kind / 3) * (CHART + 18.0)), Vector2(each - GAP - ROOM, CHART))


func _list_from() -> float:
	return 46.0 + 2.0 * (CHART + 18.0)


func _shows() -> int:
	return floori((TALL - _list_from() - 16.0) / LINE)


func roll(by: int) -> void:
	scroll = clampi(scroll + by, 0, maxi(0, things().size() - _shows())) if faction and _counted else 0


func press(mouse: Vector2, at: Vector2) -> void:
	for i in HOURS.size():
		if range_choice(i, at).has_point(mouse):
			hours = HOURS[i][0]
			return
	var to := faction
	for i in Stocks.FACTIONS.size() + 1:
		if choice(i, at).has_point(mouse):
			to = ([""] + Stocks.FACTIONS)[i]
	if faction == "":
		for i in Stocks.FACTIONS.size():
			if row(i, at).has_point(mouse):
				to = Stocks.FACTIONS[i]
	if to != faction:
		faction = to
		scroll = 0


# --- the picture -------------------------------------------------------------------------------------------------------------------

func draw(on: TestConsole, at: Vector2, _wide: float) -> void:
	_on = on
	if Time.get_ticks_msec() / 1000.0 - _counted_at > EVERY:
		count()
	var span := _span()
	_aims = NAN
	for line in Stocks.FACTIONS.size() if faction == "" else 1:
		for kind in Stocks.KINDS.size():
			var box := plot(kind, line, at)
			if box.grow_individual(0, 14, 1, 1).has_point(on._pointer) and _game.records.times.size() > 1:
				_aims = span.x + clampf((on._pointer.x - box.position.x) / box.size.x, 0.0, 1.0) * (span.y - span.x)
	for i in Stocks.FACTIONS.size() + 1:
		var which: String = ([""] + Stocks.FACTIONS)[i]
		on._button(choice(i, at), Records.GROUPS[which] if which else "Everybody", which == faction)
	for i in HOURS.size():
		on._button(range_choice(i, at), HOURS[i][1], HOURS[i][0] == hours)
	var when := "Now" if is_nan(_aims) else _on._log.time_of({at = _aims})
	_right(at + Vector2(TestConsole.WIDE - 7.0, 25.0), when, INK)
	if faction:
		_draw_one(at)
	else:
		_draw_all(at)


func _right(at: Vector2, words: String, color: Color) -> void:
	_on._write(at - Vector2(TestConsole._width(words), 0), words, color)


func _draw_all(at: Vector2) -> void:
	var stocks := _game.records.stocks
	_on._write(at + Vector2(7, 25), "What each faction has. A column has one scale, a click on a row shows more.", DIM)
	var most := {}
	for k in Stocks.KINDS.size():
		var kind: String = Stocks.KINDS.keys()[k]
		most[kind] = _most(Stocks.FACTIONS, kind)
		var box := plot(k, 0, at)
		_on._write(Vector2(box.position.x, at.y + 42.0), NAMES[kind], INK)
		_right(Vector2(box.end.x, at.y + 42.0), "0-%d" % most[kind], DIM)
	for i in Stocks.FACTIONS.size():
		var of: String = Stocks.FACTIONS[i]
		var box := row(i, at)
		var there: int = _counted[of].people
		_on.draw_rect(box, Color(BagScreen.LINE, 0.4 if box.has_point(_on._pointer) else 0.18))
		_on.draw_rect(Rect2(box.position, Vector2(2, box.size.y)), WatchPages.GROUPS[of])
		_on._write(box.position + Vector2(6, 11), Records.GROUPS[of], INK)
		_on._write(box.position + Vector2(6, 23), "%d alive" % there if there else "Nobody here", DIM)
		if there:
			for k in 2:
				var kind: String = ["food", "water"][k]
				_on._write(box.position + Vector2(6, 35 + k * 11), "%s %s" % [NAMES[kind], _days(stocks.days(of, kind, _counted[of].totals[kind]))], DIM)
		for k in Stocks.KINDS.size():
			var kind: String = Stocks.KINDS.keys()[k]
			var value := _value(of, kind)
			var spot := plot(k, i, at)
			_on._write(spot.position - Vector2(0, 3), str(value) if value != Stocks.NONE else "-", INK if value > 0 else DIM)
			_draw_curve(spot, of, kind, most[kind])
	_foot(at, "Days: how long it lasts if nobody finds more. The mouse on a curve shows that hour.")


func _draw_one(at: Vector2) -> void:
	var stocks := _game.records.stocks
	var span := _span()
	var there: int = _counted[faction].people
	var words := "Nobody of them is in the building."
	if there:
		words = "%d alive. Food for %s, water for %s." % [there, _days(stocks.days(faction, "food", _counted[faction].totals.food)), _days(stocks.days(faction, "water", _counted[faction].totals.water))]
	_on._write(at + Vector2(7, 25), words, INK)
	for k in Stocks.KINDS.size():
		var kind: String = Stocks.KINDS.keys()[k]
		var box := plot(k, 0, at)
		var most := _most([faction], kind)
		var value := _value(faction, kind)
		var moved := stocks.changes(faction, kind, span.x)
		_on._write(box.position - Vector2(0, 3), NAMES[kind], DIM)
		_on._write(box.position + Vector2(TestConsole._width(NAMES[kind]) + 5.0, -3), str(value) if value != Stocks.NONE else "-", INK)
		_right(Vector2(box.end.x, box.position.y - 3.0), "+%d  -%d" % moved, DIM)
		_on._write(Vector2(box.end.x + 3.0, box.position.y + 8.0), str(most), DIM)
		_on._write(Vector2(box.end.x + 3.0, box.end.y + 1.0), "0", DIM)
		_draw_curve(box, faction, kind, most)
	var rows := things()
	var from := at.y + _list_from()
	scroll = clampi(scroll, 0, maxi(0, rows.size() - _shows()))
	for i in range(scroll, mini(rows.size(), scroll + _shows())):
		var box := Rect2(at.x + 5.0, from + (i - scroll) * LINE, TestConsole.WIDE - 13.0, LINE - 1.0)
		_on.draw_rect(box, Color(BagScreen.LINE, 0.22))
		if i == scroll or rows[i][0] != rows[i - 1][0]:
			_on._write(box.position + Vector2(4, 9), rows[i][0], DIM)
		_on._write(box.position + Vector2(52, 9), rows[i][1], INK)
		_right(box.position + Vector2(52.0 + NAME + 28.0, 9), str(rows[i][2]), INK)
		_on._write(box.position + Vector2(52.0 + NAME + 40.0, 9), LogPage._cut(rows[i][3], box.size.x - NAME - 98.0), DIM)
	if rows.size() > _shows():
		var tall := _shows() * LINE
		_on.draw_rect(Rect2(at.x + TestConsole.WIDE - 5.0, from + tall * scroll / rows.size(), 2, tall * _shows() / rows.size()), DIM)
	_foot(at, "+ is what they got and - what they used or lost in that time." + (" Wheel for more." if rows.size() > _shows() else ""))


func _foot(at: Vector2, words: String) -> void:
	var too_early := _game.records.times.size() < 2
	_on._write(at + Vector2(7, TALL - 5.0), "The curves begin after a few minutes of game time." if too_early else words, DIM)


## In steps, because half a bottle does not exist. Nothing is drawn while they were not there.
func _draw_curve(box: Rect2, of: String, kind: String, most: int) -> void:
	_on.draw_rect(box, Color(1, 1, 1, 0.035))
	_on.draw_rect(Rect2(box.position.x, box.end.y, box.size.x, 1), Color(BagScreen.LINE, 0.9))
	var times := _game.records.times
	var one := _curve(of, kind)
	var many := mini(times.size(), one.size())
	if many < 2:
		return
	var span := _span()
	var color: Color = WatchPages.GROUPS[of]
	var wide := int(box.size.x)
	var i := 0
	var begins := 0
	var last := Stocks.NONE
	for x in wide + 1:
		var value := last
		if x < wide:
			var time := lerpf(span.x, span.y, x / float(wide - 1))
			while i + 1 < many and times[i + 1] <= time + 0.0001:
				i += 1
			value = one[i] if times[i] <= time + 0.0001 else Stocks.NONE
		if x == wide or value != last:
			if last != Stocks.NONE and x > begins:
				var y := _y(box, last, most)
				_on.draw_rect(Rect2(box.position.x + begins, y, x - begins, box.end.y - y), Color(color, 0.16))
				_on.draw_rect(Rect2(box.position.x + begins, y, x - begins, 1), color)
				if value != Stocks.NONE and x < wide:
					var to := _y(box, value, most)
					_on.draw_rect(Rect2(box.position.x + x, minf(y, to), 1, absf(to - y) + 1.0), color)
			begins = x
			last = value
	if not is_nan(_aims):
		_on.draw_rect(Rect2(roundf(box.position.x + (_aims - span.x) / maxf(0.001, span.y - span.x) * (box.size.x - 1.0)), box.position.y, 1, box.size.y), Color(INK, 0.5))


static func _y(box: Rect2, value: int, most: int) -> float:
	return roundf(box.end.y - 1.0 - clampf(value / float(most), 0.0, 1.0) * (box.size.y - 2.0))
