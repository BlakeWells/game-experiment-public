extends "res://dev/locks.gd"
## Development only: the mimic gets bolder with every meeting, does not let go, finds the home by itself,
## and is awake at night. Lives through it without waiting.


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
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor # else it is shut in
	gate.locked = false
	gate.is_open = true
	gate.amount = 1.0
	game.clock.hour = 21.0
	game.building.live[25] = false # it keeps out of bright halls
	game._mind_power()
	var only := OS.get_cmdline_user_args() # parts that do not need each other: "meets", "lasts", "seeks"
	if not only or "meets" in only:
		await _first_meeting()
		_hours()
	if not only or "lasts" in only:
		await _persistence()
	if not only or "seeks" in only:
		await _seeking()
	print("WRONG in total: ", bad)
	get_tree().quit()


func go(short: String, x: float) -> void:
	game._show(Building.place(short))
	await stand(x)


func put(room: String, x: float) -> Mimic:
	var m := game.mimic
	m.settle()
	m.turned = 1.0 # past the moment in which it stands still and turns
	m.place = Building.place(room)
	m.x = x
	m._floor = game.building.floor_of(m.place)
	m._visit = 900.0
	m._dare = 0.0
	m._watch_rests = 0.0
	m.pressure = 0.0
	m.calm = 0.0
	m.pain = 0.0
	return m


func live(seconds: float, done := Callable()) -> float:
	var past := 0.0
	while past < seconds:
		game.mimic._live(0.05)
		past += 0.05
		if done and done.call():
			break
	return past


func sees_them(m: Mimic) -> void:
	m.heard_x = game.survivor.world_x
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.6
	m._hunt()


func _first_meeting() -> void:
	game.clock.hour = 21.0
	await go("hall_25_south", 500.0)
	game.building.live[25] = false
	game._mind_power()
	var always := true
	for i in 20:
		var m := put("hall_25_south", 900.0)
		m.met = 0
		m.learned.clear()
		sees_them(m)
		always = always and m.state == Mimic.State.HUNT
	check("the first time it always comes for them", always)
	var m := put("hall_25_south", 900.0)
	m.met = 1
	m._chase = 0.0
	m._met_rests = 60.0
	m.heard_x = 500.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.0
	m._begin_watching()
	var took := live(20.0, func() -> bool: return m.state != Mimic.State.WATCH)
	check("somebody who stays gets attacked (after %.1f s, %s)" % [took, Mimic.State.keys()[m.state]], m.state == Mimic.State.HUNT and took > 3.0 and took < 10.0)
	check("that was one meeting (%d)" % m.met, m.met == 1)
	m.met = 4
	m.learned.clear()
	var watched := 0
	for i in 100:
		m.learned.clear()
		put("hall_25_south", 900.0)
		m._chase = 0.0
		sees_them(m)
		watched += 1 if m.state == Mimic.State.WATCH else 0
	check("later it rarely waits (%d of 100)" % watched, watched > 5 and watched < 40)


func _persistence() -> void:
	# They were seen in the south hall, and are now far away.
	var kept := []
	for bold: int in [1, 4]:
		var sum := 0.0
		for i in 6:
			await go("hall_25_south", 500.0)
			var m := put("hall_25_south", 800.0)
			m.met = bold
			m._met_rests = 30.0
			m.state = Mimic.State.STALK
			m.heard_x = 500.0
			m.heard_in = m.place
			m.sure = 1.0
			m._sensed_ago = 0.0
			live(0.1)
			game._show(Building.place("apt_2408"))
			sum += live(400.0, func() -> bool: return m.state in [Mimic.State.OFF, Mimic.State.LEAVE] or m.calm > 0.0 or m._after <= 0.0)
		kept.append(sum / 6.0)
	check("it goes on looking (%.0f s at first, %.0f s later)" % kept, kept[0] > 50.0 and kept[1] > kept[0] + 40.0)
	# Seen on floor 24, it follows up the stairs.
	await go("hall_24_west", 700.0)
	var m := put("hall_24_west", 1000.0)
	m.met = 3
	m.state = Mimic.State.STALK
	m.heard_x = 700.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	live(0.1)
	game._show(Building.place("hall_25_west"))
	await stand(1000.0)
	m.heard_in = Building.place("hall_25_west")
	m.heard_x = 1000.0
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.6
	var up := live(90.0, func() -> bool: return game.building.floor_of(m.place) == 25 and game.building.is_hall(m.place))
	check("it follows to floor 25 (after %.0f s)" % up, up < 89.0)
	# Without being called.
	await go("apt_2408", 600.0)
	var times := 0
	for i in 12:
		m = put("hall_24_north", 600.0)
		m._visit = 0.0
		m.met = 4
		m._after = 0.0
		m._next_walk()
		times += 1 if live(300.0, func() -> bool: return game.building.floor_of(m.place) == 25) < 299.0 else 0
	check("and later comes up by itself (%d of 12 within five minutes)" % times, times >= 6)


func _seeking() -> void:
	for one in game.carrion.all(): # it would be busy with those
		one.body.left = 0.0
	await go("office_apartment", 900.0)
	var door: float = Building.ROOMS.office_apartment[2]
	var found := {}
	for bold: int in [1, 3]:
		var took := []
		for i in 4:
			game.traces.marks.clear()
			for n in 4:
				game.traces.add(Mimic.HALLWAY, door - 30.0 + 20.0 * n, "print", 0.9)
			var m := put("hall_25_west", 1100.0) # from the stairs
			m.met = bold
			m.home_known = 0.0
			m._home_rests = 0.0
			m._checked.clear()
			m._followed = game.traces.count # it does not come along a trail, it examines doors
			m._after = 0.0
			took.append(live(1500.0, func() -> bool:
				m._visit = 900.0
				m.hunger.level = 0.5
				m.mood.now.y = 0.6
				game.clock.hour = 21.0
				return m.knows_home()))
		found[bold] = took
	game.building.live[25] = true
	game._mind_power()
	game.mimic.mood.now.y = -0.6
	var shy := game.mimic._shuns(Mimic.HALLWAY)
	game.mimic.mood.now.y = 0.9
	check("with the lamps on in that hall a timid one stays out, a confident one does not", shy and not game.mimic._shuns(Mimic.HALLWAY))
	game.building.live[25] = false
	game._mind_power()
	print("seconds until it knows the home: ", found)
	check("after the first meeting it does not look for the home", found[1].all(func(s: float) -> bool: return s > 1490.0))
	check("after the third it finds it within minutes", found[3].filter(func(s: float) -> bool: return s < 1200.0).size() >= 3)


func _hours() -> void:
	var m := game.mimic
	m.state = Mimic.State.ROAM
	m._unfinished = ""
	m.place = Building.place("hall_24_south")
	m.hunger.level = 0.3
	var awake := 0
	var told := []
	m._after = 0.0
	for day in range(1, 11):
		var hours := []
		for hour in range(7, 19):
			game.clock.day = day
			game.clock.hour = hour + 0.5
			if not m.is_asleep_time() and not m.is_feeding_time():
				awake += 1
				hours.append(hour)
		told.append(hours)
	print("patrols by day: ", told)
	check("by day it rests only a few hours (%d of 120 on its feet)" % awake, awake > 60 and awake < 90)
	game.clock.day = 1
	game.clock.hour = 7.2
	check("on the first morning, too", m.is_asleep_time())
	game.clock.hour = 1.0
	check("at night it does not", not m.is_asleep_time())
	game.clock.hour = 8.0
	m._after = 30.0
	check("nor while it looks for somebody", m._due_at().is_empty())
