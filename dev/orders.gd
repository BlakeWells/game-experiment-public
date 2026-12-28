extends "res://dev/favors.gd"
## Development only: friends who come along, and what they can be told to do. See Orders. After `--`: a part to run only that,
## or a folder for pictures.

const ORDERS := ["comes", "menu", "stop", "stays", "food", "many", "own", "finds", "makes", "none", "wire", "engine", "wrecked", "mains", "fine", "switch", "room20", "scared", "home", "board", "stairs", "needs", "kept", "hours", "officer", "same", "p_search", "p_room", "p_time", "p_hall", "p_guard", "p_habits", "p_patrol", "p_engine", "p_blocked", "p_hurt", "p_dares", "p_missing", "p_sleep", "p_cop", "p_saved"]


func _all_parts() -> Array:
	return ORDERS


func live(seconds: float, until := Callable(), it_lives := false) -> float:
	return super(seconds, func() -> bool:
		alife.partners.run()
		alife.orders.run(STEP)
		var talk := Conversation.current(game)
		if talk and talk.is_theirs and not talk.demands_answer(): # somebody stopped me: the box does not run here, so its patience never ends, and nobody reports meanwhile
			talk.close()
		return until.is_valid() and until.call(), it_lives)


func _i_am(place: String, x: float) -> void:
	if game.level.scene_file_path != Building.place(place):
		game.teleport(Building.place(place), x)
	game.survivor.world_x = x
	await wait(0.1)


func _told(one: Civilian) -> String:
	return alife.partners.with.get(one.id_of(), {}).get("tells", "")


## A friend beside me who comes along, well fed.
func with_me(more := {}) -> Civilian:
	alife.partners.with.clear()
	game.actions.close()
	await _i_am(HALL, 640.0)
	var one := one_who("settles", HALL, 700.0, {brave = 0.9, intelligence = 5}.merged(more, true), THEIRS)
	for i in 6:
		one.mind.opinions.remember("deep" if i % 2 else "fed", "player")
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95, sanity = 0.95}, true)
	one.pack.clear()
	one.counts()
	alife.partners.add(one)
	return one


func _fill(room: String, ids: Array) -> void:
	var drawers := game.place_called(Building.place(room)).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse)
	for drawer: Stash in drawers:
		drawer._fill()
		drawer.items.fill(null)
	for i in ids.size():
		(drawers[i % drawers.size()] as Stash).items[i / drawers.size()] = Item.new(ids[i])


## Nothing in any room of three floors, but this in one of them.
func _only(room: String, ids: Array) -> void:
	for each: String in Building.ROOMS:
		if Flats.exists(Building.place(each)) and absi(game.building.floor_of(Building.place(each)) - 24) <= 1:
			_fill(each, ids if each == room else [])


func _box() -> JunctionBox:
	return game.dangers.box_for(Building.place(HALL))


func _no_plug() -> void:
	game.building.live[24] = true
	_box().broken = true
	_box().set_on(false)
	game.building.plugs[Building.place(HALL)] = false
	game.building.generator_of(24).running = true
	for ground: DangerousGround in game.dangers.in_place(Building.place(HALL)): # this hall has a cable of its own
		if ground is LiveWater:
			ground.free()
	game.dangers._grounds.clear()


func _comes() -> void:
	alife.partners.with.clear()
	var one := neighbor()
	await _i_am(HALL, 640.0)
	check("a stranger is asked in vain", "Come with me." in sorted_for(one).Suggest and one.is_no_friend())
	one = neighbor(40.0)
	check("a friend has it once in the list: %s" % [sorted_for(one).Suggest], sorted_for(one).Suggest.count("Come with me.") == 1)
	var got := until_yes(one, game.favors.come, OrdersTalk.COMES)
	check("and comes: %s" % got, got != "" and alife.partners.has(one))
	check("the words for it: %s" % [Behavior.of(game, one)], "Following you" in Behavior.of(game, one).doing and "friends" in Behavior.of(game, one).why)
	game.survivor.world_x = 1100.0
	live(8.0)
	check("they walk behind me (%.0f)" % one.x, absf(one.x - 1100.0) < 160.0)
	var all := sorted_for(one)
	check("orders in the talk box: %s" % [all.get("Orders")], all.has("Orders") and OrdersTalk.SAYS.home in all.Orders and not "Come with me." in all.Suggest)


