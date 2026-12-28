extends "res://dev/grab.gd"
## Development only: the small thing that leaps at people, see Parasite. After `--`: "looks <folder>" for a picture of each look,
## "styles <folder>" for all the ways a dark web could look, see DarkWeb.LOOK. Without anything, or with the name of one part: the checks.
## Record "film leap", "film wrap", "film hatch", "film me" or "film shot" with --write-movie <file.avi> --fixed-fps 30.

const PLACE := 700.0
const PARTS := ["hunts", "fights", "masks", "knife", "crushes", "asleep", "keeps_it", "slips", "shots", "two_for_one", "never_them", "pulls", "ends_it", "me_pulls", "me", "me_too_late", "cocoon", "hatches", "blows_up", "guarded", "learns", "webs_slow", "saves", "police", "first", "watched", "sounds"]


func _ready() -> void:
	get_tree().create_timer(float(OS.get_environment("PARASITES_FOR")) if OS.has_environment("PARASITES_FOR") else 100.0).timeout.connect(get_tree().quit)
	if OS.get_cmdline_user_args() == PackedStringArray(["game"]):
		await _game()
		get_tree().quit()
		return
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	get_tree().process_frame.connect(func() -> void: game.bullets.update(minf(get_process_delta_time(), 0.1))) # that is what the squad does
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "looks":
		await _looks(args[1])
	elif args and args[0] == "styles":
		await _styles(args[1])
	elif args and args[0] == "film":
		await call("_film_" + args[1])
	else:
		for part: String in PARTS:
			if args.is_empty() or args[0] == part:
				_empty()
				print("--- ", part)
				await call("_" + part)
		print("WRONG in total: ", bad)
	get_tree().quit()


func _body(x: float, high := 0.0) -> ParasiteBody:
	var body := ParasiteBody.new()
	game.world.add_child(body)
	body.position = Vector2(0, game.survivor.ground() + Person.FEET)
	body.place_at(Vector2(x, -high))
	return body


func _looks(folder: String) -> void:
	game.survivor.place(PLACE)
	game.survivor.facing = 1.0
	alife.are_still = true
	var one := somebody("prey", PLACE + 200.0, {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
	one.facing = -1.0
	for look: String in ParasiteBody.LOOKS:
		ParasiteBody.look = look
		var all := [_body(PLACE + 75.0), _body(PLACE + 130.0), _body(PLACE + 120.0, 90.0), _body(PLACE + 197.0, 116.0), _body(PLACE + 250.0, 20.0)]
		all[1].crouch = 1.0
		all[2].way = ParasiteBody.Way.IN_AIR
		all[2].speed = Vector2(240, -60)
		all[2].turn = -0.35
		all[3].way = ParasiteBody.Way.HOLDS
		all[3].facing = 1.0
		all[3].turn = 1.2
		all[4].die(Vector2(120, -200))
		for i in 80:
			for body: ParasiteBody in all:
				body.live(1.0 / 60.0)
		game.status.visible = false
		for i in 20:
			game._mouse = Vector2(1000, 720)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/look_%s.png" % [folder, look])
		for body: ParasiteBody in all:
			body.queue_free()


# --- checks --------------------------------------------------------------------------------------------------------------

func _empty() -> void:
	for one: Folk in alife.people.duplicate():
		alife.remove(one)
	for one in game.converts.all:
		one.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()
	game.parasites.from_save({})
	game.parasites._routes.clear()
	game.parasites.watch = CocoonWatch.new(game, game.parasites)
	game.survivor.self_modulate.a = 1.0
	game.body.injuries.clear()
	for id: String in game.needs.levels:
		game.needs.levels[id] = 1.0
	game.bullets.clear()
	game.survivor.place(PLACE - 420.0)


func small(x: float, place := Mimic.HALLWAY) -> Parasite:
	var one := game.parasites.make(place, x)
	one.facing = -1.0
	one.start(Parasite.Does.ROAMS)
	return one


func full(many := Converts.MOST) -> void:
	for i in many:
		var one := game.converts.make(23)
		if one:
			one.set_process(false)


func _hunts() -> void:
	var one := somebody("prey_a", PLACE)
	one.facing = 1.0
	var it := small(PLACE + 200.0)
	it.start(Parasite.Does.WAITS)
	it._stuck = 3.0
	var seen := {}
	var got := await until(func() -> bool:
		seen[it.does] = true
		return it.holds == one, 12.0)
	check("it leaps at somebody's head (%s)" % [seen.keys().map(func(does: int) -> String: return Parasite.Does.keys()[does])], got and seen.has(Parasite.Does.LEAPS))
	await wait(0.3)
	check("they are held, and it sits on their head (%d high)" % it.high, one.does == Soldier.Does.HELD and it.high > 70.0)
	await _an_hour(one)
	check("then it wraps them up", await until(func() -> bool: return it.holds == null and game.parasites.is_wrapped(one), 8.0) and one.is_out())
	check("a blood test finds it", one.memory.get("was_held", false))
	check("it leaves them alone from now on", not game.parasites.is_prey(one))
	check("and rests for %.1f h" % (it.rests_until - game.traces.now()), it.rests_until - game.traces.now() > 3.0)
	var other := somebody("prey_b", PLACE + 60.0)
	await until(func() -> bool: return game.parasites.cocoons[0].does == Cocoon.Does.HANGS, 14.0)
	it.rests_until = 0.0
	it.start(Parasite.Does.ROAMS)
	it.senses.be_told(other.id_of(), other.place, other.x, 1.0)
	check("then it hunts the next one", await until(func() -> bool: return it.holds == other, 40.0))


## Until they lie there, and then that hour at once.
func _an_hour(who: Object) -> void:
	var struggle := game.parasites.struggle_of(who)
	if struggle and await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 22.0):
		await wait(0.3)
		game.clock.advance(1.01)


## Fifteen seconds, the fall, and an hour.
func _fights() -> void:
	var one := somebody("prey_f", PLACE)
	var it := small(PLACE + 100.0)
	it._latch(one)
	var struggle := game.parasites.struggle_of(one)
	await wait(0.4)
	check("one sees them fight with it", struggle.figure != null and not one.visible and one.does == Soldier.Does.HELD)
	var took := 0.4
	var most := Vector2(INF, -INF)
	while struggle.phase == HeadStruggle.Phase.FIGHTS and took < 20.0:
		await get_tree().process_frame
		took += minf(get_process_delta_time(), 0.1)
		most = Vector2(minf(most.x, one.x), maxf(most.y, one.x))
	check("for 15 seconds (%.1f)" % took, absf(took - 15.0) < 0.6)
	check("and stagger about (%d to %d)" % [most.x - PLACE, most.y - PLACE], most.y - most.x > 40.0)
	check("then they fall down with it on their head", await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 4.0) and it.holds == one and it.high < 30.0)
	check("on the floor (%s)" % struggle.figure.box(), struggle.figure.box().size.y < 60.0)
	check("whoever aims at them has to aim low", game.bullets.body_of(one).size.y < 40.0 and game.bullets.body_of(it).has_area())
	game.clock.advance(0.9)
	await wait(0.5)
	check("it is still there after 54 minutes, and they know nothing of it", it.holds == one and one.does == Soldier.Does.HELD and game.parasites.cocoons.is_empty())
	game.clock.advance(0.12)
	await wait(0.3)
	check("after an hour it begins to wrap them up", game.parasites.is_wrapped(one))


