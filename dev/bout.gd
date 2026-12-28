extends "res://dev/navy.gd"
## Development only: how the thing fights the soldiers: it smokes in light and bears less there, only hits make it flinch, it
## never leaves one who is still up, takes the dead home first, and runs for its nest when it has had enough. Give a folder
## for pictures, and the name of one part to run only that.


func _ready() -> void:
	SaveGame.file = "user://navy_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	seed(5)
	game.clock.running = false
	squad.set_process(false)
	game.flight.set_process(false)
	game.factions.set_process(false)
	mimic.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part in ["smoke", "light", "kill", "home", "cuts"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _put(room: String, x: float, state := Mimic.State.ROAM) -> void:
	mimic.settle()
	mimic.place = Building.place(room)
	mimic.x = x
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	mimic._beaten = false
	mimic._takes_home.clear()
	mimic.state = state


func live(seconds: float, done := Callable()) -> float:
	var past := 0.0
	while past < seconds and not (done and done.call()):
		mimic._live(0.05)
		past += 0.05
	return past


## A bright hall, and the thing in it.
func _smoke() -> void:
	at(3, 21.0)
	game.building.live[25] = true
	game.building.plugs[Building.place("hall_25_south")] = true
	game._show(Building.place("hall_25_south"))
	game._mind_power()
	game.survivor.world_x = 700.0
	await wait(0.3)
	_put("hall_25_south", 860.0)
	mimic.facing = -1.0
	var flinched := 0
	for i in 600:
		mimic._suffer(0.05)
		flinched += 1 if mimic.state == Mimic.State.HURT else 0
	check("lamps alone never make it flinch (light %.1f)" % mimic.light_on_it(), flinched == 0 and mimic.light_on_it() > 0.3)
	mimic.turned = 1.0
	mimic._play("idle")
	var hisses := 0
	for i in 5:
		for step in 20:
			await get_tree().process_frame
			mimic._show()
			if mimic._skin._hiss_in > 3.0 and mimic._skin._wisps.size() > 12:
				hisses += 1
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/hiss_%d.png" % [OS.get_cmdline_user_args()[0], i])
	check("its skin smokes (%d wisps) and it hisses" % mimic._skin._wisps.size(), mimic._skin._wisps.size() > 5 and hisses > 0)


func _light() -> void:
	at(3, 21.0)
	var bears := []
	for on: bool in [false, true]:
		game.building.live[25] = on
		game.building.plugs[Building.place("hall_25_south")] = on
		game._mind_power()
		_put("hall_25_south", 860.0)
		mimic.abilities.clear()
		mimic._mind_wounds(0.0)
		var most: float = mimic.bears_now().y
		var shots := 0
		while not mimic._beaten and shots < 90:
			mimic._be_wounded(1.0)
			shots += 1
		bears.append([shots, most])
	print("      dark %s, light %s" % bears)
	check("in light it has 30 percent less", absf(bears[1][1] / bears[0][1] - 0.7) < 0.01 and absf(float(bears[1][0]) / bears[0][0] - 0.7) < 0.06)


func _kill() -> void:
	await _go_below(24)
	var first := squad.men[0]
	var second := squad.men[1]
	second.place = first.place
	second.x = first.x + 260.0
	_put(Building.short(first.place), first.x + 30.0, Mimic.State.PURSUE)
	mimic._angry_at_men = 2.0
	var where := first.place
	for man: Soldier in [first, second]:
		mimic.senses.be_told(man.id_of(), man.place, man.x, 1.0)
	squad._lose(first)
	check("one is dead, and it turns on the other (%s)" % Mimic.State.keys()[mimic.state], mimic.state == Mimic.State.PURSUE and mimic._angry_at_men > 10.0)
	var near := mimic.x
	mimic._charge_rests = 20.0
	live(3.0, func() -> bool: return absf(mimic.x - second.x) < absf(near - second.x) - 10.0) # it may scream first
	check("towards him", absf(mimic.x - second.x) < absf(near - second.x) or mimic.state == Mimic.State.CHARGE)
	squad._lose(second)
	var took := live(40.0, func() -> bool: return mimic.state == Mimic.State.DRAG)
	check("both dead: it takes hold of one of them (after %.1f s, %s)" % [took, Mimic.State.keys()[mimic.state]], mimic.state == Mimic.State.DRAG)
	print("      from %s, takes home %s" % [Building.short(where), mimic._takes_home])
	var both := live(900.0, func() -> bool: return game.carrion.all().filter(func(one: Carrion.Remains) -> bool: return one.place == mimic.nest and one.id.contains("fallen")).size() == 2)
	check("and both end up in its nest (%d s)" % both, both < 900.0)


func _home() -> void:
	at(3, 21.0)
	_put("hall_25_south", 700.0, Mimic.State.PURSUE)
	game.building.live[25] = false
	var shots := 0
	while not mimic._beaten and shots < 90:
		mimic.be_shot(400.0)
		shots += 1
	check("after %d shots of %d it runs" % [shots, mimic.bears_now().y], mimic.state == Mimic.State.FLEE)
	var took := live(300.0, func() -> bool: return mimic.state == Mimic.State.SLEEP)
	check("and is in its nest %d s later" % took, took < 100.0 and mimic.place == mimic.nest)


## Their light goes before they do.
func _cuts() -> void:
	await _go_below(24)
	game.clock.hour = 21.0
	game._show(Building.place(Building.GENERATORS[26][0]))
	var engine := squad._generator()
	engine.start_for(game, Building.place(Building.GENERATORS[26][0]))
	for man in squad.men:
		man.place = Building.place("hall_26_north")
	_put("hall_25_west", 700.0)
	game.building.chained = false
	mimic.attack_men(true)
	check("it knows what gives them light (%s)" % [mimic._cuts], mimic._cuts and mimic._cuts[0] == "generator")
	var took := live(120.0, func() -> bool: return not engine.running)
	check("the generator stops first (%d s, %s)" % [took, Building.short(mimic.place)], not engine.running)
	live(1.0)
	check("then it goes for them (%s)" % Mimic.State.keys()[mimic.state], mimic.state in [Mimic.State.PURSUE, Mimic.State.CHARGE] and mimic._cuts[0] == "done")