func _menu() -> void:
	alife.partners.with.clear()
	alife.orders.open()
	check("nobody is with me: no screen", OrderScreen.current(game) == null)
	var one: Civilian = await with_me()
	alife.orders.open()
	var screen := OrderScreen.current(game)
	check("the screen: %s" % [screen._list() if screen else []], screen != null and "food" in screen._list() and "home" in screen._list() and not "follow" in screen._list() and not "uv" in screen._list())
	screen.set_what("home")
	screen.set_what("guard")
	check("a guard stands where I am at first: %s" % OrderPlan.sentence(screen.plan), screen.plan.place == HALL and absf(screen.plan.x - game.survivor.world_x) < 1.0 and screen.trouble() == "")
	screen.set_floor(22)
	check("a floor alone is not enough for that: %s" % screen.trouble(), screen.trouble() != "")
	screen.pick("hall_22_north", 300.0)
	check("nobody knows a hall they were never in", screen.plan.place == "")
	screen.close()
	await wait(0.1)
	alife.orders.give("stay", [one])
	check("said, and done: %s" % one.says, alife.orders.order_of(one).what == "stay" and one.says in OrdersTalk.STAYS)
	check("now they can be called back", alife.orders.can_be_given("follow", [one]))
	await _i_am("hall_21_north", 300.0)
	alife.orders.give("follow", [one])
	check("three floors away nobody hears it", alife.orders.order_of(one).get("what") == "stay")


func _stop() -> void:
	var one: Civilian = await with_me()
	alife.orders.give("home", [one])
	check("they stop: %s" % one.says, not alife.partners.has(one) and one.says in OrdersTalk.GOES_HOME and one.living().band.home == THEIRS)
	game.survivor.world_x = 1100.0
	live(60.0)
	check("and do not come after me (%s %.0f)" % [one.place, one.x], not alife.partners.has(one) and (one.place != Building.place(HALL) or absf(one.x - 1100.0) > 160.0))
	one = await with_me()
	var talk := Dialogue.new(game.findings.talk_of(one, one.talk()), one)
	var at: int = talk.step(-1).answers.find(OrdersTalk.SAYS.home)
	check("in the talk box as well: %s" % talk.step(at).says, not alife.partners.has(one))


func _stays() -> void:
	var one: Civilian = await with_me()
	alife.orders.give("stay", [one])
	await _i_am("hall_24_north", 500.0)
	live(150.0)
	check("they stay for minutes (%s %.0f)" % [Building.short(one.place), one.x], alife.partners.has(one) and one.place == Building.place(HALL) and absf(one.x - 700.0) < 20.0)
	check("its words: %s" % Behavior.of(game, one).doing, "keeping watch" in Behavior.of(game, one).doing)
	await _i_am(HALL, 640.0)
	it_at(HALL, 1000.0)
	mimic.turned = 1.0
	one.mind.senses.notice(Mind.IT, one.place, 1000.0, "saw")
	one.mind.senses._of(Mind.IT).has_it = true
	alife.orders._wait = 0.0
	alife.orders.run(0.1)
	check("they shout when they see it: %s" % one.says, one.says in FavorsTalk.WARNS)


func _food() -> void:
	var one: Civilian = await with_me()
	_only("apt_2403", ["beans", "beans", "scrap_metal"])
	alife.orders.give("food", [one])
	check("off they go: %s (%s)" % [one.says, one.living().job], alife.orders.is_at_work(one))
	var took := live(900.0, func() -> bool: return not alife.orders.is_at_work(one))
	print("   ", one.place, " ", alife.partners.with.get(one.id_of()))
	check("back after %.0f s: %s" % [took, one.says], alife.partners.has(one) and one.place == Building.place(HALL))
	live(5.0)
	check("they say so: %s" % one.says, "beans" in one.says or one.says.begins_with("Nothing") or one.says.begins_with("Empty"))
	check("and hand it over (%d), keep nothing of it %s" % [game.inventory.count("beans"), one.pack], game.inventory.count("beans") >= 2 and not "beans" in one.pack and not "scrap_metal" in one.pack)
	game.survivor.world_x = 1100.0
	live(8.0)
	check("then they walk behind me again (%.0f)" % one.x, absf(one.x - 1100.0) < 160.0)


func _many() -> void:
	var one: Civilian = await with_me()
	var other := one_who("settles", HALL, 740.0, {brave = 0.9, intelligence = 2}, "apt_2403")
	other.mind.opinions.remember("deep", "player")
	alife.partners.add(other)
	alife.orders.give("water", [one, other])
	alife.orders.decide(one)
	alife.orders.decide(other)
	check("two of them search two rooms (%s, %s)" % [one.living().job.get("place"), other.living().job.get("place")], one.living().job.place != other.living().job.place)
	alife.orders.give("follow", [one, other])
	check("called back at once", not alife.orders.is_at_work(one) and alife.partners.keeps(other))
	alife.orders.give("power", [other, one])
	check("the power is for the one who understands more of it", alife.orders.is_at_work(one) and not alife.orders.is_at_work(other))


