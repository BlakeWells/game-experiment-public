extends "res://dev/civilians.gd"
## Development only: somebody runs from the Mimic into a flat and shuts the door. Does it come through the grille? And
## the list of rooms that it suspects, see ItsHunt. Parts: `rates` (how often, over many tries, also with boards), `list`, `sets`,
## `closet`, `grille`, `start`, `passes` (somebody runs right by it in a hall), `asleep`, `touch`, `back` (shot to pieces, and out again), `weld` (it learns to break welded grilles), `respect` (whom it leaves alone after they drove it off, and flashbangs).

const FLATS := ["apt_2403", "apt_2404", "apt_2306", "apt_2303"]


func _ready() -> void:
	SaveGame.file = "user://hiders_test.save"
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
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	game.resume(game.APARTMENT, 1200.0)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in ["rates", "list", "sets", "closet", "grille", "start", "passes", "asleep", "touch", "back", "weld", "respect"]:
		if what == "" or what == part:
			seed(OS.get_environment("SEED").to_int() if OS.has_environment("SEED") else 11)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Somebody with the Mimic behind them goes into `flat` and shuts the door. The Mimic saw it.
func _runs_in(flat: String, boards := false) -> Civilian:
	_clear_all()
	var room: Array = Building.ROOMS[flat]
	var hall := Building.place(room[1])
	game.clock.day = 3
	game.clock.hour = 20.0
	game.building.doors[Building.place(flat)] = 6
	game.building.vents_open.erase(flat)
	game.building.known_vents.erase(flat)
	var one := one_who("settles", hall.get_file().get_basename(), room[2], {}, flat)
	mimic.settle()
	if "hunt" in mimic:
		mimic.hunt = ItsHunt.new(mimic, game)
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	mimic.hunger.level = 0.5
	mimic.senses.forget()
	mimic.place = hall
	mimic.x = room[2] + (300.0 if room[2] < 700.0 else -300.0)
	mimic.facing = signf(one.x - mimic.x)
	mimic.senses.look(one.id_of(), hall, one.x, 1.0, 1.0, 9.0, 1.0)
	mimic.state = Mimic.State.PURSUE
	mimic._angry_at_men = Mimic.PURSUES
	one.enter(Building.place(flat), room[3])
	Senses.saw_leave(game, one.id_of(), hall, room[2], one.place, room[3])
	var level := game.place_called(one.place)
	one.x = level.walk_to - 140.0 if room[3] < (level.walk_from + level.walk_to) / 2.0 else level.walk_from + 140.0
	var there := mimic._barricade(one.place)
	if there:
		there.built = 1.0 if boards else 0.0
		there.left = there.holds
	return one


## Only it lives, whoever hides stays where they are. Returns "vent", "door" or "" and leaves it there.
func _gets_in(flat: String, seconds := 240.0) -> String:
	var gone := 0.0
	var was := mimic.place
	while gone < seconds:
		game.clock.advance(STEP / 180.0)
		mimic._live(STEP)
		gone += STEP
		if mimic.place == Building.place(flat) and was != mimic.place:
			return "vent" if Building.is_duct(was) else "door"
		was = mimic.place
	return ""


func _rates() -> void:
	for boards: bool in [false, true]:
		var how := {"vent": 0, "door": 0, "": 0}
		for i in 60:
			_runs_in(FLATS[i % FLATS.size()], boards)
			how[_gets_in(FLATS[i % FLATS.size()])] += 1
		print("RATES boards 			: vent %d door %d not at all %d of 60" % [boards, how.vent, how.door, how[""]])


