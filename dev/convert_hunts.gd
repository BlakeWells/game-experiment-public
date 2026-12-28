extends "res://dev/converts.gd"
## Development only: how converts get at people who live here: by sight in the dark, after them and calling, then with the face
## open; the body to the nest; a room somebody may be in; and one mind with the Mimic. After `--`: a folder or `-`, one part.

const HALL := "hall_25_south"


func _ready() -> void:
	seed(5)
	SaveGame.file = "user://convert_hunts.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.day = 6
	game.clock.hour = 14.0
	await wait(0.4)
	for node: Node in [game.mimic, game.squad, game.flight, game.factions, game.converts, game.alife]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part: String in ["dark", "follows", "sleeps", "enough", "drags", "shares", "room", "mind", "passes", "keeps", "charges", "escapes", "scream"]:
		if args.size() < 2 or args[1] == part:
			_empty()
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _empty() -> void:
	for who in game.alife.people:
		who.queue_free()
	game.alife.people.clear()
	game.alife.bands.clear()
	for one_of_them in game.converts.all:
		one_of_them.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()
	game.mimic.settle()
	game.mimic.senses.forget()
	game.mimic.hunt.rooms.clear()
	game.mimic.hunt.last_kill = -INF
	light_hall(false)
	one = game.converts.make(25)
	one.asks_from = INF
	one._calls_from = INF
	one._tries_from = INF


## `seconds` of life for the people and the converts, the Mimic stands still.
func lives(seconds: float, until_so := Callable()) -> bool:
	var past := 0.0
	while past < seconds:
		game.clock.advance(0.05 / 180.0)
		game.traces.now()
		game.converts._process(0.05)
		game.alife._process(0.05)
		past += 0.05
		if until_so.is_valid() and until_so.call():
			return true
	return not until_so.is_valid()


func puts(who: Folk, x: float, side: float) -> void:
	who.enter(Building.place(HALL), x)
	who.start(Soldier.Does.STANDS)
	who.facing = side


func _at(x: float, side: float) -> void:
	one.enter(Building.place(HALL), x)
	one.facing = side
	one.start(Convert.Does.ROAMS)
	one._goal = [one.place, x, 1000.0]


## How far each of them makes somebody out in the pitch dark.
func _dark() -> void:
	game.alife.are_still = true
	var who := _folk("Test A", 500.0)
	var other := _folk("Test B", 500.0)
	var reach := func(eyes: Person, moves: bool) -> float:
		var far := 0.0
		for gap in range(20, 640, 10):
			eyes.x = 300.0
			eyes.facing = 1.0
			other.x = 300.0 + gap
			other.does = Soldier.Does.WALKS if moves else Soldier.Does.STANDS
			if game.alife.clear_to(eyes, other) > 0.0:
				far = gap
		return far
	check("it is dark", game.alife.light_at(who.place, 600.0) == 0.0)
	who.enter(Building.place(HALL), 300.0)
	one.enter(Building.place(HALL), 300.0)
	other.enter(Building.place(HALL), 500.0)
	var people: Array = [reach.call(who, true), reach.call(who, false)]
	var converts: Array = [reach.call(one, true), reach.call(one, false)]
	print("      reach in the dark, moving and still: people %s, converts %s, the Mimic %s" % [people, converts, Cast.of("father", "sees_men_in_dark")])
	check("people see each other pass in the dark", people[0] >= 200.0)
	check("whoever keeps still is hidden much sooner", people[1] < 130.0 and people[1] > 60.0)
	check("converts see farther than people and the Mimic", converts[0] > people[0] * 1.5 and converts[0] > Cast.of("father", "sees_men_in_dark") * 1.5)
	game.alife.are_still = false


