extends "res://dev/navy.gd"
## Development only: what the soldiers do with their three days. After `--`: a part ("days", ...) and a seed.

var spent := {}


func _ready() -> void:
	SaveGame.file = "user://objectives_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	var args := OS.get_cmdline_user_args()
	seed(int(args[1]) if args.size() > 1 else 7)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic]:
		node.set_process(false)
	await call("_" + (args[0] if args else "days"))
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Something blocks the way: they go round it, or open it. Furniture and a security gate by hand, a plain gate with the
## tools that Reyes brings.
func _blocked() -> void:
	_lands()
	var breach := squad.breach
	var hall := Building.place("hallway")
	var furniture := game.place_called(hall).get_node("Blockade") as Blockade
	var shutter := game.place_called(Building.place("hall_25_south")).get_node("Shutter") as Shutter
	_stand(hall, 1300.0)
	var heard := mimic._men_x
	check("they do not know of the furniture before they see it", breach.known.is_empty())
	_go_to(hall, 1600.0, 400.0)
	print("      %s, furniture %s, shutter %s" % [breach.words(), furniture.broken, shutter.is_open])
	check("they get past the furniture, and round it if they can", squad.leader().place == hall and absf(squad.leader().x - 1600.0) < 20.0)
	if not furniture.broken: # the shutter was quicker. Now that is not possible
		furniture.minutes = 0.5
		shutter.is_open = false
		shutter.amount = 0.0
		breach.known = {"hallway:Blockade": Breach.Kind.FURNITURE, "hall_25_south:Shutter": Breach.Kind.SHUTTER}
		_go_to(hall, 1300.0, 400.0)
		check("they tear furniture down when that is quicker", furniture.broken)
	check("and the Mimic can hear that", mimic._men_x != heard or mimic.state == Mimic.State.AWAY)

	# Two gates of the same kind, one on each side of a spot: there is no way round.
	var other := Building.place("hall_24_west")
	var gates := _shut_in(other, [SecurityGate.new(), SecurityGate.new()])
	_stand(other, 200.0)
	Toolbox.deal(squad.men)
	var uses := Toolbox.uses_of(squad.men)
	_go_to(other, 600.0, 300.0)
	check("one of their tools was used for that (%d left)" % Toolbox.uses_of(squad.men), Toolbox.uses_of(squad.men) < uses)
	check("a locked security gate they break open", absf(squad.leader().x - 600.0) < 20.0 and gates.any(func(gate: Gate) -> bool: return not gate.locked))

	var west := Building.place("hall_25_west")
	_shut_in(west, [Gate.new(), Gate.new()])
	squad.sweep.camp_floor = 25
	game.building.posts[25] = true
	squad.sweep.secured[25] = true
	_stand(west, 200.0)
	for man in squad.men:
		man.kit.merge({toolbox = 0, field_kit = 0}, true)
	squad.knocked["apt_2501"] = "no way"
	_go_to(west, 600.0, 200.0)
	print("      %s, Conner %d" % [breach.words(), squad.leader().x])
	check("without tools they ask Reyes for them", breach.needs_tools and (squad.leader().x < 420.0 or squad.leader().x > 760.0))
	squad._go(Squad.Task.CAMP)
	var gone := run(900.0, func() -> bool:
		away()
		return breach.has_tools())
	check("she brings some to the checkpoint within two hours (%d s)" % gone, breach.has_tools())
	check("and then they try what they had given up", not squad.knocked.has("apt_2501"))
	_stand(west, 200.0)
	_go_to(west, 600.0, 300.0)
	check("and cut the gate", absf(squad.leader().x - 600.0) < 20.0)
	var kept: Dictionary = str_to_var(var_to_str(breach.to_save()))
	breach.start_over()
	breach.from_save(kept)
	check("a saved game knows what they opened", breach.known == str_to_var(var_to_str(kept.known)))


## How fast they go: by the time and the floors that are left, and by whom they noticed on their floor.
func _pace() -> void:
	_lands()
	game.clock.hour = 9.0
	var orders := squad.objectives
	var sweep := squad.sweep
	var hall := Building.place("hallway")
	for number: int in Sweep.FLOORS:
		for place: String in Building.HALLS[number]:
			game.place_called(Building.place(place))
	sweep.floors = [26]
	sweep.secured = {26: true}
	sweep._scouted = {25: true, 24: true}
	sweep.engines = {25: "no way", 24: "no way"}
	sweep._round_at = INF
	squad.knocked = {"apt_2601": "nobody"}
	game.building.doors[Building.place("apt_2601")] = 1
	orders.done_at = {26: game.traces.now()}
	game.flight.stay(72.0)
	print("      three days left: ", orders.words())
	check("with three days they have the time to knock twice", not orders.is_hasty() and orders.waits(26) > 1.0 and not _wants("take"))
	game.flight._until = game.traces.now() + 14.0
	game.flight._expected_until = 0.0
	print("      14 hours left: ", orders.words())
	check("with 14 hours for five floors they knock once and move on", orders.is_hasty() and orders.waits(26) == 0.0 and _wants("take"))
	var one := game.alife.add({id = "test_pace", name = "Dana Reed", faction = "survivors", room = "2601", does = "settles", home = "", pack = [], sleeps = [23.0, 5.0], papers = true})
	game.alife._comes(one)
	one.enter(Building.place("hall_26_west"), 500.0)
	squad.men[0].mind.senses.be_told(one.id_of(), Building.place("hall_26_west"), 500.0)
	print("      somebody is there: ", orders.words())
	check("but not while they know of somebody there", orders.waits(26) == Objectives.KNOCKS_AGAIN and not _wants("take"))
	orders.done_at[26] -= Objectives.KNOCKS_AGAIN
	check("for them they knock again", _wants("again"))
	squad.men[0].mind.senses.forget()
	var before := orders.takes
	orders.finishes(25, game.traces.now() - 1.5)
	check("a quick floor makes them expect less of the next", orders.takes < before)
	var kept: Dictionary = str_to_var(var_to_str(orders.to_save()))
	var had := orders.takes
	orders.from_save(kept)
	check("a saved game knows their pace", is_equal_approx(orders.takes, had))


