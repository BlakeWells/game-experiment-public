extends "res://dev/trails.gd"
## Development only: what the mimic learns and remembers: closets, halls, a home, its nest, and words.


func _ready() -> void:
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	game.converts.turning.wants_from = INF # from the first evening on it would look for a body
	get_window().unfocusable = true
	game.help.visible = false
	seed(int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 6)
	await wait(0.5)
	m = game.mimic
	s = game.survivor
	t = game.traces
	game.clock.hour = 21.0
	await _closets()
	await _home()
	await _nest()
	await _balcony()
	await _evidence()
	_by_the_clock()
	_doors()
	_home_door()
	_light()
	_slept()
	await _words()
	Engine.time_scale = 1.0
	print("WRONG in total: ", bad)
	get_tree().quit()


## An hour of the day in which it sleeps and does not walk its rounds.
func _asleep() -> float:
	for hour in range(9, 19):
		game.clock.hour = hour + 0.2
		if m.is_asleep_time():
			return hour + 0.2
	return 9.0


## Hidden and without a breath, which fools it, until it has learned to look inside.
func _closets() -> void:
	game._show(Mimic.APARTMENT)
	var closet: Closet
	for node in game.level.get_children():
		if node is Closet and not node.bare:
			closet = node
	for knows: bool in [false, true]:
		s.place(closet.position.x)
		await wait(0.2)
		game.hide_in(closet)
		await until(func() -> bool: return s.is_hidden(), 4.0)
		m.settle()
		m.place = Mimic.APARTMENT
		m.x = closet.position.x + 200.0
		m.learned = {"closets": 3.0} if knows else {}
		m.heard_x = closet.position.x
		m._begin_search()
		m._spots = 2
		var opened := false
		var left := 24.0
		while left > 0.0 and not game.is_seized():
			await get_tree().process_frame
			left -= get_process_delta_time()
			s.breath = 1.0
			s.wants_to_hold = true
			game.keys_work = false
			opened = opened or m.state == Mimic.State.OPEN
			if m.state in [Mimic.State.ROAM, Mimic.State.LEAVE]: # give it every chance to try
				m._begin_search()
				m._spots = 2
		check("%s it %s the closet" % ["having learned," if knows else "at first", "opens" if knows else "leaves alone"] + (" (opened %s, seized %s)" % [opened, game.is_seized()]), opened == knows and game.is_seized() == knows)
		game.keys_work = true
		s.wants_to_hold = false
		m.leave()
		s.let_go()
		await wait(0.3)
		if s.is_hiding():
			s.come_out()
			await until(func() -> bool: return s.is_free(), 4.0)
		game._closet = null


## A trail to a shut door: it waits outside, and only breaks in where it has found somebody often.
func _home() -> void:
	game._show(Mimic.APARTMENT)
	game.level.set_power(false)
	s.place(400.0)
	await wait(0.2)
	Engine.time_scale = 4.0
	var hall := Mimic.HALLWAY
	game.building.plugs[hall] = false # its fear of light is for dev/floors
	(game.place_called(hall).get_node("JunctionBox") as JunctionBox).set_on(false)
	for known: bool in [false, true]:
		t.marks.clear()
		m.settle()
		m.place = hall
		m.x = 500.0
		m._followed = t.count
		t.add(hall, 400.0, "sweat")
		t.add(hall, 300.0, "sweat")
		t.add(Mimic.APARTMENT, 1640.0, "sweat")
		m.heat = {Mimic.APARTMENT: 3.2 if known else 0.0}
		m._heard_there = {Mimic.APARTMENT: 60.0} # a locked door only interests it with something behind it
		m._take_up_trail(200.0)
		var led := await until(func() -> bool: return m.state == Mimic.State.LURK, 20.0)
		check("the trail leads it to the door (%s, %s at %d)" % [Mimic.State.keys()[m.state], Building.short(m.place), m.x], led)
		await wait(0.4)
		var feet := func() -> bool: return m._feet.get_parent() == game.level and m._feet.current_energy() > 0.0
		if not known:
			check("its feet stand in the light", feet.call())
			s.place(1540.0)
			await wait(1.5)
			await picture("at_the_door")
			s.place(400.0)
		await until(func() -> bool: return m.state != Mimic.State.LURK, 30.0)
		await wait(0.2)
		check("then it %s (%s)" % ["breaks in" if known else "goes away", Mimic.State.keys()[m.state]], (m.state == Mimic.State.BANG) == known)
		check("and the feet are gone", not feet.call())
		if not known:
			await wait(8.0)
			check("it walks off (%d)" % m.x, m.state != Mimic.State.LURK and (m.place != hall or absf(m.x - 288.0) > 200.0))
	Engine.time_scale = 1.0
	m.leave()