func _follows() -> void:
	var deaths := 0
	var walked := 0
	for i in 8:
		_empty()
		var who := _folk("Test %d" % i, 900.0)
		puts(who, 690.0, 1.0)
		_at(500.0, 1.0)
		if lives(3.0, func() -> bool: return one.does == Convert.Does.FOLLOWS):
			walked += 1
		var was := one.does
		lives(60.0, func() -> bool: return not who.is_out())
		deaths += int(not who.is_out())
		print("      %s, then %s; %s, it %s" % [Convert.Does.keys()[was], "dead" if not who.is_out() else "alive in " + Building.short(who.place), Convert.Does.keys()[one.does], Building.short(one.place)])
	check("it sees them in the dark and goes after them (%d of 8)" % walked, walked >= 7)
	check("most of them die (%d of 8)" % deaths, deaths >= 5)


func _sleeps() -> void:
	var who := _folk("Test A", 700.0)
	puts(who, 700.0, 1.0)
	who.schedule = [[0.0, 24.0, "sleep"], [0.0, 0.0, ""]]
	who.start(Soldier.Does.SLEEPS)
	_at(500.0, 1.0)
	game.alife.are_still = true
	check("it goes to somebody asleep", lives(4.0, func() -> bool: return one.does == Convert.Does.FOLLOWS))
	check("and kills them (%s)" % Convert.Does.keys()[one.does], lives(20.0, func() -> bool: return not who.is_out()))
	game.alife.are_still = false


## Fresh from a kill it lets people be, unless it bumps into them.
func _enough() -> void:
	var who := _folk("Test A", 900.0)
	puts(who, 900.0, 1.0)
	_at(500.0, 1.0)
	game.alife.are_still = true
	one.own._enough_until = game.traces.now() + 5.0
	check("with enough it lets somebody be whom it sees (%s)" % Convert.Does.keys()[one.does], not lives(8.0, func() -> bool: return one.does in [Convert.Does.FOLLOWS, Convert.Does.CALLS, Convert.Does.OPENS_UP]) and who.is_out())
	who.enter(one.place, one.x + 15.0)
	check("it goes by whom it touches", not lives(3.0, func() -> bool: return not who.is_out()))
	one.own._enough_until = -INF
	who.enter(one.place, one.x + 15.0)
	check("but later whoever it touches it takes", lives(6.0, func() -> bool: return not who.is_out()))
	check("and that counts anew", one.own._enough_until > game.traces.now() + 6.0)
	game.alife.are_still = false


func _drags() -> void:
	_kills_in("hall_24_south")
	var who := game.alife.people[0]
	var body := game.carrion.called("folk:" + str(who.data.id))
	check("they are dead, and it takes hold of the body (%s)" % Convert.Does.keys()[one.does], body != null and one.does == Convert.Does.DRAGS)
	check("the Mimic knows of it", body != null and body.id in game.mimic.knows_food)
	check("the Mimic leaves it to it", game.converts.drags(body) and not game.mimic._start_dragging(body))
	var through := []
	var home := lives(500.0, func() -> bool:
		if not Building.short(one.place) in through:
			through.append(Building.short(one.place))
		return one.does != Convert.Does.DRAGS)
	check("it gets it to the nest (%s, by %s)" % [Building.short(body.place), through], home and body.place == game.mimic.nest)
	check("then it goes back to its floor", lives(400.0, func() -> bool: return game.building.floor_of(one.place) == 25 and not one.is_open()))
	_empty()
	_kills_in(HALL) # shut in by gates and locked doors
	lives(120.0, func() -> bool: return one.does != Convert.Does.DRAGS)
	check("one that it cannot get home the Mimic comes for", not one.is_open() and game.mimic._takes_home.any(func(it: Array) -> bool: return it[0] == Building.place(HALL)))


func _kills_in(hall: String) -> void:
	var who := _folk("Test %d" % randi_range(100, 999), 700.0)
	puts(who, 700.0, 1.0)
	who.enter(Building.place(hall), 700.0)
	_at(560.0, 1.0)
	one.enter(Building.place(hall), 560.0)
	one.memory.floor = game.building.floor_of(one.place)
	lives(30.0, func() -> bool: return not who.is_out())
	one.memory.floor = 25


