extends "res://dev/locks.gd"
## Development only: water, glass, shutter, fallen ceiling, the barred door and the two keys, each used the
## way a player would, with real key events. After `--`: the folder for pictures.


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	await _water()
	await _glass()
	await _barred()
	await _shutter()
	await _gap()
	await _keys()
	print("WRONG in total: ", bad)
	get_tree().quit()


func go(short: String, x: float) -> void:
	game._show(Building.place(short))
	await stand(x)


func thing(node: String) -> Node:
	return game.level.get_node(node)


## Holds a direction until something is so. Returns whether it was.
func walk(k: Key, what: Callable, seconds := 8.0) -> bool:
	await key(k, true)
	var done := await until(what, seconds)
	await key(k, false)
	return done


func _water() -> void:
	var s := game.survivor
	await go("hall_25_west", 760.0)
	var water := thing("Water1") as LiveWater
	check("the west hall has power and the water is live", water.is_live())
	await walk(KEY_A, func() -> bool: return not game.body.injuries.is_empty())
	check("stepping in gives a shock and throws the survivor back (%d)" % s.world_x, not game.body.injuries.is_empty() and s.world_x > water.position.x + water.half)
	check("it can be heard", heard.any(func(l: float) -> bool: return l >= 0.6))
	await picture("ob_water")
	game.body.injuries.clear()
	var box := game.level.get_children().filter(func(n: Node) -> bool: return n is JunctionBox)[0] as JunctionBox
	check("the junction box is on the near side", box.position.x > water.position.x)
	await stand(box.position.x)
	await press(KEY_E)
	await until(func() -> bool: return not water.is_live())
	check("switched off it is only water, and that plug stays in", not water.is_live() and not game.inventory.has("spark_plug"))
	await stand(760.0)
	await walk(KEY_A, func() -> bool: return s.world_x < 480.0)
	check("and it can be crossed", s.world_x < 490.0 and game.body.injuries.is_empty())


func _glass() -> void:
	var s := game.survivor
	await go("hall_24_north", 1240.0)
	heard.clear()
	await walk(KEY_D, func() -> bool: return s.world_x > 1380.0)
	var loud: float = heard.max() if heard else 0.0
	await stand(1240.0)
	heard.clear()
	await key(KEY_CTRL, true)
	await walk(KEY_D, func() -> bool: return s.world_x > 1380.0, 14.0)
	await key(KEY_CTRL, false)
	var soft: float = heard.max() if heard else 0.0
	check("glass is loud underfoot (%.2f) and quiet when sneaking (%.2f)" % [loud, soft], loud > 0.6 and soft > 0.0 and soft < 0.3)


func _barred() -> void:
	var s := game.survivor
	await go("hall_25_south", 409.0)
	var door := thing("To2507") as LockedDoor
	check("2507 is locked, cannot be picked or kicked", door.locked and door.pins == 0 and door.second_prompt() != "Kick")
	await press(KEY_E)
	await wait(0.3)
	check("and says why", panel() == null and Building.short(game.level.scene_file_path) == "hall_25_south")
	await go("apt_2501", 1682.0)
	game.building.vents_open["apt_2501"] = true
	game._chosen = thing("Vent1")
	await press(KEY_E)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == "duct_25_west", 6.0)
	await until(is_ready, 6.0)
	await walk(KEY_A, func() -> bool: return Building.short(game.level.scene_file_path) == "duct_25_south", 16.0)
	await stand(196.0)
	game._chosen = thing("Out_apt_2507")
	await press(KEY_E)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == "apt_2507", 12.0)
	check("the vent leads into it", Building.short(game.level.scene_file_path) == "apt_2507")
	await until(is_ready, 10.0)
	await wait(0.3)
	var way := game.level.get_children().filter(func(n: Node) -> bool: return n is WedgedDoor)[0] as WedgedDoor
	await stand(way.position.x)
	await picture("ob_wedged")
	await press(KEY_E)
	check("the first press only pushes", await until(func() -> bool: return way.cleared, 6.0) and Building.short(game.level.scene_file_path) == "apt_2507")
	await until(is_ready)
	await picture("ob_wedged_after")
	await press(KEY_E)
	await until(func() -> bool: return Building.short(game.level.scene_file_path) == "hall_25_south", 6.0)
	check("then the door opens from inside", Building.short(game.level.scene_file_path) == "hall_25_south" and not door.locked)
	check("on the near side of the shutter (%d)" % s.world_x, s.world_x < 1000.0)
	await until(is_ready)
	await wait(0.4)
	await press(KEY_E)
	check("and from outside now", await until(func() -> bool: return Building.short(game.level.scene_file_path) == "apt_2507", 6.0))


