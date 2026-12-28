extends "res://dev/flats.gd"
## Development only: the small things on tables. A lamp is carried to another table and still works, books come off their
## shelf, a mug is taken and stood somewhere else, nothing stands in the air, and all of it is kept in a saved game.
## Give a folder for pictures.


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.4)


func all(kind: Callable) -> Array:
	return game.level.get_children().filter(func(node: Node) -> bool: return not node.is_queued_for_deletion() and kind.call(node))


func point_to(where: Vector2, seconds := 0.7) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		var e := InputEventMouseMotion.new()
		e.position = game.screen.to_screen(where)
		Input.parse_input_event(e)


func press_left(where: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = game.screen.to_screen(where)
		Input.parse_input_event(e)
		await wait(0.05)


func fitting(of: Node) -> Fitting:
	var found := all(func(node: Node) -> bool: return node is Fitting and node.sprite == of)
	return found[0] if found else null


func _ready() -> void:
	SaveGame.file = "user://loose_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _small()
	await _lamp()
	await _stand()
	await _books()
	await _every_place()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _lamp() -> void:
	await go("office_apartment", 1300.0)
	await picture("loose_night")
	var lamp := game.level.get_node_or_null("Nightstand_1") as Sprite2D
	check("the bedside lamp is a thing of its own", lamp != null and fitting(lamp) != null)
	if lamp == null:
		return
	check("with one switch", all(func(node: Node) -> bool: return node is LightSwitch and not node.on_wall and Hauling.box_of(lamp).has_point(node.position)).size() == 1)
	game.inventory.hands.fill(null)
	game.hauling.pick_up(fitting(lamp))
	await wait(0.2)
	check("it can be carried, and its light goes with it", game.hauling.carried == "lamp_night" and not game.level.has_node("Nightstand_1") and all(func(node: Node) -> bool: return node is LightSwitch and not node.on_wall and absf(node.position.x - 1329.0) < 16.0).is_empty())
	game.survivor.place(1080.0)
	game.aim = Vector2(1080.0, 260.0)
	check("not on the bare floor", game.hauling._spot() == Vector2.INF)
	var table := game.level.get_node("Desk") as Sprite2D
	var at := table.position.x + 96.0
	game.survivor.place(at)
	game.aim = Vector2(at - 6.0, 230.0)
	var spot := Vector2.INF
	for x in range(0, 60, 4):
		game.aim.x = table.position.x + 88.0 + x
		spot = game.hauling._spot()
		if spot != Vector2.INF:
			break
	check("on the desk there is room (%s)" % spot, spot != Vector2.INF and absf(spot.y + 39.0 - table.position.y - 40.0) < 2.0)
	game.hauling._leave_at(spot)
	await wait(0.3)
	var switches := all(func(node: Node) -> bool: return node is LightSwitch and not node.on_wall and absf(node.position.x - spot.x - 13.0) < 6.0)
	check("it stands there with its switch", switches.size() == 1 and not game.hauling.is_hauling())
	if switches:
		switches[0].use(game)
		check("and shines", switches[0].is_on())
	await wait(0.4)
	await picture("loose_desk")
	var kept := str(game.hauling.to_save())
	check("and saved", "lamp_night" in kept and "Nightstand_1" in kept)


func _small() -> void:
	await go("office_apartment", 940.0)
	var mug := all(func(node: Node) -> bool: return node is Loose and node.item.id == "mug" and absf(node.position.x - 950.0) < 40.0)
	check("a mug on the desk", mug.size() == 1)
	if mug.is_empty():
		return
	game.inventory.pockets.fill(null)
	mug[0].use(game)
	await wait(0.1)
	check("into the pocket", game.inventory.has("mug") and not is_instance_valid(mug[0]) or mug[0].is_queued_for_deletion())
	game.survivor.place(1329.0)


func _stand() -> void:
	var i := game.inventory.pockets.find_custom(func(item: Item) -> bool: return item != null and item.id == "mug")
	var mug: Item = game.inventory.pockets[i]
	game.survivor.place(1300.0)
	game.bag_screen.open()
	await wait(0.3)
	var way: Array = game.bag_screen._choices([game.inventory.pockets, i, Inventory.POCKETS]).filter(func(one: Array) -> bool: return one[0] == "Place it")
	check("everything carried can be placed", way.size() == 1)
	way[0][1].call()
	var placing := game.hauling.placing
	var spots := game.hauling.spots_for(mug)
	var at := spots.filter(func(one: Array) -> bool: return absf(one[0] - 1329.0) < 40.0)
	check("the free spots on furniture are known (%d), one on the bedside table" % spots.size(), placing.is_going_on() and at.size() > 0)
	if at.is_empty():
		return
	await point_to(Vector2(at[0][0], at[0][2] - 4.0))
	check("the mouse picks it", placing._top == at[0][2])
	await picture("loose_placing")
	await point_to(Vector2(1240.0, 318.0))
	check("the floor takes it, too", placing._top == INF)
	await picture("loose_placing_floor")
	await point_to(Vector2(at[0][0], at[0][2] - 4.0))
	await press_left(Vector2(at[0][0], at[0][2] - 4.0))
	await wait(0.4)
	check("it left the pocket", game.inventory.pockets[i] == null and not placing.is_going_on())
	var there := all(func(node: Node) -> bool: return node is Loose and node.item.id == "mug" and absf(node.position.x - 1329.0) < 24.0)
	check("it stands on its top", there.size() >= 1 and there.any(func(one: Loose) -> bool: return absf(Hauling.box_of(one.sprite).end.y - 222.0 - 39.0) < 2.0))
	await picture("loose_mug")
	var kept := str(game.hauling.to_save())
	check("it is saved", "\"mug\"" in kept and "Desk_2" in kept)


func _books() -> void:
	await go("apt_2508", 1100.0)
	var shelves := all(func(node: Node) -> bool: return node is Books)
	check("shelves hold books (%d)" % shelves.size(), shelves.size() >= 1)
	var before: int = shelves[0]._left(game).size()
	game.inventory.pockets.fill(null)
	check("one can be taken", shelves[0].second_prompt() == "Take a book")
	shelves[0].second_use(game)
	var book := game.inventory.find("book")
	check("it has a title: %s" % (book.title() if book else "-"), book != null and book.room != "" and shelves[0]._left(game).size() == before - 1)
	var kept := SaveGame.items_from(SaveGame.items_of([book]), 1)
	check("and keeps it", kept[0].title() == book.title())
	game.flashlight.on = true
	var had: float = game.needs.levels.sanity
	game.needs.levels.sanity = 0.5
	await Books.read(game, book.room, game.survivor.position)
	check("reading it does good", game.needs.levels.sanity > 0.5 and book.room in game.titles_read)
	game.needs.levels.sanity = had


## Everything laid out stands on something: board under it, and inside its room.
func _every_place() -> void:
	var things := 0
	var wrong := []
	var lamps := 0
	for room: String in Building.ROOMS.keys() + ["hall_26_west", "roof"]:
		var path := Building.place(room)
		if not ResourceLoader.exists(path):
			continue
		var level := game.place_called(path)
		for node in level.get_children():
			if node is Sprite2D and node.has_meta("laid"):
				things += 1
				lamps += 1 if Hauling.LAMPS.has(Hauling.picture_of(node)) else 0
				var box := Hauling.box_of(node)
				var from := str(node.name).rsplit("_", true, 1)[0]
				var base := level.get_node_or_null(from) as Sprite2D
				if base == null or not Hauling.TOPS.has(Hauling.picture_of(base)):
					wrong.append(room + " " + node.name)
					continue
				var tops: Variant = Hauling.TOPS[Hauling.picture_of(base)]
				if not (tops if tops is Array else [tops]).any(func(top: float) -> bool: return absf(base.position.y + top - box.end.y) <= 2.0):
					wrong.append("%s %s %.0f" % [room, node.name, box.end.y - base.position.y])
	check("%d loose things, %d of them lamps, all on a top %s" % [things, lamps, wrong], things > 20 and lamps >= 5 and wrong.is_empty())
