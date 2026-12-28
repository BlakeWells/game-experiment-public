extends "res://dev/flats.gd"
## Development only: the trails that all the marks come to, see Trails: one line for each person and place, how the Mimic notices and
## follows them, how they end, and what wiping does. Runs without a window: --headless.

const ONE := "resident_kit_marlow"
const HALL := "hall_24_south"

var m: Mimic
var t: Traces
var here := Building.place(HALL)


func _ready() -> void:
	SaveGame.file = "user://trail_lines_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	seed(4)
	await wait(0.5)
	game.set_process(false)
	m = game.mimic
	t = game.traces
	m.set_process(false)
	GameMap.now["cast"] = {father = {intelligence = Stats.KNOWS_WAY}}
	for level: int in game.building.live:
		game.building.live[level] = false
	game._show(Mimic.APARTMENT)
	_lines()
	_notices()
	_follows()
	_ends_at_door()
	_wiped()
	_kept()
	print("WRONG in total: ", bad)
	get_tree().quit()


func fresh(x: float) -> void:
	t.marks.clear()
	t.covered.clear()
	t.trails.of.clear()
	m.settle()
	m._followed = 0
	m._read_to.clear()
	m.knows.clear()
	m.senses.forget()
	m.hunt.killed.clear()
	m.place = here
	m.x = x
	m.calm = 0.0
	m._to_sniff = 1000.0
	m.state = Mimic.State.ROAM


func walk(from: float, to: float, each := 400.0, who := ONE, place := here) -> void:
	var way := signf(to - from)
	for i in int(absf(to - from) / each) + 1:
		t.add(place, from + way * each * i, "print", 0.8, way, who)


func track(seconds: float) -> void:
	for i in int(seconds * 10.0):
		if m.state != Mimic.State.TRACK:
			return
		m._live(0.1)


func _lines() -> void:
	fresh(700.0)
	walk(300.0, 1500.0)
	walk(1500.0, 300.0)
	walk(300.0, 1100.0)
	check("three walks through a hall are one line", t.trails.size() == 1)
	var line := t.trails.line_in(here, ONE)
	check("it leads to where they went last (%d, %d to %d, side %d)" % [line.x, line.low, line.high, line.side], line.x == 1100.0 and line.low == 300.0 and line.high == 1500.0 and line.side == 1.0)
	walk(300.0, 700.0, 400.0, "resident_other")
	check("everybody has their own", t.trails.size() == 2)
	t.add(here, 700.0, "print", 1.0, 1.0, "convert:kit_marlow")
	t.add(here, 700.0, "run", 1.0, 1.0, "resident_third")
	check("none for its own kind, and none that does not smell", t.trails.size() == 2)
	for mark: Dictionary in t.trails.of[ONE].values():
		mark.at -= 2.0
	check("it still smells when the prints are gone", not t.trails.line_in(here, ONE).is_empty() and Traces.KINDS.print.lasts < 2.0)
	for mark: Dictionary in t.trails.of[ONE].values():
		mark.at -= 6.0
	t.trails.clear()
	check("but not for ever", t.trails.size() == 1 and not t.trails.of.has(ONE))
	var elsewhere := Building.place("hall_24_east")
	fresh(700.0)
	walk(300.0, 1500.0)
	walk(200.0, 600.0, 400.0, ONE, elsewhere)
	walk(900.0, 1100.0)
	line = t.trails.line_in(here, ONE)
	check("coming back later starts a new line (%d to %d)" % [line.low, line.high], t.trails.size() == 2 and line.low == 900.0)


func _notices() -> void:
	fresh(900.0)
	walk(300.0, 1500.0, 600.0)
	for mark: Dictionary in t.marks[here]:
		mark.at -= 1.0
	t.trails.of[ONE][here].at -= 1.0
	check("it notices the trail between two marks, an hour later", t.near(here, 1200.0, Mimic.SMELLS, 0, ONE).is_empty() and m._take_up_trail() and m._trail_of == ONE)
	fresh(900.0)
	walk(300.0, 1500.0)
	m._walk_off()
	m.state = Mimic.State.ROAM
	m.calm = 0.0
	m.x = 900.0
	m.place = here
	check("being done with the survivor makes it forget nobody else", m._take_up_trail())
	fresh(900.0)
	walk(300.0, 1500.0, 400.0, "player")
	check("the survivor's own is noticed the same way", m._take_up_trail() and m._trail_of == "player")
	m._walk_off()
	m.calm = 0.0
	m.x = 900.0
	m.place = here
	check("and is done with after that", not m._take_up_trail())
	var folk := game.alife.add({id = "kit_marlow", faction = "survivors", name = "Kit Marlow", look = {}, home = "apt_2406", does = "settles", place = "apt_2406", x = 300.0}) as Folk
	fresh(900.0)
	walk(300.0, 1500.0, 400.0, folk.id_of())
	m.hunt.last_kill = t.now()
	m.hunger.level = 0.0
	check("on a day on which it lets residents live it still finds out where they are", m.hunt.is_sated() and m._take_up_trail())
	m.state = Mimic.State.ROAM
	m.hunt.last_kill = -INF
	check("and follows them on others", m._take_up_trail())
	m.state = Mimic.State.ROAM
	m.knows_food.append("folk:" + folk.id_of())
	check("but never of somebody it knows to be dead", not m._take_up_trail())
	m.knows_food.clear()


