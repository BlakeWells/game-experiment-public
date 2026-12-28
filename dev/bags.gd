extends "res://dev/civilians.gd"
## Development only: the dead in bags, see Undertaking: the survivor at it with the keys, dragging, gas, the monster at a bag, and
## residents, officers and soldiers who see to a body. After `--`: a part to run only that. FOLDER=<path> and "pictures" for pictures.

const PARTS_OF_BAGS := ["me", "drags", "gas", "monster", "saves", "neighbour", "together", "refuses", "unseen", "police", "camp"]


func _checks() -> Array:
	return PARTS_OF_BAGS + (["pictures"] if OS.has_environment("FOLDER") else [])


func _dead(place: String, x: float, id := "") -> Carrion.Remains:
	var one := put(id if id else "dead_%d" % randi(), "survivors", place, x, {does = "settles", wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}, pack = ["beans", "cloth"]}) as Folk
	var called := "folk:" + str(one.data.id)
	alife.lose(one, null)
	var lies := game.carrion.called(called)
	game.carrion.put(lies, Building.place(place), x)
	return lies


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func _until(what: Callable, seconds: float) -> bool:
	while seconds > 0.0 and not what.call():
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return seconds > 0.0


func _go_to(place: String, x: float) -> void:
	game.resume(Building.place(place), x)
	await wait(0.4)
	game.survivor.place(x)
	game.survivor.space = game.level.space_around(x)
	game.clock.seconds_per_hour = 9.0 # 20 minutes are 3 seconds
	await wait(0.2)


func _me() -> void:
	await _go_to("hall_24_south", 700.0)
	var lies := _dead("hall_24_south", 760.0)
	var body := lies.body
	game.inventory.lose("trash_bag")
	game.inventory.lose("sheet")
	game.actions.choices.clear()
	game.actions._add_uses(body)
	var list: Array = game.actions.choices.map(func(one: Array) -> String: return "%s, %s" % [one[0], one[1]])
	check("a row for it, and what it needs", list.any(func(row: String) -> bool: return "Put it in a bag" in row and "needs a trash bag" in row))
	game.undertaking.begin(body)
	await wait(0.2)
	check("nothing happens without a bag", not game.undertaking.is_wrapping() and body.wrapped == 0.0)
	game.inventory.pockets[0] = Item.new("trash_bag:2")
	game.undertaking.begin(body)
	check("it begins", game.undertaking.is_wrapping())
	await _until(func() -> bool: return body.wrapped > 0.3, 6.0)
	check("a third is done, on the knees with moving arms", body.wrapped > 0.3 and game.survivor.works_on() == "bags" and game.survivor._worker.visible)
	check("one bag is used up", game.inventory.pockets[0] != null and game.inventory.pockets[0].count == 1)
	await _key(KEY_A, true)
	await wait(0.3)
	await _key(KEY_A, false)
	await wait(0.6)
	var had := body.wrapped
	check("walking off stops it, and what is done stays done (%.2f)" % had, not game.undertaking.is_wrapping() and had > 0.3 and body.bagged == "" and game.survivor.is_free())
	game.undertaking.begin(body)
	game.clock.seconds_per_hour = 30.0
	var began := game.clock.day * 24.0 + game.clock.hour
	game.clock.running = true
	check("it goes on from there and gets done", await _until(func() -> bool: return body.bagged != "", 20.0) and body.bagged == "plastic")
	game.clock.running = false
	var took := (game.clock.day * 24.0 + game.clock.hour - began) * 60.0
	check("the rest took %.0f of %.0f minutes, and no second bag" % [took, (1.0 - had) * 20.0], absf(took - (1.0 - had) * 20.0) < 6.0 and game.inventory.pockets[0].count == 1)
	check("the body is no longer seen, only the bag", not lies.picture.visible)
	await _until(game.survivor.is_free, 2.0)
	await wait(0.3)
	check("first line %s, second %s" % [body.prompt(), body.second_prompt()], body.prompt() == "Drag it along" and body.second_prompt() == "Open the bag")
	body.second_use(game)
	var opened := await _until(func() -> bool: return game.bag_screen.visible, 6.0)
	check("the pockets open", opened and body.items.any(func(item: Item) -> bool: return item != null and item.id == "beans"))
	game.bag_screen.close()
	check("and the bag is still shut", body.bagged == "plastic")