## Only what it saw, heard or smelled is on the list, and that is forgotten.
func _list() -> void:
	_runs_in("apt_2403")
	mimic.senses.forget()
	mimic._door = null
	mimic.state = Mimic.State.LISTEN
	mimic.hunt.mind(1.0)
	check("somebody it has not sensed is not on the list", mimic.hunt.score("apt_2403") == 0.0)
	var one := _runs_in("apt_2403")
	mimic.hunt.mind(1.0)
	var at_first := mimic.hunt.score("apt_2403")
	check("who it saw go in there is (%.2f)" % at_first, at_first > 0.6)
	check("and it knows who", mimic.hunt.who_is_in("apt_2403") == one.id_of())
	mimic.senses.forget()
	game.clock.advance(ItsHunt.FADES)
	check("half of that is forgotten after %d hours (%.2f)" % [ItsHunt.FADES, mimic.hunt.score("apt_2403")], absf(mimic.hunt.score("apt_2403") - at_first / 2.0) < 0.02)
	mimic.hunt.suspect("office_apartment", 1.0)
	check("the survivor's own home is never on it", mimic.hunt.score("office_apartment") == 0.0)
	var kept: Dictionary = str_to_var(var_to_str(mimic.hunt.to_save()))
	var new := ItsHunt.new(mimic, game)
	new.from_save(kept)
	check("a save has it", is_equal_approx(new.score("apt_2403"), mimic.hunt.score("apt_2403")))
	mimic.hunt.looked_through(Building.place("apt_2403"))
	check("nobody there after all: it is off the list", mimic.hunt.score("apt_2403") == 0.0)


## Short of a body it goes to what it suspects most, by the grille; angry it takes the door; with enough bodies it stays.
func _sets() -> void:
	mimic.settle()
	mimic.fury = 0.0
	mimic.anger = 0.0
	_runs_in("apt_2404")
	mimic.senses.forget()
	mimic._angry_at_men = 0.0
	mimic.hunt.suspect("apt_2404", ItsHunt.SAW)
	var went := mimic.hunt.sets_out()
	check("it sets out to where it suspects somebody (%s, %s)" % [Mimic.State.keys()[mimic.state], mimic.hunt.room], went and mimic.state == Mimic.State.SLIPS and mimic.hunt.room == "apt_2404")
	var alive := alife.alive().size()
	var got_in := _gets_in("apt_2404")
	check("and comes out of the grille there (%s)" % got_in, got_in == "vent")
	check("which is torn off", "apt_2404" in game.building.vents_open)
	live(200.0, func() -> bool: return alife.alive().size() < alive, true)
	check("whoever is in there does not live long (%d of %d)" % [alife.alive().size(), alive], alife.alive().size() < alive)
	check("and it has a body more", mimic.hunt.bodies() > 0)
	for one in game.carrion.all():
		mimic._knows_food(one)
		one.body.left = 1.0
	for i in 2:
		game.carrion.leave(mimic.nest, 500.0 + 100.0 * i, "", "extra_%d" % i).body.left = 1.0
		mimic.knows_food.append("extra_%d" % i)
	mimic.state = Mimic.State.LISTEN
	check("with enough bodies it does not go (%d of %d)" % [mimic.hunt.bodies(), mimic.hunt.wants_bodies()], not mimic.hunt.sets_out())


## A closet that was not opened, and then the survivor stands there: from then on it opens them.
func _closet() -> void:
	_clear_all()
	mimic.settle()
	mimic.hunt = ItsHunt.new(mimic, game)
	mimic.learned.erase("closets")
	var with_one := ""
	for room: String in ["apt_2403", "apt_2404", "apt_2306", "apt_2303", "apt_2506", "apt_2401"]:
		if game.place_called(Building.place(room)).get_children().any(func(node: Node) -> bool: return node is Closet and not node.bare):
			with_one = room
	game.resume(Building.place(with_one), Building.ROOMS[with_one][3])
	mimic.place = Building.place(with_one)
	mimic.x = Building.ROOMS[with_one][3]
	mimic.senses.forget()
	mimic.hunt.looked_through(mimic.place)
	mimic.hunt.mind(1.0)
	check("it looked in vain in %s and does not know closets yet" % with_one, not mimic.has_learned("closets"))
	mimic.senses.look("player", mimic.place, mimic.x, 1.0, 1.0, 9.0, 1.0)
	mimic.hunt.mind(1.0)
	check("then it sees the survivor in there: it knows", mimic.has_learned("closets"))


