extends "res://dev/weeks.gd"
## Development only: what the Mimic makes of the trails on the floor, over days in which the survivor does nothing. Same arguments as
## dev/weeks.tscn. Prints for each game: how much time it spent on trails, how each of them ended, how many marks lie about and what they cost.

const SOON := 60.0

var _t := 0.0
var _in := {}
var _was := -1
var _trail := {}
var trails := []
var lay := {roam = 0.0, near = 0.0, smelled = 0.0}
var _tick := 0
var _why := {}
var _floors := {}
var _sizes := []


func _near(place: String, x: float, reach: float, after: int, read: Dictionary) -> Dictionary:
	return game.traces.trails.near_each(place, x, reach, after, read) if "trails" in game.traces else game.traces.near_each(place, x, reach, after, read)


func _step() -> void:
	super()
	_t += STEP
	var m := game.mimic
	var t := game.traces
	_in[m.state] = _in.get(m.state, 0.0) + STEP
	if m.state == Mimic.State.TRACK and (_was != Mimic.State.TRACK or _trail.is_empty() or _trail.who != m._trail_of):
		_trail = {who = m._trail_of, at = _t, n = m._examined, until = INF, found = false, dead = false, place = m.place, age = t.now() - m._trail_to.mark.at if m._trail_to.has("mark") else -1.0}
		trails.append(_trail)
	for one: Dictionary in trails.slice(-6):
		if one.until == INF and m.state != Mimic.State.TRACK:
			one.until = _t
			one.read = m._examined - one.n
		if _t - minf(one.until, _t) < SOON:
			if m.senses.has(one.who) or one.who == "player" and m.is_here() and m.sure > 0.5:
				one.found = true
			if one.found and game.alife.people.any(func(p: Folk) -> bool: return p.id_of() == one.who and p.does == Soldier.Does.DEAD):
				one.dead = true
	_was = m.state
	_tick += 1
	if _tick % 20 == 0 and m.state in [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.SEARCH]:
		lay.roam += 1
		_floors[game.building.floor_of(m.place)] = _floors.get(game.building.floor_of(m.place), 0) + 1
		lay.near += int(not _near(m.place, m.x, 450.0, m._followed, m._read_to).is_empty())
		if m.state == Mimic.State.ROAM and not _near(m.place, m.x, 60.0, m._followed, m._read_to).is_empty():
			var why := "calm" if m.calm > 0.0 else ("lured" if m._lured else ("nobody" if m._picks_trail(60.0).is_empty() else "takes it"))
			_why[why] = _why.get(why, 0) + 1
		lay.smelled += int(not _near(m.place, m.x, 60.0, m._followed, m._read_to).is_empty())
	if _tick % 18000 == 0:
		var all := 0
		var good := 0
		for place: String in t.marks:
			for mark: Dictionary in t.marks[place]:
				all += 1
				good += int(t.smell(mark) > Traces.FAINT)
		_sizes.append("%d/%d/%d" % [t.count, all, good])


func _count(day: int) -> void:
	super(day)
	if day == 0:
		return
	var total: float = _in.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	var times := []
	for state: int in _in:
		times.append([_in[state] / total * 100.0, Mimic.State.keys()[state]])
	times.sort()
	times.reverse()
	print("STATES ", times.slice(0, 9).map(func(one: Array) -> String: return "%s %.1f" % [one[1], one[0]]))
	var n := maxi(trails.size(), 1)
	print("TRAILS day %d: %d, found %d, dead %d, marks read each %.1f, seconds each %.0f" % [day, trails.size(), trails.filter(func(o: Dictionary) -> bool: return o.found).size(), trails.filter(func(o: Dictionary) -> bool: return o.dead).size(),
		trails.reduce(func(a: float, o: Dictionary) -> float: return a + o.get("read", 0), 0.0) / n, trails.reduce(func(a: float, o: Dictionary) -> float: return a + minf(o.until, _t) - o.at, 0.0) / n])
	print("LIES share of its roaming with a fresh trail within 450 px %.2f, within its nose %.2f" % [lay.near / maxf(lay.roam, 1.0), lay.smelled / maxf(lay.roam, 1.0)])
	print("WHY ", _why, " by floor ", _floors)
	print("MARKS ever/there/still smell ", _sizes)
	var costs := []
	var t := game.traces
	var place := game.mimic.place
	for what: Array in [["tidy", func() -> void: t._tidy()], ["near_each", func() -> void: _near(place, 500.0, 450.0, 0, {})], ["next", func() -> void: t.next(place, 500.0, 0, "folk:x")], ["in_all", func() -> void:
			for one: String in t.marks: _near(one, 500.0, 450.0, 0, {})]]:
		var from := Time.get_ticks_usec()
		for i in 50: what[1].call()
		costs.append("%s %.3f ms" % [what[0], (Time.get_ticks_usec() - from) / 50000.0])
	print("COST ", costs)
