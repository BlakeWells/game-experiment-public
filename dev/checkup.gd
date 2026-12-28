extends "res://dev/visit.gd"
## Development only: blood, handcuffs and the way up, the pilot and her helicopter, and dead soldiers. Played with keys
## where a person would, at several times the speed. After `--`: "test", "sick", "stray", "pilot", "steal", "dead",
## "served", "asks" or "show".

func stand_at(x: float, place := "hallway") -> void:
	await go(place, x)
	game.survivor.place(x)
	await wait(0.3)


## The soldiers with their table on floor 25, right away.
func post() -> void:
	Engine.time_scale = FAST
	game.clock.day = 14
	game.clock.hour = 9.0
	squad._last = -1.0
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 20.0
	await wait(0.4)
	squad._go(Squad.Task.CHECKPOINT)
	for i in squad.men.size():
		squad.men[i].enter(Building.place("hallway"), 571.0 + [-60.0, 70.0][i])
		squad.men[i].start(Soldier.Does.STANDS)
	game.building.army_rope = true
	game.building.shaft_rope = true
	game.building.camp = true
	game.building.checkpoint = true
	squad._post_until = game.traces.now() + 5.0


func know_me() -> void:
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
	squad.screening.begin()


## Talks to him and picks the answer with these words.
func ask(man: Soldier, words: String) -> bool:
	if talk() == null:
		man.use(game)
	await wait(0.4)
	if talk() == null:
		print("      no talk: %s at %d, %s, survivor %d" % [man.called, man.x, Squad.Task.keys()[squad.task], game.survivor.world_x])
		return false
	if talk()._answers.has("I'll bring it to you."): # a dog tag comes first, see Teamwork
		talk().pick(talk()._answers.find("I'll bring it to you."))
		await wait(0.3)
		if talk() == null:
			man.use(game)
			await wait(0.4)
	var which: int = talk()._answers.find_custom(func(one: String) -> bool: return words in one)
	if which < 0:
		print("      not among %s" % [talk()._answers])
		return false
	talk().pick(which)
	await wait(0.3)
	return true


## The arm, with E held.
func needle() -> bool:
	if talk():
		talk().close()
	if not await until(func() -> bool: return is_instance_valid(Handwork.current) and Handwork.current is NeedleWork, 6.0):
		return false
	Engine.time_scale = 1.0
	key(KEY_E, true)
	await wait(3.0)
	await picture("needle")
	var done: bool = await until(func() -> bool: return not Handwork.is_going_on(), 30.0)
	key(KEY_E, false)
	Engine.time_scale = FAST
	return done


## Those hours go by.
func hours(many: float) -> void:
	game.clock.advance(many)
	await wait(0.4)




## Rynn is in the camp while Wells searches alone. Both can be asked for the test, and only one has the needle.
func _asks() -> void:
	with_papers()
	game.mimic.comes = false
	await post()
	var james := squad.called("james")
	var conner := squad.called("conner")
	know_me()
	squad.screening.stage = Screening.Stage.NONE # as in a save of before
	game.building.checkpoint = false
	squad._go(Squad.Task.SEARCH)
	squad._doors_left = 3
	squad.sweep.floor_now = 26
	squad.sweep.solo = true
	james.enter(Building.place("hall_26_north"), 700.0)
	conner.enter(Building.place("hall_26_north"), 1000.0)
	await stand_at(1000.0, "hall_26_north")
	game.survivor.place(conner.x)
	check("whoever has no needle can be asked too", await ask(conner, "blood test"))
	print("      %s" % " ".join(talk()._says))
	check("and says who has it and where", "Rynn" in " ".join(talk()._says) and "right here" in " ".join(talk()._says))
	talk().close()
	await wait(0.2)
	print("      %s, %s" % [Squad.Task.keys()[squad.task], squad.way_out()])
	game.survivor.place(james.x - 30.0)
	check("he takes blood while they search", squad.task == Squad.Task.SEARCH and await ask(james, "blood test"))
	check("the needle", await needle() and squad.screening.stage == Screening.Stage.WAITS)
	await hours(Screening.TAKES + 2.5)
	check("they know", await until(func() -> bool: return squad.screening.has_result_for(james), 30.0))
	if game.level.scene_file_path != james.place:
		await go(Building.short(james.place), james.x)
	game.survivor.place(james.x - 30.0)
	check("and tell", await ask(james, "Is it done") and squad.screening.rounds == 1)
	if talk():
		talk().close()
	squad.screening.stage = Screening.Stage.DUE
	squad._go(Squad.Task.RESCUE)
	check("in the middle of something he says when", "as soon as this is over" in squad.needle_at(james))


