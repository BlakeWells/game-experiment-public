extends "res://dev/roofway.gd"
## Development only: the visit of the soldiers from beginning to end, with nothing stepped by hand: the clock runs, the
## helicopter lands, and the survivor uses keys. It goes several times as fast. After `--`: a folder for pictures and
## "hall", "home", "flare", "shot" or "mimic".

const FAST := 5.0
var heard_last := ""
var squad: Squad
var began := 0.0
var time := 0.0
var last := ""
var log_of: Array[String] = []
var said := ""
var longest_still := 0.0
var _still := 0.0
var _was := [0.0, 0.0]


func _process(delta: float) -> void:
	time += delta
	if game == null or squad == null:
		return
	var now := "%s james %s@%s conner %s@%s%s" % [Squad.Task.keys()[squad.task], Soldier.Does.keys()[squad._all[0].does], Building.short(squad._all[0].place), Soldier.Does.keys()[squad._all[1].does], Building.short(squad._all[1].place), " rope" if game.building.army_rope else ""]
	if now != last:
		last = now
		if squad.task != Squad.Task.POST:
			log_of.append("%5.0f s  %s" % [time - began, now])
	if game.speech.last != heard_last:
		heard_last = game.speech.last
		log_of.append("%5.0f s      \"%s\"" % [time - began, heard_last])
	if game.thought.text != said:
		said = game.thought.text
		if said:
			log_of.append("%5.0f s      %s" % [time - began, said])
	# Neither of them moves nor does anything one can see.
	var moves := squad.men.any(func(man: Soldier) -> bool: return not man.does in [Soldier.Does.STANDS, Soldier.Does.GUARDS])
	_still = 0.0 if moves or squad.task != Squad.Task.SEARCH or squad.men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.LISTENS) or talk() else _still + delta
	longest_still = maxf(longest_still, _still)


func talk() -> Conversation:
	return Conversation.current(game)


func tap(k: Key) -> void:
	key(k, true)
	await wait(0.15)
	key(k, false)
	await wait(0.15)


## Answers like the person who lives in 2503 does, with the number keys.
func answer(stays := false) -> void:
	var left := 12
	if talk() and talk()._answers.has("I live here."):
		await wait(3.0)
		await tap(KEY_1)
	while talk() and talk()._answers and left > 0:
		left -= 1
		var check_now := squad.last_check
		if check_now == null or check_now.is_done:
			break
		var best := 0
		for i in check_now._options.size():
			var one: Array = check_now._options[i]
			var good: bool = one[1] is String and one[1] == IdentityCheck.CARD or one[1] is String and one[1] == Manifest.HOME or one[1] is String and one[1] == Manifest.ME or one[1] is int and one[1] >= 2
			best = i if good else best
		await wait(3.0)
		await tap(KEY_1 + best)
	if talk() and not stays:
		await wait(2.0)
		await tap(KEY_E)


## Walks to a spot of the place with the keys.
func to(x: float) -> void:
	var left := 30.0
	while absf(game.survivor.world_x - x) > 12.0 and left > 0.0:
		var side := game.survivor.world_x < x
		key(KEY_D, side)
		key(KEY_A, not side)
		Engine.time_scale = FAST if absf(game.survivor.world_x - x) > 160.0 else 1.0 # few pictures a second would carry it past
		await get_tree().process_frame
		left -= get_process_delta_time()
	key(KEY_D, false)
	key(KEY_A, false)
	if absf(game.survivor.world_x - x) < 80.0: # with few pictures a second it overshoots
		await wait(0.3)
		game.survivor.place(x)
	await wait(0.4)
	Engine.time_scale = FAST


func _ready() -> void:
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else "hall"
	SaveGame.file = "user://visit_%s.save" % what
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	Stats.levels.strength = 4 # see RopeStrength
	get_window().unfocusable = true
	await wait(0.6)
	squad = game.squad
	game.clock.day = 7
	game.clock.hour = 7.9
	if what != "flare":
		game.flight.stay(Flight.STAYS)
		game.flight._back_at = game.traces.now() + 0.1
	if what != "mimic":
		game.mimic.comes = false
		game.mimic.state = Mimic.State.AWAY
	began = time
	Engine.time_scale = FAST
	await call("_" + what)
	Engine.time_scale = 1.0
	for line in log_of:
		print("      ", line)
	print("      longest without doing anything: %.0f s" % longest_still)
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


