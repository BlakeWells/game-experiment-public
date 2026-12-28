extends "res://dev/residents_saved.gd"
## Development only: how the soldiers get to the survivor, see Callers, Pickup and ServiceCheck. The survivor is in a flat on
## floor 21. After `--`: a part to run only that, or a folder for pictures.

const WAYS := ["flare", "night", "away", "no_answer", "asks_to_wait", "comes_then", "number", "rope", "shaft", "sleeps", "blocked", "who_has_one", "saved"]
const ROOM := "apt_2106"

var home := Building.place(ROOM)


func _parts() -> Array:
	return WAYS


func _ready_up(career := "office", at := ROOM) -> void:
	Careers.chosen = career
	_set_up()
	for other in alife.people:
		other.queue_free()
	alife.people.clear()
	alife.bands.clear()
	squad.callers.forget()
	squad.pickup.step = Pickup.Step.NONE
	squad.detention.step = Detention.Step.NONE
	squad.detention.knows_face = false
	squad.distrusts_until = 0.0
	squad._visits = ""
	squad.outlaw = ""
	squad.screening.infected = false
	squad.knocked.clear()
	squad.sweep.start_over()
	squad.sweep.secured = {27: true, 26: true}
	squad.sweep.floors = [26]
	squad.sweep._next_at = INF
	game.building.rope_work = 10.0
	game.building.posts.clear()
	game.building.shaft_rope = false
	game._dying = false
	game.inventory.pockets.fill(null)
	game.inventory.pockets[0] = Item.new("id_card")
	if Careers.has_military_id():
		game.inventory.pockets[1] = Item.new("military_id")
	squad._generator().running = true
	game.factions.event("sealed_door").is_running = true
	game.balcony_of = at
	_be(at, 700.0)
	for node in game.level.get_children():
		if node is Intercom:
			node.broken = false
			node.volume = 2


## The survivor is there at once.
func _be(short: String, x: float) -> void:
	game.resume(Building.place(short), x)
	game.survivor.crouching = false


func talk() -> Conversation:
	return Conversation.current(game)


func _says() -> String:
	return " ".join(talk()._says) if talk() else ""


## Picks what a person in the right would say, until the talk is over.
func _answers(military := false) -> void:
	for i in 14:
		if talk() == null or talk()._answers.is_empty():
			break
		var which := 0
		var service := talk()._next.get_object()
		var check := squad.last_check
		if military and ServiceCheck.first_words() in talk()._answers:
			which = talk()._answers.find(ServiceCheck.first_words())
		elif military and "digits" in _says():
			which = talk()._answers.find(ServiceCheck._spoken(Careers.service_number()))
		elif check and not check.is_done and not "I live here." in talk()._answers:
			for k in check._options.size():
				var one: Variant = check._options[k][1]
				if one is String and one in [IdentityCheck.CARD, Manifest.HOME, Manifest.ME] or one is int and one >= 2:
					which = k
		elif check and check.is_done:
			which = talk()._answers.size() - 1
		talk().pick(which)
		if OS.has_environment("DBG"):
			print("      > ", _says(), " ", service)
	if talk():
		talk().close()


## On the balcony of that flat.
func _lights_flare() -> void:
	game.factions._on_flare(Game.BALCONY, 300.0)


func _calls_them(military := false) -> void:
	var at := VoiceCall.near(game)
	check("the intercom works", at != null and at.reaches_army(game))
	if at:
		at.call_army(game)
		_answers(military)


func _is_at_door() -> bool:
	return conner.place == Building.place(Building.ROOMS[ROOM][1]) and absf(conner.x - Building.ROOMS[ROOM][2]) < 90.0


## They knock, and the ID is held up.
func _opens() -> void:
	goes(8.0, func() -> bool: return squad._door == ROOM and squad.leader().does == Soldier.Does.LISTENS)
	squad._answered_through_door(game.survivor)
	_answers()