func _test() -> void:
	with_papers()
	await stand_at(300.0, "office_apartment")
	game.mimic.comes = true
	await post()
	await stand_at(420.0)
	await wait(1.0)
	await picture("post")
	check("they ask who it is", await until(func() -> bool: return talk() != null, 20.0))
	await answer(true)
	check("known, and blood is due", squad.is_cleared() and squad.screening.stage == Screening.Stage.DUE)
	talk().close()
	await until(func() -> bool: return squad.task == Squad.Task.CHECKPOINT, 30.0)
	await to(560.0)
	var james := squad.called("james")
	check("the medic takes it", squad.screening.can_draw(james) and not squad.screening.can_draw(squad.called("conner")))
	check("asked for it", await ask(james, "blood"))
	check("the needle", await needle())
	var test := squad.screening
	check("it takes three hours", test.stage == Screening.Stage.WAITS and is_equal_approx(snappedf(test.left(), 0.1), Screening.TAKES))
	check("the phone knows", game.inventory.find("phone").notes[0][0] == "Blood test")
	await wait(2.0)
	await picture("waits")
	# It comes while the box works.
	await stand_at(1200.0, "office_apartment")
	squad.bring_it()
	var heard := []
	var fight: bool = await until(func() -> bool:
		if game.speech.last and not game.speech.last in heard:
			heard.append(game.speech.last)
		return squad.task == Squad.Task.CONTACT, 150.0)
	check("the monster comes for them", fight)
	var bright := [0.0]
	await until(func() -> bool:
		if game.speech.last and not game.speech.last in heard:
			heard.append(game.speech.last)
		bright[0] = maxf(bright[0], squad._glow.energy)
		return squad._glow.energy > 0.2, 10.0)
	await picture("fight_heard")
	heard.append_array(game.speech.history.map(func(one: Speech.Heard) -> String: return one.words)) # two at once
	print("      glow %.2f, heard %s" % [squad._glow.energy, heard])
	check("the fight is seen under the door and heard through it", bright[0] > 0.1 and heard.any(func(line: String) -> bool: return "Contact" in line or "shouting" in line))
	print("      %s" % [heard])
	await until(func() -> bool: return squad.task in [Squad.Task.CHECKPOINT, Squad.Task.POST, Squad.Task.AWAY, Squad.Task.ALONE], 200.0)
	print("      after the fight: %s, %d men" % [Squad.Task.keys()[squad.task], squad.men.size()])
	game.mimic.comes = false
	game.mimic.state = Mimic.State.AWAY
	if squad.task != Squad.Task.CHECKPOINT or squad.men.size() < 2:
		back()
		if test.stage != Screening.Stage.WAITS: # the sample is lost with them: here it goes on as if they had not died
			squad.test_kit.start_over()
			test.stage = Screening.Stage.WAITS
		await post()
	game.clock.hour = 19.6 - 1.0 # past the hour at which they fly
	squad._last = -1.0
	test._ready_at = game.traces.now() + 1.0
	await hours(1.05)
	check("then it is ready", test.is_ready())
	await hours(1.0)
	check("the helicopter waits past its hour", game.flight.is_landed() and squad.is_out() and game.clock.hour > 20.0)
	await wait(1.0)
	await stand_at(560.0)
	await until(func() -> bool: return squad.task == Squad.Task.CHECKPOINT, 20.0)
	check("clean after one sample", await ask(squad.men[0], "done") and test.is_clean())
	await ask(squad.men[0], "Put them on")
	check("in handcuffs", game.survivor.bound and squad.task == Squad.Task.ESCORT)
	if talk():
		talk().close()
	await _go_up()


func back() -> void:
	squad.men.clear()
	squad.fallen.clear()
	squad._held = null
	for man in squad._all:
		man.does = Soldier.Does.ABOARD
		man.needs.levels.health = 1.0
		squad.men.append(man)


