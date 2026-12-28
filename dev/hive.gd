extends "res://dev/turning.gd"
## Development only: where the Father lives and how it moves: at home on floor 23, the way up from there, to another floor
## after a week and never more than two floors at once, and its converts, four at most, half of them above it and half below. Give a folder for
## pictures or `-`, and one part: `home moves reach limit faces top starts`.


func _ready() -> void:
	seed(OS.get_environment("SEED").to_int() if OS.has_environment("SEED") else 4)
	RenderingServer.render_loop_enabled = false
	SaveGame.file = "user://hive_test.save"
	Settings.developer_keys = true
	var args := OS.get_cmdline_user_args()
	for part in ["home", "moves", "reach", "limit", "faces", "top", "starts"]:
		if args.size() < 2 or args[1] == part:
			await _begin()
			game.converts.set_process(false)
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func floor_now() -> int:
	return game.building.floor_of(game.mimic.place)


func _home() -> void:
	var m := game.mimic
	check("it lives on floor 23 (%s)" % Building.short(m.nest), m.lives_on == 23 and game.building.floor_of(m.nest) == 23 and game.building.floor_of(m.starts()) == 23)
	m.be_somebody()
	check("one sees where it sleeps", game.place_called(m.nest).has_node("Den"))
	for to: String in ["hall_24_south", "hall_22_south", "hall_25_south"]:
		check("it gets from there to %s" % to, not game.building.route(m.nest, 270.0, Building.place(to), 1100.0).is_empty())
	check("and down for a body", not game.building.route(m.nest, 270.0, m.way_down()[0], m.way_down()[1]).is_empty())
	await go("laundry_23", 420.0)
	m.place = Building.place("hall_24_south")
	await light_up()
	await picture("hive_laundry")


func _moves() -> void:
	var m := game.mimic
	await go("office_apartment", 1200.0)
	m.settle()
	m.be_somebody()
	on(7, 20.0)
	check("not before a week is over", not m._migrates() and m.lives_on == 23)
	var been := {}
	var stayed := 0
	for i in 60:
		game.clock.day += 8
		var was: int = m.lives_on
		if m._migrates():
			check_quietly(absi(was - m.lives_on) in [1, 2] and m.lives_on in Mimic.MIGRATES_TO and game.building.floor_of(m.nest) == m.lives_on, "from %d to %d" % [was, m.lives_on])
			been[m.lives_on] = been.get(m.lives_on, 0) + 1
			m.place = m.nest
			m.x = m._sleeps_at()
		else:
			stayed += 1
	check("mostly it moves, sometimes it stays (%s, stayed %d of 60)" % [been, stayed], been.size() > 1 and stayed > 5 and stayed < 45)
	check("what it slept on stays behind (%d places)" % m.dens.size(), m.dens.size() > 1)
	m.lives_on = 23
	m.nest = Mimic.NEST
	m.settle()
	var one := game.converts.make(25)
	check("on demand it moves up", m._migrates(true))
	if m.lives_on == 25:
		check("and whoever was there takes the floor that it left", game.converts.floor_for(one) == 23)
	var home: String = m.nest
	m.hurt_until = 0.0
	on(9, 9.0)
	var took := lives(4.0, func() -> bool: return m.place == home)
	check("it gets there by itself (%.2f hours)" % took, m.place == home)
	var kept: Dictionary = SaveGame._take(m, SaveGame.MIMIC)
	check("a save knows that", kept.lives_on == m.lives_on and kept.nest == home and kept.dens.has(home))


func check_quietly(ok: bool, what: String) -> void:
	if not ok:
		check(what, false)


## How long it is on which floor in three days without anybody making noise.
func _reach() -> void:
	await go("office_apartment", 1200.0)
	on(1, 8.0)
	game.mimic.settle()
	var hours := {}
	for i in 72 * 6:
		lives(1.0 / 6.0, func() -> bool: return false)
		var at: Variant = "away" if game.mimic.state == Mimic.State.AWAY else floor_now()
		hours[at] = hours.get(at, 0.0) + 1.0 / 6.0
	print("      hours by floor: ", hours)
	check("it is on its floor most of the time, and on others", hours.get(23, 0.0) > 20.0 and hours.size() > 1)


func _limit() -> void:
	none()
	var c := game.converts
	for i in Converts.MOST:
		check_quietly(c.make() != null, "number %d" % (i + 1))
	check("six, and no more", c.alive().size() == 6 and c.make() == null and not c.turning.wants())
	var on_floor := {}
	for one: Convert in c.alive():
		on_floor[c.floor_for(one)] = on_floor.get(c.floor_for(one), 0) + 1
	check("none on the floor of the hive, and spread out %s" % on_floor, not on_floor.has(23) and on_floor.size() == c.floors().size())
	check("three go up and three go down", c._many_on(1) == 3 and c._many_on(-1) == 3)
	var first: Convert = c.alive()[0]
	first.die()
	check("one dies, and it wants another at once", c.alive().size() == 5 and c.turning.wants())