## Goes wherever the one in front has gone, until they are there.
func _follows_them(seconds: float, there: Callable) -> bool:
	var gone := 0.0
	while gone < seconds and squad.task == Squad.Task.ESCORT:
		goes(1.0)
		gone += 1.0
		if OS.has_environment("DBG"):
			print("    %3d  %s %d | %s %d %s | %s %d %s | %s" % [gone, Building.short(game.level.scene_file_path), game.survivor.world_x, Building.short(james.place), james.x, Soldier.Does.keys()[james.does], Building.short(conner.place), conner.x, Soldier.Does.keys()[conner.does], game.speech.last])
		if there.call():
			return true
		var here := game.level.scene_file_path
		var goal := squad.pickup._goal()
		if here == goal[0]:
			_be(Building.short(here), move_toward(game.survivor.world_x, goal[1], 130.0))
			continue
		squad.goes_into = here
		var way := squad.pickup._way_from([here, game.survivor.world_x], goal)
		squad.goes_into = ""
		if way.is_empty():
			continue
		if absf(game.survivor.world_x - way[1]) > 70.0:
			_be(Building.short(here), move_toward(game.survivor.world_x, way[1], 130.0))
		elif Building.home_of(Building.short(here)) == ROOM or squad.pickup._team()[0].place == way[0] and squad.pickup._team()[0].does != Soldier.Does.LANDS or not squad._is_rope(way[0], here):
			_be(Building.short(way[0]), way[2])
	print("      now in %s, %s, pickup %s, cleared %s" % [Building.short(game.level.scene_file_path), Squad.Task.keys()[squad.task], squad.pickup.is_on(), squad.is_cleared()])
	return there.call()


func _flare() -> void:
	_ready_up()
	check("floor 21 has no checkpoint", not squad.callers.covers(21))
	_lights_flare()
	check("they know which flat that was", squad.callers.room == ROOM and squad.callers.how == Callers.How.FLARE)
	check("they set out at once, both", goes(6.0, func() -> bool: return squad.callers.is_coming()) and not squad.sweep.solo)
	var took := 0.0
	while took < 400.0 and not _is_at_door():
		goes(1.0)
		took += 1.0
	print("      %d s to the door, %s" % [took, squad.callers.words()])
	check("and get to that door on 21", _is_at_door())
	check("by the elevator shaft", game.building.shaft_rope and game.building.shaft_low == 21)
	_opens()
	check("the ID is good", squad.is_cleared())
	check("they take the survivor along", goes(20.0, func() -> bool: return squad.pickup.is_on()) and not squad.pickup.hurries and not squad.escort.cuffs.is_on)
	check("up to their camp on 26", _follows_them(400.0, func() -> bool: return not squad.pickup.is_on()) and game.level.scene_file_path == squad.camp().place)
	check("where they go on with their work", squad.task == Squad.Task.CAMP and squad.callers.room == "")
	check("and want blood, like from everybody", squad.screening.wants_blood())


func _night() -> void:
	_ready_up()
	game.clock.hour = 3.0
	for man: Soldier in squad.men:
		man.needs.levels.rest = 0.5
	goes(60.0, func() -> bool: return squad.men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.SLEEPS))
	check("one of them sleeps", squad.men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.SLEEPS))
	_lights_flare()
	check("they come at night as well", goes(400.0, _is_at_door))
	game.clock.hour = 12.0


## A flare while nobody is in the building.
func _away() -> void:
	_ready_up()
	squad._go(Squad.Task.AWAY)
	game.building.camp = false
	game.flight._go(Flight.State.GONE)
	game.flight._until = 0.0
	game.flight._expected_until = 0.0
	game.clock.day = 5
	_lights_flare()
	goes(10.0)
	check("it calls them back, on a day without flights", squad.callers.room == ROOM and squad.task == Squad.Task.AWAY and not game.clock.day in Evacuation.DAYS and game.flight.is_called())
	check("and it takes a day, for two of them", absf(game.flight._back_at - game.traces.now() - 24.0) < 0.2 and game.flight.team == 2)
	game.flight._until = 0.0
	game.flight._not_before = game.traces.now() + 1.0
	goes(5.0)
	check("they lost somebody today: not at once", not game.flight.is_called())
	squad.callers.is_wanted = true
	game.flight._not_before = 0.0
	goes(5.0)
	check("but then, without a second flare", game.flight.is_called())
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._go(Flight.State.LANDED)
	squad.leaves_for_good = true
	check("back again, they set up their camp", goes(500.0, func() -> bool: return squad.is_out() and game.building.camp))
	check("and go there before anything else", goes(60.0, func() -> bool: return squad.callers.is_coming()))
	check("down to 21", goes(500.0, _is_at_door))


