extends "res://dev/flats.gd"
## Development only: floor 26. The chain on the stairs, the card for the elevator, the stairs inside the apartments,
## the battery of 2602, and what is only found up there. Give a folder for pictures.


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.4)


func here() -> String:
	return Building.short(game.level.scene_file_path)


func arrives(room: String, longest := 8.0) -> bool:
	return await until(func() -> bool: return here() == room and not game._travelling and game.survivor.is_free(), longest)


func way_up() -> Array:
	return game.building.route(Building.place("hall_25_west"), 600.0, Building.place("apt_2601_up"), 700.0)


func by_stairs() -> bool:
	return game.building.route(Building.place("stairs_25"), 700.0, Building.place("stairs_26"), 300.0)[0] == Building.place("stairs_26")


func _ready() -> void:
	SaveGame.file = "user://penthouse_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	var part: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if part != "2":
		await _chain()
		await _indoors()
		await _card()
	if part != "1":
		await _power()
		await _things()
		await _roof()
		await _mimic()
		await _map_and_save()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _chain() -> void:
	await go("stairs_25", 290.0)
	var gate := game.level.get_node("ChainGate") as StairGate
	check("a chain with a five pin lock", gate.locked and gate.pins == 5 and gate.is_blocking())
	check("the only way up is through the tin", not by_stairs())
	await picture("top_chain")
	gate.locked = false
	await wait(0.3)
	check("once it is off, the way is open for the mimic as well", not game.building.chained and by_stairs() and not gate.is_blocking())
	game._turn_corner(game.level.left_to, "FromRight")
	check("up to floor 26", await arrives("stairs_26") and game.survivor.world_x > 700.0)
	(game.level.get_node("ToHallway") as RoomDoor).use(game)
	check("into its west hall", await arrives("hall_26_west"))
	var before := game.survivor.world_x
	game.survivor.place(40.0)
	await key(KEY_A, true)
	await wait(1.0)
	await key(KEY_A, false)
	check("the hall ends there", here() == "hall_26_west" and before > 1000.0)
	game.survivor.place(1270.0)
	await key(KEY_D, true)
	await until(func() -> bool: return here() == "hall_26_north", 4.0)
	await key(KEY_D, false)
	check("and goes on round the corner on the right", here() == "hall_26_north")


func _indoors() -> void:
	for room: String in ["apt_2601", "apt_2602"]:
		await go(room, 780.0)
		var up := game.level.get_node("Up") as InnerStairs
		up.use(game)
		await wait(1.6)
		check("%s: seen climbing (%d high)" % [room, int(game.survivor._back)], here() == room and game.survivor._back > 40.0 and game.survivor.facing > 0.0)
		await picture("top_stairs_" + room)
		check("arrives upstairs, on both feet", await arrives(room + "_up") and game.survivor._back == 0.0 and game.level.floor_number == 26)
		await picture("top_up_" + room)
		(game.level.get_node("Down") as InnerStairs).use(game)
		check("and down again", await arrives(room) and absf(game.survivor.world_x - Building.UPSTAIRS[room + "_up"][1]) < 4.0)
	await go("apt_2601_up", 760.0)
	var bed := game.level.get_children().filter(func(node: Node) -> bool: return node is Bed)[0] as Bed
	check("the best bed there is", bed.quality == 1.0 and Camp.best_in(game, Building.place("apt_2601")) == 1.0)
	var above := Camp.safety(game)
	await go("apt_2601", 1300.0)
	check("safer to sleep upstairs (%.2f, %.2f)" % [above, Camp.safety(game)], above > Camp.safety(game))
	(game.level.get_node("FireSwitch") as LightSwitch).use(game)
	await wait(0.4)
	await picture("top_fire")


