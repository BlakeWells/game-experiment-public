extends Node
## Development only: stairs that one walks on, the chain, the fire escape with its gate and windows, apartment 2606,
## and whether the mimic finds its way over all of it. Give a folder for pictures.
var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(done: Callable, seconds: float) -> bool:
	while seconds > 0.0 and not done.call():
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return done.call()


func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/climbs_%s.png" % [OS.get_cmdline_user_args()[0], file])


func here() -> String:
	return Building.short(game.level.scene_file_path)


## Keeps walking until the place has changed.
func walk(k: Key, to: String, seconds := 14.0) -> bool:
	press(k, true)
	var there := await until(func() -> bool: return here() == to, seconds)
	await wait(0.4)
	press(k, false)
	await wait(0.3)
	return there


func at(place: String, x: float) -> void:
	game._show(Building.place(place))
	game.survivor.place(x)
	await wait(0.2)


func use(called: String) -> void:
	var thing := game.level.get_node(called) as Interactable
	game.survivor.place(thing.position.x)
	await wait(0.2)
	thing.use(game)
	await until(func() -> bool: return not game._travelling, 4.0)
	await wait(0.2)


func _ready() -> void:
	seed(4)
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	game.clock.running = false
	game.mimic.leave()
	game.mimic.set_process(false)
	var s := game.survivor
	var flat := s.position.y

	await at("hall_25_west", 1188.0)
	await use("ToStairs")
	check("the hall leads to the stairs (%s, %d)" % [here(), s.world_x], here() == "stairs_25" and absf(s.world_x - 440.0) < 3.0 and s.position.y == flat)
	press(KEY_A, true)
	await wait(4.0)
	press(KEY_A, false)
	check("the chain stops one at the foot of the stairs up (%d)" % s.world_x, s.world_x > 250.0 and here() == "stairs_25")
	await picture("chain")
	press(KEY_D, true)
	await until(func() -> bool: return s.world_x > 730.0, 9.0)
	check("down the stairs one sinks (%d lower)" % (s.position.y - flat), s.position.y - flat > 50.0)
	await picture("down")
	check("and comes out one floor below", await until(func() -> bool: return here() == "stairs_24", 5.0))
	check("at the top of its stairs (%d higher)" % (flat - s.position.y), flat - s.position.y > 90.0)
	await wait(0.6)
	await picture("arrives")
	await until(func() -> bool: return s.world_x > 300.0, 6.0)
	press(KEY_D, false)
	check("down on the floor again", s.position.y == flat)
	check("and back up", await walk(KEY_A, "stairs_25"))
	var chain := game.level.get_node("ChainGate") as StairGate
	check("floor 26 cannot be reached by the stairs yet", game.building.route(Building.place("stairs_25"), 440.0, Building.place("stairs_26"), 440.0)[0] != Building.place("stairs_26"))
	s.place(290.0)
	chain.locked = false
	await wait(0.3)
	check("without the chain anything can go up", not game.building.chained and not game.building.route(Building.place("stairs_25"), 440.0, Building.place("stairs_26"), 440.0).is_empty())
	check("up to floor 26", await walk(KEY_A, "stairs_26"))
	press(KEY_A, true)
	await until(func() -> bool: return s.world_x < 140.0, 12.0)
	press(KEY_A, false)
	check("the flight to the roof is gone, the floor is flat there", s.position.y == flat)

	await at("apt_2406", 1100.0)
	await use("ClimbOut")
	check("out of the window in 2406 (%s)" % here(), here() == "escape_24")
	await picture("escape_24")
	check("up the fire escape", await walk(KEY_A, "escape_25"))
	await use("ClimbIn")
	check("into 2506 (%s)" % here(), here() == "apt_2506")
	await picture("window_2506")
	await use("ClimbOut")
	press(KEY_A, true)
	await wait(4.0)
	press(KEY_A, false)
	check("the gate is shut (%d)" % s.world_x, s.world_x > 250.0 and here() == "escape_25")
	await picture("gate")
	var gate := game.level.get_node("EscapeGate") as StairGate
	check("a lockpick does not help (%s)" % gate.prompt(), gate.prompt() == "Try the gate")
	game.inventory.pockets[0] = Item.new("escape_key")
	gate.use(game)
	await wait(0.4)
	check("the key with the red cap does (%s)" % game.thought.text, not gate.locked and not game.building.escape_shut)
	check("up to floor 26", await walk(KEY_A, "escape_26"))
	await use("ClimbIn")
	check("into 2606", here() == "apt_2606")
	await use("ToHallway")
	check("and out of its front door (%s, %d)" % [here(), s.world_x], here() == "hall_26_north" and absf(s.world_x - 1529.0) < 4.0)
	await picture("hall_26")
	var way := game.building.route(Building.place("apt_2406"), 300.0, Building.place("apt_2606"), 300.0)
	check("the mimic could climb there from its nest too (%s)" % [way], not way.is_empty())

	var m := game.mimic
	await at("stairs_24", 440.0)
	m.arrive()
	m.place = Building.place("stairs_24")
	m.x = 120.0
	m._show_self() if m.has_method("_show_self") else m._process(0.016)
	await wait(0.1)
	check("on the steps it stands higher too (%d, %d)" % [m.position.y, flat], m.position.y < flat - 60.0)
	m.leave()
	Stash.drop(game.level, Item.new("bottle"), 120.0)
	var heap := Stash.heap_at(game.level, 120.0)
	check("things lie on the steps (%d)" % heap.position.y, heap.position.y < Stash.FLOOR - 60.0)
	var kept := SaveGame.collect(game)
	check("a save knows both gates", kept.escape_shut == false and kept.chained == false)
	print("WRONG in total: ", bad)
	get_tree().quit()