func _power_with(one: Civilian, seconds := 1500.0) -> float:
	alife.orders.give("power", [one])
	var took := live(seconds, func() -> bool: return not alife.orders.is_at_work(one))
	print("   ", Building.short(one.place), " ", alife.partners.with.get(one.id_of()), " ", one.pack)
	live(4.0)
	return took


func _own() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	one.gets("electric_scrap")
	one.gets("electric_scrap")
	var took := _power_with(one)
	check("with scrap in the bag (%.0f s): %s" % [took, one.says], _box().plug and game.building.has_power(Building.place(HALL)) and one.says in OrdersTalk.POWER_ON)


func _finds() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	_only("apt_2403", ["electric_scrap", "electric_scrap", "beans"])
	var took := _power_with(one)
	check("they search for scrap, and repair it (%.0f s): %s" % [took, one.says], _box().plug and one.says in OrdersTalk.POWER_ON)


func _makes() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	_only("apt_2403", ["scrap_metal", "toolbox"])
	var took := _power_with(one)
	check("or with a toolbox that they find (%.0f s): %s" % [took, one.says], _box().plug and "toolbox:2" in one.pack and one.says in OrdersTalk.POWER_ON)


func _none() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	_only("", [])
	var took := _power_with(one, 3000.0)
	check("without one they come back and say so (%.0f s): %s" % [took, one.says], not _box().plug and one.place == Building.place(HALL) and one.says in OrdersTalk.POWER_BOX + OrdersTalk.POWER_BOX_ONLY)
	one.gets("electric_scrap")
	one.gets("electric_scrap")
	_power_with(one)
	check("with the scrap I found it works after all: %s" % one.says, _box().plug)


func _wire() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	one.gets("spark_plug")
	var water := LiveWater.new()
	water.half = 40.0
	water.position = Vector2(_box().position.x + 200.0, 292.0)
	_box().get_parent().add_child(water)
	game.dangers._grounds.clear()
	_power_with(one)
	check("a cable in the water: %s" % one.says, not _box().plug and one.says in OrdersTalk.POWER_WIRE)
	water.free()
	game.dangers._grounds.clear()


func _engine() -> void:
	var one: Civilian = await with_me()
	one.data.cares = false # so they have no key for the machine room, which somebody before may have opened with theirs
	(game.place_called(Building.place("hall_24_east")).get_node("ToTech") as LockedDoor).locked = true
	game.building.doors[Building.place("machine_room")] = Building.ROOMS["machine_room"][4]
	_no_plug()
	var engine := game.building.generator_of(24)
	engine.running = false
	engine.has_plug = false
	game.building.live[24] = false
	_only("apt_2403", ["spark_plug", "electric_scrap", "electric_scrap"])
	one.gets("spark_plug")
	check("the floor is dead", not game.building.has_power(Building.place(HALL)))
	_power_with(one)
	check("not through a locked door of metal: %s" % one.says, one.says in OrdersTalk.POWER_LOCKED and not engine.running)
	game.building.doors[Building.place("machine_room")] = 0
	var took := _power_with(one, 3000.0)
	check("the generator first, then the box (%.0f s): %s" % [took, one.says], engine.running and _box().plug and game.building.has_power(Building.place(HALL)) and one.says in OrdersTalk.POWER_ON)


## The Mimic was at the generator.
func _wrecked() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	var engine := game.building.generator_of(24)
	engine.running = false # the check never let it hum
	engine.wreck()
	game.building.live[24] = false
	game.building.doors[Building.place("machine_room")] = 0
	_only("", [])
	_power_with(one, 3000.0)
	check("smashed, and nothing to repair it with: %s" % one.says, engine.wrecked and one.says in OrdersTalk.POWER_WRECKED)
	for id: String in ["electric_scrap", "electric_scrap", "spark_plug", "toolbox"]:
		one.gets(id)
	var took := _power_with(one, 3000.0)
	check("with all of it they repair it (%.0f s): %s" % [took, one.says], engine.running and not engine.wrecked and _box().plug and one.says in OrdersTalk.POWER_ON)


## The generator runs and the plug is good, so only the cabinets on 26 are left.
func _mains() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	_box().set_on(true)
	game.building.plugs[Building.place(HALL)] = true
	game.building.doors[Building.place("machine_room")] = 0
	var which := MainPower.cabinet_for(24)
	game.mains.break_at_once(which)
	game.building.live[24] = false
	squad._cut_chain()
	game.building.doors[MainPower.path()] = 0
	check("it is dark for another reason", not game.building.has_power(Building.place(HALL)) and game.building.is_engine_on(24))
	var took := _power_with(one, 3000.0)
	check("they find that out, and repair it (%.0f s): %s" % [took, one.says], not game.mains.is_broken(which) and one.says in OrdersTalk.POWER_ON)


