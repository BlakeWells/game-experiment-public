extends "res://dev/police.gd"
## Development only: the networks of cameras, the two rooms with walls of screens, the doors with card readers, and the officer
## who watches. After `--`: a part to run only that; "pictures" and a folder, with a screen, for pictures.

const CAMERA_PARTS := ["networks", "doors", "blows", "sees", "watches", "keeps", "wall", "map"]
const GUARD := "security_26"

var control := Building.place(Building.NYPD.screens.room)


func _ready() -> void:
	SaveGame.file = "user://cctv_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()
	for part: String in ["pictures"] if "pictures" in what else CAMERA_PARTS:
		if what.is_empty() or part in what:
			seed(5)
			_set_up()
			game.building.live[25] = true
			game.building.live[26] = true
			for section: String in game.building.plugs:
				game.building.plugs[section] = true
			game.building.forced.clear()
			game.clock.hour = 13.0
			for one: Officer in [first, second, third]:
				_rests(one)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## As soon as I can.
func _to(place: String, x: float) -> void:
	await until(func() -> bool: return game.teleport(place, x), 5.0)


func _names(id: String) -> Array:
	return Cctv.cameras_of(game, id).map(func(camera: WallCamera) -> String: return camera.camera_name)


func _networks() -> void:
	for id: String in Cctv.NETS:
		var all := Cctv.cameras_of(game, id)
		print("      ", id, " ", _names(id))
		check("%s has only its own floors" % id, all.all(func(camera: WallCamera) -> bool: return game.building.floor_of(camera.level().scene_file_path) in Cctv.floors_of(id)))
		for number: int in Cctv.floors_of(id):
			for hall: String in Building.HALLS[number]:
				check("%s sees %s" % [id, hall], all.any(func(camera: WallCamera) -> bool: return Building.short(camera.level().scene_file_path) == hall))
		check("no two have one name", _names(id).size() == all.size() and all.all(func(camera: WallCamera) -> bool: return _names(id).count(camera.camera_name) == 1))
	var one: WallCamera = Cctv.cameras_of(game, "cctv_20").filter(func(camera: WallCamera) -> bool: return Building.short(camera.level().scene_file_path) == "hall_20_north")[0]
	check("a camera works with power", Cctv.is_live(game, one))
	_engine(false)
	game.building.live[20] = false
	check("and not without", not Cctv.is_live(game, one))
	game.building.live[20] = true


func _door(place: String, to: String) -> CardDoor:
	return game.place_called(Building.place(place)).get_children().filter(func(node: Node) -> bool: return node is CardDoor and Building.short(node.leads_to) == to)[0]


func _carry(things: Array) -> void:
	game.inventory.hands.fill(null)
	game.inventory.pockets.fill(null)
	game.inventory.in_bag().fill(null)
	for id: String in things:
		game.inventory.take([Item.new(id)], 0)


func _is_in(room: String) -> bool:
	return Building.short(game.level.scene_file_path) == room


func _doors() -> void:
	for to: String in Building.CARD_DOORS:
		_carry([])
		await _to(post, 900.0)
		await wait(0.2)
		var door := _door("checkpoint_20", to)
		check("%s does not open to me: %s" % [to, door.prompt()], door.prompt() != door.where and door.second_prompt() == "")
		door.use(game)
		await wait(1.2)
		check("and I stay outside", _is_in("checkpoint_20"))
		_carry(["staff_card"])
		check("the wrong card does nothing", not door._has_card())
		_carry(["nypd_keycard"])
		check("with a card it does: %s" % door.prompt(), door.prompt() == "Hold the card to the reader")
		door.use(game)
		check("it lets me in", await until(func() -> bool: return _is_in(to), 4.0))
		check("I keep the card, and it asks again", game.inventory.has("nypd_keycard") and door.locked)
		await wait(0.5)
		var back: RoomDoor = game.level.get_node("ToBase")
		_carry([])
		back.use(game)
		check("and out again without one", await until(func() -> bool: return _is_in("checkpoint_20"), 4.0))
	check("an officer has a card and finds the way", "nypd_keycard" in first.pack and Walking.find(game, post, 400.0, control, 430.0, alife.band_of(first).keys(), {}, first).size() > 0)
	check("a resident does not", Walking.find(game, post, 400.0, control, 430.0).is_empty() and Walking.find(game, post, 400.0, Building.place("cells_20"), 700.0).size() > 0)
	# floor 26
	await _to(Building.place("hall_26_north"), 660.0)
	await until(func() -> bool: return _is_in("hall_26_north"), 4.0)
	await wait(0.2)
	var guard := _door("hall_26_north", GUARD)
	check("the security room is locked: %s" % guard.prompt(), guard.locked and game.is_locked(GUARD) and guard.second_prompt() != "Kick")
	check("and has a keyhole", guard.pins > 0)
	_carry(["staff_card"])
	check("a staff card opens it", guard.prompt() == "Hold the card to the reader")
	guard.use(game)
	check("for good", not guard.locked and not game.is_locked(GUARD) and guard.prompt() == guard.where)
	guard.use(game)
	check("and I get in", await until(func() -> bool: return _is_in(GUARD), 4.0))
	guard.locked = true


