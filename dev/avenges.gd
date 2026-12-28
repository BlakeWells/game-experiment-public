extends "res://dev/civilians.gd"
## Development only: what the Mimic does when somebody kills one of its converts, see ItsRevenge. Run it with `--headless --fixed-fps 30`.
## After `--` one part: knows, kills, nobody, shut, rests, you, scared, woken, heals.

const TICK := 1.0 / 30.0
const PLACE := "hall_24_north"
const X := 900.0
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
	game.clock.running = false
	game.clock.hour = 23.0
	var asked := OS.get_cmdline_user_args()
	for part: String in ["knows", "kills", "nobody", "shut", "rests", "you", "scared", "woken", "heals"]:
		if asked.is_empty() or asked[-1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _put(room := "hall_23_west", x := 600.0) -> void:
	for one in alife.people.duplicate():
		alife.people.erase(one)
	for one: Convert in game.converts.all:
		one.queue_free()
	game.converts.all.clear()
	m.settle()
	m.senses.forget()
	m.progress = ItsProgress.new(m, game)
	m.revenge = ItsRevenge.new(m, game)
	m.hunt = ItsHunt.new(m, game)
	m.hunt.last_kill = game.traces.now()
	m.hunt.respects_until = game.traces.now() + 5.0
	m.wounds = 0.0
	m.hurt_until = 0.0
	m._beaten = false
	m._angry_at_men = 0.0
	m._takes_home = []
	m._scream_rests = 0.0
	m.fury = 0.0
	m.place = Building.place(room)
	m.x = x
	m.calm = 60.0
	m.state = Mimic.State.LISTEN
	m._wait = 30.0
	m._way_for = []


func _dies(where := PLACE, x := X) -> Convert:
	var one := game.converts.make(25)
	one.enter(Building.place(where), x)
	one.x = x
	one.die()
	return one


func _live(seconds: float, enough := Callable()) -> float:
	var gone := 0.0
	while gone < seconds and not (enough.is_valid() and enough.call()):
		game.clock.advance(TICK / game.clock.seconds_per_hour)
		m._live(TICK)
		m.grab.run(TICK)
		alife._mind_touch()
		alife._mind_grip()
		for one: Folk in alife.alive():
			if one.does in [Soldier.Does.HELD, Soldier.Does.FALLS, Soldier.Does.DOWN, Soldier.Does.FLINCHES]:
				one.live(TICK)
		gone += TICK
		if OS.has_environment("DBG") and fmod(gone, 5.0) < TICK:
			print("  %.0f %s %s %d on %.0f prey %s sure %.1f heard %s angry %.0f" % [gone, Mimic.State.keys()[m.state], Building.short(m.place), m.x, m.revenge.left, m.revenge.prey, m.sure, Building.short(m.heard_in), m._angry_at_men], " ", alife.alive().map(func(one: Folk) -> String: return "%s %d" % [Soldier.Does.keys()[one.does], one.x]))
	return gone


func _knows() -> void:
	_put()
	var near := one_who("settles", PLACE, X + 300.0, {}, "apt_2404")
	var far := one_who("settles", "hall_26_north", X, {}, "apt_2602")
	_dies()
	check("it screams and comes (%s)" % Mimic.State.keys()[m.state], m.revenge.is_on() and m.screech.is_on() and m.state == Mimic.State.PURSUE)
	check("it wants whoever is around, and nobody else", m.revenge.wants(near.id_of()) and not m.revenge.wants(far.id_of()) and m.senses.last_known(far.id_of()).is_empty())
	check("none of them is spared", not m.hunt.spares(near))
	near.enter(Building.place("hall_24_west"), 700.0)
	_live(5.0)
	var known := m.senses.last_known(near.id_of())
	check("for a while it knows where they went", known.place == near.place and absf(known.x - near.x) < 1.0)
	_live(5.5)
	near.enter(Building.place("hall_24_south"), 700.0)
	m.place = Building.place("hall_23_west") # out of reach of nose and ears
	m.x = 600.0
	_live(1.0)
	check("then no more", m.senses.last_known(near.id_of()).get("place", "") != near.place)


func _kills() -> void:
	_put()
	var two := [one_who("settles", PLACE, X + 150.0, {}, "apt_2404"), one_who("settles", PLACE, X - 250.0, {}, "apt_2403")]
	for one: Folk in two:
		one.start(Soldier.Does.STANDS)
	_dies()
	var took := _live(200.0, func() -> bool: return two.all(func(one: Folk) -> bool: return not one in alife.alive()))
	check("both are dead after %.0f seconds" % took, took < 200.0)
	_live(12.0)
	check("then it calms down", not m.revenge.is_on())


func _nobody() -> void:
	_put()
	_dies()
	var was := [false]
	_live(120.0, func() -> bool:
		was[0] = was[0] or m.place == Building.place(PLACE) and absf(m.x - X) < 300.0
		return was[0])
	check("with nobody there it comes and looks", was[0])
	_live(330.0)
	check("and gets over it (%d times stuck, %s)" % [m.progress.times, m.progress.last], not m.revenge.is_on() and m.progress.times == 0)


func _shut() -> void:
	_put()
	var room := Building.place("apt_2404")
	game.building.doors[room] = 500
	game.building.bolted["apt_2404"] = true
	for vent: String in Building.VENTS:
		game.building.vents_open.erase(vent)
	_dies("apt_2404", 700.0)
	_live(330.0)
	check("behind a door that holds: it gets over that too (%d times stuck, %s)" % [m.progress.times, m.progress.last], not m.revenge.is_on() and m.progress.times == 0)


func _rests() -> void:
	_put()
	one_who("settles", PLACE, X + 150.0, {}, "apt_2404")
	_dies()
	m._be_wounded(1000.0, true)
	check("driven off it gives up (%s)" % Mimic.State.keys()[m.state], not m.revenge.is_on() and m.is_hurt())
	m._beaten = false
	m.hurt_until = 0.0
	m.wounds = 0.0
	m.state = Mimic.State.ROAM
	_dies()
	check("the next one it only screams for", not m.revenge.is_on() and m.state == Mimic.State.ROAM and m.revenge.felt == 2)


func _you() -> void:
	_put("hall_25_north", 300.0)
	_dies("office_apartment", game.survivor.world_x + 150.0)
	check("the player as well (%s)" % Mimic.State.keys()[m.state], m.revenge.wants("player") and m.fury > 0.0 and m.heard_in == game.level.scene_file_path and m.state in [Mimic.State.GO, Mimic.State.HUNT])


## A few bullets of the player buy time, and nothing they do kills it.
func _scared() -> void:
	for kind: Array in [["p12", 4, 1], ["mp5", 6, 1], ["shotgun", 2, 8]]:
		for rage in 2:
			_put("office_apartment", game.survivor.world_x + 300.0)
			m.calm = 0.0
			m.hunt.respects_until = -INF
			if rage:
				_dies("office_apartment", game.survivor.world_x + 200.0)
			var gun: Dictionary = Bullets.GUNS[kind[0]]
			var shots := 0
			while not m.is_scared() and shots < 40:
				shots += 1
				for i in kind[2]:
					m.be_shot(game.survivor.world_x, false, 1, m.part_of(gun.beats_it) / gun.pellets if gun.has("beats_it") else 0.0, gun.get("scares", 1.0))
				_live(0.3)
			var grabbed := [false]
			var away := _live(200.0, func() -> bool:
				grabbed[0] = grabbed[0] or m.state == Mimic.State.GRAB
				return not m.is_scared())
			check("%s%s: it runs after %d hits, for %.0f seconds, and touches nobody" % [kind[0], ", in its rage" if rage else "", shots, away], shots <= (kind[1] if not rage else ceili(kind[1] * 1.6)) and away > (100.0 if not rage else 45.0) and not grabbed[0])
			if rage:
				check("then it goes on with that", m.revenge.is_on())
	_put()
	for i in 500:
		m.be_shot(m.x + 100.0, i % 2 == 0)
	check("500 bullets: it is hurt and alive (%s)" % Mimic.State.keys()[m.state], m.is_hurt() and m.state != Mimic.State.AWAY)


## Beaten, it heals in its nest. Somebody works on a door on its floor: it gets up, not at once, and goes there.
func _woken() -> void:
	for loud: float in [0.0, 0.8, 1.2]:
		_put()
		m._be_wounded(100.0)
		m._lie_down()
		var began: float = game.traces.now()
		var hall := Building.place("hall_%d_south" % m.lives_on)
		var beat := [0.0]
		var up := await _live(170.0, func() -> bool:
			beat[0] += TICK
			if loud > 0.0 and beat[0] > 2.4:
				beat[0] = 0.0
				m.hear_people(hall, 500.0, loud, "police:0")
			return m.state != Mimic.State.SLEEP)
		print("loud %.2f: up after %.0f s (%.0f min), wounds %.1f of %.1f, %s" % [loud, up, (game.traces.now() - began) * 60.0, m.wounds, m.wounds_bears, Mimic.State.keys()[m.state]])
		if loud == 0.0:
			check("undisturbed it lies there for twenty minutes, or less while fed", up > 30.0 and up < 65.0)
			check("and is whole then", m.wounds < 0.5)
		else:
			check("noise on its floor gets it up sooner", up < 45.0)
			check("not before it is half healed", up > 12.0)
			check("and it goes after that", m.state in [Mimic.State.LURE, Mimic.State.PURSUE, Mimic.State.SPY, Mimic.State.GO])
			check("without respect for the guns", m.hunt.bumped.has("police:0"))
	_put()
	m.place = m.nest
	m.x = m._sleeps_at()
	m.state = Mimic.State.SLEEP
	m.wounds = 0.0
	for i in 12:
		m.hear_people(Building.place("hall_%d_south" % (m.lives_on + 1)), 500.0, 0.45, "folk:x")
	check("work on another floor lets it sleep", m.state == Mimic.State.SLEEP and m.woken_by.is_empty())


## How long it lies in its nest and what that costs it: hungry, fed, and hungry with a body beside it.
func _heals() -> void:
	for how: Array in [["hungry", 0.65, false, 18.0, 22.0], ["fed", 0.0, false, 9.0, 12.0], ["hungry with a body", 0.65, true, 9.0, 14.0]]:
		_put()
		game.clock.hour = 23.0
		m._be_wounded(100.0)
		check("%s: no health left, and it is alive" % how[0], m.health_left() == 0.0 and m.state != Mimic.State.AWAY)
		m.hunger.level = how[1]
		m.knows_food.clear()
		if how[2]:
			game.carrion.leave(m.nest, m._sleeps_at() + 60.0, "", "beside_it").body.left = 1.0
			m.knows_food.append("beside_it")
		m._lie_down()
		var began: float = game.traces.now()
		var ate := [false]
		var says := Behavior._its_healing(m)
		check("%s: its page says how fast (%s)" % [how[0], says], says == ("10 hp a minute, in its nest, fed" if how[0] == "fed" else "5 hp a minute, in its nest"))
		check("%s: and Behavior reads it" % how[0], Behavior.of(game, m).rows.any(func(row: Array) -> bool: return row[0] == "Heals" and row[1] == says))
		await _live(120.0, func() -> bool:
			m._cool(TICK)
			ate[0] = ate[0] or m.state == Mimic.State.FEED
			return not m.is_hurt())
		var took: float = (game.traces.now() - began) * 60.0
		print("%s: whole after %.1f minutes, hunger %.2f then %.2f, %s" % [how[0], took, how[1], m.hunger.level, Behavior._its_healing(m)])
		check("%s: that takes %d to %d minutes" % [how[0], how[3], how[4]], took >= how[3] and took <= how[4])
		check("%s: whole then" % how[0], m.health_left() > 0.99)
		check("%s: it eats what lies there" % how[0], ate[0] == how[2])
		check("%s: healing makes it hungrier, but it does not starve" % how[0], how[2] or m.hunger.level > how[1] + 0.3 or m.hunger.level > 0.84 and not m.hunger.level > 0.9)
