extends "res://dev/father.gd"
## Development only: the ways into flats: a pick that is good for one front door, steel doors with their cards, thin walls,
## and hiding behind furniture. Give a folder for pictures, and the name of one part to run only that.


func _ready() -> void:
	seed(9)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.hour = 14.0
	await wait(0.4)
	game.mimic.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part in ["doors", "walls", "cover", "look"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _front(hall: String, number: String) -> LockedDoor:
	return game.place_called(Building.place(hall)).get_node("To" + number) as LockedDoor


func _doors() -> void:
	game.inventory.pockets.fill(null)
	for hall: String in ["hall_25_west", "hall_25_south", "hall_24_west", "hall_26_north"]: # its lock is made on entering
		await go(hall, 300.0)
	var plain := _front("hall_25_west", "2501")
	check("a front door has a keyhole", plain.lock.pins == LockedDoor.FRONT_PINS and not plain.is_bolted())
	game.inventory.in_bag()[0] = Item.new("lockpick")
	check("but is too fine for an ordinary eye", plain.prompt() == "Try the door")
	Stats.levels.perception = 3
	check("a pick works on it", plain.prompt() == "Pick the lock")
	var steel := []
	for room: String in Building.ROOMS:
		if not Building.is_fortified(room):
			continue
		await go(Building.ROOMS[room][1], Building.ROOMS[room][2])
		var door := _front(Building.ROOMS[room][1], Building.ROOMS[room][0])
		steel.append(Building.ROOMS[room][0])
		check("%s is steel: no pick, no kick" % room, door.is_bolted() and door.lock.pins == 0 and door.sturdy == 0 and door.prompt() == "Try the door" and door.second_prompt() != "Kick")
		var card := Item.new("keycard:" + room)
		game.inventory.pockets[0] = card
		check("but its card opens it (%s)" % door.prompt(), door.prompt() == "Unlock it")
		game.inventory.pockets[0] = null
	print("      steel: ", steel)
	await go("hall_25_south", 676.0)
	var suitcase := game.place_called(Building.place("hall_25_south")).get_node("Suitcase") as Stash
	check("the card of 2508 is in the suitcase", suitcase.items.any(func(item: Item) -> bool: return item != null and item.id == "keycard" and item.room == "apt_2508"))
	await go("apt_2603", 600.0)
	var bar := game.place_called(Building.place("apt_2603")).get_node("Stash4") as Stash
	check("the card of 2606 is behind the bar next door", bar.items.any(func(item: Item) -> bool: return item != null and item.id == "keycard" and item.room == "apt_2606"))
	await go("hall_25_south", 676.0)
	await light_floor()
	await picture("entry_ellen")
	await go("hall_25_west", 889.0)
	await press(KEY_E)
	await until(func() -> bool: return _panel() != null and _panel()._began)
	check("E begins", _panel() != null)
	while plain.lock.pins_set < plain.lock.pins - 1:
		plain.lock.pins_set += 1
	_panel().height = plain.lock.sets_at[plain.lock.pins_set]
	for i in 60:
		if _panel() == null or plain.lock.pins_set == plain.lock.pins:
			break
		_panel().height = plain.lock.sets_at[plain.lock.pins_set]
		_panel()._try_pin(0.05)
	check("it opens, and the pick is used up", not plain.locked and not game.inventory.has("lockpick"))


func _panel() -> Lockpick:
	for node in game.get_children():
		if node is Lockpick and not node._leaving:
			return node
	return null


func until(done: Callable, most := 6.0) -> bool:
	var past := 0.0
	while past < most:
		if done.call():
			return true
		await wait(0.05)
		past += 0.05
	return false


func _walls() -> void:
	game.inventory.in_bag()[0] = Item.new("crowbar")
	var n := 0
	for pair: Array in ThinWalls.BETWEEN:
		for i in 2:
			var here: String = pair[i]
			var wall := game.place_called(Building.place(here)).get_node_or_null("Thin_" + pair[1 - i]) as WeakWall
			if wall == null:
				check("no thin wall between %s and %s only where one is steel" % pair, pair.any(func(room: String) -> bool: return Building.is_fortified(room)))
				continue
			if i == 0:
				wall.open_up()
				(game.place_called(wall.twin_place).get_node(wall.twin_name) as WeakWall).open_up()
				check("through the wall from %s to %s" % pair, not game.building.route(Building.place(pair[0]), wall.position.x, Building.place(pair[1]), 300.0).is_empty() and game.building.way_to(Building.place(pair[0]), Building.place(pair[1])) != [])
			await go(here, wall.position.x + 60.0)
			await light_floor()
			await picture("wall_%02d_%s" % [n, here])
			n += 1


func _look() -> void:
	game.building.live[24] = false
	game._mind_power()
	for room: String in ["office_apartment", "apt_2408", "apt_2501", "apt_2502", "apt_2301", "apt_2306"]:
		await go(room, 900.0)
		for node in game.level.get_children():
			if not node is Sprite2D or not node.visible or Cover.words_for(Hauling.picture_of(node)) == "":
				continue
			await stand(Hauling.box_of(node).get_center().x - 40.0)
			Cover.begin(game, node)
			await wait(1.7)
			await light_floor()
			await picture("under_%s_%s" % [Hauling.picture_of(node), room])
			if game.cover:
				game.cover.end(true)
			await wait(0.4)


func _cover() -> void:
	game.building.live[24] = false
	game._mind_power()
	await go("apt_2408", 900.0)
	var sofa := game.level.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and Hauling.picture_of(node) in Cover.BEHIND)[0] as Sprite2D
	await stand(Hauling.box_of(sofa).get_center().x - 60.0)
	Cover.begin(game, sofa)
	await wait(1.6)
	check("down behind the sofa", game.cover != null and game.cover.hides())
	await light_floor()
	await picture("entry_cover")
	var found := 0
	for i in 40:
		var m := put("apt_2408", game.survivor.world_x + 80.0)
		game.cover._passed = false
		m.state = Mimic.State.ROAM
		m._since_seen = 100.0
		m.roused = 0.0
		m._feel(0.05)
		found += 1 if m.state in [Mimic.State.HUNT, Mimic.State.GRAB] or m.roused >= 1.0 else 0
		if game.is_seized() or game.cover == null:
			break
	check("it is found often, but not always (%d of 40)" % found, found > 8 and found < 34)
	game.mimic.leave()
	var e := InputEventKey.new()
	e.physical_keycode = KEY_D
	e.pressed = true
	Input.parse_input_event(e)
	await until(func() -> bool: return game.cover == null)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	check("walking off ends it", game.cover == null and sofa.z_index == 0)