func _follows() -> void:
	var stairs: Array = game.building.ways(here).filter(func(one: Array) -> bool: return one[3] in [Building.Way.CORNER, Building.Way.STAIRS])[0]
	fresh(stairs[1])
	walk(stairs[2], stairs[2] + (600.0 if stairs[2] < 400.0 else -600.0), 300.0, ONE, stairs[0])
	check("it smells what lies round the corner", m._take_up_trail() and m._trail_to.place == stairs[0])
	fresh(800.0)
	walk(stairs[2], stairs[2] + (600.0 if stairs[2] < 400.0 else -600.0), 300.0, ONE, stairs[0])
	check("only from close to it", not m._take_up_trail())
	var way: Array = game.building.ways(here).filter(func(one: Array) -> bool: return one[3] == Building.Way.CORNER)[0]
	fresh(way[1] + (600.0 if way[1] < 400.0 else -600.0))
	var from := m.x
	walk(from, way[1])
	var into := 1.0 if way[2] < game.building.width(way[0]) / 2.0 else -1.0
	walk(way[2] + into * 100.0, way[2] + into * 900.0, 400.0, ONE, way[0])
	check("it takes it up", m._take_up_trail())
	var steps := m._examined
	track(60.0)
	var known: Dictionary = m.senses.last_known(ONE)
	check("and follows round the corner to the end in %d stops (%s at %d)" % [m._examined - steps, Building.short(known.get("place", "nowhere")), known.get("x", 0.0)], known.get("place", "") == way[0] and absf(known.x - way[2] - into * 900.0) < 1.0 and m._examined - steps <= 3)
	check("which says nothing about where they are now", not m.senses.has(ONE) and known.how == "track")
	check("read is read", not m._take_up_trail(2000.0) and t.trails.size() == 0)


func _ends_at_door() -> void:
	var way: Array = game.building.ways(here).filter(func(one: Array) -> bool: return one[3] == Building.Way.DOOR and one[0] != Mimic.APARTMENT and Building.ROOMS.has(Building.short(one[0])) and one[1] > 700.0)[0]
	var room := Building.short(way[0])
	fresh(way[1] - 600.0)
	walk(way[1] - 600.0, way[1] - 200.0)
	m._take_up_trail()
	track(40.0)
	check("a trail that stops short of a door makes it suspect that room (%s %.2f, %s)" % [room, m.hunt.score(room), Mimic.State.keys()[m.state]], m.hunt.score(room) > 0.3)


func _wiped() -> void:
	fresh(900.0)
	walk(300.0, 1500.0)
	t.scrub(here, 1000.0, 1600.0)
	var line := t.trails.line_in(here, ONE)
	check("what was wiped no longer says where they went (%s)" % line, line.x == 1000.0 and line.side == 0.0)
	t.scrub(here, 0.0, 2000.0)
	check("all wiped, nothing is left", t.trails.size() == 0)
	fresh(900.0)
	walk(300.0, 1500.0, 400.0, "player")
	t.scrub(here, 0.0, 2000.0)
	check("the survivor's as well", not m._take_up_trail(2000.0))


func _kept() -> void:
	fresh(900.0)
	walk(300.0, 1500.0)
	var kept := t.to_save()
	t.trails.of.clear()
	t.from_save(kept)
	check("a save keeps them", t.trails.line_in(here, ONE).get("x", 0.0) == 1500.0)
	kept.erase("trails")
	t.from_save(kept)
	check("a save from before has none", t.trails.size() == 0)
	var there := Building.place("hall_24_east")
	for i in 40:
		t.add(there, 20.0 * i, "print", 0.8, 1.0, "resident_%d" % i)
	for mark: Dictionary in t.marks[there]:
		mark.at -= 0.3
	t._tidy()
	check("prints that tell nobody anything are cleared out (%d)" % t.marks[there].size(), t.marks[there].is_empty() and t.trails.size() == 40)