func _drags() -> void:
	await _go_to("hall_24_south", 760.0)
	var lies := _dead("hall_24_south", 800.0)
	lies.body.wrap(1.0, "plastic")
	game.inventory.hands.fill(null)
	await wait(0.3)
	await _key(KEY_E, true)
	await _key(KEY_E, false)
	await wait(0.3)
	check("E takes hold of it", game.undertaking.tows == lies and game.hauling.is_hauling())
	await _key(KEY_A, true)
	var from := game.survivor.world_x
	var seen := [0, 0]
	for i in 100:
		await get_tree().process_frame
		seen[int(game.survivor._tow_arms.visible)] += 1
	await _key(KEY_A, false)
	check("it comes along (%d to %d, bag at %d), and both hands are on it (%s)" % [from, game.survivor.world_x, lies.x, seen], game.survivor.world_x < from - 30.0 and absf(lies.x - game.survivor.world_x) < Undertaking.APART + 2.0 and seen[1] > 40)
	game.travel(Building.place("stairs_low"), "ToHallway")
	await wait(1.5)
	check("through a door with it", game.level.scene_file_path == Building.place("stairs_low") and lies.place == Building.place("stairs_low") and lies.body.get_parent() == game.level)
	game._right_click()
	check("a right click lets go", game.undertaking.tows == null and not game.inventory.hands_full and not game.hauling.is_hauling())
	await wait(0.2)
	check("and the arms are normal again", not game.survivor._tow_arms.visible)


func _gas() -> void:
	var gas := game.toxic_air.gas
	var hall := Building.place("hall_24_south")
	game.clock.seconds_per_hour = 180.0
	for one in game.carrion.all():
		one.body.left = 0.0
	var lies := _dead("hall_24_south", 700.0)
	var hours := func(many: float) -> void:
		for i in int(many * 2.0):
			game.clock.advance(0.5)
			gas.run(game.traces.now())
	hours.call(30.0)
	check("after a day it gives off gas (level %d)" % gas.level_in(hall), gas.level_in(hall) == 1)
	lies.body.wrap(1.0, "plastic")
	hours.call(8.0)
	check("in a bag it stops, and the air clears", gas.level_in(hall) == 0)
	hours.call(48.0)
	check("and stays clean", gas.level_in(hall) == 0)
	lies.body.tear()
	hours.call(4.0)
	check("torn open it begins again", gas.level_in(hall) == 1 and lies.picture.visible and lies.body.torn == "plastic")


func _monster() -> void:
	var hall := Building.place("hall_24_south")
	for one in game.carrion.all():
		one.body.left = 0.0
	var lies := _dead("hall_24_south", 700.0)
	lies.body.wrap(1.0, "sheet")
	check("it is still food, and no longer smells fresh", lies.is_food() and not lies.is_fresh())
	it_at("hall_24_south", 660.0)
	mimic._knows_food(lies)
	mimic.hunger.level = 1.0
	game.clock.hour = 20.0
	mimic._meal_rests = 0.0
	mimic._settle_down()
	check("it tears it open", lies.body.bagged == "" and lies.body.torn == "sheet")
	mimic.state = Mimic.State.FEED
	for i in 200:
		mimic._feed(0.1)
		if mimic.state != Mimic.State.FEED:
			break
	check("and eats (%.2f left)" % lies.body.left, lies.body.left < 1.0)
	var other := _dead("hall_24_south", 900.0)
	other.body.wrap(1.0, "plastic")
	check("what is in a bag does not turn before it is torn open", not other.body.changes)
	game.converts.turning.begins_to_change(other)
	check("then it does", other.body.changes and other.body.bagged == "" and not other.body.can_be_bagged())
	game.converts.turning.stop(other.id)


func _saves() -> void:
	var lies := _dead("hall_24_south", 700.0, "kept")
	lies.body.wrap(1.0, "army")
	var half := _dead("hall_24_south", 900.0, "half")
	half.body.wrap(0.4, "sheet")
	var kept: Dictionary = bytes_to_var(var_to_bytes(game.carrion.to_save()))
	lies.body.tear()
	half.body.wrap(1.0, "sheet")
	game.carrion.from_save(kept)
	check("a save keeps the bag, and how far somebody got", lies.body.bagged == "army" and not lies.picture.visible and half.body.bagged == "" and is_equal_approx(half.body.wrapped, 0.4) and half.picture.visible)


