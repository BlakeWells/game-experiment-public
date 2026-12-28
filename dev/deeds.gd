extends "res://dev/belongings.gd"
## Development only: Alt and right click, and what the actions do. Give a folder for pictures.


func sprite(id: String) -> Sprite2D:
	for node in game.level.get_children():
		if node is Sprite2D and Hauling.picture_of(node).get_slice("_bare", 0) == id and not node.is_queued_for_deletion():
			return node
	return null


func open(id: String) -> Array:
	var on := sprite(id)
	game.actions.open_at(on.position + on.texture.get_size() * Vector2(0.5, 0.6))
	return game.actions.choices.map(func(one: Array) -> String: return one[0])


## Picks something from the list and waits until it is done.
func do(id: String, words: String, longest := 9.0) -> bool:
	var names := open(id)
	if not words in names:
		print("      ", id, " offers ", names)
		return false
	game.actions.pick(names.find(words))
	await until(func() -> bool: return game._goal == null, 12.0)
	await wait(0.2)
	return await until(func() -> bool: return game.survivor.is_free() and not game._travelling, longest)


func bright() -> void:
	game.building.live = {26: true, 25: true, 24: true, 23: true}
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	for light in game.level.find_children("*", "PixelLight", true, false):
		light.switched_on = light.kind == PixelLight.Kind.LAMP
	game.level.set_power(true)


func _ready() -> void:
	SaveGame.file = "user://deeds_test.save"
	SaveGame.forget(SaveGame.file)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.4)
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	var part := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "1"
	if part == "1":
		await _every_picture()
		await _click()
		await _soft()
	else:
		await _loud()
		await _doors()
		await _kept()
	print("%d WRONG in total: %d" % [bad, bad])
	get_tree().quit()


func _every_picture() -> void:
	var unknown := {}
	var bare := {}
	for room: String in Building.WIDTHS:
		if not ResourceLoader.exists(Building.place(room)):
			continue
		for node in game.place_called(Building.place(room)).get_children():
			if node is Sprite2D and node.visible and node.texture and not node.centered and not node.has_meta("loose"):
				var id := Hauling.picture_of(node).get_slice("_bare", 0)
				if not Things.ALL.has(id) and not id.begins_with("wall_") and not id.begins_with("front_") and not id in ["bulkhead", "escape_rail", "hallway_wall", "apartment_wall", "lamp", "exit_sign", "vending_shine", "balcony", "chain", "shaft"]:
					unknown[id] = room
	check("everything has a name and a list %s" % [unknown], unknown.is_empty())


func _click() -> void:
	await go("apt_2508", 1200.0)
	bright()
	var chair := sprite("armchair")
	aim_at(chair.position + chair.texture.get_size() / 2.0)
	game._mouse_rests = 0.0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.alt_pressed = true
	click.position = game._mouse
	game._input(click)
	check("Alt and right click opens a list for the armchair: %s" % game.actions.title, game.actions.visible and game.actions.title == "Armchair" and game.actions.choices.size() >= 5)
	await picture("deeds_list")
	check("Escape closes it", game.actions.press(KEY_ESCAPE) and not game.actions.visible)
	var names := open("fridge")
	check("the fridge can also be searched: %s" % [names], names.any(func(one: String) -> bool: return one.begins_with("Search")))
	game.actions.close()