func _masks() -> void:
	for id: String in ["gas_mask", "bandana"]:
		_empty()
		var one := somebody("masked_" + id, PLACE, {wears = {top = "tee_red", trousers = "cargo", shoes = "boots", face = id}})
		var it := small(PLACE + 100.0)
		it._latch(one)
		var struggle := game.parasites.struggle_of(one)
		check("with a %s it gets no hold" % id, await until(func() -> bool: return it.holds == null, 8.0) and it.is_out())
		check("the mask is gone (%s)" % one.mask(), one.mask() == "" and struggle.is_broken)
		check("they fall down as well", await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 5.0))
		check("and get up alive and well", await until(func() -> bool: return one.does != Soldier.Does.HELD, 9.0) and one.is_out())
	_empty()
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	var mine := small(PLACE - 300.0)
	mine._latch(game.survivor)
	check("my own mask breaks, too", await until(func() -> bool: return mine.holds == null, 8.0) and game.inventory.wearing("face") == null)
	check("and I get up again", await until(func() -> bool: return not game.is_seized() and game.survivor.is_free(), 12.0) and game.survivor.self_modulate.a == 1.0)
	_empty()
	var man: Soldier = game.squad.everybody()[0]
	check("soldiers wear one (%s)" % man.mask(), man.mask() == "gas_mask")
	man.place = Mimic.HALLWAY
	man.x = PLACE
	man.start(Soldier.Does.STANDS)
	if man.is_out():
		var last := small(PLACE + 100.0)
		last._latch(man)
		check("it breaks theirs", await until(func() -> bool: return last.holds == null, 8.0) and man.mask() == "")
		check("they get up", await until(func() -> bool: return game.parasites.struggle_of(man) == null, 12.0) and man.is_out() and man.does == Soldier.Does.STANDS)
		last.enter(man.place, man.x + 60.0)
		last._latch(man)
		var there := game.parasites.struggle_of(man)
		check("the second time it holds on", not there.is_masked)
		await wait(1.0)
		game.squad.hit_by_others(man, 0.1, PLACE - 200.0)
		check("and a shot at them is their end", man.does == Soldier.Does.DEAD or not man.is_out())
		await wait(3.0)
	man.place = ""


func _knife() -> void:
	var one := somebody("prey_k", PLACE)
	var it := small(PLACE + 100.0)
	it._latch(one)
	var struggle := game.parasites.struggle_of(one)
	game.survivor.place(PLACE - 20.0)
	game.inventory.hands[0] = null
	game.inventory.hands[1] = null
	await wait(0.4)
	check("so early nobody gets at it", struggle.prompt() == "")
	struggle._for = 14.8
	await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 5.0)
	game.survivor.place(one.x - 40.0)
	check("without a knife I can only pull (%s, %s)" % [struggle.prompt(), struggle.second_prompt()], struggle.prompt() == "Pull it off" and struggle.second_prompt() == "")
	game.inventory.hands[0] = Item.new("kitchen_knife")
	check("with one I can stab it", await until(func() -> bool: return struggle in game._in_reach() and struggle.prompt() == "Stab it" and struggle.second_prompt() == "Pull it off", 3.0))
	struggle.use(game)
	check("that kills both", await until(func() -> bool: return not one.is_out() and it.does == Parasite.Does.DEAD, 4.0))
	await wait(3.5)
	var body := game.carrion.called("folk:" + str(one.data.id))
	check("their head is still there", body != null and ConvertKill.can_rise(body))


func _crushes() -> void:
	for how: String in ["a bullet for it", "a bullet for them", "a bottle", "a blade in them"]:
		_empty()
		var one := somebody("prey_" + how.replace(" ", "_"), PLACE)
		var it := small(PLACE + 100.0)
		it._latch(one)
		game.parasites.struggle_of(one)._for = 14.6 if how != "a bottle" else 3.0
		await wait(4.0 if how != "a bottle" else 0.5)
		match how:
			"a bullet for it": it.be_shot(PLACE - 100.0, game.survivor, 5)
			"a bullet for them": one.be_shot(PLACE - 100.0, 0.1, game.survivor)
			"a bottle": it.be_struck(PLACE - 100.0, game.survivor)
			"a blade in them": one.be_stabbed(PLACE - 100.0, 0.1, somebody("knifer", PLACE - 60.0))
		check("%s: it crushes the head, and lives" % how, not one.is_out() and it.is_out() and it.holds == null)
		await wait(3.5)
		var body := game.carrion.called("folk:" + str(one.data.id))
		check("nobody gets up without a head (%s)" % (body.look.right(20) if body else "none"), body != null and not ConvertKill.can_rise(body))
	_empty()
	var last := somebody("prey_masked", PLACE, {wears = {top = "tee_red", trousers = "cargo", shoes = "boots", face = "bandana"}})
	var small_one := small(PLACE + 100.0)
	small_one._latch(last)
	await wait(1.0)
	small_one.be_shot(PLACE - 100.0, game.survivor, 6)
	check("through a mask it cannot do that", last.is_out() and small_one.holds == null)


func _asleep() -> void:
	var one := somebody("sleeper", PLACE)
	alife.are_still = true
	one.start(Soldier.Does.SLEEPS)
	var it := small(PLACE + 100.0)
	it._latch(one)
	var struggle := game.parasites.struggle_of(one)
	await wait(1.0)
	check("whoever sleeps fights lying down", struggle.was_low and one.does == Soldier.Does.HELD and it.high < 40.0)
	await _an_hour(one)
	alife.are_still = false
	check("and is wrapped up like the others", await until(func() -> bool: return game.parasites.is_wrapped(one), 6.0))


func _keeps_it() -> void:
	var one := somebody("prey_1", PLACE)
	var other := somebody("prey_2", PLACE + 300.0)
	small(PLACE + 100.0)._latch(one)
	small(PLACE + 200.0)._latch(other)
	game.parasites.struggle_of(one)._for = 14.8
	await wait(4.0)
	var kept: Dictionary = str_to_var(var_to_str(game.parasites.to_save()))
	game.parasites.from_save(kept)
	await wait(0.6)
	var them := game.parasites
	check("both still have it on them (%d)" % them.struggles.size(), them.struggles.size() == 2 and them.alive().all(func(small_one: Parasite) -> bool: return small_one.holds != null))
	check("one lies there, the other fights on", them.struggle_of(one).phase == HeadStruggle.Phase.LIES and them.struggle_of(other).phase == HeadStruggle.Phase.FIGHTS and them.struggle_of(other)._for > 3.5)
	check("nobody of them is lost", await until(func() -> bool: return them.struggle_of(other).phase == HeadStruggle.Phase.LIES, 18.0))
	game.clock.advance(1.01)
	check("and both are wrapped up", await until(func() -> bool: return them.cocoons.size() == 2, 6.0))


