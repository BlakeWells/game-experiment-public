extends "res://dev/hunted.gd"
## Development only: what can be made by hand, the map on the phone, alarm clocks, the spark boxes and the radio
## that turns itself on. After `--`: the folder for pictures.

var bag: BagScreen


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.5)
	bag = game.bag_screen
	await _crafting()
	await _map()
	await _alarms()
	await _boxes()
	await _radio()
	await _sleep()
	await _doors()
	await _habits()
	print("WRONG in total: ", bad)
	get_tree().quit()


func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = bag.on_screen(at)
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.08)


func empty() -> void:
	for place: Array in [game.inventory.pockets, game.inventory.hands, game.inventory.in_bag()]:
		place.fill(null)


func _crafting() -> void:
	game.survivor.place(900.0)
	empty()
	game.inventory.pockets[0] = Item.new("sheet")
	game.inventory.pockets[1] = Item.new("cloth")
	bag.open()
	await wait(0.3)
	await click(bag.buttons()["Craft"].get_center())
	check("the button opens what can be made", bag.page is CraftPage)
	var page := bag.page as CraftPage
	await picture("page_craft")
	check("a rope wants four strips, and there is one", page.count("cloth") == 1 and not page.can_make(2) and page.can_make(0))
	await click(page._row(0).get_center())
	await click(page._button().get_center())
	check("it takes a while", bag.is_busy())
	check("a sheet becomes three strips", await until(func() -> bool: return page.count("cloth") == 4 and page.count("sheet") == 0, 6.0))
	await click(page._row(2).get_center())
	await click(page._button().get_center())
	check("and four strips a rope", await until(func() -> bool: return game.inventory.has("sheet_rope") and page.count("cloth") == 0, 12.0))
	await click(page._cross().get_center())
	check("the cross closes it", bag.page == null)
	bag.close()


func _map() -> void:
	if not game.inventory.has("phone"):
		game.inventory.pockets[2] = Item.new("phone")
	for path: String in [Mimic.HALLWAY, Building.place("hall_25_west"), Building.place("apt_2504")]:
		game._show(path)
		await wait(0.2)
	game._show(Mimic.HALLWAY)
	game.survivor.place(840.0)
	await wait(0.3)
	bag.open()
	bag._open_phone(bag._carried("phone"))
	await wait(0.3)
	var phone := bag.page as PhonePage
	await click(phone.buttons()["Map"].get_center())
	check("the phone has a map", phone.app == "Map" and phone.map_floor == 25)
	await picture("page_map")
	check("it knows where the survivor was", game.visited.has("apt_2504") and not game.visited.has("apt_2508"))
	var cells := Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.ROOMS[room][1] in Building.HALLS[25]).map(func(room: String) -> Rect2: return MapPage.room_at(25, room))
	var apart := true
	for a in cells.size():
		apart = apart and Rect2(Vector2.ZERO, PhonePage.GLASS.size).encloses(cells[a])
		for b in a:
			apart = apart and not cells[a].intersects(cells[b])
	check("no two rooms lie on each other, and all are on the screen", apart)
	await click(phone.buttons()["floor 24"].get_center())
	check("and the other floor", phone.map_floor == 24)
	await picture("page_map_24")
	bag.close()


func _alarms() -> void:
	empty()
	var clock := Item.new("alarm_clock")
	game.inventory.pockets[0] = clock
	bag.open()
	bag._open_watch(clock)
	await wait(0.2)
	var page := bag.page as WatchPage
	await click(page.buttons()["timer"].get_center())
	await picture("page_clock")
	var left := fposmod(clock.alarm_at - game.clock.hour, 24.0) * 60.0
	check("one press sets it to five minutes (%.1f)" % left, clock.alarm_on and left > 4.0 and left <= 5.0)
	await click(page.buttons()["down"].get_center())
	check("and it stands on the floor", not game.inventory.has("alarm_clock") and Stash.heap_at(game.level, game.survivor.world_x).items.has(clock))
	bag.close()
	await picture("clock_stands")
	var m := game.mimic
	m.arrive()
	m.place = Building.place("hall_25_east")
	m.x = 200.0
	m.state = Mimic.State.LISTEN
	m._wait = 60.0
	m.sure = 0.0
	game._show(Mimic.APARTMENT) # out of sight, it runs on
	Engine.time_scale = 4.0
	check("it rings behind a closed door, and the mimic hears it there", await until(func() -> bool: return m.sure > 0.0, 30.0) and m.heard_in == Mimic.HALLWAY)
	Engine.time_scale = 1.0
	m.leave()
	clock.ringing = 0.0


func _boxes() -> void:
	check("no hall switch works in the beginning", Building.HALLS.values().all(func(halls: Array) -> bool: return halls.all(func(hall: String) -> bool:
		var one := game.place_called(Building.place(hall)).get_node("JunctionBox") as JunctionBox
		return one.broken and not one.plug)))
	game._show(Mimic.HALLWAY)
	var box := game.level.get_node("JunctionBox") as JunctionBox
	game.survivor.place(box.position.x)
	box.repair(game)
	await wait(0.3)
	check("a look tells its condition (%s)" % box.seen_as(), "The power is there" in box.seen_as())
	box.second_use(game)
	check("and what it feeds (%s)" % game.thought.text, not "2503" in game.thought.text and "2504" in game.thought.text)


