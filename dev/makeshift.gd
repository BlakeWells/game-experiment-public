extends "res://dev/points.gd"
## Development only: a makeshift spark plug is made from scrap and burns out in a generator after three days of use, a
## real one after a week. And the switches of the halls, which are repaired with scrap or with a toolbox. After `--`: a folder for pictures.

const HALL := "hall_25_south"


func _ready() -> void:
	SaveGame.file = "user://makeshift_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.5)
	game.clock.running = false
	await _made()
	await _at_a_switch()
	await _at_a_door()
	await _saved()
	await _struck()
	await _in_a_generator()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func empty() -> void:
	for place: Array in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		place.fill(null)


## Hours in small steps, the way they pass while somebody plays.
func pass_days(days: float) -> void:
	for i in ceili(days * 4.0):
		game.plug_wear.pass_time(6.0)


func box() -> JunctionBox:
	return game.place_called(Building.place(HALL)).get_node("JunctionBox") as JunctionBox


func lies_there() -> Array:
	return game.level.get_children().filter(func(n: Node) -> bool: return n is Stash and n.on_floor).reduce(func(all: Array, n: Stash) -> Array: return all + n.items.filter(func(i: Item) -> bool: return i != null and i.id.ends_with("plug")), [])


func _made() -> void:
	empty()
	game.inventory.pockets[0] = Item.new("scrap_metal")
	game.inventory.pockets[1] = Item.new("scrap_metal")
	game.inventory.pockets[2] = Item.new("electric_scrap")
	var bag := game.bag_screen
	bag.open(null)
	var craft := CraftPage.new(bag)
	var i := Item.CRAFTS.find_custom(func(one: Array) -> bool: return one[0] == "makeshift_plug")
	check("one electrical scrap is not enough", not craft.can_make(i))
	game.inventory.pockets[2].count = 2
	check("two and two are", craft.can_make(i))
	craft.chosen = i
	bag.page = craft
	await wait(0.3)
	await picture("makeshift_craft")
	craft.make(i)
	var made := game.inventory.find("makeshift_plug")
	check("it is made and the scrap is gone", made != null and not game.inventory.has("scrap_metal") and not game.inventory.has("electric_scrap"))
	check("good for about three days (%.0f hours, %s)" % [made.lasts, made.details()], made.lasts >= 2.7 * 24.0 and made.lasts <= 3.3 * 24.0 and "About 3 days left in it." in made.details())
	bag.page = null
	bag.close()


func _is_mended() -> bool:
	for i in 100:
		if not box().broken:
			return true
		await wait(0.1)
	return false


## The switch of a hall: broken when the game begins, and repaired with scrap or with tools.
func _at_a_switch() -> void:
	empty()
	game._show(Building.place(HALL))
	game.building.live[25] = true
	await wait(0.3)
	check("the switch is broken when the game begins, also on 25 (%s)" % box().seen_as(), box().broken and not box().plug and not game.level.power)
	game.survivor.place(box().position.x - 40.0)
	await wait(0.4)
	await picture("switch_broken")
	box().use(game)
	check("with empty hands it only says what it takes (%s)" % game.thought.text, "electrical scrap" in game.thought.text and "toolbox" in game.thought.text)
	game.inventory.pockets[0] = Item.new("spark_plug")
	game.inventory.pockets[1] = Item.new("electric_scrap")
	box().use(game)
	await wait(0.3)
	check("one piece of scrap and a spark plug are no help", box().broken and game.survivor.is_free())
	game.inventory.pockets[1].count = 2
	game.inventory.pockets[2] = Item.new("toolbox")
	box().use(game)
	check("with two it is repaired, and there is light", await _is_mended() and box().plug and game.level.power)
	check("the scrap is gone, the tools and the plug are not", not game.inventory.has("electric_scrap") and game.inventory.pockets[2].sips == 3 and game.inventory.has("spark_plug"))
	await wait(0.4)
	await picture("switch_on")
	box().use(game)
	check("now it is a switch: off", not box().plug and not box().broken and not game.level.power)
	await wait(0.4)
	box().use(game)
	check("and on", box().plug and game.level.power)
	for left: int in [2, 1, 0]:
		box().knock_out(game)
		check("struck, it is broken again", box().broken and not game.level.power)
		game.survivor.let_go()
		await until_free()
		box().use(game)
		var good := await _is_mended()
		check("one use of the toolbox repairs it, %d left" % left, good and (game.inventory.pockets[2].sips == left if left else not game.inventory.has("toolbox")))
	check("nothing lies on the floor", lies_there().is_empty())
	game.building.live[25] = true


