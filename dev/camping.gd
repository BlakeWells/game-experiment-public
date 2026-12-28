extends "res://dev/hunted.gd"
## Development only: 30 minutes with the mimic in fast motion, to see that it does not camp anywhere.
## After `--`: a folder, quiet or walks, and a seed. quiet: somebody hardly makes a sound in one apartment.
## home: the same in the own apartment on floor 25 with the gate open, with a loud noise every few minutes.
## thrown: whether things thrown always draw it away.
## walks: somebody goes from apartment to apartment round floor 24, and waits without a breath while it is in the way.
const LASTS := 1800.0
const STEP := 0.1
const NEAR := 600.0
## Somebody walking does 92.
const WALKS := 92.0
## Apartments on the way round, with the seconds spent in each.
const ROUND := ["apt_2403", "apt_2404", "apt_2406", "apt_2408", "apt_2401"]
const VISIT := 60.0

var m: Mimic
var s: Survivor
var b: Building
## Each second: where the mimic was, whether it was near, and its state. Walking off (OFF) is not staying.
var trail: Array = []
var at := ""
var x := 0.0
var held_up := 0.0
var longest_hold := 0.0
var rooms_done := 0
var grabbed := 0
## The longest it stood still at stairs, doors and the like.
var in_the_way := 0.0
var in_the_way_as := ""
## Seconds without the mimic at the door or in the hall outside, one entry each time.
var clear: Array[float] = []
var _free := 0.0
var _hold := 0.0
var _plan: Array = []
var _rest := 0.0
var _next := 0
var _print_in := 0.0
var _step_in := 0.0
var _next_noise := 60.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var manner: String = args[1] if args.size() > 1 else "quiet"
	seed(int(args[2]) if args.size() > 2 else 1)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.5)
	m = game.mimic
	s = game.survivor
	b = game.building
	game.clock.hour = 20.0 # by day it sleeps
	if manner == "home":
		var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor
		gate.locked = false
		gate.break_open()
	go_to("office_apartment" if manner == "home" else "apt_2403", 900.0)
	await wait(0.2)
	game.process_mode = Node.PROCESS_MODE_DISABLED # nothing moves but what is moved here
	m.settle()
	if manner == "thrown":
		_throw_things()
		get_tree().quit()
		return
	var time := 0.0
	var second := 0.0
	var frames := 0
	while time < LASTS:
		time += STEP
		game.clock.hour += STEP / game.clock.seconds_per_hour
		if manner == "walks":
			_walk()
		else:
			_sit()
			if manner == "home":
				_live_there()
		m._live(STEP)
		if game.is_seized() or m.state == Mimic.State.GRAB:
			grabbed += 1
			m.settle()
			if manner == "walks":
				_plan.clear()
		_count(STEP)
		if m._still > in_the_way and not m._besieges and m._is_in_the_way() and m.state != Mimic.State.BANG:
			in_the_way = m._still
			in_the_way_as = "%s at %d, %s" % [Building.short(m.place), m.x, Mimic.State.keys()[m.state]]
		second += STEP
		if second >= 0.999:
			second = 0.0
			trail.append([m.place, m.x, is_near(), "SIEGE" if m._besieges else Mimic.State.keys()[m.state]])
		frames += 1
		if frames % 600 == 0:
			await get_tree().process_frame
	_tell(manner)
	get_tree().quit()


func go_to(short: String, to_x: float) -> void:
	at = Building.place(short)
	x = to_x
	game._show(at)
	s.place(x)


## A soft sound now and then, and a few steps up and down.
func _sit() -> void:
	_rest -= STEP
	if _rest <= 0.0:
		_rest = randf_range(12.0, 25.0)
		x = clampf(x + randf_range(-150.0, 150.0), 700.0, 1300.0)
		s.place(x)
		game.traces.add(at, x, "print", 0.5)
		m.hear(at, x, 0.25)


