extends Node
## Development only: maps that the map maker builds are played: every way leads where it should, with the Father awake.
## Afterwards the usual building is as it always was. `-- small`, `-- big` or `-- changed` for one of them alone.

var _wrong := 0


func _ready() -> void:
	SaveGame.file = "user://own_map_test.save"
	Menu.shown = true
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "small" in only:
		await _play("small", MapBuilder.own("Small", {below = 0, above = 0, sides = 1, flats = 2, furnished = false}))
	if only.is_empty() or "big" in only:
		await _play("big", MapBuilder.own("Big", {below = 1, above = 2, sides = 4, flats = 3, furnished = true}))
	if only.is_empty() or "changed" in only:
		await _play("changed", _changed())
		await _play("usual", {})
	print("ok own maps" if _wrong == 0 else "WRONG %d" % _wrong)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _bad(what: String) -> void:
	_wrong += 1
	print("WRONG ", what)


## The building of the game with a new flat, a hall made of another one, and a door that was moved.
func _changed() -> Dictionary:
	var map := MapBuilder.original("Changed")
	MapBuilder.add_flat(map, "hall_25_west", "apt_2403")
	MapBuilder.add_flat(map, "hall_24_south", "")
	var hall := MapBuilder.edit(map, "hall_25_south")
	for node: Dictionary in MapBuilder.whole_group(hall, MapCodec.called(hall, "To2507")):
		MapCatalogue._shift(node, Vector2(-30, 0))
	MapBuilder.remove_place(map, "apt_2306")
	return map


func _play(called: String, map: Dictionary) -> void:
	SaveGame.forget(SaveGame.file)
	if map:
		map = GameMap.from_text(JSON.stringify(map, "", false, true))
		if map.is_empty():
			_bad(called + " is not a map any more after it was written")
			return
	GameMap.next = map
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 7}
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	var places := []
	for room: String in Building.ROOMS:
		for one: String in [room, Building.ROOMS[room][1]]:
			if not one in places and Flats.exists(Building.place(one)):
				places.append(one)
	for one: String in Building.CLOSETS.keys() + Building.UPSTAIRS.keys():
		if Flats.exists(Building.place(one)):
			places.append(one)
	for row: Array in Building.STAIRS:
		for one: String in [row[0], row[2]]:
			if not one in places:
				places.append(one)
	for hall: String in Building.HALLS.values().reduce(func(all: Array, ring: Array) -> Array: return all + ring, []):
		for one: String in [hall, Building.duct_by(hall)]:
			if not one in places:
				places.append(one)
	var good := 0
	for here: String in places:
		if not Flats.exists(Building.place(here)):
			_bad("%s: no place %s" % [called, here])
			continue
		var level := game.place_called(Building.place(here))
		for end: Array in [[level.left_to, "FromRight"], [level.right_to, "FromLeft"]]:
			if end[0] and (not Flats.exists(end[0]) or not game.place_called(end[0]).has_node(end[1])):
				_bad("%s: the end of %s leads to %s" % [called, here, end[0]])
		for node in level.get_children():
			if not (node is RoomDoor or node is Closet) or not node.leads_to or here == "stairs_24" and called != "big":
				continue
			var to := game.place_called(node.leads_to) if Flats.exists(node.leads_to) else null
			var mark: Node2D = to.get_node_or_null(NodePath(node.arrive_at if node is RoomDoor else "Inside")) if to else null
			if mark == null:
				_bad("%s: %s.%s leads to %s, %s" % [called, here, node.name, Building.short(node.leads_to), node.arrive_at if node is RoomDoor else "Inside"])
			else:
				good += 1
	var from := Game.APARTMENT
	for place: String in Building.ROOMS:
		if Flats.exists(Building.place(place)) and game.building.route(from, 200.0, Building.place(place), 200.0).is_empty() and place != "office_apartment" and called in ["small", "big"]:
			_bad("%s: no way for the Father from home to %s" % [called, place])
	print("%s: %d places, %d ways, father on %d, soldiers %s" % [called, places.size(), good, Mimic.HOME, GameMap.has_soldiers()])
	for short: String in places.slice(0, 12) if called != "usual" else []:
		game.teleport(Building.place(short))
		if short == places[0]:
			game.mimic.arrive()
		for i in 12:
			await get_tree().process_frame
	for app: String in ["Map"]:
		MapPage.you_are(game)
	SaveGame.write(game, SaveGame.file)
	var kept := SaveGame.read()
	if kept.is_empty() or kept.map.get("name", "") != map.get("name", ""):
		_bad(called + " is not in the save")
	game.queue_free()
	await get_tree().process_frame
	SaveGame.pending = kept
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	if Building.ROOMS.size() == 0 or GameMap.now.get("name", "") != map.get("name", ""):
		_bad(called + " did not come back from the save")
	game.queue_free()
	await get_tree().process_frame
	GameMap.next = {}