func until_free() -> void:
	for i in 40:
		if game.survivor.is_free():
			return
		await wait(0.1)


## Something locked: tools open it without a key, once for each use.
func _at_a_door() -> void:
	empty()
	var bar := Shutter.new()
	bar.position = Vector2(box().position.x + 200.0, 292.0)
	game.level.add_child(bar)
	game.inventory.pockets[0] = Item.new("field_kit")
	await wait(0.2)
	print("      shutter: %s / %s" % [bar.prompt(), bar.second_prompt()])
	bar.free()
	check("a locked door is locked", game.is_locked("apt_2506") or game.is_locked("apt_2504"))
	Toolbox.open_door(game, "apt_2504")
	check("a door that was forced is open for everybody", game.building.doors.get(Building.place("apt_2504"), 0) == 0 and not game.is_locked("apt_2504"))


func _saved() -> void:
	empty()
	game.inventory.pockets[0] = Item.new("makeshift_plug")
	game.inventory.pockets[0].lasts = 30.0
	game.inventory.pockets[1] = Item.new("toolbox:2")
	box().repair(game)
	check("saved", SaveGame.write(game))
	remove_child(game)
	game.free()
	SaveGame.pending = SaveGame.read()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	await wait(0.5)
	game.clock.running = false
	check("a saved game keeps the switch, the age of a plug and what is left in the tools", not box().broken and box().plug and is_equal_approx(game.inventory.pockets[0].lasts, 30.0) and game.inventory.pockets[1].sips == 2)


func _struck() -> void:
	var m := game.mimic
	m.place = Building.place(HALL)
	m.x = box().position.x - 200.0
	m.state = Mimic.State.UNPLUG
	m._blows = 0
	for i in 400:
		m._time += 0.05
		m._unplug(0.05)
		if not box().plug:
			break
	check("the monster at the switch breaks it", not box().plug and box().broken and lies_there().is_empty())


func _in_a_generator() -> void:
	game._show(Building.place("machine_room"))
	await wait(0.3)
	empty()
	var engine := game.level.get_node("Generator") as Generator
	engine.has_plug = false
	game.inventory.pockets[0] = Item.new("makeshift_plug")
	engine.use(game)
	check("it fits a generator (%s)" % engine.seen_as(), engine.has_plug and engine.plug_id == "makeshift_plug" and game.inventory.spark_plug() == null)
	var before := engine.plug_hours
	pass_days(1.0)
	check("switched off it keeps", engine.plug_hours == before)
	engine._run(true)
	pass_days(2.0)
	check("two days of use wear it", engine.running and is_equal_approx(engine.plug_hours, before - 48.0))
	pass_days(1.5)
	check("then it burns out, the generator stops and nothing is left of it", not engine.running and not engine.has_plug and not game.building.live[24] and lies_there().is_empty())
	engine.fit(Item.new("spark_plug"))
	engine._run(true)
	pass_days(6.0)
	check("a real one still works on the sixth day", engine.running and engine.has_plug)
	pass_days(2.0)
	check("and is burnt out after a week, but can be repaired", not engine.running and not engine.has_plug and lies_there().map(func(item: Item) -> String: return item.id) == [Plugs.BROKEN])
	engine.stop()