func _soft() -> void:
	game.needs.levels.sanity = 0.4
	check("sitting down", await do("armchair", "Sit down for a while"))
	check("calms", game.needs.levels.sanity > 0.42)
	check("the cushions can be searched", await do("armchair", "Look between the cushions"))
	check("once", not "Look between the cushions" in open("armchair"))
	await do("armchair", "Cut cloth from it")
	check("cutting needs something sharp", not game.inventory.has("cloth"))
	game.inventory.pockets = [Item.new("glass_shard"), null, null, null]
	await do("armchair", "Cut cloth from it")
	check("two pieces of cloth", game.inventory.count("cloth") == 2)
	check("a book from the bookcase", await do("bookcase", "Read a chapter") and not "Read a chapter" in open("bookcase"))
	var hour := game.clock.hour
	check("the kitchen wiped down", await do("kitchen_wood", "Wipe it down") and game.clock.hour > hour)
	for node in game.level.get_children():
		if node is SideDoor:
			node.is_open = true
	game.traces.dirt = 0.8
	check("shoes cleaned at the sink %s" % await do("vanity", "Clean my shoes", 14.0), game.traces.dirt < 0.1)
	print("      dirt ", game.traces.dirt, " ", game.thought.text, " ", game.survivor.world_x)
	check("under the bed", await do("bed_red", "Look under it"))
	game.inventory.pockets = [Item.new("water"), null, null, null]


func _loud() -> void:
	await go("apt_2508", 1500.0)
	bright()
	heard.clear()
	var dresser := sprite("dresser")
	var laptop: Laptop = game.level.get_children().filter(func(node: Node) -> bool: return node is Laptop)[0]
	var at := dresser.position.x
	await do("dresser", "Push it to the left")
	check("not with a laptop on it", dresser.position.x == at)
	game.inventory.pockets = [Item.new("screwdriver"), null, null, null]
	seed(3)
	var names := open("dresser")
	check("a laptop comes apart: %s" % [names], await do("dresser", "Take it apart for parts") and (not is_instance_valid(laptop) or laptop.is_queued_for_deletion()))
	check("which leaves parts or a bang", game.inventory.has("electric_scrap") or heard.max() > 0.9)
	heard.clear()
	await do("dresser", "Push it to the right")
	check("the dresser moved, loudly", dresser.position.x == at + 44.0 and heard.max() >= 0.6)
	for i in 2:
		print("      push ", await do("dresser", "Push it to the right"), " ", dresser.position.x, " ", game.thought.text, " ", game.survivor.world_x)
	check("until it stands in front of the door", game.actions.blocks_door(game.level) and game.is_locked("apt_2508"))
	await picture("deeds_blocked")
	var door: RoomDoor = game.level.get_node("ToHallway")
	door.use(game)
	check("nobody walks out past it", not game._travelling)
	await go("apt_2403", 1000.0)
	bright()


func _doors() -> void:
	await go("office_apartment", 1500.0)
	bright()
	heard.clear()
	check("smashing the mirror", await do("mirror", "Smash the glass", 12.0) if await _to_bathroom() else false)
	check("everyone hears it, and a shard lies there", heard.max() >= 1.0 and floor_items("glass_shard") == 1)
	await picture("deeds_mirror")
	game.survivor.place(1600.0)
	await wait(0.2)
	game.actions.open_at(Vector2(1650, 220))
	var names := game.actions.choices.map(func(one: Array) -> String: return one[0])
	check("at the front door one can listen, look and knock: %s" % [names], "Listen at the door" in names and "Look through the peephole" in names and "Knock" in names)
	game.actions.close()


func _to_bathroom() -> bool:
	for node in game.level.get_children():
		if node is SideDoor:
			node.is_open = true
			node.amount = 1.0
	game.survivor.place(330.0)
	await wait(0.3)
	return true


func _kept() -> void:
	var kept := game.actions.to_save()
	var again := Actions.new()
	again.from_save(kept)
	check("all of it is kept", again.moved == game.actions.moved and again.done == game.actions.done and again.moved.size() == 1)
	again.free()
	var fresh: Level = (load(Building.place("apt_2508")) as PackedScene).instantiate()
	fresh.scene_file_path = Building.place("apt_2508")
	SaveGame.restore_place(fresh, SaveGame.keep_place(game.place_called(Building.place("apt_2508"))))
	var x: float = (fresh.get_node("Dresser1") as Node2D).position.x
	game.actions.fit_out(fresh, Building.place("apt_2508"))
	check("and the dresser stands there again", (fresh.get_node("Dresser1") as Node2D).position.x == x + 132.0)
	fresh.free()
