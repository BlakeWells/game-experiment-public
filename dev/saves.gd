extends "res://dev/flats.gd"
## Development only: changes a lot in the building, saves, opens the save in a new game and compares everything.
## Then runs the real scene: saving on closing the window and at a new day, and dying. Never touches the player's
## own save.
const FILE := "user://test.save"


func _ready() -> void:
	seed(3)
	SaveGame.file = FILE
	SaveGame._begun = true
	SaveGame.forget(FILE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _round_trip()
	await _damage()
	await _for_real()
	SaveGame.forget(FILE)
	print("WRONG in total: ", bad)
	get_tree().quit()


func start() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.keys_work = false
	add_child(game)
	game.saves = true
	game.clock.running = false


func at(short: String) -> Level:
	return game.place_called(Building.place(short))


func go_to(short: String, x: float) -> void:
	game._show(Building.place(short))
	game.survivor.place(x)
	await get_tree().process_frame
	await get_tree().process_frame


## Everything that is not the same, by its path.
func differences(a: Variant, b: Variant, where := "") -> Array:
	if a is Dictionary and b is Dictionary:
		var all := []
		for one: Variant in a:
			all += differences(a[one], b[one], where + "/" + str(one)) if b.has(one) else [where + "/" + str(one) + " is missing"]
		for one: Variant in b:
			if not a.has(one):
				all.append(where + "/" + str(one) + " is new")
		return all
	if a is Array and b is Array and a.size() == b.size():
		var all := []
		for i in a.size():
			all += differences(a[i], b[i], where + "/" + str(i))
		return all
	if a is float and b is float and absf(a - b) < 0.02 or typeof(a) == typeof(b) and a == b:
		return []
	return ["%s: %s, then %s" % [where, a, b]]


func same(what: String, before: Dictionary, after: Dictionary) -> void:
	var a := before.duplicate()
	var b := after.duplicate()
	for one: Dictionary in [a, b]:
		one.erase("mimic") # it walks on
		one.erase("levels")
		one.erase("vitals")
	var wrong := differences(a, b).filter(func(one: String) -> bool: return not "_kept_lock: []" in one) # locks are made on entering
	check("%s%s" % [what, ": " + str(wrong.slice(0, 6)) if wrong else ""], wrong.is_empty())


func _round_trip() -> void:
	start()
	for short: String in Building.WIDTHS:
		at(short)
	var fresh := SaveGame.collect(game)
	check("a fresh save knows %d places" % fresh.places.size(), fresh.places.size() >= Building.WIDTHS.size())
	# Places that nobody has entered: only the mimic was there.
	(at("hall_24_south").get_node("JunctionBox") as JunctionBox).knock_out(game)
	(at("hall_24_east").get_node("JunctionBox") as JunctionBox).set_on(true)
	for node in at("hall_24_south").get_children():
		if node is WallCamera:
			node.break_it(game)
	Stash.drop(at("apt_2508"), Item.new("whisky"), 700.0)
	# And places that somebody was in.
	await go_to("hallway", 700.0)
	var gate := game.level.get_node("Gate") as Gate
	gate.lock.pins_set = 1
	gate.lock._hinted = true
	(game.level.get_node("Tripwire") as Tripwire).use(game)
	(game.level.get_node("LooseCeiling") as LooseCeiling).go_off(game)
	(game.level.get_node("Blockade") as Blockade).done = 0.4
	(game.level.get_node("InSuitcase") as Stash).items[0] = null
	(game.level.get_node("JunctionBox") as JunctionBox).use(game)
	(game.level.get_node("LookVending") as BrokenMachine)._is_empty = true
	game.throwing.ready_up(Item.new("bottle"))
	await go_to("office_apartment", 1300.0)
	(game.level.get_node("WallHole") as WeakWall).done = 0.0
	(game.level.get_node("WallHole") as WeakWall).open_up()
	(at("apt_2502").get_node("WallHole") as WeakWall).open_up()
	(game.level.get_node("BathroomDoor") as SideDoor).is_open = true
	for node in game.level.get_children():
		if node is WindowBlinds:
			node.raised = true
		elif node is LightSwitch:
			node.use(game)
	await go_to("hall_25_west", 700.0)
	var door := game.level.get_node("To2502") as LockedDoor
	door._kicked = 9.0
	door._land(game)
	game.building.doors[Building.place("apt_2502")] = 0
	await go_to("apt_2502", 560.0)
	(game.level.get_node("Laptop1") as Laptop).use(game)
	(game.level.get_node("Laptop1") as Laptop).battery = 0.3
	game.computer.close()
	Stash.drop(game.level, Item.new("beans"), 500.0)
	Stash.drop(game.level, Item.new("lockpick"), 504.0)
	await go_to("apt_2508", 940.0)
	for node in game.level.get_children():
		if node is Safe:
			node.unlock()
			node.inside.items[0] = null
	await go_to("machine_room", 520.0)
	var generator := game.level.get_node("Generator") as Generator
	generator._game = game
	generator.has_plug = true
	generator._run(true)
	await go_to("office_apartment", 900.0)
	var light: Item = game.inventory.pockets[0]
	light.charge = 0.31
	game.inventory.find("phone").notes = [["A", "words", "North hall", 1]]
	game.inventory.find("phone").opened = [2]
	game.inventory.wearing("bag").inside[1] = Item.new("lockpick")
	game.inventory.wearing("bag").inside[1].bent = 2
	game.inventory.wearing("watch").alarm_at = 6.5
	game.inventory.wearing("watch").alarm_on = true
	game.inventory.hands[0] = Item.new("fire_axe")
	game.inventory.move(game.inventory.worn, Item.SLOTS.find("jacket"), game.inventory.hands, 1)
	game.body.hurt("left_leg", "sprain").done.append("cool")
	game.body.hurt("right_arm", "cut").infected = true
	game.needs.drink.sip(3.0)
	game.clock.day = 4
	game.clock.hour = 3.25
	await get_tree().process_frame
	game.needs.levels.food = 0.4
	game.needs.vitals.eaten = 1777.0
	game.mimic.settle()
	game.mimic.place = Building.place("hall_24_east")
	game.mimic.x = 444.0
	game.mimic.unrest = 0.5
	game.mimic.cameras_found = 2
	game.survivor.facing = -1.0
	await get_tree().process_frame
	var before := SaveGame.collect(game)
	var began := Time.get_ticks_usec()
	check("it can be saved", game.save())
	print("saving takes %.1f ms, %d kB" % [(Time.get_ticks_usec() - began) / 1000.0, FileAccess.get_file_as_bytes(FILE).size() / 1024])
	same("the file holds the same", before, SaveGame.read())
	game.free()
	SaveGame.pending = SaveGame.read()
	began = Time.get_ticks_usec()
	start()
	print("opening takes %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	same("the new game is the same", before, SaveGame.collect(game))
	check("the mimic is where it was, and has learned (%s, %.0f)" % [game.mimic.place, game.mimic.x], game.mimic.place == Building.place("hall_24_east") and absf(game.mimic.x - 444.0) < 40.0 and game.mimic.cameras_found == 2 and game.mimic.state == Mimic.State.ROAM)
	check("needs and food too", absf(game.needs.levels.food - 0.4) < 0.01 and absf(game.needs.vitals.eaten - 1777.0) < 1.0)
	check("both generators can be heard and floor 24 has power", get_tree().get_nodes_in_group("generator_hums").size() == 2 and game.building.has_power(Building.place("hall_24_east")))
	check("but not where the plug is out", not game.building.has_power(Building.place("hall_24_south")) and not game.building.has_power(Building.place("hallway")))
	check("the hole in the wall is on the map", not game.building.way_to(Building.place("office_apartment"), Building.place("apt_2502")).is_empty())
	check("the survivor wears the same", game.inventory.wearing("jacket") == null and game.inventory.has("fire_axe"))
	game.mimic.set_process(false) # else it goes on pulling plugs meanwhile
	game.factions.set_process(false) # nor does a day of theirs begin
	for short: String in Building.WIDTHS: # everything gets ready only now
		await go_to(short, 400.0)
	await go_to("office_apartment", 900.0)
	game.survivor.facing = -1.0
	game.traces.from_save(before.traces) # the walk itself leaves prints
	game.visited = before.visited.duplicate()
	game.needs.warmth = before.warmth # and warms up
	game.said = before.said.duplicate() # and remarks on things
	game.climate.from_save(before.climate)
	game.findings.from_save(before.findings) # and learns about whatever comes into view
	game.records.from_save(before.records) # the debug records go on with whoever is there
	for i in before.injuries.size(): # the gas in one hall is bad for open wounds
		game.needs.body.injuries[i].hours = before.injuries[i].hours
	same("also after walking through every place", before, SaveGame.collect(game))
	await go_to("hallway", 700.0)
	check("the lock keeps its set pin", (game.level.get_node("Gate") as Gate).lock.pins_set == 1)
	check("the ceiling lies on the floor", (game.level.get_node("LooseCeiling/Rubble") as Sprite2D).visible and not (game.level.get_node("LooseCeiling/Slab") as Sprite2D).visible)
	await go_to("hall_25_west", 700.0)
	check("the kicked door shows it", ((game.level.get_node("To2502") as LockedDoor).get_node((game.level.get_node("To2502") as LockedDoor).leaf) as Sprite2D).texture == load("res://art/door_broken.png"))
	await picture("save_door")


func _damage() -> void:
	game.clock.day = 5
	game.save()
	game.clock.day = 6
	game.save()
	var out := FileAccess.open(FILE, FileAccess.WRITE)
	out.store_string("nonsense, but long enough to be read")
	out.close()
	check("a damaged save falls back to the one before (day %s)" % SaveGame.read().get("day"), SaveGame.read().get("day") == 5)
	var kept := SaveGame.read()
	var hall: Dictionary = kept.places[Building.place("hallway")]
	hall.things["NoSuchThing"] = {locked = true}
	hall.things.erase("Gate")
	hall.gone.append("NorThis")
	kept.places["res://scenes/gone.tscn"] = hall
	kept.building = 3
	game.free()
	SaveGame.pending = kept
	start()
	check("an old save with other things in it still opens", game.level != null and game.clock.day == 5 and (at("hallway").get_node("Gate") as Gate).locked)
	game.free()
	SaveGame.forget(FILE)


## The real scene, as the player starts it.
func _for_real() -> void:
	Menu.shown = true
	get_tree().current_scene = null # else this node is thrown away with it
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(1.0)
	game = get_tree().current_scene
	check("a new game is saved at once", SaveGame.exists() and SaveGame.read().day == 1)
	game.inventory.hands[0] = Item.new("fire_axe")
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	check("closing the window saves", SaveGame.read().hands[0] != null)
	game.clock.hour = 23.99
	game.inventory.hands[1] = Item.new("slat")
	game.clock.advance(0.05)
	await wait(0.2)
	check("a new day saves", SaveGame.read().day == 2 and SaveGame.read().hands[1] != null)
	game.mimic.state = Mimic.State.GRAB
	game.inventory.hands[0] = null
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	check("nothing is saved in its arms", SaveGame.read().hands[0] != null)
	var hour := game.clock.hour + 24.0 * game.clock.day
	game._die()
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await until(func() -> bool: return not game._dying and not game._travelling, 8.0)
	await wait(0.2)
	check("who is killed wakes up at home hours later, hungrier and hurt", game.level.scene_file_path == Mimic.APARTMENT and game.clock.hour + 24.0 * game.clock.day > hour + 7.9 and game.body.injuries.size() >= 2 and game.fade.color.a < 0.05 and not game.is_seized())
	check("and that is saved", SaveGame.read().place == Mimic.APARTMENT)