func _go_up() -> void:
	Stats.levels.strength = 1 # whoever is pulled needs none
	await wait(2.0)
	await picture("cuffed")
	check("nothing else can be used", not squad.escort.cuffs.allows(game.level.get_node("InSuitcase")))
	await to(700.0)
	await to(571.0)
	await picture("cuffed_walk")
	check("the first one climbs ahead", await until(func() -> bool: return squad.men[0].place == Building.place("hall_26_north"), 30.0))
	await tap(KEY_E)
	check("pulled up the shaft", await arrives("hall_26_north", 40.0))
	await to(900.0)
	await picture("cuffed_26")
	await to(1005.0)
	check("he is up on the roof first", await until(func() -> bool: return squad.men[0].place == Squad.ROOF, 30.0))
	await tap(KEY_E)
	check("up at the window", await arrives("roof", 40.0))
	await to(1500.0)
	check("both are with them", await until(func() -> bool: return squad.men.all(func(man: Soldier) -> bool: return man.place == Squad.ROOF), 20.0))
	await picture("cuffed_roof")
	await to(2004.0)
	await wait(1.0)
	await picture("cuffed_board")
	game._chosen = game.level.get_node("LookHelicopter") if game.level.has_node("LookHelicopter") else game._chosen
	for node in game.level.get_children():
		if node is Helicopter:
			node.use(game)
	await wait(6.0)
	check("they fly", ended() != null and "cuffs" in ended()._lines[0])
	await picture("flown")


## Caught once, and nobody said a word about it.
func _sick() -> void:
	with_papers()
	await stand_at(420.0)
	game.mimic.caught.emit()
	check("caught is infected", squad.screening.infected)
	game.survivor.let_go()
	await post()
	know_me()
	await to(560.0)
	var james := squad.called("james")
	await ask(james, "blood")
	check("he looks at the wound", talk() != null and "marks" in " ".join(talk()._says))
	await wait(1.0)
	await picture("wound")
	check("the needle", await needle())
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	squad.screening.infected = false
	squad.from_save(kept.squad)
	check("saved and back", squad.screening.infected and squad.screening.stage == Screening.Stage.WAITS and game.building.checkpoint and squad.task == Squad.Task.CHECKPOINT)
	game.survivor.place(760.0)
	await hours(Screening.TAKES + 0.05)
	await wait(0.6)
	Engine.time_scale = 1.0
	check("they stop talking", await until(func() -> bool: return squad.screening.stage == Screening.Stage.POSITIVE, 10.0))
	await wait(1.0)
	await picture("positive")
	check("and shoot", await until(func() -> bool: return squad.outlaw == "infected" and squad.task == Squad.Task.HOSTILE, 8.0))
	game.needs.levels.health = 0.3
	Engine.time_scale = FAST
	check("that is one end of it", await until(func() -> bool: return ended() != null, 30.0))


func _stray() -> void:
	with_papers()
	await stand_at(560.0)
	await post()
	know_me()
	squad.screening.stage = Screening.Stage.CLEAN
	squad.screening._ready_at = game.traces.now()
	check("one can say no", await ask(squad.men[0], "Let's go") and await ask(squad.men[0], "No."))
	check("and stay", not game.survivor.bound)
	talk().close()
	await wait(2.0)
	await to(squad.men[0].x - 60.0)
	check("asked again", await ask(squad.men[0], "Let's go") and await ask(squad.men[0], "Put them on"))
	if talk():
		talk().close()
	check("cuffed", game.survivor.bound)
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	squad.from_save(kept.squad)
	check("saved with the cuffs on", game.survivor.bound and squad.screening.is_clean())
	squad._go(Squad.Task.ESCORT)
	Engine.time_scale = 1.0
	key(KEY_D, true)
	var warned: bool = await until(func() -> bool: return squad.escort._warned > 0, 12.0)
	key(KEY_D, false)
	check("whoever strays is told", warned and squad.task == Squad.Task.ESCORT)
	await picture("strays")
	key(KEY_D, true)
	check("and after that shot at", await until(func() -> bool: return squad.outlaw == "runaway" and squad.task == Squad.Task.HOSTILE, 30.0))
	key(KEY_D, false)
	await go("apt_2504", 700.0)
	await wait(0.5)
	check("the cuffs are still on", squad.escort.cuffs.is_known())
	game.inventory.pockets[1] = Item.new("lockpick")
	squad.escort.cuffs.use(game)
	await wait(0.3)
	key(KEY_E, true)
	await wait(1.5)
	await picture("cuffs_open")
	await until(func() -> bool: return not game.survivor.bound, 20.0)
	key(KEY_E, false)
	check("and can be worked open", not game.survivor.bound)