## The picture of a grille that was torn off while nobody was there.
func _grille() -> void:
	for room: String in ["apt_2404", "laundry_23"]:
		game.building.vents_open.erase(room)
		game.resume(Building.place(room), Building.ROOMS[room][3])
		await wait(0.1)
		var vent: Vent = game.place_called(Building.place(room)).get_children().filter(func(node: Node) -> bool: return node is Vent)[0]
		var whole: Texture2D = (vent.get_node(vent.grille) as Sprite2D).texture
		game.resume(game.APARTMENT, 1200.0)
		await wait(0.1)
		game.building.vents_open[room] = true
		game.resume(Building.place(room), Building.ROOMS[room][3])
		await wait(0.1)
		check("the grille in %s is seen to be off" % room, vent.is_off() and (vent.get_node(vent.grille) as Sprite2D).texture != whole)


## A new building: no old bodies, and what those two carried lies there.
func _start() -> void:
	for spot: Array in [["hallway", "keycard:apt_2504"], ["apt_2408", "keycard:apt_2404"], ["apt_2408", "escape_key"]]:
		var level := game.place_called(Building.place(spot[0]))
		check("no old body in %s" % spot[0], level.get_node_or_null("Corpse") == null and level.get_node_or_null("Body") == null)
		var things := level.get_node_or_null("Dropped") as Stash
		if things:
			things._fill()
		check("%s lies there" % spot[1], things != null and things.items.any(func(item: Item) -> bool: return item != null and (item.id == spot[1] or "keycard:" + str(item.get("room")) == spot[1])))
		if things:
			print("      ", things.items.map(func(item: Item) -> String: return item.id if item else "-"))


## It walks its round, and somebody without a gun runs by, from in front of it and from behind.
func _passes() -> void:
	for level: float in [0.1, 0.5]:
		var dead := 0
		var noticed := 0
		for i in 24:
			_clear_all()
			var hall := Building.place("hall_22_north")
			var side := 1.0 if i % 2 else -1.0
			mimic.settle()
			mimic.senses.forget()
			mimic.wounds = 0.0
			mimic.hurt_until = 0.0
			mimic.hunger.level = level
			mimic.place = hall
			mimic.x = 700.0
			mimic.facing = side
			mimic._floor = 22
			mimic._visit = 900.0
			mimic.state = Mimic.State.ROAM
			mimic._charge_rests = 0.0
			alife._judged.clear()
			if "hunt" in mimic: # it has enough bodies: this is not about being short of one
				mimic.hunt = ItsHunt.new(mimic, game)
				mimic.hunt.short_since = INF
			var one := one_who("settles", "hall_22_north", 700.0 + 330.0 * side, {}, "apt_2205")
			var gone := 0.0
			var went := false
			while gone < 14.0 and (one in alife.alive()):
				game.clock.advance(STEP / 180.0)
				mimic._live(STEP)
				alife._mind_it(STEP)
				alife._mind_touch()
				alife._mind_grip()
				if one.is_fit():
					one.go(700.0 - 640.0 * side, Person.RUNS, STEP)
				one.live(STEP)
				went = went or mimic.state in [Mimic.State.PURSUE, Mimic.State.CHARGE]
				gone += STEP
			dead += int(not (one in alife.alive()))
			noticed += int(went)
		print("PASSES hunger %.1f: it went for %d and killed %d of 24" % [level, noticed, dead])


