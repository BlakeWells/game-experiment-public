extends "res://dev/moods.gd"
## Development only: something is lured into a room and shut in from the hall: it pounds, gets out, and remembers.

const ROOM := "res://scenes/apt_2404.tscn"
var hall := ""


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	seed(int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 3)
	await wait(0.5)
	if "trap" in OS.get_cmdline_user_args():
		await _whole_trap()
		print("WRONG in total: ", bad)
		get_tree().quit()
		return
	game.set_process(false)
	m = game.mimic
	m.set_process(false)
	s = game.survivor
	t = game.traces
	hall = Building.place(Building.ROOMS["apt_2404"][1])
	game.clock.hour = 15.0
	game.building.doors[ROOM] = 0
	for node in game.place_called(hall).get_children():
		if node is LockedDoor and node.leads_to == ROOM:
			node.locked = false
	game._show(hall)
	s.place(Building.ROOMS["apt_2404"][2] - 400.0)
	_boards_there()
	_lure()
	for junk: bool in [true, false]:
		_shut(junk)
	_other_way()
	_remembers()
	await _by_hand()
	print("WRONG in total: ", bad)
	get_tree().quit()


func boards() -> Barricade:
	return game.building.boards_outside(ROOM)


func up(junk: bool) -> void:
	boards().makeshift = junk
	boards().built = 1.0
	boards().left = Barricade.JUNK_HOLDS if junk else boards().holds


func down() -> void:
	boards().built = 0.0
	boards().left = 0.0
	game.building.known_shut.clear()
	m._pounds_out = false


func _boards_there() -> void:
	var without := []
	for room: String in Building.ROOMS:
		if Building.is_apartment(room) and room != "office_apartment":
			game.place_called(Building.place(Building.ROOMS[room][1]))
			if game.building.boards_outside(Building.place(room)) == null:
				without.append(room)
	check("every apartment door can be blocked from the hall %s" % [without], without.is_empty())
	check("one that is not blocked is open", not game.is_locked("apt_2404"))
	up(true)
	check("a blocked one is not", game.is_locked("apt_2404"))
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.keep_place(game.place_called(hall))))
	down()
	SaveGame.restore_place(game.place_called(hall), kept)
	check("a save has the boards", boards().is_up() and boards().makeshift)
	down()


## Something rings in there.
func _lure() -> void:
	fresh()
	m.place = hall
	m.x = Building.ROOMS["apt_2404"][2] + 300.0
	m.state = Mimic.State.ROAM
	m._goal_in = hall
	m._goal = m.x + 50.0
	m.hear(ROOM, 600.0, 0.8, true)
	var went := live(60.0, func() -> bool: return m.place == ROOM)
	check("a sound in the room brings it in (%s)" % Mimic.State.keys()[m.state], went)
	var stays := 0.0
	var story := []
	while m.place == ROOM and stays < 90.0:
		m._live(0.05)
		stays += 0.05
		var now := "%s>%s" % [Mimic.State.keys()[m.state], Building.short(m._goal_in)]
		if story.is_empty() or story[-1].get_slice("@", 0) != now:
			story.append("%s@%d (%.0f s, search %.0f, looks %d, calm %.0f)" % [now, m.x, stays, m._search, m._looks, m.calm])
	if stays >= 60.0:
		print("STORY ", story)
	check("it stays for %.0f s, with the way in and out of a deep flat" % stays, stays > 12.0 and stays < 80.0)


func inside() -> void:
	fresh()
	m.place = ROOM
	m.x = 600.0
	m.state = Mimic.State.ROAM
	m._looks = 0
	m._goal_in = hall
	m._goal = 500.0
	m._way_for = []


func _shut(junk: bool) -> void:
	var what := "junk" if junk else "boards"
	down()
	game.building.known_vents.erase("apt_2404") # it would leave through the vent, which _other_way looks at
	inside()
	up(junk)
	var trail := []
	var began := live(60.0, func() -> bool:
		var now := "%s %s>%s" % [Building.short(m.place), Mimic.State.keys()[m.state], Building.short(m._goal_in)]
		if trail.is_empty() or trail[-1] != now:
			trail.append(now)
		return m._pounds_out)
	if not began:
		print("TRAIL ", trail)
	check("%s: it pounds from inside (%s)" % [what, Mimic.State.keys()[m.state]], began)
	var mood := m.anger
	var took := 0.0
	while m.place == ROOM and took < 400.0:
		m._live(0.05)
		took += 0.05
	var least := 10.0 if junk else 90.0
	check("%s: it gets out after %.0f s" % [what, took], took > least and took < (30.0 if junk else 220.0) and m.place == hall)
	check("%s: angrier (%.2f, then %.2f)" % [what, mood, m.anger], m.anger > mood)
	check("%s: the boards are gone, the door is open" % what, not boards().is_up() and not game.is_locked("apt_2404"))
	check("%s: it knows the trick" % what, m.learned.get("shut in", 0.0) >= 1.0 and game.building.known_shut.is_empty())


