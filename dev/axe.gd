extends Node
## Development only: plays barricading, breaking through a wall and through a blockade with real key events.
## After `--`: the folder for pictures, and 1 for the barricade only or 2 for the rest only.
var game: Game
var bad := 0
var heard := []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(what: Callable, seconds := 4.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func press(k: Key) -> void:
	await key(k, true)
	await key(k, false)


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func is_ready() -> bool:
	return game.survivor.is_free()


func panel() -> Lockpick:
	for node in game.get_children():
		if node is Lockpick and not node.is_queued_for_deletion():
			return node
	return null


## Everything else in the hallway is out of reach, so only the thing under test answers the keys.
func add(node: Node2D, at: Vector2) -> void:
	node.position = at
	game.level.add_child(node)


func stand(x: float) -> void:
	await until(is_ready)
	game.survivor.place(x)
	game.survivor.space = game.level.space_around(x)
	await wait(0.15)


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game._show(Mimic.HALLWAY)
	game.level.set_power(true)
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		if game.level.is_ancestor_of(thing):
			thing.reach = 0.0
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	if not "2" in OS.get_cmdline_user_args():
		await _barricade()
	if not "1" in OS.get_cmdline_user_args():
		await _wall()
		await _blockade()
	print("WRONG in total: ", bad)
	get_tree().quit()


func seconds_until(what: Callable, most: float) -> float:
	var from := Time.get_ticks_msec()
	await until(what, most)
	return (Time.get_ticks_msec() - from) / 1000.0


func slats() -> int:
	return Barricade.count(game, "slat")


func on_floor(x: float) -> int:
	var found := 0
	for heap: Stash in get_tree().get_nodes_in_group("heaps"):
		if absf(heap.global_position.x - x) < 30.0:
			found += heap.items.filter(func(item: Item) -> bool: return item != null and item.id == "slat").size()
	return found


func _barricade() -> void:
	var s := game.survivor
	var x := 288.0 # the door of 2503, in good light
	var door := RoomDoor.new()
	door.leads_to = Building.place("hall_25_west") # a front door would be locked, or kicked in
	door.arrive_at = "FromLeft"
	add(door, Vector2(x, 217))
	var boards := Barricade.new()
	door.add_child(boards)
	await stand(x)
	check("without slats only junk helps (%s)" % door.second_prompt(), door.second_prompt() == "Block it with junk")
	game.inventory.hands[0] = Item.new("slat")
	check("one is not enough", door.second_prompt() == "Block it with junk")
	game.inventory.hands[1] = Item.new("slat")
	check("two are (%s)" % door.second_prompt(), door.second_prompt() == "Barricade")
	heard.clear()
	await press(KEY_R)
	await until(func() -> bool: return boards.built > 0.45)
	await picture("boards_half")
	check("two slats are used", slats() == 0)
	await key(KEY_D, true)
	await wait(0.2)
	await key(KEY_D, false)
	var kept := boards.built
	check("walking off stops it, what is done stays (%.2f)" % kept, not boards._work.is_going() and kept > 0.4 and kept < 0.9)
	await stand(x)
	check("it can go on without more slats", door.second_prompt() == "Barricade")
	await press(KEY_R)
	var more := await seconds_until(func() -> bool: return boards.is_up(), 8.0)
	check("about 6 s in all (%.1f for the rest)" % more, absf(more - (1.0 - kept) * Barricade.TAKES) < 1.0)
	check("hammering can be heard (%d blows)" % heard.size(), heard.size() >= 2 and heard.max() > 0.8)
	await until(is_ready)
	await stand(x + 60.0)
	await picture("boards_0")
	await stand(x)
	await press(KEY_E)
	await wait(0.6)
	check("the door does not open", game.level.scene_file_path == Mimic.HALLWAY and "holding" in game.thought.text)
	check("20 of 60 minutes: worse", not boards.pound(20.5) and boards.stage() == 1)
	await stand(x + 60.0)
	await wait(0.3)
	await picture("boards_1")
	check("40: worse still", not boards.pound(20.0) and boards.stage() == 2)
	await wait(0.3)
	await picture("boards_2")
	var gave := [0]
	boards.gave_way.connect(func() -> void: gave[0] += 1)
	check("60: gives way, nothing is left", boards.pound(20.0) and gave[0] == 1 and not boards.is_up() and on_floor(x) == 0 and boards.pound(1.0))
	game.inventory.hands[0] = Item.new("slat")
	game.inventory.hands[1] = Item.new("slat")
	await stand(x)
	await press(KEY_R)
	await until(func() -> bool: return boards.is_up(), 8.0)
	await stand(x)
	check("it can come down again", door.second_prompt() == "Take the boards down")
	await press(KEY_R)
	var took := await seconds_until(func() -> bool: return boards.built == 0.0, 8.0)
	check("in about 4 s (%.1f), both slats are on the floor" % took, took > 3.7 and took < 5.2 and on_floor(x) == 2)
	await until(is_ready)
	await stand(x)
	await press(KEY_E)
	check("and the door works", await until(func() -> bool: return game.level.scene_file_path == Building.place("hall_25_west")))


func _wall() -> void:
	var s := game.survivor
	await until(func() -> bool: return not game._travelling)
	game._show(Mimic.HALLWAY)
	var wall := WeakWall.new()
	wall.leads_to = Mimic.APARTMENT
	add(wall, Vector2(1235, 236))
	check("10 minutes are 30 seconds", absf(wall.minutes / 60.0 * game.clock.seconds_per_hour - 30.0) < 0.01)
	wall.minutes = 1.6
	var opens := [0]
	wall.opened.connect(func() -> void: opens[0] += 1)
	var twin := WeakWall.new()
	twin.name = "Twin"
	game.place_called(Mimic.APARTMENT).add_child(twin)
	wall.twin_place = Mimic.APARTMENT
	wall.twin_name = "Twin"
	await stand(1235.0)
	await press(KEY_E)
	await until(func() -> bool: return "axe" in game.thought.text and s.is_free()) # a knock first
	check("without an axe it is only hollow", "axe" in game.thought.text and wall.done == 0.0)
	game.inventory.hands[0] = Item.new("fire_axe")
	heard.clear()
	await key(KEY_E, true)
	await until(func() -> bool: return wall.done > 0.35)
	await picture("wall_1")
	await key(KEY_E, false)
	await wait(0.1)
	var kept := wall.done
	await wait(0.5)
	check("letting go stops it, the hole stays (%.2f)" % kept, wall.done == kept and kept > 0.3 and s.is_free())
	await key(KEY_E, true)
	await until(func() -> bool: return wall.done > 0.8)
	await picture("wall_2")
	var rest := await seconds_until(func() -> bool: return wall.is_open(), 9.0)
	await key(KEY_E, false)
	check("chops can be heard (%d in %.1f s)" % [heard.size(), wall.minutes * 3.0], heard.size() in [4, 5, 6] and heard.count(Work.CHOP.noise) == heard.size() and rest < 3.0)
	check("open, told once", opens[0] == 1 and wall.prompt() == "Climb through")
	check("the other side is open too", twin.is_open())
	await until(is_ready)
	await stand(1185.0)
	await picture("wall_3")
	wall.arrive_at = "WayIn"
	await stand(1235.0)
	await press(KEY_E)
	check("and it leads there (%s, %s, %s)" % [game.level.scene_file_path, game.thought.text, wall.prompt()], await until(func() -> bool: return game.level.scene_file_path == Mimic.APARTMENT and not game._travelling))
	game._show(Mimic.HALLWAY)
	twin.queue_free()
	wall.queue_free()
	await get_tree().process_frame


func _blockade() -> void:
	var s := game.survivor
	var heap := Blockade.new()
	add(heap, Vector2(1235, 0))
	heap.minutes = 1.6
	check("furniture stops the survivor, most of the light, and looks", game.level.space_around(1150.0).y < 1235.0 and heap.light_wall().w < 0.5 and heap.hides())
	game.inventory.hands[0] = null
	await stand(1185.0)
	s.facing = 1.0
	await press(KEY_E)
	await wait(0.2)
	check("it needs an axe", "axe" in game.thought.text)
	await picture("heap_0")
	game.inventory.hands[0] = Item.new("fire_axe")
	heard.clear()
	await key(KEY_E, true)
	await until(func() -> bool: return heap.done > 0.6)
	await picture("heap_1")
	check("the survivor stays on this side", s.world_x < 1215.0)
	await until(func() -> bool: return heap.broken, 9.0)
	await key(KEY_E, false)
	check("through, and it stays open", heap.broken and heap.prompt() == "" and heard.size() in [4, 5, 6])
	await wait(0.6)
	check("the way is free", game.level.space_around(1150.0).y > 1300.0 and heap.light_wall().w == 1.0)
	await picture("heap_2")
