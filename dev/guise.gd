extends "res://dev/father.gd"
## Development only: the Father is itself unless it has a plan. Then it looks like somebody who lives here: how it turns
## when it hunts and the lamps around it go out, how the face of one of its own comes open, how it comes up to somebody
## as a neighbour, and how it asks for help at the door. Give a folder for pictures.


func _ready() -> void:
	seed(11)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.day = 4
	game.clock.hour = 14.0
	await wait(0.4)
	for number in game.building.live:
		game.building.live[number] = true
	for hall in game.building.plugs:
		game.building.plugs[hall] = true
	var mimic := game.mimic
	mimic.set_process(false)
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor
	gate.locked = false
	gate.is_open = true
	await go("hall_25_south", 960.0)
	game.survivor.facing = -1.0
	mimic.settle()
	mimic.place = Building.place("hall_24_south")
	mimic.state = Mimic.State.ROAM
	mimic._turn(0.1)
	check("without a plan it is what it is, seen or not", not mimic.looks_human() and mimic.turned == 1.0)
	check("with one it is a person", mimic.begin_ruse("stroll") and mimic.looks_human())
	mimic.place = Building.place("hall_25_south")
	mimic.x = _lamp(820.0).global_position.x + 30.0
	mimic.facing = 1.0
	mimic.state = Mimic.State.LISTEN
	await steps(mimic, 1.5)
	var lamp := _lamp(mimic.x)
	check("it looks like %s" % mimic.looks_like, mimic.looks_human() and mimic._guise.visible and Careers.ALL.has(mimic.looks_like) and mimic.looks_like != Careers.chosen)
	check("the lamps burn on around a person", PixelLight.haunted_x == INF and lamp.faltering < 0.05)
	await picture("guise_person")
	mimic._begin_watching()
	await steps(mimic, 0.6)
	check("it watches as a person", mimic.looks_human())
	mimic._hunt() if mimic.has_method("_hunt") else null
	mimic.state = Mimic.State.HUNT
	var at := mimic.x
	for part in 5:
		mimic.state = Mimic.State.HUNT
		await steps(mimic, 0.4)
		await picture("guise_turns_%d" % part)
		if part == 1:
			check("it stands still while its face goes", mimic.is_turning() and absf(mimic.x - at) < 2.0)
	mimic.state = Mimic.State.SPY
	await steps(mimic, 1.0)
	check("then all of it is there", mimic.turned == 1.0 and not mimic._guise.visible)
	check("and the lamps around it are out", lamp.faltering > 0.6)
	await picture("guise_thing")
	var was := mimic.looks_like
	mimic.state = Mimic.State.LISTEN
	await steps(mimic, 0.2)
	check("nobody sees it become a person", not mimic.begin_ruse("stroll") and mimic.turned == 1.0 and mimic.ruse == "")
	mimic.place = Building.place("hall_24_south")
	check("out of sight it is somebody else: %s" % mimic.looks_like, mimic.begin_ruse("stroll") and mimic.looks_human() and mimic.looks_like != was)
	mimic.ruse_until = game.traces.now() - 0.1
	mimic._turn(0.1)
	check("and itself again when nothing comes of it", mimic.turned == 1.0 and mimic.ruse == "")
	await _stroll(mimic)
	await _plea(mimic)
	await go("hall_25_south", 960.0)
	mimic.settle()
	mimic.state = Mimic.State.AWAY
	mimic.set_process(true)
	await wait(0.3)
	var one := game.converts.make(25)
	one.enter(Building.place("hall_25_south"), _lamp(820.0).global_position.x + 30.0)
	one.facing = 1.0
	one.asks_from = INF
	lamp = _lamp(one.x)
	for i in 40:
		if lamp.faltering > 0.0:
			await wait(0.3)
	check("lamps burn around one of its own: %.2f" % lamp.faltering, lamp.faltering < 0.05)
	await picture("guise_convert_0")
	one.mind.senses.be_told("player", one.place, game.survivor.world_x, 1.0) # or it has nobody to hunt, and shuts its face again
	one.open_up()
	for part in 4:
		await wait(0.36)
		await picture("guise_convert_%d" % (part + 1))
	for i in 20:
		if lamp.faltering < 0.6:
			await wait(0.3)
	check("and go out when its face opens", lamp.faltering >= 0.6)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _until(mimic: Mimic, what: Callable, most: float) -> bool:
	while most > 0.0 and not what.call():
		mimic._live(0.05)
		game.factions._process(0.05)
		most -= 0.05
		if int(most * 20.0) % 4 == 0:
			await get_tree().process_frame
	return what.call()