## Residents, too, and whoever lies there gets up as who they were.
func _faces() -> void:
	none()
	var c := game.converts
	var who := {career = "unemployed", woman = false, wears = {"jacket": "red_hoodie", "trousers": "sweatpants", "shoes": "sneakers"}}
	var body := game.carrion.leave(Building.place("hall_24_north"), 900.0, Folk.key_of(who), "folk:resident_kit_marlow")
	var one := c.rise(body)
	check("the dead neighbor gets up as himself (%s)" % one.called, one.called == "Kit Marlow" and not one.is_woman())
	check("and names a wrong flat (%s)" % one.words(), one.words().wrong != "2408")
	one.show_themselves()
	await go("hall_24_north", 700.0)
	one.start(Convert.Does.ROAMS)
	one.enter(Building.place("hall_24_north"), 850.0)
	one.stage = 4
	one.does = Convert.Does.HUNTS
	one.show_themselves()
	await light_up()
	await picture("hive_kit")
	var kept := one.to_save()
	check("a save knows them", Convert.resident(kept.career).name == "Kit Marlow")
	one.die()
	check("and there is something left of them", game.carrion.called("convert:kit_marlow") != null)
	for i in 40: # many more than there are people
		var more := c.make()
		if more == null:
			check("somebody for number %d" % i, false)
			break
		more.die()
	check("it never runs out of faces", true)


func _top() -> void:
	none()
	await go("office_apartment", 1200.0)
	game.building.chained = false
	for room: String in Building.VENTS: # it gets into the vents through flats that stand open
		if Building.ROOMS.has(room) and game.building.floor_of(Building.place(room)) == 25 and Building.place(room) != Mimic.APARTMENT:
			game.building.doors[Building.place(room)] = 0
			game.building.bolted.erase(room)
			game.unlock_broken(Building.place(room))
	var one := game.converts.make(25)
	one.asks_from = INF
	var up := 0.0
	var down := 0.0
	for i in 48 * 4:
		for k in 450: # so long takes a quarter of an hour
			game.clock.advance(0.1 / game.clock.seconds_per_hour)
			one.live(0.1)
		if game.building.floor_of(one.place) == 26: up += 0.25
		if game.building.floor_of(one.place) == 25: down += 0.25
	check("the one on 25 also looks round 26 (%.1f h there, %.1f h on 25 of 48)" % [up, down], up > 1.0 and down > up)


func light_up() -> void:
	for node in game.level.get_children():
		if node is PixelLight:
			node.switched_on = true
	game.level.set_power(true)
	for i in 3:
		await get_tree().process_frame


## Two when a game begins, one on each side. The Father counts them: only two more, and a new one for each that dies.
func _starts() -> void:
	var c := game.converts
	check("a check begins without any (%d)" % c.alive().size(), c.alive().is_empty())
	c.begin()
	check("and so does a new game", c.alive().is_empty())
	GameMap.now.cast = {"convert": {"starts": 2}}
	for i in 40:
		c.begin()
		var on_floors := c.alive().map(func(one: Convert) -> int: return c.floor_for(one))
		check_quietly(c.alive().size() == 2 and c._many_on(1) == 1 and c._many_on(-1) == 1, "one up and one down: %s" % [on_floors])
		check_quietly(c.alive().all(func(one: Convert) -> bool: return one.place != game.level.scene_file_path and one.place != game.mimic.nest and game.building.floor_of(one.place) == c.floor_for(one)), "each on its own floor: %s" % [on_floors])
		if i == 39:
			break
		for one: Convert in c.all:
			one.queue_free()
		c.all.clear()
	check("there is room for four more", not c.is_full() and range(4).all(func(_i: int) -> bool: return c.make() != null) and c.is_full() and c.make() == null)
	check("three up and three down", c._many_on(1) == 3 and c._many_on(-1) == 3)
	c.alive()[0].die()
	check("and for a new one when one dies", not c.is_full())
	var kept: Dictionary = c.to_save()
	c.from_save(kept)
	check("a saved game has as many as it had (%d)" % c.alive().size(), c.alive().size() == 5)
	GameMap.now.cast = {"convert": {"starts": 0}}
	for one: Convert in c.all:
		one.queue_free()
	c.all.clear()
	c.begin()
	check("0 and there are none", c.alive().is_empty())
	GameMap.now.erase("cast")
