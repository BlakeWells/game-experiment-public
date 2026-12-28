extends "res://dev/flats.gd"
## Development only: the explosion that ends the water, asleep and awake, what is left in the pipes, that the power stays, and
## washing.
## Give a folder for pictures.


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.4)


func _ready() -> void:
	SaveGame.file = "user://blackout_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _night()
	await _pipes()
	await _generators()
	await _wash()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _night() -> void:
	var dark := game.blackout
	var day := int(dark.at / 24.0)
	var hour := fposmod(dark.at, 24.0)
	check("it comes in the night, between the fifth and tenth day (day %d, %.1f)" % [day, hour], day >= 5 and day <= 10 and hour >= 1.5 and hour <= 5.0)
	dark.at = 4 * 24.0 + 2.5
	game.clock.day = 3
	game.clock.hour = 23.0
	await go("office_apartment", 1290.0)
	check("power and water until then", game.level.power and game.has_water())
	for blind in game.level.get_children():
		if blind is WindowLight:
			blind.open = 1.0
	game.sleep(8.0)
	check("it wakes whoever sleeps", await until(func() -> bool: return dark.happened, 6.0) and game.clock.day == 4 and absf(game.clock.hour - 2.5) < 0.1)
	var most := 0.0
	var turns := 0
	var last := 0.0
	var rises := true
	var end := Time.get_ticks_msec() + 5200
	var shot := false
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		var light := game.story.near_light
		most = maxf(most, light)
		if absf(light - last) > 0.001 and (light > last) != rises:
			rises = not rises
			turns += 1
		last = light
		if light > 1.2 and game.fade.color.a < 0.2 and not shot:
			shot = true
			await picture("dark_blast")
	check("its light comes in once and fades, without flicker (%.2f, %d turns)" % [most, turns], most > 1.0 and turns <= 1)
	check("then no pressure, but the power stays (%s)" % game.thought.text, game.level.power and not game.has_water() and game.building.live[25] and "water" in game.thought.text.to_lower())
	check("the radio speaks of it", "water main" in dark.on_air())
	await wait(1.0)
	await picture("dark_after")


## Every home has a few brown half-litres left.
func _pipes() -> void:
	var here := game.level.scene_file_path
	var dark := game.blackout
	var tap: Faucet = game.level.get_children().filter(func(node: Node) -> bool: return node is Faucet)[0]
	check("something is left in the pipes", dark.left_in(here) == Blackout.HOLDS)
	game.survivor.place(tap.position.x)
	for i in 2:
		game.inventory.pockets[i] = Item.new("bottle")
	tap.second_use(game)
	await wait(0.5)
	await picture("brown")
	check("two bottles out of it (%s)" % game.thought.text, game.inventory.count("water") == 2 and dark.left_in(here) == Blackout.HOLDS - 2 and "Brown" in game.thought.text)
	await until(func() -> bool: return game.survivor.is_free(), 6.0)
	dark.draws(here, Blackout.HOLDS - 3)
	for i in 2:
		game.inventory.pockets[i] = Item.new("bottle")
	await tap.second_use(game)
	check("no more than there is (%s)" % game.thought.text, game.inventory.count("water") == 1 and game.inventory.count("bottle") == 1 and dark.left_in(here) == 0)
	await tap.second_use(game)
	check("then nothing comes (%s)" % game.thought.text, game.inventory.count("bottle") == 1 and "Nothing" in game.thought.text)
	check("the neighbours have theirs", dark.left_in(Building.place("apt_2403")) == Blackout.HOLDS)
	for i in 2:
		game.inventory.pockets[i] = null


func _generators() -> void:
	for one: Array in [["machine_room", [24]], ["machine_26", [26]]]:
		await go(one[0], 560.0)
		var generator := game.level.get_node_or_null("Generator") as Generator
		check("a generator in %s" % one[0], generator != null and generator.prompt() != "")
		if generator == null:
			continue
		generator._game = game
		generator.has_plug = true
		generator._run(true)
		check("feeds %s, and brings no water" % [one[1]], one[1].all(func(number: int) -> bool: return game.building.live[number]) and not game.has_water())
		if one[0] == "machine_26":
			await wait(0.5)
			await picture("dark_generator")
			check("the others stay as they are", game.building.live[24] and game.building.live[25] and not game.building.live[21])
		generator._run(false)
		check("until it stops", one[1].all(func(number: int) -> bool: return not game.building.live[number]) and not game.has_water())
		if one[0] == "machine_room":
			generator._run(true)
	for one: Array in [["machine_room", "Stash2"], ["apt_2601", "Stash2"]]:
		check("a spark plug in %s" % one[0], "spark_plug" in (game.place_called(Building.place(one[0])).get_node(one[1]) as Stash).holds)
	var kept := game.blackout.to_save()
	check("it is saved", kept.happened and kept.drawn.values() == [Blackout.HOLDS])


func _wash() -> void:
	await go("hall_25_south", 700.0)
	var traces := game.traces
	traces.grime = 0.9
	game.needs.levels.sanity = 1.0
	game.needs.levels.rest = 1.0
	game.needs.levels.food = 1.0
	var said := Mirror.words(game)
	check("the mirror tells: %s" % said, "smell" in said)
	check("so do hands and sleeves: %s" % Mirror.felt(game), "smell" in Mirror.felt(game))
	game.inventory.pockets[0] = Item.new("water")
	var rows := game.bag_screen._choices([game.inventory.pockets, 0, "pockets"]).map(func(row: Array) -> String: return row[0])
	check("a bottle in the bag offers it", "Wash with it" in rows)
	await game.actions.rinse()
	check("a bottle of water helps (%.2f)" % traces.grime, traces.grime < 0.5 and traces.is_washed() and not game.inventory.has("water") and game.inventory.has("bottle"))
	traces.washed(6.0)
	check("a shower takes all of it: %s" % Mirror.words(game), traces.grime == 0.0)
	game.clock.day += 2
	await wait(0.2)
	check("two days later it shows again (%.2f)" % traces.grime, traces.grime > 0.3)