## The Father sleeps on the floor of their outpost, and they find out. Then both go for it, and drive it off or not.
func _raid() -> void:
	_lands()
	for number in [22, 23, 24]:
		for hall: String in Building.HALLS[number]:
			game.place_called(Building.place(hall))
	var sweep := squad.sweep
	var nest: String = mimic.nest
	sweep.floors = [26, 25, 24, 23]
	for number: int in sweep.floors:
		sweep.secured[number] = true
		sweep._scouted[number] = true
		sweep.engines[number] = "no way"
		game.building.posts[number] = true
	sweep._round_at = INF
	mimic.settle()
	mimic.place = nest
	mimic.x = mimic._sleeps_at()
	mimic.state = Mimic.State.SLEEP
	mimic.hunger.level = 0.0
	game.clock.hour = mimic.rests().x + 0.5 # it lies down for hours now
	sweep.camp_floor = 24
	for man in squad.men:
		man.mind.hive.is_told(nest, mimic.x, game.traces.now(), "test")
	check("they know of it, but it is a floor below their outpost", not _wants("hive"))
	sweep.camp_floor = 23
	check("next to their outpost they go for it", _wants("hive") and squad.objectives.choose().what == "hive")
	for man in squad.men:
		man.mind.hive.from_save({})
	check("not when nobody knows", not _wants("hive"))
	squad.men[1].mind.hive.is_told(nest, mimic.x, game.traces.now(), "test")
	check("one of them is enough", _wants("hive"))
	var camp := squad.camp()
	for i in 2:
		squad.men[i].enter(camp.place, camp.x + 50.0 * i)
		squad.men[i].start(Soldier.Does.STANDS)
	sweep._next_at = 0.0
	squad._wary = 0.0
	sweep.plan()
	check("they set out", squad.raid.is_on() and squad.task == Squad.Task.SEARCH and not sweep.solo)
	var kept: Dictionary = str_to_var(var_to_str(squad.raid.to_save()))
	squad.raid.from_save(kept)
	check("a saved game knows that", squad.raid.is_on())
	var saw := {in_there = false, fought = false}
	var last := [""]
	var gone := run(900.0, func() -> bool:
		var now := "%s raid %s, %s %s, it %s %s health %.2f hive %d" % [Squad.Task.keys()[squad.task], squad.raid.is_on(), Building.short(squad.leader().place) if squad.men else "", squad.men.size(), Building.short(mimic.place), Mimic.State.keys()[mimic.state], mimic.health(), mimic.lives_on]
		if now.get_slice(" health", 0) + str(mimic.lives_on) != last[0] and OS.has_environment("TRACE"):
			last[0] = now.get_slice(" health", 0) + str(mimic.lives_on)
			print("        ", now)
		game.alife._lived += STEP # their eyes, which nobody else moves in here
		for man in squad.men:
			man.mind.watch(STEP)
		saw.in_there = saw.in_there or squad.men.any(func(man: Soldier) -> bool: return man.place == nest)
		saw.fought = saw.fought or squad.task == Squad.Task.CONTACT
		return squad.men.size() < 2 or saw.fought and not squad.raid.is_on())
	print("      %d s, in there %s, fought %s, men left %d, it lives on %d now, beaten %s, task %s" % [gone, saw.in_there, saw.fought, squad.men.size(), mimic.lives_on, mimic.is_hurt(), Squad.Task.keys()[squad.task]])
	check("they get in and fight it there", saw.in_there and saw.fought)
	if mimic.nest != nest:
		check("driven off, it lives one floor away", absi(mimic.lives_on - 23) == 1)
		check("they see that the nest is cold", not squad.men.any(func(man: Soldier) -> bool: return man.mind.hive.knows()))
	else:
		check("not beaten, it stays", mimic.lives_on == 23)


func _wants(what: String) -> bool:
	return squad.objectives.all().any(func(one: Dictionary) -> bool: return one.what == what)