## Nothing is wrong, and nobody makes something up.
func _fine() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	_box().set_on(true)
	game.building.plugs[Building.place(HALL)] = true
	_power_with(one)
	check("nothing is wrong: %s" % one.says, one.says in OrdersTalk.POWER_FINE)


## Lamps in the hall, and in the room only the switch is off.
func _switch() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	var box := game.dangers.box_for(Building.place("hall_24_north"))
	box.set_on(true)
	game.building.plugs[Building.place("hall_24_north")] = true
	await _i_am("apt_2403", 300.0)
	one.enter(Building.place("apt_2403"), 340.0)
	var switches := game.level.get_children().filter(func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.lights)
	for node: LightSwitch in switches:
		node.turn(false)
	var took := _power_with(one)
	check("only the switch (%d, %.0f s): %s" % [switches.size(), took, one.says], switches and switches.all(func(node: LightSwitch) -> bool: return node.is_on()) and one.says in OrdersTalk.POWER_ON)


## An officer beside me in the machine room of floor 20, where the generator runs and the box in the hall is empty.
func _room20() -> void:
	alife.partners.with.clear()
	var was := Careers.chosen
	Careers.chosen = "police"
	for id: String in ["nypd_kowalski", "nypd_delgado", "nypd_boyd"]:
		if alife.person(id):
			alife.remove(alife.person(id))
	for about: Dictionary in Police.roster():
		alife.add(about)
	var one := alife.person("nypd_kowalski") as Officer
	alife._comes(one)
	var room := Building.place("machine_20")
	await _i_am("machine_20", 300.0)
	one.enter(room, 340.0)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	alife.holding.knows_me = true
	one.comes_along()
	var hall := game.building.section_of(room)
	var box := game.dangers.box_for(hall)
	game.building.generator_of(20).running = true
	game.building.live[20] = true
	box.broken = true
	box.set_on(false)
	game.building.plugs[hall] = false
	one.pack.clear()
	one.gets("electric_scrap")
	one.gets("electric_scrap")
	var said := {}
	alife.orders.give("power", [one])
	var took := live(1500.0, func() -> bool:
		said[one.says] = true
		return not alife.orders.is_at_work(one))
	live(4.0)
	said[one.says] = true
	print("   ", said.keys())
	check("she finds the empty box (%.0f s): %s" % [took, one.says], box.plug and one.says in OrdersTalk.POWER_ON)
	check("and never blames the generator", not said.keys().any(func(line: String) -> bool: return line in OrdersTalk.POWER_LOCKED + OrdersTalk.POWER_NO_WAY))
	Careers.chosen = was
	alife.partners.with.clear()


## On the way something frightens them.
func _scared() -> void:
	var one: Civilian = await with_me({brave = 0.1})
	one.mind.clear() if one.mind.has_method("clear") else null
	alife.orders.give("food", [one])
	live(20.0)
	check("on the way", alife.orders.is_at_work(one))
	one.needs.levels.sanity = 0.2
	one.mind.be_scared(one.place, 1.0)
	live(900.0, func() -> bool: return not alife.orders.is_at_work(one))
	print("   ", Building.short(one.place), " ", alife.partners.with.get(one.id_of()))
	var how := _told(one) if _told(one) else one.says # they may have said it in the same moment
	check("back to me, and no further: %s" % how, one.place == Building.place(HALL) and how in OrdersTalk.SCARED)


## Sent off out of my own flat, whose door is locked.
func _home() -> void:
	var one: Civilian = await with_me()
	await _i_am(Flats.HOME, 500.0)
	one.enter(Building.place(Flats.HOME), 560.0)
	check("my door is locked: %s" % game.is_locked(Flats.HOME), true)
	alife.orders.give("water", [one])
	live(30.0)
	check("they get out (%s)" % Building.short(one.place), one.place != Building.place(Flats.HOME))
	live(1500.0, func() -> bool: return not alife.orders.is_at_work(one))
	live(4.0)
	check("and in again (%s): %s" % [Building.short(one.place), one.says], one.place == Building.place(Flats.HOME) and _told(one) == "")


func _board() -> void:
	var one: Civilian = await with_me()
	await _i_am("apt_2403", 500.0)
	one.enter(Building.place("apt_2403"), 560.0)
	check("in a room it is on the list", alife.orders.can_be_given("board", [one]))
	alife.orders.boards(Building.place("apt_2403")).set_up(0) if alife.orders.boards(Building.place("apt_2403")).has_method("set_up") else null
	for i in 2:
		one.gets("slat")
	alife.orders.give("board", [one])
	var took := live(300.0, func() -> bool: return not alife.orders.is_at_work(one))
	live(4.0)
	check("the door is shut (%.0f s): %s" % [took, one.says], alife.orders.boards(Building.place("apt_2403")).is_up() and one.says in OrdersTalk.BOARDS_DONE)
	check("in the hall it is not", not alife.orders.can_be_given("board", [one]) or game.level.scene_file_path != Building.place(HALL))