func _slips() -> void:
	game.survivor.place(game.building.width(Mimic.HALLWAY) - 80.0) # out of its way
	var home: String = game.building.ways(Mimic.HALLWAY).filter(func(way: Array) -> bool: return way[3] == Building.Way.DOOR and Flats.exists(way[0]))[0][0]
	var one := somebody("prey_home", 400.0)
	one.enter(home, game.building.width(home) * 0.5)
	var it := small(PLACE)
	it.senses.be_told(one.id_of(), home, one.x, 1.0)
	var ways := game.building.ways(Mimic.HALLWAY).filter(func(way: Array) -> bool: return way[0] == home)
	check("the flat has a door to this hall", not ways.is_empty())
	var seen := {}
	var there := await until(func() -> bool:
		seen[it.does] = true
		return it.place == home, 30.0)
	check("it gets in under a shut door", there and seen.has(Parasite.Does.SLIPS))
	var duct := Building.place(Building.duct_by("hall_25_west"))
	var list := game.parasites.route(home, 100.0, duct)
	check("and there is a way for it into the vents (%d places)" % list.size(), not list.is_empty())
	it.enter(Mimic.HALLWAY, PLACE)
	it._forget_route()
	it.senses.forget()
	it._goal = [duct, 200.0]
	it.start(Parasite.Does.ROAMS)
	var vents := game.building.shafts.duplicate()
	check("it goes in there", await until(func() -> bool: return it.place == duct, 40.0))
	check("no grille is broken by that", game.building.shafts == vents)


func _shots() -> void:
	var by := somebody("shooter", PLACE - 120.0)
	alife.are_still = true
	var it := small(PLACE + 200.0)
	var hit := 0
	for i in 400:
		it.start(Parasite.Does.WAITS)
		it._stuck = 99.0
		it.high = 0.0
		it.hits = 0
		game.bullets.fire_at(by, by.place, Vector2(PLACE + 20.0, 230.0), it, "mp5", 3)
		for j in 12:
			game.bullets.update(0.05)
		hit += int(it.hits > 0)
		if it.hits > 1:
			check("one burst counts once", false)
			break
	check("about half of what others fire misses it (%d of 400 hit)" % hit, absi(hit - 200) < 45)
	it.queue_free()
	game.parasites.all.clear()
	it = small(PLACE + 200.0)
	it.be_shot(PLACE, game.survivor, 1)
	check("it flinches at the first shot", it.does == Parasite.Does.FLINCHES and it.is_out())
	await wait(0.3)
	it.be_shot(PLACE, game.survivor, 2)
	check("the second one kills it", it.does == Parasite.Does.DEAD)
	await until(func() -> bool: return it.body.is_at_rest(), 8.0)
	check("its body has come to rest on the floor (%d)" % it.body.middle().y, it.body.is_at_rest() and it.body.middle().y > -14.0)
	game.survivor.place(PLACE)
	# My own aim, over the same way as every other shot.
	it = small(PLACE + 150.0)
	it.start(Parasite.Does.WAITS)
	it._stuck = 99.0
	var body := game.bullets.body_of(it)
	game.bullets.fire(game.survivor, it.place, Vector2(PLACE, 230.0), body.get_center(), "p12", 1, 1.0, true)
	for j in 12:
		game.bullets.update(0.05)
	check("I hit it when I aim at it", it.hits == 1)
	game.bullets.fire(game.survivor, it.place, Vector2(PLACE, 230.0), body.get_center() - Vector2(0, 60), "p12", 1, 1.0, true)
	for j in 12:
		game.bullets.update(0.05)
	check("and not when I aim over it", it.hits == 1)
	alife.are_still = false


func _two_for_one() -> void:
	var them := game.parasites
	var counts := []
	small(PLACE)
	for round in 4:
		var one: Parasite = them.alive()[0]
		one.be_struck(0.0)
		one.be_struck(0.0)
		check("nothing comes back before 12 hours", them.due.all(func(at: float) -> bool: return at >= game.traces.now() + 11.9) or round > 0)
		game.clock.advance(12.1)
		await wait(0.3)
		counts.append(them.alive().size())
	check("one becomes two, up to four (%s)" % [counts], counts == [2, 3, 4, 4])
	check("they come from out of sight", them.alive().all(func(one: Parasite) -> bool: return one.place != Mimic.HALLWAY or not one.is_shown()))


## The daughters of Garret Vance are not for this.
func _never_them() -> void:
	var girl := Runaway.new()
	check("it never takes one of the daughters", not game.parasites.is_prey(girl))
	girl.free()


## Somebody lies there with one on the head.
func _down(called: String) -> HeadStruggle:
	small(PLACE + 100.0)._latch(somebody(called, PLACE))
	var struggle := game.parasites.struggles[-1]
	struggle._for = 14.8
	await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 5.0)
	return struggle


## Whoever sees it goes there and pulls. That only makes them bleed.
func _pulls() -> void:
	var struggle := await _down("prey_p")
	var one: Folk = struggle.who
	var it := struggle.by
	var other := somebody("helper", PLACE + 160.0, {brave = 1.0})
	other.facing = -1.0
	await wait(0.2)
	other.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	check("whoever sees that comes to help", await until(func() -> bool:
		game.parasites.works(other, get_process_delta_time())
		return not game.parasites.helps.is_empty(), 12.0))
	if game.parasites.helps.is_empty():
		return
	var help := game.parasites.helps[0]
	var most := 0.0
	var seen := false
	while help in game.parasites.helps:
		most = maxf(most, struggle.tug)
		seen = seen or help.figure != null and not other.visible
		await get_tree().process_frame
	check("one sees them do it", seen)
	check("they pull (%.2f), and it bleeds (%d)" % [most, struggle._bled], most > 0.8 and struggle._bled == HeadHelp.PULLS)
	check("it sits there as before, and both live", it.holds == one and one.is_out() and it.is_out())
	await wait(0.2)
	check("and they stand there again, and don't try it twice", other.visible and other.does != Soldier.Does.HELD and not struggle.is_open_to(other))


func _ends_it() -> void:
	var struggle := await _down("prey_e")
	var one: Folk = struggle.who
	var it := struggle.by
	var other := somebody("ender", PLACE + 60.0)
	HeadHelp.begin(game, game.parasites, struggle, other, true)
	check("their knife kills both", await until(func() -> bool: return not one.is_out() and it.does == Parasite.Does.DEAD, 5.0))
	check("and that one gets up again", await until(func() -> bool: return other.does != Soldier.Does.HELD and other.visible and game.parasites.helps.is_empty(), 4.0) and other.is_out())


