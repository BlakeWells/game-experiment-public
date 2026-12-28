extends Node
## Development only: plays through the apartment with real key presses and checks what happens.
## Runs everything, or only the parts whose numbers follow after `--`. The parts do not need each other.
var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func press(k: Key, down: bool, letter := 0) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.unicode = letter
	e.pressed = down
	Input.parse_input_event(e)


## Waits for something to become true, for two seconds at most.
func until(ready: Callable) -> bool:
	var left := 2.0
	while not ready.call() and left > 0.0:
		left -= get_process_delta_time()
		await get_tree().process_frame
	return ready.call()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func hold(keys: Array, seconds: float) -> void:
	for k: Key in keys:
		press(k, true)
	await wait(seconds)
	for k: Key in keys:
		press(k, false)
	await get_tree().process_frame
	await get_tree().process_frame


func type(words: String) -> void:
	for c in words:
		press(OS.find_keycode_from_string(c), true, c.unicode_at(0))
		press(OS.find_keycode_from_string(c), false)
	await hold([KEY_ENTER], 0.05)


func at(x: float) -> void:
	game.survivor.place(x)
	await get_tree().process_frame
	await get_tree().process_frame
	# Until the camera has caught up, the panels move along and a drag would miss.
	var before := Vector2.INF
	while not before.is_equal_approx(game.screen.to_screen(game.survivor.position)):
		before = game.screen.to_screen(game.survivor.position)
		await get_tree().process_frame


## Clicks a spot of the inventory screen, or drags from it to another.
func click(from: Array, button := MOUSE_BUTTON_LEFT, to: Array = [], twice := false) -> void:
	var at_from := game.bag_screen.on_screen((from[3] as Rect2).get_center())
	var at_to := game.bag_screen.on_screen((to[3] as Rect2).get_center()) if to else at_from
	for step: Array in [[true, at_from], [false, at_to]]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = step[0]
		e.double_click = twice and step[0]
		e.position = step[1]
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func double_click(from: Array) -> void:
	await click(from, MOUSE_BUTTON_LEFT, [], true)


## Right-clicks an item and picks something from its wheel.
func pick(from: Array, words: String) -> void:
	await click(from, MOUSE_BUTTON_RIGHT)
	var to := game.bag_screen.wheel.spot_of(words)
	await click([null, 0, "", Rect2(to, Vector2.ZERO)])


## The first spot of a place, holding `id` or empty.
func spot(place: String, id := "") -> Array:
	for s: Array in game.bag_screen.spots():
		var item: Item = s[0][s[1]]
		if s[2] == place and (item.id if item else "") == id:
			return s
	return []


func worn(slot: String) -> String:
	var item := game.inventory.wearing(slot)
	return item.id if item else ""


## What the parts need from the ones before, when they run alone.
func wear_light() -> void:
	if worn("shoulder") == "":
		game.inventory.worn[Item.SLOTS.find("shoulder")] = game.inventory.pockets[0]
		game.inventory.pockets[0] = null
		game.inventory.clothes_changed.emit()


func raise_blinds() -> void:
	if not game.level.get_node("Blinds").raised:
		await at(1222.0)
		await hold([KEY_E], 0.05)