## The mimic at the door of the control room.
func _blows() -> void:
	await _to(post, 879.0)
	await until(func() -> bool: return _is_in("checkpoint_20"), 4.0)
	await wait(0.2)
	_it(post, 879.0)
	var way := game.building.way_to(post, control)
	mimic.state = Mimic.State.HUNT
	var gone := 0.0
	while not game.building.forced.has("cctv_20") and gone < 120.0:
		mimic._break_card_door(control, 0.1)
		gone += 0.1
	check("it breaks the door in (%.0f s), a way of %s" % [gone, way], gone > 8.0 and gone < 60.0)
	check("then anybody gets in", Walking.find(game, post, 400.0, control, 430.0).size() > 0 and _door("checkpoint_20", "cctv_20").prompt() == "Control room")
	mimic.state = Mimic.State.AWAY


func _it(place: String, x: float) -> void:
	mimic.place = place
	mimic.x = x
	mimic.state = Mimic.State.LURK


func _camera_in(short: String) -> WallCamera:
	return Cctv.cameras_of(game, "cctv_20").filter(func(camera: WallCamera) -> bool: return Building.short(camera.level().scene_file_path) == short)[0]


func _sees() -> void:
	await _to(Building.place("hallway"), 500.0)
	await wait(0.1)
	var north := _camera_in("hall_20_west")
	var place := north.level().scene_file_path
	var x := north.place_in_level().x
	_light(place)
	_it(place, x)
	check("in the light, below the camera, it is seen (%.2f)" % alife.light_at(place, x), mimic in Cctv.seen_by(game, north))
	mimic.x = Cctv.reach_of(north).y + 30.0
	check("beside the picture it is not", not mimic in Cctv.seen_by(game, north))
	mimic.x = x
	north.broken = true
	check("not by a broken one", not mimic in Cctv.seen_by(game, north))
	north.broken = false
	_light(place, false)
	check("in the dark it is not (%.2f)" % alife.light_at(place, x), not mimic in Cctv.seen_by(game, north))
	_light(place)
	mimic.state = Mimic.State.AWAY


func _light(place: String, on := true) -> void:
	for node in game.place_called(place).find_children("*", "PixelLight", true, false):
		var light := node as PixelLight
		light.switched_on = on
		light.broken = false
	alife._lights.clear()


func _watch_now(one: Officer) -> void:
	alife.band_of(one).living.stop()
	alife.band_of(one).living.done_at.erase("watch_screens")
	one.enter(control, Building.NYPD.screens.at)
	check("an officer sits down at the screens", _starts(one, "watch_screens"))
	alife.band_of(one)._think = 9999.0


func _knows_of_it(one: Officer) -> bool:
	return one.mind.senses.since(Mind.IT) < INF


