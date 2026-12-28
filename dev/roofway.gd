extends "res://dev/flats.gd"
## Development only: the way up to the roof. The hook from the workbench, the throw at the grille, the rope, the
## construction site, the fire escape, the door and its card, a breach from outside, and a flare. Give a folder for pictures.


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.4)


func here_path() -> String:
	return game.level.scene_file_path


func here() -> String:
	return Building.short(game.level.scene_file_path)


func arrives(room: String, longest := 9.0) -> bool:
	return await until(func() -> bool: return here() == room and not game._travelling and game.survivor.is_free(), longest)


func leads(from: String, to: String) -> bool:
	return not game.building.route(Building.place(from), 440.0, Building.place(to), 500.0).is_empty()


## Whether somebody on foot gets up below the roof, which the thing also does through the tin.
func climbs(from: String) -> bool:
	return leads(from, "stairs_26") and not game.building._is_chained([Building.place("site_west"), 178.0, 150.0, Building.Way.STAIRS], Building.place("stairs_26"))


func throw_at(at: Vector2) -> void:
	game.throwing.press()
	var stop := 0.0
	while stop < 0.5:
		game.throwing._pressed += 0.05
		game.throwing._landing = game.throwing._hooks_at(at)
		stop += 0.05
		await wait(0.02)
	game.throwing._landing = game.throwing._hooks_at(at)
	await picture("way_throw")
	game.throwing._pressed = -1.0
	game.throwing._going = true
	game.throwing._waited = 0.0


func _ready() -> void:
	SaveGame.file = "user://roofway_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	Stats.levels.strength = 4 # see RopeStrength
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _make()
	await _climb()
	await _site()
	await _escape()
	await _door()
	await _window()
	await _flare()
	await _save()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _make() -> void:
	var crafting := CraftPage.new(game.bag_screen)
	var i := Item.CRAFTS.find_custom(func(recipe: Array) -> bool: return recipe[0] == "grappling_hook")
	for id: String in ["sheet_rope", "scrap_metal", "scrap_metal"]:
		var one: Array[Item] = [Item.new(id)]
		if not game.inventory.take(one, 0):
			game.inventory.pockets[game.inventory.pockets.find_custom(func(item: Item) -> bool: return item == null or not item.id in ["sheet_rope", "scrap_metal"])] = one[0]
	check("no hook in the hall, even with everything it takes", not crafting.can_make(i))
	await go("apt_2504", 1060.0)
	check("the crowbar lies in the workbench", (game.level.get_node("Stash5") as Stash).items.any(func(item: Item) -> bool: return item != null and item.id == "crowbar"))
	check("at the workbench it works", crafting.can_make(i))
	crafting.make(i)
	check("a rope and metal become a hook", game.inventory.has("grappling_hook") and not game.inventory.has("sheet_rope"))


func _climb() -> void:
	await go("stairs_26", 300.0)
	var vent := game.level.get_node("HighVent") as HighVent
	check("nobody gets up to the roof yet, only it, through the tin", not climbs("hall_26_west"))
	game.flashlight.on = true
	await wait(0.4)
	await picture("way_grille")
	vent.use(game)
	check("using the grille readies the hook", game.throwing.item != null and game.throwing.item.id == "grappling_hook")
	await throw_at(Vector2(230.0, 120.0))
	check("a bad throw comes back down", await until(func() -> bool: return get_tree().get_nodes_in_group("heaps").any(func(heap: Node) -> bool: return heap is Stash and heap.items.any(func(item: Item) -> bool: return item != null and item.id == "grappling_hook")), 6.0) and not game.building.hook_up)
	for heap: Node in get_tree().get_nodes_in_group("heaps"):
		for n in (heap as Stash).items.size():
			if heap.items[n] and heap.items[n].id == "grappling_hook":
				game.inventory.take(heap.items, n)
	await wait(1.0)
	check("picked up again", game.inventory.has("grappling_hook"))
	vent.use(game)
	await throw_at(vent.mark() + Vector2(14, -8))
	check("a good one catches", await until(func() -> bool: return game.building.hook_up, 6.0) and not game.inventory.has("grappling_hook"))
	await wait(1.0)
	await picture("way_rope")
	check("now anything gets up there, but not onto the roof", leads("hall_26_west", "roof_access") and not leads("hall_26_west", "roof"))
	game.survivor.place(200.0)
	vent.use(game)
	check("up the rope", await arrives("site_west"))
	var down := game.level.get_node("DownVent") as HighVent
	await picture("way_site")
	down.second_use(game)
	check("pulled up, nothing can follow", not game.building.hook_up and game.inventory.has("grappling_hook") and not climbs("hall_26_west"))
	down.use(game)
	check("and let down again", game.building.hook_up)


