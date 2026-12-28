class_name Trails
extends RefCounted
## What the many marks on the floor come to for a nose: one trail for each person, with a way and an age. Traces keeps the marks, for
## eyes and for whoever wipes them away. Here every visit of somebody to a place is one line, from where they came in to where they
## went on. A new visit takes the place of the old one, so there is never more than one for each person and place.
##
## A line smells for hours after the prints themselves are gone. That is not so for the survivor: theirs lasts exactly as long as marks
## of theirs lie there, so whatever they wipe away, or never leave, is gone for the Mimic too.
##
## A line can be used like a mark: who, kind, x, side, at, n, strong. `x` is where it leads, `low` and `high` how far it reaches.

## Hours until the smell of a line is gone, and how much longer it lasts where they bled.
const LASTS := 5.0
const LASTS_BLOODY := 1.6
## A part of the way that is longer than this without any mark is no part of a line.
const GAP := Traces.GAP
## How far on it may be from the end of one line to the start of the next.
const ON := 1.3
## Hours between two times of clearing out what is gone.
const CLEARS := 0.5
## Standing this near to a corner, stairs or an open door a nose gets what lies behind it as well, this far in.
const AT_WAY := 160.0
const BEHIND_WAY := 420.0

## By person, then by place: the lines.
var of := {}
var _cleared := -INF
var _traces: Traces
var _game: Game


func _init(traces: Traces, game: Game) -> void:
	_traces = traces
	_game = game


## A mark was left. The survivor's are read from the floor, see `_yours`, and those of the Mimic's own kind lead to no prey.
func note(place: String, mark: Dictionary) -> void:
	var who := Traces.whose(mark)
	if who == "player" or not _traces._is_prey(mark) or Traces.KINDS[mark.kind].smells <= 0.0:
		return
	var lines: Dictionary = of.get_or_add(who, {})
	var line: Dictionary = lines.get(place, {})
	var newest := 0
	for other: String in lines:
		if other != place:
			newest = maxi(newest, lines[other].n)
	if line.is_empty() or line.n < newest or absf(mark.x - line.x) > GAP: # they were elsewhere in between
		line = {who = who, low = mark.x, high = mark.x, bled = -INF}
		lines[place] = line
	line.merge({kind = mark.kind, x = mark.x, at = mark.at, n = mark.n, strong = mark.strong, low = minf(line.low, mark.x), high = maxf(line.high, mark.x)}, true)
	line.side = mark.side if mark.side != 0.0 else line.get("side", 0.0)
	if mark.kind == "blood":
		line.bled = mark.at


## How strong it still smells, from 0 to 1.
func smell(line: Dictionary) -> float:
	var lasts := LASTS * (LASTS_BLOODY if line.bled > -INF else 1.0)
	return clampf(1.0 - _traces.age(line) / lasts, 0.0, 1.0)


## How wet the blood along it is, from 1 to 0.
func wet(line: Dictionary) -> float:
	return clampf(1.0 - (_traces.now() - line.get("bled", -INF)) / Traces.DRIES, 0.0, 1.0)


## The line of somebody in a place, if it is newer than `after` and not gone yet, or {}.
func line_in(place: String, who: String, after := 0) -> Dictionary:
	if who == "player":
		return _yours(place, after)
	var line: Dictionary = of.get(who, {}).get(place, {})
	return line.duplicate() if line and line.n > after and smell(line) > Traces.FAINT else {} # as it is now: they may still be walking


## The survivor's line, from the marks that lie there: from the newest one back for as long as there is no gap.
func _yours(place: String, after: int) -> Dictionary:
	var mine := _traces.in_place(place).filter(func(mark: Dictionary) -> bool: return mark.n > after and Traces.whose(mark) == "player" and _traces.smell(mark) > Traces.FAINT)
	if mine.is_empty():
		return {}
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n > b.n)
	var line: Dictionary = mine[0].merged({low = mine[0].x, high = mine[0].x, bled = -INF, who = "player"})
	var last: float = line.x
	for mark: Dictionary in mine:
		if absf(mark.x - last) > GAP:
			break
		last = mark.x
		line.low = minf(line.low, mark.x)
		line.high = maxf(line.high, mark.x)
		if mark.kind == "blood":
			line.bled = maxf(line.bled, mark.at)
	return line