func _stairs() -> void:
	var one: Civilian = await with_me()
	game.building.barricade_shut = true
	await _i_am("stairs_23", 400.0)
	one.enter(Building.place("stairs_23"), 440.0)
	check("on the stairs it is on the list", alife.orders.can_be_given("stairs", [one]))
	var before: float = game.building.barricade_hours if "barricade_hours" in game.building else 0.0
	alife.orders.give("stairs", [one])
	live(120.0)
	print("   ", one.living().job, " ", one.does)
	check("they work on it", one.living().job.get("deed") == "clear_way" and one.living().job.get("there", false))
	check("and it gets less (%s)" % before, not "barricade_hours" in game.building or game.building.barricade_hours != before)


func _needs() -> void:
	var one: Civilian = await with_me()
	one.needs.levels.food = 0.1
	live(5.0, func() -> bool: return not alife.partners.has(one))
	check("whoever starves goes: %s" % one.says, not alife.partners.has(one) and one.says in OrdersTalk.LEAVES_HUNGRY)
	one = await with_me()
	one.needs.levels.food = 0.1
	one.gets("beans")
	live(40.0, func() -> bool: return one.needs.levels.food > 0.3)
	check("with food they eat (%.2f)" % one.needs.levels.food, alife.partners.has(one) and one.needs.levels.food > 0.3)
	one.mind.be_scared(one.place, 1.0)
	one.mind.brave = 0.0
	one.needs.levels.sanity = 0.2
	check("nobody in fear goes alone: %s" % alife.orders.take(one, "food"), not alife.orders.is_at_work(one))


func _kept() -> void:
	var one: Civilian = await with_me()
	alife.orders.give("food", [one])
	live(3.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.partners.to_save()))
	alife.partners.from_save(kept)
	check("kept in a saved game: %s" % [alife.orders.order_of(one)], alife.orders.is_at_work(one) and alife.orders.order_of(one).what == "food")
	live(900.0, func() -> bool: return not alife.orders.is_at_work(one))
	check("and they finish it", alife.partners.has(one) and not alife.orders.is_at_work(one))


func _hours() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	_only("apt_2403", ["electric_scrap", "electric_scrap"])
	alife.orders.give("power", [one])
	for i in 12:
		one.living().skip(0.5, game.clock.hour)
	check("while I sleep as well (%s)" % _told(one), _box().plug and _told(one) in OrdersTalk.POWER_ON and not alife.orders.is_at_work(one))


func _officer() -> void:
	alife.partners.with.clear()
	var was := Careers.chosen
	Careers.chosen = "police"
	await _i_am(HALL, 640.0)
	for about: Dictionary in Police.roster():
		alife.add(about)
	var one := alife.person("nypd_boyd") as Officer
	alife._comes(one)
	one.enter(Building.place(HALL), 700.0)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	alife.holding.knows_me = true # they have seen my ID and my badge
	one.comes_along()
	var all := sorted_for(one)
	check("an officer who comes along takes orders: %s" % [all.get("Orders")], all.has("Orders") and CopTalk.TO_COPS["Go back to your post."] in all.Demand and not CopTalk.ORDERS.home[1] in all.Orders)
	_no_plug()
	_only("apt_2403", ["electric_scrap", "electric_scrap"])
	var took := _power_with(one)
	check("the power as well (%.0f s): %s" % [took, one.says], _box().plug) # they may have said more since then
	alife.orders.give("home", [one])
	check("and goes back when told: %s" % one.says, not alife.partners.has(one) and alife.band_of(one).members.size() > 1)
	Careers.chosen = was


func _same() -> void:
	alife.partners.with.clear()
	var one: Civilian = neighbor(40.0)
	var human: Array = sorted_for(one).Suggest
	check("a friend is asked with the same words as what only looks like one", "Come with me." in human and FavorsTalk.ITS.has("come"))
	for line: String in OrdersTalk.LIST:
		check("%s has words" % line, OrdersTalk.SAYS.has(line) and Orders.ALL.has(line))


# --- with a place, a time and what comes after --------------------------------------------------------------------------------------

func _plan(what: String, number: int, place := "", hours := 0.0, after := "me", x := NAN) -> Dictionary:
	return {what = what, floor = number, place = place, x = x, hours = hours, after = after}


func _until_back(one: Civilian, seconds := 1500.0) -> float:
	var took := live(seconds, func() -> bool: return not alife.orders.is_at_work(one))
	print("   %.0f s  " % took, Building.short(one.place), " %.0f " % one.x, alife.partners.with.get(one.id_of()), " ", one.pack)
	return took


