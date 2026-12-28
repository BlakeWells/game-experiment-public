extends "res://dev/flats.gd"
## Development only: motion sensors and tripod cameras, from the bag to the screen of a computer. A folder after `--` takes
## pictures.


func _ready() -> void:
	SaveGame.file = "user://gadgets_test_%d.save" % OS.get_process_id()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	seed(5)
	await wait(0.4)
	RenderingServer.render_loop_enabled = false
	game.mimic.set_process(false)
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	await _set_up()
	await _laptop_finds_them()
	await _movement()
	await _tripod()
	await _smashed()
	await _home_computer()
	await _saved()
	await _taken_down()
	_found()
	print("WRONG in total: ", bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


## Nothing is drawn between the pictures, which makes this check much faster without a graphics card.
func picture(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await get_tree().process_frame
	await super(file)
	RenderingServer.render_loop_enabled = false


func mine(kind: String) -> Array:
	return game.gadgets.all().filter(func(found: Array) -> bool: return found[1][4].id == kind)


func node_of(place: String, tag: int) -> Interactable:
	for node in game.place_called(place).get_children():
		if (node is MotionSensor or node is TripodCamera) and node.kept[4].tag == tag and not node.is_queued_for_deletion():
			return node
	return null


## Takes it out of the bag with "Place it" and clicks there.
func place(item: Item, x: float, aim: Vector2) -> void:
	game.inventory.hands.fill(null)
	game.inventory.hands[0] = item
	await stand(x)
	var way: Array = game.bag_screen._choices([game.inventory.hands, 0, Inventory.HANDS]).filter(func(one: Array) -> bool: return one[0] == "Place it")
	check("%s can be placed" % item.id, way.size() == 1)
	way[0][1].call()
	game.set_process(false) # it would take the aim from the mouse
	game.aim = aim
	await wait(0.15)
	await picture("placing_" + item.id)
	game.hauling.placing.press(MOUSE_BUTTON_LEFT)
	game.set_process(true)
	await until(func() -> bool: return not item in game.inventory.hands, 8.0)
	await until(is_ready)


func _set_up() -> void:
	game._show(Mimic.HALLWAY)
	game.level.set_power(true)
	await wait(0.2)
	var spot := 0.0
	for x in range(500, 1500, 10): # a free piece of wall
		if range(-40, 41, 10).all(func(off: int) -> bool: return Gadgets.trouble_on_wall(game.level, Vector2(x + off, 200)) == ""):
			spot = x
			break
	await place(Item.new("motion_sensor"), spot - 20.0, Vector2(spot, 200.0))
	var all := mine("motion_sensor")
	check("one sensor hangs on the wall (%s)" % [all], all.size() == 1 and absf(all[0][1][1] + 4.0 - spot) < 2.0 and absf(all[0][1][2] + 5.0 - 200.0) < 2.0 and all[0][1][4].tag == 1)
	check("not on a door", Gadgets.trouble_on_wall(game.level, (game.level.get_children().filter(func(node: Node) -> bool: return node is RoomDoor and not node is Vent)[0] as Node2D).position) != "")
	await place(Item.new("tripod_camera"), spot + 40.0, Vector2(spot + 90.0, 200.0))
	all = mine("tripod_camera")
	check("the tripod stands on the floor and looks to the right", all.size() == 1 and all[0][1][2] == Gadgets.FOOT - 96.0 and all[0][1][3] == 1.0 and all[0][1][4].tag == 2)
	game.clock.hour = 12.0
	await wait(0.4)
	await picture("set_up")


func _laptop_finds_them() -> void:
	var laptop := Laptop.new()
	laptop.owner_name = "Eiji Sato"
	laptop.name = "TestLaptop"
	add(laptop, Vector2(game.survivor.world_x + 120.0, 240))
	laptop.use(game)
	await wait(0.2)
	var screen := laptop.screen
	check("no cameras on this laptop yet", screen.desktop.called("Cameras") == null and screen.desktop.called("Devices") != null)
	screen.app = "Devices"
	await wait(0.2)
	await picture("found")
	check("it finds both, and is connected to none", screen.buttons().has("link:1") and screen.buttons().has("link:2") and screen.links.tags.is_empty())
	await push_on(screen, "link:1")
	await push_on(screen, "link:2")
	check("a click connects each", screen.links.tags == [1, 2] and screen.desktop.called("Cameras") != null and screen.buttons().has("watch:2"))
	await wait(0.2)
	await picture("connected")
	game.computer.close()


func push_on(screen: DesktopScreen, id: String) -> void:
	var zoom: float = game.computer._picture.size.x / DesktopScreen.SIZE.x
	await click(game.computer._picture.position + (screen.buttons()[id] as Rect2).get_center() * zoom)
	await wait(0.1)


func _movement() -> void:
	var sensor: Array = mine("motion_sensor")[0][1]
	var log: Array = sensor[4].log
	log.clear()
	var x: float = sensor[1]
	await wait(0.6)
	check("nobody moves: nothing", log.is_empty())
	game.survivor.place(x - 60.0)
	await key(KEY_D, true)
	await wait(0.8)
	await key(KEY_D, false)
	await wait(0.4)
	check("it knows the survivor by the phone (%s)" % [log], log.size() == 1 and log[0][3] and log[0][2] == 1.0)
	game.survivor.place(x - 400.0)
	await wait(0.6)
	heard.clear()
	game.mimic.state = Mimic.State.ROAM
	game.mimic.place = Mimic.HALLWAY
	game.mimic.x = x + 60.0
	await wait(0.6)
	var before := log.size()
	check("standing still it is not felt", before == 1)
	for i in 8:
		game.mimic.x -= 9.0
		await wait(0.12)
	check("moving it is, once, and to the left (%s)" % [log], log.size() == 2 and not log[1][3] and log[1][2] == -1.0)
	check("the beep is no noise that anybody goes by", heard.is_empty())
	game.mimic.x = x + 900.0
	await wait(0.6)
	var till: float = log[1][1]
	for i in 6:
		game.mimic.x -= 9.0
		await wait(0.12)
	check("far away it is not", log.size() == 2 and log[1][1] == till)
	var hall := game.level
	var door := SideDoor.new()
	door.position = Vector2(x + 40.0, 0)
	door.wall_width = 10.0
	door.amount = 0.0
	check("nor through a closed door", not Gadgets.is_walled_off(hall, x, x + 100.0))
	hall.add_child(door)
	door.set_process(false)
	door.amount = 0.0
	check("the door is in between", Gadgets.is_walled_off(hall, x, x + 100.0) and Gadgets.wall_from(hall, x, 1.0) < x + 60.0)
	door.free()
	game._show(Game.APARTMENT)
	await wait(0.6)
	log.clear()
	game.mimic.x = x + 50.0
	await wait(0.6)
	for i in 6:
		game.mimic.x -= 9.0
		await wait(0.12)
	check("it works while nobody is there", log.size() == 1)
	game._show(Mimic.HALLWAY)
	await wait(0.3)


func _tripod() -> void:
	var laptop := game.level.get_node("TestLaptop") as Laptop
	var one: Array = mine("tripod_camera")[0][1]
	game.mimic.state = Mimic.State.ROAM
	game.mimic.x = one[1] + 160.0
	laptop.use(game)
	laptop.screen.app = "Devices"
	await wait(0.2)
	await picture("log")
	await push_on(laptop.screen, "watch:2")
	await until(func() -> bool: return laptop.screen.feed != null and laptop.screen.feed.camera != null)
	await wait(0.5)
	var feed := laptop.screen.feed
	check("only the own camera, by its name (%s)" % feed.name_of_it(), feed.cameras.size() == 1 and feed.camera is TripodCamera and feed.name_of_it().begins_with("Tripod 2"))
	check("it looks to the right from where it stands", absf(feed._flat.corner.x - one[1] - 20.0) < 1.0)
	await picture("watch_right")
	game.computer.close()
	node_of(Mimic.HALLWAY, 2).second_use(game)
	laptop.use(game)
	await wait(0.6)
	check("turned around, to the left", laptop.screen.feed._flat.sees.y == laptop.screen.feed.camera.position.x)
	await picture("watch_left")
	game.computer.close()
	game.mimic.x = 5000.0


## It smashes a tripod that it notices, and no computer shows anything through that one any more.
func _smashed() -> void:
	var camera := node_of(Mimic.HALLWAY, 2) as TripodCamera
	var it := game.mimic
	it.x = camera.position.x + 120.0
	it.facing = 1.0
	it.state = Mimic.State.ROAM
	it.cameras_found = 9
	check("behind its back it does not notice one", not it._notice_camera())
	it._passes.clear()
	it.facing = -1.0
	var noticed := false
	for i in 20:
		it._passes.clear()
		noticed = noticed or it._notice_camera()
	check("in front of it it does", noticed and it.state == Mimic.State.BLIND and it._camera == camera)
	it.state = Mimic.State.ROAM
	it._passes.clear()
	it._passes[camera] = true
	check("  but it looks only once each time it comes by", not it._notice_camera())
	it.cameras_found = 0
	it.leave()


func _home_computer() -> void:
	game._show(Game.APARTMENT)
	await wait(0.3)
	game.level.set_power(true)
	for node in game.level.find_children("*", "", true, false):
		if node is ComputerDesk:
			node.use(game)
	var desk := game.computer._desk
	desk._go(DesktopScreen.Page.DESKTOP)
	desk.desktop.start(desk.desktop.called("Devices"))
	await wait(0.2)
	check("the computer at home finds them too", desk.buttons().has("link:1") and desk.links.tags.is_empty())
	await push_on(desk, "link:2")
	await push_on(desk, "watch:2")
	await until(func() -> bool: return desk.desktop.called("Cameras").feed != null and desk.desktop.called("Cameras").feed.camera != null)
	check("and shows the camera", desk.desktop.top().title == "Cameras" and desk.desktop.called("Cameras").feed.cameras.size() == 1)
	await wait(0.4)
	await picture("home")
	game.computer.close()


func _saved() -> void:
	game._show(Mimic.HALLWAY)
	await wait(0.2)
	var laptop := game.level.get_node("TestLaptop") as Laptop
	game.inventory.hands.fill(null)
	game.hauling.pick_up_laptop(laptop)
	check("a carried laptop stays connected", game.gadgets._computers().any(func(one: Array) -> bool: return one[2].tags == [1, 2]))
	check("saved", SaveGame.write(game))
	var kept := SaveGame.read()
	check("with both of them", str(kept.hauling.stands).count("gadget") == 2 and kept.gadgets.last_tag == 2 and str(kept).contains("[1, 2]") and kept.computer.links.tags == [2])
	remove_child(game)
	game.free()
	SaveGame.pending = kept
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	game.help.visible = false
	await wait(0.5)
	check("they stand where they stood", mine("motion_sensor").size() == 1 and mine("tripod_camera").size() == 1 and node_of(Mimic.HALLWAY, 1) != null and node_of(Mimic.HALLWAY, 2) != null and (node_of(Mimic.HALLWAY, 2) as TripodCamera).side() == -1.0)
	check("the computers still know them", game.computer._desk.links.tags == [2] and game.gadgets._computers().any(func(one: Array) -> bool: return one[2].tags == [1, 2]))
	game.hauling.stand(game.inventory.find(Item.LAPTOP), game.survivor.world_x)
	await wait(0.3)
	var laptops := game.level.get_children().filter(func(node: Node) -> bool: return node is Laptop and 1 in node.links().tags)
	check("also once it is put down", laptops.size() == 1)
	if laptops:
		laptops[0].use(game)
		await wait(0.2)
		check("and opened, with its cameras", laptops[0].screen.desktop.called("Cameras") != null and laptops[0].screen.links.tags == [1, 2])
		game.computer.close()


func _taken_down() -> void:
	game.inventory.hands.fill(null)
	game.inventory.pockets.fill(null)
	node_of(Mimic.HALLWAY, 1).use(game)
	await wait(0.1)
	var item := game.inventory.find("motion_sensor")
	check("back in the pocket, with its number", item != null and item.tag == 1 and item.title() == "Motion sensor 1" and mine("motion_sensor").is_empty())
	await place(item, 900.0, Vector2(930.0, 300.0))
	check("set up again it is the same one, still connected", mine("motion_sensor").size() == 1 and mine("motion_sensor")[0][1][4].tag == 1 and game.gadgets._is_linked(1))
	var camera := node_of(Mimic.HALLWAY, 2) as TripodCamera
	game.bullets.scars.hit_wall(Mimic.HALLWAY, camera.position)
	check("a bullet breaks the camera", camera.broken and mine("tripod_camera")[0][1][4].broken)
	game.inventory.hands.fill(null)
	camera.use(game)
	check("then it is only parts", game.inventory.has("electric_scrap") and mine("tripod_camera").is_empty())


func _found() -> void:
	check("made at a workbench", Item.CRAFTS.any(func(one: Array) -> bool: return one[0] == "motion_sensor"))
	var gear: Array = FlatTable.ALL.flat_hacker.gear
	check("the hacker has some at home", gear.count(["Stash5", "motion_sensor"]) == 2 and gear.has(["Stash4", "tripod_camera"]))
	var level := game.place_called(Building.place("apt_2502"))
	check("and so does 2502", "tripod_camera" in (level.get_node("Stash2") as Stash).holds)
