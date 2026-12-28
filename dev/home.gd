extends "res://dev/flats.gd"
## Development only: cooking, the things that run at home, sheets, rope and the watch, each checked.
## After `--`: a folder for pictures.
var place := ""


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.6)
	place = game.level.scene_file_path
	game.level.set_power(true)
	game.building.plugs[game.building.section_of(place)] = true
	await _cook()
	await _heat()
	await _others()
	await _rope()
	await _watch()
	print("WRONG in total: ", bad)
	get_tree().quit()


func hand(id: String) -> void:
	game.inventory.hands[0] = Item.new(id)


func minutes(many: float) -> void:
	game.clock.advance(many / 60.0)
	await wait(1.1)


func t_now() -> float:
	return game.traces.now()


func idle() -> void:
	await until(func() -> bool: return game.survivor.is_free() and not game._travelling, 5.0)


func _cook() -> void:
	game.survivor.place(700.0)
	var stove := Stove.new()
	add(stove, Vector2(720, 250))
	hand("open_beans")
	check("the stove offers to cook what is carried: %s" % stove.prompt(), stove.prompt() == "Cook opened beans")
	stove.use(game)
	await idle()
	check("the pan is on", stove.food == "open_beans" and stove.on and not game.inventory.has("open_beans"))
	await wait(1.2)
	await minutes(6.0)
	check("after six minutes: %s" % stove.seen_as(), stove.seen_as() == "Getting warm.")
	await minutes(8.0)
	check("after a quarter of an hour: %s" % stove.seen_as(), stove.seen_as().begins_with("Hot"))
	await picture("stove")
	stove.use(game)
	check("hot food", game.inventory.has("hot_beans") and stove.food == "" and not stove.on)
	game.needs.levels.food = 0.2
	game.needs.levels.sanity = 0.5
	game.bag_screen.open()
	for spot: Array in game.bag_screen.spots():
		if spot[0][spot[1]] and spot[0][spot[1]].id == "hot_beans":
			game.bag_screen._use_up(spot)
			break
	game.bag_screen.close()
	var cold := Item.cooked("hot_beans", t_now() - 2.0)
	game.inventory.hands[1] = cold
	var mood: float = game.needs.levels.sanity
	game.bag_screen.open()
	game.bag_screen._use_up([game.inventory.hands, 1, "hands"])
	game.bag_screen.close()
	check("gone cold it only fills", game.needs.levels.sanity <= mood)
	check("fills, does the mind good and leaves a can", game.needs.levels.food > 0.75 and game.needs.levels.sanity > 0.58 and game.inventory.has("can"))
	hand("noodles")
	game.inventory.pockets[1] = null
	stove.use(game)
	await idle()
	await wait(1.2)
	var before: float = game.mimic.heat.get(place, 0.0)
	game.mimic.place = Building.place("hallway")
	await minutes(40.0)
	check("forgotten, it burns: %s" % stove.seen_as(), stove.seen_as().begins_with("Burnt"))
	await wait(1.1)
	check("and that is smelled", game.mimic.heat.get(place, 0.0) > before)
	stove.use(game)
	check("burnt food", game.inventory.has("burnt_food"))
	stove.queue_free()


func _heat() -> void:
	var oven := Microwave.new()
	add(oven, Vector2(720, 240))
	hand("noodles")
	var heard := []
	var listen := func(_at: Vector2, loud: float) -> void: heard.append(loud)
	game.noise.connect(listen)
	oven.use(game)
	oven.left = 1.2
	await wait(0.2)
	await picture("microwave")
	oven.use(game)
	await wait(1.0)
	check("opened in the last moment: hot and quiet", game.inventory.has("hot_noodles") and heard.is_empty())
	hand("noodles")
	oven.use(game)
	oven.left = 0.3
	await wait(3.2)
	check("else it beeps three times (%s)" % [heard], heard.size() == 3)
	oven.use(game)
	check("and the food is still hot", game.inventory.has("hot_noodles"))
	hand("noodles")
	oven.use(game)
	oven.use(game)
	check("too early it is still cold", game.inventory.has("noodles") and not oven.on)
	game.noise.disconnect(listen)
	oven.queue_free()


