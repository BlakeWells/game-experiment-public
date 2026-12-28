extends "res://dev/flats.gd"
## Development only: keycards, broken locks, bolts on inner doors, barricades of junk, alarms, pills, masks and waking
## up after death. After `--`: the folder for pictures, and 1 to 3 for one part only.
const TO := "user://doors_test.save"

func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.4)
	var part: String = (Array(OS.get_cmdline_user_args()) + ["", ""])[1]
	if part in ["", "1"]:
		await cards()
	if part in ["", "2"]:
		await inside()
	if part in ["", "3"]:
		await body()
	print("WRONG in total: ", bad)
	get_tree().quit()

func go(room: String) -> void:
	game._show(Building.place(room))
	await get_tree().process_frame

func at(called: String) -> Interactable:
	var node := game.level.get_node(called) as Interactable
	await stand(node.position.x)
	return node

func cards() -> void:
	var bolted: Dictionary = game.building.bolted
	bolted.clear()
	check("the own card is in a pocket", game.inventory.has_card("office_apartment"))
	await go("hallway")
	var home := await at("ToApartment") as RoomDoor
	check("the own door can be locked from outside", home.second_prompt() == "Lock the door")
	home.second_use(game)
	check("and is locked", game.is_locked("office_apartment"))
	var card: Item = game.inventory.find("keycard")
	game.inventory.lose("keycard")
	check("without the card there is only a kick", home.second_prompt() == "Kick")
	home.use(game)
	await wait(0.3)
	check("and no way in", game.level.scene_file_path == Building.place("hallway"))
	game.inventory.take([card], 0)
	home.second_use(game)
	check("with it the lock turns back", not game.is_locked("office_apartment"))
	var next := await at("To2504") as RoomDoor
	check("the neighbour's door needs another card", next.second_prompt() != "Lock the door")
	game.inventory.take([Item.new("keycard:apt_2504")], 0)
	check("which locks it", next.second_prompt() == "Lock the door")
	await go("hall_25_west")
	var shut := await at("To2502") as LockedDoor
	game.inventory.hands[0] = Item.new("lockpick")
	check("a lockpick opens a front door as well", shut.prompt() == "Pick the lock")
	game.inventory.hands[1] = Item.new("keycard:apt_2502")
	check("its card does", shut.prompt() == "Unlock it")
	shut.use(game)
	check("it is open, and the card is kept", not shut.locked and game.inventory.has_card("apt_2502"))
	var other := await at("To2501") as LockedDoor
	for i in 12:
		if other.locked:
			other._land(game)
	check("kicks break the lock", not other.locked and game.building.doors[Building.place("apt_2501")] == 0)
	game.inventory.hands[1] = Item.new("keycard:apt_2501")
	check("and then no card locks it again", not other.second_prompt() in ["Lock the door", "Unlock the door"])
	var old := SaveGame.items_from([{id = "key_2506", inside = []}], 1)
	check("an old key is a card now", old[0].id == "keycard" and old[0].room == "apt_2506")
	for room: String in Extras.CARDS:
		var stash := game.place_called(Building.place(Extras.CARDS[room][0])).get_node_or_null(Extras.card_in(room)) as Stash
		check("the card of %s lies somewhere" % room, stash != null and "keycard:" + room in stash.holds)
	check("the manager has that of 2401", "key_2401" in (game.place_called(Building.place("apt_2506")).get_node("Stash3") as Stash).holds)