func _nest() -> void:
	m.settle()
	game.clock.hour = _asleep()
	m._next_walk()
	check("in the morning it goes to its nest", m._goal_in == Mimic.NEST)
	game.clock.hour = 21.0
	m.heat = {Building.place("hall_24_north"): 4.0}
	var went := 0
	for i in 200:
		m.place = Building.place("hall_24_south")
		m._floor = Mimic.HOME
		m._trouble = 0.0
		m._next_walk()
		if m._goal_in == Building.place("hall_24_north"):
			went += 1
	check("it goes back where it found much (%d of 200)" % went, went > 90)


func _words() -> void:
	game.said = []
	game.say("Something heard that. Below me.")
	game.hear_words(game.level.scene_file_path, s.world_x + 120.0)
	await wait(2.0)
	check("it says something like it: %s" % game.whisper.words, game.whisper.visible and game.whisper.words != "" and not game.whisper.words.begins_with("something heard that below"))
	await picture("whisper")


## A trail that ends at a balcony door again and again.
func _balcony() -> void:
	var flat := Building.place("apt_2404")
	var door := game.place_called(flat).get_node("BalconyDoor") as BalconyDoor
	for i in 3:
		m.settle()
		m.place = flat
		m.x = door.position.x
		m._end_of_trail()
		check("trail %d ends at the balcony, it %s" % [i + 1, "waits" if i == 2 else "searches"], (m._wait > 2.5) == (i == 2))


func _evidence() -> void:
	var flat := Building.place("apt_2404")
	var level := game.place_called(flat)
	m.settle()
	m.place = flat
	m.heat.clear()
	m._remembers.clear()
	m._look_round()
	var first: float = m.heat.get(flat, 0.0)
	m._look_round()
	check("nothing changed, nothing noticed", is_equal_approx(m.heat[flat], first * 2.0))
	for node in level.get_children():
		if node is Stash and node.items.count(null) < node.items.size():
			node.items.fill(null)
			break
	var before: float = m.heat[flat]
	m._look_round()
	check("an emptied drawer is noticed (%.2f, then %.2f)" % [before, m.heat[flat]], m.heat[flat] - before > first + 0.1)


## Lives for so many seconds, or until `each` says so. True when it did.
func live(seconds: float, each := Callable()) -> bool:
	while seconds > 0.0:
		m._live(0.05)
		seconds -= 0.05
		if each and each.call():
			return true
	return false


func _by_the_clock() -> void:
	game._show(Mimic.APARTMENT)
	s.place(800.0)
	m.settle()
	game.clock.hour = _asleep()
	check("by day it goes to its nest and sleeps", live(240.0, func() -> bool: return m.habit() == "asleep") and m.place == Mimic.NEST)
	m.hear(m.place, m.x + 200.0, 0.4)
	live(1.0)
	check("a step does not wake it", m.habit() == "asleep")
	m.hear(m.place, m.x + 100.0, 0.9)
	check("something loud does", m.habit() == "")
	check("and later it sleeps again (%s)" % Mimic.State.keys()[m.state], live(300.0, func() -> bool: return m.habit() == "asleep"))
	game.clock.hour = 19.1
	live(1.0)
	check("in the evening it gets up", m.habit() == "")
	game.clock.hour = 12.1
	m.last_meal = -1
	var food := game.carrion.called("apt_2408:Corpse")
	check("at noon it eats, beside the body (%s, %s at %d)" % [Mimic.State.keys()[m.state], Building.short(m.place), m.x], live(900.0, func() -> bool: return m.habit() == "eating") and m.place == food.place and absf(m.x - food.x) < 40.0)
	m.hear(m.place, m.x + 60.0, 0.3)
	check("busy, it does not mind a quiet sound", m.habit() == "eating")
	game._show(m.place)
	s.place(400.0)
	s.holding_breath = true
	s.place(m.x - 420.0)
	check("with somebody in the room it does not stay for the whole hour", live(150.0, func() -> bool: return m.habit() == ""))
	s.holding_breath = false
	game._show(Mimic.APARTMENT)
	s.place(800.0)


func _doors() -> void:
	game.clock.hour = 21.0
	var been := {}
	m.settle()
	var knocks := 0
	var before: Dictionary = game.building.doors.duplicate()
	live(3000.0, func() -> bool:
		been[Building.short(m.place)] = been.get(Building.short(m.place), 0.0) + 0.05
		knocks += 1 if m.state == Mimic.State.BANG else 0
		return false)
	var rooms: Array = been.keys().filter(func(short: String) -> bool: return Building.ROOMS.has(short))
	var shut: Array = rooms.filter(func(short: String) -> bool: return not m._is_unlocked(Building.place(short)) and not Building.WINDOWS.any(func(window: Array) -> bool: return window[0] == short) and not m._finds_grille(short)) # those it can reach over the fire escape or through the tin
	check("on its rounds it looks into rooms: %s" % been, rooms.size() >= 2)
	check("only behind doors that are not locked (%s)" % [shut], shut.is_empty())
	check("without a blow against any", knocks == 0 and before == game.building.doors)
	m.settle()
	m.place = Building.place("hall_24_west")
	var way: Array = game.building.way_to(m.place, Building.place("apt_2401"))
	m.x = way[1] - 40.0
	m._goal_in = Building.place("apt_2401")
	m._goal = 900.0
	m.state = Mimic.State.ROAM
	live(3.0)
	check("a locked door it leaves alone (%s)" % Mimic.State.keys()[m.state], m.place == Building.place("hall_24_west") and not m.state in [Mimic.State.BANG, Mimic.State.LURK])


