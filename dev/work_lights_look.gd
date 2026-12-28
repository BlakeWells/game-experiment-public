extends "res://dev/set_lights_look.gd"
## Development only: a soldier, an officer and a resident who light their work, a wire with cans, and the Mimic at a light. After `--`:
## the folder for pictures. Run it with --fixed-fps 60.

const ROOM := "machine_room"


func _look() -> void:
	game.inventory.pockets.fill(null)
	for one: Node in [game.squad, game.flight, game.factions, game.alife]:
		one.set_process(false)
	await _soldier()
	await _at_engine("resident")
	await _at_engine("officer")
	await _wire()
	await _it_smashes()


## Every frame of theirs and one of the picture, until it is so.
func goes(does: Callable, until_so: Callable, most := 900) -> void:
	for i in most:
		does.call(1.0 / 60.0)
		if until_so.call():
			return
		if i % 4 == 0:
			await get_tree().process_frame


func _soldier() -> void:
	await hall("hallway", 1340.0)
	var furniture := game.level.get_node("Blockade") as Blockade
	furniture.minutes = 4.0
	var man := game.squad._all.filter(func(one: Soldier) -> bool: return one.look == "conner")[0] as Soldier
	game.squad.men = [man]
	game.squad.task = Squad.Task.SEARCH
	man.enter(game.level.scene_file_path, furniture.position.x - 130.0)
	man.start(Soldier.Does.STANDS)
	game.squad.breach.known = {"hallway:Blockade": Breach.Kind.FURNITURE}
	await stand(furniture.position.x - 210.0)
	var does := func(delta: float) -> void:
		game.squad.breach.run(delta)
		man.live(delta)
		man.show_himself(delta)
		if not game.squad.breach.meets(man, furniture.position.x + 200.0, delta):
			man.walk_to(furniture.position.x + 200.0, Soldier.WALKS, delta)
	await goes(does, func() -> bool: return game.work_lights.words(man) != "" and man.does == Soldier.Does.WORKS)
	await goes(does, func() -> bool: return false, 90)
	await picture("soldier_1_sets_up")
	await goes(does, func() -> bool: return game.work_lights.words(man) == "" and man.does == Soldier.Does.WORKS)
	await goes(does, func() -> bool: return false, 60)
	await picture("soldier_2_works")
	check("he works in the light", not game.set_lights.all().is_empty())
	man.enter(Squad.ROOF, 300.0)


func _at_engine(who: String) -> void:
	var number := 24 if who == "resident" else Police.FLOOR
	var at := Sweep.engine_at(number)
	await hall(at[0], at[1] - 150.0)
	var engine := game.building.generator_of(number)
	engine.stop()
	engine.has_plug = false
	var one: Civilian
	if who == "officer":
		game.alife.add(Police.roster().filter(func(each: Dictionary) -> bool: return each.id == "nypd_boyd")[0])
		one = game.alife.person("nypd_boyd")
	else:
		one = game.alife.add({id = "look_1", name = "Test", faction = "survivors", place = game.level.scene_file_path, x = 300.0, does = "settles", home = "apt_2403", pack = ["work_light:1.00"], sleeps = [3.0, 4.0]}) as Civilian
	one.pack.append("spark_plug")
	one.enter(game.level.scene_file_path, at[1] - 90.0)
	one.start(Soldier.Does.STANDS)
	await stand(at[1] - 190.0)
	var life := one.living()
	var job := {deed = "start_engine" if who == "officer" else "engine", place = Building.place(at[0]), x = at[1] - Deed.ARM, worth = 2.0}
	life._begin(job)
	var does := func(delta: float) -> void:
		if life.job.get("place", "") != job.place:
			life._begin(job.duplicate())
		life.work(one, delta)
		one.live(delta)
		one.show_himself(delta)
	await goes(does, func() -> bool: return game.work_lights.words(one) != "" and one.does == Soldier.Does.WORKS)
	await goes(does, func() -> bool: return false, 90)
	await picture(who + "_1_sets_up")
	await goes(does, func() -> bool: return game.work_lights.words(one) == "" and one.does == Soldier.Does.WORKS)
	await goes(does, func() -> bool: return false, 60)
	await picture(who + "_2_works")
	check("%s works in the light" % who, not game.set_lights.all().is_empty())
	one.does = Soldier.Does.DEAD
	one.visible = false


func _wire() -> void:
	await hall(HALL, 700.0)
	game.set_lights.add(game.level.scene_file_path, SetLights.row_of(Item.new("lantern:1"), Vector2(800.0, Stash.FLOOR - Gadgets.picture("lantern").get_height()), 1.0, ""))
	var item := Item.new(CanWires.ITEM)
	game.inventory.hands.fill(null)
	game.inventory.hands[0] = item
	await stand(690.0)
	var way: Array = game.bag_screen._choices([game.inventory.hands, 0, Inventory.HANDS]).filter(func(one: Array) -> bool: return one[0] == "Place it")
	check("a wire can be placed", way.size() == 1)
	way[0][1].call()
	game.set_process(false)
	game.aim = Vector2(760.0, 290.0)
	await wait(0.15)
	await picture("wire_0_placing")
	game.hauling.placing.press(MOUSE_BUTTON_LEFT)
	game.set_process(true)
	await until(func() -> bool: return not game.can_wires.all().is_empty(), 9.0)
	await until(is_ready)
	check("it hangs there", game.can_wires.all().size() == 1 and not item in game.inventory.hands)
	await wait(0.5)
	await picture("wire_1_hangs")
	game.can_wires.rattles(game.level.scene_file_path, game.can_wires.all()[0][1])
	await wait(0.3)
	await picture("wire_2_down")
	var thing := game.level.get_children().filter(func(node: Node) -> bool: return node is CanWire)[0] as CanWire
	check("it can be hung up again: %s, %s" % [thing.prompt(), thing.second_prompt()], thing.is_known() and thing.prompt() == "Hang it up again")
	thing.use(game)
	await until(func() -> bool: return game.can_wires.all()[0][1][4].up, 6.0)
	await wait(0.1)
	check("and hangs again", thing._up.visible and thing.prompt() == "Take it down")
	await until(is_ready)
	thing.use(game)
	check("it comes back into the bag", game.can_wires.all().is_empty() and game.inventory.has(CanWires.ITEM))


func _it_smashes() -> void:
	await hall(HALL, 700.0)
	var row := SetLights.row_of(Item.new("work_light:1"), Vector2(800.0, Gadgets.FOOT - Gadgets.picture("work_light").get_height()), 1.0, "")
	game.set_lights.add(game.level.scene_file_path, row)
	await stand(600.0)
	var it := game.mimic
	it.place = game.level.scene_file_path
	it.x = 930.0
	it.state = Mimic.State.LISTEN
	it.learned[ItsSmashing.HABIT] = 3.0
	it.hunt.smashing.next_at = -INF
	var does := func(delta: float) -> void:
		it._time += delta
		if it.hunt.smashing.is_on():
			it._tear_down(delta)
		else:
			it.hunt.smashing.feels(delta)
		it._show()
	await goes(does, func() -> bool: return it.hunt.smashing._strikes)
	await goes(does, func() -> bool: return false, 40)
	await picture("smash_1")
	await goes(does, func() -> bool: return not it.hunt.smashing.is_on())
	await wait(0.1)
	await picture("smash_2")
	check("only parts are left", game.set_lights.all().is_empty())