func inside() -> void:
	await go("apt_2504")
	var door := game.level.get_node("InnerDoor2") as SideDoor
	door.is_open = false
	door.amount = 0.0
	await stand(door.middle() - 40.0)
	check("from the bedroom it has a bolt", door.second_prompt() == "Lock it")
	door.second_use(game)
	check("which is shut", door.bolted and door.second_prompt() == "Unlock it")
	await picture("bolt")
	await stand(door.middle() + 40.0)
	check("from the other side there is only a kick", door.second_prompt() == "Kick")
	door.use(game)
	check("and it stays shut", door.bolted and not door.is_open)
	var kept := SaveGame.keep_place(game.level)
	check("it is saved", kept.things["InnerDoor2"].bolted == true)
	door.break_open()
	check("broken in, it has none", not door.bolted and not door._has_bolt())
	await go("apt_2408")
	check("2408 can be blocked too", game.level.get_node("ToHallway/Barricade") is Barricade)
	var way := await at("ToHallway") as RoomDoor
	check("with junk", way.second_prompt() == "Block it with junk")
	game.survivor.let_go()
	way.second_use(game)
	var boards := way.barricade()
	Engine.time_scale = 3.0
	await until(boards.is_up, 14.0)
	Engine.time_scale = 1.0
	check("it stands", boards.is_up() and boards.makeshift and way.second_prompt() == "Clear the door")
	check("and the broken door is shut for it", game.is_locked("apt_2408") and game.mimic._door_between(Building.place("hall_24_south"), Building.place("apt_2408")) != "")
	await picture("junk")
	var blows := 0
	while boards.is_up() and blows < 60:
		boards.pound(Mimic.BLOW * 60.0 / game.clock.seconds_per_hour)
		blows += 1
	check("it takes %d blows" % blows, blows > 8 and blows < 20)
	game.survivor.let_go()
	await go("apt_2602")
	var panel := await at("AlarmPanel") as AlarmPanel
	await picture("alarm")
	check("an alarm hangs beside the door", panel.prompt() == "Set off the alarm")
	panel.use(game)
	await wait(1.6)
	check("it rings", game.alarms.ringing.has("apt_2602") and panel.prompt() == "Stop the alarm")
	panel.use(game)
	check("and stops", not game.alarms.ringing.has("apt_2602") and not game.alarms.can_ring("apt_2602"))
	await go("hall_26_west")
	var rich := await at("To2601") as LockedDoor
	for i in 40:
		if rich.locked:
			rich._land(game)
	check("a broken lock sets one off", game.alarms.ringing.has("apt_2601"))

func body() -> void:
	var needs := game.needs
	needs.levels.health = 0.9
	await go("apt_2408")
	await stand(1000.0)
	var before: float = needs.levels.health
	await wait(2.0)
	var bare: float = before - needs.levels.health
	check("the air in 2408 takes health", bare > 0.01)
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	before = needs.levels.health
	await wait(2.0)
	check("a mask keeps most of it out", before - needs.levels.health < bare * 0.4)
	var gas := Item.new("gas_mask")
	gas.air = 0.001
	game.inventory.worn[Item.SLOTS.find("face")] = gas
	game.inventory.hands[0] = Item.new("filter")
	await wait(1.0)
	check("a gas mask takes the next filter", gas.air > 0.9 and not game.inventory.has("filter"))
	await picture("toxic")
	var copy: Item = SaveGame.items_from(SaveGame.items_of([gas]), 1)[0]
	check("what is left of it is saved", is_equal_approx(copy.air, gas.air))
	game._show(Game.APARTMENT)
	await stand(900.0)
	game.bag_screen.open()
	await wait(0.4)
	await picture("bag_face")
	check("nine things to wear", game.bag_screen.spots().filter(func(s: Array) -> bool: return s[2] == Inventory.WORN).size() == 9)
	for id: String in ["painkillers", "beta_blockers", "sleeping_pills"]:
		game.inventory.hands[0] = Item.new(id)
		var had: int = game.inventory.hands[0].sips
		game.bag_screen._use_up([game.inventory.hands, 0])
		check(id + " are used one by one", game.inventory.hands[0].sips == had - 1)
	check("painkillers numb", game.body.numb_for > 5.0)
	game.bag_screen.close()
	needs.drowsy = 0.3
	var then := game.traces.now()
	await until(func() -> bool: return game._travelling, 2.0)
	await until(func() -> bool: return not game._travelling, 8.0)
	check("a sleeping pill puts one to sleep", game.traces.now() - then > 4.0 and needs.drowsy == 0.0)
	await go("hallway")
	await stand(700.0)
	needs.levels.health = 0.9
	then = game.traces.now()
	game._die()
	await until(func() -> bool: return not game._dying and not game._travelling, 10.0)
	check("after death one wakes up at home, hours later", game.level.scene_file_path == Game.APARTMENT and game.traces.now() - then > 7.0)
	check("and worse off", needs.levels.health < 0.55 and game.body.injuries.size() >= 2)
