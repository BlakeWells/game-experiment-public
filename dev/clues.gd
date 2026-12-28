extends "res://dev/senses.gd"
## Development only: clues are read once and then gone, new ones count and old ones do not, and where there are none it
## guesses. Alarms, the smell of a bed, warmth and pain. Lives through it without waiting.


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
	await _reads()
	await _guesses()
	await _alarm()
	await _bed()
	_body()
	await _phone()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _reads() -> void:
	await go("apt_2408", 600.0)
	var t := game.traces
	var hall := Building.place("hall_25_south")
	t.marks.clear()
	for n in 4: # an old walk to the left, a new one to the right
		t.add(hall, 440.0 - 90.0 * n, "print", 1.0, -1.0)
	for mark: Dictionary in t.in_place(hall):
		mark.at -= 0.1
	for n in 4:
		t.add(hall, 500.0 + 160.0 * n, "print", 1.0, 1.0)
	var m := fresh("hall_25_south", 460.0)
	m._followed = 0
	m.met = 1
	GameMap.now["cast"] = {father = {intelligence = 4}} # what a worse one makes of it is in dev/stats
	check("it finds the trail", m._take_up_trail(Traces.GAP))
	var least := m.x
	live(40.0, func() -> bool:
		least = minf(least, m.x)
		return m.state != Mimic.State.TRACK)
	check("it follows the new one, never the old one (from %d to %d)" % [least, m.x], m.x > 900.0 and least > 440.0)
	check("what it has read is gone (%d left)" % t.in_place(hall).size(), t.in_place(hall).size() <= 2)
	check("and it knows that they went right", m.knows.player.side > 0.0 and m.curiosity > 0.0)
	t.add(hall, 300.0, "blood", 1.0)
	t.add(hall, 320.0, "print", 1.0)
	t.scrub(hall, 310.0, 330.0)
	check("a broom takes what lies there", t.in_place(hall).any(func(one: Dictionary) -> bool: return one.x == 300.0) and not t.in_place(hall).any(func(one: Dictionary) -> bool: return one.x == 320.0))
	t.add(hall, 500.0, "print", 1.0, 1.0, "somebody")
	t.add(hall, 510.0, "print", 1.0, 1.0)
	check("others leave their own", Traces.whose(t.in_place(hall)[-2]) == "somebody" and Traces.whose(t.in_place(hall)[-1]) == "player")


func _guesses() -> void:
	await go("apt_2408", 600.0)
	game.traces.marks.clear()
	var door: float = Building.ROOMS.apt_2502[2]
	game.building.doors[Building.place("apt_2502")] = 0
	var m := fresh("hall_25_west", door - 200.0)
	m.calm = 0.0
	m._know(m.place, door - 60.0, 1.0)
	m._lose_sight()
	check("without a trail it tries the door they were heading for (%s)" % Building.short(m.heard_in), m.state == Mimic.State.GO and m.heard_in == Building.place("apt_2502"))
	m = fresh("hall_25_south", 500.0)
	m._know(m.place, 200.0, -1.0)
	m._lose_sight()
	var first := Building.short(m.heard_in)
	live(40.0, func() -> bool: return m.place != Building.place("hall_25_south"))
	check("or the corner (%s, %s)" % [first, Building.short(m.place)], m.place == m.heard_in and m.place != Building.place("hall_25_south"))
	m._know(m.place, m.x, 1.0, game.traces.now() - 2.0)
	check("old news change nothing", m.knows.player.at > game.traces.now() - 1.0)


func _alarm() -> void:
	await go("apt_2408", 600.0)
	var m := fresh("hall_24_south", 700.0)
	m.met = 1
	m.alarm(Building.place("hall_25_west"))
	var been := {}
	var took := live(240.0, func() -> bool:
		if game.building.is_hall(m.place) and game.building.floor_of(m.place) == 25:
			been[m.place] = true
		return been.size() == 4)
	# The shutter in the south is down and there is rubble in the north, so not all of them can be reached.
	check("an alarm makes it search the whole floor (%d halls in %.0f s)" % [been.size(), took], been.size() >= 3)