## What a resident does with a body on their floor, from the job to the landing.
func _neighbour() -> void:
	game.clock.seconds_per_hour = 180.0
	var one := one_who("settles", HALL, 760.0)
	var lies := _dead(HALL, 600.0, "gone")
	Undertaking.forget(one, lies.id)
	one.mind.found.clear()
	check("nobody sees to a body they don't know of", Deeds.of("bag_body").plan(one.living(), one).is_empty())
	Undertaking.knows_it_lies(one, lies)
	var worth: float = Deeds.of("bag_body").plan(one.living(), one).get("worth", 0.0)
	one.mind.keep_out.gas[lies.place] = [1, game.traces.now()]
	var smells: float = Deeds.of("bag_body").plan(one.living(), one).get("worth", 0.0)
	check("they do once they do, and sooner when it smells (%.2f, %.2f)" % [worth, smells], worth > 0.0 and smells > worth)
	var before := game.traces.now()
	var ok := do(one, "bag_body", 30.0)
	check("it is not done in 30 seconds, and they kneel there", not ok and lies.body.wrapped > 0.1 and one.pose == "bags")
	var pulled := [false, 0.0]
	live(200.0, func() -> bool:
		if lies.body.bagged and pulled[1] == 0.0:
			pulled[1] = game.traces.now() - before
		pulled[0] = pulled[0] or one.tows == lies and one.does == Soldier.Does.WALKS
		return one.living().job.get("deed", "") != "bag_body")
	check("shut after %.0f minutes, on the way included" % (pulled[1] * 60.0), pulled[1] > 0.32 and pulled[1] < 0.5)
	check("and dragged to the landing (%s, %d)" % [lies.place.get_file(), lies.x], pulled[0] and Undertaking.is_away(lies.place) and one.tows == null)
	check("there is nothing more to do about it", Deeds.of("bag_body").plan(one.living(), one).is_empty())


func _together() -> void:
	game.clock.seconds_per_hour = 180.0
	var one := one_who("settles", HALL, 700.0)
	var other := one_who("settles", HALL, 760.0)
	var band := alife.band_of(one)
	var was := alife.band_of(other)
	if was != band:
		was.members.erase(other)
		band.members.append(other)
	var lies := _dead(HALL, 640.0, "gone")
	Undertaking.knows_it_lies(one, lies)
	var before := game.traces.now()
	var life := one.living()
	life.job = Deeds.of("bag_body").plan(life, one)
	life.job.deed = "bag_body"
	band.want(Band.Wants.DO, [life.job.place, life.job.x])
	var both := [false]
	live(100.0, func() -> bool:
		both[0] = both[0] or one.pose == "bags" and other.pose == "bags"
		return lies.body.bagged != "")
	var took := (game.traces.now() - before) * 60.0
	check("two of them are faster (%.0f minutes)" % took, both[0] and took < 18.0)


func _refuses() -> void:
	var one := one_who("settles", HALL, 700.0, {careful = 0.9})
	var lies := _dead(HALL, 640.0, "gone")
	Undertaking.knows_it_lies(one, lies)
	check("a squeamish one leaves it", Deeds.of("bag_body").plan(one.living(), one).is_empty())
	one.mind.keep_out.gas[lies.place] = [1, game.traces.now()]
	check("until it smells", not Deeds.of("bag_body").plan(one.living(), one).is_empty())
	lies.body.changes = true
	one.data.careful = 0.2
	do(one, "bag_body", 20.0)
	check("nobody puts a body in a bag that moves", lies.body.bagged == "" and lies.body.wrapped == 0.0)


func _unseen() -> void:
	var one := one_who("settles", HALL, 700.0)
	var lies := _dead(HALL, 640.0, "gone")
	Undertaking.knows_it_lies(one, lies)
	var deed := Deeds.of("bag_body")
	var job := deed.plan(one.living(), one)
	deed.at_once(one.living(), one, job)
	check("the same while nobody looks", lies.body.bagged != "" and Undertaking.is_away(lies.place))


func _police() -> void:
	game.clock.seconds_per_hour = 180.0
	for about: Dictionary in Police.roster():
		alife.add(about)
	var one := alife.person("nypd_kowalski") as Officer
	var hall := "hall_20_north"
	for who: Folk in alife.people:
		if who is Officer:
			alife._comes(who)
			who.start(Soldier.Does.STANDS)
			who.needs.levels.food = 0.9
			who.needs.levels.water = 0.9
	one.enter(Building.place(hall), 700.0)
	var lies := _dead(hall, 640.0, "gone")
	Undertaking.knows_it_lies(one, lies)
	var life := one.living()
	var job := Deeds.of("bag_body").plan(life, one)
	check("an officer sees to it on his floor, alone too", not job.is_empty() and life.can_go(one, job, Deeds.of("bag_body")))
	if job.is_empty():
		return
	for i in 5: # something else may come in between
		if not Undertaking.is_away(lies.place):
			do(one, "bag_body", 200.0)
	check("in a body bag, to the landing (%s %s %s)" % [lies.body.bagged, lies.place.get_file(), lies.body.wrapped], lies.body.bagged == "army" and Undertaking.is_away(lies.place))


