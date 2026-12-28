extends Node
## Development only: the ventilation. Grilles are tight, loose, blocked or open, kicking is loud, screws are not,
## the duct is low, shafts only lead down, and the map and a save know which grilles are off.
## Give a folder for pictures, and "mimic" after it for only the mimic's part.
var game: Game
var bad := 0
var heard: Array[float] = []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func until(done: Callable, longest: float) -> bool:
	var left := longest
	while left > 0.0 and not done.call():
		await get_tree().process_frame
		left -= get_process_delta_time()
	return done.call()


func picture(name: String) -> void:
	if OS.get_cmdline_user_args():
		await wait(0.8)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], name])


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.place(x)
	if game.level.low:
		game.survivor.crouch_at_once()
	await wait(0.4)


func here() -> String:
	return Building.short(game.level.scene_file_path)


func vent(name := "Vent1") -> Vent:
	return game.level.get_node(name)


func _ready() -> void:
	SaveGame.file = "user://ducts_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	await wait(0.8)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.noise.connect(func(_at: Vector2, loudness: float) -> void: heard.append(loudness))
	if not "mimic" in OS.get_cmdline_user_args():
		await _tight()
		await _duct()
		await _loose()
		await _shaft()
		_map()
	await _mimic()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func press_e(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func _tight() -> void:
	await go("office_apartment", -87.0)
	await picture("vent_home")
	check("the grille at home is tight", vent().kind == "tight" and vent().prompt() == "Try the grille" and vent().second_prompt() == "")
	vent().use(game)
	await wait(0.3)
	check("nobody gets in without a screwdriver", here() == "office_apartment" and not vent().is_off())
	game.inventory.pockets[0] = Item.new("screwdriver")
	heard.clear()
	vent().use(game)
	await press_e(true)
	check("with one it comes off", await until(func() -> bool: return vent().is_off(), 14.0))
	await press_e(false)
	check("and hardly anyone hears it (%.2f)" % heard.max(), heard.max() < 0.2)
	await wait(0.8)
	await picture("vent_home_open")


func _duct() -> void:
	var s := game.survivor
	vent().use(game)
	check("it leads into the duct", await until(func() -> bool: return here() == "duct_25", 3.0))
	await wait(0.8)
	check("where one can only crouch (%s)" % s._clip, s.crouching and s._clip.begins_with("sneak"))
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.clothes_changed.emit()
	game.flashlight.on = true
	game.aim = s.position + Vector2(200, -10)
	await picture("vent_duct")
	check("a tight grille can be kicked out from inside", vent("Out_apt_2504").kind == "tight" and vent("Out_apt_2504").prompt() == "Kick it out")
	heard.clear()
	vent("Out_apt_2504").use(game)
	check("with one kick", await until(func() -> bool: return vent("Out_apt_2504").is_off(), 2.0))
	check("which everyone hears (%.2f)" % heard.max(), heard.max() >= 0.9)
	await wait(0.6)
	vent("Out_office_apartment").use(game)
	check("and back out", await until(func() -> bool: return here() == "office_apartment", 3.0))
	await wait(0.6)
	check("on both feet", not s.crouching)


func _loose() -> void:
	await go("apt_2501", 1640.0)
	check("a loose one can be kicked", vent().second_prompt() == "Kick it in")
	heard.clear()
	for i in 4:
		vent().second_use(game)
		await wait(0.9)
	check("until it flies off", vent().is_off())
	check("and everyone hears it (%.2f)" % heard.max(), heard.max() >= 0.9)
	await go("apt_2508", 1470.0)
	vent().second_use(game)
	vent().use(game)
	await wait(0.3)
	check("a blocked one stays shut", not vent().is_off() and here() == "apt_2508")
	await picture("vent_blocked")


func _shaft() -> void:
	await go("duct_25", 250.0)
	await picture("vent_shaft")
	heard.clear()
	vent("Drop_apt_2403").use(game)
	check("a shaft leads down a floor", await until(func() -> bool: return here() == "apt_2403", 3.0))
	await wait(0.8)
	check("not softly (%.2f)" % heard.max(), heard.max() >= 0.6)
	await picture("vent_landed")
	check("and nobody gets back up", game.level.get_children().filter(func(n: Node) -> bool: return n is Vent and n.leads_to == Building.place("duct_25")).is_empty())


func _map() -> void:
	var b := game.building
	for room: String in Building.ROOMS:
		if room == "storage_24":
			continue # nobody lives there
		check("%s has a grille" % room, b.vents_from(Building.place(room)).any(func(v: Array) -> bool: return Building.is_duct(v[2]) and v[1] != "drop"))
	var from := Building.place("apt_2501")
	var to := Building.place("apt_2507")
	check("the mimic only takes ways it has learned", (b.route(from, 1682.0, to, 1258.0) + [""])[0] != Building.place("duct_25_west"))
	b.known_vents["apt_2501"] = true
	b.known_vents["apt_2507"] = true
	check("then it goes through the duct", b.route(from, 1682.0, to, 1258.0)[0] == Building.place("duct_25_west"))
	b.known_vents["apt_2403"] = true
	b.known_vents["apt_2408"] = true
	var up := b.route(Building.place("apt_2403"), 1410.0, Building.place("duct_25"), 300.0)
	check("but never up a shaft", up.is_empty() or up[0] != Building.place("duct_25"))
	b.burst_vent("apt_2404")
	check("it can tear a grille off", b.vents_open.has("apt_2404"))
	SaveGame.write(game)
	b.vents_open.clear()
	b.known_vents.clear()
	SaveGame.apply(game, SaveGame.read())
	check("a save remembers both", b.vents_open.has("office_apartment") and b.vents_open.has("apt_2404") and b.known_vents.has("apt_2501"))


## The mimic lives for so many seconds at once, or until `done` says so. True when it did.
func live(seconds: float, done := Callable()) -> bool:
	while seconds > 0.0:
		game.mimic._live(0.05)
		seconds -= 0.05
		if done and done.call():
			return true
	return false


func put(room: String, x: float) -> Mimic:
	var m := game.mimic
	m.settle()
	m.turned = 1.0 # past the moment in which it stands still and turns
	m.temper = m.temper.duplicate()
	m.temper.observes = 0.0
	m.place = Building.place(room)
	m.x = x
	m._floor = game.building.floor_of(m.place)
	m._visit = 900.0
	m.met = 1 # it screams the first time, and stands still for that
	return m


func _mimic() -> void:
	var b := game.building
	var home := Mimic.APARTMENT
	seed(3)
	b.vents_open = {"apt_2507": true, "apt_2406": true}
	b.known_vents.clear()
	game.clock.hour = 9.0
	game.clock.day = 1
	await go("office_apartment", 900.0)
	# Learning.
	var m := put("apt_2501", 1300.0)
	m.hear(m.place, 1682.0, 0.35)
	check("a step at a shut grille tells it nothing", not b.known_vents.has("apt_2501"))
	m.hear(m.place, 1682.0, 1.0)
	check("a kick against one does", b.known_vents.has("apt_2501"))
	m = put("hall_25_south", 400.0)
	m.hear(Building.place("apt_2507"), 1258.0, Vent.CRAWL_NOISE)
	check("somebody crawling through one, too", b.known_vents.has("apt_2507"))
	m = put("apt_2502", 434.0)
	m._followed = game.traces.count
	m._end_of_trail()
	check("and so does a trail that ends there", b.known_vents.has("apt_2502"))
	m = put("apt_2508", 1478.0)
	m._end_of_trail()
	check("a welded one is no way", not b.known_vents.has("apt_2508"))
	m = put(Building.short(home), -87.0)
	m._end_of_trail()
	m._forget()
	check("the one at home it only remembers", m.home_vent and not b.known_vents.has("office_apartment"))
	# Through the wall, tearing off what is in the way.
	m = put("apt_2501", 1500.0)
	m._goal_in = Building.place("apt_2507")
	m._goal = 1258.0
	m.state = Mimic.State.ROAM
	var began := 0.0
	check("it crawls from one room into another", live(120.0, func() -> bool: return m.place == Building.place("apt_2507")))
	check("and tears the grille off that was in its way", b.vents_open.has("apt_2501"))
	m = put("duct_25", 600.0)
	m._listen(500.0)
	var left_it := live(90.0, func() -> bool: return not Building.is_duct(m.place))
	check("it does not stay in there (%s)" % Building.short(m.place), left_it and m.place != home)
	# Together in the duct.
	await go("duct_25", 500.0)
	m = put("duct_25", 660.0)
	m.facing = -1.0
	m.state = Mimic.State.HUNT
	m.heard_x = 500.0
	m._dare = 1.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.6
	game.flashlight.on = false # light holds it up
	m._slowed = 1.0
	began = m.x
	live(1.0)
	check("in there it is slower than somebody who crawls (%.0f a second)" % (began - m.x), began - m.x > 25.0 and began - m.x < game.survivor.sneak_speed * Survivor.CRAWLS)
	m._process(0.0)
	await picture("vent_mimic")
	await go("office_apartment", 900.0)
	# The rare visit.
	b.vents_open.erase("office_apartment")
	m = put("apt_2507", 1100.0)
	var tries := 0
	for i in 500:
		tries += 1 if m._comes_by_vent() else 0
	check("never on the first day", tries == 0)
	game.clock.day = 2
	check("later it can set off for the home", m._set_off_through_vent() and m.state == Mimic.State.CRAWL)
	check("it gets there", live(120.0, func() -> bool: return m._crawl == "over"))
	m._live(0.05)
	var warned := 0.0
	while m.state == Mimic.State.CRAWL and m._crawl != "" and warned < 40.0:
		m.hear(home, 900.0, 0.6)
		m._live(0.05)
		warned += 0.05
	check("it is heard for %.0f seconds before it breaks through" % warned, warned > 13.0 and b.vents_open.has("office_apartment") and m.place == home)
	check("and says so", "Something is crawling behind the wall." in game.said)
	game._show(Mimic.HALLWAY) # nobody there any more
	left_it = live(150.0, func() -> bool: return m.place != home)
	check("it does not stay (%s)" % Building.short(m.place), left_it)
	check("and does not make that its way", not b.known_vents.has("office_apartment"))
	game._show(home)
	tries = 0
	m = put("apt_2507", 1100.0)
	for i in 500:
		tries += 1 if m._comes_by_vent() else 0
	check("not again so soon", tries == 0)
	game.clock.day = 6
	tries = 0
	for i in 2000:
		tries += 1 if m._comes_by_vent() else 0
	check("and after days still rarely (%d of 2000)" % tries, tries > 5 and tries < 50)
	b.vents_open.erase("office_apartment")
	var turned := 0
	for i in 20:
		m = put("duct_25", 140.0)
		m.state = Mimic.State.CRAWL
		game.survivor.velocity = 0.0
		game.building.live[25] = false
		game._mind_power()
		game.flashlight.on = false
		m._decide_at_vent(true)
		turned += 1 if m.place != home else 0
	check("quiet and in the dark, it mostly turns back (%d of 20, light %.2f)" % [turned, game.exposure()], turned > 9)
	game.building.live[25] = true
	game._mind_power()
	m.state = Mimic.State.AWAY