func _watches() -> void:
	await _to(Building.place("hallway"), 500.0)
	await wait(0.1)
	var life := first.living()
	check("%s holds the post: %s" % [first.name, life.way], "watch_screens" in Living.WAYS.guards.deeds)
	life.done_at.erase("watch_screens")
	var plan := Deeds.of("watch_screens").plan(life, first)
	check("there is a plan for it: %s" % [plan], plan.get("place", "") == control)
	game.building.live[20] = false
	check("none without power", Deeds.of("watch_screens").plan(life, first).is_empty())
	game.building.live[20] = true
	# nobody there
	_watch_now(first)
	goes(30.0)
	check("they see nothing where nothing is", not _knows_of_it(first))
	print("      ", Behavior.of(game, first).doing)
	# it walks below a camera, far from them
	var west := _camera_in("hall_20_west")
	_light(west.level().scene_file_path)
	_it(west.level().scene_file_path, west.place_in_level().x)
	_watch_now(first)
	var took := goes(60.0, func() -> bool: return _knows_of_it(first))
	check("they see it on a screen (%.0f s): %s" % [took, first.mind.senses.knows.get(Mind.IT, {}).get("place", "")], _knows_of_it(first) and took < 30.0)
	check("and so do the others who are awake", [second, third].all(func(one: Officer) -> bool: return _knows_of_it(one) == one.is_fit()) and _knows_of_it(second))
	mimic.state = Mimic.State.AWAY
	# the same with the camera torn down
	_set_up()
	for one: Officer in [first, second, third]:
		_rests(one)
	west.broken = true
	_it(west.level().scene_file_path, west.place_in_level().x)
	_watch_now(first)
	goes(60.0)
	check("not through a broken camera", not _knows_of_it(first))
	west.broken = false
	mimic.state = Mimic.State.AWAY


func _keeps() -> void:
	game.building.forced["cctv_20"] = true
	check("a broken door is saved", SaveGame.write(game) and str(SaveGame.read()).contains("\"forced\": { \"cctv_20\": true }"))
	game.building.forced.clear()


func _wall() -> void:
	for room: String in [Building.NYPD.screens.room, GUARD]:
		await _to(Building.place(room), 420.0)
		await wait(1.0)
		var wall: CameraWall = game.level.get_node("Screens")
		check("the wall of %s runs" % room, wall.is_running())
		if DisplayServer.get_name() != "headless":
			await until(func() -> bool: return wall.pictures.all(func(one: Variant) -> bool: return one != null), 30.0)
			check("every screen has a picture (%d)" % wall.pictures.filter(func(one: Variant) -> bool: return one != null).size(), not null in wall.pictures)
		var number := game.building.floor_of(Building.place(room))
		game.building.live[number] = false
		game._mind_power()
		await wait(1.5)
		check("without power it is dark (%.2f)" % wall.glow.current_energy(), not wall.is_running())
		game.building.live[number] = true
		game._mind_power()


func _pictures() -> void:
	var to := OS.get_cmdline_user_args()[-1]
	RenderingServer.render_loop_enabled = false # needs --fixed-fps, and has to go if the game gets GPU particles
	for about: Array in [[Building.NYPD.screens.room, 420.0, 10.0], [GUARD, 360.0, 10.0], ["hall_26_north", 640.0, 1.0], ["checkpoint_20", 900.0, 1.0], ["cctv_20", 700.0, 3.0], [GUARD, 640.0, 3.0]]:
		await _to(Building.place(about[0]), about[1])
		_light(game.level.scene_file_path)
		game.survivor.facing = 1.0
		RenderingServer.render_loop_enabled = about[2] > 5.0 # the screens on the wall are filmed
		await wait(about[2])
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await _picture("%s/%s_%d.png" % [to, about[0], about[1]])


## Waits until something is so, or too long. Returns whether it was.
func until(what: Callable, seconds: float) -> bool:
	while seconds > 0.0:
		if what.call():
			return true
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return false


