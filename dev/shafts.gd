extends "res://dev/points.gd"
## Development only: a short rope makes a shaft a way up, and a welded vent stays shut. After `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://shafts_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	Stats.levels.strength = 4 # see RopeStrength
	get_window().unfocusable = true
	await wait(0.4)
	game.inventory.hands = [null, null]
	await _rope()
	await _weld()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func one(called: String) -> Interactable:
	return game.level.get_node(called) as Interactable


func _rope() -> void:
	var b := game.building
	var low := Building.place("apt_2408")
	var duct := Building.place("duct_25_south")
	b.known_vents["apt_2408"] = true
	b.vents_sealed["apt_2408"] = true # so that only the shaft is left between the two
	await go("apt_2408", 1110.0)
	var shaft := one("LookShaft") as Shaft
	check("without a rope one only looks", shaft.prompt() == "Look at the shaft")
	check("and the mimic cannot go up either", b.ways(low).any(func(way: Array) -> bool: return way[0] == duct) and b.route(low, 1110.0, duct, 560.0).size() > 0 == false or b.route(low, 1110.0, duct, 560.0)[0] != duct)
	game.inventory.pockets[0] = Item.new("short_rope")
	shaft.use(game)
	await wait(4.5)
	check("a short rope hangs there", shaft.has_rope() and not game.inventory.has("short_rope") and shaft.prompt() == "Climb the shaft")
	await picture("shaft_rope")
	check("now the mimic could climb it", b.route(low, 1110.0, duct, 560.0).size() > 0 and b.route(low, 1110.0, duct, 560.0)[0] == duct)
	shaft.use(game)
	await wait(7.0)
	check("up into the duct of the next floor (%s, %d)" % [game.level.place_name, game.survivor.world_x], game.level.scene_file_path == duct and absf(game.survivor.world_x - 560.0) < 80.0)
	await picture("shaft_top")
	var drop := one("Drop_apt_2408") as Vent
	check("from here: %s, %s" % [drop.prompt(), drop.second_prompt()], drop.prompt() == "Climb down the rope" and drop.second_prompt() == "Untie the rope")
	noises.clear()
	drop.use(game)
	await wait(1.5)
	check("down again quietly (%s, %s)" % [Building.short(game.level.scene_file_path), noises], game.level.scene_file_path == low and noises.all(func(n: float) -> bool: return n < 0.3))
	SaveGame.write(game)
	check("the rope is saved", SaveGame.read().building.shafts.has("apt_2408") if SaveGame.read().has("building") else str(SaveGame.read()).contains("shafts"))
	await go("duct_25_south", 560.0)
	drop = one("Drop_apt_2408") as Vent
	drop.second_use(game)
	check("untied, it is in the bag again", game.inventory.has("short_rope") and drop.prompt() == "Drop down the shaft" and drop.second_prompt() == "Tie a short rope to it")


func _weld() -> void:
	await go("storage_24", 500.0)
	var held := []
	for node in game.level.get_children():
		if node is Stash:
			held.append_array(node.items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id))
	check("the welder and its mask are in the storeroom", "welder" in held and "welding_mask" in held)
	await go("office_apartment", -87.0)
	var vent := one("Vent1") as Vent
	game.inventory.pockets[0] = null
	game.inventory.hands = [Item.new("welder"), null]
	check("needs a mask: %s" % Vent.weld_needs(game), Vent.weld_needs(game).contains("mask"))
	game.inventory.worn[game.inventory.worn.find(null)] = Item.new("welding_mask")
	check("and metal: %s" % Vent.weld_needs(game), Vent.weld_needs(game).contains("metal"))
	game.inventory.pockets[0] = Item.new("scrap_metal")
	var things: Array[Interactable] = [vent]
	var rows := game.actions.rows_for(null, things).map(func(row: Array) -> String: return row[0])
	check("it is offered: %s" % [rows], "Weld it shut" in rows)
	vent.weld(game)
	await wait(0.2)
	check("the work begins", Handwork.is_going_on())
	key(KEY_E, true)
	await wait(3.0)
	await picture("weld")
	for i in 40:
		if not Handwork.is_going_on():
			break
		await wait(0.5)
	key(KEY_E, false)
	await wait(0.5)
	check("sealed, the metal is used", game.building.vents_sealed.has("office_apartment") and not game.inventory.has("scrap_metal") and vent.prompt() == "Try the grille" and vent.second_prompt() == "")
	game.building.burst_vent("office_apartment")
	check("nothing breaks it", not vent.is_off())
	await picture("welded")
