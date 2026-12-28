extends "res://dev/hiders.gd"
## Development only: how the Mimic works out where people sleep, see ItsSleepers. Parts: `reads`, `one_bed`, `left_over`, `returns`,
## `misled`, `blind`, `saves`, `page`, `upstairs` (a flat with two storeys: it searches both, and does not climb in and out),
## `temper` (with converts, with a body, with neither), `grille` (whom it sees through one), `envoys` (it sends a convert after somebody).

const ALL := ["reads", "one_bed", "left_over", "returns", "misled", "blind", "saves", "page", "upstairs", "temper", "grille", "envoys"]
const ROOM := "apt_2403"
const OTHER := "apt_2404"


func _ready() -> void:
	SaveGame.file = "user://sleepers_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	game.resume(game.APARTMENT, 1200.0)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in ALL:
		if what in ["", part]:
			seed(11)
			_fresh()
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Nobody lives, it knows nothing, and it is evening on the third day.
func _fresh() -> ItsSleepers:
	_clear_all()
	game.traces.marks.clear()
	game.traces.beds.clear()
	game.clock.day = 3
	game.clock.hour = 22.0
	mimic.settle()
	mimic.senses.forget()
	mimic.hunt = ItsHunt.new(mimic, game)
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	mimic.fury = 0.0
	mimic.anger = 0.0
	mimic.hunger.level = 0.5
	mimic.knows_food.clear()
	mimic.state = Mimic.State.LISTEN
	return mimic.hunt.sleepers


func _stands(where: String, x: float) -> void:
	mimic.place = Building.place(where)
	mimic.x = x
	mimic.hunt.sleepers.mind()


## It has to come near a bed to smell who sleeps there.
func _reads() -> void:
	var known := mimic.hunt.sleepers
	game.traces.sleeps(Building.place(ROOM), 700.0, "resident_a")
	_stands(ROOM, 1000.0)
	check("a bed at the other end of the room tells it nothing (%.2f)" % known.chance(ROOM), known.chance(ROOM) == 0.0)
	_stands(ROOM, 650.0)
	check("beside it, it knows (%.2f, %s)" % [known.chance(ROOM), known.why(ROOM)], known.chance(ROOM) > 0.8 and known.bed_of("resident_a") == ROOM)
	known.looked_through(ROOM)
	check("an empty bed does not rule the room out", not known.is_ruled_out(ROOM) and known.chance(ROOM) > 0.8)
	game.clock.advance(ItsSleepers.SIGNS.bed[1])
	known.mind()
	check("after two days half of that is left (%.2f)" % known.chance(ROOM), absf(known.chance(ROOM) - ItsSleepers.SIGNS.bed[0] / 2.0) < 0.05)
	mimic.knows_food.append("folk:resident_a")
	known.mind()
	check("whoever it knows to be dead sleeps nowhere", known.chance(ROOM) == 0.0)
	known = _fresh()
	for where: String in ["stairs_23", "hall_24_north", "duct_24_north"]:
		if Building.ROOMS.has(where) or game.building.knows(Building.place(where)):
			known.add_sign(where, "night", "resident_a")
	check("nobody sleeps on stairs, in halls or in ducts", known.places().is_empty())


func _one_bed() -> void:
	var known := mimic.hunt.sleepers
	known.add_sign(OTHER, "night", "resident_a")
	var alone := known.chance(OTHER)
	known.add_sign(ROOM, "bed", "resident_a")
	check("whose bed it knows sleeps nowhere else (%.2f, before %.2f)" % [known.chance(OTHER), alone], known.chance(OTHER) < alone * 0.5)
	game.clock.advance(5.0)
	known.add_sign(OTHER, "bed", "resident_a")
	check("they moved: the new bed counts, the old one hardly (%.2f and %.2f)" % [known.chance(OTHER), known.chance(ROOM)], known.bed_of("resident_a") == OTHER and known.chance(OTHER) > 0.8 and known.chance(ROOM) < 0.3)


## Somebody is about on the floor, and flat after flat is ruled out.
func _left_over() -> void:
	var known := mimic.hunt.sleepers
	mimic.senses.notice("resident_a", Building.place("hall_24_north"), 500.0, "smelled")
	known.mind()
	var flats := known.left_on(24)
	var first := known.chance(flats[0])
	check("somebody lives on 24, in one of %d flats (%.2f each)" % [flats.size(), first], first > 0.0 and first < 0.5)
	for flat: String in flats.slice(1):
		known.looked_through(flat)
	check("all others ruled out: it is the last one (%.2f)" % known.chance(flats[0]), known.chance(flats[0]) >= ItsSleepers.LEFT_OVER - 0.02 and known.chance(flats[1]) == 0.0)
	check("it checks that one next", known.to_check(flats)[0] == flats[0])
	check("nothing known of 25, so no guess there", known.left_on(25).all(func(flat: String) -> bool: return known.chance(flat) == 0.0))