## Somebody sleeps behind the inner doors of a flat, and it comes in by the grille.
func _asleep() -> void:
	for flat: String in ["apt_2303", "apt_2304", "apt_2404"]:
		_clear_all()
		mimic.settle()
		mimic.senses.forget()
		mimic.hunt = ItsHunt.new(mimic, game)
		mimic.hunger.level = 0.5
		game.clock.day = 3
		game.clock.hour = 1.0
		var level := game.place_called(Building.place(flat))
		var beds := InBed.beds(game, Building.place(flat))
		var x: float = beds[0].position.x if beds else level.walk_to - 100.0
		var one := one_who("settles", flat, x, {}, flat)
		one.start(Soldier.Does.SLEEPS)
		mimic.place = Building.place(Building.ROOMS[flat][1])
		mimic.x = Building.ROOMS[flat][2]
		mimic.state = Mimic.State.LISTEN
		mimic.hunt.suspect(flat, ItsHunt.SMELLED)
		if not mimic.hunt.begin(flat):
			print("no way into ", flat)
			continue
		var gone := 0.0
		var was := ""
		while gone < 300.0 and one in alife.alive() and one.needs.levels.health > 0.8:
			game.clock.advance(STEP / 180.0)
			mimic._live(STEP)
			alife._mind_it(STEP)
			alife._mind_touch()
			alife._mind_grip()
			if one.does == Soldier.Does.HELD:
				one.live(STEP)
			gone += STEP
			var now := "%s in %s" % [Mimic.State.keys()[mimic.state], Building.short(mimic.place)]
			if now != was:
				was = now
				print("DBG %5.1f %s x %d, them %d %s, knows %s" % [gone, now, mimic.x, one.x, Soldier.Does.keys()[one.does], mimic.senses.last_known(one.id_of())])
			elif OS.has_environment("DBG") and fmod(gone, 8.0) < STEP:
				print("DBG       x %d %s" % [mimic.x, mimic._quarry()])
		check("whoever sleeps in %s is grabbed (%.0f s)" % [flat, gone], one.needs.levels.health < 0.8 or not one in alife.alive())


## Fed, and with all it needs for today, it walks along a hall in which somebody crouches in the dark.
func _touch() -> void:
	var none := _walks_into(true)
	check("whoever it bumps into it takes, also when it has had enough (%d of 10 dead)" % none, none == 10)
	var dead := _walks_into(false)
	check("nobody is walked through (%d of 10 dead)" % dead, dead == 10)
	_bumps_into_armor()
	_sneaks_past()


## Somebody with plates on stands still in the dark, and nothing but touch tells it that they are there. It has converts and enough to eat.
func _bumps_into_armor() -> void:
	_clear_all()
	mimic.settle()
	mimic.senses.forget()
	mimic.hunt = ItsHunt.new(mimic, game)
	mimic.hunt.last_kill = game.traces.now()
	mimic.hunt.respects_until = game.traces.now() + 5.0
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	_has_a_body()
	mimic.place = Building.place("hall_22_north")
	mimic.state = Mimic.State.ROAM
	mimic.x = 600.0
	var one := one_who("settles", "hall_22_north", 700.0, {vest = true}, "apt_2205")
	one.start(Soldier.Does.STANDS)
	alife._mind_touch()
	check("a step away it does not know of them", mimic.state == Mimic.State.ROAM and mimic.senses.last_known(one.id_of()).is_empty())
	mimic.x = 680.0
	alife._mind_touch()
	check("it bumps into them and charges (%s)" % Mimic.State.keys()[mimic.state], mimic.state == Mimic.State.CHARGE and mimic._angry_at_men > 0.0)


## Somebody sneaks through a hall that it comes through later.
func _sneaks_past() -> void:
	_clear_all()
	var found := 0
	for i in 10:
		var one := one_who("settles", "hall_22_north", 200.0, {}, "apt_2205")
		for j in 1400:
			one.go(1500.0, 60.0, 0.05, true)
			if one.x > 1495.0:
				break
		found += int(not game.traces.trails.line_in(one.place, one.id_of()).is_empty())
		alife.people.erase(one)
	check("whoever sneaks leaves a trail as well (%d of 10)" % found, found >= 8)


## With neither a body nor converts it would be desperate, see ItsHunt.is_desperate.
func _has_a_body() -> void:
	mimic.knows_food.erase("extra_body")
	game.carrion.leave(mimic.nest, 500.0, "", "extra_body").body.left = 1.0
	mimic.knows_food.append("extra_body")