func _shutter() -> void:
	var s := game.survivor
	await go("hall_25_south", 1250.0)
	var shutter := thing("Shutter") as Shutter
	await walk(KEY_A, func() -> bool: return s.world_x < 1060.0, 4.0)
	check("the shutter stops the survivor (%d)" % s.world_x, s.world_x > shutter.position.x)
	await picture("ob_shutter")
	await stand(1125.0)
	await press(KEY_E)
	await wait(0.3)
	check("without power it does not move", not shutter.is_open)
	check("nor lets a mimic past", game.building.is_barred(game.level.scene_file_path, 400.0, 1400.0))
	await stand(1050.0)
	await key(KEY_E, true)
	check("from the other side it can be pulled up by hand", await until(func() -> bool: return shutter.amount == 1.0, 25.0) and not shutter.is_blocking())
	await key(KEY_E, false)
	shutter.is_open = false
	shutter.amount = 0.0
	var box := game.level.get_children().filter(func(n: Node) -> bool: return n is JunctionBox)[0] as JunctionBox
	if not game.inventory.has("spark_plug"):
		game.inventory.pockets[0] = Item.new("spark_plug")
	await stand(box.position.x)
	await press(KEY_E)
	await until(func() -> bool: return game.level.power)
	check("the plug from the west hall gives it power", game.level.power)
	await stand(1125.0)
	await press(KEY_E)
	await until(func() -> bool: return shutter.amount >= 1.0, 6.0)
	await picture("ob_shutter_open")
	await walk(KEY_A, func() -> bool: return s.world_x < 1000.0, 6.0)
	check("raised, it lets the survivor through (%d)" % s.world_x, s.world_x < 1010.0)
	check("and a mimic", not game.building.is_barred(game.level.scene_file_path, 400.0, 1400.0))


func _gap() -> void:
	var s := game.survivor
	await go("hall_25_east", 1200.0)
	var gap := thing("LowGap") as LowGap
	await walk(KEY_A, func() -> bool: return s.world_x < gap.middle(), 4.0)
	check("nobody walks through the fallen ceiling upright (%d)" % s.world_x, s.world_x > gap.middle() + 30.0)
	await key(KEY_CTRL, true)
	await walk(KEY_A, func() -> bool: return s.world_x < gap.middle() + 4.0, 8.0)
	await key(KEY_CTRL, false)
	await wait(0.3)
	check("below it the survivor stays down", s.crouching)
	await picture("ob_gap")
	check("a mimic can follow", not game.building.is_barred(game.level.scene_file_path, 1200.0, 600.0))
	await walk(KEY_A, func() -> bool: return s.world_x < gap.middle() - 80.0, 8.0)
	await wait(0.3)
	check("and stands up behind it (%d)" % s.world_x, not s.crouching and s.world_x < gap.middle() - 70.0)


func _keys() -> void:
	for pair: Array in [["hall_25_east", "To2506", "key_2506"], ["hall_24_west", "To2401", "key_2401"]]:
		game.inventory.pockets.fill(null)
		game.inventory.hands.fill(null)
		await go(pair[0], 1230.0)
		var door := thing(pair[1]) as LockedDoor
		await stand(door.position.x)
		check("%s is locked" % pair[1], door.locked and door.prompt() != "Unlock it")
		game.inventory.pockets[0] = Item.new(pair[2])
		check("the right key fits", door.prompt() == "Unlock it")
		await press(KEY_E)
		check("and is used up", await until(func() -> bool: return not door.locked) and not game.inventory.has(pair[2]))