func _p_search() -> void:
	var one: Civilian = await with_me()
	_open_up()
	_only("apt_2304", ["beans", "beans", "beans", "scrap_metal"])
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][1] in Building.HALLS[23] and Flats.exists(Building.place(room)):
			_fill(room, ["beans", "beans", "beans"])
			game.building.doors[Building.place(room)] = 0
	game.building.exit_shut = false
	alife.orders.give_plan(_plan("food", 23, "", 0.0), [one])
	check("yes to another floor: %s" % one.says, alife.orders.is_at_work(one) and alife.orders.sent.has(one.id_of()))
	var on := {}
	live(2500.0, func() -> bool:
		on[game.building.floor_of(one.living().job.get("place", one.place))] = true
		return not alife.orders.is_at_work(one))
	check("only rooms of that floor, and then back to mine: %s" % [on.keys()], one.place == Building.place(HALL) and on.has(23))
	live(5.0)
	check("more than from a search near by (%d): %s" % [game.inventory.count("beans"), one.says], game.inventory.count("beans") > 3 and not alife.orders.sent.has(one.id_of()))
	check("and they walk with me again", alife.partners.keeps(one) and alife.orders.order_of(one).is_empty())


func _p_room() -> void:
	var one: Civilian = await with_me()
	_only("apt_2403", ["batteries"])
	alife.orders.give_plan(_plan("supplies", 24, "apt_2403"), [one])
	var places := {}
	live(1200.0, func() -> bool:
		places[one.living().job.get("place", "")] = true
		return not alife.orders.is_at_work(one))
	check("one room and no other: %s" % [places.keys().map(func(path: String) -> String: return Building.short(path))], places.keys().all(func(path: String) -> bool: return path in ["", Building.place("apt_2403"), Building.place(HALL)]))
	live(5.0)
	check("they bring what was in it: %s" % one.says, "batter" in one.says)


func _p_time() -> void:
	var one: Civilian = await with_me()
	_only("", [])
	alife.orders.give_plan(_plan("food", 24, "", 2.0), [one])
	live(20.0)
	check("still at it", alife.orders.is_at_work(one) and not alife.orders.order_of(one).get("ends", false))
	game.clock.advance(2.1)
	live(1.0)
	check("after two hours they turn round: %s" % one.living().job.get("deed"), not alife.orders.is_at_work(one) or one.living().job.get("deed") == "order_back")
	_until_back(one, 400.0)
	check("and are back", one.place == Building.place(HALL) and absf(one.x - 640.0) < 260.0)


func _p_hall() -> void:
	var plan := _plan("food", 24, "hall_24_north", 1.0, "flat")
	check("in words: %s" % OrderPlan.sentence(plan), OrderPlan.sentence(plan) == "Search the north hall on floor 24 for food for an hour, then wait at my apartment.")
	for what: String in OrderPlan.WHERE:
		print("   ", OrderPlan.sentence(_plan(what, 24, "" if "floor" in OrderPlan.WHERE[what] else (HALL if "hall" in OrderPlan.WHERE[what] else "apt_2403"), 3.0, "there")), "   ", OrderPlan.brief(_plan(what, 24, "apt_2403")))


func _p_guard() -> void:
	var one: Civilian = await with_me()
	_open_up()
	alife.orders.give_plan(_plan("guard", 24, "hall_24_north", 3.0, "me", 900.0), [one])
	check("they go: %s" % one.says, one.says in OrdersTalk.GUARDS)
	live(150.0, func() -> bool: return one.place == Building.place("hall_24_north") and absf(one.x - 900.0) < 10.0)
	live(60.0)
	check("and stand there (%s %.0f)" % [Building.short(one.place), one.x], one.place == Building.place("hall_24_north") and absf(one.x - 900.0) < 10.0 and alife.partners.has(one))
	check("the console: %s" % [Behavior.of(game, one)], "watch" in Behavior.of(game, one).doing)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	game.clock.advance(3.1)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	live(2.0)
	_until_back(one, 300.0)
	live(4.0)
	check("three hours later they are back and say how it was: %s" % one.says, one.place == Building.place(HALL) and one.says in OrdersTalk.QUIET)
	alife.orders.give_plan(_plan("guard", 24, "hall_24_north", 0.0, "me", 900.0), [one])
	live(100.0)
	game.clock.advance(9.0)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	live(20.0)
	check("without an hour they stay", one.place == Building.place("hall_24_north"))