func give(id: String) -> void:
	var one: Array[Item] = [Item.new(id)]
	if not game.inventory.take(one, 0):
		game.inventory.pockets[game.inventory.pockets.find_custom(func(item: Item) -> bool: return item == null or not item.id in ["crowbar", "roof_card", "slat"])] = one[0]


func walks_to(x: float, longest := 9.0) -> bool:
	var there := signf(x - game.survivor.world_x)
	await key(KEY_D if there > 0.0 else KEY_A, true)
	var came := await until(func() -> bool: return (x - game.survivor.world_x) * there <= 0.0, longest)
	await key(KEY_D if there > 0.0 else KEY_A, false)
	return came


## The partition, the generator and the gap in the slab.
func _site() -> void:
	await go("site_west", 600.0)
	var ply := game.level.get_node("Hoarding") as Hoarding
	check("plywood across the site", ply.is_blocking() and ply.prompt() == "Look" and game.level.space_around(600.0).y < 640.0)
	check("people push it over, nothing else keeps them", not Walking.find(game, Building.place("stairs_26"), 440.0, Building.place("roof_access"), 500.0).is_empty())
	give("crowbar")
	check("with a crowbar it can be pried", ply.prompt() == "Pry the boards off")
	ply.use(game)
	await wait(0.5)
	check("both hands on the bar", Handwork.is_going_on())
	await key(KEY_E, true)
	await wait(1.6)
	await picture("way_pry")
	check("all boards come off", await until(func() -> bool: return ply.is_open, 20.0))
	await key(KEY_E, false)
	await wait(1.5)
	await picture("way_through")
	check("and one walks through", await walks_to(700.0))
	check("people call it floor 27", game.building.called_floor(here_path()) == 27 and SocialTalk.where(game, {place = here_path()}, Building.place("hall_26_west")) == "on floor 27")
	check("dark without the generator", not game.level.power)
	await go("site_west", 1600.0)
	await walks_to(1690.0, 3.0)
	check("round the corner", await arrives("site_north"))
	await picture("way_corner")
	var gap := game.level.get_node("Gap") as FloorGap
	game.survivor.place(480.0)
	await wait(0.3)
	check("nobody walks over the gap", not await walks_to(640.0, 2.5) and game.survivor.world_x < 522.0)
	await press(KEY_C)
	await wait(0.4)
	check("crouched one does (%s)" % game.survivor.crouching, await walks_to(650.0, 14.0))
	await picture("way_beam")
	await press(KEY_C)
	give("slat")
	give("slat")
	game.survivor.place(640.0)
	await wait(0.4)
	check("two boards fit", gap.prompt() == "Lay two boards across")
	gap.use(game)
	check("they are laid, and used", await until(func() -> bool: return gap.is_open, 5.0) and not game.inventory.has("slat"))
	await wait(1.0)
	check("now one just walks", await walks_to(470.0))
	await picture("way_boards")
	var generator := game.level.get_node("Generator") as Generator
	generator.start_for(game, game.level.scene_file_path)
	await wait(0.4)
	check("the generator lights both halves", game.level.power and game.building.has_power(Building.place("site_west")) and not game.building.has_power(Building.place("hall_26_west")))
	await go("site_north", 1624.0)
	(game.level.get_node("ToRoofAccess") as RoomDoor).use(game)
	check("up to the roof door", await arrives("roof_access"))
	(game.level.get_node("ToSite") as RoomDoor).use(game)
	check("and down again", await arrives("site_north"))


func _escape() -> void:
	check("the ladder of the fire escape is folded up", not leads("escape_26", "site_north") or game.building.route(Building.place("escape_26"), 440.0, Building.place("site_north"), 500.0)[0] != Building.place("site_north"))
	game.building.ladder_down = true
	await go("escape_26", 300.0)
	await (game.level.get_node("RoofLadder") as RoofLadder).use(game)
	check("down, it leads up to the site", await arrives("site_north"))
	check("and nowhere near the roof", not leads("escape_26", "roof"))


func _door() -> void:
	await go("roof_access", 720.0)
	var door := game.level.get_node("RoofDoor") as RoofDoor
	var intercom := game.level.get_node("DoorIntercom") as Intercom
	check("locked, and a crowbar is no help", door.is_sealed and door.prompt() == "Try the door" and game.inventory.has("crowbar"))
	door.use(game)
	check("still locked", door.is_sealed)
	check("the intercom has power", intercom.can_speak(game))
	give("roof_card")
	check("the card of the police fits", door.prompt() == "Hold the roof card to the reader")
	await wait(1.0)
	await picture("way_reader")
	var told := [false]
	door.opened.connect(func() -> void: told[0] = true)
	door.use(game)
	check("open", not door.is_sealed and told[0] and game.inventory.has("roof_card"))
	await wait(0.5)
	check("the mimic could come out too", leads("hall_26_west", "roof"))
	door.use(game)
	check("out onto the roof", await arrives("roof"))
	var back := game.level.get_node("ToStairs") as RoofDoor
	check("and it is open from this side", not back.is_sealed)
	back.use(game)
	check("back in", await arrives("roof_access"))
	game.building.roof_open = false
	await _breaker(door)
	game.building.roof_open = false
	door.open_up(true)
	check("somebody else can open it for good", not door.is_sealed)


