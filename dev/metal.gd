extends "res://dev/father.gd"
## Development only: doors of metal and the sounds of knocking. Which doors are metal, that no kick, pick or resident opens
## them, that there is always another way in, what lies behind them, how long they hold the monster off, and who knocks how.
## After `--`: a folder for pictures or `-`, and one part: `ways doors pry loot holds knocks`.

## Everything that was played, by name.
var played := []


func _ready() -> void:
	seed(4)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.mimic.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part in ["ways", "doors", "pry", "loot", "holds", "knocks"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func until(done: Callable, most := 6.0) -> bool:
	var past := 0.0
	while past < most and not done.call():
		await wait(0.05)
		past += 0.05
	return done.call()


func _flats() -> Array:
	return Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and Building.is_metal(room))


## Besides its card and the breaker.
func _ways() -> void:
	for room: String in _flats():
		var found := []
		var vent: String = Building.VENTS.get(room, ["none"])[0]
		if vent != "none":
			found.append("vent, bars and crowbar" if vent == "blocked" else "vent")
		if Building.DROPS.any(func(drop: Array) -> bool: return drop[0] == room):
			found.append("shaft")
		if room in Building.BELOW.values():
			found.append("balcony")
		if Building.WINDOWS.any(func(window: Array) -> bool: return window[0] == room):
			found.append("fire escape")
		if vent != "blocked" and ThinWalls.BETWEEN.any(func(pair: Array) -> bool: return room in pair):
			found.append("thin wall")
		check("%s: %s" % [Building.ROOMS[room][0], ", ".join(found)], not found.is_empty())
	var rich := ["apt_2201", "apt_2202", "apt_2203", "apt_2204", "apt_2601", "apt_2602", "apt_2603", "apt_2606"]
	check("most rich flats are metal, not all", rich.filter(Building.is_metal).size() == 7)
	check("home and most others are not", not Building.is_metal(Flats.HOME) and Building.ROOMS.keys().filter(Building.is_apartment).size() > _flats().size() * 2)


func _front(room: String) -> LockedDoor:
	return game.place_called(Building.place(Building.ROOMS[room][1])).get_node("To" + Building.ROOMS[room][0]) as LockedDoor


func _doors() -> void:
	Stats.levels.perception = 5
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	for room: String in _flats():
		await go(Building.ROOMS[room][1], Building.ROOMS[room][2])
		game.inventory.hands[0] = Item.new("lockpick")
		var door := _front(room)
		var safe := door.is_bolted() and door.is_metal() and door.prompt() == "Try the door" and door.second_prompt() != "Kick"
		var sprite := game.level.get_node("Door" + Building.ROOMS[room][0]) as Sprite2D
		var looks := sprite.texture.resource_path.get_file() == "door_metal.png"
		game.inventory.hands[0] = Item.new("card_breaker")
		var breaks := door.prompt() == CardBreaker.PROMPT
		game.inventory.hands[0] = Item.new("keycard:" + room)
		check("%s: no pick, no kick, but the breaker and its card, and it looks like metal" % Building.ROOMS[room][0], safe and looks and breaks and door.prompt() == "Unlock it")
		if room in ["apt_2202", "apt_2107", "apt_2602"]:
			game.inventory.hands[0] = null
			await light_floor()
			await picture("hall_" + room)
	for room: String in Extras.CARDS:
		if Building.is_metal(room):
			var stash := game.place_called(Building.place(Extras.CARDS[room][0])).get_node_or_null(Extras.CARDS[room][1]) as Stash
			check("the card of %s lies in %s" % [Building.ROOMS[room][0], Extras.CARDS[room][0]], stash != null and "keycard:" + room in stash.holds)
	game.inventory.hands.fill(null)
	await go("hall_25_west", 889.0)
	check("a wooden one can still be kicked in", _front("apt_2501").second_prompt() == "Kick" and not _front("apt_2501").is_metal())
	await go("apt_2601", 1700.0)
	check("from inside it is the same door", (game.level.get_node("ToHallway") as RoomDoor).is_metal() and (game.level.get_node("FrontDoor") as Sprite2D).texture.resource_path.get_file() == "door_metal.png")
	await light_floor()
	await picture("inside_2601")
	await go("hall_25_west", 1180.0)
	check("a fire door is metal too", (game.level.get_node("ToStairs") as RoomDoor).is_metal())


