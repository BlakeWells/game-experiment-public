extends "res://dev/civilians.gd"
## Development only: nothing holds the Mimic in one spot or in one loop. Run it with `--headless --fixed-fps 30`.
## After `--` one part: sniffs, slips, stands, loops, shut, dead, two. The first one needs a Mimic that has done nothing yet.

const FROM := 764.0
var m: Mimic


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	await wait(0.5)
	m = game.mimic
	alife = game.alife
	for node: Node in [m, game.alife, game.converts, game.clock]:
		node.set_process(false)
	var asked := OS.get_cmdline_user_args()
	for part: String in ["sniffs", "slips", "stands", "loops", "shut", "dead", "two"]:
		if asked.is_empty() or asked[-1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _put(room: String, x: float) -> void:
	m.settle()
	m.senses.forget()
	m.progress = ItsProgress.new(m, game)
	m.place = Building.place(room)
	m.x = x
	m.state = Mimic.State.ROAM
	m._way_for = []
	m._angry_at_men = 0.0
	m._takes_home = []


## Somebody watches it squeeze in: it is in there afterwards, and does not climb out again at once.
func _slips() -> void:
	_put("duct_23", 400.0)
	check("it sets out for the grille of 2304", m.hunt.by_grille("apt_2304"))
	game.spectator.follow(m)
	var times_in := 0
	var was := m.place
	var searched := false
	for i in 30 * 60:
		await get_tree().process_frame
		m._live(1.0 / 30.0)
		if m.place != was:
			was = m.place
			times_in += int(m.place == Building.place("apt_2304"))
		searched = searched or m.place == Building.place("apt_2304") and m.state == Mimic.State.VISIT
	check("it is in, and searches the flat (%s)" % Mimic.State.keys()[m.state], searched)
	check("it came in %d times in a minute" % times_in, times_in == 1)
	game.spectator.stop()


## It has heard two people at once, on either side of the hall. It makes up its mind and gets there.
func _two() -> void:
	_put("hall_24_north", FROM)
	var people := [one_who("settles", "hall_24_west", 750.0, {}, "apt_2403"), one_who("settles", "hall_24_east", 750.0, {}, "apt_2405")]
	var sides := [Building.place("hall_24_west"), Building.place("hall_24_east")]
	for i in 2:
		m.senses.notice(people[i].id_of(), sides[i], 750.0, "heard")
	m.hunt.last_kill = -INF
	check("it goes for one of them", m.attack_men())
	var turns := 0
	var facing := m.facing
	var far := 0.0
	for i in 30 * 20:
		m._live(1.0 / 30.0)
		turns += int(m.facing != facing)
		facing = m.facing
		far = INF if m.place != Building.place("hall_24_north") else maxf(far, absf(m.x - FROM))
		if far == INF or m.state != Mimic.State.PURSUE:
			break
	check("it gets out of that hall and turns %d times" % turns, far == INF and turns <= 2)


## Something holds it, whatever that is.
func _stands() -> void:
	for state: Mimic.State in [Mimic.State.TRACK, Mimic.State.PURSUE, Mimic.State.ROAM]:
		_put("hall_24_north", FROM)
		var goes := 0.0
		for i in 30 * 60:
			m.state = state
			m.progress.mind(1.0 / 30.0)
			goes += 1.0 / 30.0
			if m.progress.times > 0:
				break
		check("%s: it gives up after %.0f seconds and goes to %s" % [Mimic.State.keys()[state], goes, Building.short(m._goal_in)], m.progress.times == 1 and m._goal_in != m.place and m.state in [Mimic.State.ROAM, Mimic.State.LEAVE])
	_put("hall_24_north", FROM)
	m.state = Mimic.State.SPY
	for i in 30 * 60:
		m.progress.mind(1.0 / 30.0)
	check("whoever watches may stand", m.progress.times == 0)


func _loops() -> void:
	_put("duct_24", 300.0)
	var rounds := 0
	while m.progress.times == 0 and rounds < 20:
		rounds += 1
		m.place = Building.place("duct_24" if rounds % 2 else "apt_2403")
		m.state = Mimic.State.SLIPS
		m.hunt.room = "apt_2403"
		for i in 30 * 4:
			m.progress.mind(1.0 / 30.0)
	check("in and out of the same hole: enough after %d times" % rounds, m.progress.times == 1 and rounds <= ItsProgress.LOOP)


## Somebody it does not see walks to and fro round the corner, and leaves new marks faster than it reads the old ones.
func _sniffs() -> void:
	_put("hall_24_north", 175.0)
	m._read_to = {}
	m.calm = 0.0
	var where := Building.place("hall_24_west")
	var still := 0.0
	var most := 0.0
	var at := m.x
	var began := false
	for i in 30 * 60:
		if i % 10 == 0:
			game.traces.count += 1
			game.traces.trails.note(where, {n = game.traces.count, who = "somebody_else", kind = "print", x = 1410.0 + 50.0 * sin(i * 0.05), at = game.traces.now(), lasts = 1.0, strong = 1.0, side = 1.0})
		m.progress.stood = 0.0 # it does not need that way out for this
		m._live(1.0 / 30.0)
		began = began or m.state == Mimic.State.TRACK
		if m.state != Mimic.State.TRACK or absf(m.x - at) > 60.0:
			at = m.x
			still = 0.0
		still += 1.0 / 30.0
		most = maxf(most, still)
	check("it follows the trail", began)
	check("and sniffs %.0f seconds at one spot at the most" % most, most < 12.0)


## Somebody it wants to take home lies behind a door that it can not open. It tries that once and goes on with something else.
func _shut() -> void:
	_put("hall_24_north", 1000.0)
	var room := Building.place("apt_2404")
	game.building.doors[room] = 8
	game.building.bolted[Building.short(room)] = true
	for vent: String in Building.VENTS: # nor is there another way
		game.building.vents_open.erase(vent)
	game.carrion.leave(room, 700.0, "", "shut_away")
	m._takes_home = [[room, 700.0, game.traces.now() + 10.0]]
	m.hunger.level = 1.0
	m.hunt.last_kill = game.traces.now()
	m.calm = 0.0
	var sent := 0
	var was := false
	for i in 30 * 240:
		m._live(1.0 / 30.0)
		var on_its_way := m.state == Mimic.State.ROAM and m._goal_in == room
		sent += int(on_its_way and not was)
		was = on_its_way
	check("it sets out for the body (%d times in four minutes)" % sent, sent >= 1 and sent <= 5)
	check("then it lets that be", m.is_shut_out(room) and m._takes_home.is_empty())
	check("and never had to be got out of there (%s)" % m.progress.last, m.progress.times == 0)


## One of its dead lies on one side, and somebody's fresh trail leads to the other.
func _dead() -> void:
	_put("hall_24_north", FROM)
	m._read_to = {}
	m.calm = 0.0
	m.hunger.level = 1.0
	m.hunt.last_kill = game.traces.now()
	for i in 10:
		game.traces.count += 1
		game.traces.trails.note(m.place, {n = game.traces.count, who = "somebody_else", kind = "print", x = FROM + 30.0 * i, at = game.traces.now(), lasts = 1.0, strong = 1.0, side = 1.0})
	var one := game.carrion.leave(m.place, 300.0, "", "lies_there")
	m._takes_home = [[m.place, 300.0, game.traces.now() + 10.0]]
	var turns := 0
	var facing := m.facing
	var seconds := 0.0
	while seconds < 40.0 and m._dragged != one:
		m._live(1.0 / 30.0)
		seconds += 1.0 / 30.0
		turns += int(m.facing != facing)
		facing = m.facing
	check("it takes hold of its dead after %.0f seconds, having turned %d times" % [seconds, turns], m._dragged == one and turns <= 2)
