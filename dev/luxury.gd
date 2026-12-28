extends "res://dev/ropes.gd"
## Development only: floor 22. Its door on the stairs, the way in over the balconies of 23, the upper storeys, and who
## stands behind the doors that are left on 23.


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	Stats.levels.strength = 4
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	await _stairs()
	for from: String in ["apt_2301", "apt_2304", "apt_2306", "apt_2308"]:
		await _down(from)
	await _upstairs()
	await _way_out()
	_who_lives_there()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _floor_door(place: String) -> FloorDoor:
	return game.place_called(Building.place(place)).find_children("*", "FloorDoor", true, false)[0]


func _opens(from: String, to: String) -> bool:
	return game.building.ways(Building.place(from)).any(func(way: Array) -> bool: return way[0] == Building.place(to) and not game.building._is_chained(way, Building.place(from)))


func _stairs() -> void:
	check("floor 22 has no power at the start", not game.building.live[22] and game.building.floor_22_shut)
	await go("stairs_22", 420.0)
	_floor_door("stairs_22").use(game)
	await wait(1.0)
	check("from the stairs its door stays shut", game.level.scene_file_path == Building.place("stairs_22"))
	check("nobody else gets in there or leaves", not _opens("stairs_22", "hall_22_south") and not _opens("hall_22_south", "stairs_22"))
	game.building.live[22] = true
	check("with power it opens", _floor_door("stairs_22").prompt() == "Hallway" or _floor_door("stairs_22")._is_open(game))
	game.building.live[22] = false


func _down(from: String) -> void:
	await out(from)
	game.inventory.pockets[0] = Item.new("sheet_rope")
	await press(KEY_S)
	await wait(0.3)
	await press(KEY_S)
	var goes := 0
	while game.climb and goes < 12: # climbs and rests
		await key(KEY_S, true)
		await until(func() -> bool: return game.climb == null or game.climb.grip < 0.35, 6.0)
		await key(KEY_S, false)
		await until(func() -> bool: return game.climb == null or game.climb.grip > 0.95, 8.0)
		goes += 1
	await wait(0.6)
	check("a rope from %s leads down to %s" % [from, Building.BELOW[from]], game.balcony_of == Building.BELOW[from] and game._is_on_balcony() and game.level.floor_number == 22 and game.body.injuries.is_empty())
	check("whose glass door is shut, but can be broken", game.balcony_door().locked and game.balcony_door().prompt_outside() == "Break the glass")
	await press(KEY_E)
	await until(func() -> bool: return game.balcony_door().broken, 3.0)
	await wait(0.4)
	await press(KEY_E)
	await until(func() -> bool: return game.level.scene_file_path != Game.BALCONY and not game._travelling, 5.0)
	check("and behind it one is inside", game.level.scene_file_path == Building.place(Building.BELOW[from]))
	game.body.injuries.clear()


func _upstairs() -> void:
	for flat: String in ["apt_2201", "apt_2202", "apt_2203", "apt_2204"]:
		var above := flat + "_up"
		await go(flat, Building.WIDTHS[flat] * 0.5)
		var there := game.building.route(Building.place(flat), 300.0, Building.place(above), 300.0)
		var back := game.building.route(Building.place(above), 300.0, Building.place("hall_22_north"), 300.0)
		check("%s has a second storey, there and back" % flat, not there.is_empty() and not back.is_empty())


func _way_out() -> void:
	await go("hall_22_south", 780.0)
	_floor_door("hall_22_south").use(game)
	await until(func() -> bool: return game.level.scene_file_path == Building.place("stairs_22") and not game._travelling, 5.0)
	check("from the hall it opens, and stays open", game.level.scene_file_path == Building.place("stairs_22") and not game.building.floor_22_shut and _opens("stairs_22", "hall_22_south"))
	_floor_door("stairs_22").use(game)
	await until(func() -> bool: return game.level.scene_file_path == Building.place("hall_22_south") and not game._travelling, 5.0)
	check("and in again from the stairs", game.level.scene_file_path == Building.place("hall_22_south"))
	var kept: Dictionary = SaveGame.collect(game)
	check("a save knows it", kept.floor_22_shut == false)


func _who_lives_there() -> void:
	for gone: String in ["apt_2302", "apt_2305", "apt_2307", "apt_2309", "apt_2205"]:
		check("%s is gone" % gone, not Building.ROOMS.has(gone) and not Building.WIDTHS.has(gone))
	var missing := []
	for from in 60:
		var played: String = Careers.PLAYED[from % Careers.PLAYED.size()]
		var deal := Flats.roll(from, played)
		for name: String in Flats.FIRST:
			if not name in deal.values():
				missing.append([from, name])
		for file: String in Flats.ready_ones().map(Flats.flat_of):
			if Flats.career_of(file) in Careers.PLAYED and not file in deal.values() and Flats.career_of(file) != played:
				missing.append([from, file])
	check("everybody who matters has a door in 60 deals (%s)" % [missing.slice(0, 4)], missing.is_empty())