func _alone_up_there(hour: float) -> void:
	game.clock.day = 7 # they stay through that night
	game.clock.hour = hour
	squad._last = -1.0
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 20.0
	game.flight.hold(900.0)
	await wait(0.4)
	squad._go(Squad.Task.CAMP)
	game.building.army_rope = true
	game.building.camp = true
	for i in 2:
		squad.men[i].enter(Building.place("hall_26_north"), 1030.0 + i * 40.0)
		squad.men[i].start(Soldier.Does.STANDS)
	squad.craft_guard.start_over()


func _pilot() -> void:
	with_papers()
	# The way up along the outside.
	await stand_at(300.0, "escape_26")
	var ladder := game.level.get_node("RoofLadder") as RoofLadder
	await wait(0.4)
	await picture("ladder_up")
	check("the last ladder is folded up", ladder.prompt() == "Pull the ladder down" and game.building._is_chained(game.building.way_to(Building.place("escape_26"), Building.place("site_north")), Building.place("escape_26")))
	await ladder.use(game)
	await wait(1.5)
	await picture("ladder_down")
	check("then it hangs there", game.building.ladder_down and ladder.prompt() == "Climb up to the site")
	await _alone_up_there(11.0)
	ladder.use(game)
	check("and leads to the construction site", await arrives("site_north", 30.0))
	await picture("ladder_roof")
	# In the open.
	var guard := squad.craft_guard
	squad.pilot.enter(Squad.ROOF, 1800.0)
	squad.pilot.facing = -1.0
	await stand_at(1100.0, "roof")
	Engine.time_scale = 1.0
	await wait(0.5)
	var before: float = game.needs.levels.health
	var first := [CraftGuard.Step.CALM]
	var listens := func() -> void:
		if first[0] == CraftGuard.Step.CALM:
			first[0] = guard.step
	get_tree().process_frame.connect(listens)
	await to(1400.0)
	Engine.time_scale = 1.0
	check("she yells first", await until(func() -> bool: return first[0] == CraftGuard.Step.STOP, 8.0))
	get_tree().process_frame.disconnect(listens)
	await picture("yells")
	print("      %s, health %.2f of %.2f" % [CraftGuard.Step.keys()[guard.step], game.needs.levels.health, before])
	check("then she warns", await until(func() -> bool: return guard.step == CraftGuard.Step.LAST, 14.0) and game.needs.levels.health >= before - 0.02)
	await picture("warns")
	await to(1100.0)
	Engine.time_scale = FAST
	await wait(12.0)
	check("whoever turns round is left alone", guard.step != CraftGuard.Step.FIRE and game.needs.levels.health >= before - 0.02)
	game.survivor.place(1560.0)
	Engine.time_scale = 1.0
	check("whoever does not is shot at", await until(func() -> bool: return guard.step == CraftGuard.Step.FIRE, 16.0))
	game.survivor.place(1650.0)
	check("and hit", await until(func() -> bool: return game.needs.levels.health < before - 0.1, 20.0))
	# Her day, without the two trips down: those are in dev/supply_runs.
	squad.supplies._went = 9999
	game.resume(Building.place("office_apartment"), 500.0)
	guard.start_over()
	Engine.time_scale = FAST
	var did := {}
	squad.pilot._to_break = 8.0
	squad.pilot.needs.levels.food = 0.66
	for i in 220:
		game.clock.advance(0.055)
		await wait(0.24)
		did[squad.pilot.does] = did.get(squad.pilot.does, 0) + 1
	print("      at %.1f h, %s, has %s" % [game.clock.hour, squad.pilot.needs.levels, squad.pilot.kit])
	print("      %s" % [did.keys().map(func(does: int) -> String: return "%s %d" % [Soldier.Does.keys()[does].to_lower(), did[does]])])
	check("she eats, drinks, rests, sleeps and stands guard", [Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.READS, Soldier.Does.SLEEPS, Soldier.Does.GUARDS].all(func(does: int) -> bool: return did.has(does)))
	check("without going far", absf(squad.pilot.x - 2010.0) < 330.0)