func _shares() -> void:
	var who := _folk("Test A", 800.0)
	puts(who, 680.0, 1.0)
	game.alife.are_still = true
	_at(500.0, 1.0)
	game.mimic.place = Building.place("hall_23_west") if GameMap.has("hall_23_west") else game.mimic.nest
	check("the Mimic knows nobody", game.mimic.senses.last_known(who.id_of()).is_empty())
	lives(2.0)
	var known := game.mimic.senses.last_known(who.id_of())
	check("what it sees the Mimic knows at once, two floors away (%s)" % known, known and known.place == who.place and absf(known.x - who.x) < 5.0)
	game.mimic.senses.forget()
	one.mind.senses.forget()
	who.enter(Building.place(HALL), 80.0)
	one.enter(Building.place("hall_25_west"), 500.0)
	lives(1.0)
	check("what it does not sense stays unknown", game.mimic.senses.last_known(who.id_of()).is_empty())
	one.mind.senses.notice(Alife.SOMEBODY, Building.place("apt_2501"), 500.0)
	lives(0.6)
	check("a noise in a flat puts it on the list they share (%.2f)" % game.mimic.hunt.score("apt_2501"), game.mimic.hunt.score("apt_2501") > 0.4)
	game.alife.are_still = false


## Somebody sits in a flat and does not move.
func _room() -> void:
	var room := ""
	_at(500.0, 1.0)
	for each: String in Building.ROOMS:
		if room == "" and one._is_flat_here(each) and Building.place(each) != Mimic.APARTMENT and not Extras.CARDS.has(each):
			var had: int = game.building.doors.get(Building.place(each), 0)
			game.building.doors[Building.place(each)] = 0
			if Walking.find(game, one.place, 500.0, Building.place(each), 300.0):
				room = each
			else:
				game.building.doors[Building.place(each)] = had
	print("      room ", room)
	var who := _folk("Test A", 700.0)
	who.enter(Building.place(room), game.building.width(Building.place(room)) * 0.5)
	game.alife.are_still = true
	_at(500.0, 1.0)
	game.mimic.hunt.suspect(room, 0.9) # the Mimic heard something in there
	check("it goes into the room that the Mimic suspects", lives(60.0, func() -> bool: return one.does == Convert.Does.LOOKS_IN))
	check("and finds them (%s)" % Convert.Does.keys()[one.does], lives(90.0, func() -> bool: return not who.is_out()))
	game.alife.are_still = false
	_empty()
	_at(500.0, 1.0)
	game.mimic.hunt.suspect(room, 0.9)
	check("with nobody in there it leaves again", lives(150.0, func() -> bool: return game.mimic.hunt.score(room) == 0.0) and lives(30.0, func() -> bool: return one.does == Convert.Does.ROAMS))


func _mind() -> void:
	one.mind.learn("light", 1.0)
	one.mind.be_scared(one.place, 1.0)
	var who := _folk("Test A", 700.0)
	who.mind.learn("holes", 1.0)
	who.mind._tell(one.mind)
	check("nothing to learn about the Mimic, and nothing to fear", one.mind.lessons.is_empty() and one.mind.fear.is_empty())
	var told := Behavior.of(game, one)
	var labels: Array = told.rows.map(func(row: Array) -> String: return row[0])
	check("the console calls it one of the Mimic faction (%s)" % told.kind, "Mimic faction" in told.kind and told.rows[0][1] == told.kind)
	check("and says nothing of fear and lessons %s" % [labels], not "Fear" in labels and not "Has learned" in labels and "Suspects" in labels)


func _passes() -> void:
	game.converts.brought = 0
	for i in 12:
		var who := _folk("Test %d" % i, 200.0 + 60.0 * i)
		puts(who, 200.0 + 60.0 * i, 1.0)
	_at(500.0, 1.0)
	await go("office_apartment", 1200.0)
	for i in 16:
		game.converts.meet_in_passing(0.5)
	var dead := 12 - game.alife.alive().size()
	check("while the survivor sleeps some die, not all (%d of 12)" % dead, dead > 0 and dead < 9)
	check("and lie in the nest", dead == 0 or game.converts.brought == dead)


func _keeps() -> void:
	one.own.body = "folk:x"
	game.converts.killed = {6: 2}
	var kept := game.converts.to_save()
	game.converts.from_save(kept)
	check("saved and back", game.converts.all[0].own.body == "folk:x" and game.converts.killed == {6: 2})


