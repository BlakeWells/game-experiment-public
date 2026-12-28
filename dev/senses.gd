extends "res://dev/bold.gd"
## Development only: what the mimic hears and smells, how it chases, and that close things come before a trail.
## Lives through it without waiting.


func _ready() -> void:
	seed(5)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.mimic.set_process(false)
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor
	gate.locked = false
	gate.is_open = true
	game.clock.hour = 21.0
	game.building.live[25] = false
	game._mind_power()
	await _ears()
	await _first()
	await _doors()
	await _behind()
	await _nose()
	await _bottle()
	print("WRONG in total: ", bad)
	get_tree().quit()


func fresh(room: String, x: float, met := 2) -> Mimic:
	var m := put(room, x)
	m.met = met
	m.roused = 0.0
	m.sure = 0.0
	m.fury = 0.0
	m.anger = 0.0
	m._chase = 0.0
	m._after = 0.0
	m.unrest = 0.0
	m._followed = game.traces.count
	m.state = Mimic.State.LISTEN
	m._wait = 60.0
	m._to_sniff = 1000.0
	return m


## So many steps of that loudness, somewhere. True when it wants to know.
func steps(m: Mimic, room: String, x: float, loud: float, many := 6) -> bool:
	for i in many:
		m.hear(Building.place(room), x, loud)
	return m.sure > 0.0


func _ears() -> void:
	await go("apt_2408", 600.0)
	check("walking is heard at the other end of the hall", steps(fresh("hall_25_south", 1100.0), "hall_25_south", 300.0, 0.32))
	var m := fresh("hall_25_south", 700.0)
	var round := false
	for way: Array in game.building.ways(m.place):
		if way[3] == Building.Way.CORNER:
			m = fresh("hall_25_south", clampf(way[1], 200.0, game.building.width(m.place) - 200.0))
			var into := 180.0 if way[2] < 200.0 else -180.0
			print("corner to ", Building.short(way[0]), " at ", way[1], ", things between: ", game.building._bars(way[0], way[2], way[2] + into).size() + game.building._bars(m.place, way[1], m.x).size())
			round = steps(m, Building.short(way[0]), way[2] + into, 0.32) or round
	check("but not round the corner", not round)
	var opposite := fresh("hall_25_south", 700.0)
	check("nor on the opposite side", not steps(opposite, "hallway", 700.0, 0.32))
	check("sneaking is not, from 150 pixels", not steps(fresh("hall_25_south", 700.0), "hall_25_south", 550.0, 0.07))
	check("sprinting is heard round the corner", steps(fresh("hall_25_south", 700.0), "hall_25_west", 700.0, 0.9))
	check("but not on the opposite side", not steps(fresh("hall_25_south", 700.0), "hallway", 700.0, 0.9))
	check("before the first meeting walking is ignored", not steps(fresh("hall_25_south", 1100.0, 0), "hall_25_south", 300.0, 0.32))
	check("and sprinting is not", steps(fresh("hall_25_south", 1100.0, 0), "hall_25_west", 600.0, 0.9))
	m = fresh("hall_25_west", 700.0, 0)
	m.hear(Mimic.HALLWAY, 700.0, Tripwire.LOUD, true)
	check("a trap calls it from the next hall (%s)" % Mimic.State.keys()[m.state], m.state in [Mimic.State.GO, Mimic.State.LURE] and game.building.floor_of(m.heard_in) == 25)


func _first() -> void:
	await go("hall_25_south", 500.0)
	var m := fresh("hall_25_south", 950.0, 0)
	sees_them(m)
	check("the first meeting is a chase", m.state == Mimic.State.HUNT)
	m._live(0.05)
	check("and it screams", m._screams > 0.0 and m.met == 1)
	var took := live(12.0, func() -> bool: return m.gap() < 40.0)
	check("then it comes (%.1f s for 450 pixels)" % took, took > 3.0 and took < 6.5)


