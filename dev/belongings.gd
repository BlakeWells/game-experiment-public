extends Node
## Development only: carrying things home, taking furniture apart, boards over a door, the battery bar, the pocket
## radio, the sleeping bag, and how good and safe a bed is. Give a folder for pictures.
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
		await wait(0.6)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], name])


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.place(x)
	await wait(0.3)


func first(type: Variant) -> Interactable:
	for node in game.level.get_children():
		if is_instance_of(node, type) and not node.is_queued_for_deletion():
			return node
	return null


func fitting(id: String) -> Fitting:
	for node in game.level.get_children():
		if node is Fitting and node.id == id and not node.is_queued_for_deletion():
			return node
	return null


func aim_at(at: Vector2) -> void:
	game._mouse = game.screen.to_screen(at)
	game.aim = at


func floor_items(id: String) -> int:
	var many := 0
	for heap: Stash in get_tree().get_nodes_in_group("heaps"):
		for item: Item in heap.items:
			many += item.count if item and item.id == id else 0
	return many


func _ready() -> void:
	SaveGame.file = "user://belongings_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.8)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.noise.connect(func(_at: Vector2, loudness: float) -> void: heard.append(loudness))
	await _carry()
	await _boards()
	await _power()
	await _radio()
	await _bag()
	_save()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _carry() -> void:
	await go("apt_2504", 850.0)
	var box := fitting("microwave")
	check("the microwave can be carried", box != null and box.prompt() == "Carry the microwave")
	aim_at(box.position)
	check("the mouse finds it", game.hauling.fitting_at(box.position) == box)
	await wait(0.2)
	await picture("carry_before")
	game.inventory.hands[0] = Item.new("fire_axe")
	game._right_click()
	check("not with something in a hand", not game.hauling.is_hauling())
	game.inventory.hands[0] = null
	game._right_click()
	await wait(0.2)
	check("both hands take it", game.hauling.carried == "microwave" and fitting("microwave") == null)
	check("nothing is left behind", not game.level.get_children().any(func(n: Node) -> bool: return n is Microwave and not n.is_queued_for_deletion()))
	check("and nothing else fits into them", not game.inventory.fits(Item.new("fire_axe"), game.inventory.hands, 0))
	await picture("carry_hands")
	await go("office_apartment", 640.0)
	aim_at(Vector2(642, 220))
	await wait(0.2)
	await picture("carry_ghost")
	game._right_click()
	await wait(0.2)
	var works := game.level.get_children().filter(func(n: Node) -> bool: return n is Microwave)
	check("at home it stands on the counter", not game.hauling.is_hauling() and works.size() == 1 and absf(works[0].position.y - 215.0) < 12.0)
	game.inventory.hands[0] = Item.new("open_beans")
	works[0].use(game)
	check("and still works", works[0].on)
	await picture("carry_placed")
	works[0]._switch(false)
	works[0].food = ""


func _boards() -> void:
	await go("apt_2403", 1500.0)
	game.inventory.hands.fill(null)
	var table := fitting("dining_small")
	check("a table is wood", table != null and table.prompt() == "Take it apart")
	game.survivor.place(table.position.x - 60.0)
	heard.clear()
	table.use(game)
	check("it comes apart", await until(func() -> bool: return fitting("dining_small") == null, 9.0))
	check("into boards (%d)" % floor_items("slat"), floor_items("slat") >= 2)
	check("which is loud (%.2f)" % heard.max(), heard.max() > 0.5)
	await picture("boards_floor")
	game.inventory.pockets[0] = Item.new("screwdriver")
	Stats.levels.strength = 3
	var shelf := fitting("bookcase")
	game.survivor.place(shelf.position.x - 40.0)
	await wait(0.2)
	heard.clear()
	shelf.use(game)
	await until(func() -> bool: return fitting("bookcase") == null, 9.0)
	check("a screwdriver keeps it quiet (%.2f)" % (heard.max() if heard else 0.0), fitting("bookcase") == null and heard.max() < 0.3)
	game.inventory.hands[0] = Item.new("slat")
	game.inventory.hands[0].count = 2
	var door := game.level.get_node("ToHallway") as RoomDoor
	game.survivor.place(door.position.x)
	await wait(0.2)
	var began := Time.get_ticks_msec()
	door.barricade().use(game)
	check("a door is boarded up fast", await until(func() -> bool: return door.barricade().is_up(), 5.0))
	check("in %.1f seconds" % ((Time.get_ticks_msec() - began) / 1000.0), Time.get_ticks_msec() - began < 3800)
	check("and that is heard", heard.max() > 0.7)
	await picture("boards_door")


