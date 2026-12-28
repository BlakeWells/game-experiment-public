extends "res://dev/points.gd"
## Development only: things that were asked for or did not work, each tried the way it is played. After `--`: a folder
## for pictures.


func _ready() -> void:
	SaveGame.file = "user://asked_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	game.inventory.hands = [null, null]
	await _cans()
	await _bathroom()
	await _tap()
	await _search()
	await _corpse()
	_finds()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func press(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.12)


func _cans() -> void:
	await go("hall_24_north", 700.0)
	var can := Litter.new()
	can.kind = "can"
	game.level.add_child(can)
	can.position = Vector2(760, 304)
	game.survivor.place(752.0)
	game.survivor.velocity = 0.0
	await wait(0.3)
	var things: Array[Interactable] = [can]
	var rows := game.actions.rows_for(null, things)
	check("the menu for a can: %s" % [rows.map(func(r: Array) -> String: return r[0])], rows.any(func(r: Array) -> bool: return r[0] == "Pick up the empty can"))
	check("it is in reach", game.can_reach(can))
	for i in 12: # X moves on to the next thing in reach
		if game._chosen == can or game.attention.get("focused") == can:
			break
		await press(KEY_X)
	await press(KEY_E)
	await wait(1.2)
	check("X and E clear it away, with nothing in the bag", not game.inventory.has("can") and not is_instance_valid(can))
	# With the right button, from some steps away, straight through where a foot would kick it.
	for start: float in [640.0, 746.0, 880.0]:
		var had := game.inventory.count("can")
		can = Litter.new()
		can.kind = "can"
		game.level.add_child(can)
		can.position = Vector2(760, 304)
		game.survivor.place(start)
		game.survivor.velocity = 0.0
		await wait(0.3)
		game.aim = can.global_position + can.grab_at
		game._right_click()
		var moved := 0.0
		for i in 40:
			await wait(0.1)
			if not is_instance_valid(can):
				break
			moved = maxf(moved, absf(can.position.x - 760.0))
		check("the right button takes it from %d, kicked %d px" % [start, moved], game.inventory.count("can") == had and not is_instance_valid(can) and moved == 0.0)


func _bathroom() -> void:
	for room: String in ["office_apartment", "apt_2504"]:
		await go(room, 300.0)
		var slit: SlitWindow
		for node in game.level.get_children():
			if node is SlitWindow:
				slit = node
		check("%s has a narrow window" % room, slit != null)
		if slit == null:
			continue
		game.survivor.place(slit.global_position.x)
		game.clock.hour = 13.0
		for light in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = false
		await wait(0.6)
		var before: float = slit._light.open
		await picture("slit_shut_" + room)
		slit.use(game)
		await wait(1.2)
		check("open it lets in more light (%.2f, then %.2f)" % [before, slit._light.open], slit._light.open > before * 2.0)
		await picture("slit_open_" + room)


func _tap() -> void:
	await go("office_apartment", 300.0)
	for node in game.level.get_children():
		if node is Faucet:
			var things: Array[Interactable] = [node]
			var rows := game.actions.rows_for(null, things)
			check("the menu of the tap at %.0f: %s" % [node.position.x, rows.map(func(r: Array) -> String: return r[0])], rows.any(func(r: Array) -> bool: return r[0].begins_with("Drink")))
			game.needs.levels.water = 0.4
			game.survivor.place(node.global_position.x)
			await wait(0.2)
			for r: Array in rows:
				if r[0].begins_with("Drink"):
					(r[2] as Callable).call()
			await wait(4.5)
			check("and it is drunk from (%.2f)" % game.needs.levels.water, game.needs.levels.water > 0.6)


func _search() -> void:
	await go("apt_2504", 300.0)
	var box: Stash
	for node in game.level.get_children():
		if node is Stash and "cabinet" in node.what and Camp.is_bathroom(game.level, node.position.x):
			box = node
	check("2504 has a bathroom cabinet", box != null)
	if box:
		game.survivor.place(box.global_position.x)
		BagScreen.search(game, box)
		await wait(2.2)
		var open := game.bag_screen.searched()
		check("searching opens the box", open != null)
		await picture("search_bathroom")
		if open:
			game.bag_screen.close()
			await wait(0.6)


func _corpse() -> void:
	await go("hallway", 1000.0)
	for one in game.carrion.all():
		if one.body.get_parent() == game.level:
			game.survivor.place(one.x - 70.0)
			await wait(0.6)
			check("the neighbour's picture is solid", one.picture.modulate.a == 1.0 and one.picture.self_modulate.a == 1.0)
			await picture("corpse_hall")


## Twenty games: what bathrooms hold, and how many keycards lie about.
func _finds() -> void:
	var held := 0
	var cabinets := 0
	var most := 0
	var cards := {}
	for round in 20:
		for room: String in Building.ROOMS:
			var place := Flats.make(Building.place(room))
			Extras.add_to(place, Building.place(room))
			for node in place.get_children():
				if node is Stash:
					for id: String in node.holds:
						if id.begins_with("keycard"):
							cards[id] = room
					if "cabinet" in node.what and Camp.is_bathroom(place, node.position.x):
						cabinets += 1
						held += node.holds.size()
						most = maxi(most, node.holds.size())
			place.free()
	check("a bathroom cabinet holds %.2f things, %d at most" % [float(held) / maxi(cabinets, 1), most], held <= cabinets and most <= 2)
	print("      keycards in apartments: %s" % cards)
