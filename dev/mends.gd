extends "res://dev/points.gd"
## Development only: broken doors can be repaired, and where scrap metal comes from. And how warm rooms are.


func _ready() -> void:
	SaveGame.file = "user://mends_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.4)
	await _doors()
	await _grille()
	await _warmth()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _rows(thing: Interactable) -> Array:
	var things: Array[Interactable] = [thing]
	return game.actions.rows_for(null, things).map(func(one: Array) -> String: return "%s (%s)" % [one[0], one[1]])


func until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 20.0):
		if done.call():
			return true
		await wait(0.05)
	return done.call()


func _doors() -> void:
	await go("hallway", 1098.0)
	var door := game.level.get_children().filter(func(n: Node) -> bool: return n is RoomDoor and n.leads_to == Building.place("apt_2504"))[0] as RoomDoor
	RoomDoor.give_in(game, "apt_2504")
	check("a broken front door can be repaired, and says what for: %s" % [_rows(door)], _rows(door).any(func(line: String) -> bool: return line.begins_with("Repair the door (needs a board and metal scrap and a screwdriver")))
	game.inventory.hands = [Item.new("slat"), Item.new("scrap_metal")]
	game.inventory.pockets[0] = Item.new("screwdriver")
	await game.actions.mend(door)
	check("then it holds again (%d blows)" % game.building.doors[door.leads_to], game.building.doors[door.leads_to] > 0 and not game.inventory.has("slat") and not game.inventory.has("scrap_metal") and game.inventory.has("screwdriver"))
	check("and no longer needs it", not _rows(door).any(func(line: String) -> bool: return line.begins_with("Repair")))
	game.inventory.pockets[1] = Item.new("keycard:apt_2504")
	check("it can be locked with its card (%s)" % door.second_prompt(), door.second_prompt() == "Lock the door")
	await go("apt_2504", 360.0)
	var inner := game.level.get_children().filter(func(n: Node) -> bool: return n is SideDoor and not n is Blockade)[0] as SideDoor
	inner.break_open()
	check("so can an inner one", inner.prompt() == "Repair the door")
	game.inventory.hands = [Item.new("slat"), Item.new("scrap_metal")]
	inner.use(game)
	check("mended", await until(func() -> bool: return not inner.broken, 9.0) and inner.prompt() == "Close")


func _grille() -> void:
	await until(func() -> bool: return game.survivor.is_free(), 3.0)
	var vent := game.level.get_children().filter(func(n: Node) -> bool: return n is Vent)[0] as Vent
	game.survivor.place(vent.global_position.x)
	game.building.vents_open["apt_2504"] = true
	game.inventory.hands = [null, null]
	check("a grille that is off gives metal: %s" % [_rows(vent)], _rows(vent).any(func(line: String) -> bool: return line.begins_with("Take the grille apart")))
	await game.actions._scrap_grille(vent)
	check("one piece, once", game.inventory.count("scrap_metal") == 1 and not _rows(vent).any(func(line: String) -> bool: return line.begins_with("Take the grille")))
	game.inventory.hands = [Item.new("can"), null]
	var had := game.inventory.count("scrap_metal")
	var bag := game.bag_screen
	bag.open(null)
	var page := CraftPage.new(bag)
	for i in Item.CRAFTS.size():
		if Item.CRAFTS[i][0] == "scrap_metal" and page.can_make(i):
			page.make(i)
			break
	check("an empty can makes one as well (%d, then %d)" % [had, game.inventory.count("scrap_metal")], game.inventory.count("scrap_metal") == had + 1 and not game.inventory.has("can"))
	bag.close()


func _warmth() -> void:
	await go("office_apartment", 1500.0)
	await wait(1.2)
	var climate := game.climate
	print("      home %.1f, 2408 %.1f, stairs %.1f, roof %.1f" % [climate.at(game, Mimic.APARTMENT), climate.at(game, Building.place("apt_2408")), climate.at(game, Building.place("stairs_25")), climate.at(game, Building.place("roof"))])
	check("a guess in round numbers: %s" % climate.words(game), climate.words(game).ends_with("0 F") and "maybe" in climate.words(game))
	var before := climate.at(game, Mimic.APARTMENT)
	var heater := _put("heater", 1600.0)
	check("a heater is put down where it was carried", heater != null)
	check("it needs an outlet near", Electric.state_of(game.level, heater.sprite) == 0 or Outlet.near(game.level, 1600.0) != null)
	if Outlet.near(game.level, 1600.0) == null:
		var outlet := Outlet.new()
		game.level.add_child(outlet)
		outlet.position = Vector2(1560, 276)
	heater.use(game)
	check("plugged in and on (%s)" % heater.second_prompt(), heater.on and heater.second_prompt() == "Pull the plug")
	game.clock.advance(1.5)
	await wait(2.4)
	game.clock.advance(1.5)
	await wait(2.4)
	var after := climate.at(game, Mimic.APARTMENT)
	check("hours later it is warm (%.1f, then %.1f)" % [before, after], after > before + 6.0)
	await picture("heater")
	heater.second_use(game)
	check("without the plug it stands still", not heater.on)


func _put(id: String, x: float) -> Electric:
	game.hauling.leave(id, Vector2(x, Hauling.FOOT - (load("res://art/%s.png" % id) as Texture2D).get_height()))
	for node in game.level.get_children():
		if node is Electric and node.id == id and node.sprite.has_meta("stands"):
			return node
	return null