func _walks_into(has_had_enough: bool) -> int:
	var dead := 0
	for i in 10:
		_clear_all()
		mimic.settle()
		mimic.senses.forget()
		mimic.wounds = 0.0
		mimic.hurt_until = 0.0
		mimic.hunger.level = 0.0
		mimic.hunt = ItsHunt.new(mimic, game)
		mimic.hunt.last_kill = game.traces.now() if has_had_enough else -INF
		_has_a_body()
		mimic.place = Building.place("hall_22_north")
		mimic.x = 300.0
		var one := one_who("settles", "hall_22_north", 700.0, {}, "apt_2205")
		one.start(Soldier.Does.STANDS)
		var gone := 0.0
		while gone < 20.0 and one in alife.alive():
			if mimic.state != Mimic.State.HURT:
				mimic.place = Building.place("hall_22_north")
				mimic.state = Mimic.State.ROAM
				mimic.x += 60.0 * STEP
			mimic._live(STEP) if mimic.state == Mimic.State.HURT else null
			alife._mind_touch()
			alife._mind_grip()
			if one.does == Soldier.Does.HELD:
				one.live(STEP)
			gone += STEP
		dead += int(not one in alife.alive())
	return dead


## Shot to pieces it runs home, is whole again an hour later, and goes back to where it knew them.
func _back() -> void:
	_clear_all()
	mimic.settle()
	mimic.senses.forget()
	mimic.hunt = ItsHunt.new(mimic, game)
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	game.clock.day = 3
	game.clock.hour = 9.0 # it would sleep about now
	mimic.place = Building.place("hall_24_south")
	mimic.x = 700.0
	mimic.state = Mimic.State.ROAM
	for i in 3: # with these it would have no need to go out
		game.carrion.leave(mimic.nest, 400.0 + 100.0 * i, "", "store_%d" % i).body.left = 1.0
		mimic.knows_food.append("store_%d" % i)
	var one := one_who("settles", "hall_24_south", 900.0, {}, "apt_2403")
	mimic.senses.look(one.id_of(), one.place, one.x, 1.0, 1.0, 9.0, 1.0)
	mimic._be_wounded(100.0)
	check("it has had enough", mimic.is_hurt())
	one.place = Building.place("hall_21_north") # they are long gone, and it cannot know that
	var home := _until(3.0, func() -> bool: return mimic.hurt_until > 0.0)
	check("it gets home (%.1f hours)" % home, home < 2.0 and mimic.place == mimic.nest)
	var up := _until(3.0, func() -> bool: return mimic.place != mimic.nest)
	check("and is out again after a quarter to a third of an hour (%.2f hours), whole" % up, up > 0.14 and up < 0.5 and mimic.wounds == 0.0)
	var there := _until(2.0, func() -> bool: return mimic.place == Building.place("hall_24_south"))
	check("back to where it knew them (%.1f hours)" % there, there < 2.0)
	check("on a hunt, though it has food enough (%s)" % mimic.hunt.words(), mimic.hunt.is_short())


## Hours until that is so, or as many as it was given.
func _until(hours: float, done: Callable) -> float:
	var gone := 0.0
	while gone < hours and not done.call():
		game.clock.advance(STEP / 180.0)
		mimic._live(STEP)
		gone += STEP / 180.0
	return gone


