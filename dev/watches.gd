extends "res://dev/hunted.gd"
## Development only: with a beam in its face the mimic backs away and watches, less every time. At first sight it may
## only look on. It follows trails to the survivor's door, comes back once it knows it, and forgets it again.
## After `--`: the folder for pictures.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 4)
	await wait(0.5)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	game.building.live[25] = false
	game._mind_power()
	await _backs_away()
	_looks_on()
	_follows_home()
	print("WRONG in total: ", bad)
	get_tree().quit()


func live(seconds: float, until_it := Callable()) -> bool:
	while seconds > 0.0:
		game.mimic._live(0.05)
		seconds -= 0.05
		if until_it and until_it.call():
			return true
	return false


func _blind(x_there: float) -> void:
	var m := game.mimic
	set_up(700.0, x_there, -1.0)
	game.survivor.facing = 1.0
	m._watch_rests = 0.0
	m.calm = 0.0
	m.pressure = 0.0
	m.heard_x = 700.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.5
	m._blinded = true
	m.state = Mimic.State.HURT
	m._wait = 0.3


func _backs_away() -> void:
	var m := game.mimic
	m.learned = {"flashlight": 1.0}
	_blind(860.0)
	await until(func() -> bool: return m.state == Mimic.State.WATCH, 3.0)
	check("after the beam it does not charge, it watches", m.state == Mimic.State.WATCH)
	var closest := INF
	for i in 50:
		await wait(0.1)
		closest = minf(closest, m.gap())
	check("it backs away (%.0f, never closer than %.0f) and faces the survivor" % [m.gap(), closest], m.gap() > 240.0 and closest > 120.0 and m.facing < 0.0)
	await picture("watching")
	check("and in the end it follows or leaves (%s)" % Mimic.State.keys()[m.state], live(40.0, func() -> bool: return m.state != Mimic.State.WATCH))
	m.learned = {"flashlight": 3.0}
	_blind(860.0)
	live(1.0)
	check("used to the light, it does not back away any more (%s)" % Mimic.State.keys()[m.state], m.state in [Mimic.State.HUNT, Mimic.State.STALK, Mimic.State.GRAB])
	game.survivor.let_go()


func _looks_on() -> void:
	var m := game.mimic
	var counts := []
	for times: float in [0.0, 6.0]:
		var watched := 0
		for i in 200:
			m.learned = {"watching": times}
			set_up(400.0, 800.0, -1.0)
			m.temper.observes = Mimic.TEMPERS.dumb.observes
			m._watch_rests = 0.0
			m._dare = 0.0
			m.state = Mimic.State.ROAM
			m.heard_x = 400.0
			m.heard_in = m.place
			m.sure = 1.0
			m._sensed_ago = 0.0
			m._hunt()
			watched += 1 if m.state == Mimic.State.WATCH else 0
		counts.append(watched)
	check("at first it only looks on about every second time, later hardly ever: %s of 200" % [counts], counts[0] > 70 and counts[0] < 130 and counts[1] < 40)


func _follows_home() -> void:
	var m := game.mimic
	m.learned = {}
	game._show(Mimic.APARTMENT)
	game.survivor.place(1400.0)
	game.survivor.holding_breath = true
	game.clock.hour = 9.0
	for time in 2:
		m.settle()
		m.temper.observes = 0.0
		m.place = Mimic.HALLWAY
		m.x = 900.0
		m._floor = 25
		m._visit = 600.0
		m._home_rests = 0.0
		m._followed = game.traces.count
		for at: float in [800.0, 700.0, 600.0, 500.0, 400.0, 300.0]:
			game.traces.add(Mimic.HALLWAY, at, "scuff")
		game.traces.add(Mimic.APARTMENT, 1300.0, "scuff")
		m._take_up_trail(200.0)
		var tells := m.home_known
		live(90.0, func() -> bool: return m.home_known > tells)
		check("a trail to the own door tells it something (%.1f, %s)" % [m.home_known, Mimic.State.keys()[m.state]], m.home_known > tells)
	check("the second time it knows", m.knows_home())
	check("and the survivor knows it, too", "It followed me home." in game.said and "It knows where I live." in game.said)
	m.settle()
	m._floor = 25
	m._visit = 900.0
	m.place = Mimic.HALLWAY
	m.x = 1200.0
	m._home_in = 0.0
	m._next_walk()
	var blows := [0]
	var stood := live(120.0, func() -> bool:
		blows[0] += 1 if m.state == Mimic.State.BANG else 0
		return m.state == Mimic.State.LURK and m._outside == Mimic.APARTMENT)
	check("now it comes by and listens at the door (%s at %.0f)" % [Mimic.State.keys()[m.state], m.x], stood and m.place == Mimic.HALLWAY)
	live(20.0, func() -> bool:
		blows[0] += 1 if m.state == Mimic.State.BANG else 0
		return false)
	check("without a sound inside it does not break it, and leaves (%.0f)" % m.x, blows[0] == 0 and absf(m.x - 288.0) > 200.0)
	m.pass_hours(24.0)
	check("a day without a trail, and it is not sure any more (%.2f)" % m.home_known, not m.knows_home())