func _bed() -> void:
	await go("apt_2408", 600.0)
	var room := Building.place("apt_2502")
	game.last_slept = {place = room, x = 700.0, hour = game.traces.now() - 5.0}
	var m := fresh("hall_25_west", Building.ROOMS.apt_2502[2] - 100.0)
	m.met = 1
	m.heat.clear()
	m.state = Mimic.State.ROAM
	m._goal_in = room
	m._goal = 300.0
	var near := [INF]
	live(60.0, func() -> bool:
		if m.place == room:
			near[0] = minf(near[0], absf(m.x - 700.0))
		return m.heat.get(room, 0.0) > 3.0)
	check("it finds the spot where somebody slept (%d)" % near[0], near[0] < 10.0 and m.heat.get(room, 0.0) > 3.0)
	var left := live(60.0, func() -> bool: return m.place != room)
	check("and then it goes (%.0f s)" % left, left < 59.0)
	var home := game.building.doors[Mimic.APARTMENT] as int
	game.building.doors[Mimic.APARTMENT] = 0
	game.last_slept = {place = Mimic.APARTMENT, x = 900.0, hour = game.traces.now() - 5.0}
	m = fresh("hallway", Building.ROOMS.office_apartment[2] - 60.0)
	m.home_known = 0.0
	m.state = Mimic.State.ROAM
	m._goal_in = Mimic.APARTMENT
	m._goal = 1200.0
	live(90.0, func() -> bool: return m.knows_home())
	check("a bed tells it where they live", m.knows_home())
	game.building.doors[Mimic.APARTMENT] = home


func _body() -> void:
	var n := game.needs
	n.warmth = 37.0
	for i in 60:
		n.warm_up(1.0, true, true, 18.0, 7.0)
	var ran := n.sweating()
	for i in 90:
		n.warm_up(1.0, false, true, 18.0, 7.0)
	var cooled := n.sweating()
	n.warmth = 37.0
	for i in 400:
		n.warm_up(1.0, false, false, 18.0, 16.0)
	var coat := n.sweating()
	n.warmth = 37.0
	for i in 400:
		n.warm_up(1.0, false, false, 4.0, 2.0)
	print("sweat after a minute's sprint %.2f, then walking %.2f, in thick clothes %.2f, outside in a shirt %.1f degrees, %s" % [ran, cooled, coat, n.warmth, n.words_for_warmth()])
	check("sprinting makes one sweat, walking lets it dry", ran > 0.7 and cooled < 0.2)
	check("thick clothes do a little, thin ones outside freeze", coat > 0.0 and coat < 0.7 and n.freezing() > 0.2)
	n.warmth = 37.0
	var b := game.body
	b.injuries.clear()
	check("nothing hurts", b.pain() == 0.0)
	b.hurt("torso", "deep")
	b.hurt("left_leg", "cut")
	var hurts := b.pain()
	b.numb(4.0)
	var numb := b.pain()
	b.pass_time(5.0)
	check("wounds do, less with painkillers, for a while (%.2f, %.2f, %.2f)" % [hurts, numb, b.pain()], hurts > 0.6 and numb < 0.25 and b.pain() > 0.6)
	b.injuries.clear()


func _phone() -> void:
	game._show(Mimic.APARTMENT)
	await stand(900.0)
	game.open_phone()
	check("P opens the phone", game.bag_screen.visible and game.bag_screen.page is PhonePage)
	game.bag_screen.close()
	var t := game.traces
	t.marks.clear()
	for i in 200:
		t.touch(Mimic.APARTMENT, 900.0 + i * 20.0)
	check("hands leave something now and then", t.in_place(Mimic.APARTMENT).size() > 5)
