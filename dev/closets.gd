extends "res://dev/points.gd"
## Development only: closets are small rooms; sheets on their walls keep the noise in. After `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://closets_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.4)
	game.inventory.hands = [null, null]
	await _home()
	await _work()
	await _others()
	await _mimic()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func one(called: String) -> Interactable:
	return game.level.get_node(called) as Interactable


func _out(loudness := 1.0) -> float:
	var b := game.building
	var inside := Building.place("office_apartment_closet")
	return b.carry(inside, 76.0, loudness, Game.APARTMENT, 1486.0)[0]


func _home() -> void:
	await go("office_apartment", 1440.0)
	one("Closet").use(game)
	await wait(0.6)
	await picture("closet_entering")
	await wait(1.6)
	check("one step and one is inside (%s, %d)" % [game.level.place_name, game.survivor.world_x], game.level.scene_file_path == Building.place("office_apartment_closet") and game.survivor.is_free())
	await go("office_apartment_closet", 150.0)
	await picture("closet_bare")
	var rack := one("InCloset1") as Stash
	check("the clothes hang on the rack: %s" % [rack.items.filter(func(i: Item) -> bool: return i != null).size()], rack.items.any(func(i: Item) -> bool: return i != null))
	check("half of a noise gets out (%.2f)" % _out(), absf(_out() - 0.46) < 0.03)
	var walls := one("Walls") as PaddedWall
	var last := _out()
	for i in walls.most:
		game.inventory.pockets[0] = Item.new("sheet")
		walls.use(game)
		await wait(2.4)
		check("a sheet more, less gets out (%.2f)" % _out(), _out() < last)
		last = _out()
	check("in the end nothing: %s" % walls.seen_as(), _out() == 0.0 and walls.prompt() == "Take a sheet down")
	check("and nothing gets in", game.building.carry(Game.APARTMENT, 1486.0, 1.0, game.level.scene_file_path, 100.0)[0] == 0.0)
	await picture("closet_padded")
	SaveGame.write(game)
	check("the sheets are saved", str(SaveGame.read()).contains("padded"))
	walls.second_use(game) if walls.second_prompt() else walls.use(game)
	await wait(2.4)
	check("one comes down again", game.building.padded["office_apartment_closet"] == walls.most - 1 and game.inventory.has("sheet"))
	await _place()
	var bag := Vector2(100, 276)
	game.hauling.leave(Camp.BAG, bag)
	await wait(0.1)
	check("a sleeping bag fits", game.level.get_children().any(func(n: Node) -> bool: return n is Bed))
	await picture("closet_bag")
	var fitting: Fitting
	for node in game.level.get_children():
		if node is Fitting and node.id == "clothes_rack":
			fitting = node
	check("the rack can be taken apart", fitting != null and fitting.prompt() == "Take it apart")
	game.inventory.pockets[1] = Item.new("screwdriver")
	game.survivor.place(fitting.position.x - 20.0)
	game.hauling.take_apart(fitting)
	await wait(6.0)
	check("it leaves boards and the clothes", game.level.get_node_or_null("Rack1") == null and game.level.get_children().any(func(n: Node) -> bool: return n is Stash and n.on_floor and n.items.any(func(i: Item) -> bool: return i != null and i.id == "slat")))
	var way := one("Exit") as ClosetExit
	way.second_use(game)
	await wait(1.6)
	check("the slats let one look out: %s" % game.thought.text, game.thought.text != "")
	way.use(game)
	await wait(1.5)
	check("out again in front of it (%d)" % game.survivor.world_x, game.level.scene_file_path == Game.APARTMENT and absf(game.survivor.world_x - 1486.0) < 5.0)


## Work is heard outside, less through a closet's door, and not at all once enough sheets hang. A meal can be heated.
## A sleeping bag from the hands: a picture of it first, then a click.
func _place() -> void:
	game.inventory.hands[0] = Item.new(Camp.BAG)
	var placing := game.hauling.placing
	placing.begin(Camp.BAG)
	game.aim = Vector2(400, 280)
	await wait(0.4)
	await picture("closet_placing")
	check("it stays inside the closet, and there is room (%d)" % placing._at.x, placing.is_going_on() and placing._trouble == "" and placing._at.x + 128.0 < Building.CLOSET_WIDTHS.office_apartment_closet - 36.0)
	placing.press_key(KEY_ESCAPE)
	check("Esc keeps it in the bag", not placing.is_going_on() and game.inventory.has(Camp.BAG))
	placing.begin(Camp.BAG)
	await wait(0.2)
	placing.press(MOUSE_BUTTON_LEFT)
	var beds := game.level.get_children().filter(func(n: Node) -> bool: return n is Bed)
	check("a click lays it down", beds.size() == 1 and not game.inventory.has(Camp.BAG))
	await wait(0.2)
	await picture("closet_laid")
	beds[0].second_use(game)
	await wait(0.1)
	game.inventory.hands = [null, null]


