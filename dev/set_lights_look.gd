extends "res://dev/gadgets.gd"
## Development only: battery lights out of the bag with the mouse, and how they look in a dark hall. After `--`: the folder for
## pictures. Run it with --fixed-fps 60.

const HALL := "hall_25_south"


func _ready() -> void:
	SaveGame.file = "user://set_lights_look_%d.save" % OS.get_process_id()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	seed(5)
	await wait(0.4)
	RenderingServer.render_loop_enabled = false
	game.mimic.set_process(false)
	await _look()
	print("WRONG in total: ", bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


## Out of the bag with "Place it", and a click there.
func put_out(id: String, x: float, aim: Vector2) -> Array:
	var item := Item.new(id + ":1")
	game.inventory.hands.fill(null)
	game.inventory.hands[0] = item
	await stand(x)
	var way: Array = game.bag_screen._choices([game.inventory.hands, 0, Inventory.HANDS]).filter(func(one: Array) -> bool: return one[0] == "Place it")
	check("%s can be placed" % id, way.size() == 1)
	way[0][1].call()
	game.set_process(false) # it would take the aim from the mouse
	game.aim = aim
	await wait(0.15)
	if game.hauling.placing._trouble:
		print("      ", game.hauling.placing._trouble)
	if id == "led_strip_blue":
		await picture("placing")
	var before := game.set_lights.all().size()
	game.hauling.placing.press(MOUSE_BUTTON_LEFT)
	game.set_process(true)
	await until(func() -> bool: return game.set_lights.all().size() > before, 9.0)
	await until(is_ready)
	check("%s stands there and is lit" % id, game.set_lights.all().size() == before + 1 and SetLights.is_lit(game.set_lights.all()[-1][1][4]) and not item in game.inventory.hands)
	return game.set_lights.all()[-1][1]


func light_of(row: Array) -> SetLight:
	for node in game.level.get_children():
		if node is SetLight and is_same(node.kept, row) and not node.is_queued_for_deletion():
			return node
	return null


## A free piece of wall as wide as that.
func wall_from(x: float, wide := 40) -> float:
	while not range(-wide, wide + 1, 8).all(func(off: int) -> bool: return Gadgets.trouble_on_wall(game.level, Vector2(x + off, 200)) == ""):
		x += 8.0
	return x


func hall(id: String, x: float) -> void:
	for found: Array in game.set_lights.all():
		game.set_lights.remove(found[0], found[1])
	game.building.live[int(id.get_slice("_", 1))] = false
	game.resume(Building.place(id), x)
	game.level.set_power(false)
	game.clock.hour = 1.0
	await wait(1.0)


func _look() -> void:
	game.inventory.pockets.fill(null)
	game.survivor.facing = 1.0
	await hall(HALL, 700.0)
	await picture("0_dark")
	var free := wall_from(660.0, 48)
	var strip := await put_out("led_strip_blue", free - 60.0, Vector2(free, 176.0))
	check("the strip is on the wall", absf(strip[2] + 3.0 - 176.0) < 3.0)
	await wait(1.0)
	await picture("1_strip")
	var thing := light_of(strip)
	check("it can be switched and taken: %s, %s, %s" % [thing.seen_as(), thing.prompt(), thing.second_prompt()], thing.prompt() == "Switch it off" and thing.second_prompt() == "Take it down")
	thing.use(game)
	await wait(0.2)
	check("off it is dark", not SetLights.is_lit(strip[4]) and thing._lit.modulate.a == 0.0 and thing.prompt() == "Switch it on")
	thing.use(game)
	game.inventory.hands.fill(null)
	thing.second_use(game)
	check("it comes back into the bag", game.set_lights.all().is_empty() and game.inventory.has("led_strip_blue"))
	for one: Array in [["puck_light", 190.0], ["led_strip_pink", 172.0], ["lantern", 292.0], ["work_light", 292.0], ["warning_lamp", 292.0]]:
		await hall(HALL, 700.0)
		var x := wall_from(690.0, 40)
		var row := await put_out(one[0], x - 74.0, Vector2(x, one[1]))
		if one[0] == "warning_lamp":
			await wait(1.0)
			await picture("2_warning_waits")
			game.set_lights.passes([game.level.scene_file_path, row], game.mimic)
			for i in 6:
				await wait(0.23)
				await picture("2_warning_%d" % i)
		else:
			await wait(1.0)
			await picture("2_" + one[0])
	await hall(HALL, 700.0)
	var at := 430.0
	for one: Array in [["led_strip_green", 176.0], ["lantern", 292.0], ["led_strip_pink", 176.0], ["puck_light", 190.0]]:
		at = wall_from(at + 90.0, 40)
		await put_out(one[0], at - 50.0, Vector2(at, one[1]))
	await stand(700.0)
	await wait(1.0)
	await picture("3_all")