func _card() -> void:
	await go("hallway", 571.0)
	var lift := game.level.get_node("LookLift") as Lift
	_engine(25, true)
	await press(KEY_E)
	await wait(0.6)
	check("without a card the elevator stays dead while no other generator runs", lift._coming < 0.0)
	check("and says why", "24 is not running" in game.thought.text and "key card" in game.thought.text)
	_engine(24, true)
	lift.arrive()
	await wait(0.1)
	var offers := []
	while not lift.prompt() in offers and offers.size() < 9:
		offers.append(lift.prompt())
		lift.second_use(game)
	check("the button for 26 is there and asks for a card (%s)" % ", ".join(offers), offers == ["Ride to floor 24", "Ride to floor 23", "Ride to floor 22", "Ride to floor 21", "Ride to floor 26 (key card)"])
	lift._pressed = 26
	lift.use(game)
	check("without one nobody rides there", not game._travelling and "key card" in game.thought.text)
	lift.shut()
	await until(func() -> bool: return lift.amount == 0.0)
	game.building.lift_at = 23
	_engine(24, false)
	_engine(26, true)
	game.inventory.pockets[0] = Item.new("key_card")
	lift.use(game)
	await until(func() -> bool: return lift.is_open(), 12.0)
	check("with it, it comes, and goes to floor 26 once that button is pressed", lift.is_open())
	lift._pressed = 26
	check("no word of a card then", lift.prompt() == "Ride to floor 26")
	lift.use(game)
	check("up to the north hall", await arrives("hall_26_north", 12.0) and absf(game.survivor.world_x - 805.0) < 30.0)
	await picture("top_lift")
	await _repaired()
	var door := game.level.get_node("To2602") as LockedDoor
	check("the card opens 2602 as well", door.prompt() == "Unlock it")
	door.use(game)
	check("and is not used up", not door.locked and game.inventory.has("key_card"))


func _engine(number: int, on: bool) -> void:
	if on:
		game.building.generator_of(number).start_for(game, Building.place(Building.GENERATORS[number][0]))
	else:
		game.building.generator_of(number).stop()


## The soldiers have repaired it: every floor reaches every other, floor 26 without a card.
func _repaired() -> void:
	var building := game.building
	var card: Item = game.inventory.pockets[0]
	game.inventory.pockets[0] = null
	building.lift_work = Building.LIFT_TAKES
	building.roof_open = true
	for number: int in Building.GENERATORS:
		_engine(number, true)
	game.building.clear_post(Building.POST_TAKES) # or it does not stop on 20
	for from: int in [25, 24, 23, 22, 21, 20, 26, Lift.ROOF]:
		await go(Building.short(Lift.FLOORS[from]), 400.0)
		var lift := game.level.get_node("LookLift") as Lift
		var offers := []
		while not lift._goes_to() in offers:
			offers.append(lift._goes_to())
			lift._press_next(game)
		offers.sort()
		check("from %s to every other floor" % Lift.floor_words(from), offers == [20, 21, 22, 23, 24, 25, 26, Lift.ROOF].filter(func(number: int) -> bool: return number != from) and offers.all(func(to: int) -> bool: return lift.runs(to) and not lift._wants_card(to)))
	await go("hallway", 571.0)
	for to: int in [26, Lift.ROOF, 26]:
		var lift := game.level.get_node("LookLift") as Lift
		lift.arrive()
		await wait(0.1)
		lift._pressed = to
		await press(KEY_E)
		check("rides to %s" % Lift.floor_words(to), await arrives(Building.short(Lift.FLOORS[to]), 12.0))
		if to == Lift.ROOF:
			await picture("top_roof_door")
			game.survivor.place(788.0)
			await wait(0.2)
			(game.level.get_node("RoofDoor") as RoofDoor).use(game)
			check("and from there out onto the roof", await arrives("roof"))
			await go("roof_access", 258.0)
	building.lift_work = 0.0
	building.roof_open = false
	game.inventory.pockets[0] = card


func _power() -> void:
	await go("hall_26_north", 429.0)
	var box := game.level.get_node("JunctionBox") as JunctionBox
	check("no plug up there", not box.plug and not game.level.power)
	await go("apt_2602", 1300.0)
	check("2602 has its own battery", game.level.power)
	await go("apt_2603", 1300.0)
	check("2603 does not", not game.level.power)


func _things() -> void:
	await go("apt_2603", 1290.0)
	game.inventory.hands = [null, null]
	game.inventory.pockets = [Item.new("goggles"), Item.new("trauma_kit"), Item.new("power_driver"), null]
	await picture("top_dark")
	await press(KEY_N)
	await wait(1.0)
	check("goggles go on with N", game.goggles.is_on(game) and game.goggles.strength == 1.0)
	await picture("top_goggles")
	var full: float = game.goggles.item(game).charge
	await wait(1.0)
	check("they eat batteries", game.goggles.item(game).charge < full)
	check("and nothing can see them", not game._is_lit())
	await press(KEY_N)
	await wait(0.6)
	check("and off again", game.goggles.strength == 0.0)
	var wound := game.body.hurt("left_arm", "deep")
	for step in wound.steps().duplicate():
		game.body.treat(wound, step, game.inventory)
	check("the surgeon's kit treats a deep wound alone (%d left)" % game.inventory.find("trauma_kit").sips, wound.is_treated() and not wound.rag and game.inventory.find("trauma_kit").sips == 5)
	game.survivor.place(1690.0)
	var vent := game.level.get_node("Vent1") as Vent
	vent.use(game)
	await key(KEY_E, true)
	check("the cordless one takes a few seconds for a grille", await until(func() -> bool: return vent.is_off(), 6.5))
	await key(KEY_E, false)
	check("slippers are quiet, the pack has twenty cells", Item.WEARS.slippers.steps < 0.7 and Item.new("trek_pack").inside.size() == 20)
	game.inventory.worn[Item.SLOTS.find("shoes")] = Item.new("slippers")
	game.inventory.worn[Item.SLOTS.find("bag")] = Item.new("trek_pack")
	game.inventory.clothes_changed.emit()
	await press(KEY_TAB)
	await wait(0.6)
	await picture("top_bag")
	await press(KEY_TAB)
	await go("apt_2602_up", 1050.0)
	var steel := game.level.get_children().filter(func(node: Node) -> bool: return node is SideDoor and node.locked)
	check("the quiet room is locked", steel.size() == 1)