func _power() -> void:
	check("no bar without a flashlight", game.power_bar.tall() == 0.0)
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.clothes_changed.emit()
	game.flashlight.on = true
	await wait(0.2)
	check("a bar for its batteries", game.power_bar.visible and game.power_bar._charge > 0.5)
	await picture("power_bar")
	game.flashlight.on = false


func _radio() -> void:
	var radio := Item.new("receiver")
	game.inventory.pockets[1] = radio
	game.receiver.switch(game)
	await wait(0.2)
	check("the pocket radio runs", radio.runs and game.receiver.strength == 0.0)
	var mimic := game.mimic
	mimic.state = Mimic.State.STALK if "STALK" in Mimic.State else Mimic.State.values()[1]
	mimic.place = Building.place("hall_25_north") if false else Building.place("hall_25_south")
	mimic.x = 500.0
	await wait(0.2)
	check("nothing from another floor", game.receiver.strength == 0.0)
	mimic.place = Building.place("hall_24_south")
	await wait(0.2)
	var far := game.receiver.strength
	mimic.place = Building.place("hall_24_north")
	mimic.x = 900.0
	await wait(0.2)
	var near := game.receiver.strength
	mimic.place = Building.place("apt_2403")
	mimic.x = game.survivor.world_x - 500.0
	await wait(0.2)
	var here := game.receiver.strength
	check("louder the closer it is (%.2f %.2f %.2f)" % [far, near, here], far > 0.1 and near > far and here > near)
	var others := game.sounds.interference
	var hear := func() -> float:
		game.noise_meter._wanted = 0.0
		game.noise_meter.level = 0.0
		others._begin(game, Interference.sources(game).filter(func(one: Dictionary) -> bool: return one.from == Interference.From.CARRIED)[0], "warn_static")
		return maxf(game.noise_meter.level, game.noise_meter._wanted)
	check("everyone can hear what comes through", hear.call() > 0.0)
	await picture("radio_bar")
	game.inventory.pockets[2] = Item.new("headphones")
	game.bag_screen._plug_in(radio)
	check("with headphones nobody does", radio.quiet and not game.inventory.has("headphones") and hear.call() == 0.0)
	game.receiver.switch(game)
	check("and off is off", not radio.runs and Interference.sources(game).all(func(one: Dictionary) -> bool: return one.from != Interference.From.CARRIED))
	mimic.state = Mimic.State.AWAY


func _bag() -> void:
	game.inventory.hands.fill(null)
	game.inventory.hands[0] = Item.new("sleeping_bag")
	await go("office_apartment", 1590.0)
	check("not in front of a door", Camp.trouble(game, 1590.0) != "")
	await go("office_apartment", 50.0)
	check("in the bathroom it is", Camp.trouble(game, 50.0) == "")
	Camp.lay(game, Vector2(-14, 293))
	check("it lies there",  not game.inventory.has("sleeping_bag"))
	await wait(0.2)
	await picture("bag_out")
	var bed: Bed = game.level.get_children().filter(func(n: Node) -> bool: return n is Bed and n.portable)[0]
	var bath := Camp.rest(game, bed.quality)
	var bath_safe := Camp.safety(game)
	game.survivor.place(1100.0)
	check("worse rest among tiles (%.2f %.2f)" % [bath, Camp.rest(game, bed.quality)], bath < Camp.rest(game, bed.quality) * 0.8)
	check("but safer (%.2f %.2f)" % [bath_safe, Camp.safety(game)], bath_safe > Camp.safety(game))
	check("the own bed is a very good one", Camp.words_for_bed(Camp.best_in(game, Game.APARTMENT)) == "a very good bed")
	game.survivor.place(50.0)
	game.needs.levels.rest = 0.2
	bed.use(game)
	await picture("bag_page")
	game.bag_screen.close()
	bed.second_use(game)
	check("it rolls up again", game.inventory.has("sleeping_bag"))
	await wait(0.1)
	check("and is gone from the floor", not game.level.get_children().any(func(n: Node) -> bool: return n is Bed and n.portable))
	Camp.lay(game, Vector2(-14, 293))


func _save() -> void:
	SaveGame.write(game)
	var kept := SaveGame.read()
	check("a save knows what was carried off", "MicrowaveBox1" in kept.hauling.gone[Building.place("apt_2504")])
	check("and what stands where", kept.hauling.stands[Game.APARTMENT].size() == 2)
	var other := (load(Game.APARTMENT) as PackedScene).instantiate() as Level
	game.hauling.fit_out(other, Game.APARTMENT)
	check("a room made anew has both", other.get_children().any(func(n: Node) -> bool: return n is Microwave) and other.get_children().any(func(n: Node) -> bool: return n is Bed and n.portable))
	other.free()