func _me_pulls() -> void:
	var struggle := await _down("prey_m")
	var one: Folk = struggle.who
	var it := struggle.by
	game.survivor.place(one.x - 90.0)
	await wait(0.3)
	struggle.second_use(game)
	check("I walk there and pull", await until(func() -> bool: return struggle.tug > 0.8, 4.0) and game.survivor.self_modulate.a == 0.0)
	check("then I stand there again", await until(func() -> bool: return game.survivor.is_free() and game.survivor.self_modulate.a == 1.0, 9.0))
	check("and it is still there (bled %d)" % struggle._bled, it.holds == one and one.is_out() and struggle._bled == HeadHelp.PULLS)
	struggle.second_use(game)
	await until(func() -> bool: return struggle.tug > 0.5, 4.0)
	small(game.survivor.world_x + 40.0)._latch(game.survivor)
	await wait(0.4)
	check("whoever is leapt at themselves lets go of it", game.parasites.helps.is_empty() and game.is_seized())


func _me() -> void:
	game.survivor.place(PLACE)
	var it := small(PLACE + 150.0)
	it.start(Parasite.Does.WAITS)
	it._stuck = 3.0
	check("it leaps at my head", await until(func() -> bool: return it.holds == game.survivor, 14.0))
	check("I am held", game.is_seized())
	await wait(1.0)
	check("I see myself fight, and the two keys", game.survivor.self_modulate.a == 0.0 and game.grip_bar.visible)
	var begins := it.grip_lost
	for i in 12:
		game.parasites.wriggle(KEY_E)
	check("the same key again and again does nothing", it.grip_lost < begins + Parasites.PULL * 1.5)
	var took := 0.0
	var presses := 0
	while it.holds and took < 14.0:
		game.parasites.wriggle(KEY_Q if presses % 2 == 0 else KEY_E)
		presses += 1
		await wait(0.125)
		took += 0.125
	check("both in turns tear it off, 8 a second in %.1f s" % took, it.holds == null and not game.is_seized() and it.is_out() and took > 2.0 and took < 9.0)
	await wait(0.1)
	check("the keys are gone", not game.grip_bar.visible)
	check("and walk again", await until(func() -> bool: return game.survivor.is_free(), 3.0))
	check("it comes again, and I do nothing", await until(func() -> bool: return it.holds == game.survivor, 40.0))
	var hour := game.traces.now()
	var struggle := game.parasites.struggle_of(game.survivor)
	check("after 15 seconds I fall", await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 20.0))
	await wait(0.2)
	check("nothing helps any more", game.parasites.wriggles().is_empty() and not game.grip_bar.visible)
	check("I come to in a cocoon", await until(func() -> bool: return game.parasites.around_survivor() != null and game.parasites.wriggles().size() == 2, 40.0))
	check("an hour later (%.2f)" % (game.traces.now() - hour), absf(game.traces.now() - hour - 1.0) < 0.4)
	var key := 0
	took = 0.0
	while game.is_seized() and took < 24.0:
		key += 1
		game.parasites.wriggle(KEY_E if key % 2 else KEY_Q)
		await wait(0.125)
		took += 0.125
	check("and can tear myself out of it once (%.1f s)" % took, took > 2.5 and took < 14.0)
	check("I stand there again", await until(func() -> bool: return game.survivor.is_free() and game.survivor.self_modulate.a == 1.0 and game.survivor.visible, 9.0))


func _me_too_late() -> void:
	game.survivor.place(PLACE)
	var cocoon := game.parasites.wrap_up(game.survivor, null)
	await wait(1.0)
	check("I am in there", game.is_seized() and game.grip_bar.visible)
	check("whoever does nothing dies in there", await until(func() -> bool: return game._dying, Cocoon.LASTS + 4.0))
	await wait(6.0)


func _cocoon() -> void:
	var one := somebody("prey_c", PLACE)
	game.survivor.place(PLACE + 520.0) # behind it, or it may take me instead
	var it := small(PLACE + 140.0)
	it._latch(one)
	await _an_hour(one)
	check("it wraps them up", await until(func() -> bool: return not game.parasites.cocoons.is_empty(), 20.0))
	if game.parasites.cocoons.is_empty():
		return
	var cocoon := game.parasites.cocoons[0]
	check("and pulls them up to the ceiling", await until(func() -> bool: return cocoon.does == Cocoon.Does.HANGS, 12.0))
	await wait(0.5)
	check("there they hang, alive and unseen (%s)" % cocoon._pod.position, one.is_out() and not one.visible and cocoon._pod.position.y < -130.0)
	var hours := cocoon.ripe_at - game.traces.now()
	check("for 6 to 12 hours (%.1f)" % hours, hours > 5.8 and hours < 12.1)
	game.parasites.all[0].be_struck(0.0)
	game.parasites.all[0].be_struck(0.0)
	game.survivor.place(cocoon.x - 24.0)
	await wait(0.3)
	game.inventory.hands[0] = Item.new("kitchen_knife")
	check("I can see to that (%s)" % cocoon.prompt(), cocoon in game._in_reach())
	cocoon.use(game)
	check("and cut it open, which nobody in there outlives", await until(func() -> bool: return game.parasites.cocoons.is_empty(), 12.0) and not one.is_out())


func _hatches() -> void:
	var one := somebody("prey_h", PLACE)
	var other := somebody("prey_o", PLACE + 300.0)
	var first := game.parasites.wrap_up(one, null)
	await wait(0.3)
	game.clock.advance(first.ripe_at - game.traces.now() - 0.1)
	await wait(0.5)
	check("not before its time", first.does == Cocoon.Does.HANGS and one.is_out())
	game.clock.advance(0.12)
	check("then it opens", await until(func() -> bool: return game.parasites.cocoons.is_empty(), 9.0) and not one.is_out())
	for i in 40:
		game.clock.advance(0.01)
		await wait(0.2)
		if game.converts.alive():
			break
	check("and a convert gets up", game.converts.alive().size() == 1)
	if game.converts.alive():
		var it: Convert = game.converts.alive()[0]
		check("as strong as one can be (%d shots, %.2f as fast)" % [it.bears(), it.swift() / Cast.of("convert", "runs")], it.bears() == Convert.MOST_BEARS and it.swift() > Cast.of("convert", "runs"))
	_empty()
	full()
	other = somebody("prey_o", PLACE + 300.0)
	game.parasites.wrap_up(other, null)
	await wait(0.3)
	game.clock.advance(13.0)
	await wait(1.0)
	check("while there are as many converts as there may be, it waits", game.parasites.cocoons.size() == 1 and other.is_out())
	var gone: Convert = game.converts.all.pop_back()
	gone.queue_free()
	check("and when there is room it hatches", await until(func() -> bool: return game.parasites.cocoons.is_empty(), 9.0))


func _hang(called: String, x := PLACE) -> Cocoon:
	var cocoon := game.parasites.wrap_up(somebody(called, x), null)
	cocoon.hangs_at_once()
	return cocoon


