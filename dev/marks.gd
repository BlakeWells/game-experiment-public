extends "res://dev/residents_saved.gd"
## Development only: glowsticks that soldiers and police leave at doors they are done with and where they work in the dark, see
## Glowsticks. After `--`: a part to run only that, or a folder for pictures.

const SOUTH := "hall_25_south"


func _parts() -> Array:
	return ["lasts", "doors", "works", "police", "looks"]


func _lying_in(place: String) -> Array:
	var all := []
	for node: Node in game.place_called(Building.place(place)).get_children():
		if node is Stash and node.is_in_group("heaps") and not node.is_queued_for_deletion():
			for item: Item in node.items:
				if item and (item.glows_until >= 0.0 or item.id == Glowstick.SPENT):
					all.append([item.id, node.position.x, item])
	return all


func _sweeps_up() -> void:
	for path: String in game._places:
		for node: Node in game._places[path].get_children():
			if node is Stash and node.is_in_group("heaps"):
				node.items.fill(null)
				node.changed()


func _lasts() -> void:
	Glowstick.now = 0.0
	var until := Glowstick.lasts("glow_green")
	var after := func(hours: float) -> float: return Glowstick.strength_of(until - hours, "glow_green")
	check("as bright as ever for 12 hours, then slowly less", after.call(0.0) == 1.0 and after.call(11.9) == 1.0 and absf(after.call(14.0) - 0.5) < 0.01 and after.call(16.0) == 0.0)
	check("a violet one is as it was", Glowstick.lasts(Glowstick.UV) == 5.0 and Glowstick.strength_of(2.5, Glowstick.UV) == 1.0)


func _doors() -> void:
	_set_up(SOUTH)
	one.enter(Squad.ROOF, 300.0)
	_sweeps_up()
	squad._go(Squad.Task.SEARCH)
	squad.objectives.twice.clear()
	var number := 25
	var room: String = Building.ROOMS.keys().filter(func(called: String) -> bool: return Building.is_apartment(called) and Building.ROOMS[called][1] == SOUTH)[0]
	var at: float = Building.ROOMS[room][2]
	var knocks := func() -> void:
		squad._door = room
		squad._hall = Building.place(SOUTH)
		squad._door_x = at
		squad._doors_left = 1
		conner.enter(squad._hall, at)
		squad._done_at_door(conner)
	squad.objectives.now = {}
	print("      %s, comes back after %.1f h, locked %s" % [room, squad.objectives.waits(number), game.is_locked(room)])
	knocks.call()
	check("while they mean to knock again there is none", squad.objectives.waits(number) > 0.0 and _lying_in(SOUTH).is_empty())
	squad.objectives.twice[number] = true
	knocks.call()
	var lies := _lying_in(SOUTH)
	check("after the last knock a green one lies beside the door", lies.size() == 1 and lies[0][0] == "glow_green" and absf(absf(lies[0][1] - at) - Glowsticks.BESIDE_DOOR) < 1.0)
	knocks.call()
	check("one is enough", _lying_in(SOUTH).size() == 1)
	game.clock.advance(14.5)
	game.glowsticks.update()
	knocks.call()
	check("a weak one gets a new one beside it", _lying_in(SOUTH).size() == 2)
	game.clock.advance(17.0)
	game.glowsticks.update()
	knocks.call()
	lies = _lying_in(SOUTH)
	check("they take the grey ones away", lies.size() == 1 and lies[0][0] == "glow_green")
	_sweeps_up()
	squad.objectives.twice.clear()
	conner.enter(Building.place(room), 400.0)
	game.glowsticks.marks(conner, room)
	check("not before they are out", _lying_in(SOUTH).is_empty())
	conner.enter(Building.place(SOUTH), at)
	game.glowsticks.update()
	check("on the way out they leave one", _lying_in(SOUTH).size() == 1 and not conner.memory.has("done_with"))
	var kept := SaveGame.keep_place(game.place_called(Building.place(SOUTH)))
	check("a saved game keeps it", "glow_green" in str(kept.heaps))


func _works() -> void:
	_set_up(SOUTH)
	_sweeps_up()
	game._show(Building.place(SOUTH))
	game.building.live[25] = true
	game.dangers.mend_floor(25)
	(game.level.get_node("JunctionBox") as JunctionBox).set_on(true)
	game.level.set_power(true)
	var bright := game.building.is_bright(Building.place(SOUTH))
	conner.enter(Building.place(SOUTH), 700.0)
	game.glowsticks.lights_work(conner)
	check("with light they need none", bright and _lying_in(SOUTH).is_empty())
	game.building.live[25] = false
	game.level.set_power(false)
	print("      bright %s, lamps %.2f" % [game.building.is_bright(Building.place(SOUTH)), Senses.lamps_at(game, Building.place(SOUTH), 700.0)])
	for i in 6:
		game.clock.advance(0.02)
		game.glowsticks.lights_work(conner)
		await wait(0.5)
	check("in the dark one lies beside them, and no more", _lying_in(SOUTH).size() == 1 and absf(_lying_in(SOUTH)[0][1] - 700.0) < 30.0)
	one.enter(Building.place(SOUTH), 300.0)
	game.glowsticks.lights_work(one)
	await wait(0.6)
	check("residents don't do that", _lying_in(SOUTH).size() == 1)


func _police() -> void:
	_set_up(SOUTH)
	_sweeps_up()
	var cop := put("test_cop", "police", SOUTH, 500.0, {name = "Officer Test", does = "patrols", home = "", pack = ["scrap_metal"]})
	check("an officer", cop is Officer)
	game.building.live[25] = false
	game._show(Building.place(SOUTH))
	game.level.set_power(false)
	game.glowsticks.lights_work(cop)
	var room: String = Building.ROOMS.keys().filter(func(called: String) -> bool: return Building.is_apartment(called) and Building.ROOMS[called][1] == SOUTH)[0]
	game.glowsticks.marks_unseen(cop, room)
	await wait(0.6)
	var lies := _lying_in(SOUTH)
	check("leaves blue ones, at work and at the door", lies.size() == 2 and lies.all(func(stick: Array) -> bool: return stick[0] == "glow_blue"))
	cop.memory.erase("glow")
	game.glowsticks.mind(cop, true)
	conner.memory.erase("glow")
	game.glowsticks.mind(conner, true)
	check("and they wear these colours", cop.memory.glow[0] == "glow_blue" and conner.memory.glow[0] == "glow_green")


## Pictures: army, police and a violet one side by side.
func _looks() -> void:
	if folder == "":
		return
	_set_up(SOUTH)
	_sweeps_up()
	game.clock.hour = 23.0
	one.enter(Squad.ROOF, 300.0)
	game.building.live[25] = false
	game._show(Building.place(SOUTH))
	game.level.set_power(false)
	game.survivor.world_x = 620.0
	conner.enter(Building.place(SOUTH), 720.0)
	james.enter(Squad.ROOF, 500.0)
	game.glowsticks.lights_work(conner)
	for stick: Array in [["glow_blue", 785.0], [Glowstick.UV, 862.0]]:
		Stash.drop(game.level, Item.new("%s:%.3f" % [stick[0], game.traces.now() + 5.0]), stick[1])
	conner.enter(Squad.ROOF, 560.0)
	game.aim = Vector2(1000.0, 230.0)
	game.survivor.facing = 1.0
	await wait(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("glowsticks.png"))