func _steal() -> void:
	with_papers()
	await stand_at(1200.0, "roof")
	await _alone_up_there(23.5)
	var pilot := squad.pilot
	pilot.enter(Squad.ROOF, 2010.0 + Pilot.SLEEPS_AT)
	pilot.start(Soldier.Does.SLEEPS)
	squad.craft_guard.start_over()
	game.inventory.pockets[1] = Item.new("crowbar")
	game.survivor.place(1700.0)
	await wait(0.5)
	key(KEY_CTRL, true)
	await to(pilot.x - 44.0)
	key(KEY_CTRL, false)
	check("sneaking does not wake her", pilot.does == Soldier.Does.SLEEPS)
	await picture("asleep")
	check("with a crowbar one can hit her", pilot.second_prompt() == "Hit her")
	pilot.second_use(game)
	await wait(2.0)
	check("she is down, not dead", pilot.does == Soldier.Does.DOWN and not pilot.can_fly())
	await picture("down")
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	squad.from_save(kept.squad)
	await wait(0.3)
	check("saved like that", pilot.does == Soldier.Does.DOWN and squad.craft_guard._alarm > 0.0)
	for man in squad.men: # both on their feet below, whatever the hour
		man.start(Soldier.Does.STANDS)
	Engine.time_scale = 9.0
	check("the others miss her, and come up", await until(func() -> bool: return squad.outlaw == "pilot", 140.0) and await until(func() -> bool: return squad.men.any(func(man: Soldier) -> bool: return man.place == Squad.ROOF), 60.0))
	Engine.time_scale = 1.0
	await wait(3.0)
	await picture("they_come")
	game.needs.levels.health = 1.0
	squad.outlaw = ""
	squad._go(Squad.Task.CAMP)
	for i in 2:
		squad.men[i].enter(Building.place("hall_26_north"), 1030.0 + i * 40.0)
		squad.men[i].start(Soldier.Does.STANDS)
	Careers.chosen = "office"
	game.survivor.place(2004.0)
	await wait(0.6)
	var craft: Helicopter
	for node in game.level.get_children():
		craft = node if node is Helicopter else craft
	check("nobody guards it", craft.prompt() == "Take the helicopter")
	craft.use(game)
	await wait(0.5)
	check("there are switches", Handwork.current is StartWork)
	key(KEY_E, true)
	await wait(4.0)
	await picture("switches")
	await until(func() -> bool: return game.get_children().any(func(node: Node) -> bool: return node is StolenFlight), 30.0)
	key(KEY_E, false)
	await wait(4.6)
	await picture("stolen_up")
	await wait(4.4)
	await picture("stolen_falls")
	await wait(2.6)
	await picture("stolen_glow")
	check("nobody has taught them", await until(func() -> bool: return ended() != null, 20.0) and "turned over" in ended()._lines[0])
	ended().free()
	Careers.chosen = "pilot"
	for node in game.get_children():
		if node is StolenFlight:
			node.free()
	StolenFlight.begin(game, Careers.can_fly())
	await wait(8.0)
	await picture("stolen_away")
	check("a pilot flies away", await until(func() -> bool: return ended() != null, 20.0) and "forgotten" in ended()._lines[0])
	Careers.chosen = Careers.DEFAULT


## From the body to one of the others.
func _bring_kit(body: Corpse, to_whom: Soldier) -> bool:
	var slot: int = body.items.find_custom(func(item: Item) -> bool: return item != null and item.id == TestKit.ITEM)
	if slot < 0 or not game.inventory.take(body.items, slot) or not to_whom.has_test_kit():
		return false
	to_whom.take_test_kit()
	return true