func _pry() -> void:
	var room := "apt_2508"
	var duct := Building.duct_of(room)
	await go(duct, Building.VENTS[room][2])
	var vent := game.level.get_node("Out_" + room) as Vent
	game.inventory.hands.fill(null)
	game.inventory.pockets.fill(null)
	check("welded: hands do nothing", vent.prompt() == "Try the grille" and not vent.is_off())
	game.inventory.hands[0] = Item.new("crowbar")
	check("a crowbar does", vent.prompt() == "Pry the bars off")
	vent.use(game)
	await wait(0.8)
	check("by hand", Handwork.current is VentPryWork)
	var work := Handwork.current
	if work == null:
		return
	var off: Array = (work as VentPryWork).off
	off[0] = 1.0
	off[1] = 0.6
	work.queue_redraw()
	await wait(0.05)
	await picture("pry")
	for i in off.size():
		off[i] = 1.0
	work.finish()
	check("then it is open from both sides", await until(func() -> bool: return vent.is_off(), 3.0) and game.building._vent_state(room, [0, 0.0, 0.0]) == "open")
	game.building.vents_open.erase(room)
	game.building.vents_sealed[room] = true
	check("what the survivor welded stays", not vent._can_pry())
	game.building.vents_sealed.erase(room)


func _loot() -> void:
	var was := Flats.seed_now
	var worth := {}
	for seed_now in [11, 12, 13]:
		Flats.seed_now = seed_now
		for room: String in _flats() + ["apt_2501"]:
			var level := Level.new()
			level.scene_file_path = Building.place(room)
			level.floor_number = Building.ROOMS[room][0].left(2).to_int()
			for i in 4:
				var stash := Stash.new()
				stash.name = "Stash%d" % i
				level.add_child(stash)
			Loot._lay_best(level, room)
			var got := []
			for node in level.get_children():
				got.append_array(Array((node as Stash).holds))
			worth[room] = got
			level.free()
	Flats.seed_now = was
	print("      behind 2202: ", worth.apt_2202, "  behind 2107: ", worth.apt_2107)
	check("rich metal doors hide five good things, others three, wood none", worth.apt_2202.size() == Loot.RICH and worth.apt_2107.size() == Loot.BEHIND_METAL and worth.apt_2501.is_empty())
	check("all of them exist", Loot.BEST.all(func(id: String) -> bool: return Item.ALL.has(id.get_slice(":", 0))))


## Blows until a door gives, one after another, as in Mimic._bang.
func _blows(room: String) -> float:
	var mimic := game.mimic
	var path := Building.place(room)
	var all := 0
	for i in 12:
		game.building.doors[path] = Building.ROOMS[room][4]
		_front(room).locked = true
		mimic.place = Building.place(Building.ROOMS[room][1])
		mimic.x = Building.ROOMS[room][2]
		mimic._way_on = [path, mimic.x, Building.ROOMS[room][3], Building.Way.DOOR]
		var n := 0
		while game.building.doors[path] > 0 and n < 2000:
			n += 1
			mimic._start_banging(null)
			mimic.sure = 0.0
			mimic._time = Mimic.BLOW * 1.01
			mimic._bang(0.0)
		all += n
	return all / 12.0


func _holds() -> void:
	game.mimic.set_process(false)
	await go("hall_25_west", 1100.0)
	var wood: float = _blows("apt_2501") / Building.ROOMS.apt_2501[4]
	await go("hall_26_west", 1100.0)
	var metal: float = _blows("apt_2601") / Building.ROOMS.apt_2601[4]
	check("a metal door takes %.1f times the blows of a wooden one" % (metal / wood), metal / wood > 3.5 and metal / wood < 9.0)
	game.building.doors[Building.place("apt_2601")] = 5
	game.mimic._dress_doors()
	await stand(700.0)
	await light_floor()
	await picture("dented")
	game.building.doors[Building.place("apt_2601")] = 0
	game.mimic._dress_doors()
	check("broken it looks bent", (game.level.get_node("Door2601") as Sprite2D).texture.resource_path.get_file() == "door_metal_broken.png")
	await picture("broken")
	game.building.doors[Building.place("apt_2601")] = Building.ROOMS.apt_2601[4]
	game.mimic.state = Mimic.State.AWAY