## Until something happens where nobody has to press a key, faster.
func long(what: Callable, seconds: float) -> bool:
	Engine.time_scale = 9.0
	var got: bool = await until(what, seconds)
	Engine.time_scale = FAST
	return got


## They ask for nothing else.
func with_papers() -> void:
	game.inventory.pockets[0] = Item.new("id_card")


func camps() -> bool:
	return squad.task == Squad.Task.CAMP


func _hall() -> void:
	with_papers()
	await go("hall_25_south", 700.0) # not where they would find somebody at once
	check("they land and make their camp on floor 26", await long(camps, 160.0))
	check("the pilot stays with the helicopter", squad.pilot.is_out() and squad.pilot.place == Squad.ROOF)
	await wait(12.0)
	check("they wait there, and knock nowhere below yet", squad.knocked.keys().all(func(room: String) -> bool: return "26" in room) and squad.men[0].place == Building.place("hall_26_north"))
	await go("hall_26_north", 500.0)
	await to(660.0)
	await picture("visit_camp")
	check("they ask on their own", await until(func() -> bool: return talk() != null, 20.0))
	await picture("visit_check")
	await answer(true)
	check("known", squad.is_cleared())
	check("and one can go on talking", talk() != null)
	await tap(KEY_1)
	check("a conversation", talk() != null and talk()._answers.size() >= 4)
	await tap(KEY_ESCAPE)
	check("they go back to their work", await long(func() -> bool: return camps() or squad.task == Squad.Task.SEARCH, 60.0))
	await to(1013.0)
	await picture("visit_rope")
	await tap(KEY_E)
	await wait(1.0)
	check("nobody goes up without a clean test", game.level.scene_file_path == Building.place("hall_26_north") and log_of.any(func(line: String) -> bool: return "without a clean blood test" in line))
	var before := squad.screening.stage
	squad.screening.stage = Screening.Stage.CLEAN
	squad.screening._ready_at = game.traces.now() # just now, or they forget it at once
	await tap(KEY_E)
	check("up the rope", await arrives("roof", 20.0))
	squad.screening.stage = before
	await wait(3.0)
	await to(squad.pilot.x - 50.0)
	check("she knows whom they know", squad.craft_guard.step == CraftGuard.Step.CALM)
	await picture("visit_pilot")
	await to(game.flight.door_x())
	await tap(KEY_E)
	await wait(1.0)
	check("but nobody flies without a test", ended() == null and log_of.any(func(line: String) -> bool: return "without a clean blood test" in line))


func ended() -> Ending:
	for node in game.get_children():
		if node is Ending:
			return node
	return null


## At home: the intercom first, then a call, and a visit with the ID held up to the peephole.
func _home() -> void:
	await go("office_apartment", 1573.0)
	var intercom := game.level.get_node("Intercom") as Intercom
	check("the intercom at home is broken", intercom.broken and intercom.prompt() == "Look at the intercom")
	var bench := game.place_called(Building.place("apt_2504")).get_node("BenchScrap")
	check("what it needs lies on the workbench next door", bench != null)
	check("the camp stands", await long(camps, 160.0))
	check("with the generator of floor 26 running", await long(func() -> bool: return squad.sweep.box_to_mend(26) == null, 60.0) and game.building.is_engine_on(26) and game.building.has_power(Building.place("hall_26_north")))
	await wait(20.0)
	check("nobody comes for a broken one", not squad.knocked.has("office_apartment") and squad._visits == "")
	game.inventory.pockets[1] = Item.new("electric_scrap")
	await intercom.use(game)
	check("repaired", not intercom.broken)
	check("soon they call", await until(func() -> bool: return intercom.call_now != null, 40.0))
	await picture("visit_call")
	await wait(0.5)
	intercom.use(game)
	await wait(0.5)
	check("by voice they ask for the room", talk() != null)
	game.inventory.pockets[0] = Item.new("id_card")
	await answer()
	check("not enough to be known, and first they need a checkpoint on this floor", not squad.is_cleared() and squad.callers.room == "office_apartment" and not squad.callers.is_coming())
	squad.sweep._next_at = game.traces.now() # a full day on 26 is over, and somebody has looked at 25
	squad.sweep._since.erase(26)
	squad.sweep._scouted[25] = true
	squad.sweep.engines[25] = "no way"
	check("they rope down the shaft", await long(func() -> bool: return squad.men[0].place == Building.place("hallway"), 60.0))
	check("the rope hangs there", game.building.shaft_rope)
	check("a table goes up in front of the elevator first", await long(func() -> bool: return game.building.checkpoint, 60.0))
	check("and knock at the door", await long(func() -> bool: return squad._door == "office_apartment" and squad.leader().does == Soldier.Does.LISTENS, 60.0))
	await to(1650.0)
	await tap(KEY_E)
	check("E answers through the door", talk() != null)
	await picture("visit_door")
	await answer()
	await tap(KEY_E)
	check("known", squad.is_cleared())
	check("and go back to their table, not to other doors", await long(func() -> bool: return squad.task == Squad.Task.CHECKPOINT, 60.0))