func roll(way: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = way
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	# Losing the focus to another window would let go of every key.
	get_window().unfocusable = true
	await wait(2.0)
	var parts := [_clothes, _needs, _rooms, _outside, _phone]
	var wanted := OS.get_cmdline_user_args()
	for i in parts.size():
		if wanted.is_empty() or str(i + 1) in wanted:
			await parts[i].call()
	print("WRONG in total: ", bad, "   fps without a graphics card: ", Engine.get_frames_per_second())
	get_tree().quit()


func _clothes() -> void:
	var s := game.survivor
	var x := s.world_x
	await hold([KEY_A], 1.0)
	var walked := x - s.world_x
	await wait(0.6)
	x = s.world_x
	await hold([KEY_A, KEY_SHIFT], 1.0)
	check("sprinting (%d px) is faster than walking (%d px)" % [x - s.world_x, walked], x - s.world_x > walked * 1.8)
	await wait(0.8)
	x = s.world_x
	await hold([KEY_A, KEY_CTRL], 1.0)
	check("sneaking is slow (%d px)" % (x - s.world_x), x - s.world_x < walked * 0.7 and x > s.world_x)
	await wait(0.6)
	check("stands up again", s.state == Survivor.State.IDLE)
	await hold([KEY_C], 0.05)
	await wait(0.4)
	check("C keeps crouching", s.state == Survivor.State.SNEAK)
	await hold([KEY_C], 0.05)
	await wait(0.4)

	var door: SideDoor = game.level.get_node("BathroomDoor")
	await at(280.0)
	await hold([KEY_A, KEY_SHIFT], 2.4)
	await wait(0.6)
	check("sprinting throws the bathroom door open", door.amount == 1.0)
	door.is_open = false
	await at(280.0)
	await wait(0.6)
	await hold([KEY_A], 1.6)
	check("closed bathroom door stops a walk at %d" % s.world_x, s.world_x > 200.0)
	await hold([KEY_E], 0.05)
	await wait(0.6)
	check("bathroom door opens (%d, %s, %s)" % [s.world_x, game._target.name if game._target else "", door.is_open], door.amount == 1.0)
	await hold([KEY_A], 2.0)
	check("walks into the bathroom to %d" % s.world_x, s.world_x < 160.0)
	await at(150.0)
	await hold([KEY_E], 0.05)
	await wait(0.6)
	check("bathroom door closes from inside", door.amount == 0.0)
	await hold([KEY_D], 1.0)
	check("and stops the survivor inside at %d" % s.world_x, s.world_x < 180.0)

	for item: Array in [[198.0, "BathroomLamp", false], [494.0, "WorkLamp", false], [1600.0, "CeilingLamp", false], [1340.0, "BedLamp", false], [650.0, "HoodLamp", true]]:
		await at(item[0])
		s.facing = 1.0
		await hold([KEY_E], 0.05)
		check("switch for %s" % item[1], game.level.get_node(item[1]).switched_on == item[2])
	await at(560.0)
	await hold([KEY_E], 0.05)
	check("fridge opens and lights up", game.level.get_node("FridgeGlow").switched_on)
	await at(1222.0)
	await hold([KEY_E], 0.05)
	check("blinds go up", game.level.get_node("Blinds").raised)
	await at(1390.0)
	(game.level.get_node("JacketPockets") as Stash).items.fill(null) # the pockets have their own check: dev/papers
	await hold([KEY_E], 0.05)
	check("looking at the jacket says something", game.thought.text != "")
	await hold([KEY_E], 0.05)
	await hold([KEY_E], 0.05)
	check("then it can be taken into a pocket, bag or hand", game.inventory.in_bag()[0] != null and game.inventory.in_bag()[0].id == "suit")

	# Clothes and carrying.
	var before := s.texture
	game._enter(Building.place("office_apartment_closet"), "InCloset1")
	await wait(0.3)
	await search(KEY_E)
	check("E searches the rack, and the bag can be opened beside it", game.bag_screen.visible and spot("here", "shirt") != [])
	x = s.world_x
	await hold([KEY_D], 0.4)
	check("the game goes on: walking while the inventory is open", s.world_x > x + 10.0 and spot("here", "shirt") != [])
	await click(spot("here", "shirt"), MOUSE_BUTTON_LEFT, spot("worn", "hoodie"))
	check("the work shirt is dragged onto the body", worn("top") == "shirt" and spot("here", "hoodie") != [])
	check("the survivor looks different", s.texture != before)
	await click(spot("here", "jeans"), MOUSE_BUTTON_LEFT, spot("worn", "slacks"))
	check("dragging swaps trousers", worn("trousers") == "jeans" and spot("here", "slacks") != [])
	await click(spot("here", "dress"), MOUSE_BUTTON_LEFT, spot("worn", "jeans"))
	check("shoes do not go on as trousers", worn("trousers") == "jeans" and spot("here", "dress") != [])
	await click(spot("here", "dress"), MOUSE_BUTTON_LEFT, spot("pockets"))
	check("nor in a pocket", spot("here", "dress") != [])
	await click(spot("worn", "bag"), MOUSE_BUTTON_LEFT, spot("here"))
	check("taking the satchel off takes its contents along", worn("bag") == "" and spot("here", "bag")[0][spot("here", "bag")[1]].inside[0].id == "suit" and game.inventory.in_bag() == [])
	await double_click(spot("here", "bag"))
	check("and putting it on brings them back", worn("bag") == "bag" and game.inventory.in_bag()[0].id == "suit")
	await hold([KEY_TAB], 0.05)
	check("Tab closes the inventory", not game.bag_screen.visible)
	game._enter(Game.APARTMENT, "Closet")
	await wait(0.3)
	await at(1329.0)
	await search(KEY_R)
	await wait(0.6) # the search takes a moment
	await click(spot("worn", "watch"), MOUSE_BUTTON_LEFT, spot("here"))
	check("no time on screen without the watch", await until(func() -> bool: return worn("watch") == "" and not game.watch_face.visible))
	await click(spot("here", "watch"), MOUSE_BUTTON_LEFT, game.bag_screen.spots()[6])
	check("and it is back with it", await until(func() -> bool: return worn("watch") == "watch" and game.watch_face.visible))
	await double_click(spot("here", "batteries"))
	check("batteries go in a pocket", spot("pockets", "batteries") != [])
	await hold([KEY_ESCAPE], 0.05)
	await hold([KEY_F], 0.05)
	check("no light while the flashlight is not worn", not game.flashlight.on)
	await search(KEY_R)
	var bag := game.bag_screen
	before = s.texture
	await pick(spot("pockets", "flashlight"), "Wear")
	check("the wheel puts the flashlight on the shoulder", worn("shoulder") == "flashlight" and bag.wheel == null and s.texture != before)
	var light := game.inventory.wearing("shoulder")
	light.charge = 0.4
	await pick(spot("worn", "flashlight"), "Inspect")
	check("Inspect shows the batteries", bag._inspected == light and "Batteries: 40%" in light.details())
	await click(spot("pockets"))
	check("a click closes it", bag._inspected == null and bag.visible)
	await click(spot("worn", "flashlight"), MOUSE_BUTTON_RIGHT)
	await click(spot("worn", "flashlight"), MOUSE_BUTTON_RIGHT)
	check("a second right-click closes the wheel", bag.wheel == null and worn("shoulder") == "flashlight")
	await pick(spot("pockets", "batteries"), "Combine")
	await click(spot("worn", "slacks") if worn("trousers") == "slacks" else spot("worn", "jeans"))
	check("batteries do not go with trousers", bag._message != "" and spot("pockets", "batteries") != [] and light.charge == 0.4)
	await pick(spot("pockets", "batteries"), "Combine")
	await click(spot("worn", "flashlight"))
	await hold([KEY_E], 5.5)
	check("batteries go in the flashlight and are used up", light.charge == 1.0 and not game.inventory.has("batteries"))
	await pick(spot("here", "bandage"), "Take")
	check("the wheel takes the bandage", game.inventory.has("bandage"))
	await pick(spot("pockets", "bandage"), "Put in")
	check("and puts it back", spot("here", "bandage") != [])
	await hold([KEY_ESCAPE], 0.05)
	await hold([KEY_F], 0.05)
	await wait(0.3)
	check("the light uses up its batteries", game.flashlight.on and light.charge < 1.0 and light.charge > 0.99)
	light.charge = 0.0001
	await wait(0.3)
	check("and goes out when they are empty", not game.flashlight.on and light.charge == 0.0)
	await hold([KEY_F], 0.05)
	check("empty batteries give no light", not game.flashlight.on)
	light.charge = 1.0
	await search(KEY_R)
	await hold([KEY_ESCAPE], 0.05)
	await at(700.0)
	await hold([KEY_TAB], 0.05)
	await click(spot("worn", "jacket"), MOUSE_BUTTON_LEFT, spot("here"))
	await hold([KEY_TAB], 0.05)
	var heaps := get_tree().get_nodes_in_group("heaps")
	check("the jacket lies on the floor", worn("jacket") == "" and heaps.size() == 1 and heaps[0].get_child_count() == 1)
	await at(760.0)
	await hold([KEY_TAB], 0.05)
	await hold([KEY_TAB], 0.05)
	check("looking without dropping leaves no heap", await until(func() -> bool: return get_tree().get_nodes_in_group("heaps").size() == 1))
	await at(700.0)
	await hold([KEY_E], 0.05)
	check("E picks it up again", await until(func() -> bool: return get_tree().get_nodes_in_group("heaps").is_empty() and game.inventory.has("jacket")))


func _needs() -> void:
	var s := game.survivor
	var x := s.world_x
	# Needs, taps, the toilet and sleep.
	var needs := game.needs
	needs.levels = {"health": 0.5, "blood": 1.0, "food": 0.2, "water": 0.2, "rest": 0.3, "sanity": 0.6}
	await wait(0.1)
	check("hunger and thirst can be felt", s.strength < 0.95 and s.wind < 0.85)
	await at(560.0)
	if not game.level.get_node("FridgeDoor").is_open:
		await hold([KEY_E], 0.05)
	await search(KEY_R)
	await pick(spot("here", "water"), "Take")
	await pick(spot("pockets", "water") if spot("pockets", "water") else spot("bag", "water"), "Drink")
	check("drinking takes a moment", game.bag_screen.is_busy() and game.inventory.has("water"))
	await wait(1.2)
	check("drinking leaves an empty bottle", needs.levels.water > 0.55 and game.inventory.has("bottle") and not game.inventory.has("water"))
	x = s.world_x
	await hold([KEY_A], 1.2)
	await wait(0.2)
	check("walking off leaves the fridge behind", s.world_x < x - 46.0 and not game.bag_screen.visible)
	await at(616.0)
	await hold([KEY_R], 0.05)
	await wait(2.9)
	check("R fills the bottle at the tap", game.inventory.has("water") and not game.inventory.has("bottle"))
	needs.levels.water = 0.2
	await hold([KEY_E], 0.05)
	await wait(0.9)
	await hold([KEY_A], 0.5)
	await wait(1.6)
	check("walking off early gives no water", needs.levels.water < 0.25 and s.is_free() and s.drank.get_connections().is_empty())
	await at(616.0)
	await hold([KEY_E], 0.05)
	await wait(4.4)
	check("E drinks from the tap", needs.levels.water > 0.45 and s.is_free())
	game.water_works = false
	await hold([KEY_E], 0.05)
	check("without pressure nothing comes out", needs.levels.water < 0.55 and s.is_free())
	game.water_works = true
	await at(-10.0)
	await hold([KEY_E], 0.05)
	await wait(2.0)
	check("the toilet flushes and is no need", game.thought.text == "At least that still works." and not needs.levels.has("toilet") and s.is_free())
	await at(1272.0)
	var hour_before := game.clock.hour + game.clock.day * 24.0
	needs.levels.rest = 0.1
	await hold([KEY_E], 0.05)
	await wait(0.2)
	var night := game.bag_screen.page as SleepPage
	await click([null, 0, "", night.buttons()["rest"]])
	await wait(4.2)
	check("sleeping gives rest and takes hours", needs.levels.rest > 0.7 and game.clock.hour + game.clock.day * 24.0 > hour_before + 5.5 and not game._travelling)
	game.clock.day = 1
	game.clock.hour = 21.5
	needs.levels = {"health": 1.0, "blood": 1.0, "food": 1.0, "water": 1.0, "rest": 1.0, "sanity": 0.3}

	await at(1329.0)
	await hold([KEY_R], 0.05)
	check("with a troubled mind a search takes longer", needs.slowness() > 1.05 and game.bag_screen.searched() and not game.bag_screen.is_known())
	await search(KEY_NONE)
	check("but not for ever", spot("here", "bandage") != [])
	await hold([KEY_TAB], 0.05)

	# Breath and hiding.
	press(KEY_Y, true)
	await wait(0.8)
	check("Y holds breath", s.state == Survivor.State.BREATH and s.breath < 1.0 and game.breath_bar.visible)
	press(KEY_Y, false)
	await wait(0.6)
	check("and lets go", s.state == Survivor.State.IDLE)
	s.breath = 0.02
	press(KEY_Y, true)
	await wait(1.0)
	check("running out forces a breath", s.winded and not s.holding_breath)
	press(KEY_Y, false)
	press(KEY_CTRL, true)
	s.breath = 1.0
	await wait(0.6)
	press(KEY_Y, true)
	await wait(0.4)
	check("works crouched", s.state == Survivor.State.LOW_BREATH)
	press(KEY_Y, false)
	press(KEY_CTRL, false)
	await wait(0.8)
	await at(1470.0)
	var closet: Closet = game.level.get_node("Closet")
	await hold([KEY_E], 0.05)
	await wait(1.6)
	check("E steps into the closet", game.level.scene_file_path == closet.leads_to and s.is_free())
	await hold([KEY_A], 0.6)
	await wait(0.4)
	await hold([KEY_E], 0.05)
	await wait(1.6)
	check("and out again", s.state == Survivor.State.IDLE and closet.amount == 0.0 and s.position.y == 248.0 and game.level.has_node("Closet"))
	await hold([KEY_A], 0.6)
	check("and walks off", s.world_x < 1480.0)


func _rooms() -> void:
	var s := game.survivor
	var x := s.world_x
	await wear_light()
	await raise_blinds()
	await hold([KEY_F], 0.05)
	check("flashlight on", game.flashlight.on)

	await at(906.0)
	await hold([KEY_E], 0.05)
	var desk: DesktopScreen = game.computer._desk
	check("computer opens", game.computer.visible and desk.page == DesktopScreen.Page.STARTING)
	await wait(3.0)
	check("reaches the sign-in screen", desk.page == DesktopScreen.Page.SIGN_IN)
	x = s.world_x
	await type("AFE123")
	check("wrong password is refused", desk.message == DesktopScreen.WRONG[0])
	check("typing does not move the survivor or use keys in the room", s.world_x == x and game.flashlight.on)
	await type("40117")
	check("right password is accepted", desk.page == DesktopScreen.Page.SIGNING_IN)
	await wait(2.6)
	check("shows the desktop, and that it is offline", desk.is_signed_in() and desk.desktop.notice.size() == 3)
	desk.leave("out")
	for i in 5:
		await type("8")
	check("locks after five wrong tries", desk._locked > 10.0)
	await hold([KEY_ESCAPE], 0.05)
	check("Esc leaves the computer", not game.computer.visible)
	await hold([KEY_E], 0.05)
	game.level.set_power(false)
	await wait(0.2)
	check("a power cut closes the computer", not game.computer.visible)
	await hold([KEY_E], 0.05)
	check("and it stays dead", not game.computer.visible)
	await hold([KEY_J], 0.05)
	check("P brings power back", game.level.power)

	await at(1650.0)
	await hold([KEY_E], 0.05)
	await wait(1.0)
	check("front door leads to the hallway", game.level.name == "Hallway")
	check("hallway has power from its junction box", game.level.power)
	await hold([KEY_A], 0.8)
	check("can walk there", s.world_x < 288.0)
	await at(855.0)
	var first := game._selected()
	await hold([KEY_X], 0.05)
	var second := game._selected()
	check("X goes on to the next thing between suitcase and light switch", first != null and second != first and game.label.count >= 2 and game.label.index == 1)
	for i in game.label.count - 1:
		await hold([KEY_X], 0.05)
	check("and round to the first", game._selected() == first)
	await at(288.0)
	await hold([KEY_E], 0.05)
	await wait(1.0)
	check("and back home", game.level.name == "OfficeApartment")
	check("home is as it was left", game.level.get_node("Blinds").raised and (game.level.get_node("BathroomDoor") as SideDoor).amount == 0.0)


func _outside() -> void:
	var s := game.survivor
	var x := s.world_x
	await wear_light()
	await raise_blinds()
	game.needs.levels.sanity = 0.3
	# The desk, the balcony, smoking and the window.
	game.clock.day = 1
	game.clock.hour = 21.5
	await at(972.0)
	check("cigarettes and matches are on the desk", game._selected() == game.level.get_node("OnDesk"))
	await at(936.0)
	var near := game._selected()
	var other: Interactable = game.level.get_node("Computer" if near.name == "OnDesk" else "OnDesk")
	await roll(MOUSE_BUTTON_WHEEL_DOWN)
	check("the mouse wheel picks the other thing on the desk", game._selected() == other and game.label.count == 2)
	await wait(0.5)
	check("and it stays picked", game._selected() == other)
	await roll(MOUSE_BUTTON_WHEEL_UP)
	check("rolling back returns", game._selected() == near)
	while game._selected().name != "Computer":
		await hold([KEY_X], 0.05)
	await hold([KEY_E], 0.05)
	check("E uses the picked thing and no other", game.computer.visible and not game.inventory.has("cigarettes"))
	await hold([KEY_ESCAPE], 0.05)
	await hold([KEY_D], 0.7)
	await wait(0.3)
	check("walking away from it returns to the nearest", game._chosen == null and game._selected() == game.level.get_node("OnDesk"))
	await at(972.0)
	await hold([KEY_E], 0.05)
	await wait(0.2)
	check("E takes both", game.inventory.has("cigarettes") and game.inventory.has("matches") and not game.bag_screen.visible)
	await hold([KEY_TAB], 0.05)
	await pick(spot("pockets", "cigarettes") if spot("pockets", "cigarettes") else spot("bag", "cigarettes"), "Light one")
	check("no smoking indoors", game.bag_screen.visible and game.bag_screen._message != "" and not game.smoking.is_lit())
	await hold([KEY_TAB], 0.05)
	await at(1040.0)
	var blinds: WindowBlinds = game.level.get_node("BalconyBlinds")
	check("the balcony blinds start lowered", not blinds.raised and blinds.amount == 0.0)
	await hold([KEY_R], 0.05)
	await wait(0.7)
	check("R raises them", blinds.raised and blinds.amount == 1.0)
	await hold([KEY_R], 0.05)
	await wait(0.7)
	await hold([KEY_E], 0.05)
	await wait(0.3)
	await hold([KEY_TAB], 0.05)
	check("no inventory on the way out", not game.bag_screen.visible)
	await wait(3.4)
	check("goes out and stands there", game.level.name == "Balcony" and game._looking and not s.is_acting() and not game.passage.visible)
	check("the camera comes closer", game._zoom > 1.35)
	x = s.world_x
	var whole := get_viewport().get_visible_rect()
	check("the closer picture still covers the window", Rect2(game.screen.position, game.screen.size).grow(1.0).encloses(whole))
	await hold([KEY_A], 0.4)
	check("no walking out there", s.world_x == x and not s.is_acting())
	await hold([KEY_C], 0.05)
	await wait(0.8)
	check("C leans on the railing", game._looking and s.frame in [128, 129])
	var searchable := get_tree().get_nodes_in_group("interactables").filter(func(thing: Interactable) -> bool: return not thing.by_mouse_only and thing.prompt() != "")
	check("and nothing to search %s" % [searchable.map(func(thing: Interactable) -> String: return "%s: %s" % [thing.name, thing.prompt()])], searchable.is_empty())
	game.resume(Game.BALCONY, x)
	await wait(1.0)
	check("a live reload brings back the balcony", game._looking and s.frame in [128, 129])
	await hold([KEY_R], 0.05)
	await wait(0.9)
	check("R strikes a match", game.smoking._match_burns())
	await wait(2.0)
	check("and smokes", game.smoking.is_lit() and game.smoking._burns())
	check("which calms the nerves", game.needs.levels.sanity > 0.31)
	await hold([KEY_R], 0.05)
	await wait(0.6)
	check("R puts it out", not game.smoking.is_lit() and game._looking)
	await hold([KEY_TAB], 0.05)
	check("on the balcony the inventory has no floor", game.bag_screen.visible and spot("here") == [])
	await pick(spot("pockets", "cigarettes") if spot("pockets", "cigarettes") else spot("bag", "cigarettes"), "Light one")
	check("the wheel lights a cigarette there", game.smoking.is_lit() and not game.bag_screen.visible)
	await hold([KEY_R], 0.05)
	await wait(0.6)
	game.flashlight.on = false
	for i in 2:
		await hold([KEY_F], 0.05)
		await hold([KEY_F], 0.05)
	await wait(4.0) # the stranger may be in the middle of signalling
	check("somebody answers two flashes", game.thought.text == "Someone is answering.")
	await hold([KEY_R], 0.05)
	await wait(0.2)
	await hold([KEY_E], 0.05)
	await wait(2.0)
	check("E goes back inside, also while lighting up", game.level.name == "OfficeApartment" and s.state == Survivor.State.IDLE and s.world_x == 1055.0 and game._zoom == 1.0 and not game.smoking.is_lit() and not game.passage.visible)
	check("the desk stays empty", game.level.get_node_or_null("OnDesk") == null)
	var lamp := PixelLight.new()
	lamp.flicker = 1.0
	var dips := 0
	var low := false
	for i in 3600: # a minute
		lamp._time = i / 60.0
		var now := lamp.current_energy()
		dips += int(now < 0.8 and not low)
		low = now < 0.8
	check("a broken lamp dips %d times a minute, and softly" % dips, dips <= 20)
	lamp.free()
	await at(1222.0)
	await hold([KEY_E], 0.05)
	check("E lowers the blinds again, and nobody stands there to look out", not game._looking and not game.level.get_node("Blinds").raised)
	game.clock.hour = 23.99
	game.clock.advance(0.02)
	check("midnight starts day 2", game.clock.day == 2)
	var first := CityStory.at(1, 12.0)
	var second := CityStory.at(2, 12.0)
	check("the city is darker and the tower is gone on day 2", second.lights < first.lights and second.fallen == 1.0 and first.fallen == 0.0)
	game.clock.hour = 3.99
	await wait(0.1)
	game.clock.hour = 4.01
	await wait(0.5)
	check("the tower comes down with a blast", game.story._blast > 0.5)
	await hold([KEY_ALT, KEY_4], 0.05)
	await hold([KEY_Z], 0.05)
	check("camera distance changes", game.screen.view_size().x == 480)


## Presses a spot of the menu that holds no item.
func press_box(box: Rect2) -> void:
	await click([null, 0, "", box])


func _phone() -> void:
	var s := game.survivor
	var needs := game.needs
	var body := needs.vitals
	var bag := game.bag_screen
	game.clock.day = 1
	game.clock.hour = 20.0
	await at(700.0)
	await hold([KEY_TAB], 0.05)
	await press_box(bag.buttons()["Phone"])
	var before := game.clock.hour
	await wait(0.4)
	check("the button opens the phone, and the game goes on", bag.page is PhonePage and bag.visible and game.clock.hour > before)
	var phone: PhonePage = bag.page
	check("it lights up the survivor", get_tree().get_nodes_in_group("pixel_lights").any(func(light: PixelLight) -> bool: return light is PhoneLight and light.current_energy() > 0.3 and absf(light.global_position.x - s.world_x) < 30.0))
	check("three messages are new", phone.app == "" and phone.unread() == 3)
	await press_box(phone.buttons()["Messages"])
	await press_box(phone.buttons()[0])
	check("one can be read", phone.app == "Messages" and phone.message == 0 and phone.unread() == 2)
	await press_box(phone.buttons()["home"])
	await press_box(phone.buttons()["home"])
	await press_box(phone.buttons()["Health"])
	check("and there is a health app", phone.app == "Health")
	await press_box(phone.buttons()["home"])
	await press_box(phone.buttons()["Clock"])
	check("and a clock", phone.app == "Clock")
	await press_box(phone.buttons()["home"])
	await press_box(phone.buttons()["home"])
	check("home on the home screen puts it away", bag.page == null and bag.visible)
	await press_box(bag.buttons()["Phone"])
	check("it remembers what was read", bag.page.unread() == 2)
	await press_box(bag.buttons()["Phone"])
	await pick(spot("pockets", "phone"), "Use phone")
	check("the wheel opens it too", bag.page is PhonePage)
	await press_box(bag.buttons()["Phone"])
	await pick(spot("pockets", "phone"), "Put down")
	check("without it there is no button", not bag.buttons().has("Phone") and not game.inventory.has("phone"))
	await double_click(spot("here", "phone"))
	check("and picked up again there is", bag.buttons().has("Phone") and game.inventory.has("phone"))
	await press_box(bag.buttons()["Body"])
	check("the Body button swaps the bag for the body", game.body_screen.visible and not bag.visible)
	await hold([KEY_TAB], 0.05)
	check("Tab closes the body", not game.body_screen.visible)
	body.steps = 0.0
	await hold([KEY_D], 1.5)
	check("the watch counts %d steps" % body.steps, body.steps > 1.5 and body.steps < 6.0)
	await wait(0.6)
	var calm := body.heart
	await hold([KEY_A, KEY_SHIFT], 1.6)
	check("sprinting speeds up the heart", body.heart > calm + 20.0)
	await wait(0.8)

	# Calories.
	var ate := body.eaten
	game.inventory.pockets[1] = Item.new("open_beans")
	await hold([KEY_TAB], 0.05)
	await pick(spot("pockets", "open_beans"), "Eat")
	check("eating counts calories", await until(func() -> bool: return body.eaten == ate + 800.0 and not game.inventory.has("open_beans")))
	await hold([KEY_TAB], 0.05)
	body.run_for = 0.0 # sprinting in the other parts of this check raises what is enough
	game.clock.hour = 23.95
	await wait(0.1)
	game.clock.advance(0.1)
	await wait(0.1)
	check("a day with enough food leaves no fatigue", game.clock.day == 2 and body.eaten == 0.0 and body.fatigue == 0.0)
	game.clock.hour = 23.95
	await wait(0.1)
	var strong := s.strength
	body.eat(500.0)
	game.clock.advance(0.1)
	await wait(0.1)
	check("a day with too little does", body.fatigue > 0.7 and s.strength < strong and "Fatigued" in needs.effects()[0] and "Fatigued" in needs.words("rest"))
	body.eat(1000.0)
	check("half a day's food is not enough", body.fatigue > 0.7)
	body.eat(1000.0)
	check("a full day's food ends it", body.fatigue == 0.0)
	game.clock.day += 1
	await wait(0.1)
	check("jumping a day does not count", body.fatigue == 0.0)

	# The alarm, on the wrist and as a lure.
	var heard := []
	game.noise.connect(func(from: Vector2, loudness: float) -> void: heard.append([from, loudness]))
	game.clock.hour = 14.02
	await at(700.0)
	await hold([KEY_TAB], 0.05)
	await click(spot("worn", "watch"))
	check("a click opens the watch", bag.page is WatchPage and worn("watch") == "watch")
	var watch := game.inventory.wearing("watch")
	await press_box(bag.page.buttons()["hour +"])
	await press_box(bag.page.buttons()["minute +"])
	check("the alarm can be set to %s" % WatchPage.clock_words(watch.alarm_at), WatchPage.clock_words(watch.alarm_at) == "15:15" or WatchPage.clock_words(watch.alarm_at) == "15:10")
	await press_box(bag.page.buttons()["alarm"])
	check("and switched on", watch.alarm_on and heard.is_empty())
	await press_box(bag.page.buttons()["x"])
	await pick(spot("worn", "watch"), "Put down")
	await hold([KEY_TAB], 0.05)
	await at(560.0)
	game.clock.hour = watch.alarm_at - 0.002
	check("it rings where it lies", await until(func() -> bool: return not heard.is_empty() and absf(heard[0][0].x - 700.0) < 2.0 and is_equal_approx(heard[0][1], Item.RINGS.watch[1])))
	await wait(3.0)
	check("once a second, not faster", heard.size() >= 3 and heard.size() <= 5 and game._rings.visible)
	await at(700.0)
	await hold([KEY_R], 0.05)
	await hold([KEY_TAB], 0.05)
	if not bag.visible:
		await hold([KEY_TAB], 0.05)
	await pick(spot("here", "watch"), "Set the alarm")
	await press_box(bag.page.buttons()["alarm"])
	var count := heard.size()
	await wait(1.5)
	check("Stop ends it", watch.ringing == 0.0 and heard.size() <= count + 1 and not watch.alarm_on)
	await press_box(bag.page.buttons()["x"])
	await double_click(spot("here", "watch"))
	watch.alarm_at = 17.0
	watch.alarm_on = true
	game.clock.hour = 15.0
	needs.levels.rest = 0.3
	heard.clear()
	await hold([KEY_TAB], 0.05)
	await at(1272.0)
	await hold([KEY_E], 0.05)
	await wait(0.2)
	var second_night := game.bag_screen.page as SleepPage
	await click([null, 0, "", second_night.buttons()["rest"]])
	await wait(4.4)
	check("an alarm ends sleep early", absf(game.clock.hour - 17.0) < 0.1 and needs.levels.rest < 0.7 and not heard.is_empty())
	check("on the wrist it gives the survivor away", absf(heard[0][0].x - s.world_x) < 12.0)
	watch.ringing = 0.0

	# Left behind in another place.
	await hold([KEY_TAB], 0.05)
	await pick(spot("worn", "watch"), "Put down")
	await hold([KEY_TAB], 0.05)
	watch.alarm_at = 18.0
	watch.alarm_on = true
	game.resume("res://scenes/hallway.tscn", 700.0)
	await wait(0.2)
	heard.clear()
	game.clock.hour = 17.998
	check("a watch left at home rings there", await until(func() -> bool: return watch.ringing > 0.0))
	await wait(1.5)
	check("unheard in the hallway, and it runs on", heard.is_empty() and watch.ringing < Item.RINGS.watch[0] - 1.0)
	game.resume(Game.APARTMENT, 1272.0)
	check("coming back in time it can be heard", await until(func() -> bool: return not heard.is_empty()))
	watch.ringing = 0.0

	# The help line.
	game.help.visible = true
	check("the help shows the player's keys", not "for testing" in game.help.text)
	await hold([KEY_H], 0.05)
	check("H hides it", not game.help.visible)
	await hold([KEY_H], 0.05)
	check("again shows the testing keys too", game.help.visible and "for testing" in game.help.text)
	await hold([KEY_H], 0.05)
	await hold([KEY_H], 0.05)
	check("and round to the start", game.help.visible and not "for testing" in game.help.text)


## Looks through whatever is there, until all of it is known.
func search(with: Key) -> void:
	await hold([with], 0.05)
	for i in 60:
		var box := game.bag_screen.searched()
		if box and game.bag_screen.is_known():
			break
		await wait(0.05)
	await wait(0.1)