func _others() -> void:
	var radio := Radio.new()
	add(radio, Vector2(740, 240))
	radio.use(game)
	await wait(1.2)
	check("a radio covers quiet noise (%.2f)" % game.covered, game.covered > 0.1)
	await picture("radio")
	radio.use(game)
	var machine := WashingMachine.new()
	add(machine, Vector2(780, 280))
	machine.use(game)
	await wait(1.2)
	check("a washing machine covers more (%.2f)" % game.covered, machine.on and game.covered > 0.2)
	await minutes(61.0)
	check("and stops after an hour", not machine.on)
	var books := Books.new()
	books.titles = ["One", "Two"]
	add(books, Vector2(700, 230))
	game.flashlight.on = true
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.needs.levels.sanity = 0.4
	await wait(0.2)
	books.use(game)
	await wait(4.0)
	await idle()
	check("a book does good, once (%.2f, %s)" % [game.needs.levels.sanity, game.thought.text], game.needs.levels.sanity > 0.45 and game.titles_read == ["One"] and "Two" in books.prompt())
	var mirror := Mirror.new()
	add(mirror, Vector2(700, 230))
	await idle()
	await mirror.use(game)
	check("the mirror says how it is: %s" % game.thought.text, game.thought.text == Mirror.words(game))
	for node: Node in [radio, machine, books, mirror]:
		node.queue_free()


func _rope() -> void:
	var bed := Bed.new()
	add(bed, Vector2(700, 250))
	game.inventory.hands = [null, null]
	bed.second_use(game)
	check("a sheet comes off the bed", game.inventory.has("sheet") and bed.sheets == 1)
	game.inventory.pockets = [null, null, null, null]
	game.bag_screen.open()
	for spot: Array in game.bag_screen.spots():
		if spot[0][spot[1]] and spot[0][spot[1]].id == "sheet":
			game.bag_screen._tear_up(spot)
	var strips := func(id: String) -> Array:
		return (game.inventory.pockets + game.inventory.hands + game.inventory.in_bag()).filter(func(item: Item) -> bool: return item and item.id == id)
	check("torn up it gives three strips", strips.call("cloth").size() == 1 and strips.call("cloth")[0].count == 3)
	game.inventory.take([Item.new("cloth")], 0)
	check("a fourth takes a spot of its own", strips.call("cloth").size() == 2)
	for id: String in ["cloth", "cloth", "short_rope"]:
		var all: Array = strips.call(id)
		var one: Item = all[0]
		game.bag_screen._joining = one
		game.bag_screen._join(one if one.count > 1 else all[1], one.count > 1)
		await until(func() -> bool: return not game.bag_screen.is_busy(), 10.0)
	game.bag_screen.close()
	check("four strips make a rope", game.inventory.has("sheet_rope") and not game.inventory.has("cloth"))
	bed.queue_free()


func _watch() -> void:
	if game.inventory.wearing("watch") == null:
		game.inventory.worn[Item.SLOTS.find("watch")] = Item.new("watch")
	await wait(0.3)
	click(game.watch_face.position + Vector2(20, 10))
	await wait(0.4)
	check("clicking the watch opens it", game.bag_screen.visible and game.bag_screen.page is WatchPage)
	await picture("watch")
	var page: WatchPage = game.bag_screen.page
	if page == null:
		return
	var watch := page.watch
	watch.alarm_on = false
	page.click(page.buttons().timer.get_center())
	page.click(page.buttons().timer.get_center())
	check("two presses set the timer to ten minutes", watch.alarm_on and absf(fposmod(watch.alarm_at - game.clock.hour, 24.0) * 60.0 - 10.0) < 0.5)
	page.click(page.buttons().light.get_center())
	await wait(0.2)
	check("and it has a light", game._watch_glow.current_energy() > 0.2)
	game.bag_screen.close()
	await picture("watch_light")