func _no_answer() -> void:
	_ready_up()
	_lights_flare()
	goes(400.0, _is_at_door)
	_be("hall_24_south", 500.0)
	check("nobody opens, so they leave", goes(200.0, func() -> bool: return not squad.callers.is_coming()))
	check("and try again later", squad.callers.room == ROOM and squad.callers._next_at > game.traces.now())


func _asks_to_wait() -> void:
	_ready_up()
	var at := VoiceCall.near(game)
	at.call_army(game)
	check("they answer", talk() != null)
	_answers()
	check("they have the name down, and ask for time", squad.callers.room == ROOM and squad.callers.how == Callers.How.INTERCOM)
	check("five floors, five days", squad.callers.floors_left(21) == 5 and "5 days" in (game.factions.event("sealed_door") as SealedDoorEvent)._wait_words(21))
	goes(40.0)
	check("they go on as before", squad.task == Squad.Task.CAMP and squad._visits == "")
	at.call_army(game)
	check("whoever calls again hears the same, without questions", talk() == null and squad.callers.room == ROOM)


func _comes_then() -> void:
	_ready_up()
	squad.callers.waits_for(ROOM)
	for number: int in [25, 24, 23, 22, 21]:
		squad.sweep.secured[number] = true
	game.building.posts[21] = true
	squad.sweep.camp_floor = 21
	var hall: Array = Checkpoint.of(21)
	james.enter(hall[0], hall[1])
	conner.enter(hall[0], hall[1] + 60.0)
	check("with a checkpoint on 21 that door is next", goes(10.0, func() -> bool: return squad._visits == ROOM))
	check("Wells goes, Rynn stays", goes(200.0, _is_at_door) and squad.sweep.solo and james.place == hall[0])
	_opens()
	check("then it is as always: to their table", squad.is_cleared() and goes(30.0) and not squad.pickup.is_on() and squad.callers.room == "")
	at_call_again()


func at_call_again() -> void:
	var at := VoiceCall.near(game)
	at.call_army(game)
	check("known by now, they are told where the table is", talk() == null)


func _number() -> void:
	_ready_up("soldier")
	var step := ServiceCheck.new(game, ROOM)
	var got := step.step(-1)
	check("they want the number", got.answers.size() == 4)
	var wrong := step._options.find_custom(func(one: Array) -> bool: return one[1] == "wrong")
	check("a wrong one is forgiven once", "Once more" in step.step(wrong).says and squad.callers.room == "")
	wrong = step._options.find_custom(func(one: Array) -> bool: return one[1] == "wrong")
	step.step(wrong)
	check("not twice", squad.callers.room == "" and squad.distrusts_until > game.traces.now())
	game.inventory.lose("military_id")
	step = ServiceCheck.new(game, ROOM)
	check("without the card there is nothing to read", step.step(-1).answers.size() == 1)
	step.step(0)
	check("and nobody rushes", squad.callers.room == "")


func _rope() -> void:
	_ready_up("pilot")
	_calls_them(true)
	check("the pilot is one of theirs", squad.callers.rushes() and squad.callers.room == ROOM)
	check("they go at once, both", goes(6.0, func() -> bool: return squad.callers.is_coming()) and not squad.sweep.solo)
	check("by the rope outside, from floor 26", squad.callers.by_rope)
	var took := 0.0
	while took < 120.0 and not (conner.place == home and james.place == home):
		goes(0.5)
		took += 0.5
		if folder and conner.place == home:
			break
	print("      %d s to the flat" % took)
	check("in through the balcony", conner.place == home and took < 90.0)
	await _picture("callers_balcony")
	check("they want to see the ID", goes(30.0, func() -> bool: return talk() != null))
	_answers()
	check("the military one was shown", squad.is_cleared() and squad.last_check.is_military)
	check("no quick test at the door, for nobody", goes(30.0, func() -> bool: return squad.pickup.step == Pickup.Step.WALKS) and not Handwork.is_going_on() and not squad.pickup._goes_up())
	check("and to their table, for the test", _follows_them(500.0, func() -> bool: return not squad.pickup.is_on()) and game.level.scene_file_path == squad.camp().place and squad.is_cleared() and not squad.screening.is_clean() and not squad.escort.cuffs.is_on)