func _weld() -> void:
	const FLAT := "apt_2401"
	var room: Array = Building.ROOMS[FLAT]
	_clear_all()
	mimic.settle()
	mimic.senses.forget()
	mimic.hunt = ItsHunt.new(mimic, game)
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	game.clock.day = 3
	game.clock.hour = 12.0
	game.building.doors[Building.place(FLAT)] = 6
	var one := one_who("settles", FLAT, Building.VENTS[FLAT][1] + 150.0, {}, FLAT)
	alife.are_still = true
	one.gun_light_on = true
	var welds := mimic.hunt.welds
	var starts := func() -> void:
		mimic.place = Building.place("hall_24_south")
		mimic.x = 700.0
		mimic.state = Mimic.State.ROAM
		mimic.senses.forget()
	starts.call()
	check("the grille is welded", game.building.is_welded(FLAT))
	check("nothing gets in there by the grille", not mimic.hunt.by_grille(FLAT))
	check("but it can go and look", mimic.hunt.by_grille(FLAT, true))
	var gone := _until(1.5, func() -> bool: return welds.waits())
	check("it has seen somebody through it (%.2f hours)" % gone, welds.waits() and one.is_out() and game.building.is_welded(FLAT))
	starts.call()
	check("it does not know how yet", not mimic.hunt.by_grille(FLAT))
	mimic.state = Mimic.State.SLEEP
	mimic.place = mimic.nest
	game.clock.hour = mimic.rests().x
	_until(0.7, func() -> bool:
		mimic.state = Mimic.State.SLEEP
		return welds.can)
	check("after some sleep it does", welds.can)
	var kept := mimic.hunt.to_save()
	mimic.hunt.from_save(kept)
	check("and keeps that", welds.can and not welds.waits())
	starts.call()
	check("now it goes there to break it", mimic.hunt.by_grille(FLAT))
	_until(1.5, func() -> bool: return mimic.place == Building.place(Building.duct_of(FLAT)) and welds._left < ItsWelds.TAKES)
	one.mind.heard.clear()
	var from := game.traces.now()
	_until(1.0, func() -> bool: return not game.building.is_welded(FLAT))
	var took := (game.traces.now() - from) * 180.0
	check("that takes a minute (%.0f s)" % took, took > 57.0 and took < 63.0)
	check("whoever is in there has heard what it is", one.mind.heard.any(func(it: Dictionary) -> bool: return it.what == "weld"))
	_until(0.3, func() -> bool: return mimic.place == Building.place(FLAT))
	check("and it is in", mimic.place == Building.place(FLAT) and game.building.vents_open.has(FLAT))
	alife.are_still = false


func _respect() -> void:
	_clear_all()
	_has_a_body()
	mimic.settle()
	mimic.senses.forget()
	mimic.hunt = ItsHunt.new(mimic, game)
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	game.clock.day = 3
	game.clock.hour = 12.0
	mimic.place = Building.place("hall_25_south")
	mimic.x = 700.0
	mimic.state = Mimic.State.PURSUE
	mimic._shot_by_men = true
	mimic._be_wounded(100.0)
	check("driven off by armed people it leaves them alone", mimic.is_hurt() and mimic.hunt.respects() and mimic.hunt.keeps_off(Building.place("hallway")))
	check("and is healed after half an hour", _until(4.0, func() -> bool: return not mimic.is_hurt() and mimic.place != mimic.nest) < 3.5)
	var there := 0
	for i in 60:
		_until(0.1, func() -> bool: return false)
		there += int(game.building.floor_of(mimic.place) == 25)
	check("for hours it keeps off that floor (%d of 60)" % there, there < 6)
	mimic._visit = 100.0
	mimic._floor = 25
	mimic.wounds = 0.0
	mimic.place = Building.place("hall_25_south")
	mimic.x = 700.0
	mimic.state = Mimic.State.ROAM
	mimic.be_shot(900.0)
	check("shot at there it runs (%s)" % Mimic.State.keys()[mimic.state], mimic.state == Mimic.State.FLEE)
	var gone := _until(2.0, func() -> bool: return game.building.floor_of(mimic.place) != 25)
	check("and gets off the floor (%.2f hours)" % gone, gone < 1.0)
	mimic.hunt.from_save(mimic.hunt.to_save())
	check("that is kept", mimic.hunt.respects() and mimic.hunt.off_floor == 25)
	mimic._shot_by_men = false
	mimic.hunt.respects_until = -INF
	mimic.hunt.was_driven_off(false)
	check("but not for the survivor", not mimic.hunt.respects())
	mimic.learned.erase("flashbang")
	var held := []
	for i in 7:
		mimic._stunned = false
		mimic._wait = 0.0
		mimic.state = Mimic.State.ROAM
		mimic.be_banged(6.0)
		held.append(mimic._wait if mimic._stunned else 0.0)
	check("each flashbang holds it for less, in the end not at all (%s)" % str(held), held[0] > held[3] and held[3] > 0.0 and held[6] == 0.0)
