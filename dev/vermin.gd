extends "res://dev/points.gd"
## Development only: webs, spiders, dust, flies and rats. After `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://vermin_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.saves = false
	await wait(0.5)
	await _looks()
	await _rats()
	await _flies()
	await _close_up()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func life() -> SmallLife:
	return game.level.get_node_or_null("SmallLife") as SmallLife


func _looks() -> void:
	for one: Array in [["storage_24", 420.0], ["machine_room", 300.0], ["hall_24_north", 700.0], ["apt_2408", 160.0], ["duct_24", 420.0], ["office_apartment", 160.0], ["stairs_24", 420.0]]:
		await go(one[0], one[1])
		for web in life().webs:
			web.wait = 0.0
		for i in life().rats.size():
			var rat := life().rats[i]
			rat.x = one[1] + 85.0 + i * 45.0
			rat.state = SmallLife.Rat.SITS
			rat.wait = 9.0
		await wait(1.2)
		await picture("life_" + one[0])
		if life().webs:
			await _web_in_light(one[0])
		check("%s: %d webs, %d rats, dust %.2f" % [one[0], life().webs.size(), life().rats.size(), life().dusty], life().webs.size() == SmallLife.of(one[0])[0])
	check("none on the roof", game.place_called(Building.place("roof")).get_node_or_null("SmallLife") == null)


## The first web, with the flashlight pointed at it from the side.
func _web_in_light(room: String) -> void:
	var web := life().webs[0]
	await go(room, clampf(web.at.x + (100.0 if web.side >= 0 else -100.0), game.level.walk_from + 4.0, game.level.walk_to - 4.0))
	web.wants = 22.0
	web.hangs = 22.0
	web.wait = 60.0
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.survivor.facing = signf(web.at.x - game.survivor.world_x)
	game.flashlight.on = true
	for i in 20:
		var on_screen: Vector2 = game.screen.to_screen(web.at + Vector2(0, 26))
		var e := InputEventMouseMotion.new()
		e.position = on_screen
		Input.parse_input_event(e)
		await wait(0.05)
	await picture("web_" + room)
	game.flashlight.on = false


func _rats() -> void:
	await go("storage_24", 200.0)
	game.flashlight.on = false
	var rat := life().rats[0]
	for other in life().rats.slice(1):
		other.wait = 999.0
	rat.hole = 700.0
	rat.x = 500.0
	rat.state = SmallLife.Rat.SITS
	rat.wait = 30.0
	await wait(0.5)
	check("a rat stays where it is while nobody comes near", rat.state == SmallLife.Rat.SITS)
	game.survivor.place(430.0)
	game.survivor.velocity = 0.0
	await wait(0.3)
	check("standing still 70 away does not scare it", rat.state == SmallLife.Rat.SITS)
	game.survivor.place(470.0)
	await wait(0.2)
	check("too near, it runs", rat.state == SmallLife.Rat.FLEES and rat.x > 500.0)
	await wait(1.6)
	check("into its hole (%.0f)" % rat.x, rat.state == SmallLife.Rat.HIDDEN and absf(rat.x - 700.0) < 2.0)
	rat.x = 640.0
	rat.state = SmallLife.Rat.SITS
	rat.wait = 30.0
	var m := game.mimic
	m.comes = false
	m.state = Mimic.State.ROAM
	m.place = game.level.scene_file_path
	m.x = 100.0
	await wait(0.2)
	check("they all run when it comes in", rat.state in [SmallLife.Rat.FLEES, SmallLife.Rat.HIDDEN])
	m.state = Mimic.State.AWAY


## A rat and flies at a body, and what a full room costs.
func _close_up() -> void:
	await go("apt_2408", 200.0)
	await wait(1.7)
	var home := life().flies[0].home
	await go("apt_2408", home.x - 75.0)
	game.survivor.facing = 1.0
	for i in 2:
		life().rats[i].x = home.x + 24.0 + i * 34.0
		life().rats[i].state = SmallLife.Rat.SITS
		life().rats[i].wait = 9.0
		life().rats[i].facing = -1.0
	await wait(0.3)
	print("      rats: ", life().rats.map(func(r: SmallLife.Rodent) -> String: return "%s at %.0f" % [SmallLife.Rat.keys()[r.state], r.x]), " body ", home.x, " survivor ", game.survivor.world_x, " runs ", game.survivor.velocity, " light ", game.flashlight.on)
	await picture("life_body")
	await go("storage_24", 420.0)
	var from := Time.get_ticks_usec()
	for i in 200:
		life()._process(0.016)
	var thinks := (Time.get_ticks_usec() - from) / 200.0
	check("the rat has a sound", game.sounds.has_sound("sneak"))
	check("a full room thinks for %.0f microseconds a frame" % thinks, thinks < 600.0)


func _flies() -> void:
	await go("hallway", 700.0)
	var had := life().flies.size()
	var body := game.carrion.leave(game.level.scene_file_path, 800.0, "")
	await wait(1.8)
	check("a fresh one has none yet", life().flies.size() == had)
	body.bleeds = false
	await wait(1.8)
	check("flies find a body (%d, then %d)" % [had, life().flies.size()], life().flies.size() == had + SmallLife.FLIES)
	check("and stay with it", life().flies.all(func(f: SmallLife.Fly) -> bool: return f.at.distance_to(f.home) < 90.0))
	body.body.covered = true
	await wait(1.8)
	check("not once it is covered", life().flies.size() == had)