## Something falls or is slammed every few minutes, somebody walks about, and now and then goes out and back.
func _live_there() -> void:
	_next_noise -= STEP
	if _next_noise > 0.0:
		return
	_next_noise = randf_range(150.0, 300.0)
	for i in 9:
		m.hear(at, x, 1.0, true)
	for i in 5:
		game.traces.add(Mimic.HALLWAY, 288.0 + 190.0 * i, "print", 0.5)
	for i in range(4, -1, -1):
		game.traces.add(Mimic.HALLWAY, 300.0 + 190.0 * i, "print", 0.5)
	game.traces.add(at, 1600.0, "print", 0.5)


func _walk() -> void:
	if _rest > 0.0:
		s.holding_breath = false
		_rest -= STEP
		_print_in -= STEP
		if _print_in <= 0.0:
			_print_in = 8.0
			m.hear(at, x, 0.3)
		return
	if _plan.is_empty():
		_make_plan()
		return
	s.holding_breath = _is_in_the_way()
	if _is_in_the_way():
		_hold += STEP
		held_up += STEP
		longest_hold = maxf(longest_hold, _hold)
		s.velocity = 0.0
		return
	_hold = 0.0
	var goal: Array = _plan[0] # to this x, then on to that place at that x
	var before := x
	x = move_toward(x, goal[0], WALKS * STEP)
	s.velocity = WALKS * signf(goal[0] - before)
	s.place(x)
	s.velocity = WALKS * signf(goal[0] - before)
	_step_in -= STEP
	if _step_in <= 0.0:
		_step_in = 0.45
		m.hear(at, x, 0.35)
	_print_in -= STEP
	if _print_in <= 0.0:
		_print_in = 195.0 / WALKS
		game.traces.add(at, x, "print", 0.5)
	if absf(x - goal[0]) < 1.0:
		_plan.pop_front()
		if goal.size() > 1:
			go_to(goal[1], goal[2])
		else:
			s.velocity = 0.0
			rooms_done += 1
			_rest = VISIT


## Close by in the same place, or right behind the next door or corner.
func _is_in_the_way() -> bool:
	if m.state == Mimic.State.AWAY:
		return false
	if m.place == at:
		var ahead: float = (m.x - x) * signf(_plan[0][0] - x)
		return ahead > -120.0 and ahead < 420.0
	var goal: Array = _plan[0]
	return goal.size() > 1 and absf(goal[0] - x) < 60.0 and m.place == Building.place(goal[1]) and absf(m.x - goal[2]) < 260.0


## Out of this apartment, along the ring, and into the next one.
func _make_plan() -> void:
	var here := Building.short(at)
	if Building.ROOMS.has(here):
		_plan.append([Building.ROOMS[here][3], Building.ROOMS[here][1], Building.ROOMS[here][2]])
		here = Building.ROOMS[here][1]
	_next = (_next + 1) % ROUND.size()
	var to: Array = Building.ROOMS[ROUND[_next]]
	var ring: Array = Building.HALLS[24]
	while here != to[1]:
		var after: String = ring[(ring.find(here) + 1) % 4]
		_plan.append([Building.WIDTHS[here] - Building.CORNER_AT, after, Building.CORNER_AT])
		here = after
	_plan.append([to[2], ROUND[_next], to[3]])
	_plan.append([clampf(to[3] - 500.0, 200.0, 1200.0)])


func is_near() -> bool:
	return m.place == at and absf(m.x - x) < NEAR or _is_at_door()


## In the hall outside the survivor's door, or for somebody in a hall, near them.
func _is_at_door() -> bool:
	var here := Building.short(at)
	if not Building.ROOMS.has(here):
		return m.place == at and absf(m.x - x) < NEAR
	return m.place == at or m.place == Building.place(Building.ROOMS[here][1]) and absf(m.x - Building.ROOMS[here][2]) < NEAR


func _count(delta: float) -> void:
	if _is_at_door():
		if _free > 0.0:
			clear.append(_free)
		_free = 0.0
	else:
		_free += delta