## Moves the hand to a place of the panel in small steps.
func go_to(work: Handwork, spot: Vector2) -> void:
	for i in 6:
		game._mouse = work.position + spot * (i + 1.0) / 6.0 * work.scale
		await get_tree().process_frame


func button(which: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = game._mouse
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


## Turns the breaker's dial until the reader gives in. The class is not named: it comes with the Hacker.
func _break_reader() -> void:
	var work: Handwork = Handwork.current
	var angle := 0.0
	var dial := Vector2(98, 72)
	await go_to(work, dial + Vector2(12, 0))
	await button(MOUSE_BUTTON_LEFT, true)
	var left := 4000
	while is_instance_valid(work) and work._finished < 0.0 and left > 0:
		left -= 1
		var off: float = work.get("_right") - work.get("tuned")
		if absf(off) > 0.02:
			angle += clampf(off * 2.0 * TAU, -0.25, 0.25)
		game._mouse = work.position + (dial + Vector2(12, 0).rotated(angle)) * work.scale
		await get_tree().process_frame
	await button(MOUSE_BUTTON_LEFT, false)
	await wait(0.8)


## The Hacker's way, without anybody's card.
func _breaker(door: RoofDoor) -> void:
	if not ResourceLoader.exists("res://scripts/card_breaker.gd"):
		return
	for id: String in ["roof_card", "crowbar"]:
		while game.inventory.has(id): # the card is in the wallet
			game.inventory.remove(game.inventory.find(id))
	await go("roof_access", 720.0)
	door = game.level.get_node("RoofDoor") as RoofDoor
	check("shut again, without a card", door.is_sealed and door.prompt() == "Try the door")
	give("card_breaker")
	check("the breaker is an answer (%s)" % door.prompt(), door.prompt() == "Break the card reader")
	door.use(game)
	await wait(1.0)
	await picture("way_breaker")
	check("its close-up is open, the door still shut", Handwork.is_going_on() and door.is_sealed)
	await _break_reader()
	check("and the roof is open", await until(func() -> bool: return not door.is_sealed, 5.0))


## The soldiers' way down. Only they hang the rope there, and it goes when they do.
func _window() -> void:
	await go("hall_26_north", 940.0)
	var rope := game.level.get_node("WindowRope") as ArmyRope
	check("no rope at the window, and no way to put one there", not rope.is_known() and rope.prompt() == "")
	game.building.army_rope = true
	game.squad.cleared = {day = game.clock.day}
	game.squad.screening.stage = Screening.Stage.CLEAN # or they let nobody up
	await wait(0.5)
	check("with theirs, the way to the roof is open, and lit", rope.is_known() and leads("hall_26_north", "roof") and game.is_lit_at(Vector2(960.0, 260.0)))
	await picture("way_window")
	rope.use(game)
	check("up the rope", await arrives("roof", 12.0))
	await wait(0.3)
	await picture("way_edge")
	(game.level.get_node("RoofRope") as ArmyRope).use(game)
	check("and down", await arrives("hall_26_north", 12.0))
	game.building.army_rope = false
	await wait(0.3)
	check("gone again", not rope.is_known())
	await picture("way_after")


func _flare() -> void:
	await go("hall_25_south", 700.0)
	game.flashlight.on = false
	var seen := []
	game.flare_lit.connect(func(place: String, x: float) -> void: seen.append([Building.short(place), x]))
	game.inventory.pockets[0] = Item.new("flare")
	await game.bag_screen.use_carried(game.inventory.pockets, 0)
	await wait(0.5)
	check("a flare burns, and is remembered", game.inventory.pockets[0] == null and seen.size() == 1 and seen[0][0] == "hall_25_south" and game.signals_seen.has(Building.place("hall_25_south")))
	check("it lights the hall", game.is_lit_at(game.survivor.position))
	await picture("way_flare")


func _save() -> void:
	var kept := SaveGame.collect(game)
	check("a saved game keeps the rope, the door and the flare", kept.hook_up and kept.roof_open and kept.signals.size() == 1)
	var gap: Dictionary = kept.places[Building.place("site_north")].things.get("Gap", {})
	var ply: Dictionary = kept.places[Building.place("site_west")].things.get("Hoarding", {})
	check("and the boards over the gap, and the partition lying down", gap.get("is_open", false) and ply.get("is_open", false))
