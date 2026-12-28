extends "res://dev/points.gd"
## Development only: the vents of a floor are one ring that can be crawled through all the way, one kick from inside opens
## every grille that is not welded, and a short rope joins the ducts of two floors. After `--`: a folder for pictures.



func _ready() -> void:
	SaveGame.file = "user://tin_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	Stats.levels.strength = 4 # see RopeStrength
	get_window().unfocusable = true
	await wait(0.4)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.clothes_changed.emit()
	game.flashlight.on = true
	_plan()
	await _round()
	await _kicks()
	await _ways_in()
	await _rope()
	await _halls()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func here() -> String:
	return Building.short(game.level.scene_file_path)


func one(called: String) -> Interactable:
	return game.level.get_node(called) as Interactable


func until(done: Callable, longest: float) -> bool:
	var left := longest
	while left > 0.0 and not done.call():
		await get_tree().process_frame
		left -= get_process_delta_time()
	return done.call()


static func _is_welded(room: String) -> bool:
	return Building.VENTS[room][0] == "blocked"


## What the map says, and that every scene says the same.
func _plan() -> void:
	var b := game.building
	for number: int in Building.HALLS:
		var first := Building.place(Building.duct_by(Building.HALLS[number][0]))
		var reached := b.vents_along(first, 100.0).map(func(vent: Array) -> String: return vent[0])
		var missing := Building.VENTS.keys().filter(func(room: String) -> bool: return b.floor_of(Building.place(room)) == number and not room in reached)
		check("floor %d: every grille is in one and the same tin %s" % [number, missing], missing.is_empty())
		var up := Building.RISERS.filter(func(r: Array) -> bool: return r[0].begins_with("duct_%d" % number))
		var down := Building.RISERS.filter(func(r: Array) -> bool: return Building.is_duct(r[0]) and r[2].begins_with("duct_%d" % number))
		check("floor %d: %d up, %d down" % [number, up.size(), down.size()], (number == 26 or up.size() > 0) and (number == 20 or down.size() > 0))
	for path: String in Building.HALLS.values().reduce(func(all: Array, ring: Array) -> Array: return all + ring).map(func(hall: String) -> String: return Building.place(Building.duct_by(hall))):
		var level := Flats.make(path) # with the vents that are added on the way in
		var wrong := []
		if level.width != b.width(path):
			wrong.append("width")
		for vent: Array in b.vents_from(path):
			var node := level.get_node_or_null(("Drop_" if vent[1] == "drop" else "Out_") + vent[0]) as Vent
			if node == null or node.position.x != vent[3] or node.leads_to != vent[2]:
				wrong.append(vent[0])
		for way: Array in b.ways(path):
			if way[3] == Building.Way.RISER and Building.is_duct(way[0]):
				var riser := level.get_node_or_null("Riser") as DuctRiser
				if riser == null or riser.position.x != way[1] or riser.leads_to != way[0]:
					wrong.append(way[0])
			elif way[3] == Building.Way.CORNER and way[0] != (level.right_to if way[1] > 100.0 else level.left_to):
				wrong.append(way[0])
		check("%s is drawn as the map says %s" % [Building.short(path), wrong], wrong.is_empty())
		level.free()


## All the way round floor 25 on hands and knees.
func _round() -> void:
	await go("duct_25", 300.0)
	game.survivor.crouch_at_once()
	await wait(0.4)
	var been := [here()]
	var stood := false
	var began := Time.get_ticks_msec()
	game.keys_work = false
	Engine.time_scale = 4.0
	while been.size() < 5 and Time.get_ticks_msec() - began < 40000:
		game.survivor.direction = 1.0
		await get_tree().process_frame
		stood = stood or not game.survivor.crouching
		if here() != been[-1]:
			been.append(here())
			if been.size() == 2:
				Engine.time_scale = 1.0
				await wait(0.8)
				await picture("tin_corner")
				Engine.time_scale = 4.0
	game.survivor.direction = 0.0
	Engine.time_scale = 1.0
	game.keys_work = true
	check("once round the floor and back: %s" % [been], been == ["duct_25", "duct_25_east", "duct_25_south", "duct_25_west", "duct_25"])
	check("never standing up in there", not stood)


