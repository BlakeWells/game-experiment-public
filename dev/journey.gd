extends "res://dev/route.gd"
## Development only: plays the rest of the building with real keys, without the mimic. After `--`: the folder
## for pictures, then 3 for the west hall to the axe, 4 for the generator, 5 for 2401 and the exit, 7 for 2508
## and the shutter, 8 for 2404, 2408 and 2403, 9 for the part for the radio on 23 through the vent, or 6 for a picture of every place as it really looks.


func _ready() -> void:
	seed(4)
	began = Time.get_ticks_msec()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.6)
	var part := OS.get_cmdline_user_args().slice(1)
	if not "6" in part:
		game.inventory.pockets.fill(null)
		game.inventory.hands.fill(null)
	if part.is_empty() or "3" in part:
		await _floor_25()
	if part.is_empty() or "4" in part:
		await _generator()
	if part.is_empty() or "5" in part:
		await _exit()
	if part.is_empty() or "7" in part:
		await _south()
	if part.is_empty() or "8" in part:
		await _rooms_24()
	if part.is_empty() or "9" in part:
		await _radio_part()
	if "6" in part:
		await _tour()
	print("WRONG in total: ", bad)
	get_tree().quit()


## Past the steel door: the way in and out for the survivor. No key, no tool, no crowbar.
func _radio_part() -> void:
	Stats.levels.perception = 5
	await begin("hall_23_south", 600.0)
	(game.place_called(Building.place("maintenance_23")).get_node("Stash3") as Stash)._fill()
	done("the steel door is shut", game.is_locked("maintenance_23") and thing("ToMain").prompt() != "")
	if not await pass_to("Vent1", "duct_23_south"):
		return
	await kick_in("Out_maintenance_23")
	if not await pass_to("Out_maintenance_23", "maintenance_23"):
		return
	await open_up("InnerDoor1")
	await take("Stash3", PoliceRadio.PART)
	if not await pass_to("Vent1", "duct_23_south"):
		return
	await pass_to("Out_hall_23_south", "hall_23_south")
	done("with the part, and the steel door still shut", game.inventory.has(PoliceRadio.PART) and game.is_locked("maintenance_23"))


func here() -> String:
	return Building.short(game.level.scene_file_path)


func begin(place: String, x: float) -> void:
	game._show(Building.place(place))
	await stand(x)


## Through a door, a vent or a push.
func pass_to(door: String, to: String, seconds := 12.0) -> bool:
	if not await use(door):
		return false
	var there := await until(func() -> bool: return here() == to and not game._travelling and (is_ready() or game.level.low), seconds)
	await wait(0.4)
	done("%s leads to %s" % [door, to], there)
	await picture("j_" + to)
	return there


## A loose grille gives way in the end.
func kick_in(which: String) -> void:
	var grille := thing(which) as Vent
	await walk(grille.position.x)
	for i in 5:
		if not grille.is_off():
			if game.level.low:
				grille.use(game)
			else:
				grille.second_use(game)
			await wait(1.0)
			await until(func() -> bool: return is_ready() or game.level.low, 3.0)
	done("%s is off" % which, grille.is_off())


## Out of the end of a hall and round the corner.
func corner(x: float, to: String) -> bool:
	await walk(x)
	var there := await until(func() -> bool: return here() == to and not game._travelling, 3.0)
	await wait(0.4)
	done("round the corner to %s" % to, there)
	await picture("j_" + to)
	return there


func open_up(door: String) -> void:
	var it := thing(door) as SideDoor
	if it.is_blocking():
		await use(door)
		await until(func() -> bool: return not it.is_blocking(), 2.0)
		done("%s opens" % door, not it.is_blocking())


## Opens a box, a cupboard or an open safe, and takes something with a click.
func take(from: String, id: String) -> bool:
	await use(from)
	await until(func() -> bool: return game.bag_screen.searched() != null and game.bag_screen.is_known(), 4.0)
	await wait(1.2)
	await picture("j_%s_%s" % [here(), from])
	var it := thing(from)
	var items: Array = it.inside.items if it is Safe else (it as Stash).items
	for one: Array in game.bag_screen.spots():
		var item: Item = one[0][one[1]]
		if item and _is(item, id) and is_same(one[0], items):
			for down: bool in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = game.bag_screen.on_screen((one[3] as Rect2).get_center())
				e.pressed = down
				Input.parse_input_event(e)
				await wait(0.1)
			break
	var got: bool = game.inventory.has_card(id.get_slice(":", 1)) if ":" in id else game.inventory.has(id)
	done("%s taken from %s" % [id, from], got)
	await press(KEY_ESCAPE)
	await until(is_ready, 2.0)
	await wait(0.3)
	return got