## The plan beside the picture, on the computers of both rooms.
func _map() -> void:
	for about: Array in [[GUARD, "cctv_26", 2, "26 west"], [Building.NYPD.screens.room, "cctv_20", 1, "Police kitchen"]]:
		await _to(Building.place(about[0]), 420.0)
		await until(func() -> bool: return _is_in(about[0]), 4.0)
		await wait(0.3)
		var pc := game.level.get_node("Computer") as Laptop
		# one of my own in a hall of 24, connected to this computer
		var tag := 77 if about[1] == "cctv_26" else 78
		_tripod_in("hall_24_west" if tag == 77 else "hall_23_west", tag)
		pc.use(game)
		pc.screen.links.tags.append(tag)
		var app := pc.screen.desktop.called(Cctv.title_of(about[1])) as DeskCameras
		pc.screen.desktop.start(app)
		check("the window fits on the screen", Rect2(Vector2.ZERO, DesktopScreen.SIZE).encloses(app.window()))
		await until(func() -> bool: return app.feed != null and not app.feed.is_looking_for_them(), 15.0)
		await wait(0.2)
		var feed := app.feed
		var all := app.map.floors(feed.cameras)
		print("      floors ", all, " ", feed.cameras.map(func(one: WallCamera) -> String: return one.camera_name))
		var found := {}
		for i in all.size():
			await _push(pc.screen, "floor:%d" % i)
			check("a click on it shows floor %s" % str(all[i]), str(app.map.shown) == str(all[i]))
			var boxes := app.map.signs(feed.cameras)
			for one: int in boxes:
				found[one] = true
				check("  %s has a place of its own on it" % feed.cameras[one].camera_name, CameraMap.PLAN.encloses(boxes[one]) and not boxes.keys().any(func(other: int) -> bool: return other != one and (boxes[other] as Rect2).intersects(boxes[one])))
		check("every camera is on the map once (%d)" % found.size(), found.size() == feed.cameras.size() and found.size() > 6)
		check("my own tripod is there as well", feed.cameras.any(func(one: WallCamera) -> bool: return one is TripodCamera))
		var to := feed.cameras.find_custom(func(one: WallCamera) -> bool: return one.camera_name == about[3])
		app.map.show_floor_of(feed.cameras[to])
		await _push(pc.screen, "camera:%d" % to)
		check("a click on a camera switches to it: %s" % feed.name_of_it(), feed.camera == feed.cameras[to])
		await _push(pc.screen, ">")
		await _push(pc.screen, "<")
		await wait(0.1)
		check("the floor follows the picture", str(app.map.shown) == str(app.map.floor_of(feed.camera)))
		# one that is broken, and a floor without power
		feed.cameras[to + 1].broken = true
		await _map_picture(about[1])
		var number: int = app.map.floor_of(feed.camera)
		if number != game.building.floor_of(Building.place(about[0])) or OS.get_cmdline_user_args().has("shots"):
			game.building.live[number] = false
			await _map_picture(about[1] + "_no_power")
			game.building.live[number] = true
		app.map.show_floor_of(feed.cameras.filter(func(one: WallCamera) -> bool: return one is TripodCamera)[0])
		await _map_picture(about[1] + "_tripod")
		feed.cameras[to + 1].broken = false
		var mine: WallCamera = feed.cameras.filter(func(one: WallCamera) -> bool: return one is TripodCamera)[0]
		await _push(pc.screen, "camera:%d" % feed.cameras.find(mine))
		mine.get_parent().remove_child(mine)
		mine.free()
		await wait(0.3)
		check("a tripod that somebody took away is gone from it, and the picture goes on", feed.cameras.size() == found.size() - 1 and feed.camera != null)
		game.computer.close()


func _tripod_in(short: String, tag: int) -> void:
	var one := [Gadgets.KIND, 700.0, 180.0, 1.0, {id = "tripod_camera", tag = tag, broken = false, log = []}]
	game.hauling.stands[Building.place(short)] = [one]
	var level := game.place_called(Building.place(short))
	if level.find_children("*", "", true, false).all(func(node: Node) -> bool: return not node is TripodCamera):
		Gadgets.put_up(level, one)


func _push(screen: DesktopScreen, id: String) -> void:
	screen.pointer = (screen.buttons()[id] as Rect2).get_center()
	screen.click()
	screen.release()
	await wait(0.05)


func _map_picture(called: String) -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("shots"):
		return
	await wait(0.4)
	await _picture("%s/map_%s.png" % [args[-1], called])
