extends "res://dev/civilians.gd"
## Development only: spark plugs and generators in the hands of everybody. Broken plugs to find and to repair, the one of the
## officers, residents who start a generator or steal a plug for it, and the Mimic that wrecks one. After `--`: a part to run
## only that, or a folder for pictures.

const PLUGS := ["start", "reach", "lies", "craft", "wreck", "resident", "together", "scrap", "steel", "wrecked_theirs", "thief", "caught", "officers", "angry", "far", "calmed", "beams", "asleep", "old", "look"]


func _checks() -> Array:
	return PLUGS


func _engine_of(number: int) -> Generator:
	return game.building.generator_of(number)


func _room(number: int) -> String:
	return Building.place(Building.GENERATORS[number][0])


func _runs(number: int, plug := "spark_plug") -> Generator:
	var engine := _engine_of(number)
	engine.wrecked = false
	engine.fit(Item.new(plug))
	engine.start_for(game, _room(number))
	return engine


func _stands_still(number: int) -> Generator:
	var engine := _engine_of(number)
	engine.stop()
	engine.take_plug()
	engine.wrecked = false
	return engine


func _empty_pockets() -> void:
	for place: Array in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		place.fill(null)


func _start() -> void:
	check("only floor 25 has power when a game begins", game.building.live.keys().filter(func(number: int) -> bool: return game.building.live[number]) == [25] and _engine_of(25).has_plug)
	var plugs := 0
	for side: String in Building.HALLS[20]:
		plugs += int((game.place_called(Building.place(side)).get_node("JunctionBox") as JunctionBox).plug)
	check("nothing works on floor 20", plugs == 0 and not _engine_of(20).has_plug)


## Where the hum of each is heard, by residents and by the Mimic.
func _reach() -> void:
	var ok := true
	for number: int in Building.GENERATORS:
		_runs(number)
		var found := []
		for ears: float in [1.0, ItsGenerators.EARS]:
			var places := []
			for on: int in Building.HALLS:
				for hall: String in Building.HALLS[on]:
					if Plugs.hum_at(game, number, Building.place(hall), Building.WIDTHS[hall] / 2.0, ears) > 0.0:
						places.append(hall)
			found.append(places)
		print("      %d: %s; the Mimic %s" % [number, found[0], found[1]])
		ok = ok and found[1].any(func(hall: String) -> bool: return hall in Building.HALLS[number])
	check("the Mimic hears each from a hall of its floor", ok)


## How many broken ones there are in a whole building, and how many whole ones.
func _lies() -> void:
	for turn in 3:
		Flats.seed_now = 900 + turn
		var many := {}
		var on := {}
		for path: String in Building.WIDTHS:
			if not GameMap.has(path) or not ResourceLoader.exists(Building.place(path)):
				continue
			var level := (load(Building.place(path)) as PackedScene).instantiate() as Level
			Loot._lay_parts(level, path)
			for node in level.get_children():
				if node is Stash and Plugs.BROKEN in node.holds:
					many[path] = true
					var number := int(level.floor_number)
					on[number] = on.get(number, 0) + 1
			level.free()
		on.sort()
		check("broken plugs in %d places, on every floor: %s" % [many.size(), on], many.size() >= 12 and on.size() >= 6)
	Flats.seed_now = 4711


func _craft() -> void:
	_empty_pockets()
	game.inventory.pockets[0] = Item.new(Plugs.BROKEN)
	var bag := game.bag_screen
	bag.open(null)
	var craft := CraftPage.new(bag)
	var i := Item.CRAFTS.find_custom(func(one: Array) -> bool: return one[0] == "repaired_plug")
	check("a broken plug fits nowhere, and alone it cannot be repaired", game.inventory.spark_plug() == null and not craft.can_make(i))
	game.inventory.pockets[1] = Item.new("electric_scrap")
	check("with one electrical scrap it can", craft.can_make(i))
	craft.make(i)
	var made := game.inventory.find("repaired_plug")
	check("and wears out in about three days (%s)" % (made.details() if made else ""), made != null and made.lasts > 2.6 * 24.0 and made.lasts < 3.4 * 24.0 and not game.inventory.has("electric_scrap") and not game.inventory.has(Plugs.BROKEN))
	bag.close()
	var engine := _stands_still(24)
	engine.fit(made)
	engine.start_for(game, _room(24))
	check("it runs with that", engine.running and engine.plug_id == "repaired_plug" and engine.plug_hours > 0.0 and game.building.live[24])
	for k in 32:
		game.plug_wear.pass_time(6.0)
	check("until it burns out", not engine.running and not engine.has_plug and not game.building.live[24])