## Guards are people too: how they stand, what they mumble, and that they eat. Two of them never stand in each other.
func _p_habits() -> void:
	var one: Civilian = await with_me()
	var other := one_who("settles", HALL, 760.0, {brave = 0.9, intelligence = 5}, THEIRS)
	for i in 6:
		other.mind.opinions.remember("deep" if i % 2 else "fed", "player")
	other.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95, sanity = 0.95}, true)
	other.counts()
	alife.partners.add(other)
	_open_up()
	alife.orders.give_plan(_plan("guard", 24, "hall_24_north", 0.0, "me", 900.0), [one, other])
	live(200.0, func() -> bool: return AtPost.is_on(one, game) and AtPost.is_on(other, game))
	check("both are at their post, and not in each other (%.0f, %.0f)" % [one.x, other.x], AtPost.is_on(one, game) and AtPost.is_on(other, game) and absf(one.x - other.x) > 50.0)
	one.set_light(false)
	one.gun_light_on = false
	var ways := {}
	var said := {}
	one.pack.append("beans")
	one.counts()
	one.needs.levels.food = Person.EATS_BELOW - 0.1
	var ate := [false]
	live(240.0, func() -> bool:
		one.gun_light_on = false
		game.clock.advance(STEP / game.clock.seconds_per_hour) # it stands still in here
		ways[one.waiting_motion()] = true
		if one.says:
			said[one.says] = true
		ate[0] = ate[0] or one.does == Soldier.Does.EATS
		return false)
	check("they cross their arms and let them hang by turns: %s" % [ways.keys()], ways.has("stands") and ways.has("") and ways.size() == 2)
	check("they talk to themselves: %s" % [said.keys()], not said.is_empty())
	check("they eat there and go on", ate[0] and AtPost.is_on(one, game))
	await _i_am("hall_24_north", 940.0)
	alife.orders.give_plan(_plan("patrol", 24, "", 4.0), [one, other])
	live(40.0, func() -> bool: return not one.living().job.is_empty() and not other.living().job.is_empty())
	check("two on one patrol begin at different ends: %s, %s" % [one.living().job.get("place"), other.living().job.get("place")], [one.living().job.get("place"), one.living().job.get("x")] != [other.living().job.get("place"), other.living().job.get("x")])


func _p_patrol() -> void:
	var one: Civilian = await with_me()
	_open_up()
	alife.orders.give_plan(_plan("patrol", 24, "", 4.0), [one])
	var halls := {}
	live(400.0, func() -> bool:
		halls[Building.short(one.place)] = true
		return false)
	check("through the halls: %s" % [halls.keys()], halls.size() >= 3 and alife.orders.is_at_work(one))
	it_at(Building.short(one.place), one.x + 200.0)
	one.mind.senses.notice(Mind.IT, one.place, one.x + 200.0, "saw")
	one.mind.senses._of(Mind.IT).has_it = true
	alife.orders._wait = 0.0
	alife.orders.run(0.1)
	check("they remember where they saw it: %s" % alife.orders.order_of(one).get("saw_it"), alife.orders.order_of(one).has("saw_it"))
	check("words: %s" % alife.orders._result(one, alife.orders.order_of(one)), "hall" in alife.orders._result(one, alife.orders.order_of(one)))


func _p_engine() -> void:
	var one: Civilian = await with_me()
	_no_plug()
	var engine := game.building.generator_of(24)
	engine.running = false
	engine.has_plug = false
	game.building.live[24] = false
	game.building.doors[Building.place("machine_room")] = 0
	one.gets("spark_plug")
	alife.orders.give_plan(_plan("engine", 24), [one])
	_until_back(one, 1500.0)
	live(4.0)
	check("the generator runs, the switch of the hall is left alone: %s" % one.says, engine.running and not _box().plug and one.says in OrdersTalk.ENGINE_FIXED)
	alife.orders.give_plan(_plan("engine", 24), [one])
	_until_back(one, 1500.0)
	live(4.0)
	check("and when it runs they say so: %s" % one.says, one.says in OrdersTalk.ENGINE_FINE)


func _p_blocked() -> void:
	var one: Civilian = await with_me()
	one.mind.brave = 1.0
	game.building.barricade_shut = true
	alife.orders.give_plan(_plan("food", 21, "", 2.0), [one])
	var saw := {}
	var took := live(600.0, func() -> bool:
		saw[Building.short(one.place)] = true
		return not alife.orders.is_at_work(one))
	live(4.0)
	check("they go and see it: %s" % [saw.keys()], took > 0.5)
	check("no way through (%.0f s): %s" % [took, one.says], one.says in OrdersTalk.BLOCKED.map(func(line: String) -> String: return line % "floor 21"))