func _camp() -> void:
	game.clock.seconds_per_hour = 180.0
	squad._go(Squad.Task.CAMP)
	game.building.army_rope = true
	game.building.camp = true
	var base := squad._base()
	for i in 2:
		squad.men[i].enter(base.place, base.x + i * 40.0)
		squad.men[i].start(Soldier.Does.STANDS)
		squad.men[i].needs.levels.food = 0.95
		squad.men[i].needs.levels.water = 0.95
	var man := squad.men[0]
	var x := clampf(base.x - 300.0, 120.0, 5000.0)
	var lies := _dead(Building.short(base.place), x, "gone")
	Undertaking.knows_it_lies(man, lies)
	var seen := {}
	for i in 5000:
		game.clock.advance(STEP / 180.0)
		squad._have_day(0, STEP)
		man.live(STEP)
		seen[Soldier.Does.keys()[man.does]] = true
		if Undertaking.is_away(lies.place) and man.tows == null:
			break
	check("a soldier at the camp sees to it (%s, %s %.2f, %s)" % [seen.keys(), lies.body.bagged, lies.body.wrapped, lies.place.get_file()], lies.body.bagged == "army" and Undertaking.is_away(lies.place) and seen.has("CARRIES") and seen.has("WORKS"))
	for i in 600:
		squad._have_day(0, STEP)
		man.live(STEP)
	check("and goes back (%s)" % man.place.get_file(), man.place == base.place)


# --- pictures ---------------------------------------------------------------------------------------------------------------

func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("FOLDER").path_join(called + ".png"))


func _pictures() -> void:
	await _go_to("hall_24_south", 700.0)
	game.flashlight.on = true
	game.building.live[24] = true
	game.building.plugs[Building.place("hall_24_south")] = true
	for node in game.level.get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = true
	game._mind_power()
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	var lies := _dead("hall_24_south", 740.0)
	var others := []
	for i in 3:
		others.append(_dead("hall_24_south", [560.0, 900.0, 1050.0][i]))
		others[i].body.wrap(1.0, ["sheet", "army", "plastic"][i])
	others[2].body.tear()
	await wait(0.6)
	await _shot("before")
	game.inventory.pockets[0] = Item.new("trash_bag")
	game.clock.seconds_per_hour = 30.0
	game.undertaking.begin(lies.body)
	await _until(func() -> bool: return lies.body.wrapped > 0.35, 20.0)
	await _shot("at_it")
	await _until(func() -> bool: return lies.body.wrapped > 0.7, 20.0)
	await _shot("at_it_2")
	await _until(func() -> bool: return lies.body.bagged != "" and game.survivor.is_free(), 20.0)
	await wait(0.3)
	await _shot("done")
	await wait(3.0)
	await _shot("done_2")
	game.undertaking.take_hold(lies.body)
	await _key(KEY_D, true)
	await wait(2.6)
	for i in 3:
		await wait(0.22)
		await _shot("drags_%d" % i)
	await _key(KEY_D, false)
	await wait(0.5)
	await _shot("stands")
	game.undertaking.let_go()
	game.clock.seconds_per_hour = 180.0
	for one in game.carrion.all():
		one.body.left = 0.0
		if one.place == game.level.scene_file_path:
			game.carrion.put(one, Building.place("hall_24_north"), 300.0)
	await _go_to("hall_24_south", 1100.0)
	game.clock.seconds_per_hour = 180.0
	var one := one_who("settles", "hall_24_south", 1250.0, {wears = {top = "red_hoodie", trousers = "jeans", shoes = "sneakers"}})
	var man := squad.men[0]
	man.enter(Building.place("hall_24_south"), 940.0)
	man.start(Soldier.Does.WORKS)
	for each: Array in [[one, 1210.0, "plastic"], [man, 900.0, "army"]]:
		var bag := _dead("hall_24_south", each[1])
		bag.body.wrap(0.5, each[2])
		each[0].facing = -1.0
	one.start(Soldier.Does.WORKS)
	one.pose = "bags"
	await _npc_shots("npc_bags", one, man, 0.0)
	for each: Array in [[one, 1210.0], [man, 900.0]]:
		var bag := game.carrion.near(one.place, each[1], 20.0)
		bag.body.wrap(1.0, "")
		each[0].tows = bag
	await _npc_shots("npc_drags", one, man, 60.0)


func _npc_shots(called: String, one: Civilian, man: Soldier, far: float) -> void:
	for i in 150:
		for who: Soldier in [one, man]:
			if far:
				who.walk_to(who.x + 50.0, Undertaking.PACE, 1.0 / 60.0)
				game.undertaking.follow(who)
			who.live(1.0 / 60.0)
			who.show_himself(1.0 / 60.0)
		await get_tree().process_frame
		if i in [100, 125]:
			await _shot("%s_%d" % [called, i])