func _stroll(mimic: Mimic) -> void:
	await go("hall_25_south", 960.0)
	mimic.settle()
	mimic.met = 1
	mimic.fury = 0.0
	mimic.wounds = 0.0
	mimic.place = Building.place("hallway")
	mimic.x = 1200.0
	mimic.state = Mimic.State.ROAM
	check("a neighbour sets out", mimic.begin_ruse("stroll"))
	mimic.be_told(Building.place("hall_25_south"), game.survivor.world_x)
	mimic.place = Building.place("hall_25_south")
	mimic.x = 300.0
	mimic._hunt()
	check("it calls out", await _until(mimic, func() -> bool: return mimic._called > 0, 20.0) and mimic.looks_human() and mimic._calls == game.speech.last)
	await picture("guise_stroll")
	check("and says the same again", await _until(mimic, func() -> bool: return mimic._called == 2, 8.0) and mimic.looks_human())
	check("close to them it stops", await _until(mimic, func() -> bool: return mimic._stood > 0.0, 12.0) and mimic.gap() > 90.0)
	check("and then its face opens", await _until(mimic, func() -> bool: return mimic.is_turning(), 5.0) and mimic.state == Mimic.State.HUNT)
	check("all of it", await _until(mimic, func() -> bool: return mimic.turned == 1.0, 4.0) and mimic.ruse == "" and mimic.learned.get("stroll", 0.0) >= 1.0)
	mimic.state = Mimic.State.AWAY


func _plea(mimic: Mimic) -> void:
	var event := game.factions.event("plea") as PleaEvent
	for other in game.factions.events: # one at a time, and none of them in the way
		if other != event:
			other.on = false
			other.stop()
	for turn in 4:
		if is_instance_valid(event._voice):
			event._voice.queue_free()
		event.stop()
		game.resume(Building.place("office_apartment"), 1200.0)
		await wait(0.5)
		while game.is_between_places() or not game.survivor.is_free() or Conversation.current(game):
			await wait(0.2)
		game.clock.day = 5
		game.clock.hour = 21.0
		game.building.live[25] = turn == 1
		mimic.settle()
		mimic.fury = 0.0
		mimic.wounds = 0.0
		mimic.home_known = 0.0
		mimic.place = Building.place("hall_25_west" if turn == 2 else "hallway")
		mimic.x = 900.0
		mimic.state = Mimic.State.ROAM
		if turn == 0:
			check("not while it does not know where they live", not event._can_begin())
		mimic.home_known = 1.0
		mimic.mood.now = Vector2(0.0, 1.0) # brave enough for a lit hall
		event.stop() # it may have begun by itself
		event._drawn_on = 5
		event._comes = false
		if not event._can_begin():
			var hall := Building.place("hallway")
			check("it could come from %s: %s" % [Building.short(mimic.place), [Mimic.State.keys()[mimic.state], mimic.is_shown(), game.squad.task, mimic._shuns(hall), game.survivor.is_acting(), game.is_between_places(), Conversation.current(game), game.factions.events.filter(func(one: WorldEvent) -> bool: return one.is_running).map(func(one: WorldEvent) -> String: return one.id), mimic._route(mimic.place, mimic.x, hall, 288.0)]], false)
			continue
		event.start()
		event.slip = turn as PleaEvent.Slip
		if turn == PleaEvent.Slip.YOURS:
			event._of.wrong = Building.ROOMS.office_apartment[0]
		check("it comes as %s and waits at the door" % mimic.looks_like, await _until(mimic, func() -> bool: return event._voice != null, 60.0) and mimic.looks_human() and mimic.is_at_door())
		if event._voice == null:
			continue
		print("      %s" % game.speech.last)
		var door := game.level.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is RoomDoor and (node as RoomDoor).has_peephole(game))
		game.survivor.place(Building.ROOMS.office_apartment[3])
		await wait(2.5) # the power has just gone, which is remarked on
		game.actions._peep(door[0])
		await wait(2.0)
		print("      %s" % game.thought.text)
		check("through the peephole it is a person", "Not blinking" in game.thought.text or "don't move" in game.thought.text)
		if turn < 3:
			event._voice.use(game)
			await wait(0.1)
			var talk := Conversation.current(game)
			for ask in 3:
				talk.pick(ask)
				print("        %s" % " ".join(talk._says))
			if turn == 0:
				await wait(1.0)
				await picture("guise_plea")
			talk.pick(3)
			talk.close()
			await wait(0.1)
			check("sent away it goes, and tries it less often", await _until(mimic, func() -> bool: return not event.is_running, 3.0) and event._likely() < pow(0.95, turn + 1) and mimic.state != Mimic.State.KNOCK)
		else:
			await go("hallway", Building.ROOMS.office_apartment[2])
			await _until(mimic, func() -> bool: return mimic._smiles > 0.0, 1.0)
			await _until(mimic, func() -> bool: return false, 0.6)
			check("whoever opens sees a person first (%s, %.1f)" % [Mimic.State.keys()[mimic.state], mimic.turned], mimic.looks_human() and mimic.is_shown() and mimic.gap() > 100.0)
			await picture("guise_let_in")
			check("then its face opens", await _until(mimic, func() -> bool: return mimic.is_turning(), 3.0))
	mimic.state = Mimic.State.AWAY


## It lives on for so long, in real time, whatever it would rather do.
func steps(mimic: Mimic, time: float) -> void:
	var what := mimic.state
	while time > 0.0:
		var delta := get_process_delta_time()
		time -= delta
		mimic.state = what
		mimic._time += delta
		mimic._turn(delta)
		mimic._hide_itself(delta)
		mimic._show()
		await get_tree().process_frame


func _lamp(at: float) -> PixelLight:
	var best: PixelLight
	for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
		if light.kind == PixelLight.Kind.LAMP and light.can_falter and (best == null or absf(light.global_position.x - at) < absf(best.global_position.x - at)):
			best = light
	return best