## I repair one by hand.
func _wreck() -> void:
	_empty_pockets()
	var engine := _runs(24)
	engine.wreck()
	check("wrecked, it stands still and its plug is gone", engine.wrecked and not engine.running and not engine.has_plug and not game.building.live[24])
	game.resume(_room(24), engine.position.x - 40.0)
	engine.use(game)
	check("it takes parts (%s)" % game.thought.text, engine.repaired == 0.0 and "scrap" in game.thought.text)
	game.inventory.pockets[0] = Item.new("electric_scrap")
	engine.use(game)
	check("one is not enough", engine.repaired == 0.0)
	game.inventory.pockets[0].count = 2
	game.survivor.let_go()
	await wait(1.5)
	engine.use(game)
	await wait(1.0)
	check("two are, and it begins (%s)" % engine.seen_as(), engine.repaired > 0.0 and not game.inventory.has("electric_scrap"))
	check("half an hour is not enough", not engine.repair(0.5))
	check("an hour is", engine.repair(0.5) and not engine.wrecked and not engine.has_plug)
	game.survivor.let_go()


func _dark_floor(number: int, home: String, more := {}) -> Civilian:
	_stands_still(number)
	for side: String in Building.HALLS[number]:
		var box := game.place_called(Building.place(side)).get_node_or_null("JunctionBox") as JunctionBox
		if box:
			box.set_on(true)
			game.building.plugs[Building.place(side)] = true
	var one := one_who("settles", home, 700.0, {brave = 0.95, intelligence = 5, cares = true, temper = 0.6, pack = ["beans", "beans", "water", "water"]}.merged(more, true), home)
	one.needs.levels.food = 1.0
	one.needs.levels.water = 1.0
	one.living()._ate = true
	return one


## Lets them choose for themselves until `done`, and says what they did.
func _by_themselves(one: Civilian, seconds: float, done: Callable) -> Array:
	var did := []
	one.living().stop()
	one.living().choose()
	live(seconds, func() -> bool:
		var now: String = one.living().job.get("deed", "")
		if now and (did.is_empty() or did[-1] != now):
			did.append(now)
		one.needs.levels.water = 1.0
		one.needs.levels.food = 1.0
		return done.call())
	return did


func _resident() -> void:
	var one := _dark_floor(23, "apt_2303")
	var engine := _engine_of(23)
	one.gets(Plugs.BROKEN)
	one.gets("electric_scrap")
	var shy: bool = one.data.cares
	one.data.cares = false
	one.living().done_at["dead floor"] = game.traces.now()
	check("whoever does not care does nothing", Deeds.of("engine").plan(one.living(), one).is_empty() and Deeds.of("power").plan(one.living(), one).is_empty())
	one.data.cares = shy
	one.mind.brave = 0.1
	check("the timid stay in", Deeds.of("engine").plan(one.living(), one).is_empty())
	one.mind.brave = 0.95
	one.living().done_at.erase("dead floor")
	var did := _by_themselves(one, 900.0, func() -> bool: return engine.running)
	check("the others find out why it is dark, repair a plug and start it: %s" % [did], engine.running and engine.plug_id == "repaired_plug" and game.building.live[23] and not Plugs.BROKEN in one.pack)