func _roof() -> void:
	game.building.hook_up = true # see dev/roofway for how that comes about
	game.building.roof_open = true
	await go("roof_access", 780.0)
	(game.level.get_node("RoofDoor") as RoofDoor).use(game)
	check("out onto the roof", await arrives("roof") and game.level.outdoors)
	game.water_works = false
	game.inventory.pockets[3] = Item.new("bottle")
	var tap := game.level.get_node("Tap1") as Faucet
	game.survivor.place(430.0)
	tap.second_use(game)
	check("the tank fills bottles without the mains", await until(func() -> bool: return game.inventory.has("water"), 5.0))
	game.water_works = true
	check("the mimic can come up there too", not game.building.route(Building.place("hall_26_west"), 600.0, Building.place("roof"), 900.0).is_empty())
	check("the map puts it at the stairs", MapPage.you_are(game)[0] == 26)


func _mimic() -> void:
	var mimic := game.mimic
	game.building.chained = true
	await go("apt_2601", 1300.0)
	mimic.state = Mimic.State.ROAM
	mimic.place = Building.place("hall_25_west")
	mimic.x = 600.0
	mimic.unrest = 0.99
	mimic._be_bothered(Building.place("apt_2601"), 1300.0, 1.0, true)
	check("with the chain on, noise up here only brings it to the stairs below", mimic.heard_in == Building.place("stairs_25") and mimic._floor == 25)
	game.building.chained = false
	mimic.unrest = 0.99
	mimic._be_bothered(Building.place("apt_2601"), 1300.0, 1.0, true)
	check("with it off, it comes up", mimic._floor == 26)
	mimic.place = Building.place("apt_2601_up")
	mimic.x = 700.0
	for i in 30:
		mimic.state = Mimic.State.ROAM
		mimic._looks = 0
		mimic._next_walk()
	check("it finds its way out of an upper storey", game.building.knows(mimic._goal_in))
	mimic.come_near(Building.place("apt_2602_up"), 500.0)
	check("and can wait outside while somebody sleeps upstairs", mimic.place == Building.place("hall_26_north"))
	mimic.place = Building.place("hall_26_north")
	mimic.x = 700.0
	mimic._floor = 26
	mimic._visit = 60.0
	mimic.set_process(true)
	await go("apt_2603", 1300.0)
	await wait(6.0)
	check("and walks about there", game.building.knows(mimic.place))
	mimic.state = Mimic.State.AWAY
	mimic.set_process(false)


func _map_and_save() -> void:
	await go("apt_2601_up", 700.0)
	check("the map shows it in 2601", MapPage.you_are(game)[0] == 26 and MapPage.you_are(game)[1] == MapPage.room_at(26, "apt_2601").get_center())
	check("the map goes down floor by floor and back to the top", _floors() == [25, 24, 26])
	var card := Item.new("key_card")
	game.inventory.pockets[3] = card
	var kept: Dictionary = SaveGame.collect(game)
	SaveGame.write(game)
	kept = SaveGame.read()
	check("a save knows about the chain and the storey", kept.chained == false and kept.place == Building.place("apt_2601_up"))
	game.building.chained = true
	SaveGame.apply(game, kept)
	await wait(0.6)
	check("and gives it back", not game.building.chained and here() == "apt_2601_up" and game.inventory.has("key_card") and game.inventory.wearing("shoes").id == "slippers")


func _floors() -> Array:
	var page := PhonePage.new(Item.new("phone"))
	page.app = "Map"
	page.map_floor = 26
	var seen := []
	for number: int in [25, 24, 26]:
		page.click(page.buttons()["floor %d" % number].get_center())
		seen.append(page.map_floor)
	return seen