func _sounding() -> Array:
	return game.sounds._voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.playing and voice.stream.resource_path.get_file().begins_with("knock")).map(func(voice: AudioStreamPlayer) -> Array: return [voice.stream.resource_path.get_file().get_basename(), voice.bus, voice.volume_linear, voice.get_playback_position()])


func _hush() -> void:
	for voice: AudioStreamPlayer in game.sounds._voices:
		voice.stop()


## From everywhere in turn: only knocks at the door of that flat, or in that hall, make a sound and a line on the screen.
func _only_mine() -> void:
	var was := game.level
	var wrong := []
	for room: String in ["apt_2501", "apt_2502", "apt_2601", "apt_2602", "apt_2403"]:
		for here: String in [room, "apt_2501", "apt_2502", "apt_2601", Building.ROOMS[room][1], "hall_25_north", "hall_26_west", "stairs_25"]:
			if not Flats.exists(Building.place(here)):
				continue
			game.level = game.place_called(Building.place(here))
			var due: bool = here == room or here == Building.ROOMS[room][1]
			for loud: float in [0.4, 1.1]:
				_hush()
				game.heard.all.clear()
				DoorVoice.knock(game, room, loud)
				if due != (not _sounding().is_empty()) or not due and not game.heard.all.is_empty():
					wrong.append([room, here, loud])
	game.level = was
	check("only knocks at my own door or in my own hall are heard %s" % [wrong.slice(0, 5)], wrong.is_empty())
	for up: String in Building.UPSTAIRS.keys().slice(0, 2):
		game.level = game.place_called(Building.place(up))
		if not DoorVoice.is_heard(game, Building.home_of(up)):
			wrong.append(up)
	game.level = was
	check("upstairs as well %s" % [wrong.slice(0, 5)], wrong.is_empty())


func _knocks() -> void:
	for what: String in DoorVoice.BEGINS:
		check("%s is there, and its knocks are in it" % what, game.sounds.has_sound(what) and (load(Sounds.FOLDER % what) as AudioStream).get_length() > DoorVoice.BEGINS[what][-1] + 0.2)
	await go("apt_2501", 900.0)
	for one: Array in [["apt_2501", false, "knock_wood"], ["apt_2501", true, "knock_fast"], ["apt_2601", false, "knock_metal"], ["apt_2601", true, "knock_fast_metal"]]:
		await go(one[0], Building.ROOMS[one[0]][3] - 200.0)
		_hush()
		var lasts := DoorVoice.knock(game, one[0], 0.8, 3, one[1])
		var got := _sounding()
		check("inside %s: %s, clear and from the side of the door" % [Building.ROOMS[one[0]][0], got], got.size() == 1 and got[0][0] == one[2] and got[0][1] == "Clear 0.40" and lasts > 0.5)
	await go("apt_2601", 300.0)
	_hush()
	DoorVoice.knock(game, "apt_2601", 0.8)
	var far := _sounding()
	await go("apt_2601", 1700.0)
	_hush()
	DoorVoice.knock(game, "apt_2601", 0.8)
	var near := _sounding()
	check("quieter from far away", far[0][2] < near[0][2] * 0.6)
	await go("hall_26_west", 1150.0)
	_hush()
	DoorVoice.knock(game, "apt_2601", 0.8)
	_only_mine()
	_hush()
	DoorVoice.knock(game, "apt_2601", 0.8)
	check("in the hall it comes from that door, on the left", _sounding().size() == 1 and _sounding()[0][1].begins_with("Clear -"))
	_hush()
	var door := game.level.get_node("To2601") as RoomDoor
	await stand(door.position.x)
	game.actions._knock_door(door)
	await wait(0.1)
	check("the survivor's own knuckles as well", _sounding().size() == 1 and _sounding()[0][0] == "knock_metal")
	await wait(2.0)
	_hush()
	var vision := game.level.find_children("*", "Vision", true, false) + game.find_children("*", "Vision", true, false)
	if vision:
		game.needs.levels.sanity = 0.05
		await go("apt_2501", 900.0)
		vision[0].set_process(true)
		check("one is imagined", vision[0].appear(Vision.Kind.KNOCK))
		await wait(0.2)
		check("it is heard like the others", _sounding().size() == 1 and _sounding()[0][0] == "knock_wood")