func _tell(manner: String) -> void:
	if _free > 0.0:
		clear.append(_free)
	var longest := 0
	var where := ""
	var from := 0
	for i in trail.size():
		var low := INF
		var high := -INF
		var j := i
		while j >= 0 and trail[j][0] == trail[i][0] and (trail[j][2] or not trail[j][3] in ["SLEEP", "FEED"]) and not trail[j][3] in ["OFF", "SIEGE"]:
			low = minf(low, trail[j][1])
			high = maxf(high, trail[j][1])
			if high - low > 350.0:
				break
			j -= 1
		if i - j > longest:
			longest = i - j
			from = j + 1
			var states := {}
			for k in range(j + 1, i + 1):
				states[trail[k][3]] = states.get(trail[k][3], 0) + 1
			where = "%s at %d, from second %d, %s" % [Building.short(trail[i][0]), trail[i][1], from, states]
	var close := trail.filter(func(one: Array) -> bool: return one[2]).size()
	clear.sort()
	var long := clear.filter(func(one: float) -> bool: return one >= 60.0)
	print("CAMPING %s: longest stay %d s (%s)" % [manner, longest, where])
	print("   near %d %% of the time, the way was free %d times for a minute or more, half of those longer than %d s, longest %d s" % [100.0 * close / trail.size(), long.size(), long[long.size() / 2] if long else 0.0, clear[-1] if clear else 0.0])
	if manner == "walks":
		print("   %d rooms reached, held up for %d s in all, %d s at once, caught %d times" % [rooms_done, held_up, longest_hold, grabbed])
	print("   stood still where people pass for %.1f s (%s)" % [in_the_way, in_the_way_as])
	check("nowhere longer than 45 s", longest <= 45)
	check("not in the way for longer than 8 s", in_the_way <= 8.0)
	check("at least half of the time it is elsewhere", 100.0 * close / trail.size() < 50.0)
	var places := {}
	for one: Array in trail:
		places[Building.short(one[0])] = places.get(Building.short(one[0]), 0) + 1
	print("   ", places)
	print("WRONG in total: ", bad)


## Something lands away from the survivor while it does all kinds of things. It has to go there, search, and go on.
func _throw_things() -> void:
	var hall := Building.place("hall_24_north")
	go_to("hall_24_north", 500.0)
	var states := [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.SEARCH, Mimic.State.STALK, Mimic.State.LURK, Mimic.State.GO, Mimic.State.TRACK, Mimic.State.HUNT]
	var came := 0
	var searched: Array[float] = []
	var away := 0
	for i in 40:
		m.settle()
		m.learned = {"throws": float(i % 5)}
		m.place = hall
		m.x = randf_range(660.0, 900.0)
		m.facing = -1.0
		m.heard_in = hall
		m.heard_x = 500.0
		m._trail_to = {place = hall, x = 520.0, n = 0}
		m.sure = 0.7
		m.roused = 1.0
		m._search = 8.0
		m._goal = 400.0
		m._goal_in = hall
		m.state = states[i % states.size()]
		s.holding_breath = true
		var to := randf_range(1100.0, 1350.0)
		m.hear(hall, to, 0.55, true)
		m.was_thrown(1.0)
		var nearest := INF
		var time := 0.0
		while time < 25.0 and nearest > 40.0:
			m._live(STEP)
			time += STEP
			nearest = minf(nearest, absf(m.x - to) if m.place == hall else INF)
		if nearest > 40.0:
			print("   from %s it did not come: %s at %d" % [Mimic.State.keys()[states[i % states.size()]], Mimic.State.keys()[m.state], m.x])
			continue
		came += 1
		time = 0.0
		var did := {}
		while time < 40.0 and m._lured:
			m._live(STEP)
			did[Mimic.State.keys()[m.state]] = did.get(Mimic.State.keys()[m.state], 0.0) + STEP
			time += STEP
		searched.append(time)
		if time < 6.0 or time > 30.0:
			print("   searched %.0f s: %s at %d, %s, x %d, gap %d" % [time, did, to, Mimic.State.keys()[m.state], m.x, m.gap()])
		var left_at := m.x
		for k in 80:
			m._live(STEP)
		if m.place != hall or m.x > left_at - 60.0:
			away += 1
	searched.sort()
	check("%d of 40 throws draw it all the way there" % came, came == 40)
	check("it searches there for %.0f to %.0f s" % [searched[0], searched[-1]], searched[0] >= 6.0 and searched[-1] <= 30.0)
	check("and goes on away from the survivor, %d of %d times" % [away, came], away == came)
	print("WRONG in total: ", bad)