func _dead() -> void:
	with_papers()
	await stand_at(560.0)
	await post()
	know_me()
	await wait(0.5)
	var james := squad.called("james")
	var x := james.x
	squad._lose(james)
	await until(func() -> bool: return not james.is_out(), 5.0) # he falls first
	check("one of them is dead", squad.men.size() == 1 and not james.is_out() and squad.everybody().size() == 3)
	var body: Corpse = game.carrion.called("fallen:james").body
	check("he lies there, and the thing can eat him", body.position.distance_to(Vector2(x, body.position.y)) < 60.0 and game.carrion.food().any(func(one: Carrion.Remains) -> bool: return one.body == body))
	check("his gun is on him", body.items.any(func(item: Item) -> bool: return item != null and item.id == "p12") and body.items.any(func(item: Item) -> bool: return item != null and item.id == "flashbang"))
	await picture("dead_james")
	var conner := squad.called("conner")
	check("the other one goes on, but the only kit lies with the medic", conner.is_the_last() and not squad.screening.can_draw(conner))
	check("he can have it back", _bring_kit(body, conner) and squad.screening.can_draw(conner))
	conner.use(game)
	await wait(1.0)
	await picture("alone")
	await ask(conner, "blood")
	check("he does the test", await needle() and squad.screening.stage == Screening.Stage.WAITS)
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	squad.from_save(kept.squad)
	check("dead in a saved game as well", squad.men.size() == 1 and not squad._all[0].is_out() and squad.men[0].look == "conner")
	SaveGame.apply(game, kept)
	await wait(0.6)
	var again: Carrion.Remains = game.carrion.called("fallen:james")
	check("his body lies there after loading, with his gun", again != null and again.body != null and again.body.items.any(func(item: Item) -> bool: return item != null and item.id == "p12") and game.building.checkpoint)
	# A game from before all this: none of the new words in it.
	var old: Dictionary = bytes_to_var(var_to_bytes(kept))
	for word: String in ["checkpoint", "ladder_down"]:
		old.erase(word)
	for word: String in ["screening", "escort", "supplied", "outlaw", "fallen", "craft", "post_until", "alone_until", "checkpoint"]:
		old.squad.erase(word)
	SaveGame.apply(game, old)
	await wait(0.6)
	check("an old game loads, with both of them", squad.men.size() == 2 and squad.screening.stage == Screening.Stage.NONE and not game.building.checkpoint and not game.survivor.bound)
	SaveGame.apply(game, kept)
	await wait(0.6)
	squad._lose(squad.men[0])
	await wait(0.6)
	check("both dead: the pilot waits", squad.men.is_empty() and squad.task == Squad.Task.ALONE and squad.pilot.is_out())
	await until(func() -> bool: return game.carrion.called("fallen:conner") != null or squad.test_kit.is_on_table(25), 5.0)
	if squad.test_kit.is_on_table(25): # the box was still at work
		check("anybody can take the kit from the table then", squad.test_kit.can_be_taken(25))
		squad.test_kit.take_from_table()
		squad.pilot.take_test_kit()
	else:
		_bring_kit(game.carrion.called("fallen:conner").body, squad.pilot)
	check("and could do the test", await until(func() -> bool: return squad.screening.can_draw(squad.pilot), 5.0))
	await stand_at(1200.0, "roof")
	await picture("pilot_alone")
	squad._alone_until = game.traces.now()
	Engine.time_scale = FAST
	check("then she leaves", await until(func() -> bool: return squad.task == Squad.Task.AWAY, 40.0))
	game.clock.day = 28
	game.clock.hour = 10.0
	squad._last = -1.0
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	await until(func() -> bool: return squad.is_out(), 40.0)
	check("on day 28 only she comes back", squad.task == Squad.Task.ALONE and squad.men.is_empty() and squad.pilot.is_out())


## Only for pictures: the fight at the elevator, from a few steps away and from behind the door.
func _show() -> void:
	with_papers()
	game.blackout.happened = true
	await stand_at(250.0)
	await post()
	know_me()
	var mimic := game.mimic
	mimic.settle()
	mimic.place = Building.place("hallway")
	mimic.x = 1150.0
	mimic.state = Mimic.State.ROAM
	mimic._come_down(mimic.place, 600.0)
	game.survivor.place(480.0)
	Engine.time_scale = 1.0
	check("a fight right here", await until(func() -> bool: return squad.task == Squad.Task.CONTACT, 60.0))
	for i in 10:
		await until(func() -> bool: return squad.men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.SHOOTS and man._for < 0.1), 6.0)
		await picture("fight_%d" % i)
		await wait(1.0)


func _served() -> void:
	Careers.chosen = "soldier"
	with_papers()
	await stand_at(560.0)
	await post()
	know_me()
	var james := squad.called("james")
	check("other things to say", await ask(james, "wore a uniform"))
	check("supplies, once", await ask(james, "one of yours") and squad.has_supplied and not james.can_supply())
	await wait(0.5)
	talk().close()
	await wait(0.3)
	await picture("supplies")
	check("they lie there", get_tree().get_nodes_in_group("heaps").any(func(heap: Stash) -> bool: return heap.items.any(func(item: Item) -> bool: return item != null and item.id == "filter")))
	await ask(james, "blood")
	await needle()
	await hours(Screening.TAKES + 0.05)
	await ask(squad.men[0], "done")
	check("clean after one", squad.screening.is_clean())
	Careers.chosen = Careers.DEFAULT
