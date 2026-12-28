extends "res://dev/soldiers.gd"
## Development only: the soldiers' three days. After `--`: "days", "alone", "hurt", "yell", "raid", "beside", "keep", "broken",
## or a folder for pictures.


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
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else "days"
	if what in ["days", "alone", "hurt", "yell", "raid", "beside", "keep", "broken"]:
		seed(7)
		game.clock.running = false
		squad.set_process(false)
		game.flight.set_process(false)
		game.factions.set_process(false)
		mimic.set_process(false)
		await call("_" + what)
	else:
		await _pictures()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func who_where() -> void:
	print("      %s, flight %s, %s" % [Squad.Task.keys()[squad.task], Flight.State.keys()[game.flight.state], ", ".join(squad.everybody().map(func(man: Soldier) -> String: return "%s %s %s %d" % [man.look, Soldier.Does.keys()[man.does], Building.short(man.place), man.x]))])


func away() -> void:
	if mimic.state == Mimic.State.AWAY: # it is slow to settle, and this is asked at every step
		return
	mimic.settle()
	mimic.state = Mimic.State.AWAY


## Three days without the mimic. PEOPLE=2 in the environment lets as many civilians wait with them from the fourth hour on.
func _days() -> void:
	at(7, 8.0)
	game.plug_wear._then = -1.0 # those days did not pass, so no plug has worn out in them
	away()
	var told := ""
	var began := game.traces.now()
	var floors := {}
	var too_near := 0.0
	var lift_at := 0.0
	var steps := 0
	var shut_up := {}
	var low := 1.0
	var lows := {}
	var trip := Supplies.Step.NONE
	var engines := {}
	var people: Array[Civilian] = []
	var thirst := 1.0
	var waited := 0.0
	var before := began
	while squad.task != Squad.Task.AWAY and game.traces.now() < began + 76.0:
		run(0.5)
		away()
		if people.is_empty() and int(OS.get_environment("PEOPLE")) > 0 and game.traces.now() > began + 4.0 and squad.task == Squad.Task.CAMP:
			for i in int(OS.get_environment("PEOPLE")):
				people.append(_waits_with_them(i))
		for one in people:
			game.alife._process(0.5 / people.size())
			thirst = minf(thirst, one.needs.levels.water)
			if squad.rescue.has(one):
				waited += (game.traces.now() - before) / people.size()
			elif squad.task == Squad.Task.CAMP and not squad._leaves_within(2.0): # they wander off now and then, and here somebody always waits
				_takes(one)
		before = game.traces.now()
		steps += 1
		var now := "%s%s %s %s" % [Squad.Task.keys()[squad.task], " solo" if squad.sweep.solo else "", squad.sweep.floor_now if squad.sweep.floor_now else "", ",".join(squad.men.map(func(man: Soldier) -> String: return Building.short(man.place)))]
		if now != told:
			told = now
			shut_up[now] = shut_up.get(now, 0) + 1
			if shut_up[now] < 3:
				print("      %.1f h  %s" % [game.traces.now() - began, now])
		if squad.supplies.step != trip:
			trip = squad.supplies.step
			if trip in [Supplies.Step.THERE, Supplies.Step.NONE]:
				print("      %.1f h  Reyes %s, helicopter %s, water %s, in the boxes %d" % [game.traces.now() - began, Supplies.Step.keys()[trip], squad.supplies.stock, squad.men.map(func(man: Soldier) -> String: return "%d %.2f" % [man.kit.water, man.needs.levels.water]), squad.supplies.lies(squad.rests_on(), "water")])
		if squad.sweep.engines != engines:
			engines = squad.sweep.engines.duplicate()
			print("      %.1f h  generators %s, plugs %d in the helicopter" % [game.traces.now() - began, engines, squad.supplies.stock.spark_plugs])
		for man in squad.men:
			floors[game.building.floor_of(man.place)] = true
			low = minf(low, man.needs.levels.values().min())
			for id: String in man.needs.levels:
				if man.needs.levels[id] < lows.get(id, [1.0])[0]:
					lows[id] = [man.needs.levels[id], "%s at %.1f h" % [man.look, game.traces.now() - began]]
			for other: Soldier in squad.everybody() + squad.guests.all:
				if other != man and other.is_out() and other.place == man.place and absf(other.x - man.x) < 40.0 and not man.does in [Soldier.Does.WALKS, Soldier.Does.CLIMBS, Soldier.Does.LANDS] and not other.does in [Soldier.Does.WALKS, Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
					too_near += 0.5
		if lift_at == 0.0 and game.building.is_lift_done():
			lift_at = game.traces.now() - began
		if steps % 300 == 0:
			await get_tree().process_frame
	print("      stayed %.1f h, elevator after %.1f h, doors %d, guests %d saved, too near %.0f of %.0f s, lowest need %.2f" % [game.traces.now() - began, lift_at, squad.knocked.size(), squad.guests.saved.size(), too_near, steps / 2.0, low])
	print("      lowest: %s" % lows)
	if people:
		print("      each of %d waited with them for %.0f h, lowest water %.2f" % [people.size(), waited, thirst])
		check("they were there for most of it", waited > 55.0)
		check("nobody with them ran dry", thirst > 0.1)
	print("      left with %s, out of %s" % [squad.supplies.stock, squad.supplies.out_of()])
	check("they stay for three days", absf(game.traces.now() - began - 72.0) < 1.5)
	print("      began with %s" % [squad.sweep._since])
	check("and get far down", [22, 23, 24, 25, 26].all(func(number: int) -> bool: return floors.has(number)))
	check("the power on 26 is on in every hall", Building.HALLS[26].all(func(hall: String) -> bool:
		var box := game.place_called(Building.place(hall)).get_node_or_null("JunctionBox") as JunctionBox
		return box == null or box.plug))
	check("the generator on 24 runs", squad.sweep.engine_of(24).running)
	check("the elevator goes up to the roof door after a day of work, and that is open", lift_at > 12.0 and lift_at < 60.0 and game.building.roof_open)
	check("nobody stands inside somebody else", too_near < steps / 2.0 * 0.01)
	check("no need of theirs got low", low > 0.25)


## Somebody who gives blood, waits for the result and then for the flight, and shares their food and water all that time.
func _waits_with_them(number: int) -> Civilian:
	var one := game.alife.add({id = "waits_%d" % number, called = "Dana Reed %d" % number, name = "Dana Reed %d" % number, side = "survivors", place = squad.leader().place, x = squad.leader().x + 60.0 + 40.0 * number, home = "", pack = [], does = "settles", sleeps = [23.0, 5.0], loud = 0.1, careful = 0.2, temper = 0.3, papers = true}) as Civilian
	_takes(one)
	return one


func _takes(one: Civilian) -> void:
	one.enter(squad.leader().place, squad.leader().x + 60.0)
	one.start(Soldier.Does.STANDS)
	squad.rescue._take_along(one, squad.leader())


## Conner by himself on floor 24, and it comes round the corner.
func _alone() -> void:
	var up := 0
	var lost := 0
	var words := []
	for turn in 8:
		await _go_below(24)
		mimic.settle()
		mimic.place = squad.sweep.scout().place
		mimic.x = 300.0
		mimic.state = Mimic.State.ROAM
		var kneeled := false
		var close := 0.0
		var seen := [squad.task]
		var gone := 0.0
		while gone < 260.0 and not (squad.task in [Squad.Task.CAMP, Squad.Task.AWAY, Squad.Task.ALONE] and gone > 3.0):
			gone += run(0.1)
			if seen[-1] != squad.task:
				seen.append(squad.task)
			if squad.men.size() == 2 and squad.men[0].place == squad.men[1].place:
				kneeled = kneeled or squad.men.any(func(man: Soldier) -> bool: return man.kneels)
		up += 1 if squad.task == Squad.Task.CAMP else 0
		lost += 2 - squad.men.size()
		words.append("%s in %d s" % [" ".join(seen.map(func(one: int) -> String: return Squad.Task.keys()[one])), gone])
		print("      %s, dead %d, wounded %s" % [words[-1], 2 - squad.men.size(), squad.casualty.wounded() != null])
		await get_tree().process_frame
	check("most of the time he gets back to the camp (%d of 8)" % up, up >= 5)
	check("and mostly both live (%d dead of 16)" % lost, lost <= 3)


## Lands them, and sends Conner down by himself.
func _go_below(number: int) -> void:
	back_to_life()
	at(7, 9.0)
	for man in squad._all:
		man.stains.clear()
	away()
	run(800.0, func() -> bool:
		away()
		return squad.task == Squad.Task.CAMP)
	squad.sweep._scouted[number] = true
	game.building.posts[number] = true
	squad.sweep.floors = Sweep.FLOORS.filter(func(one: int) -> bool: return one != number)
	for one: int in Sweep.FLOORS + [Sweep.TOP]:
		squad.sweep.secured[one] = true
		for hall: String in Building.HALLS.get(one, []):
			squad.sweep.mended[hall] = true
			game.building.live[one] = true
	for one: int in Building.GENERATORS:
		squad.sweep.engine_of(one).running = true
	game.clock.hour = 7.1 # James is asleep then, and Conner on his own
	squad._last = -1.0
	squad.sweep._next_at = game.traces.now()
	run(200.0, func() -> bool:
		away()
		return squad.sweep.solo and game.building.floor_of(squad.sweep.scout().place) == number and squad._door != "" and squad.men[0].place in [Building.place("hall_26_north"), Checkpoint.of(number)[0]])
	check("Conner is on floor %d by himself" % number, squad.sweep.solo and game.building.floor_of(squad.sweep.scout().place) == number and squad.men[0].place in [Building.place("hall_26_north"), Checkpoint.of(number)[0]])


## Wounded, dragged up to the fire, and on his feet again. Then James, whom Conner drags. Then with a broken helicopter.
func _hurt() -> void:
	for who: String in ["conner", "james"]:
		await _go_below(24)
		var man := squad.called(who)
		squad.casualty.bring_down(man, man.x - 40.0)
		var carried := false
		var stained := false
		var gone := 0.0
		var smears := 0
		man.kit.flashbangs = 0
		for place: String in game.traces.strange:
			game.traces.strange[place].clear()
		while gone < 700.0 and not (carried and squad.task == Squad.Task.POST):
			gone += run(0.1)
			away()
			carried = carried or man.is_carried
			stained = stained or not man.stains.is_empty()
		for place: String in game.traces.strange:
			smears += game.traces.strange[place].filter(func(mark: Dictionary) -> bool: return mark.kind == "smear").size()
		print("      %s: at the fire after %d s, helicopter %s" % [who, gone, Flight.State.keys()[game.flight.state]])
		check("%s is wounded and dragged up to the fire" % who, carried and stained and man.place == Squad.ROOF and squad.task == Squad.Task.POST and squad.men.size() == 2)
		check("very slowly (%d s)" % gone, gone > 45.0)
		check("with blood along the whole way (%d smears)" % smears, smears > 12)
		check("they do not leave because of that", game.flight.is_landed() and not squad.leaves_for_good)
		check("both have filled up", squad.men.all(func(one: Soldier) -> bool: return one.kit.flashbangs == one.full.flashbangs))
		run(180.0 * 10.0, func() -> bool:
			away()
			return man.is_awake())
		check("after some hours he is back on his feet", man.is_awake() and man.needs.levels.health > 0.5)


## And the helicopter cannot fly.
func _broken() -> void:
	await _go_below(24)
	game.flight.broken = true
	squad.casualty.bring_down(squad.men[1], squad.men[1].x - 40.0)
	run(300.0, func() -> bool:
		away()
		return squad.task == Squad.Task.POST)
	run(5.0)
	who_where()
	check("they cannot fly: he lies at the fire", squad.men[1].does == Soldier.Does.DOWN and squad.men[1].place == Squad.ROOF and not squad.men[1].is_carried and squad.task == Squad.Task.POST)
	squad.craft_guard.has_kit = true
	game.flight.stay(4.0) # the end of their three days
	var hours := game.traces.now()
	run(180.0 * 7.0, func() -> bool:
		away()
		return squad.task == Squad.Task.AWAY)
	print("      repaired and gone after %.1f h" % (game.traces.now() - hours))
	check("once it is repaired they do", squad.task == Squad.Task.AWAY and not game.flight.broken)


## It yells one floor below.
func _yell() -> void:
	await _go_below(25)
	var man := squad.sweep.scout()
	run(4.0) # off the rope
	var from := man.x
	squad.hear_it(Building.place("hall_24_north"), 500.0)
	run(6.0)
	print("      %s, %s at %d from %d" % [Soldier.Does.keys()[man.does], Soldier.Does.keys()[squad.men[0].does], man.x, from])
	check("Conner stops and aims", man.does == Soldier.Does.AIMS and absf(man.x - from) < 3.0)
	run(20.0)
	check("then he goes on", man.does != Soldier.Does.AIMS)
	run(800.0, func() -> bool:
		away()
		return squad.task == Squad.Task.CAMP)
	mimic.settle()
	mimic.place = Building.place("hall_25_west")
	mimic.x = 500.0
	mimic._scream_rests = 0.0
	mimic._scream()
	run(1.0)
	away()
	check("at the camp both do", squad.men.all(func(one: Soldier) -> bool: return one.does == Soldier.Does.AIMS))
	run(25.0)
	squad.sweep._looks_at = 0.0
	game.noise.emit(Vector2(game.survivor.world_x, 0), 1.0) # the survivor's flat on floor 25
	run(1.0)
	check("a very loud noise one floor down makes him look", squad.task == Squad.Task.SEARCH and squad.sweep.solo)
	var near := [false]
	run(700.0, func() -> bool:
		away()
		if man.place == Building.place("hallway") or man.place == game.level.scene_file_path:
			near[0] = true
		return squad.task == Squad.Task.CAMP)
	who_where()
	check("he goes there and comes back", near[0] and squad.task == Squad.Task.CAMP)


## It comes for the pilot at night.
func _raid() -> void:
	var broke := 0
	mimic.comes = true
	for turn in 8:
		back_to_life()
		at(7, 21.0)
		away()
		run(1.0)
		game.clock.day = 8
		game.clock.hour = 1.0 # they are in the camp by then
		game.flight.lasts = Flight.COOLS # and her engine is long off, with its searchlight
		game.flight.spin = 0.0
		run(1.0)
		away()
		mimic.settle() # it is in the building
		var raid := game.factions.event("night_raid")
		who_where()
		check("it can begin at night", raid._can_begin())
		raid.start()
		var gone := 0.0
		while raid.is_running and gone < 200.0:
			gone += run(0.1)
			if not raid._run(0.1):
				raid.stop()
		broke += 1 if game.flight.broken else 0
		print("      after %d s broken %s, Reyes %s, mimic %s" % [gone, game.flight.broken, Soldier.Does.keys()[squad.pilot.does], Mimic.State.keys()[mimic.state]])
		check("it ends", not raid.is_running)
	check("the helicopter is broken sometimes when both are down in the camp (%d of 8)" % broke, broke >= 4)


## Conner walks with somebody they know.
func _beside() -> void:
	at(7, 9.0)
	away()
	run(800.0, func() -> bool:
		away()
		return squad.task == Squad.Task.CAMP)
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = 7}
	squad.distrusts_until = 0.0
	var man := squad.called("conner")
	game._enter(Building.place("hall_26_north"), "Wall") # where he can see me
	game.survivor.place(man.x + 150.0 * man.facing)
	run(1.0)
	run(200.0, func() -> bool: return man.place == game.level.scene_file_path)
	run(12.0)
	who_where()
	check("he comes along with me", man.place == game.level.scene_file_path and absf(man.x - game.survivor.world_x) < 120.0)
	check("and keeps his distance", absf(man.x - game.survivor.world_x) > 44.0)
	var room := "apt_2603"
	var into: Array = Building.ROOMS[room]
	game.building.doors[Building.place(room)] = 0
	game.building.bolted.erase(room)
	game.survivor.place(into[2])
	run(14.0)
	await wait(0.1)
	await go(room, into[3])
	run(12.0)
	who_where()
	print("      flat %s locked %s, he knows %s" % [into, game.is_locked(room), squad.senses.last_known(SoldierSenses.PERSON)])
	check("he comes in after me", man.place == game.level.scene_file_path and absf(man.x - game.survivor.world_x) < 120.0)
	run(3.0)
	await go("hall_26_north", into[2])
	run(12.0)
	check("and out again", man.place == game.level.scene_file_path and absf(man.x - game.survivor.world_x) < 120.0)
	man.stay_here()
	run(120.0, func() -> bool: return man.place == Building.place("hall_26_north"))
	run(2.0)
	check("told to stay, he goes back up", man.place == Building.place("hall_26_north") and not squad.sweep.is_with_you())
	for one: Array in [[SoldierTalk.JAMES, squad.men[0]], [SoldierTalk.CONNER, squad.men[1]], [SoldierTalk.PILOT, squad.pilot]] + squad.guests.all.map(func(guest: Refugee) -> Array: return [guest.talk(), guest]):
		var tree: Dictionary = one[0]
		var fine := true
		for id: String in tree.nodes:
			var node: Dictionary = tree.nodes[id]
			fine = fine and one[1].face() != null
			for answer: Dictionary in node.get("answers", []):
				fine = fine and (answer.to == "" or tree.nodes.has(answer.to)) and (not answer.has("do") or one[1].has_method(answer["do"])) and (answer.get("if", "") == "" or one[1].has_method(answer["if"].trim_prefix("!")))
			for words: String in (node.says if node.says is Array else [node.says]):
				fine = fine and not "{" in words.format(one[1].words())
		check("everything that %s can say leads somewhere" % one[1].called, fine)