## Shots go the way of all shots: out of a gun, through the hall.
func _blows_up() -> void:
	for gun: Array in [["p12", 5], ["shotgun", 1]]:
		_empty()
		game.survivor.place(PLACE - 180.0)
		var cocoon := _hang("prey_" + gun[0])
		var one: Folk = cocoon.who
		await wait(0.3)
		var shots := 0
		var swings := 0.0
		while is_instance_valid(cocoon) and cocoon in game.parasites.cocoons and shots < 9:
			shots += 1
			game.bullets.fire(game.survivor, cocoon.place, Vector2(PLACE - 150.0, 230.0), cocoon.box().get_center() + Vector2(0, 14), gun[0], 8 if gun[0] == "shotgun" else 1, 1.0, true)
			for i in 20:
				await get_tree().process_frame
				if is_instance_valid(cocoon):
					swings = maxf(swings, absf(cocoon._swing))
		check("%s: %d shots blow it up (%d)" % [gun[0], gun[1], shots], shots == gun[1])
		check("it swings (%.2f)" % swings, gun[1] == 1 or swings > 0.05)
		check("nobody is left of whoever was in there", not one.is_out() and game.parasites.remains.size() == 1)
		await wait(4.0)


func _guarded() -> void:
	var one := game.converts.make(25)
	var other := game.converts.make(24)
	var cocoon := _hang("prey_g")
	check("one of them is sent there", await until(func() -> bool: return cocoon.guard != null, 4.0))
	check("only one", [one, other].filter(func(it: Convert) -> bool: return it.own.guards == cocoon).size() == 1)
	var guard := cocoon.guard
	if guard == null:
		return
	check("it goes there", await until(func() -> bool: return guard.place == cocoon.place and absf(guard.x - cocoon.x) < 300.0, 60.0))
	var seen := Vector2(INF, -INF)
	for i in 200:
		await wait(0.1)
		seen = Vector2(minf(seen.x, guard.x), maxf(seen.y, guard.x))
	check("and walks up and down (%d to %d), %s" % [seen.x - PLACE, seen.y - PLACE, Behavior.of(game, guard).doing], seen.y - seen.x > 60.0 and guard.place == cocoon.place)
	guard.enter(cocoon.place, PLACE + 420.0)
	game.mimic.state = Mimic.State.SLEEP
	cocoon.be_shot(cocoon.box().get_center(), 1.0, Bullets.GUNS.p12, game.survivor)
	await wait(0.1)
	check("it runs there when somebody hurts it (%s)" % Behavior.of(game, guard).doing, guard.does in [Convert.Does.FOLLOWS, Convert.Does.OPENS_UP, Convert.Does.HUNTS])
	check("the other one comes as well", (other if guard == one else one).does == Convert.Does.FOLLOWS)
	check("and the Mimic wakes up and comes (%s)" % Mimic.State.keys()[game.mimic.state], game.mimic.state == Mimic.State.GO)
	cocoon.blows_up(1.0, game.survivor, true)
	await wait(0.2)
	check("afterwards it is free again", guard.own.guards == null)


func _learns() -> void:
	game.factions.set_process(true)
	game.level.set_power(true)
	for node in game.level.get_children():
		if node is LightSwitch:
			node.turn(true)
	var cocoon := _hang("prey_l")
	var one := somebody("armed_c", PLACE - 200.0, {gun = "p12", rounds = 60, brave = 1.0, aim = 1.0})
	one.facing = 1.0
	check("whoever has a gun shoots at it", await until(func() -> bool: return not is_instance_valid(cocoon) or cocoon.hurt > 0.0, 25.0))
	check("nobody has learned anything so far", not one.mind.knows_that("cocoons"))
	check("when it comes after that they know", await until(func() -> bool:
		one.mind.senses.be_told(Mind.IT, one.place, one.x + 80.0, 1.0)
		one.mind.senses.knows[Mind.IT].has_it = true
		return one.mind.knows_that("cocoons"), 4.0))
	_empty()
	one = somebody("armed_d", PLACE - 200.0, {gun = "p12", rounds = 60, brave = 1.0, aim = 1.0})
	one.mind.learn("cocoons", 1.0)
	one.facing = 1.0
	cocoon = _hang("prey_n")
	await wait(9.0)
	check("whoever knows that leaves the next one alone", cocoon.hurt == 0.0)


func _webs_slow() -> void:
	var webs := game.parasites.webs
	check("one can be spun", webs.spin(Mimic.HALLWAY, PLACE))
	check("not two in one spot", not webs.spin(Mimic.HALLWAY, PLACE + 50.0))
	webs.spin(Mimic.HALLWAY, PLACE + 600.0)
	webs.spin(Mimic.HALLWAY, PLACE + 1200.0)
	check("and never more than 3 on a floor", not webs.spin("res://scenes/hall_25_south.tscn", 700.0) and webs.all.size() <= 3)
	webs.all[0].whole = 1.0
	await wait(0.2)
	var one := somebody("walker", PLACE - 100.0)
	alife.are_still = true
	var took := []
	for from: float in [PLACE - 40.0, PLACE + 100.0]:
		one.x = from
		var for_it := 0
		while not one.walk_to(from + 78.0, Person.WALKS, 1.0 / 60.0) and for_it < 1000:
			for_it += 1
		took.append(for_it)
	check("it takes about twice as long through one (%s)" % [took], took[0] > took[1] * 1.9 and took[0] < took[1] * 3.0)
	alife.are_still = false
	alife.remove(one)
	var it := small(PLACE + 500.0)
	it.senses.forget()
	game.survivor.place(PLACE)
	webs._shakes(game.survivor, 0.1)
	check("whoever shakes it is felt", it.senses.knows.has("player"))
	it.be_struck(0.0)
	it.be_struck(0.0)
	var node: DarkWeb = webs.all[0].node
	check("I can tear it down (%s)" % node.prompt(), node in game._in_reach())
	node.use(game)
	check("and it is gone", await until(func() -> bool: return webs.all.size() < 3, 9.0))


func _saves() -> void:
	full()
	var one := somebody("prey_s", PLACE)
	game.parasites.wrap_up(one, null)
	var it := small(PLACE + 300.0)
	it.be_struck(0.0)
	it.be_struck(0.0)
	small(PLACE - 200.0)
	game.parasites.webs.spin(Mimic.HALLWAY, PLACE + 200.0)
	await wait(1.0)
	var kept: Dictionary = str_to_var(var_to_str(game.parasites.to_save()))
	game.parasites.from_save(kept)
	await wait(0.5)
	check("all of it is there again", game.parasites.alive().size() == 1 and game.parasites.all.size() == 2 and game.parasites.cocoons.size() == 1 and game.parasites.webs.all.size() >= 1 and game.parasites.due.size() == 2)
	check("and is the same", str_to_var(var_to_str(game.parasites.to_save())).cocoons == kept.cocoons)


