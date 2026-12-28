extends "res://dev/papers.gd"
## Development only: the right button in a container. The ring of choices opens there as it does in the bag, a drink is
## drunk out of the fridge, a closer look works. Everything can be dragged between the container, the body, the pockets,
## the bag and the floor, with the whole screen in view. Give a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://boxes_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _right_button()
	await _drag()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func press_at(where: Vector2, button: MouseButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = where
		Input.parse_input_event(e)
		await wait(0.05)


func bag() -> BagScreen:
	return game.bag_screen


## The number of the first thing of a kind in a list, or -1.
func where(list: Array, id: String) -> int:
	return list.find_custom(func(item: Item) -> bool: return item != null and item.id == id)


## Where a spot is on the screen.
func at(list: Array, i: int) -> Vector2:
	for one: Array in bag().spots():
		if is_same(one[0], list) and one[1] == i:
			return bag().on_screen((one[3] as Rect2).get_center())
	return Vector2(-9, -9)


func ring(list: Array, i: int) -> void:
	await press_at(at(list, i), MOUSE_BUTTON_RIGHT)


func words() -> Array:
	return bag().wheel.choices.map(func(one: Array) -> String: return one[0])


func choose(what: String) -> void:
	await press_at(bag().on_screen(bag().wheel.spot_of(what)), MOUSE_BUTTON_LEFT)


func _open_with(ids: Array) -> Stash:
	var stash: Stash = game.level.get_node("KitchenCabinets")
	stash.items.fill(null)
	for i in ids.size(): # each in a column of its own, so that the checks know where they are
		stash.items[i] = Item.new(ids[i])
	stash.set_meta("seen", true)
	BagScreen.search(game, stash)
	await wait(0.2)
	return stash


func _right_button() -> void:
	await go("office_apartment", 640.0)
	game.inventory.lose("water")
	var stash := await _open_with(["water", "bandage", "book:Tides", "sheet", "watch"])
	check("the cupboard is open", bag().searched() == stash)
	await ring(stash.items, where(stash.items, "water"))
	check("the ring opens in there", bag().wheel != null and "Drink" in words() and "Take" in words() and "Inspect" in words())
	await picture("box_ring")
	game.needs.levels.water = 0.2
	await choose("Drink")
	check("it takes a moment", bag().is_busy())
	await wait(0.4)
	await picture("box_drinks")
	check("and the thirst is less", await until(func() -> bool: return game.needs.levels.water > 0.4, 4.0))
	check("the empty bottle stays there", where(stash.items, "bottle") >= 0)
	await ring(stash.items, where(stash.items, "bandage"))
	await choose("Inspect")
	await wait(0.1)
	check("a closer look", bag()._inspected != null and bag()._inspected.id == "bandage")
	await picture("box_inspect")
	await press_at(at(stash.items, where(stash.items, "bandage")), MOUSE_BUTTON_LEFT)
	check("a click puts it back, and takes nothing", bag().visible and bag()._inspected == null and where(stash.items, "bandage") >= 0)
	await ring(stash.items, where(stash.items, "bandage"))
	await choose("Take")
	check("Take takes it", where(stash.items, "bandage") < 0 and game.inventory.has("bandage"))
	await ring(stash.items, where(stash.items, "sheet"))
	await choose("Tear up")
	check("a sheet is torn up in there", await until(func() -> bool: return where(stash.items, "cloth") >= 0, 5.0))
	await ring(stash.items, where(stash.items, "bottle"))
	await press_at(Vector2(4, 4), MOUSE_BUTTON_LEFT)
	check("a click beside the ring only closes it", bag().visible and bag().wheel == null)
	await ring(stash.items, where(stash.items, "watch"))
	await choose("Set the alarm")
	await wait(0.2)
	check("the alarm of a watch is set in there", bag().searched() == stash and bag().page is WatchPage)
	bag().close()
	await wait(0.2)
	game.inventory.pockets[0] = Item.new("water")
	await _open_with(["bandage"])
	await ring(game.inventory.pockets, 0)
	check("what is carried has its choices too", "Drink" in words() and "Put down" in words() and "Put in" in words())
	await choose("Put down")
	await wait(0.1)
	check("and can be put on the floor beside it", not game.inventory.has("water") and bag()._ground.items.any(func(item: Item) -> bool: return item != null and item.id == "water"))
	await picture("box_floor")
	await press_at(Vector2(4, 4), MOUSE_BUTTON_LEFT)
	await wait(0.2)
	check("a click beside everything shuts it", bag()._here == null and not bag().visible)


## With the real mouse events, from one place to another. `name` takes a picture on the way.
func drag(from: Vector2, to: Vector2, name := "") -> void:
	for step in 3:
		var where := from if step == 0 else to
		var e := InputEventMouseMotion.new()
		e.position = where
		Input.parse_input_event(e)
		await wait(0.05)
		if step == 1:
			if name:
				await picture(name)
			continue
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = step == 0
		b.position = where
		Input.parse_input_event(b)
		await wait(0.05)


func is_there(list: Array, i: int, id: String) -> bool:
	return list[i] != null and list[i].id == id


func _drag() -> void:
	var own := game.inventory
	own.hands = [null, null]
	own.pockets = [Item.new("batteries"), Item.new("matches"), null, null]
	own.worn[Item.SLOTS.find("bag")] = Item.new("trek_pack")
	own.in_bag().fill(null)
	var stash := await _open_with(["sheet", "bandage", "can", "coat"])
	var last := stash.items.size() - 1
	var kinds := bag().spots().map(func(one: Array) -> Variant: return one[2])
	check("everything is open at once", [Inventory.WORN, Inventory.HANDS, Inventory.POCKETS, Inventory.BAG, BagScreen.HERE, BagScreen.GROUND].all(func(kind: Variant) -> bool: return kind in kinds))
	await picture("box_both")
	await drag(at(stash.items, where(stash.items, "bandage")), at(own.pockets, 3), "box_drag")
	check("a thing goes where it is dropped, turned if need be", where(stash.items, "bandage") < 0 and is_there(own.pockets, 3, "bandage") and own.pockets[3].turned)
	await drag(at(own.pockets, 0), at(stash.items, last))
	check("and out of a pocket into the cupboard", is_there(stash.items, last, "batteries") and own.pockets[0] == null)
	await drag(at(stash.items, where(stash.items, "sheet")), at(own.pockets, 0))
	check("nothing big goes into a pocket: %s" % bag()._message, where(stash.items, "sheet") >= 0 and own.pockets[0] == null)
	await drag(at(stash.items, where(stash.items, "sheet")), at(own.in_bag(), 7))
	check("but into the bag", where(own.in_bag(), "sheet") >= 0 and where(stash.items, "sheet") < 0)
	await drag(at(stash.items, last), at(own.pockets, 1))
	check("two things trade places", is_there(stash.items, last, "matches") and is_there(own.pockets, 1, "batteries"))
	await drag(at(stash.items, last), at(stash.items, last - 8))
	check("and they can be put in order", is_there(stash.items, last - 8, "matches"))
	await press_at(at(own.pockets, 1), MOUSE_BUTTON_LEFT)
	check("a click sends a thing across", not own.has("batteries") and where(stash.items, "batteries") >= 0)
	await press_at(at(stash.items, where(stash.items, "batteries")), MOUSE_BUTTON_LEFT)
	check("and back", own.has("batteries"))
	var jacket := Item.SLOTS.find("jacket")
	var before: Item = own.worn[jacket]
	await drag(at(stash.items, where(stash.items, "coat")), at(own.worn, jacket), "box_dress")
	check("a coat is dragged onto the body", is_there(own.worn, jacket, "coat") and (before == null or before in stash.items))
	await drag(at(own.worn, jacket), at(stash.items, last - 1))
	check("and back into the cupboard", own.worn[jacket] == null and where(stash.items, "coat") >= 0)
	await drag(at(stash.items, where(stash.items, "coat")), at(own.worn, Item.SLOTS.find("shoes")))
	check("never onto the feet: %s" % bag()._message, where(stash.items, "coat") >= 0)
	await press_at(at(stash.items, where(stash.items, "coat")), MOUSE_BUTTON_LEFT)
	check("a click puts it on where nothing is worn", is_there(own.worn, jacket, "coat"))
	await drag(at(own.pockets, 3), at(bag()._ground.items, 0))
	check("the floor is there to drop things on", where(bag()._ground.items, "bandage") >= 0)
	await drag(at(bag()._ground.items, where(bag()._ground.items, "bandage")), at(stash.items, last))
	check("and to pick them up from", where(stash.items, "bandage") >= 0)
	for x: float in [60.0, 640.0, 1500.0]:
		bag().close()
		await go("office_apartment", x)
		BagScreen.search(game, stash)
		await wait(0.5)
		var seen := Rect2(Vector2.ZERO, game.size)
		check("all of it fits on the screen at %d" % x, bag().spots().all(func(one: Array) -> bool: return seen.encloses(Rect2(bag().on_screen(one[3].position), one[3].size))))
		await picture("box_at_%d" % x)
	bag().close()