## It found the bed by day. At night it comes for whoever lies in it, by itself.
func _returns() -> void:
	_runs_in(OTHER)
	var one: Folk = alife.alive()[0]
	mimic.senses.forget()
	mimic._angry_at_men = 0.0
	mimic.hunt = ItsHunt.new(mimic, game)
	var known := mimic.hunt.sleepers
	game.clock.hour = 15.0
	known.add_sign(OTHER, "bed", one.id_of())
	known.looked_through(OTHER)
	check("it does not wait beside the empty bed", known.worth(OTHER) == 0.0)
	game.clock.hour = 23.0
	one.start(Soldier.Does.SLEEPS)
	check("at night it is worth going there (%.2f)" % known.worth(OTHER), known.worth(OTHER) > 0.6)
	mimic.state = Mimic.State.LISTEN
	check("and it does (%s, %s)" % [Mimic.State.keys()[mimic.state], mimic.hunt.room], mimic.hunt.sets_out() and mimic.hunt.room == OTHER)
	check("it gets in", _gets_in(OTHER) != "")
	live(200.0, func() -> bool: return alife.alive().is_empty(), true)
	check("and finds them", alife.alive().is_empty())


## What the player can do about it.
func _misled() -> void:
	var known := mimic.hunt.sleepers
	game.traces.sleeps(Building.place(ROOM), 700.0)
	check("without sheets the bed smells of nobody", game.traces.airs(Building.place(ROOM), 710.0))
	_stands(ROOM, 690.0)
	check("and tells it nothing", known.chance(ROOM) == 0.0)
	game.traces.sleeps(Building.place(OTHER), 700.0)
	_stands(OTHER, 690.0)
	check("a night in another bed leads it there", known.bed_of("player") == OTHER)


## Somebody sleeps behind a wall, and it never came by.
func _blind() -> void:
	var known := mimic.hunt.sleepers
	_runs_in(ROOM)
	mimic.senses.forget()
	mimic.hunt = ItsHunt.new(mimic, game)
	known = mimic.hunt.sleepers
	alife.alive()[0].start(Soldier.Does.SLEEPS)
	alife.alive()[0].pass_time(0.1)
	mimic.place = Building.place("hall_23_south")
	mimic.x = 500.0
	for i in 40:
		mimic.hunt.mind(1.0)
	check("a sleeper it never came near is no clue (%.2f)" % known.chance(ROOM), known.chance(ROOM) == 0.0)


func _saves() -> void:
	var known := mimic.hunt.sleepers
	known.add_sign(ROOM, "bed", "resident_a")
	known.looked_through(OTHER)
	var new := ItsHunt.new(mimic, game)
	new.from_save(str_to_var(var_to_str(mimic.hunt.to_save())))
	check("a save has all of it", is_equal_approx(new.sleepers.chance(ROOM), known.chance(ROOM)) and new.sleepers.is_ruled_out(OTHER))
	new.from_save({})
	check("an old save has none, and that is fine", new.sleepers.places().is_empty())


## The page of the console.
func _page() -> void:
	var known := mimic.hunt.sleepers
	known.add_sign(ROOM, "bed", "resident_a")
	known.add_sign("apt_2306", "light")
	known.looked_through(OTHER)
	mimic.heat[Building.place("stairs_23")] = 1.2
	var rows: Array = WatchPages.new(game)._its_sleepers(mimic)
	check("the page names flats, no stairs", rows.size() > 3 and not JSON.stringify(rows).to_lower().contains("stairs"))


## Somebody is upstairs in the flat where it suspects them, asleep or awake. It goes in once and finds them.
func _upstairs() -> void:
	for how: String in ["heard", "suspected", "seen", "sated", "from above"]:
		var known := _fresh()
		var room := "apt_2204"
		game.clock.hour = 3.0
		game.building.vents_open.erase(room)
		var up := Building.place("apt_2204_up")
		var one := one_who("settles", "apt_2204_up", 1400.0, {}, room)
		one.start(Soldier.Does.SLEEPS)
		mimic.place = Building.place("hall_22_south")
		mimic.x = 900.0
		mimic.lives_on = 23
		mimic._floor = 22
		mimic._visit = 200.0
		match how:
			"heard": mimic.senses.notice(one.id_of(), up, 1400.0, "heard")
			"seen": mimic.senses.be_told(one.id_of(), up, 1400.0)
			"suspected": mimic.hunt.suspect(room, ItsHunt.SAW)
			"sated":
				mimic.hunt.suspect(room, ItsHunt.SAW)
				mimic.senses.notice(one.id_of(), up, 1400.0, "heard")
			"from above":
				mimic.place = up
				mimic.x = 300.0
				mimic.hunt.suspect(room, ItsHunt.SAW)
		mimic.hunt.mind(1.0)
		mimic.state = Mimic.State.LISTEN
		mimic.hunt.sets_out()
		if how == "sated":
			mimic.hunt.last_kill = game.traces.now()
			game.carrion.leave(mimic.nest, 500.0, "", "extra_1").body.left = 1.0
			mimic.knows_food.append("extra_1")
			mimic.hunger.level = 0.1
		var was := mimic.place
		var last := ""
		var crossed := 0
		var last_at := -INF
		var gone := 0.0
		var reached := false
		while gone < 420.0 and one.is_out():
			live(STEP, func() -> bool: return false, true)
			gone += STEP
			reached = reached or mimic.place == up
			if mimic.place != was:
				if Building.is_duct(was) != Building.is_duct(mimic.place) and Building.place(room) in [was, mimic.place]:
					crossed += int(gone - last_at < 25.0)
					last_at = gone
				was = mimic.place
			var now := "%s %s" % [Mimic.State.keys()[mimic.state], Building.short(mimic.place)]
			if OS.has_environment("TRACE") and now != last:
				last = now
				print("   %.1f %s %.0f" % [gone, now, mimic.x])
		check("%s: it goes in and looks through both storeys (%s after %.0f s, turned round in the vent %d times)" % [how, "leaves them" if one.is_out() else "gets them", gone, crossed], crossed == 0 and reached)


