extends "res://dev/boxes.gd"
## Development only: how much room things take. Sizes, turning, swapping, pouches of a vest, a sling for long guns, every
## career's first morning, drawers and the floor, and dragging with real mouse events. Give a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://grid_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	RenderingServer.render_loop_enabled = DisplayServer.get_name() == "headless"
	_sizes()
	_carries()
	_careers()
	_keeps()
	await _shows()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


## Nothing lies across anything else or over an edge.
func _is_tidy(place: Array, shape: Dictionary) -> bool:
	return range(place.size()).all(func(i: int) -> bool: return place[i] == null or Packing.is_free(place, shape, Packing.covers(place[i], shape, i), [place[i]]))


func _all_tidy(own: Inventory) -> bool:
	return _is_tidy(own.pockets.slice(0, Inventory.SLING), Packing.POCKETS) and (own.pouches() + [own.in_bag()]).all(func(place: Array) -> bool: return place.is_empty() or _is_tidy(place, own.shape_of(place)))


func _sizes() -> void:
	for id: String in Item.ALL:
		var about: Dictionary = Item.ALL[id]
		var size := Packing.size_of_id(id)
		var fits: bool = size.x * size.y <= 2
		if (about.get("size", Item.Size.NORMAL) == Item.Size.SMALL) != fits:
			check("%s: small things fit a pocket, and nothing else does (%s)" % [id, size], false)
		for turns_into: String in [about.get("leaves", ""), about.get("opens", ""), about.get("cooks", "")]:
			if turns_into and (Packing.size_of_id(turns_into).x > size.x or Packing.size_of_id(turns_into).y > size.y):
				check("%s becomes %s, which is larger" % [id, turns_into], false)
	for id: String in Packing.SIZES.keys() + Packing.ROOM.keys():
		if not Item.ALL.has(id) and true:
			check("%s exists" % id, false)
	for id: String in Item.ALL:
		if Item.ALL[id].get("slot", "") == "bag" and not Packing.ROOM.has(id):
			check("%s has room in it" % id, false)
	check("sizes of %d things" % Item.ALL.size(), true)


## Between the pictures nothing is drawn, which is most of the time without a graphics card. It needs --fixed-fps 60, and
## has to go if the game ever uses GPU particles.
func picture(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await super(called)
	RenderingServer.render_loop_enabled = DisplayServer.get_name() == "headless"


func _fresh(worn: Array) -> Inventory:
	return Inventory.new(worn)


func _carries() -> void:
	Stats.levels.strength = 2
	var own := _fresh(["hoodie", "slacks"])
	var many := 0
	while own.take([Item.new("batteries")], 0):
		many += 1
	check("eight tiny things in the pockets, two in the hoodie, two in the hands: %d" % many, many == 12)
	own = _fresh(["tee_white", "slacks"])
	many = 0
	while own.take([Item.new("water")], 0):
		many += 1
	check("a bottle fills a pocket: %d" % many, many == 6 and _all_tidy(own))
	own = _fresh(["tee_white", "slacks", "police_vest"])
	many = 0
	while own.take([Item.new("p12_magazine")], 0):
		many += 1
	check("a police vest takes ten magazines more: %d" % many, many == 20)
	check("they are at hand", own.at_hand("p12_magazine"))
	own = _fresh(["tee_white", "slacks"])
	check("a pistol goes into a pocket, turned", own.take([Item.new("p12:5")], 0) and own.pockets[0] != null and own.pockets[0].turned)
	var pistol: Item = own.pockets[0]
	pistol.silenced = true
	check("with a silencer it is too long for a pocket", own.refit(pistol) and own.hands[0] == pistol and own.pockets[0] == null)
	own.hands[0] = null
	check("a shotgun hangs from the sling", own.take([Item.new("shotgun")], 0) and own.pockets[Inventory.SLING] != null)
	check("a second one is in the hands", own.take([Item.new("shotgun")], 0) and own.hands[0] != null)
	check("a crowbar needs the other hand", own.take([Item.new("crowbar")], 0) and own.hands[1] != null)
	check("then nothing big fits any more", not own.take([Item.new("crowbar")], 0))
	own = _fresh(["tee_white", "slacks", "bag"])
	var bag := own.in_bag()
	check("a satchel has four rows for the usual strength", bag.size() == 16)
	check("two big things fill it", own.take([Item.new("crowbar")], 0) and own.take([Item.new("laptop")], 0) and _all_tidy(own))
	var crowbar := bag.find_custom(func(item: Item) -> bool: return item != null and item.id == "crowbar")
	check("nothing goes where they lie", not own.fits(Item.new("batteries"), bag, crowbar + 1) and own.fits(Item.new("batteries"), bag, 3))
	bag.fill(null)
	bag[0] = Item.new("water")
	bag[1] = Item.new("water")
	bag[4] = Item.new("beans") # below the first, as other code would write it
	check("what lies across something else moves", own.settle().is_empty() and _all_tidy(own) and own.count("water") == 2 and own.has("beans"))
	own.pockets[0] = Item.new("batteries")
	check("two things of another size trade places", own.move(own.pockets, 0, bag, 0) and own.pockets[0].id == "water" and bag[0].id == "batteries" and _all_tidy(own))
	own = _fresh(["tee_white", "slacks", "police_vest"])
	own.pouches()[0][0] = Item.new("bandage")
	var vest: Item = own.wearing("jacket")
	check("a vest does not go into itself", not own.fits(vest, vest.inside, 3))
	var floor_of := []
	floor_of.resize(32)
	check("a vest that comes off keeps what is in it", own.move(own.worn, Item.SLOTS.find("jacket"), floor_of, 0) and not own.has("bandage") and vest.inside[0] != null)
	own = _fresh(["tee_white", "slacks", "police_vest", "trek_pack"])
	own.in_bag()[0] = Item.new("water")
	own.pouches()[0][0] = Item.new("bandage")
	var left := own.change_into([Item.new("navy_grey")], 0)
	check("into a uniform, everything comes along", own.has("water") and own.has("bandage") and _all_tidy(own) and left.any(func(item: Item) -> bool: return item.id == "police_vest"))


func _careers() -> void:
	var was := Careers.chosen
	for id: String in Careers.ALL:
		Careers.chosen = id
		var own := _fresh([])
		Careers.dress(own)
		var one: Dictionary = Careers.ALL[id]
		var missing: Array = (one.get("hands", []) + one.get("pockets", ["phone"]) + one.get("bag", [])).filter(func(code: String) -> bool: return code != "" and not own.has(code.get_slice(":", 0)))
		check("%s has everything on the first morning %s, wallet: %s" % [id, missing, own.has("wallet")], missing.is_empty() and own.has("wallet") and own.has("keycard") and _all_tidy(own) and own.hands.count(null) == 2)
	Careers.chosen = was


func _keeps() -> void:
	var own := _fresh(["police_shirt", "slacks", "police_vest", "police_pack"])
	own.take([Item.new("p12:5")], 0)
	own.pouches()[0][3] = Item.new("bandage")
	var worn := SaveGame.items_from(JSON.parse_string(JSON.stringify(SaveGame.items_of(own.worn))), own.worn.size())
	var pockets := SaveGame.items_from(JSON.parse_string(JSON.stringify(SaveGame.items_of(own.pockets))), own.pockets.size())
	check("a save keeps where and how things lie", worn[Item.SLOTS.find("jacket")].inside[3].id == "bandage" and pockets[0].turned)
	var box := Stash.new()
	box.what = "drawer"
	for id: String in ["coat", "coat", "crowbar", "fire_axe", "laptop", "water", "water", "shotgun"]:
		box.add(Item.new(id))
	box.lay_out()
	check("a full drawer grows, nothing is lost: %d rows" % (box.items.size() / Packing.WIDE), box.items.size() - box.items.count(null) == 8 and _is_tidy(box.items, Packing.box(box.items.size() / Packing.WIDE)))
	check("the others put no ninth thing in", not box.puts("can"))
	box.free()


func _turn() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_R
		e.keycode = KEY_R
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.05)