## Somebody with a gun fights it, somebody without runs.
func _police() -> void:
	game.factions.set_process(true)
	var one := somebody("armed", PLACE, {gun = "p12", rounds = 60})
	one.mind.brave = 1.0
	one.facing = 1.0
	var it := small(PLACE + 240.0)
	it.start(Parasite.Does.WAITS)
	it._stuck = 3.0
	it.facing = -1.0
	var shot := game.bullets.fired
	check("whoever has a gun fires at it", await until(func() -> bool: return game.bullets.fired > shot, 10.0))
	await until(func() -> bool: return not it.is_out() or it.holds != null, 15.0)
	print("it ended as ", Parasite.Does.keys()[it.does], " with hits: ", it.hits)
	_empty()
	var other := somebody("unarmed", PLACE)
	other.facing = 1.0
	it = small(PLACE + 240.0)
	it.start(Parasite.Does.WAITS)
	it._stuck = 3.0
	it.facing = -1.0
	check("whoever has none runs", await until(func() -> bool: return alife.band_of(other) != null and alife.band_of(other).wants == Band.Wants.FLEE, 6.0))


## The sounds are the designer's to add. Until then whoever plays hears nothing, but reads it, and everybody else hears it as before.
func _sounds() -> void:
	const NAMES := ["parasite_legs", "parasite_click", "parasite_slips", "parasite_winds", "parasite_leaps", "parasite_lands", "parasite_holds", "parasite_twitch",
		"parasite_hurt", "parasite_static", "cocoon_wraps", "cocoon_rises", "cocoon_twitches", "cocoon_shakes", "cocoon_bursts", "cocoon_is_hit"]
	check("each has a line", NAMES.all(func(what: String) -> bool: return not HeardSounds.kind_of(what).is_empty()))
	var there := NAMES.filter(func(what: String) -> bool: return game.sounds.has_sound(what))
	print("     with a file: ", there)
	var it := small(PLACE + 200.0)
	for voice: AudioStreamPlayer in game.sounds._voices:
		voice.stop()
	game.heard.all.clear()
	it._to_step = 0.0
	it._patter(1.0)
	game.sounds.play_from(it.place, "parasite_click", game, it.x, 1.0)
	var playing := game.sounds._voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.playing).map(func(voice: AudioStreamPlayer) -> String: return voice.stream.resource_path.get_file())
	check("nothing plays without a file, and it plays with one: %s" % [playing], playing.any(func(file: String) -> bool: return file.begins_with("parasite_click")) == ("parasite_click" in there) and (there or playing.is_empty()))
	check("it can be read: %s" % [game.heard.all.map(func(one: HeardSounds.Sound) -> String: return one.words)], game.heard.all.any(func(one: HeardSounds.Sound) -> bool: return one.words == "Clicking"))
	var one := somebody("listens", PLACE + 120.0)
	one.facing = -1.0
	await wait(0.2)
	one.mind.senses.knows.clear()
	alife.noise(it.place, it.x, 0.5, it, false, "noise")
	it._to_step = 0.0
	it._patter(1.0)
	await wait(0.2)
	check("others hear it: %s" % [one.mind.senses.knows.keys()], not one.mind.senses.knows.is_empty())


# --- films ---------------------------------------------------------------------------------------------------------------

func _stage(lit := true) -> void:
	game.status.visible = false
	game.survivor.place(PLACE)
	game.survivor.facing = 1.0
	game.level.set_power(lit)
	for node in game.level.get_children():
		if node is LightSwitch:
			node.turn(lit)
	game.flashlight.on = true
	game.mimic.settle()
	alife.are_still = true
	_look_there(960.0)
	await wait(1.0)


var _looks_at := Vector2.ZERO


func _look_there(x: float, y := 420.0) -> void:
	_looks_at = Vector2(x, y)
	game._mouse = _looks_at
	if not get_tree().process_frame.is_connected(_keep_looking):
		get_tree().process_frame.connect(_keep_looking)


func _keep_looking() -> void:
	if _looks_at.y != 420.0: # room coordinates, the keys are off here
		game.aim = _looks_at