func _doors() -> void:
	var door: float = Building.ROOMS.apt_2502[2]
	await go("hall_25_west", door)
	game.building.doors[Building.place("apt_2502")] = 0
	var m := fresh("hall_25_west", door + 250.0, 3)
	sees_them(m)
	m.state = Mimic.State.HUNT
	m._chase = 15.0
	live(0.2)
	await go("apt_2502", 600.0)
	var took := live(20.0, func() -> bool: return m.place == Building.place("apt_2502"))
	check("it comes through the door after them (%.1f s)" % took, took < 5.0)
	took = live(20.0, func() -> bool: return m.gap() < 60.0)
	check("and is still after them inside (%.1f s, %s)" % [took, Mimic.State.keys()[m.state]], took < 12.0)
	# And round a corner.
	await go("hall_25_south", 200.0)
	m = fresh("hall_25_south", 420.0, 3)
	sees_them(m)
	m.state = Mimic.State.HUNT
	live(0.2)
	var next: Array = game.building.ways(m.place).filter(func(way: Array) -> bool: return way[3] == Building.Way.CORNER and way[1] < 200.0)[0]
	await go(Building.short(next[0]), next[2] + (300.0 if next[2] < 300.0 else -300.0))
	took = live(20.0, func() -> bool: return m.is_here())
	check("round the corner as well (%.1f s)" % took, took < 6.0)


func _behind() -> void:
	var turned := 0
	for i in 10:
		await go("hall_25_south", 300.0)
		game.traces.marks.clear()
		game.traces.trails.of.clear()
		for n in 8:
			game.traces.add(Building.place("hall_25_south"), 560.0 + 80.0 * n, "print", 1.0, 1.0)
		var m := fresh("hall_25_south", 540.0)
		m._followed = 0
		m._to_sniff = 1.0
		m._take_up_trail(Traces.GAP)
		var past := 0.0
		while past < 6.0 and m.state == Mimic.State.TRACK:
			m._live(0.05)
			past += 0.05
			if fmod(past, 0.4) < 0.05:
				m.hear(m.place, 300.0, 0.32)
		turned += 1 if m.state != Mimic.State.TRACK and m.heard_x < m.x else 0
	check("it turns to steps behind it instead of following the trail (%d of 10)" % turned, turned == 10)


func _nose() -> void:
	await go("hall_25_south", 300.0)
	var m := fresh("hall_25_south", 800.0)
	game.body.injuries.clear()
	game.traces.heat = 0.0
	var clean := m.smells_them(500.0)
	game.traces.washed(12.0)
	var washed := m.smells_them(500.0)
	game.body.hurt("left_arm", "deep")
	var bleeds := m.smells_them(1200.0)
	game.traces.washed_until = 0.0
	game.body.injuries.clear()
	print("one breath finds them: %.2f, washed %.2f, bleeding from far away %.2f" % [clean, washed, bleeds])
	check("washing helps, blood carries", washed < clean * 0.4 and bleeds > 0.1 and bleeds < 0.7)
	var found := 0
	for i in 20:
		m = fresh("hall_25_south", 900.0)
		m._to_sniff = 1.0
		game.survivor.holding_breath = false
		live(12.0, func() -> bool: return m.sure > 0.0)
		found += 1 if m.sure > 0.0 else 0
	game.survivor.holding_breath = false
	check("standing still 600 pixels away it mostly finds them in 12 seconds (%d of 20)" % found, found > 8 and found < 20)


func _bottle() -> void:
	await go("hall_25_south", 400.0)
	var m := fresh("hall_25_south", 560.0)
	m.state = Mimic.State.HUNT
	var flying := Thrown.new()
	flying.setup(game, Item.new("bottle"), Vector2(400, 220), Vector2(800, Stash.FLOOR - 4.0))
	game.level.add_child(flying)
	await wait(1.0)
	check("a bottle that hits it stops it (%s, %.1f s)" % [Mimic.State.keys()[m.state], m._wait], m.state == Mimic.State.HURT and m._wait > 3.0)
	check("and makes it angry (%.2f)" % m.anger, m.anger > 0.25)
	var before := m._wait
	live(before + 0.2)
	check("then it comes", m.state in [Mimic.State.HUNT, Mimic.State.STALK])
	m.anger = 0.9
	m.be_struck()
	check("too much of that makes it furious", m.fury > 200.0)