## Two who live on the same dark floor: one is brave, and the other is or is not.
func _together() -> void:
	for nerve: float in [0.2, 0.9]:
		var one := _dark_floor(23, "apt_2303")
		var other := one_who("settles", "apt_2304", 700.0, {brave = nerve, intelligence = 3, cares = true, temper = 0.6, pack = ["beans", "water"]}, "apt_2304")
		other.living().stop()
		other.living().band.want(Band.Wants.REST, [Building.place("apt_2304"), 0.0])
		other.living().band._until = 9999.0
		one.gets("spark_plug")
		one.living().done_at.erase("gather")
		one.memory.get_or_add("homes", {})[other.id_of()] = "apt_2304"
		one.living().done_at.erase("dead floor")
		check("before they know that the floor is dead they ask nobody", Deeds.of("gather_engine").plan(one.living(), one).is_empty())
		one.living().done_at["dead floor"] = game.traces.now()
		do(one, "gather_engine", 200.0)
		var band := game.alife.band_of(one)
		if nerve < 0.5:
			check("the timid stay behind their door (%s)" % other.says, not other in band.members and other.says in CompanyTalk.ENGINE_AFRAID)
			game.alife.remove(other)
			game.alife.remove(one)
			continue
		check("brave neighbors go together (%s)" % other.says, other in band.members)
		var engine := _engine_of(23)
		var both := [false]
		band.living.stop()
		band.living.choose()
		live(900.0, func() -> bool:
			for who: Civilian in [one, other]:
				who.needs.levels.food = 1.0
				who.needs.levels.water = 1.0
			both[0] = both[0] or one.place == _room(23) and other.place == _room(23)
			return engine.running)
		check("and both are at the generator when it starts", engine.running and both[0])


## What there is of electrical scrap in the whole building. 28 switches take two each.
func _scrap() -> void:
	for turn in 3:
		Flats.seed_now = 900 + turn
		var sum := {}
		for path: String in Building.WIDTHS:
			if not GameMap.has(path) or not ResourceLoader.exists(Building.place(path)):
				continue
			var level := (load(Building.place(path)) as PackedScene).instantiate() as Level
			Loot._lay_parts(level, path)
			for node in level.get_children():
				if node is Stash:
					for id: String in node.holds:
						if id.begins_with("electric_scrap"):
							sum[int(level.floor_number)] = sum.get(int(level.floor_number), 0) + (id.get_slice(":", 1).to_int() if ":" in id else 1)
			level.free()
		sum.sort()
		var all: int = sum.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		check("%d pieces lie in the building: %s" % [all, sum], all >= 56 and sum.size() >= 7)
	Flats.seed_now = 4711


## On floor 24 the door of the machine room is made of steel.
func _steel() -> void:
	game.building.doors[_room(24)] = 99
	var door := game.place_called(Building.place("hall_24_east")).get_node("ToTech") as LockedDoor
	door.locked = true
	var one := _dark_floor(24, "apt_2408")
	one.gets("spark_plug")
	one.living().done_at["dead floor"] = game.traces.now()
	check("somebody who lives there has a key for it", one.living().has_key("machine_room") and do(one, "engine", 300.0) and _engine_of(24).running and not door.locked)
	door.locked = true
	var other := _dark_floor(23, "apt_2303")
	check("somebody from another floor has none", not other.living().has_key("machine_room") and not other.living().may_pick("machine_room"))
	door.locked = false


func _wrecked_theirs() -> void:
	var one := _dark_floor(23, "apt_2303")
	var engine := _runs(23)
	engine.wreck()
	one.living().done_at["dead floor"] = game.traces.now()
	one.gets("spark_plug")
	check("they see that it is wrecked", do(one, "engine", 200.0) and one.living().engine == "wrecked" and one.living().needs_plug)
	check("and look for what it takes", one.wants_thing("electric_scrap") and Deeds.of("engine").plan(one.living(), one).is_empty())
	one.gets("electric_scrap")
	one.gets("electric_scrap")
	var before := game.traces.now()
	one.living().done_at["dead floor"] = game.traces.now()
	check("with that they repair it", do(one, "engine", 500.0) and engine.running and not engine.wrecked and not "electric_scrap" in one.pack)
	check("which takes about an hour (%.2f)" % (game.traces.now() - before), game.traces.now() - before > 0.95 and game.traces.now() - before < 1.6)


func _wants_to_steal(more := {}) -> Civilian:
	var one := _dark_floor(24, "apt_2408", {temper = 0.8}.merged(more, true))
	game.building.exit_shut = false # the stairs between them are free
	var life := one.living()
	life.engine = "no plug"
	life.needs_plug = true
	life.done_at["dead floor"] = game.traces.now()
	life.done_at["engine"] = game.traces.now()
	life.done_at["lacks plug"] = game.traces.now() - 30.0
	life.done_at["hum 23"] = game.traces.now()
	return one


