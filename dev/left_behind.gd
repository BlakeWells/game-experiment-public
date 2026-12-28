extends "res://dev/boxes.gd"
## Development only: the floor in the bag is only what lies beside the survivor. It stays behind when they walk on, also while a
## thing is dragged, its ring of choices is open or it is being drunk, and round the corner into the next hall. Real keys and mouse.
## Turning a corner waits for a drawn picture, so it needs xvfb and not --headless.

const HALL := "hall_25_south"


func _ready() -> void:
	SaveGame.file = "user://left_behind_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _walks_on()
	await _hands_busy()
	await _next_hall()
	await _beside_a_drawer()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func key(what: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = what
	e.physical_keycode = what
	e.pressed = down
	Input.parse_input_event(e)


func tab() -> void:
	key(KEY_TAB, true)
	await wait(0.05)
	key(KEY_TAB, false)
	await wait(0.15)


func walk(way: Key, seconds: float) -> void:
	key(way, true)
	await wait(seconds)
	key(way, false)
	await wait(0.4)


## What the floor of the bag shows.
func shown() -> Array:
	var heap := bag()._ground if bag()._ground else bag()._here
	return names(heap.items) if is_instance_valid(heap) else []


func names(of: Array) -> Array:
	return of.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id)


## An open bag, with a bottle of water on the floor beside it.
func _put_down(room: String, x: float) -> void:
	bag().close()
	await go(room, x)
	for heap: Node in all(func(node: Node) -> bool: return node is Stash and node.is_in_group("heaps")):
		heap.free()
	game.inventory.lose("water")
	game.inventory.pockets[0] = Item.new("water")
	await tab()
	await ring(game.inventory.pockets, 0)
	await choose("Put down")
	await wait(0.1)


func _walks_on() -> void:
	await _put_down("office_apartment", 900.0)
	check("it lies on the floor", shown() == ["water"] and not game.inventory.has("water"))
	await walk(KEY_D, 1.5)
	check("a few steps on it is left behind", bag().visible and shown() == [])
	await walk(KEY_A, 1.3)
	check("and there again when I come back (%d)" % game.survivor.world_x, bag().visible and shown() == ["water"])
	bag().close()
	await go("office_apartment", 1100.0)
	await tab()
	check("not when the bag is opened elsewhere", shown() == [])


func _hands_busy() -> void:
	await _put_down("office_apartment", 900.0)
	await ring(bag()._here.items, 0)
	check("its choices are open", bag().wheel != null)
	await walk(KEY_D, 1.5)
	check("they go when I walk on", bag().visible and bag().wheel == null and shown() == [])
	await _put_down("office_apartment", 900.0)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at(bag()._here.items, 0)
	Input.parse_input_event(e)
	await wait(0.05)
	check("it is being dragged", bag().is_holding())
	await walk(KEY_D, 1.5)
	check("it does not come along", bag().visible and not bag().is_holding() and shown() == [])
	await _put_down("office_apartment", 900.0)
	await ring(bag()._here.items, 0)
	await choose("Drink")
	bag()._takes = 30.0
	await walk(KEY_D, 1.5)
	check("nobody drinks from afar", bag().visible and not bag().is_busy() and shown() == [])


func _next_hall() -> void:
	await go(HALL, 900.0)
	var way := KEY_D if game.level.right_to else KEY_A
	await _put_down(HALL, game.level.walk_to - 30.0 if game.level.right_to else game.level.walk_from + 30.0)
	await ring(bag()._here.items, 0)
	key(way, true)
	var turned := await until(func() -> bool: return Building.short(game.level.scene_file_path) != HALL, 8.0)
	key(way, false)
	await wait(0.5)
	check("round the corner nothing comes along (%s %d %s)" % [Building.short(game.level.scene_file_path), game.survivor.world_x, shown()], turned and shown() == [] and bag().wheel == null)
	# By another way it can be the very same distance from the wall.
	await _put_down("office_apartment", 900.0)
	await go(HALL, 900.0)
	check("nor to the same spot in another place", shown() == [])
	await _put_down("office_apartment", 640.0)
	bag().close()
	await _open_with(["can"])
	await go(HALL, 640.0)
	check("a drawer stays in its room, too", not bag().visible)


func _beside_a_drawer() -> void:
	await _put_down("office_apartment", 640.0)
	bag().close()
	var stash := await _open_with(["can"])
	check("beside a drawer the floor is there as well", bag().searched() == stash and shown() == ["water"])
	await ring(stash.items, 0)
	await walk(KEY_D, 1.5)
	check("walking off shuts it, whatever is open", not bag().visible and names(stash.items) == ["can"])
	await tab()
	check("and the floor there is empty", shown() == [])
	bag().close()
	Stash.drop(game.level, Item.new("matches"), 1000.0, 1.0)
	await go("office_apartment", 948.0)
	await tab()
	check("too far off to see it yet", shown() == [])
	await walk(KEY_D, 0.4)
	check("what I come to turns up (%d)" % game.survivor.world_x, shown() == ["matches"])
	bag().close()