## Saved in the middle of it, and loaded.
func _keep() -> void:
	await _go_below(23)
	game.building.lift_work = 4.0
	squad.roof_lamps = 1
	squad.sweep.stays = true
	game.flight.broken = true
	squad.casualty.bring_down(squad.men[1], 0.0)
	run(1.5)
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	at(1, 9.0)
	squad.roof_lamps = 0
	squad.sweep.stays = false
	squad.from_save(kept.squad)
	run(0.5)
	check("lamps, his place and the wounded man come back", squad.roof_lamps == 1 and squad.sweep.stays and squad.men[1].does == Soldier.Does.DOWN)
	squad.from_save({})
	run(0.5)
	check("an older save does no harm", squad.is_out())


func _pictures() -> void:
	mimic.settle()
	mimic.state = Mimic.State.AWAY
	at(7, 19.6)
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = 7}
	squad._rest_until = game.traces.now() + 20.0
	for one in squad.guests.all:
		squad.guests.settle(one)
	squad.roof_lamps = 1
	game.blackout.happened = true
	await go("roof", 1700.0)
	await wait(9.0)
	await picture("navy_roof")
	squad.pilot.use(game)
	await wait(1.4)
	await picture("navy_talk_pilot")
	Conversation.current(game).close()
	await go("roof_access", 330.0)
	await wait(0.5)
	await picture("navy_lift_house")
	# In a hall: one kneels, one stands.
	for one: Array in [["james", "navy_talk_james"], ["conner", "navy_talk_conner"]]:
		squad._go(Squad.Task.CAMP)
		game.building.camp = true
		await go("hall_26_north", 1000.0)
		var man := squad.called(one[0])
		man.enter(Building.place("hall_26_north"), 1060.0)
		man.start(Soldier.Does.STANDS)
		man.use(game)
		await wait(1.0)
		await picture(one[1])
		Conversation.current(game).close()
	for i in 2:
		squad.men[i].enter(Building.place("hall_26_north"), 1000.0 + i * 30.0)
		squad.men[i].does = Soldier.Does.STANDS
	game.survivor.place(1130.0)
	game.survivor.facing = -1.0
	mimic.place = squad.men[0].place
	mimic.x = 760.0
	mimic.state = Mimic.State.ROAM
	for i in 4:
		await wait(0.7)
		who_where()
		await picture("navy_fight_%d" % i)
	away()
	squad._go(Squad.Task.CAMP)
	squad.casualty.bring_down(squad.men[1], squad.men[1].x - 30.0)
	for i in 3:
		await wait(0.3)
		await picture("navy_falls_%d" % i)
	await wait(4.0)
	away()
	await picture("navy_treats")
	for i in 60:
		await wait(0.2)
		away()
		if squad.men[1].is_carried:
			break
	await wait(0.2)
	await picture("navy_carries")
	squad._go(Squad.Task.CAMP)
	squad.casualty.start_over()
	squad.men[1].start(Soldier.Does.STANDS)
	squad.men[1].enter(Building.place("hall_26_north"), 900.0)
	squad.bury(squad.men[1])
	await wait(1.6)
	game.survivor.place(1000.0)
	await wait(0.4)
	await picture("navy_dead")
	game.be_shot(0.1, 900.0)
	for i in 3:
		await wait(0.08)
		await picture("navy_shot_%d" % i)
	await wait(0.6)
	game.be_shot(2.0, 900.0)
	for i in 8:
		await wait(0.05)
		print([i, game.fade.color.a, game.level.name, game.survivor.world_x, game.survivor._falls])
		await picture("navy_down_%d" % i)
	await wait(0.5)
	await picture("navy_down_9")