func _thief() -> void:
	var theirs := _runs(23)
	var one := _wants_to_steal()
	one.living().done_at["lacks plug"] = game.traces.now()
	check("not before they have looked for another way", Deeds.of("take_plug").plan(one.living(), one).is_empty())
	one.living().done_at["lacks plug"] = game.traces.now() - 30.0
	one.living().done_at.erase("hum 23")
	check("not from one that they never heard", Deeds.of("take_plug").plan(one.living(), one).is_empty())
	one.living().done_at["hum 23"] = game.traces.now()
	var job := {}
	check("a gate is in the way, so they work on it", Deeds.of("take_plug").plan(one.living(), one).is_empty() and Deeds.of("open_to_engine").plan(one.living(), one).get("block", {}).get("what", "") == "SecurityGate")
	for k in 3:
		do(one, "open_to_engine", 700.0)
		one.living().done_at.erase("open_way")
		one.needs.levels.water = 1.0
		one.needs.levels.food = 1.0
	one.living().done_at["hum 23"] = game.traces.now()
	job = Deeds.of("take_plug").plan(one.living(), one)
	check("then they go for that of another floor", job.get("place", "") == _room(23))
	one.enter(_room(23), theirs.position.x - 40.0)
	var before := game.traces.now()
	check("they take it", do(one, "take_plug", 200.0) and not theirs.has_plug and not theirs.running and "spark_plug" in one.pack and not game.building.live[23])
	var took := game.traces.now() - before
	check("that takes them half an hour (%.2f)" % took, took > 0.49 and took < 0.6)
	one.living().done_at.erase("engine")
	check("and at home it runs", do(one, "engine", 400.0) and _engine_of(24).running)


func _caught() -> void:
	var theirs := _runs(23)
	var one := _wants_to_steal()
	one.enter(_room(23), theirs.position.x - 40.0)
	one.living().job = Deeds.of("take_plug").plan(one.living(), one)
	one.living().job.deed = "take_plug"
	one.living().band.want(Band.Wants.DO, [one.living().job.place, one.living().job.x])
	live(25.0)
	check("caught in the middle of it: the generator is off, the plug is loose (%.2f)" % theirs.loosened, not theirs.running and theirs.has_plug and theirs.loosened > 0.1)
	var owner := one_who("settles", "hall_23_south", 700.0, {brave = 0.95, cares = true, intelligence = 4}, "apt_2303")
	owner.enter(_room(23), theirs.position.x - 90.0)
	check("whoever sees that chases them off", DeedsOfEngine.stops_thief(owner.living(), owner) and one.living().job.get("deed", "") != "take_plug" and theirs.has_plug)


func _officers() -> void:
	game.factions.of("police")
	var packs: Array = Factions.read().factions.police.roster.map(func(who: Dictionary) -> int: return who["is"].pack.count("spark_plug"))
	check("they come with one plug: %s" % [packs], packs.reduce(func(a: int, b: int) -> int: return a + b) == 1)


func _it_hears(number: int, hours: float) -> void:
	mimic.generators.heard[number] = {since = game.traces.now() - hours, last = game.traces.now(), bears = 72.0}


func _angry() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	var engine := _runs(22)
	it_at("hall_22_south", 700.0, Mimic.State.ROAM)
	var its := mimic.generators
	its.heard.clear()
	its.wrecked_at.clear()
	its.next_at = -INF
	its._listen()
	check("it hears one on its floor", its.heard.has(22) and its.anger_at(22) == 0.0 and its.wants() < 0)
	_it_hears(22, 36.0)
	check("after a day and a half it is half as angry as it gets (%.2f)" % its.anger_at(22), absf(its.anger_at(22) - 0.5) < 0.01 and its.pull().x > 0.1 and its.wants() < 0)
	_it_hears(22, 90.0)
	check("after days it has had enough", its.wants() == 22)
	var beaten := live(240.0, func() -> bool: return engine.wrecked, true)
	check("it goes there and wrecks it (%.0f s)" % beaten, engine.wrecked and not game.building.live[22] and not its.is_on)
	_runs(22)
	_it_hears(22, 90.0)
	check("not the same one again within three days", its.wants() < 0)
	_runs(21)
	_it_hears(21, 90.0)
	check("but another", its.wants() == 21)
	its.heard.erase(21)
	game.clock.day += 4
	_it_hears(22, 90.0)
	check("three days later it may", its.wants() == 22)


