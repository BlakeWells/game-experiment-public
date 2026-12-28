extends Node
## Development only: nothing burns without power but what has a battery, Shift always runs, and Esc offers the way out.
## Give a folder for pictures.
var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func picture(name: String) -> void:
	if OS.get_cmdline_user_args():
		await wait(1.3)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], name])


func _ready() -> void:
	SaveGame.file = "user://dark_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	game.saves = true
	await wait(0.8)
	await _legs()
	await _menu()
	await _lights()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().paused = false
	get_tree().quit()


func _gap() -> PixelLight:
	return game.level.get_node("DoorGap")


func _lights() -> void:
	game.mimic.state = Mimic.State.AWAY
	game._show(Mimic.HALLWAY)
	check("light comes from under the own door", _gap().current_energy() > 0.0)
	game._on_plug(false, Mimic.HALLWAY)
	check("not without power", _gap().current_energy() == 0.0)
	game._on_plug(true, Mimic.HALLWAY)
	check("and again with it", _gap().current_energy() > 0.0)
	for lamp in game.place_called(Mimic.APARTMENT).get_children():
		if lamp is PixelLight and lamp.kind == PixelLight.Kind.LAMP:
			lamp.switched_on = false
	game._mind_door_gaps()
	check("not with the lamps off inside", _gap().current_energy() == 0.0)
	for lamp in game.place_called(Mimic.APARTMENT).get_children():
		if lamp is PixelLight and lamp.kind == PixelLight.Kind.LAMP:
			lamp.switched_on = true
	for floor_number: int in game.building.live:
		game.building.live[floor_number] = false
	game._enter(Game.BALCONY, "WayIn")
	check("no glow on the balcony without power", (game.level.get_node("FromInside") as PixelLight).current_energy() == 0.0)
	await picture("dark_balcony")
	var kinds := {}
	for short: String in Building.ROOMS.keys() + Building.HALLS[24] + Building.HALLS[25]:
		game._show(Building.place(short))
		await get_tree().process_frame
		for light in get_tree().get_nodes_in_group("pixel_lights"):
			if game.level.is_ancestor_of(light) and light.current_energy() > 0.0:
				kinds.get_or_add(str(light.name).rstrip("0123456789") if not str(light.name).begins_with("@") else "in " + str(light.get_parent().name), []).append(short)
	print("LIT without power: ", kinds)
	for spot: Array in [["hallway", 700.0], ["hallway", 1000.0], ["hall_25_west", 900.0]]:
		game._show(Building.place(spot[0]))
		game.survivor.place(spot[1])
		await picture("dark_%s_%d" % spot)
	for floor_number: int in game.building.live:
		game.building.live[floor_number] = true


func _legs() -> void:
	game.mimic.state = Mimic.State.AWAY
	game._show(Mimic.HALLWAY)
	for leg: String in ["", "sprain", "fracture"]:
		game.body.injuries.clear()
		if leg:
			game.body.hurt("left_leg", leg)
		game.needs.levels.food = 0.15
		game.needs.vitals.fatigue = 1.0
		game.survivor.place(500.0)
		var s := game.survivor
		var fastest := 0.0
		var ran := false
		key(KEY_SHIFT, true)
		key(KEY_D, true)
		for i in 40:
			await wait(0.05)
			fastest = maxf(fastest, s.velocity)
			ran = ran or s.state == Survivor.State.RUN
		key(KEY_D, false)
		key(KEY_SHIFT, false)
		await wait(0.5)
		if leg == "fracture":
			check("nobody runs on a broken leg (%.0f), and says so" % fastest, not ran and "I can't run on this leg." in game.said)
		else:
			check("hungry and worn out%s, Shift still runs (%.0f)" % [", with a sprained leg" if leg else "", fastest], ran and fastest > 150.0)
	game.body.injuries.clear()


func _menu() -> void:
	game.save()
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	await wait(0.3)
	var menu := game.menu
	check("Esc offers saving and the way to the title", menu.visible and "save" in menu.rows() and "title" in menu.rows())
	await picture("menu_new")
	menu.close()
	get_tree().paused = false
	check("the game is saved", SaveGame.exists())
	SaveGame.set_aside()
	check("the old game is kept", FileAccess.file_exists(SaveGame.file + ".before"))
	DirAccess.remove_absolute(SaveGame.file + ".before")