## A room with a vent that it knows of.
func _other_way() -> void:
	var room := ""
	for one: String in Building.VENTS:
		if Building.is_apartment(one) and one != "office_apartment" and game.building.vents_from(Building.place(one)).any(func(v: Array) -> bool: return v[1] != "blocked"):
			room = one
			break
	var path := Building.place(room)
	for one: String in Building.VENTS: # out of the duct again, too
		game.building.known_vents[one] = true
	game.building.vents_open[room] = true
	fresh()
	m.place = path
	m.x = 600.0
	m._goal_in = Building.place(Building.ROOMS[room][1])
	m._goal = 500.0
	m.state = Mimic.State.ROAM
	m._way_for = []
	var it: Barricade = game.building.boards_outside(path)
	it.built = 1.0
	it.left = it.holds
	var took := 0.0
	var story := []
	while m.place == path and took < 100.0:
		m._live(0.05)
		took += 0.05
		var now := "%s>%s" % [Mimic.State.keys()[m.state], Building.short(m._goal_in)]
		if story.is_empty() or story[-1].get_slice("@", 0) != now:
			story.append("%s@%d (%.0f s, way %s)" % [now, m.x, took, m._way_on])
	if m.place == path:
		print("STORY ", story, game.building.vents_from(path))
	check("in %s it takes the vent instead (%.0f s, to %s)" % [room, took, Building.short(m.place)], Building.is_duct(m.place) and it.is_up())
	it.built = 0.0
	game.building.known_shut.clear()


func _remembers() -> void:
	var went := {}
	for times: float in [0.0, 2.0]:
		went[times] = 0
		for i in 100:
			fresh()
			m.learned["shut in"] = times
			m.place = hall
			m.x = Building.ROOMS["apt_2404"][2] + 300.0
			m.state = Mimic.State.ROAM
			m._be_lured(ROOM, 600.0)
			went[times] += 1 if m.heard_in == ROOM else 0
	check("later it often only comes to the door (%s of 100 go in)" % went, went[0.0] == 100 and went[2.0] < 50 and went[2.0] > 10)


## Everything in a row as somebody would do it: an alarm clock in the room, waiting in the dark, then to the door.
func _whole_trap() -> void:
	m = game.mimic
	s = game.survivor
	t = game.traces
	hall = Building.place(Building.ROOMS["apt_2404"][1])
	game.clock.hour = 15.0
	game.clock.day = 3
	game.building.doors[ROOM] = 0
	game._show(hall)
	for node in game.level.get_children():
		if node is LockedDoor and node.leads_to == ROOM:
			node.locked = false
	var door := boards().get_parent() as RoomDoor
	var at := door.global_position.x
	var caught := 0
	const TRIES := 4
	for fed: float in [0.1, 0.5]:
		for i in TRIES / 2:
			down()
			m.set_process(false)
			fresh()
			game.clock.hour = 15.0
			m.hunger.level = fed
			m.learned.clear()
			s.place(at - 330.0)
			m.place = Building.place("hall_24_east")
			m.x = 300.0
			m._goal_in = m.place
			m._goal = 500.0
			var clock := Item.new(["alarm_clock", "watch"][i % 2])
			clock.alarm_at = 15.02
			clock.alarm_on = true
			Stash.drop(game.place_called(ROOM), clock, 700.0)
			Engine.time_scale = 4.0
			m.set_process(true)
			var waited := 0.0
			while m.place != ROOM and waited < 90.0:
				await get_tree().process_frame
				waited += get_process_delta_time()
			var inside := 0.0
			if m.place == ROOM:
				await wait(3.6)
				s.place(at)
				boards().use(game)
				while not boards().is_up() and inside < 15.0:
					await get_tree().process_frame
					inside += get_process_delta_time()
			var got := boards().is_up() and m.place == ROOM
			caught += 1 if got else 0
			print("%s, hunger %.1f: in after %.0f s, shut after %.0f more, %s in %s" % [clock.id, fed, waited, inside, Mimic.State.keys()[m.state], Building.short(m.place)])
			clock.ringing = 0.0
			clock.alarm_on = false
	Engine.time_scale = 1.0
	check("alarm clock or watch, wait, wedge the door: caught %d of %d times" % [caught, TRIES], caught >= TRIES - 1)
	m.set_process(false)
	m.leave()
	down()
	s.place(at)
	game.inventory.pockets[0] = Item.new("keycard:apt_2404")
	game.building.doors[ROOM] = 6
	for shut: bool in [false, true]:
		if shut:
			game.building.bolted["apt_2404"] = true
		game.actions.choices.clear()
		game.actions._add_uses(door)
		var rows: Array = game.actions.choices.map(func(one: Array) -> String: return one[0])
		check("with its card one can wedge it too: %s" % [rows], "Wedge it shut with junk" in rows)


## With the hands of the survivor, by the door in the hall.
func _by_hand() -> void:
	down()
	m.leave()
	var door := boards().get_parent() as RoomDoor
	s.place(door.global_position.x)
	game.building.bolted.erase("apt_2404")
	check("the door offers it: %s" % door.second_prompt(), door.second_prompt() == "Wedge it shut with junk")
	game.set_process(true)
	var loud := [0.0]
	game.noise.connect(func(_at: Vector2, how: float) -> void: loud[0] = maxf(loud[0], how))
	door.second_use(game)
	await wait(9.0)
	check("then it is shut (%.2f), and that was heard (%.2f)" % [boards().built, loud[0]], boards().is_up() and loud[0] > 0.4)
	door.use(game)
	check("nobody walks through (%s)" % game.thought.text, not game._travelling)
	check("it can be cleared again: %s" % door.second_prompt(), door.second_prompt() == "Clear the door")
