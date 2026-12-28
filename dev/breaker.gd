extends "res://dev/handwork.gd"
## Development only: how the hacker and the gamer begin. Neither has an ID; the gamer's home is full; the breaker opens every kind of card reader. After `--`: a folder for pictures.


func _ready() -> void:
	get_window().unfocusable = true
	await _begin("gamer")
	var home := _at_home()
	check("the gamer has no ID at home", not "id_card" in home)
	var many := func(id: String) -> int: return home.count(id)
	check("plenty of water, food and pills (%d, %d, %d)" % [many.call("water"), many.call("beans") + many.call("noodles"), many.call("painkillers")],
		many.call("water") >= 12 and many.call("beans") + many.call("noodles") >= 12 and many.call("painkillers") >= 3)
	check("and nothing of it fell under the table", home.count("bandage") >= 2 and "disinfectant" in home and "can_opener" in home)
	await _end()
	await _begin("office")
	check("others still have theirs", "id_card" in _at_home())
	await _end()
	await _begin("hacker")
	check("the hacker has none either, but the breaker", not "id_card" in _at_home() and game.inventory.has(CardBreaker.ITEM))
	check("and is on the wanted list", Careers.is_wanted())
	await _doors()
	await _gate()
	await _elevator()
	await _empty()
	await _end()
	Careers.begin({})
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _begin(career: String) -> void:
	Careers.next = {chosen = career, woman = false, look = {}, seed = 77}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	await wait(0.6)
	game.help.visible = false


func _end() -> void:
	game.queue_free()
	await wait(0.2)


func _at_home() -> Array:
	var found := []
	for node in game.level.get_children():
		if node is Stash:
			found.append_array(node.items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id))
	return found


func breaker() -> Item:
	return game.inventory.find(CardBreaker.ITEM)


## Turns the dial like a hand would, until the reader gives in.
func turn_it(shot := "") -> void:
	var angle := 0.0
	await go_to(CardWork.DIAL + Vector2(12, 0))
	await button(MOUSE_BUTTON_LEFT, true)
	var left := 4000
	while work() is CardWork and work()._finished < 0.0 and left > 0:
		left -= 1
		var now := work() as CardWork
		var off := now._right - now.tuned
		if absf(off) > 0.02:
			angle += clampf(off * CardWork.TURNS * TAU, -0.25, 0.25)
		pointer = CardWork.DIAL + Vector2(12, 0).rotated(angle)
		game._mouse = now.position + pointer * now.scale
		await get_tree().process_frame
		if shot and now.found == 2 and now._held > 0.4:
			await picture(shot)
			shot = ""
	await button(MOUSE_BUTTON_LEFT, false)
	await wait(0.8)


func _doors() -> void:
	for steel: bool in [true, false]:
		var door: LockedDoor
		for hall: String in ["hall_25_south", "hall_24_west", "hall_24_south", "hall_24_north", "hall_25_east"]:
			game._show(Building.place(hall))
			await get_tree().process_frame
			for node in game.level.get_children():
				if door == null and node is LockedDoor and node.locked and node._takes_card() and node.is_bolted() == steel:
					door = node
			if door:
				break
		if door == null:
			check("there is a door to try (steel %s)" % steel, false)
			continue
		game.level.set_power(true)
		game.survivor.place(door.position.x - 20.0)
		await wait(0.5)
		check("it offers itself (steel %s): %s" % [steel, door.prompt()], door.prompt() == CardBreaker.PROMPT)
		var had := breaker().charge
		door.use(game)
		await wait(0.6)
		await turn_it("breaker_steel" if steel else "")
		check("the door is open, whole, and it cost something (%.2f)" % (had - breaker().charge), not door.locked and not door.broken and absf(had - breaker().charge - CardWork.COSTS * CardWork.NUMBERS) < 0.001)
		check("it does not lock it: only the card does", door.locks_room(game) == "")


func _gate() -> void:
	breaker().charge = 1.0
	game._show(Building.place("hall_23_west"))
	await get_tree().process_frame
	var gate: SecurityGate = game.level.get_children().filter(func(node: Node) -> bool: return node is SecurityGate)[0]
	game.level.set_power(false)
	check("a gate without power has nothing to break: %s" % gate.prompt(), gate.prompt() != CardBreaker.PROMPT)
	game.level.set_power(true)
	game.survivor.place(gate.middle() - 40.0)
	await wait(0.5)
	check("with power it has", gate.prompt() == CardBreaker.PROMPT)
	gate.use(game)
	await wait(0.6)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	var took := 0.0
	while work() and took < 90.0:
		await get_tree().process_frame
		took += get_process_delta_time()
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await wait(0.4)
	check("holding E does it too, slower (%d s)" % took, not gate.locked)


func _elevator() -> void:
	breaker().charge = 1.0
	game._show(Building.place(Building.SHAFT_AT[25][0]))
	await get_tree().process_frame
	var lift: Lift = game.level.get_children().filter(func(node: Node) -> bool: return node is Lift)[0]
	game.level.set_power(true)
	for number: int in [24, 25, 26]: # their generators run
		game.building.live[number] = true
		if game.building.generator_of(number):
			game.building.generator_of(number).running = true
		game.building.plugs[game.building.section_of(Building.place(Building.SHAFT_AT[number][0]))] = true
	game.survivor.place(lift.position.x)
	lift.arrive()
	lift._pressed = Lift.TOP
	await wait(0.3)
	check("the button for 26: %s" % lift.prompt(), "break the reader" in lift.prompt())
	lift.use(game)
	await wait(0.6)
	check("its reader is there", work() is CardWork)
	await turn_it("breaker_lift")
	await wait(6.0)
	check("and up it goes (%s)" % game.level.scene_file_path, game.level.floor_number == Lift.TOP)


func _empty() -> void:
	breaker().charge = 0.0
	check("nothing happens without batteries", not CardBreaker.can(game) and not CardBreaker.start(game, game.survivor.position, func() -> void: pass) and work() == null)
	check("new ones go in", game.inventory.has("batteries") and game.inventory.change_batteries(breaker()) and CardBreaker.can(game))