func read(note: String) -> void:
	await use(note)
	await wait(0.5)
	await picture("j_%s_%s" % [here(), note])
	done("%s can be read" % note, close_up() != null)
	if close_up(): # else Esc would open the menu
		await press(KEY_ESCAPE)
	await wait(0.3)


func under(x: float) -> void:
	await key(KEY_CTRL, true)
	await walk(x)
	await key(KEY_CTRL, false)
	await wait(0.3)
	done("past the fallen ceiling", absf(game.survivor.world_x - x) < 30.0)


func _floor_25() -> void:
	await begin("hall_25_west", 1200.0)
	await use("JunctionBox")
	await until(func() -> bool: return not game.level.power, 2.0)
	done("it is switched off, the plug has melted in", not game.level.power and not game.inventory.has("spark_plug"))
	await picture("j_west_dark")
	await walk(480.0)
	done("across the water unhurt", game.body.injuries.is_empty() and game.survivor.world_x < 500.0)
	if (thing("To2501") as Interactable).get("locked"):
		done("2501 is locked, %d pins, kicks %d" % [thing("To2501").pins, thing("To2501").sturdy], true)
		game.inventory.pockets[3] = Item.new("lockpick")
		await open_lock("To2501")
	if not await pass_to("To2501", "apt_2501"):
		return
	await kick_in("Vent1")
	if not await pass_to("Vent1", "duct_25_west") or not await corner(-40.0, "duct_25_south") or not await pass_to("Out_apt_2507", "apt_2507"):
		return
	await take(holder("keycard:apt_2506"), "keycard:apt_2506")
	await use("ToHallway")
	await until(func() -> bool: return thing("ToHallway").cleared, 5.0)
	done("the chair is out of the way", thing("ToHallway").cleared)
	await pass_to("ToHallway", "hall_25_south")
	done("2508 is on this side of the shutter, without the plug", thing("Shutter").position.x > 789.0 and not thing("Shutter").is_open)
	await walk(1000.0)
	await picture("j_shutter")
	await corner(-40.0, "hall_25_east")
	await under(880.0)
	await use("To2506")
	await wait(0.4)
	done("the card of 2506 opens it", not thing("To2506").locked)
	await pass_to("To2506", "apt_2506")
	await open_up("InnerDoor3")
	await open_up("InnerDoor2")
	await read("Note1")
	await take(holder("keycard:apt_2401"), "keycard:apt_2401")
	await pass_to("ToHallway", "hall_25_east")
	await take("InAxeCase", "fire_axe")


func _generator() -> void:
	await begin("hall_24_north", 700.0)
	game.inventory.pockets[0] = Item.new("spark_plug") # from a safe or from upstairs
	await corner(1740.0, "hall_24_east")
	if not await pass_to("To2406", "apt_2406"):
		return
	if not await pass_to("Vent1", "duct_24_east"):
		return
	await kick_in("Out_machine_room")
	if not await pass_to("Out_machine_room", "machine_room"):
		return
	await read("Note1")
	await use("Generator")
	await wait(0.4)
	done("the plug fits", thing("Generator").has_plug)
	for i in Generator.PULLS:
		await until(is_ready, 2.0)
		await key(KEY_E, true)
		await wait(Generator.PULL_TAKES + 0.15)
		await key(KEY_E, false)
		await wait(0.4)
	done("it runs, and the floor has power", thing("Generator").running and game.building.live[24])
	await picture("j_running")
	await pass_to("ToHallway", "hall_24_east")
	done("the east hall stays dark, its box is empty", not game.level.power and not (thing("JunctionBox") as JunctionBox).plug)