func _p_hurt() -> void:
	var one: Civilian = await with_me()
	alife.orders.give_plan(_plan("patrol", 24, "", 4.0), [one])
	live(20.0)
	one.needs.levels.health = 0.4
	live(1.0)
	_until_back(one, 300.0)
	one.needs.levels.health = maxf(one.needs.levels.health, 0.3)
	live(4.0)
	check("hurt, they turn round: %s" % one.says, one.says in OrdersTalk.HURT_BACK)
	check("and don't go again: %s" % alife.orders.take_plan(one, _plan("patrol", 24)), not alife.orders.is_at_work(one))


func _p_dares() -> void:
	var one: Civilian = await with_me()
	one.mind.brave = 0.1
	check("a timid one does not go far: %s" % alife.orders.take_plan(one, _plan("food", 20, "", 8.0)), not alife.orders.is_at_work(one))
	check("but near by: %s" % alife.orders.take_plan(one, _plan("food", 24, "", 1.0)), alife.orders.is_at_work(one))


func _p_missing() -> void:
	var one: Civilian = await with_me()
	alife.orders.give_plan(_plan("food", 24, "", 1.0), [one])
	await _i_am("hall_24_north", 100.0)
	one.enter(Building.place("hall_24_west"), 900.0)
	var id := one.id_of()
	alife.remove(one)
	alife.partners.run()
	alife.orders._wait = 0.0
	alife.orders.run(0.1)
	check("whoever died out of my sight is still on the list", alife.orders.sent.has(id) and not alife.partners.with.has(id))
	game.clock.advance(3.0)
	alife.orders.open()
	var screen := OrderScreen.current(game)
	check("and late", screen != null and screen._time_of(alife.orders.sent[id]) == "late")
	if screen:
		screen.close()
	alife.orders.sent.clear()


func _p_sleep() -> void:
	var one: Civilian = await with_me()
	_open_up()
	_only("apt_2403", ["beans", "beans"])
	alife.orders.give_plan(_plan("food", 24, "", 3.0), [one])
	for i in 10:
		game.clock.advance(0.5)
		one.living().skip(0.5, game.clock.hour)
	check("while I sleep they do it as well: %s" % _told(one), not alife.orders.is_at_work(one) and _told(one) != "")
	alife.partners.with[one.id_of()].erase("tells")
	alife.partners.with[one.id_of()].erase("order")
	alife.orders.give_plan(_plan("guard", 24, "hall_24_north", 3.0, "me", 900.0), [one])
	one.living().skip(0.5, game.clock.hour)
	check("and stand guard (%s)" % Building.short(one.place), one.place == Building.place("hall_24_north"))


## As detective: told without coming along, and back to the others afterwards.
func _p_cop() -> void:
	alife.partners.with.clear()
	var was := Careers.chosen
	Careers.chosen = "police"
	for id: String in ["nypd_kowalski", "nypd_delgado", "nypd_boyd"]:
		if alife.person(id):
			alife.remove(alife.person(id))
	for about: Dictionary in Police.roster():
		alife.add(about)
	var one := alife.person("nypd_boyd") as Officer
	alife._comes(one)
	await _i_am("hall_20_north", 640.0)
	one.enter(Building.place("hall_20_north"), 700.0)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	alife.holding.knows_me = true
	check("he takes orders", alife.orders.takes_orders(one))
	alife.orders.give_plan(_plan("guard", 20, "hall_20_north", 1.0, "base", 1000.0), [one])
	live(20.0)
	check("on his spot (%.0f): %s" % [one.x, one.says], absf(one.x - 1000.0) < 10.0)
	game.clock.advance(1.1)
	live(2.0)
	_until_back(one, 200.0)
	check("then to the base (%s)" % Building.short(one.place), one.place == Building.place("checkpoint_20") and alife.partners.has(one))
	await _i_am("checkpoint_20", one.x - 60.0)
	live(5.0)
	check("there he tells me, and goes back to his work: %s" % one.says, not alife.partners.has(one) and not alife.orders.sent.has(one.id_of()))
	Careers.chosen = was


func _p_saved() -> void:
	var one: Civilian = await with_me()
	alife.orders.give_plan(_plan("guard", 24, "hall_24_north", 0.0, "me", 900.0), [one])
	var kept: Dictionary = bytes_to_var(var_to_bytes(alife.partners.to_save()))
	alife.partners.from_save(kept)
	check("a save keeps the order and the list", alife.orders.order_of(one).get("plan", {}).get("what") == "guard" and alife.orders.sent.has(one.id_of()))


func _shots(to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	var one: Civilian = await with_me({name = "Friend"})
	_open_up()
	_no_plug()
	_box().repair(game)
	alife.orders.open()
	await wait(0.6)
	await _take(to, "menu.png")
	game.actions.close()
	one.use(game)
	await wait(0.3)
	var talk := Conversation.current(game)
	talk._topic = "Orders"
	talk.queue_redraw()
	await wait(0.5)
	await _take(to, "talk.png")
