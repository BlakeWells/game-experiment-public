extends "res://dev/hunted.gd"
## Development only: whether the minimap has every place of the building, colours rooms and doors only by what the survivor
## found out, and keeps out of the way. After `--`: a folder for pictures, which need a screen (xvfb-run) and --fixed-fps 60.


func _ready() -> void:
	SaveGame.file = "user://minimap_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.3)
	game.clock.running = false
	RenderingServer.render_loop_enabled = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	await _knows()
	await _makes_room()
	await _everywhere()
	print("WRONG in total: ", bad)
	get_tree().quit()


## Frames are only drawn for pictures, which is much faster. This needs --fixed-fps, and has to go if the game gets GPU particles.
func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await super(file)
		RenderingServer.render_loop_enabled = false


func _go(place: String, x: float) -> void:
	game._enter(Building.place(place), "Wall")
	game.survivor.place(x)
	game.minimap._process(0.0)


func _see() -> void:
	game.minimap._rests = 0.0
	game.minimap._process(0.0)


func _knows() -> void:
	var map := game.minimap
	_go("hallway", 700.0)
	check("nothing is known of rooms one was never in", not map.searched.has("apt_2504") and map.locked.is_empty())
	_go("apt_2504", 700.0)
	_go("hallway", 1100.0)
	_see()
	check("a room with drawers nobody opened is not searched", game.visited.has("apt_2504") and not map.searched.has("apt_2504"))
	var stashes := []
	for path: String in ["apt_2504", "apt_2504_closet"].map(Building.place).filter(Flats.exists):
		for node in game.place_called(path).find_children("*", "Node2D", true, false):
			if node is Stash and not node.on_floor and not node is Corpse:
				stashes.append(node)
	for i in stashes.size():
		if i == stashes.size() - 1:
			_see()
			check("one drawer is missing, of %d" % stashes.size(), not map.searched.has("apt_2504"))
		stashes[i].set_meta("seen", true)
	_see()
	check("all of them: searched", stashes.size() > 1 and map.searched.has("apt_2504"))
	var door: LockedDoor = null
	for path: String in Building.HALLS[25].map(Building.place):
		for node in game.place_called(path).get_children():
			if door == null and node is LockedDoor and node.locked and Building.ROOMS.has(Building.short(node.leads_to)):
				door = node
	var room := Building.short(door.leads_to)
	_go(Building.ROOMS[room][1], Building.ROOMS[room][2])
	_see()
	check("a locked door looks like any other before it was tried", not map.locked.has(room))
	door.use(game)
	_see()
	check("then it is known to be locked", map.locked.has(room))
	await picture("map_locked")
	var kept: Dictionary = SaveGame.collect(game)
	check("and so in a saved game", kept.tried.has(room))
	for node in game.get_children():
		if node is Lockpick:
			node.queue_free()
	door.locked = false
	_see()
	check("open again, it is not", not map.locked.has(room))
	var from := Time.get_ticks_usec()
	for i in 20:
		map.look_again()
	print("looking again takes %.2f ms" % ((Time.get_ticks_usec() - from) / 20000.0))


func _makes_room() -> void:
	var map := game.minimap
	_go("hallway", 1180.0)
	game.thought.text = ""
	await wait(0.5)
	game.sounds.play_from(Building.place("hallway"), "knock_wood", game, 1330.0, 0.6)
	await wait(0.4)
	check("sounds are listed below it", game.heard.all.size() > 0 and game.heard.all[-1].top > map.bottom())
	check("the console button stands beside it", not Rect2(Minimap.AT, Vector2(Minimap.WIDE, Minimap.TALL)).intersects(TestConsole.button()))
	await picture("map_hall")
	game.open_bag()
	await wait(0.3)
	check("the bag has the corner to itself", not map.visible)
	await picture("map_bag")
	game.bag_screen.close()
	await wait(Minimap.STAYS + 1.5)
	check("faint after a while", is_equal_approx(map.ink, Minimap.FAINT))
	await picture("map_faint")
	await press(KEY_M)
	check("M hides it", not Settings.minimap)
	await wait(0.6)
	check("off: no map, and the sounds and the button move up", not map.visible and game.heard.all[-1].top <= HeardSounds.TOP and TestConsole.button() == TestConsole.BUTTON)
	await press(KEY_M)
	check("and shows it again", Settings.minimap)
	await wait(0.2)


## Every place there is, at both ends: the mark is on the plan, and in the right box.
func _everywhere() -> void:
	var map := game.minimap
	var wrong := []
	var count := 0
	for number: int in Building.HALLS:
		_go(Building.HALLS[number][-1], 300.0)
		var leads := Building.WINDOWS.any(func(window: Array) -> bool: return Building.ROOMS.has(window[0]) and window[2] == "escape_%d" % number)
		var sign: Array = map.fire_escape()
		check("the fire escape of floor %d is %s" % [number, "at " + sign[1] if sign else "not there"], sign.is_empty() != leads and (sign.is_empty() or Rect2(0, 0, Minimap.WIDE, Minimap.TALL).encloses(sign[0])))
	var whole := Rect2(3, 3, Minimap.WIDE - 6.0, Minimap.TALL - 6.0)
	for short: String in Building.WIDTHS.keys() + Building.CLOSETS.keys():
		if not Flats.exists(Building.place(short)):
			continue
		count += 1
		for part: float in [0.05, 0.95]:
			_go(short, game.building.width(Building.place(short)) * part)
			var at := map.spot()
			var home := Building.home_of(short)
			var box: Rect2 = map._plan.rooms.get(home, map._plan.halls.get(short, whole))
			if not whole.has_point(at) or not box.has_point(at) or map.facing().length() != 1.0:
				wrong.append([short, at])
			if at.distance_to((map._plan.ring as Rect2).get_center() + Vector2(0, 11)) < 0.1:
				wrong.append([short, "nowhere"])
		if short in ["hall_26_west", "roof", "site_north", "duct_24_south", "escape_24", "stairs_24", "stairs_low", "hall_22_east", "hall_20_south", "apt_2201_up"] and OS.get_cmdline_user_args():
			game.survivor.place(game.building.width(Building.place(short)) * 0.6)
			await wait(0.15)
			await picture("map_" + short)
	check("%d places are on the map: %s" % [count, wrong], count > 60 and wrong.is_empty())