## It comes, leaps, holds on, falls off, and runs.
func _film_leap() -> void:
	await _stage()
	var one := somebody("prey", PLACE + 170.0, {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
	one.facing = 1.0
	var it := small(PLACE + 400.0)
	it.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	await wait(11.0)


## The whole of it: 15 seconds of fighting, the fall, and how it lies there. "mask" with a mask on, "crush" and "stab" for the ends.
func _film_struggle() -> void:
	await _stage()
	var args := OS.get_cmdline_user_args()
	var how: String = args[2] if args.size() > 2 else ""
	seed(4)
	var wears := {top = "hoodie", trousers = "jeans", shoes = "sneakers"}
	if how == "mask":
		wears = {top = "tee_red", trousers = "cargo", shoes = "boots", face = "gas_mask"}
	var one := somebody("prey", PLACE + 170.0, {wears = wears, woman = how == "stab"})
	one.facing = 1.0
	var it := small(PLACE + 300.0)
	if how in ["crush", "stab"]:
		it._latch(one)
		game.parasites.struggle_of(one)._for = 12.0
		game.inventory.hands[0] = Item.new("kitchen_knife")
	else:
		it._goal = [it.place, PLACE + 330.0]
		it.senses.be_told(one.id_of(), one.place, one.x, 1.0)
		await until(func() -> bool: return it.holds == one, 9.0)
	var struggle := game.parasites.struggle_of(one)
	_look_there(PLACE + 200.0, 225.0)
	await until(func() -> bool: return struggle.is_low() and struggle.phase == HeadStruggle.Phase.LIES, 20.0)
	_look_there(PLACE + 185.0, 335.0)
	if how == "mask":
		await wait(9.0)
		return
	await wait(2.0)
	if how == "crush":
		game.bullets.fire(game.survivor, one.place, Vector2(PLACE, 230.0), game.bullets.body_of(one).get_center(), "p12", 1, 1.0, true)
	elif how == "stab":
		game.survivor.place(one.x - 40.0)
		struggle.use(game)
	else:
		await wait(1.5)
		game.clock.advance(1.0) # that hour is over
	await wait(6.0)


## The whole way: it leaps, they fight and fall, an hour later it wraps them up, and much later a convert comes out.
func _film_kill() -> void:
	await _stage()
	seed(4)
	var who := Residents.called("Edwin Falk") # a convert only keeps the face of somebody who lives here
	var one := somebody(Civilians.ID + Convert.key_for(who), PLACE + 170.0, {name = who.name, wears = Residents.wears_of(who)})
	one.facing = 1.0
	var it := small(PLACE + 300.0)
	it._goal = [it.place, PLACE + 330.0]
	it.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	await until(func() -> bool: return it.holds == one, 9.0)
	var struggle := game.parasites.struggle_of(one)
	struggle._for = 8.0 # the whole fight is in the other film
	_look_there(PLACE + 200.0, 225.0)
	await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 20.0)
	_look_there(PLACE + 185.0, 335.0)
	await wait(2.0)
	game.clock.advance(1.0)
	await wait(4.6)
	_look_there(PLACE + 170.0, 200.0)
	await until(func() -> bool: return game.parasites.cocoons and game.parasites.cocoons[0].does == Cocoon.Does.HANGS, 14.0)
	await wait(2.0)
	it.enter(Building.place("duct_25"), 300.0) # it has gone on long ago
	it.rests_until = INF
	print("hatches at ", Engine.get_process_frames())
	game.clock.advance(12.1)
	await wait(4.0)
	_look_there(PLACE + 185.0, 320.0)
	await wait(1.5)
	game.clock.advance(0.05) # the clock stands still in here
	await wait(1.5)
	_look_there(PLACE + 200.0, 250.0)
	await wait(9.0)


## Somebody lies there with one on the head, in the light. `woman` for the scrubs.
func _victim(woman := false) -> HeadStruggle:
	seed(4)
	var one := somebody("prey", PLACE + 170.0, {woman = woman, wears = {top = "scrubs", trousers = "scrub_trousers", shoes = "sneakers"} if woman else {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
	one.facing = 1.0
	small(PLACE + 300.0)._latch(one)
	var it := game.parasites.struggle_of(one)
	it._for = 14.4
	_look_there(PLACE + 185.0, 320.0)
	await until(func() -> bool: return it.phase == HeadStruggle.Phase.LIES, 9.0)
	await wait(1.0)
	return it


## Somebody pulls at it, sees that nothing helps, and takes the knife. "stands": while they still fight.
func _film_pull() -> void:
	await _stage()
	game.survivor.place(PLACE - 40.0)
	var args := OS.get_cmdline_user_args()
	var it: HeadStruggle
	if args.size() > 2 and args[2] == "stands":
		var one := somebody("prey", PLACE + 170.0, {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
		small(PLACE + 300.0)._latch(one)
		it = game.parasites.struggle_of(one)
		_look_there(PLACE + 200.0, 225.0)
		await wait(3.0)
	else:
		it = await _victim(true)
	var other := somebody("helper", it.spot_for(PLACE + 330.0), {wears = {top = "shirt", trousers = "slacks", shoes = "boots"}})
	other.facing = -1.0
	await wait(0.6)
	var help := HeadHelp.begin(game, game.parasites, it, other, false)
	await until(func() -> bool: return help._for > HeadHelp.PULL * HeadHelp.PULLS - 0.1, 9.0)
	if args.size() > 2 and args[2] == "stands":
		await wait(4.0)
		return
	help.phase = HeadHelp.Phase.RISES
	await wait(2.0)
	HeadHelp.begin(game, game.parasites, it, other, true)
	await wait(6.0)


## The same by my own hand.
func _film_me_pull() -> void:
	await _stage()
	game.survivor.place(PLACE + 20.0)
	var it := await _victim()
	game.inventory.hands[0] = Item.new("kitchen_knife")
	await wait(0.5)
	it.second_use(game)
	await wait(1.5)
	await until(func() -> bool: return game.survivor.is_free(), 9.0)
	await wait(1.2)
	it.use(game)
	await wait(5.0)


## Two cocoons: five shots of a pistol for the first one, one shell for the other. "guard": a convert keeps watch.
func _film_blow() -> void:
	await _stage()
	seed(4)
	var args := OS.get_cmdline_user_args()
	var guard: Convert
	var cocoon := _hang("prey", PLACE + 190.0)
	if args.size() > 2 and args[2] == "guard":
		guard = game.converts.make(25)
		guard.enter(cocoon.place, PLACE + 330.0)
		cocoon.guard = guard
	else:
		full()
	_look_there(PLACE + 190.0, 200.0)
	await wait(9.0 if guard else 1.5)
	for i in (1 if guard else 5):
		if not is_instance_valid(cocoon) or not cocoon.can_be_hit():
			break
		game.bullets.fire(game.survivor, cocoon.place, Vector2(PLACE + 30.0, 232.0), cocoon.box().get_center() + Vector2(0, [20, -10, 30, 5, 10][i]), "p12", 1, 1.0, true)
		await wait(0.9)
	if guard:
		await wait(8.0)
		return
	_look_there(PLACE + 190.0, 280.0)
	await wait(5.0)
	_hang("other", PLACE + 190.0)
	game.parasites.remains[0].queue_free()
	game.parasites.remains.clear()
	_look_there(PLACE + 190.0, 200.0)
	await wait(1.5)
	cocoon = game.parasites.cocoons[0]
	game.bullets.fire(game.survivor, cocoon.place, Vector2(PLACE + 30.0, 232.0), cocoon.box().get_center(), "shotgun", 8, 1.0, true)
	await wait(1.0)
	_look_there(PLACE + 190.0, 280.0)
	await wait(5.0)


func _film_wrap() -> void:
	full()
	await _stage()
	var one := somebody("prey", PLACE + 170.0, {woman = true, wears = {top = "scrubs", trousers = "scrub_trousers", shoes = "sneakers"}})
	one.facing = 1.0
	var it := small(PLACE + 330.0)
	it._latch(one)
	var struggle := game.parasites.struggle_of(one)
	struggle._for = 14.0
	_look_there(PLACE + 130.0, 320.0)
	await until(func() -> bool: return struggle.phase == HeadStruggle.Phase.LIES, 9.0)
	await wait(1.0)
	game.clock.advance(1.0)
	await wait(4.6)
	_look_there(PLACE + 150.0, 200.0)
	await wait(12.0)


## The end of it: there is room for one more convert, and it hatches.
func _film_hatch() -> void:
	full()
	await _stage()
	var one := somebody("prey", PLACE + 170.0, {woman = true, wears = {top = "scrubs", trousers = "scrub_trousers", shoes = "sneakers"}})
	game.parasites.wrap_up(one, null)
	var cocoon := game.parasites.cocoons[0]
	cocoon.hangs_at_once()
	_look_there(PLACE + 150.0, 220.0)
	await wait(4.0)
	game.clock.advance(13.0)
	await wait(0.5)
	for one_of_them in game.converts.all: # now there is room
		one_of_them.queue_free()
	game.converts.all.clear()
	await wait(9.0)


## It gets me: I fight, fall, wake up in a cocoon, and tear myself out of it.
func _film_down() -> void:
	await _stage()
	var it := small(PLACE + 260.0)
	it._latch(game.survivor)
	game.parasites.struggle_of(game.survivor)._for = 8.0
	await until(func() -> bool: return game.parasites.around_survivor() != null and game.parasites.wriggles().size() == 2, 40.0)
	await wait(1.5)
	var key := 0
	while game.is_seized():
		key += 1
		game.parasites.wriggle(KEY_E if key % 2 else KEY_Q)
		await wait(0.13)
	await wait(5.0)


func _film_shot() -> void:
	await _stage()
	game.survivor.place(PLACE + 280.0)
	game.survivor.crouch_at_once()
	_look_there(PLACE + 460.0, 285.0) # the light on the floor
	var args := OS.get_cmdline_user_args()
	seed(int(args[2]) if args.size() > 2 else 1)
	alife.are_still = false
	var one := somebody("armed", PLACE + 235.0, {gun = "p12", rounds = 60, brave = 1.0, aim = 1.0, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}})
	one.facing = 1.0
	var it := small(PLACE + 460.0)
	it.start(Parasite.Does.WAITS)
	it._stuck = 1.2
	await until(func() -> bool: return not it.is_out() or it.holds != null, 9.0)
	print("ended ", Parasite.Does.keys()[it.does], " hits ", it.hits, " frame ", Engine.get_process_frames(), " x ", it.x)
	if it.holds: # it was quicker
		_look_there(PLACE + 280.0, 235.0)
		await until(func() -> bool: return game.parasites.struggles.is_empty() or game.parasites.struggles[0].phase == HeadStruggle.Phase.LIES, 20.0)
		_look_there(PLACE + 280.0, 335.0)
	await wait(3.0)


## I walk through a web.
func _film_web() -> void:
	await _stage()
	game.parasites.webs.spin(Mimic.HALLWAY, PLACE + 230.0)
	game.parasites.webs.all[0].whole = 1.0
	await wait(2.0)
	game.survivor.direction = 1.0
	await until(func() -> bool: return game.survivor.world_x > PLACE + 330.0, 11.0)
	game.survivor.direction = 0.0
	await wait(3.0)


func _film_me() -> void:
	await _stage()
	game.inventory.hands[0] = Item.new("kitchen_knife")
	var it := small(PLACE + 260.0)
	it.senses.be_told("player", it.place, PLACE, 1.0)
	await until(func() -> bool: return it.holds == game.survivor, 14.0)
	await wait(2.0)
	var key := 0
	while it.holds:
		key += 1
		game.parasites.wriggle(KEY_E if key % 2 else KEY_Q)
		await wait(0.13)
	await wait(1.5)
	it.be_shot(PLACE, game.survivor, 7)
	await wait(4.0)


## A game with everybody in it and four of these from the start: who is wrapped up, and whether anything breaks.
func _game() -> void:
	Careers.next = {chosen = Careers.ORDER[0], woman = false, look = {}, seed = 1234}
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	alife = game.alife
	game.keys_work = false
	seed(4)
	await wait(0.5)
	game.converts.begin()
	game.mimic.settle()
	for i in 4:
		game.parasites.make()
	Engine.time_scale = 4.0
	for i in 12:
		await wait(12.0)
		game.clock.advance(1.0) # so that somebody turns
		game.parasites.pass_hours(1.0)
		var them := game.parasites
		print("--- %.1f h: %d residents, %d of these (%s), %d struggles, %d cocoons, %d webs, %d converts" % [game.traces.now(), alife.alive().size(), them.alive().size(), ", ".join(them.alive().map(func(one: Parasite) -> String: return "%s %s" % [Building.short(one.place), Parasite.Does.keys()[one.does]])), them.struggles.size(), them.cocoons.size(), them.webs.all.size(), game.converts.alive().size()])


func _styles(folder: String) -> void:
	alife.are_still = true
	game.status.visible = false
	var one := somebody("prey", PLACE + 196.0, {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
	one.facing = -1.0
	game.survivor.place(PLACE)
	for node in game.level.get_children():
		if node is LightSwitch:
			node.turn(true)
	one.x = PLACE + 168.0
	for style: String in WebArt.STYLES:
		DarkWeb.look = style
		for lit: bool in [true, false]:
			game.level.set_power(lit)
			var web := DarkWeb.new(873, Stash.FLOOR - game.level.ceiling)
			web.position = Vector2(PLACE + 170.0, Stash.FLOOR)
			game.level.add_child(web)
			var round_one := DarkWeb.new(12, 0.0, "round")
			round_one.position = Vector2(PLACE - 60.0, 130.0)
			game.level.add_child(round_one)
			web.caught_at = one.x - web.position.x
			web.take_picture(true)
			round_one.take_picture(true)
			for i in 40:
				web.live(0.05)
				round_one.live(0.05)
			RenderingServer.render_loop_enabled = false
			for i in 50:
				game._mouse = Vector2(1000, 400)
				RenderingServer.render_loop_enabled = i > 44
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/style_%s_%s.png" % [folder, style, "lamp" if lit else "dark"])
			web.queue_free()
			round_one.queue_free()


## It is there from the first minute, where the Mimic starts.
func _first() -> void:
	var them := game.parasites
	them.begin()
	check("one is there at once, none is still to come", them.alive().size() == 1 and them.due.is_empty())
	var it: Parasite = them.alive()[0]
	check("in the home of the Mimic (%s)" % Building.short(it.place), it.place == game.mimic.nest)
	check("and out of there soon", await until(func() -> bool: return it.place != game.mimic.nest, 60.0))


## The screen for watching people has it too, with every page.
func _watched() -> void:
	var folder := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	var one := somebody("Walter Test", PLACE)
	var other := somebody("Anna Test", PLACE + 420.0)
	game.parasites.wrap_up(other, null)
	var it := small(PLACE + 200.0)
	game.survivor.place(PLACE - 420.0)
	var s := game.spectator
	var all := Behavior.everybody(game)
	check("it is in the list, after everybody else", all[-1] == it)
	check("and can be watched", s.follow(it) and s.watched() == it and game.watching_someone())
	await wait(0.4)
	check("by its own name: %s" % s._card.about(game, it).name, s._card.about(game, it).name == it.title())
	var empty := []
	for dock: WatchDock in [s.left, s.right]:
		for tab: Array in dock.tabs:
			dock.turn_to(tab[0])
			await wait(0.1)
			if dock._blocks.is_empty():
				empty.append(tab[0])
	check("every page has something on it %s" % [empty], empty.is_empty())
	s.left.turn_to("Now")
	s.right.turn_to("Ties")
	it.enter(one.place, one.x + 150.0)
	it.start(Parasite.Does.ROAMS)
	it.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	check("still watched when it has somebody", await until(func() -> bool: return it.holds == one, 15.0) and s.watched() == it)
	await wait(1.0)
	print("says: ", Behavior.of(game, it).doing, " / ", Behavior.of(game, it).why)
	if folder:
		await picture_of("%s/watched.png" % folder)
		s.left.turn_to("Memory")
		s.right.turn_to("Events")
		await wait(0.6)
		await picture_of("%s/memory.png" % folder)
	game.parasites.from_save({})
	await wait(0.2)
	var next := small(PLACE + 300.0)
	var last := small(PLACE - 200.0)
	next.rests_until = INF
	last.rests_until = INF
	s.follow(last)
	await wait(0.2)
	next._die(null, 1.0)
	await wait(0.2)
	check("when another one dies it stays with the same", s.watched() == last and s._where() == last.place)
	last.enter(Building.place("duct_24_north") if ResourceLoader.exists(Building.place("duct_24_north")) else Building.place("hall_24_north"), 300.0)
	await wait(0.3)
	check("into another place too", s.is_on() and game.shown_place() == last.place)
	last._die(null, 1.0)
	await wait(0.2)
	check("and it ends when it is dead", not s.is_on())


func picture_of(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