## Fast at first, then it has to catch its breath. A scream brings the others and the Mimic, and one of them can take ten bullets.
func _charges() -> void:
	light_hall(true)
	_at(500.0, 1.0)
	var who := _folk("Test A", 900.0)
	who.enter(Building.place("hall_25_west"), 300.0) # elsewhere by now, and it runs after a noise
	one._prey = who
	one._prey_id = who.id_of()
	one.start(Convert.Does.HUNTS)
	var fastest := 0.0
	var rests := 0.0
	var longest := 0.0
	for i in 160:
		var was := one.x
		one.mind.senses.notice(who.id_of(), one.place, 900.0 if one.x < 700.0 and i % 40 < 20 or i % 80 < 40 else 300.0)
		one._hunt(0.05)
		one._for += 0.05
		fastest = maxf(fastest, absf(one.x - was) / 0.05)
		rests = rests + 0.05 if one._pants > 0.0 else 0.0
		longest = maxf(longest, rests)
	check("a charge is faster than anybody runs (%.0f), then it stands and pants for %.1f s" % [fastest, longest], fastest > 260.0 and longest >= 1.9 and longest <= 3.1)
	check("six bullets", one.bears() == 6)


## The survivor who keeps running gets away from one that is right behind.
func _escapes() -> void:
	var gap := 330.0
	var least := gap
	var at := 0.0
	while at < 20.0:
		var turn := fmod(at, Convert.CHARGES_FOR + Convert.PANTS)
		gap += (game.survivor.sprint_speed - (Convert.RUNS_AT * Convert.CHARGE if turn < Convert.CHARGES_FOR else 0.0)) * 0.05
		least = minf(least, gap)
		at += 0.05
	check("from four meters away one never gets caught (nearest %.0f, after 20 s %.0f)" % [least, gap], least > Convert.REACHES and gap > 700.0)


func _scream() -> void:
	game.building.chained = false
	for far: float in [4.0, 6.0, 8.0]:
		var loud := Convert.SCREAM_LOUD
		var heard := {}
		for i in 200:
			var from: String = Building.HALLS[[21, 22, 24, 25].pick_random()].pick_random()
			for apart: int in [0, 1, 2]:
				var number := game.building.floor_of(Building.place(from)) + (apart if randf() < 0.5 else -apart)
				if Building.HALLS.has(number):
					var to := Building.place(Building.HALLS[number].pick_random())
					var got: Array = game.building.carry(Building.place(from), game.building.width(Building.place(from)) * randf(), loud, to, game.building.width(to) * randf(), one.mind.senses.ears * far)
					heard.get_or_add(apart, []).append(int(got[0] >= one.mind.senses.notices))
		print("      a scream that carries %.0f times: %s" % [far, heard.keys().map(func(apart: int) -> String: return "%d floors away %d%%" % [apart, 100.0 * heard[apart].reduce(func(a: int, b: int) -> int: return a + b) / heard[apart].size()])])
	var other := game.converts.make(22)
	other.asks_from = INF
	other.enter(Building.place("hall_22_south"), 700.0)
	other.start(Convert.Does.ROAMS)
	one.enter(Building.place("hall_21_south"), 700.0)
	one.start(Convert.Does.ROAMS)
	game.mimic.place = Building.place("hall_22_south")
	game.mimic.x = 900.0
	game.mimic.state = Mimic.State.ROAM
	game.mimic.roused = 0.0
	one._lived = 100.0
	one.screams()
	print("      the Mimic: %s, roused %.2f, goes to %s" % [Mimic.State.keys()[game.mimic.state], game.mimic.roused, Building.short(game.mimic.heard_in)])
	check("another one a floor above hears it and runs there (%s)" % Convert.Does.keys()[other.does], other.does == Convert.Does.FOLLOWS and other.own._errand == "screams")
	check("the Mimic hears it, too", game.mimic.roused > 0.0 or game.mimic.state != Mimic.State.ROAM)
	var came := lives(100.0, func() -> bool: return other.place == one.place or not other.own._errand)
	came = other.place == one.place
	check("and it gets there", came)