func _light() -> void:
	var north := Building.place("hall_24_north")
	var b := game.building
	b.live[24] = true
	for node in game.place_called(north).get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = true
	b.plugs[north] = true
	check("the north hall is bright", b.is_bright(north))
	m.settle()
	var there := [0.0, 0.0]
	var log := []
	live(3000.0, func() -> bool:
		var told := "%s %s" % [Mimic.State.keys()[m.state], Building.short(m.place)]
		if log.is_empty() or log[-1].get_slice("|", 0) != told:
			log.append("%s|%d to %s %d calm %.0f" % [told, m.x, Building.short(m._goal_in), m._goal, m.calm])
		there[1] = there[1] + 0.05 if m.place == north else 0.0
		there[0] = maxf(there[0], there[1])
		return false)
	for i in log.size():
		if "hall_24_north" in log[i].get_slice("|", 0):
			print("LOG ", log.slice(maxi(0, i - 4), i + 12))
			break
	check("on its rounds it keeps out of it, or only crosses it (%.0f s at a time)" % there[0], there[0] < 45.0 and b.plugs[north])
	m.settle()
	m.place = Building.place("hall_24_east")
	m.x = 100.0
	m.hear(north, 1500.0, 1.0, true)
	check("a noise in there still draws it in", live(60.0, func() -> bool: return m.place == north))
	b.live[24] = false


func _slept() -> void:
	game.converts.turning.wants_from = INF # else it may turn its food into somebody meanwhile
	for one in game.carrion.all():
		one.body.left = 1.0
	for hour: float in [_asleep(), 12.5, 22.0]:
		game.clock.hour = hour
		m.last_meal = -1
		m.settle()
		m.place = Mimic.HALLWAY
		m.x = 288.0
		m.pass_hours(6.0)
		var wanted: String = "eating" if hour == 12.5 else ("" if hour == 22.0 else "asleep")
		check("after sleeping until %d it is %s in %s" % [hour, wanted if wanted else "about", Building.short(m.place)], m.habit() == wanted and m.place != Mimic.APARTMENT and m.place != Mimic.HALLWAY)
	game.clock.hour = 21.0


## Somebody makes a noise at home, once with the door locked from inside and once without.
func _home_door() -> void:
	var b := game.building
	game._show(Mimic.APARTMENT)
	for bolted: bool in [false, true]:
		b.doors[Mimic.APARTMENT] = 9
		if bolted:
			b.bolted["office_apartment"] = true
		else:
			b.bolted.erase("office_apartment")
		s.place(500.0)
		m.settle()
		m._floor = 25
		m._visit = 300.0
		m.place = Mimic.HALLWAY
		m.x = 500.0
		var blows := [0]
		var came := false
		var inside := func() -> bool:
			blows[0] += 1 if m.state == Mimic.State.BANG else 0
			return m.place == Mimic.APARTMENT
		for i in 6:
			m.hear(Mimic.APARTMENT, 1300.0, 1.0)
			came = came or live(2.0, inside)
		if bolted:
			check("locked from inside, it has to break the door", not came and blows[0] > 0 and b.doors[Mimic.APARTMENT] < 9)
			for i in 30:
				m.hear(Mimic.APARTMENT, 1500.0, 1.0)
				if live(2.0, func() -> bool: return b.doors[Mimic.APARTMENT] <= 0):
					break
			check("broken, it is not locked any more", b.doors[Mimic.APARTMENT] <= 0 and not b.bolted.has("office_apartment"))
		else:
			check("not locked, it comes in without a blow", came and blows[0] == 0 and b.doors[Mimic.APARTMENT] == 9)
	b.doors[Mimic.APARTMENT] = 9
	b.bolted["office_apartment"] = true
	# Shut in with somebody who makes noise at home, it still does not stay at the door.
	m.settle()
	m.place = Mimic.HALLWAY
	m.x = 400.0
	m.pressure = 1.0
	var far := [0.0, 0.0]
	live(100.0, func() -> bool:
		far[0] = maxf(far[0], m.x)
		far[1] += 0.05 if m._still > 12.0 and absf(m.x - 288.0) < Mimic.LEAVES_DOOR else 0.0
		return false)
	check("shut in, it goes to the far end and does not stand near the door (%.0f, %.0f s)" % far, far[0] > 850.0 and far[1] == 0.0)
	m.settle()
