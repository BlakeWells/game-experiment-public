extends "res://dev/flats.gd"
## Development only: the broken elevator on floor 20, with and without lamps, and the button for 20 on the other floors. After
## `--`: the folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://broken_lift_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	get_window().unfocusable = true
	Careers.next = {chosen = "office", seed = 77}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	game.mimic.set_process(false)
	await wait(0.4)
	game.clock.running = false
	await go("hall_20_north", 300.0)
	await shot("dark")
	var lift := the_lift()
	var broken := lift.get_children().filter(func(node: Node) -> bool: return node is BrokenLift)[0] as BrokenLift
	broken.spit()
	await wait(0.12)
	await picture("sparks")
	check("one can only look at it (%s, %s)" % [lift.prompt(), lift.second_prompt()], lift.prompt() == "Look at the elevator" and lift.second_prompt() == "" and not lift.is_way_through())
	lift.use(game)
	await wait(8.0)
	check("it never opens and nothing comes", lift.amount == 0.0 and lift._coming < 0.0 and lift._stops().is_empty())
	var bursts := 0
	var was := 0.0
	var until_then := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < until_then:
		await get_tree().process_frame
		if broken._spitting > was:
			bursts += 1
		was = broken._spitting
	check("sparks now and then (%d in 20 s)" % bursts, bursts >= 2 and bursts <= 8)
	game.building.live[20] = true
	for hall: String in Building.HALLS[20]:
		game.building.plugs[Building.place(hall)] = true
	await go("hall_20_north", 300.0)
	await shot("lit")
	game.building.shaft_rope = true
	the_lift().use(game)
	check("the same words with the soldiers' rope in the shaft (%s)" % the_lift().prompt(), the_lift().prompt() == "Look at the elevator")
	game.building.shaft_rope = false
	game.building.live[21] = true
	for hall: String in Building.HALLS[21]:
		game.building.plugs[Building.place(hall)] = true
	await go("hall_21_north", 625.0)
	lift = the_lift()
	lift.arrive()
	await shot("buttons")
	check("the others work as before (%s, %s)" % [lift._stops(), lift.prompt()], lift._stops() == [26, 25, 24, 23, 22] and lift.prompt().begins_with("Ride to"))
	for i in lift._stops().size():
		lift.second_use(game)
	check("it says once that 20 is taped over", lift._said_no_20)
	print("DONE")
	get_tree().quit()


func the_lift() -> Lift:
	return game.level.get_children().filter(func(node: Node) -> bool: return node is Lift)[0] as Lift


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.6)


func shot(file: String) -> void:
	await wait(0.6)
	await picture(file)
