extends "res://dev/navy.gd"
## Development only: taking the uniform off a dead soldier, wearing it, and what it does. After `--`: a folder for pictures.

const HALL := "hall_26_north"


func _ready() -> void:
	SaveGame.file = "user://uniform_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic]:
		one.set_process(false)
	at(7, 12.0)
	away()
	await go(HALL, 900.0)
	game.building.live[26] = true
	(game.level.get_node("JunctionBox") as JunctionBox).set_on(true)
	var worn := game.inventory
	Careers.dress(worn)
	Stats.levels.strength = 5
	worn.in_bag()[0] = Item.new("beans")
	var x := 860.0
	for look: String in ["james", "conner", "pilot"]:
		var man := squad.pilot if look == "pilot" else squad.called(look)
		man.place = game.level.scene_file_path
		man.x = x
		var body := Fallen.leave(game, man)
		check(look + " lies there in uniform", body.has_outfit() and body.outfit.id == Fallen.OUTFITS[look])
		check("%s: %d%% of it is good" % [look, roundi(body.outfit.whole * 100.0)], body.outfit.whole > 0.8)
		check(look + ": it can be picked from the list", game.actions.rows_for(null, [body] as Array[Interactable]).any(func(row: Array) -> bool: return row[0] == "Take the uniform off"))
		x += 170.0
	await picture("uniform_before")
	# Off the first one, with somebody listening.
	var most := [0.0]
	var watching := func() -> void: most[0] = maxf(most[0], game.noise_meter.level)
	get_tree().process_frame.connect(watching)
	var body := game.carrion.called("fallen:james").body
	worn.hands.fill(null)
	var began := game.get_tree().get_frame()
	await body.undress(game)
	check("it takes a while (%d frames)" % (game.get_tree().get_frame() - began), game.get_tree().get_frame() - began > 100)
	get_tree().process_frame.disconnect(watching)
	check("it is loud enough to be heard (%.2f)" % most[0], most[0] >= 0.2)
	check("the body has none any more", body.stripped and not body.has_outfit() and body.outfit == null)
	check("the picture is that of somebody undressed", (game.carrion.called("fallen:james").picture as Sprite2D).texture.resource_path.ends_with("_bare.png"))
	check("it is in a hand", worn.hands.any(func(item: Item) -> bool: return item != null and item.id == "navy_olive"))
	var i := 0 if worn.hands[0] and worn.hands[0].id == "navy_olive" else 1
	check("not into a pocket or the bag", not worn.fits(worn.hands[i], worn.pockets, 0) and not worn.fits(worn.hands[i], worn.in_bag(), 0))
	await picture("uniform_taken")
	# Into it.
	game.bag_screen.open()
	await wait(0.2)
	await picture("uniform_bag_before")
	game.bag_screen._wear([worn.hands, i, Inventory.HANDS])
	check("not at once", worn.outfit() == null and game.bag_screen.is_busy())
	for k in 900:
		if not game.bag_screen.is_busy():
			break
		await get_tree().process_frame
	var kit := worn.outfit()
	check("it is on", kit != null and kit.id == "navy_olive")
	check("nothing else is worn", worn.worn.count(null) == worn.worn.size() - 1)
	check("every place is taken", Item.SLOTS.all(func(slot: String) -> bool: return slot == "clip" or worn.wearing(slot) == kit))
	check("what was in the bag moved over", worn.has("beans") and worn.in_bag().size() == Packing.places(Packing.shape_of("navy_grey")))
	check("nothing goes on top", not worn.fits(Item.new("police_vest"), worn.worn, 1) and not worn.fits(Item.new("gas_mask"), worn.worn, 7))
	for spot: Array in game.bag_screen.spots():
		check("a place on the screen", Rect2(Vector2.ZERO, game.bag_screen._size).encloses(spot[3])) if not Rect2(Vector2.ZERO, game.bag_screen._size).encloses(spot[3]) else null
	var last: int = worn.in_bag().size() - 1
	worn.in_bag()[last] = Item.new("water")
	await wait(0.3)
	await picture("uniform_bag")
	game.bag_screen.close()
	# The best there is.
	for id: String in Item.ALL:
		if id != "wallet" and not Item.new(id).is_outfit():
			var one: Dictionary = Item.ALL[id]
			var does: Dictionary = Item.WEARS.get(id, {})
			if one.get("armour", 1.0) < 0.2 or one.get("holds", 0) > 8 or one.get("air", [0.0, 0.0])[1] > 900.0 or does.get("steps", 1.0) < 0.6 or does.get("print", 1.0) < 0.3 or does.get("touch", 1.0) < 0.1 or does.get("warm", 0.0) > 15.0:
				check(id + " is better in something", false)
	check("masked for the soldiers", squad.is_masked())
	check("a warm room is no trouble in it (%.1f)" % worn.warmth(22.0), worn.warmth(22.0) <= Needs.RIGHT_CLOTHES + 0.1 and worn.warmth(0.0) > 15.0)
	var stopped := range(400).filter(func(_n: int) -> bool: return randf() > kit.lets_through()).size()
	check("claws stopped: %d of 400" % stopped, stopped > 240)
	var before := kit.whole
	game.needs.levels.health = 1.0
	for n in 4:
		game.be_shot(0.2)
		await wait(0.1)
	check("four bullets leave health %.2f and the uniform %d%%" % [game.needs.levels.health, roundi(kit.whole * 100.0)], game.needs.levels.health > 0.5 and kit.whole < before)
	game.body.injuries.clear()
	game.needs.levels.health = 1.0
	await wait(1.5)
	# All of it to look at.
	game.building.live[26] = false
	game._mind_power()
	game.flashlight.on = true
	for id: String in ["navy_olive", "navy_grey", "navy_flight"]:
		worn.worn[0] = Item.new(id)
		worn.clothes_changed.emit()
		game.survivor.world_x = 700.0
		await wait(0.6)
		check(id + ": the lamp is on", game.flashlight.on)
		await picture("uniform_dark_" + id)
	worn.worn[0] = kit
	kit.whole = 0.66
	# Kept.
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	worn.worn[0] = null
	body.stripped = false
	SaveGame.apply(game, kept)
	await wait(0.3)
	check("a save keeps it on, and how torn it is", worn.outfit() != null and is_equal_approx(worn.outfit().whole, 0.66) and worn.has("beans"))
	var again := game.carrion.called("fallen:james").body
	check("and who was undressed", again.stripped and not again.has_outfit())
	check("and who was not", game.carrion.called("fallen:conner").body.has_outfit())
	# Eaten.
	game.carrion.called("fallen:conner").body.left = 0.5
	check("what was eaten from cannot be worn", not game.carrion.called("fallen:conner").body.has_outfit())
	# The soldiers.
	squad.men.assign([squad.called("conner")])
	var man := squad.called("conner")
	man.needs.levels.health = 1.0
	man.does = Soldier.Does.STANDS
	man.place = game.level.scene_file_path
	man.x = game.survivor.world_x + 160.0
	man.facing = -1.0
	squad.task = Squad.Task.SEARCH
	squad.cleared = {name = "Marsh", room = "2504", day = 7}
	game.factions.all.military.standing = 0.5
	game.building.live[26] = true
	game._mind_power()
	await _meets()
	check("one from a closet costs an ID, not their respect", squad.knows_uniform and squad.cleared.is_empty() and game.factions.all.military.standing == 0.5)
	squad.knows_uniform = false
	squad.cleared = {name = "Marsh", room = "2504", day = 7}
	squad.fallen = [{look = "james"}]
	await _meets()
	check("up close they know whose it is", squad.knows_uniform and squad.cleared.is_empty())
	check("and think less of me (%.1f)" % game.factions.all.military.standing, game.factions.all.military.standing < 0.2)
	await wait(0.2)
	await picture("uniform_seen")
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _meets() -> void:
	for n in 200:
		squad.senses.run(0.05)
		squad._mind_uniform()
		if squad.knows_uniform:
			return
		await get_tree().process_frame