## From where it lives to every other floor.
func _far() -> void:
	var its := mimic.generators
	for number: int in Building.GENERATORS:
		for on: int in Building.GENERATORS:
			_stands_still(on)
		var engine := _runs(number)
		it_at("hall_23_east", 500.0, Mimic.State.ROAM)
		mimic.calm = 0.0
		its.is_on = false
		its.heard.clear()
		its.wrecked_at.clear()
		its.next_at = -INF
		its.shut.clear()
		_it_hears(number, 100.0)
		var took := live(420.0, func() -> bool: return engine.wrecked or its.shut.has(number), true)
		if number == Police.FLOOR: # sealed
			check("not to that on floor 20, and it lets that be for a day", not engine.wrecked and its.shut.has(number) and its.wants() < 0 and its.next_at < 0.0)
		else:
			check("it gets to the one on floor %d (%.0f s)" % [number, took], engine.wrecked)


func _calmed() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	it_at("hall_22_south", 700.0, Mimic.State.ROAM)
	var its := mimic.generators
	_runs(22)
	_it_hears(22, 50.0)
	_engine_of(22).stop()
	game.clock.advance(6.0)
	its._listen()
	check("six hours of silence are not enough", its.heard.has(22))
	game.clock.advance(7.0)
	its._listen()
	check("half a day is: it forgets", not its.heard.has(22))
	_runs(22)
	mimic.place = Building.place("hall_26_west")
	its._listen()
	check("what it cannot hear it does not know: %s" % its.words(), not its.heard.has(22) or game.building.carry(_room(22), 420.0, Generator.DRONES, mimic.place, mimic.x, ItsGenerators.EARS)[0] > 0.0)


func _beams() -> void:
	var engine := _runs(22)
	it_at("machine_22", 300.0, Mimic.State.ROAM)
	var its := mimic.generators
	its.next_at = -INF
	its.begin(22)
	its.feels_light()
	check("one beam does not stop it", its.is_on)
	its.feels_light()
	check("two do, for half a day", not its.is_on and its.next_at > game.traces.now() + 11.0 and engine.running)


func _asleep() -> void:
	for number: int in Building.GENERATORS:
		_stands_still(number)
	var engine := _runs(22)
	it_at("hall_22_south", 700.0, Mimic.State.ROAM)
	mimic.generators.wrecked_at.clear()
	mimic.generators.next_at = -INF
	_it_hears(22, 90.0)
	mimic.generators.pass_hours(8.0)
	check("while I sleep it happens too", engine.wrecked)
	var kept: Dictionary = str_to_var(var_to_str(mimic.generators.to_save()))
	mimic.generators.from_save({})
	mimic.generators.from_save(kept)
	check("a saved game knows it", mimic.generators.wrecked_at.has(22))


## A game from before all of this.
func _old() -> void:
	_stands_still(25)
	game.blackout.from_save({})
	game.blackout.settle()
	check("in an older game the one on 25 is started", _engine_of(25).running and game.building.live[25])
	_engine_of(25).stop()
	game.blackout.settle()
	check("only once", not _engine_of(25).running)


## Pictures of one that runs, one that is wrecked, and the plugs on the floor.
func _look() -> void:
	var engine := _runs(23)
	game.resume(_room(23), engine.position.x - 90.0)
	game.level.set_power(true)
	await wait(0.8)
	await picture("runs")
	engine.wreck()
	game.level.set_power(true)
	Stash.drop(game.level, Item.new(Plugs.BROKEN), engine.position.x + 90.0)
	Stash.drop(game.level, Item.new("repaired_plug"), engine.position.x + 110.0)
	await wait(0.25)
	await picture("sparks")
	await wait(1.5)
	await picture("wrecked")
	check("it lies there in pieces (%s)" % engine.seen_as(), engine.wrecked)
