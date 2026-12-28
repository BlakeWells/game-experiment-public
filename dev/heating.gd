extends "res://dev/homely.gd"
## Development only: how warm it is, guessed and measured, and heaters and coolers that are carried home, plugged in
## and need power. With "balcony" after `--` only the way out onto the balcony.


func _ready() -> void:
	SaveGame.file = "user://heating_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.5)
	if "balcony" in OS.get_cmdline_user_args():
		await _out()
	else:
		await _guess()
		await _bring("storage_24", "heater", true)
		await _bring("apt_2601", "portable_ac", false)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _out() -> void:
	await go("office_apartment", 1055.0)
	print("door at ", game.balcony_door().position.x)
	await go("office_apartment", game.balcony_door().position.x)
	game.go_out(game.balcony_door())
	await until(func() -> bool: return game._looking and not game._travelling, 20.0)
	check("one gets out onto the balcony (%s)" % game.level.place_name, game._looking)
	await wait(1.0)
	game.go_in()
	await until(func() -> bool: return not game._travelling and game.survivor.is_free(), 12.0)
	check("and back in", game.level.scene_file_path == Game.APARTMENT)


func hours(n: float) -> void:
	for i in int(n * 4.0):
		game.clock.hour += 0.25
		game._mind_appliances(1.0)


func _guess() -> void:
	await go("office_apartment", 700.0)
	hours(3.0)
	var guess := game.climate.words(game)
	check("without a thermometer it is a guess: " + guess, "maybe" in guess)
	game.inventory.pockets[0] = Item.new("thermometer")
	var known := game.climate.words(game)
	check("with one it is known: " + known, not "maybe" in known and known.ends_with(" F"))
	game.inventory.pockets[0] = null


func _device(id: String) -> Electric:
	for node in game.level.get_children():
		if node is Electric and node.id == id and not node.is_queued_for_deletion():
			return node
	return null


func _bring(from: String, id: String, warms: bool) -> void:
	await go(from, 300.0)
	var there := _device(id)
	check("%s: one stands in %s" % [id, from], there != null)
	if there == null:
		return
	await go(from, there.position.x)
	game.inventory.hands = [null, null]
	for node in game.level.get_children():
		if node is Fitting and node.sprite == there.sprite:
			game.hauling.pick_up(node)
			break
	check("%s: it is carried" % id, game.hauling.carried == id)
	await go("office_apartment", 700.0)
	var outlet: Outlet = null
	for node in game.level.get_children():
		if node is Outlet and Outlet.near(game.level, node.position.x) != null:
			for off: float in [40.0, -40.0, 70.0, -70.0, 0.0]:
				await go("office_apartment", node.position.x + off)
				var at: Vector2 = game.hauling._spot()
				if at != Vector2.INF and Outlet.near(game.level, at.x + 16.0) != null:
					outlet = node
					break
		if outlet:
			break
	check("%s: there is room for it by an outlet at home" % id, outlet != null)
	game.hauling.put_down()
	await wait(0.3)
	var here := _device(id)
	check("%s: it stands there, plugged in" % id, here != null and Electric.state_of(game.level, here.sprite) == 1)
	if here == null:
		return
	var home := Building.place("office_apartment")
	game.building.live[25] = true
	game._mind_power()
	hours(4.0)
	var hour := game.clock.hour
	var before: float = game.climate.at(game, home)
	here.use(game)
	hours(3.0)
	game.clock.hour = hour # the same weather
	var after: float = game.climate.at(game, home)
	check("%s: the room goes from %d to %d F" % [id, Climate.fahrenheit(before), Climate.fahrenheit(after)], here.runs(game) and (after > before + 6.0 if warms else after < before - 5.0))
	var kept := SaveGame.collect(game)
	check("%s: a save knows it" % id, str(kept.hauling).contains(id) and str(kept).contains("degrees"))
	game.building.live[25] = false
	game._mind_power()
	check("%s: without power it stands still" % id, not here.runs(game))
	game.building.live[25] = true
	game._mind_power()
	here.second_use(game)
	check("%s: unplugged, too" % id, not here.runs(game) and here.second_prompt() == "Plug it in")
	var x := here.position.x
	here.position.x = -5000.0
	here.second_use(game)
	check("%s: out of reach of an outlet it cannot be plugged in" % id, Electric.state_of(game.level, here.sprite) == 0)
	here.position.x = x
