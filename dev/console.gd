extends "res://dev/points.gd"
## Development only: the test console, opened and used with real clicks. After `--`: the folder for pictures, and 1 or 2 for half of it, or search.

var c: TestConsole


func _ready() -> void:
	SaveGame.file = "user://console_test.save"
	Settings.developer_keys = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = load("res://scenes/main.tscn").instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	c = game.console
	var part := OS.get_cmdline_user_args()[-1]
	if part == "search":
		await _searches()
	elif part != "2":
		await _opens()
		await _runs_or_stands()
		await _commands()
		await _searches()
	if part != "1" and part != "search":
		await hit(TestConsole.button())
		if not c.is_open():
			await hit(TestConsole.button())
		await _others()
	print("WRONG in total: %d" % bad)
	get_tree().paused = false
	get_tree().quit()


func until(what: Callable, seconds: float) -> bool:
	while not what.call() and seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return what.call()


func hit(at: Rect2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at.get_center() * BagScreen.zoom_for(game.size)
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func tap(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


## Clicks the command with these words, on its own page.
func use(topic: String, words: String, nth := 0) -> void:
	await hit(c.tab(TestConsole.TOPICS.find(topic)))
	for i in c._all[topic].size():
		if c._all[topic][i].words == words:
			if nth == 0:
				c._scroll = maxi(0, i / c._columns() - TestConsole.SHOWS + 1)
				await hit(c.row(i))
				for frame in 6:
					await get_tree().process_frame
				return
			nth -= 1
	check("there is '%s'" % words, false)


func _opens() -> void:
	var x := game.survivor.world_x
	var place := game.level
	check("the button is there", c.visible and not c.is_open())
	await hit(TestConsole.button())
	check("a click opens it, and the game stands still", c.is_open() and get_tree().paused)
	await picture("console_time")
	await hit(TestConsole.button())
	check("another closes it", not c.is_open() and not get_tree().paused)
	await wait(0.5)
	check("the survivor did not go there", absf(game.survivor.world_x - x) < 1.0 and game.level == place and game._goal == null)
	await tap(KEY_QUOTELEFT)
	check("so does the key left of 1", c.is_open())
	await tap(KEY_ESCAPE)
	check("Esc closes it, and not into the menu", not c.is_open() and not game.menu.visible)


func _runs_or_stands() -> void:
	await hit(TestConsole.button())
	var hour := game.clock.hour
	await wait(0.5)
	check("no time passes", game.clock.hour == hour)
	await hit(c.one_second())
	await wait(1.4)
	check("one second on, and it stands again", game.clock.hour > hour and get_tree().paused)
	await hit(c.time_switch())
	hour = game.clock.hour
	await wait(0.5)
	check("switched, the game goes on with it open", c.is_open() and not get_tree().paused and game.clock.hour > hour)
	await hit(TestConsole.button())
	await hit(TestConsole.button())
	check("and it remembers that", c.is_open() and not get_tree().paused)
	await hit(c.time_switch())
	check("and back", get_tree().paused)


func _commands() -> void:
	await use("Time", "Evening, 17:54")
	check("evening", absf(game.clock.hour - 17.9) < 0.1 and get_tree().paused)
	await use("Time", "Go to day 14")
	check("day 14", game.clock.day == 14)
	await use("Time", "Clock stands still")
	check("the clock can stand by itself", not game.clock.running)
	await use("Time", "Clock stands still")
	await use("Body", "Hungry")
	check("hungry", game.needs.levels.food < 0.15)
	await use("Body", "Fill all needs")
	check("all full", game.needs.levels.values().min() > 0.98)
	await use("Body", "Get hurt somewhere")
	check("hurt", game.body.injuries.size() == 1)
	await picture("console_body")
	await use("Body", "Heal every injury")
	check("healed", game.body.injuries.is_empty())
	await use("Monster", "Bring it near")
	check("the mimic is near (%s)" % game.mimic.place, game.mimic.state != Mimic.State.AWAY)
	await use("Monster", "Watch it")
	check("and can be watched", game.spectator.whom == 1)
	await picture("console_monster")
	await use("Monster", "Watch it")
	check("until I say so", not game.spectator.is_on())
	await use("Monster", "Call it, or send off")
	check("away", game.mimic.state == Mimic.State.AWAY)
	await use("Items", "Crowbar")
	check("a crowbar, in hand or on the floor", game.inventory.has("crowbar") or Stash.heap_at(game.level, game.survivor.world_x, 18.0).items.any(func(item: Item) -> bool: return item and item.id == "crowbar"))
	await picture("console_items")
	await use("Places", "Roof")
	check("on the roof, with the console still open", Building.short(game.level.scene_file_path) == "roof" and c.is_open() and get_tree().paused)
	await picture("console_places")
	await use("Building", "Way up to the roof open")
	check("the way up is open", c._is_way_open())
	await use("Building", "Way up to the roof open")
	check("and shut", not c._is_way_open())
	await picture("console_building")


func type(words: String) -> void:
	for letter in words:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
			e.unicode = letter.unicode_at(0) if down else 0
			e.pressed = down
			Input.parse_input_event(e)
			await get_tree().process_frame


func found() -> Array:
	return c._shown().map(func(one: Dictionary) -> String: return one.words)


func has(id: String) -> bool:
	return game.inventory.has(id) or Stash.heap_at(game.level, game.survivor.world_x, 18.0).items.any(func(item: Item) -> bool: return item and item.id == id)


func _searches() -> void:
	c.close()
	await go("office_apartment", 900.0)
	c.open()
	await hit(c.tab(0))
	check("no search on other pages", not c.is_typing())
	await hit(c.search_box())
	check("a click on the box goes to the items", c.topic == "Items" and c.is_typing())
	var all := c._shown().size()
	await type("kni")
	print("      kni: %s" % [found()])
	check("part of a name finds it", "Chef's knife" in found() and found().size() < all)
	await tap(KEY_ENTER)
	for i in 6:
		await get_tree().process_frame
	check("Enter takes the first", has(Item.ALL.keys().filter(func(id: String) -> bool: return Item.ALL[id].name == found()[0])[0]))
	await tap(KEY_ESCAPE)
	check("Esc clears it, the console stays", c.is_open() and c._shown().size() == all)
	await type("shoes")
	check("so does where it is worn", "Sneakers" in found() and found()[0] != "Sneakers")
	await picture("console_search")
	var second: String = found()[1]
	await hit(c.row(1))
	for i in 6:
		await get_tree().process_frame
	check("a click takes the one that it is on (%s)" % c._told, c._told.begins_with(second) and c.is_typing())
	await tap(KEY_BACKSPACE)
	check("Backspace", c._search == "shoe")
	await tap(KEY_ESCAPE)
	await type("zzz")
	check("nothing fits", found().is_empty())
	await picture("console_search_none")
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	await type("keycard")
	check("the keycard of this flat", "Keycard of this flat" in found())
	await tap(KEY_ESCAPE)
	if TestConsole.stops:
		await hit(c.time_switch())
	var x := game.survivor.world_x
	var hour := game.clock.hour
	var power := game.level.power
	var e := InputEventKey.new()
	for key: Key in [KEY_D, KEY_T]: # held down, as somebody walking would
		e = InputEventKey.new()
		e.physical_keycode = key
		e.unicode = key + 32
		e.pressed = true
		Input.parse_input_event(e)
	await type("j p")
	await wait(0.6)
	check("while typing, the game does not get the keys", c._search == "dtj p" and absf(game.survivor.world_x - x) < 1.0 and game.clock.hour - hour < 0.2 and game.level.power == power and not game.computer.visible and c.is_open())
	c._pointer = Vector2(-1, -1)
	var outside := Rect2(TestConsole.AT + Vector2(TestConsole.WIDE + 20.0, 60.0), Vector2(2, 2))
	await hit(outside)
	await wait(0.4)
	check("a click into the game gives them back", not c.is_typing() and game.survivor.world_x > x + 1.0)
	for key: Key in [KEY_D, KEY_T]:
		e = InputEventKey.new()
		e.physical_keycode = key
		Input.parse_input_event(e)
	await tap(KEY_ESCAPE)
	check("then Esc closes the console", not c.is_open())
	c.open()
	await hit(c.time_switch())


func _others() -> void:
	await use("Time", "Go to day 5")
	await use("Time", "Morning, 08:18")
	await use("Soldiers", "Helicopter lands")
	await hit(c.time_switch())
	Engine.time_scale = 4.0
	check("the helicopter lands on any day, with both soldiers", await until(func() -> bool: return game.flight.is_landed() and game.squad.is_out(), 40.0))
	Engine.time_scale = 1.0
	await picture("console_soldiers")
	await go("office_apartment", 900.0) # else they want to see an ID first
	await use("Soldiers", "They come down now")
	Engine.time_scale = 4.0
	check("and they come down", await until(func() -> bool: return game.squad.task == Squad.Task.SEARCH, 40.0))
	Engine.time_scale = 1.0
	await use("Soldiers", "They believe me")
	check("they believe me", game.squad.is_cleared())
	await use("Soldiers", "Checkpoint on 25 stands")
	check("a checkpoint at once", game.building.checkpoint and game.squad.task == Squad.Task.CHECKPOINT)
	await use("Soldiers", "Blood was taken")
	check("blood in the box", game.squad.screening.stage == Screening.Stage.WAITS)
	await use("Soldiers", "Handcuffs, up we go")
	check("handcuffs", game.survivor.bound and game.squad.task == Squad.Task.ESCORT and game.level.scene_file_path == Building.place("hallway"))
	await picture("console_army")
	await use("Soldiers", "Handcuffs off")
	await use("Soldiers", "Rynn is dead")
	check("one of them dead", game.squad.men.size() == 1)
	await use("Soldiers", "Rynn is dead")
	check("and back", game.squad.men.size() == 2)
	await use("Soldiers", "Steal it, and crash")
	var flight := game.get_children().filter(func(node: Node) -> bool: return node is StolenFlight)
	check("the stolen helicopter", flight.size() == 1 and not c.is_open())
	if flight:
		flight[0].free()
	get_tree().paused = false
	c.open()
	await use("Events", TestConsole.EVENTS.false_knock)
	check("an event can be switched off", not game.factions.event("false_knock").on)
	await picture("console_events")
	await use("Events", "Explosion, water fails")
	check("the water fails", await until(func() -> bool: return not game.water_works, 15.0))
	await use("Events", "Power and water back")
	check("and comes back", game.water_works and game.building.live[25])
	# every other command, once
	game.squad._go(Squad.Task.POST)
	var failed := 0
	for topic: String in ["Time", "Body", "Monster", "Soldiers", "People", "Events", "Building", "Careers", "Places", "Items"]:
		for command: Dictionary in c._all[topic]:
			if command.words.begins_with("New: ") or command.words.begins_with("Steal it") or command.words == "Map maker": # that would throw this away, or end it
				continue
			c.run(command)
			if command.state.is_valid() and not command.state.call() is String:
				failed += 1
		await get_tree().process_frame
	check("every command runs", failed == 0)
	Settings.developer_keys = false
	await wait(0.2)
	check("without debug mode there is no button", not c.visible and not get_tree().paused)
	Settings.developer_keys = true