func _radio() -> void:
	game._show(Mimic.APARTMENT)
	game.survivor.place(700.0)
	game._on_plug(true, Mimic.HALLWAY)
	game.level.set_power(true)
	var radio := game.level.get_node("Radio") as Radio
	var m := game.mimic
	m.leave()
	await wait(1.5)
	check("the radio at home is quiet", not radio.haunted)
	radio.use(game)
	m.arrive()
	m.place = Mimic.HALLWAY
	m.x = 500.0
	m._wait = 90.0
	m.state = Mimic.State.LISTEN
	m.sure = 0.0
	m.roused = 0.0
	check("with a mimic outside the door its dial turns red", await until(func() -> bool: return radio.haunted, 4.0))
	game.help.visible = false
	await picture("radio_haunted")
	m.place = Building.place("hall_24_south")
	check("and it goes quiet again", await until(func() -> bool: return not radio.haunted, 12.0))


func _sleep() -> void:
	game.mimic.leave()
	game._show(Mimic.APARTMENT)
	var bed := game.level.get_children().filter(func(n: Node) -> bool: return n is Bed)[0] as Bed
	game.survivor.place(bed.position.x)
	game.needs.levels.rest = 0.4
	empty()
	game.inventory.pockets[0] = Item.new("phone")
	var loud := []
	game.noise.connect(func(_at: Vector2, how: float) -> void: loud.append(how))
	bed.use(game)
	await wait(0.3)
	var page := bag.page as SleepPage
	check("the bed asks how long", page != null)
	await picture("page_sleep")
	await click(page.buttons()["hour -"].get_center())
	await click(page.buttons()["minute +"].get_center())
	var goal := page.wakes_at
	await click(page.buttons()["alarm"].get_center())
	check("an alarm wakes at the minute", await until(func() -> bool: return game.thought.text == "The alarm.", 8.0) and absf(game.clock.hour - goal) < 0.05)
	check("with a small sound (%s)" % [loud], loud == [SleepPage.LOUD])
	loud.clear()
	game.needs.levels.rest = 0.4
	var before := game.clock.hour
	bed.use(game)
	await wait(0.3)
	page = bag.page as SleepPage
	await click(page.buttons()["rest"].get_center())
	check("without one it takes as long as it takes", await until(func() -> bool: return "I slept" in game.thought.text, 8.0))
	var took := fposmod(game.clock.hour - before, 24.0)
	check("%.1f hours, by how tired, and without a sound" % took, took >= 0.6 * 9.0 * 0.69 and took <= 0.6 * 9.0 * 1.4 and loud.is_empty())
	game.needs.levels.rest = 0.95
	bed.use(game)
	check("nobody sleeps when rested", bag.page == null)


func _doors() -> void:
	var inside := game.level.get_node("ToHallway") as RoomDoor
	var bolted := game.building.bolted
	check("the own door is locked from the start", game.is_locked("office_apartment") and inside.second_prompt() == "Block it with junk")
	bolted.erase("office_apartment")
	check("unlocked, R locks it", not game.is_locked("office_apartment") and inside.second_prompt() == "Lock the door")
	inside.second_use(game)
	inside.use(game)
	check("leaving unlocks it", await until(func() -> bool: return game.level.scene_file_path == Mimic.HALLWAY and not game._travelling, 5.0) and not game.is_locked("office_apartment"))
	var outside := game.level.get_children().filter(func(n: Node) -> bool: return n is RoomDoor and n.leads_to == Mimic.APARTMENT)[0] as RoomDoor
	if not game.inventory.has_card("office_apartment"):
		game.inventory.hands[0] = Item.new("keycard:office_apartment")
	outside.second_use(game)
	check("the own card locks it from the hall", game.is_locked("office_apartment"))
	var other := game.level.get_children().filter(func(n: Node) -> bool: return n is RoomDoor and n.leads_to == Building.place("apt_2504"))[0] as RoomDoor
	check("another one cannot be locked from there", other.locks_room(game) == "")
	bolted["apt_2504"] = true
	other.use(game)
	check("and stays shut when locked from inside (%s)" % game.thought.text, "Locked" in game.thought.text and not game._travelling)
	bolted.erase("apt_2504")
	check("broken doors are never locked, picked ones only until then", not game.is_locked("apt_2406") and not game.is_locked("apt_2408") and game.is_locked("apt_2401"))


## An hour of the day that it sleeps through.
func _naps() -> float:
	for hour in range(9, 18):
		game.clock.hour = hour + 0.2
		if game.mimic.is_asleep_time():
			return hour + 0.2
	return 9.2


func _habits() -> void:
	var m := game.mimic
	empty()
	var phone := Item.new("phone")
	game.inventory.pockets[0] = phone
	m.arrive()
	for one: Array in [["apt_2406", _naps(), "asleep", "seen_asleep"], ["apt_2408", 12.3, "eating", "seen_eating"]]:
		game.clock.hour = one[1]
		game._show(Mimic.HALLWAY)
		m.settle()
		m.pass_hours(0.5) # after a nap at home it is where the clock says
		game._show(Building.place(one[0]))
		game.survivor.place(m.x - 200.0 if m.x > 600.0 else m.x + 200.0)
		game.survivor.facing = signf(m.x - game.survivor.world_x)
		await until(func() -> bool: return m.habit() == one[2], 6.0)
		check("at %s it is %s in %s (%s at %.0f)" % [WatchPage.clock_words(one[1]), one[2], one[0], Mimic.State.keys()[m.state], m.x], m.habit() == one[2] and m.place == Building.place(one[0]))
		game.survivor.place(m.x - 200.0 if m.x > 600.0 else m.x + 200.0)
		await until(func() -> bool: return phone.notes.any(func(n: Array) -> bool: return n[0] == "It was " + one[2]), 4.0)
		check("and the phone has it: %s" % [phone.notes.map(func(n: Array) -> String: return n[1].replace("\n", " "))], phone.notes.any(func(n: Array) -> bool: return n[0] == "It was " + one[2]))
		await picture(one[3])
	m.leave()