## Whoever was told to stay at home and is seen again gets shot.
func _shot() -> void:
	game.inventory.lose("id_card")
	await go("office_apartment", 700.0)
	await long(camps, 160.0)
	squad.turn_against("no_id")
	await go("hall_26_north", 420.0)
	Engine.time_scale = 1.0
	game.survivor.place(480.0)
	var before: float = game.needs.levels.health
	check("they open fire on whoever was sent home", await until(func() -> bool:
		_stand_before_them()
		return squad.task == Squad.Task.HOSTILE, 60.0))
	await wait(1.2)
	await picture("visit_fire")
	check("and hit", await until(func() -> bool: return game.needs.levels.health < before - 0.1, 12.0))
	check("a gunshot wound", game.body.injuries.any(func(one: Body.Injury) -> bool: return one.kind == "shot"))
	game.needs.levels.health = 0.2
	check("one can die of it, and wakes up at home", await until(func() -> bool: return game.level.scene_file_path.contains("office_apartment"), 40.0))


## They walk on once they have asked, so whoever wants to be seen goes along.
func _stand_before_them() -> void:
	var man := squad.nearest(game.level.scene_file_path, game.survivor.world_x)
	if man and absf(man.x - game.survivor.world_x) > 260.0:
		game.survivor.place(clampf(man.x + man.facing * 160.0, game.level.walk_from + 20.0, game.level.walk_to - 20.0))


func _flare() -> void:
	with_papers()
	await go("hall_26_west", 500.0)
	await wait(20.0)
	check("without a sign nobody comes", game.flight.state == Flight.State.GONE)
	await go("hall_26_north", 900.0)
	var lit := time
	game.inventory.pockets[1] = Item.new("flare")
	await game.bag_screen.use_carried(game.inventory.pockets, 1)
	check("a real flare brings them", await long(func() -> bool: return squad.task == Squad.Task.CHECK, 200.0))
	print("      %.0f s after it was lit" % (time - lit))
	await picture("visit_flare")
	await until(func() -> bool: return talk() != null, 10.0)
	await answer()
	check("known", squad.is_cleared())
	await tap(KEY_2)
	check("then they wait in their camp", await long(camps, 160.0))
	# On any other floor as well, see dev/callers.
	squad.cleared = {}
	await go("office_apartment", 1200.0)
	(game.level.get_node("Intercom") as Intercom).broken = false
	game.light_flare()
	check("a flare on floor 25 brings them to that door", await until(func() -> bool: return squad._visits == "office_apartment", 40.0))
	check("they knock there", await long(func() -> bool: return squad.leader().does == Soldier.Does.LISTENS and squad._door == "office_apartment", 120.0))