func _shut_in(place: String, gates: Array) -> Array:
	for i in 2:
		gates[i].name = "Test%d" % i
		gates[i].position.x = 420.0 + 340.0 * i
		game.place_called(place).add_child(gates[i])
	game.place_called(place)._knows_side_doors = false
	return gates


func _lands() -> void:
	at(7, 9.0)
	away()
	run(900.0, func() -> bool:
		away()
		return squad.task == Squad.Task.CAMP)
	check("the camp stands", squad.task == Squad.Task.CAMP)


func _stand(place: String, x: float) -> void:
	for i in 2:
		squad.men[i].enter(place, x - 50.0 * (1 - i))
		squad.men[i].start(Soldier.Does.STANDS)
	squad.sweep.solo = false


## Both walk there and do nothing else.
func _go_to(place: String, x: float, most: float) -> void:
	squad.task = Squad.Task.SEARCH
	var gone := 0.0
	while gone < most:
		gone += STEP
		game.clock.advance(STEP / 180.0)
		squad.breach.run(STEP)
		squad.radio.update(STEP)
		for man in squad.men:
			man.live(STEP)
		squad._follow(STEP)
		if squad._travel(squad.leader(), place, x, Soldier.WALKS, STEP):
			break
	print("      %.0f s to %s %d: %s %d" % [gone, Building.short(place), x, Building.short(squad.leader().place), squad.leader().x])


## What he is at, in one word.
func at_what(man: Soldier) -> String:
	match man.does:
		Soldier.Does.SLEEPS: return "sleeps"
		Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.READS: return "rests"
		Soldier.Does.WORKS, Soldier.Does.TESTS, Soldier.Does.DRAWS: return "works"
	if squad.task == Squad.Task.POST:
		return "roof"
	var is_home: bool = man.place == squad.camp().place and absf(man.x - squad.camp().x) < 260.0
	if squad.task == Squad.Task.SEARCH and not (squad.sweep.solo and man != squad.leader()):
		if squad.sweep.is_scouting():
			return "scouts" if not squad.sweep._looks_at_floors[0] in squad.sweep.floors else "rounds"
		if squad.sweep._engine:
			return "works"
		if squad._door:
			return "doors"
		return "secures" if squad.sweep._trip and not squad.sweep.secured.has(squad.sweep.floor_now) else "walks"
	if man.does in [Soldier.Does.GUARDS, Soldier.Does.AIMS]:
		return "guards"
	return "idles" if is_home else "walks"


func _days() -> void:
	at(7, 8.0)
	away()
	var began := game.traces.now()
	var told := ""
	var steps := 0
	var by_floor := {}
	var blocked := ""
	while squad.task != Squad.Task.AWAY and game.traces.now() < began + 76.0:
		run(1.0)
		away()
		steps += 1
		for man in squad.men:
			var what := at_what(man)
			var key := man.surname() + " " + what
			spent[key] = spent.get(key, 0.0) + 1.0 / 180.0
			var level := "%d" % squad.rests_on()
			by_floor[level] = by_floor.get(level, {})
			by_floor[level][what] = by_floor[level].get(what, 0.0) + 1.0 / 180.0
		var now := "%s%s %d camp %d %s" % [Squad.Task.keys()[squad.task], " solo" if squad.sweep.solo else "", squad.sweep.floor_now, squad.rests_on(), at_what(squad.leader()) if squad.men else ""]
		if now != told and not at_what(squad.leader()) in ["rests", "works", "walks", "sleeps"]:
			told = now
			print("  %.1f h  %s" % [game.traces.now() - began, now])
		if squad.breach.words() != blocked:
			blocked = squad.breach.words()
			print("  %.1f h     %s" % [game.traces.now() - began, blocked])
		if steps % 300 == 0:
			await get_tree().process_frame
	_tell(began, by_floor)


func _tell(began: float, by_floor: Dictionary) -> void:
	var all := spent.keys()
	all.sort()
	print("  STAYED %.1f h" % (game.traces.now() - began))
	print("  SPENT %s" % ", ".join(all.map(func(key: String) -> String: return "%s %.1f" % [key, spent[key]])))
	for level: String in by_floor:
		print("  WHILE THE CAMP IS ON %s: %s" % [level, ", ".join(by_floor[level].keys().map(func(key: String) -> String: return "%s %.1f" % [key, by_floor[level][key]]))])
	print("  FLOORS secured %s, scouted %s, done %s" % [squad.sweep.secured.keys(), squad.sweep._scouted.keys(), squad.sweep.floors])
	for number: int in Sweep.FLOORS:
		var doors := Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and game.building.floor_of(Building.place(Building.ROOMS[room][1])) == number)
		var how := {}
		for room: String in doors:
			var got: String = squad.knocked.get(room, "never tried")
			how[got] = how.get(got, 0) + 1
		print("  DOORS on %d: %s %s" % [number, how, doors.filter(func(room: String) -> bool: return not squad.knocked.has(room)) if squad.sweep.secured.has(number) else ""])
	print("  engines %s, supplies out of '%s'" % [squad.sweep.engines, squad.supplies.out_of()])