func _mouse(where: Vector2, down: Variant = null) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
	e.position = where
	if down != null:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
	Input.parse_input_event(e)
	await wait(0.05)


func _shows() -> void:
	var own := game.inventory
	Careers.chosen = "police"
	Careers.dress(own)
	for code: String in ["p12_magazine:12", "p12_magazine:3", "bullets_45:9", "bandage", "shotgun:6", "water", "beans", "crowbar", "medkit", "batteries", "mre", "flare", "book:Tides", "can", "slat:3"]:
		own.take([Item.new(code)], 0)
	await go("office_apartment", 640.0)
	bag().open()
	await wait(0.8)
	await picture("grid_floor")
	bag().close()
	var stash := await _open_with(["sheet", "bandage", "can", "coat", "noodles", "water", "toolbox:2", "jug"])
	await wait(0.8)
	await picture("grid_box")
	var spots := bag().spots()
	var bad_ones := 0
	for i in spots.size():
		for k in i:
			bad_ones += int((spots[i][3] as Rect2).grow(-1).intersects((spots[k][3] as Rect2).grow(-1)))
	check("no two places lie over each other: %d" % bad_ones, bad_ones == 0)
	own.in_bag().fill(null)
	var noodles := stash.items.find_custom(func(item: Item) -> bool: return item != null and item.id == "noodles")
	await _mouse(at(stash.items, noodles))
	await _mouse(at(stash.items, noodles), true)
	var goal := at(own.in_bag(), 6)
	await _mouse(goal)
	await _turn()
	bag().set_process(false) # there is no real mouse here
	bag().pointer = (goal - bag()._origin) / bag()._scale
	bag().queue_redraw()
	await picture("grid_turn")
	bag().set_process(true)
	await wait(0.3) # saving the picture took one long frame, which would swallow the next short wait
	await _mouse(goal, false)
	check("R turns what is dragged", own.in_bag().any(func(item: Item) -> bool: return item != null and item.id == "noodles" and item.turned))
	bag().close()
	await wait(1.0)
	check("the picture goes back", is_zero_approx(game.screen.beside))
	for x: float in [60.0, 1500.0]:
		await go("office_apartment", x)
		BagScreen.search(game, stash)
		await wait(0.8)
		var seen := Rect2(Vector2.ZERO, game.size)
		check("all of it fits on the screen at %d" % x, bag().spots().all(func(one: Array) -> bool: return seen.encloses(Rect2(bag().on_screen(one[3].position), one[3].size * bag()._scale))))
		await picture("grid_at_%d" % x)
		bag().close()
		await wait(0.5)