## It hears them come down, and takes the vents up.
func _mimic() -> void:
	await go("office_apartment", 300.0)
	game.survivor.crouching = true
	var mimic := game.mimic
	mimic.comes = false
	mimic.settle()
	mimic.place = Building.place("hall_25_west")
	mimic.x = 400.0
	mimic.state = Mimic.State.ROAM
	var ducts := {}
	var spies := func() -> bool:
		var doing := "%s %s" % [mimic.state, mimic.place]
		if doing != ducts.get("doing", ""):
			ducts.doing = doing
			print("      %.0f s %s in %s %.0f to %s %.0f, soldiers %s %s" % [time, Mimic.State.keys()[mimic.state], Building.short(mimic.place), mimic.x, Building.short(mimic.heard_in), mimic.heard_x, Squad.Task.keys()[squad.task], Building.short(squad.men[0].place)])
		ducts[Building.short(mimic.place)] = true
		return mimic.state == Mimic.State.SPY
	check("as soon as they land it takes the vents and looks at them", await long(spies, 120.0))
	print("      by way of %s, looks into %s, camp %s" % [ducts.keys(), mimic._spot, game.building.camp])
	check("on floor 26", Building.short(mimic.place).begins_with("duct_26"))
	check("they set up all the same", await long(camps, 160.0))
	var met := await long(func() -> bool: return squad.task == Squad.Task.CONTACT, 12.0) # it may lose its patience
	print("      %s in %s, until %.1f now %.1f, moved %s, eyes %.1f" % [Mimic.State.keys()[mimic.state], mimic.place, mimic._spy_until, game.traces.now(), mimic._men_in, mimic._eyes_on])
	check("and it still sits up there, unless it has seen enough", met or mimic._spy_until <= game.traces.now() or mimic.state in [Mimic.State.SPY, Mimic.State.LURE] and Building.is_duct(mimic.place))
	if not met:
		mimic._men_in = Building.place("hall_26_north")
		mimic._men_x = 1000.0
		if mimic.place != Building.place("duct_26"): # it had seen enough and went home
			mimic.settle()
			mimic.place = Building.place("duct_26")
			mimic.x = 360.0
		mimic._spy_until = 0.0
		mimic._come_down(mimic._men_in, mimic._men_x) # hours later
	check("they meet", met or await long(func() -> bool: return squad.task == Squad.Task.CONTACT, 90.0))
	check("a grille hangs open now", met or not game.building.hatches.is_empty())
	var shot := [0, 0]
	var ends := func() -> bool:
		shot[0] = maxi(shot[0], squad._hits)
		shot[1] = maxi(shot[1], squad._flashes)
		return squad.task != Squad.Task.CONTACT
	for turn in 4: # each time they stand and fire. Sooner or later they have to run
		await long(ends, 90.0)
		print("      %s, %d hits, %d flashbangs, %d men, mimic %s in %s" % [Squad.Task.keys()[squad.task], shot[0], shot[1], squad.men.size(), Mimic.State.keys()[mimic.state], Building.short(mimic.place)])
		check("they stood their ground", shot[0] > 3 or shot[1] > 0)
		if squad.task in [Squad.Task.FALL_BACK, Squad.Task.HOLD, Squad.Task.ALONE, Squad.Task.RESCUE]:
			break
		shot.fill(0)
		await wait(12.0)
		mimic.calm = 0.0
		mimic._angry_at_men = 0.0
		mimic.place = Building.place("hall_26_north")
		mimic.x = 350.0
		mimic.state = Mimic.State.ROAM
		if not await long(func() -> bool: return squad.task == Squad.Task.CONTACT, 60.0):
			break
	if squad.task != Squad.Task.CAMP:
		await until(func() -> bool: return squad.men.all(func(man: Soldier) -> bool: return man.place == Squad.ROOF), 90.0)
	check("nobody alive was left behind", squad.men.all(func(man: Soldier) -> bool: return man.place == squad.men[0].place))
	check("and it ends one way or the other", await until(func() -> bool: return squad.task in [Squad.Task.AWAY, Squad.Task.POST, Squad.Task.CAMP, Squad.Task.ALONE], 200.0))
	print("      %s, mimic %s in %s, rope %s" % [Squad.Task.keys()[squad.task], Mimic.State.keys()[mimic.state], mimic.place, game.building.army_rope])
	check("the rope and the camp are gone with them", squad.task in [Squad.Task.CAMP, Squad.Task.ALONE] or not (game.building.army_rope or game.building.camp))
	check("the pilot flew them, when they flew", squad.task != Squad.Task.AWAY or not squad.pilot.is_out())
