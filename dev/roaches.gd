extends "res://dev/points.gd"
## Development only: cockroaches come out in the dark, run from light and from steps, are crushed, and cost little. Webs can be torn
## down and stay away, also in a saved game. The pouf gives way. After `--`: a folder for pictures, and "film" for only a film of how they scatter.


func _ready() -> void:
	SaveGame.file = "user://roaches_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.saves = false
	await wait(0.5)
	if "film" in OS.get_cmdline_user_args():
		await _film()
		get_tree().quit()
		return
	await _come_and_go()
	await _crushed()
	await _webs()
	await _pouf()
	await _costs()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func them() -> Roaches:
	return game.level.get_node_or_null("Roaches") as Roaches


func out() -> int:
	return them().roaches.filter(func(one: Roaches.Roach) -> bool: return one.does != Roaches.Does.HIDES).size()


func lamps(on: bool) -> void:
	for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
		light.switched_on = on and light.kind == PixelLight.Kind.LAMP
		light.powered = on
	Brightness.stir()


func _come_and_go() -> void:
	await go("office_apartment", 600.0)
	check("none in the first home", them() == null)
	await go("apt_2408", 1300.0)
	game.flashlight.on = false
	lamps(false)
	await wait(7.0)
	check("in the dark they come out: %d of %d" % [out(), them().roaches.size()], out() >= 4)
	await picture("roaches_dark")
	var before := out()
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.flashlight.on = true
	await wait(0.4)
	await picture("roaches_caught")
	await wait(1.4)
	var in_light := them().roaches.filter(func(one: Roaches.Roach) -> bool: return one.does in [Roaches.Does.WAITS, Roaches.Does.DARTS] and them()._is_lit(one.at.x)).size()
	check("the flashlight drives them away: %d out before, %d stay in it" % [before, in_light], in_light <= 1)
	game.flashlight.on = false
	await wait(6.0)
	lamps(true)
	await wait(2.6)
	var left := them().roaches.filter(func(one: Roaches.Roach) -> bool: return one.does != Roaches.Does.HIDES and them()._is_lit(one.at.x)).size()
	check("they are silent", ["skitter", "scurry", "flies"].all(func(what: String) -> bool: return not game.sounds._loops.has(what)) and not game.sounds.has_sound("skitter") and not game.sounds.has_sound("scurry") and not game.sounds.has_sound("flies"))
	check("and so does the lamp: %d still out in it" % left, left <= 1)
	lamps(false)


func _crushed() -> void:
	var roach := them().roaches[0]
	var x := game.survivor.world_x
	roach.does = Roaches.Does.WAITS
	roach.wait = 9.0
	roach.at = Vector2(x + 1.0, them()._back() + 16.0)
	them()._people.clear()
	game.survivor.velocity = 60.0
	var heard := [0]
	var counts := func(_at: Vector2, _loud: float) -> void: heard[0] += 1
	game.noise.connect(counts)
	them()._stamp(1.0)
	game.noise.disconnect(counts)
	check("nobody else hears it", heard[0] == 0)
	check("a shoe crushes one", them().spots.size() == 1 and roach.does == Roaches.Does.HIDES)
	game.survivor.velocity = 0.0
	var kept := them().to_save()
	var other := Roaches.new()
	other.from_save(JSON.parse_string(JSON.stringify(kept)))
	check("the spot is kept", other.spots == them().spots)
	other.free()


func _webs() -> void:
	await go("storage_24", 200.0)
	var web := game.level.get_node("Cobweb1") as Cobweb
	await go("storage_24", clampf(web.position.x, game.level.walk_from + 4.0, game.level.walk_to - 4.0))
	check("a web can be torn down", web.prompt() == "Tear it down" and web.by_mouse_only)
	await picture("web_there")
	web.use(game)
	await wait(2.35)
	await picture("web_falls")
	await wait(1.6)
	check("then it is gone", web.web.torn >= Cobweb.FALLS and not web.is_in_group("interactables"))
	await picture("web_gone")
	var kept := web.to_save()
	web.web.torn = 0.0
	web.from_save(kept)
	check("and stays away in a saved game", web.web.torn >= Cobweb.FALLS and web.owner == game.level)


func _pouf() -> void:
	await go("flat_hacker", 330.0)
	var pouf := game.level.get_node("ModernPouf1") as Sprite2D
	var y := pouf.position.y
	game.actions._sink(pouf)
	await wait(0.6)
	check("the pouf gives way", pouf.scale.y < 0.75 and pouf.position.y > y + 5.0)
	await wait(2.6)
	check("and comes back up", is_equal_approx(pouf.scale.y, 1.0) and is_equal_approx(pouf.position.y, y))


func _costs() -> void:
	await go("apt_2408", 1300.0)
	lamps(false)
	await wait(3.0)
	var from := Time.get_ticks_usec()
	for i in 200:
		them()._process(0.016)
	var each := (Time.get_ticks_usec() - from) / 200.0
	check("a full room of them thinks for %.0f microseconds a frame" % each, each < 250.0)


## Dark, then the flashlight falls on the floor around a body: they stand still for a moment and scatter.
func _film() -> void:
	await go("apt_2408", 1030.0)
	lamps(false)
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.thought.self_modulate.a = 0.0
	game.survivor.facing = 1.0
	await wait(1.4)
	var i := 0
	for roach in them().roaches:
		roach.does = Roaches.Does.WAITS
		roach.wait = randf_range(0.2, 1.6)
		roach.at = Vector2(1085.0 + i * 5.5, them()._back() + fmod(i * 7.3, 22.0))
		roach.facing = 1.0 if i % 2 else -1.0
		i += 1
	for frame in 44:
		var e := InputEventMouseMotion.new()
		e.position = game.screen.to_screen(Vector2(1165.0, 304.0))
		Input.parse_input_event(e)
		game.flashlight.on = frame > 8
		await wait(0.066)
		get_viewport().get_texture().get_image().save_jpg("%s/film_%02d.jpg" % [OS.get_cmdline_user_args()[0], frame], 0.92)