## From every room into its own stretch, beside its own grille.
func _ways_in() -> void:
	for room: String in Building.VENTS:
		if _is_welded(room):
			continue
		await go(room, Building.VENTS[room][1])
		one("Vent1").use(game)
		await until(func() -> bool: return here() == Building.duct_of(room), 3.0)
		await wait(0.4)
		check("%s leads into %s" % [room, here()], here() == Building.duct_of(room) and absf(game.survivor.world_x - Building.VENTS[room][2]) < 40.0)


func _kicks() -> void:
	var b := game.building
	for room: String in Building.VENTS:
		b.vents_open.erase(room)
		await go(Building.duct_of(room), Building.VENTS[room][2])
		var out := one("Out_" + room) as Vent
		out.use(game)
		await until(func() -> bool: return b.vents_open.has(room), 1.5)
		await wait(0.5)
		check("%s: %s" % [room, "one kick" if out.is_off() else "welded"], out.is_off() != (_is_welded(room)))
	await go("duct_24", 122.0)
	one("Out_apt_2403").use(game)
	await until(func() -> bool: return here() == "apt_2403", 3.0)
	await wait(0.8)
	check("and out into the room (%s)" % here(), here() == "apt_2403" and not game.survivor.crouching)


func _rope() -> void:
	var b := game.building
	game.inventory.hands = [null, null]
	game.inventory.pockets = [null, null, null, null]
	await go("duct_24_east", 340.0)
	var riser := one("Riser") as DuctRiser
	check("without a rope one only looks: %s" % riser.seen_as(), riser.prompt() == "Look up")
	await picture("tin_up")
	riser.use(game)
	await wait(0.5)
	check("and stays", here() == "duct_24_east" and not riser.has_rope())
	game.inventory.pockets[0] = Item.new("short_rope")
	riser.use(game)
	await until(riser.has_rope, 5.0)
	await wait(0.6)
	check("a short rope catches: %s" % riser.prompt(), riser.has_rope() and not game.inventory.has("short_rope") and riser.prompt() == "Climb up to floor 25")
	await picture("tin_rope")
	riser.use(game)
	check("up to the next floor", await until(func() -> bool: return here() == "duct_25_east", 9.0))
	await wait(0.8)
	check("still on hands and knees, beside the hole", game.survivor.crouching and absf(game.survivor.world_x - 230.0) < 60.0)
	await picture("tin_down")
	riser = one("Riser") as DuctRiser
	check("from here: %s, %s" % [riser.prompt(), riser.second_prompt()], riser.prompt() == "Climb down to floor 24" and riser.second_prompt() == "Untie the rope")
	SaveGame.write(game)
	b.duct_ropes.clear()
	SaveGame.apply(game, SaveGame.read())
	check("a save remembers the rope", riser.has_rope())
	riser.use(game)
	check("down again", await until(func() -> bool: return here() == "duct_24_east", 9.0))
	await wait(0.8)
	await go("duct_25_east", 230.0)
	riser = one("Riser") as DuctRiser
	riser.second_use(game)
	check("untied, it is carried again", not riser.has_rope() and game.inventory.has("short_rope"))
	riser.use(game)
	await until(riser.has_rope, 4.0)
	check("and it can be tied from above", riser.has_rope())
	await wait(0.6)
	game.inventory.pockets[1] = Item.new("phone")
	game.bag_screen.open()
	game.bag_screen._open_phone(game.inventory.pockets[1])
	(game.bag_screen.page as PhonePage).set("app", "Map")
	await wait(0.3)
	await picture("tin_map")
	game.bag_screen.close()


## What the cupboards were for: out of sight in a moment, and nobody in the hall sees anybody.
func _halls() -> void:
	await go("hall_24_east", Building.VENTS["hall_24_east"][1] + 60.0)
	for node in game.level.get_children(): # gone in the finished game
		if node.name.begins_with("Cupboard"):
			node.free()
	await wait(0.4)
	await picture("tin_hall")
	check("in the hall: %s" % one("Vent1").prompt(), one("Vent1").prompt() == "Crawl into the vent" and one("Vent1").position.x == 652.0)
	for hall: String in ["hall_24_east", "hall_25_south"]:
		check("%s: nothing looks through the floor grille" % hall, not game.mimic._spot_above(Building.place(hall), 0.0).is_empty() and game.mimic._spot_above(Building.place(hall), 0.0)[2] == Building.place(hall) and game.mimic._spot_above(Building.place(hall), 0.0)[3] != Building.VENTS[hall][1])
