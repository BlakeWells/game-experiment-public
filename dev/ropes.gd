extends "res://dev/locks.gd"
## Development only: every balcony, the sheet rope with its grip, slipping, falling, the locked glass door and
## the elevator, played with real key events. After `--`: the folder for pictures.


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	Stats.levels.strength = 4 # see RopeStrength
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	await _all_balconies()
	await _climbing()
	await _locked_glass()
	await _slipping()
	await _elevator()
	print("WRONG in total: ", bad)
	get_tree().quit()


func go(short: String, x: float) -> void:
	game._show(Building.place(short))
	await stand(x)


func out(short: String) -> void:
	await go(short, game.place_called(Building.place(short)).get_node("BalconyDoor").position.x)
	game._chosen = game.level.get_node("BalconyDoor")
	await press(KEY_E)
	await until(func() -> bool: return game._is_on_balcony(), 4.0)


func rope() -> SheetRope:
	return game.level.get_node("SheetRope")


func _all_balconies() -> void:
	for short: String in Building.ROOMS:
		if short.begins_with("machine_") or short in ["storage_24", "maintenance_23", "laundry_23", "storage_22_north", "storage_22_east", "laundry_22", "maintenance_22", "vending_22", "mailroom_20", "checkpoint_20", "security_26", "apt_2606"]:
			continue
		await out(short)
		var there := game.level.scene_file_path == Game.BALCONY and game.balcony_of == short
		var named := game.level.floor_number == Building.new(game).floor_of(Building.place(short))
		await press(KEY_E)
		await until(func() -> bool: return game.level.scene_file_path != Game.BALCONY and not game._travelling, 4.0)
		check("%s has a balcony, and the way back in leads there" % short, there and named and game.level.scene_file_path == Building.place(short))


func _climbing() -> void:
	var s := game.survivor
	await out("apt_2504")
	await press(KEY_S)
	check("without a rope there is no way down", game.climb == null and not game.building.ropes.has("apt_2504"))
	game.inventory.pockets[0] = Item.new("sheet_rope")
	await wait(0.2)
	await picture("ro_untied")
	await press(KEY_S)
	await wait(0.3)
	check("the rope is tied to the railing", rope().tied and not game.inventory.has("sheet_rope"))
	await picture("ro_tied")
	await press(KEY_S)
	await wait(0.2)
	check("and climbed", game.climb != null and s._clip == "climb")
	await key(KEY_S, true)
	await wait(1.4)
	await picture("ro_down_1")
	var tired := game.climb.grip
	await key(KEY_S, false)
	await wait(1.6)
	check("moving costs grip (%.2f) and resting gives it back (%.2f)" % [tired, game.climb.grip], tired < 0.9 and game.climb.grip > tired + 0.08)
	await key(KEY_S, true)
	await until(func() -> bool: return game.balcony_of == "apt_2404", 8.0)
	await key(KEY_S, false)
	await wait(0.5)
	await picture("ro_down_2")
	check("halfway it is the balcony of 2404", rope().from_above and not rope().tied and game.level.floor_number == 24)
	await until(func() -> bool: return game.climb.grip > 0.95, 6.0)
	await key(KEY_S, true)
	await until(func() -> bool: return game.climb == null, 8.0)
	await key(KEY_S, false)
	await wait(0.6)
	await picture("ro_below")
	check("down on the lower balcony, unhurt", game.survivor._clip != "climb" and game._is_on_balcony() and game.body.injuries.is_empty())
	await press(KEY_W)
	await wait(0.2)
	var up := 0.0
	while game.climb and up < 40.0: # climbs and rests
		await key(KEY_W, true)
		await until(func() -> bool: return game.climb == null or game.climb.grip < 0.4, 6.0)
		await key(KEY_W, false)
		await until(func() -> bool: return game.climb == null or game.climb.grip > 0.95, 8.0)
		up += 1.0
	await wait(0.4)
	check("and up again", game.balcony_of == "apt_2504" and game._is_on_balcony())
	var kept := SaveGame.collect(game)
	check("a save knows the rope and the balcony", kept.ropes == {"apt_2504": true} and kept.balcony_of == "apt_2504")
	await press(KEY_X)
	await wait(0.2)
	check("untied, it is a rope in the pocket again", game.inventory.has("sheet_rope") and game.building.ropes.is_empty() and not rope().tied)