## The mark of the survivor with which somebody at this spot begins: the newest within reach, else the nearest.
func starts_at(place: String, x: float, reach: float, after: int) -> Dictionary:
	var best := _traces.near(place, x, reach, after, "player")
	if best:
		return best
	for mark: Dictionary in _traces.in_place(place):
		if mark.n > after and Traces.whose(mark) == "player" and _traces.smell(mark) > Traces.FAINT and (best.is_empty() or absf(mark.x - x) < absf(best.x - x)) and not _game.building.is_barred(place, x, mark.x):
			best = mark
	return best


## Everybody whose line runs past this spot, no further off than `reach`: the lines by their ids. `read` says of each how far
## that is read already, `yours` the same for the survivor. What lies round the next corner or on the stairs counts too, for
## everybody but the survivor. `place` is where each of them is.
func near_each(place: String, x: float, reach: float, yours: int, read: Dictionary) -> Dictionary:
	var found := {}
	for who: String in of.keys() + ["player"]:
		var line := line_in(place, who, maxi(yours, read.get(who, 0)) if who == "player" else read.get(who, 0))
		if line and x > line.low - reach and x < line.high + reach and (not _game.building.is_barred(place, x, line.x) if who != "player" else not starts_at(place, x, reach, yours).is_empty()):
			found[who] = line.merged({place = place})
	for way: Array in _game.building.ways(place):
		if absf(way[1] - x) > AT_WAY or not way[3] in [Building.Way.CORNER, Building.Way.STAIRS] or _game.building.is_barred(place, x, way[1]):
			continue
		for who: String in of:
			if found.has(who) and found[who].n > of[who].get(way[0], {n = 0}).n:
				continue
			var line := line_in(way[0], who, read.get(who, 0))
			if line and way[2] > line.low - BEHIND_WAY and way[2] < line.high + BEHIND_WAY:
				found[who] = line.merged({place = way[0]})
	return found


## Where somebody's trail leads on from here, also through doors, round corners and over stairs: [place, line], or [].
func next(place: String, x: float, after: int, who: String) -> Array:
	var here := line_in(place, who, after)
	var best := []
	if here and not _game.building.is_barred(place, x, here.x):
		best = [place, here]
	for way: Array in _game.building.ways(place):
		var far := absf(way[1] - x)
		if far > GAP or _game.building.is_barred(place, x, way[1]):
			continue
		var line := line_in(way[0], who, after)
		if line and (best.is_empty() or line.n > best[1].n) and far + maxf(0.0, maxf(line.low - way[2], way[2] - line.high)) < GAP * ON:
			best = [way[0], line]
	return best


## Somebody has read it.
func forget(place: String, who: String, up_to: int) -> void:
	if of.has(who) and of[who].has(place) and of[who][place].n <= up_to:
		of[who].erase(place)


## A mop goes over everything in between. What is left of a line that sticks out on one side still smells.
func wipe(place: String, from_x: float, to_x: float) -> void:
	var low := minf(from_x, to_x)
	var high := maxf(from_x, to_x)
	for who: String in of:
		var line: Dictionary = of[who].get(place, {})
		if line.is_empty() or line.high < low or line.low > high:
			continue
		if line.low >= low and line.high <= high:
			of[who].erase(place)
		elif line.x >= low and line.x <= high: # where it led to is gone
			line.x = low if line.low < low else high
			line.side = 0.0
			line.low = minf(line.low, line.x)
			line.high = maxf(line.high, line.x)


## Takes out what no nose finds any more.
func clear() -> void:
	_cleared = _traces.now()
	for who: String in of.keys():
		for place: String in of[who].keys():
			if smell(of[who][place]) <= Traces.FAINT:
				of[who].erase(place)
		if of[who].is_empty():
			of.erase(who)


func is_time_to_clear() -> bool:
	return absf(_traces.now() - _cleared) >= CLEARS


## For the test view: whose trails there are, the freshest first.
func words() -> String:
	var all := []
	for who: String in of:
		var newest := {}
		for place: String in of[who]:
			if newest.is_empty() or of[who][place].n > newest.n:
				newest = of[who][place].merged({place = place})
		if newest and smell(newest) > Traces.FAINT:
			all.append(newest)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n > b.n)
	return ", ".join(all.slice(0, 4).map(func(line: Dictionary) -> String: return "%s to %s %d min ago" % [_traces.name_of(line.who), Behavior._place(_traces._game, line.place), _traces.age(line) * 60.0]))


func size() -> int:
	return of.values().reduce(func(sum: int, lines: Dictionary) -> int: return sum + lines.size(), 0)


func to_save() -> Dictionary:
	clear()
	return of.duplicate(true)


func from_save(kept: Dictionary) -> void:
	of = kept.duplicate(true)
	_cleared = -INF