func _temper() -> void:
	mimic.hunger.level = 0.3
	mimic.hunt.last_kill = -INF
	one_who("settles", "hall_26_west", 700.0, {}, OTHER)
	check("no convert, no body: desperate", mimic.hunt.is_desperate() and mimic.hunt.is_short() and not mimic.hunt.is_sated())
	game.clock.hour = (mimic.rests().x + mimic.rests().y) / 2.0
	check("so it does not even sleep", not mimic.is_asleep_time())
	mimic.hunt.was_driven_off(true)
	check("and is back after %d hours" % ItsHunt.RESPECTS_DESPERATE, is_equal_approx(mimic.hunt.respects_until - game.traces.now(), ItsHunt.RESPECTS_DESPERATE))
	mimic.hunt.respects_until = -INF
	var body := game.carrion.leave(mimic.nest, 500.0, "", "extra_1")
	body.body.left = 1.0
	mimic.knows_food.append("extra_1")
	check("with a body it is as ever", not mimic.hunt.is_desperate() and not mimic.hunt.is_passive() and not mimic.hunt.is_short())
	body.body.left = 0.0
	var one := game.converts.make(24)
	check("with a convert it leaves it to that one, without a body as well", one != null and mimic.hunt.is_passive() and not mimic.hunt.is_short() and mimic.hunt.is_sated())
	mimic.hunger.level = 0.95
	check("until it is hungry and has nothing to eat", mimic.hunt.is_short() and not mimic.hunt.is_sated())
	_no_converts()


func _no_converts() -> void:
	for one: Convert in game.converts.all.duplicate():
		game.converts.all.erase(one)
		one.queue_free()


## It crawls past. Somebody sleeps far away in the dark behind it. The survivor there would not be noticed.
func _grille() -> void:
	var grille := mimic.hunt.grille_of(OTHER)
	var at: float = grille[2]
	var far := 300.0 if at < game.building.width(Building.place(OTHER)) / 2.0 else -300.0
	var one := one_who("settles", OTHER, at + far, {}, OTHER)
	one.start(Soldier.Does.SLEEPS)
	mimic.place = grille[0]
	mimic.x = grille[1] + 300.0
	mimic.state = Mimic.State.ROAM
	for i in 20:
		mimic._use_senses(0.1)
	check("away from the grille it sees nobody", not mimic.senses.has(one.id_of()))
	mimic.x = grille[1] + 10.0
	for i in 20:
		mimic._use_senses(0.1)
	check("beside it, it sees who sleeps in there", mimic.senses.has(one.id_of()))
	mimic.hunt.sleepers.mind()
	check("and knows that somebody sleeps there (%.2f, %s)" % [mimic.hunt.sleepers.chance(OTHER), mimic.hunt.sleepers.why(OTHER)], mimic.hunt.sleepers.chance(OTHER) > 0.8)


func _envoys() -> void:
	var envoys := mimic.hunt.envoys
	var convert := game.converts.make(24)
	var one := one_who("settles", "hall_24_north", 700.0, {}, OTHER)
	mimic.senses.notice(one.id_of(), one.place, one.x, "heard")
	envoys.mind(10.0)
	check("a sound is not enough", envoys.whom == "")
	mimic.senses.notice(one.id_of(), one.place, one.x, "smelled")
	envoys.mind(10.0)
	check("it sends one after them (%s)" % envoys.words(), envoys.whom == one.id_of() and game.converts.is_sent_after(one.id_of()))
	check("and does not go for them itself", mimic.state != Mimic.State.PURSUE and convert != null)
	_no_converts()