func _locked_glass() -> void:
	game.building.ropes["apt_2504"] = true
	game.balcony_of = "apt_2404"
	game.resume(Game.BALCONY, 312.0)
	await wait(0.4)
	var door := game.balcony_door()
	door.opened = false
	check("from outside the door of 2404 is locked", door.locked and door.prompt_outside() == "Break the glass")
	game.inventory.pockets[1] = Item.new("lockpick")
	check("a lockpick would do", door.prompt_outside() == "Pick the lock")
	await press(KEY_E)
	await until(func() -> bool: return panel() != null, 3.0)
	await wait(1.6)
	await picture("ro_pick")
	check("it can be picked from the balcony", panel() != null)
	door._lock.on_open.call()
	if panel():
		panel().stop()
	await until(func() -> bool: return game._is_on_balcony(), 3.0)
	check("afterwards one can go in", game._is_on_balcony() and door.prompt_outside() == "Go in")
	game.inventory.pockets[1] = null
	game.balcony_of = "apt_2401"
	game.balcony_door().opened = false
	game.resume(Game.BALCONY, 312.0)
	await wait(0.3)
	heard.clear()
	await press(KEY_E)
	await until(func() -> bool: return game.balcony_door().broken, 3.0)
	await wait(0.3)
	check("without one the glass breaks, for everyone to hear", game.balcony_door().broken and heard.any(func(l: float) -> bool: return l > 0.9))
	await press(KEY_E)
	await until(func() -> bool: return game.level.scene_file_path != Game.BALCONY and not game._travelling, 4.0)
	await wait(0.7)
	await picture("ro_broken")
	check("and leads into 2401", game.level.scene_file_path == Building.place("apt_2401"))


func _slipping() -> void:
	game.building.ropes["apt_2504"] = true
	game.balcony_of = "apt_2504"
	game.resume(Game.BALCONY, 312.0)
	game.body.injuries.clear()
	await wait(0.4)
	await press(KEY_S)
	await wait(0.2)
	game.climb.grip = 0.05
	await key(KEY_S, true)
	await until(func() -> bool: return game.climb.is_slipping(), 4.0)
	await key(KEY_S, false)
	await picture("ro_slips")
	await press(KEY_E)
	await wait(0.2)
	check("slipping, E grabs hold again and burns a hand", game.climb and not game.climb.is_slipping() and game.body.injuries.size() == 1 and game.body.injuries[0].kind == "burn")
	game.climb.lower = 10.0
	game.climb.grip = 0.01
	await key(KEY_S, true)
	await until(func() -> bool: return game._dying, 25.0)
	await key(KEY_S, false)
	check("nobody survives letting go up there", game._dying and game.climb == null)
	await until(func() -> bool: return not game._dying and not game._travelling, 20.0)
	await wait(0.3)


func _elevator() -> void:
	await go("hallway", 571.0)
	var lift := game.level.get_node("LookLift") as Lift
	check("the elevator is dead while the generators of 24 and 25 stand still", not lift.runs(24 if lift._here() == 25 else 25))
	await press(KEY_E)
	await wait(0.4)
	check("and stays shut", lift.amount == 0.0)
	game.building.generator_of(24).start_for(game, Building.place("machine_room"))
	check("one of them is not enough", not lift.runs(24 if lift._here() == 25 else 25))
	game.building.generator_of(25).start_for(game, Building.place("machine_25"))
	check("with both of them it runs", lift.runs(24 if lift._here() == 25 else 25))
	await press(KEY_E)
	await until(func() -> bool: return lift.is_open(), 12.0)
	await picture("ro_lift")
	check("it comes and opens", lift.is_open())
	await press(KEY_E)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == "hall_24_north" and not game._travelling, 12.0)
	await picture("ro_lift_24")
	check("and rides down to floor 24", Building.short(game.level.scene_file_path) == "hall_24_north" and absf(game.survivor.world_x - 605.0) < 30.0)