func _work() -> void:
	var b := game.building
	var bag := game.bag_screen
	var m := game.mimic
	var home := Building.place("office_apartment_closet")
	var got := []
	for spot: Array in [["office_apartment", 1486.0, 0], ["office_apartment_closet", 150.0, 0], ["office_apartment_closet", 150.0, 3]]:
		await until_free()
		await go(spot[0], spot[1])
		b.padded["office_apartment_closet"] = spot[2]
		game.inventory.hands = [Item.new("can"), null]
		bag.open(null)
		var page := CraftPage.new(bag)
		bag.page = page
		page.chosen = Item.CRAFTS.find_custom(func(one: Array) -> bool: return one[1].has("can"))
		m.comes = true
		m.state = Mimic.State.LISTEN
		m.place = Game.APARTMENT
		m.x = 1250.0
		page.click(page._button().get_center())
		await wait(0.12)
		got.append(b.carry(game.level.scene_file_path, game.survivor.world_x, bag._loud, Game.APARTMENT, 1470.0)[0])
		await wait(2.6)
		m.comes = false
		m.state = Mimic.State.AWAY
		check("a can is worked on (%s)" % [spot], game.inventory.has("scrap_metal") and not game.inventory.has("can"))
		game.inventory.use_up("scrap_metal")
		bag.close()
	check("metalwork is heard outside, half in a closet, never behind sheets: %s" % [got], got[0] > got[1] and got[1] > 0.0 and got[2] == 0.0)
	check("cloth is quiet", Item.work_noise(["cloth"]) < 0.2 and Item.work_noise(["can"]) > 0.4)
	await go("office_apartment_closet", 150.0)
	var outlet := Outlet.new()
	game.level.add_child(outlet)
	outlet.position = Vector2(120, 270)
	game.hauling.leave("microwave", Vector2(130, 256))
	await wait(0.2)
	var oven: Microwave
	for node in game.level.get_children():
		if node is Microwave:
			oven = node
	check("a microwave stands in a closet: %s" % [oven.prompt() if oven else "none"], oven != null)
	if oven:
		game.inventory.hands = [Item.new("open_beans"), null]
		print("      %s / %s" % [oven.prompt(), oven.second_prompt()])
		oven.use(game)
		if not oven.on:
			oven.second_use(game)
			await wait(1.5)
			oven.use(game)
		await wait(1.0)
		check("with an outlet it heats (%s)" % oven.prompt(), oven.on)
	b.padded.clear()


func until_free() -> void:
	for i in 60:
		if game.survivor.is_free() and not game.is_between_places():
			return
		await wait(0.05)


func _others() -> void:
	for name: String in Building.CLOSETS:
		var base := game.place_called(Building.place(Building.CLOSETS[name][0]))
		var closet: Closet
		for node in base.get_children():
			if node is Closet and not node.bare:
				closet = node
		var room := game.place_called(Building.place(name))
		check("%s: door and room fit" % name, closet != null and closet.leads_to == Building.place(name) and absf(closet.position.x - Building.CLOSETS[name][1]) < 1.0 and room.get_node((room.get_node("Exit") as RoomDoor).arrive_at.replace("Closet1", "Inside").replace("Closet", "Inside")) != null and base.get_node_or_null((room.get_node("Exit") as RoomDoor).arrive_at) == closet)
	for name: String in ["apt_2404_closet", "apt_2603_closet"]:
		await go(name, 170.0)
		await picture(name)


## Inside is no safe place: whatever hears it can come in.
func _mimic() -> void:
	var there := Building.place("apt_2504_closet")
	await go("apt_2504_closet", 120.0)
	var m := game.mimic
	m.comes = true
	m.place = Building.place("apt_2504")
	m.x = 700.0
	check("it knows the way in", game.building.route(m.place, m.x, there, 100.0).size() > 0)
	m.state = Mimic.State.LISTEN
	m.hear(there, 120.0, 0.9, true)
	for i in 60:
		await wait(0.25)
		if m.place == there:
			break
	check("a loud noise brings it into the closet (%s)" % Building.short(m.place), m.place == there)