func _exit() -> void:
	game.building.live[24] = true
	await begin("hall_24_north", 240.0)
	game.inventory.pockets[0] = Item.new("key_2401")
	await corner(-40.0, "hall_24_west")
	await use("To2401")
	await wait(0.4)
	done("the card of 2401 opens it", not thing("To2401").locked)
	await pass_to("To2401", "apt_2401")
	await open_up("InnerDoor2")
	await read("Note1")
	await use("Safe1")
	await wait(0.4)
	await type("1947")
	await wait(0.4)
	done("the safe opens", thing("Safe1").is_open)
	await until(is_ready, 2.0)
	if game.bag_screen.visible:
		await press(KEY_ESCAPE)
	await take("Safe1", "spark_plug")
	await pass_to("ToHallway", "hall_24_west")
	await under(700.0)
	await corner(-40.0, "hall_24_south")
	done("the exit has no power yet", not game.level.power)
	await use("JunctionBox")
	await until(func() -> bool: return game.level.power, 2.0)
	done("the plug from the safe wakes it", game.level.power)
	await reach_for("ExitDoor")
	done("the exit offers: %s" % thing("ExitDoor").prompt(), thing("ExitDoor").prompt() == "Go down")
	await picture("j_exit")
	await press(KEY_E)
	await wait(4.0)
	await picture("j_end")
	done("and it leads on down: %s" % Building.short(game.level.scene_file_path), game.level.scene_file_path == Building.place("stairs_low"))


func _tour() -> void:
	for short: String in Building.WIDTHS:
		var wide: float = Building.WIDTHS[short]
		game._show(Building.place(short))
		for node in game.level.get_children():
			if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
				node.switched_on = true
		var many := ceili(wide / 560.0)
		for i in many:
			await stand((i + 0.35) * wide / many)
			game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
			game.flashlight.on = true
			var e := InputEventMouseMotion.new()
			e.position = Vector2(1150, 420)
			Input.parse_input_event(e)
			await wait(0.5)
			await picture("t_%s_%d" % [short, i])
	game.flashlight.on = false


## 2508 with its laptop and safe, the shutter from the far side, and shut in behind it without power.
func _south() -> void:
	await begin("hall_25_south", 1440.0)
	game.building.plugs[game.level.scene_file_path] = false
	game.level.get_node("JunctionBox").set_on(false)
	game.inventory.pockets[0] = Item.new("spark_plug")
	await use("JunctionBox")
	await until(func() -> bool: return game.level.power, 2.0)
	done("the plug gives the south hall power", game.level.power)
	await use("Shutter")
	await until(func() -> bool: return thing("Shutter").amount >= 1.0, 5.0)
	await walk(850.0)
	done("through below the shutter", game.survivor.world_x < 900.0)
	if thing("To2508").locked:
		done("2508: %d pins, %d kicks" % [thing("To2508").pins, thing("To2508").sturdy], true)
		game.inventory.pockets[3] = Item.new("lockpick")
		await open_lock("To2508")
	await pass_to("To2508", "apt_2508")
	await use("Safe1")
	await wait(0.4)
	await type("7302")
	await wait(0.4)
	done("the safe opens", thing("Safe1").is_open)
	await until(is_ready, 2.0)
	if game.bag_screen.visible:
		await press(KEY_ESCAPE)
	await take("Safe1", "spark_plug")
	await use("Laptop1")
	await wait(1.0)
	await picture("j_2508_laptop")
	done("the laptop opens", game.computer.visible)
	await press(KEY_ESCAPE)
	await wait(0.4)
	await read("Note1")
	await pass_to("ToHallway", "hall_25_south")


## 2404, 2408 and 2403: locked by picks or by foot, and what is in them.
func _rooms_24() -> void:
	for one: Array in [["hall_24_north", 1300.0, "To2404", "apt_2404", "sewing_kit"], ["hall_24_south", 1100.0, "To2408", "apt_2408", "batteries"], ["hall_24_north", 400.0, "To2403", "apt_2403", "matches"]]:
		await begin(one[0], one[1])
		var door := thing(one[2]) as RoomDoor
		if door is LockedDoor and door.locked:
			game.inventory.pockets[3] = Item.new("lockpick")
			await open_lock(one[2])
		if not await pass_to(one[2], one[3]):
			continue
		var inside := game.level.get_children().filter(func(n: Node) -> bool: return n is SideDoor and n.is_blocking())
		inside.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x > b.position.x)
		var wants: float = thing(holder(one[4])).position.x
		for shut: SideDoor in inside:
			if shut.position.x > wants:
				await open_up(shut.name)
		await take(holder(one[4]), one[4])
		var note := thing("Note1")
		if note.position.x > wants or inside.is_empty() or not inside[-1].is_blocking():
			await read("Note1")
		await pass_to("ToHallway", one[0])