func _picture(called: String) -> void:
	if folder:
		for i in 40:
			for man: Soldier in [james, conner]:
				man.show_himself(1.0 / 60.0)
			await get_tree().process_frame
		await picture(called)


func _shaft() -> void:
	_ready_up("soldier")
	for number: int in [25, 24, 23]:
		squad.sweep.secured[number] = true
		game.building.posts[number] = true
	squad.sweep.camp_floor = 23
	var hall: Array = Checkpoint.of(23)
	james.enter(hall[0], hall[1])
	conner.enter(hall[0], hall[1] + 60.0)
	_calls_them(true)
	check("from floor 23 they take the elevator shaft", goes(6.0, func() -> bool: return squad.callers.is_coming()) and not squad.callers.by_rope)
	var took := 0.0
	while took < 200.0 and not _is_at_door():
		goes(1.0)
		took += 1.0
	print("      %d s to the door" % took)
	check("and are there soon", _is_at_door() and took < 90.0)
	_opens()
	check("then to their table, like everybody", squad.is_cleared() and goes(20.0, func() -> bool: return squad.pickup.step == Pickup.Step.WALKS) and squad.pickup._goal()[0] == hall[0])


## Asleep after the flare: they stand at the door by then.
func _sleeps() -> void:
	_ready_up()
	_lights_flare()
	squad._last = game.traces.now()
	game.clock.advance(6.0)
	squad._process(STEP)
	print("      ", squad.callers.words(), " ", Squad.Task.keys()[squad.task], " ", squad._visits, " ", conner.place)
	check("after six hours of sleep they knock", _is_at_door() and squad.callers.is_coming() and goes(20.0, func() -> bool: return conner.does == Soldier.Does.KNOCKS or squad.leader().does == Soldier.Does.LISTENS))
	_ready_up()
	squad.callers.waits_for(ROOM)
	squad._last = game.traces.now()
	game.clock.advance(6.0)
	squad._process(STEP)
	check("a call does not bring them there sooner", squad._visits == "" and squad.callers.room == ROOM)


## The hall is blocked: they come from outside.
func _blocked() -> void:
	_ready_up()
	_lights_flare()
	goes(6.0, func() -> bool: return squad.callers.is_coming())
	check("without a way through the halls there is the rope", squad.callers.finds_way_round() and squad.callers.by_rope)
	check("in by the balcony", goes(200.0, func() -> bool: return conner.place == home))
	check("face to face", goes(30.0, func() -> bool: return talk() != null))
	_answers()
	check("and along with them", squad.is_cleared() and goes(30.0, func() -> bool: return squad.pickup.is_on()))


func _who_has_one() -> void:
	for career: String in Careers.PLAYED:
		Careers.chosen = career
		check("%s: %s" % [career, "a military ID" if career in ["pilot", "soldier"] else "none"], Careers.has_military_id() == (career in ["pilot", "soldier"]))
	Careers.chosen = "soldier"
	check("it lies at home with the other one", Flats.gear_in(Flats.HOME).any(func(one: Array) -> bool: return one[2] == "military_id") if Flats.where.get(Flats.HOME, "") in FlatTable.ALL else true)
	check("ten digits, always the same", Careers.service_number().length() == 10 and Careers.service_number() == Careers.service_number())
	Careers.chosen = "office"


func _saved() -> void:
	_ready_up("pilot")
	squad.callers.rushes_to(ROOM)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(squad.callers.to_save()))
	squad.callers.forget()
	squad.callers.from_save(kept)
	check("a saved game keeps who called and how", squad.callers.room == ROOM and squad.callers.rushes())
	squad.pickup.step = Pickup.Step.WALKS
	squad.pickup.hurries = true
	kept = squad.pickup.to_save()
	squad.callers.forget()
	squad.pickup.from_save(kept)
	check("and that they were on the way out", squad.callers.is_met and squad.callers.rushes() and not squad.pickup.is_on())
	_ready_up()
