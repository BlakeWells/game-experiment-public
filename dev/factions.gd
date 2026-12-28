extends "res://dev/soldiers.gd"
## Development only: factions and their events: the soldiers behind the sealed door, and a flare. The false
## voice is in dev/calls. After `--`: nothing, or a folder for pictures.

var events: Factions
var sealed: SealedDoorEvent


func _ready() -> void:
	SaveGame.file = "user://factions_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	events = game.factions
	sealed = events.event("sealed_door")
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	game.inventory.pockets[0] = Item.new("id_card")
	await wait(0.4)
	seed(3)
	game.clock.running = false
	for one: Node in [squad, mimic, game.flight, events]:
		one.set_process(false)
	_switches()
	await _door()
	await _rope()
	await _flare()
	await _false_knock()
	_saved()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func step(seconds: float, until := Callable()) -> float:
	return run(seconds, func() -> bool:
		events._process(STEP)
		return until.is_valid() and until.call())


func talk() -> Conversation:
	for node in game.get_children():
		if node is Conversation and not node.is_queued_for_deletion():
			return node
	return null


func _switches() -> void:
	check("two soldiers and a pilot belong to the military, which shoots mimics", events.all.military.members.size() == 3 and events.all.military.is_hostile_to("mimics") and not events.all.military.is_hostile_to("survivors"))
	var one := WorldEvent.new()
	var begun := 0
	for turn in 300:
		one.setup(game, {id = "x", first_day = 3, last_day = 4, chance = 0.5, hours = Vector2(8.0, 20.0)}, events.all.military)
		one._drawn_on = 0
		one.is_running = false
		for day in [1, 2, 3, 4, 5]:
			game.clock.day = day
			game.clock.hour = 19.0
			one.update(0.25)
			if one.is_running:
				begun += 1
				one.stop()
				if day < 3 or day > 4:
					check("only on its days", false)
	check("chance decides for each day (%d of 600)" % begun, begun > 240 and begun < 360)
	one.on = false
	one._drawn_on = 0
	one.chance = 1.0
	game.clock.day = 3
	one.update(0.25)
	check("switched off, it never comes", not one.is_running)
	check("nobody has to be told when to rope down", events.event("rope_down") == null)


func _door() -> void:
	game.resume(Mimic.APARTMENT, 1200.0)
	game.building.live[25] = true
	game.level.set_power(true)
	at(7, 9.0)
	game.building.live[26] = true
	(game.level.get_node("Intercom") as Intercom).broken = false
	squad.go_down_today()
	step(400.0, squad.is_waiting)
	var intercom := VoiceCall.near(game)
	check("there is an intercom at home", intercom != null)
	step(400.0, func() -> bool: return intercom.call_now != null)
	step(6.0, func() -> bool: return "Time is" in game.speech.last) # it rings before they speak
	check("they call through it, with a name and the hour", intercom.call_now != null and not intercom.call_now.is_false and ("Rynn" in game.speech.last or "Wells" in game.speech.last) and VoiceCall.hour_words(game.clock.hour) in game.speech.last)
	print("      %s" % game.speech.last)
	game.survivor.place(intercom.global_position.x)
	await wait(1.0)
	intercom.use(game)
	await wait(0.3)
	check("a talk opens", talk() != null)
	if talk():
		talk().pick(1)
		await wait(0.2)
		check("they say how to tell", "name, branch and hour" in " ".join(talk()._says))
		await picture("talk_home")
		talk().close()
	await wait(0.2)
	sealed.answer_at(intercom)
	await wait(0.2)
	check("who gives a wrong room twice is sent away", not await _answer(false) and squad.distrusts_until > game.traces.now() and not squad.is_cleared())
	sealed.answer_at(intercom)
	check("and not heard again for a while", talk() == null)
	squad.distrusts_until = 0.0
	sealed.press(intercom)
	await wait(0.2)
	await _answer(true)
	check("name and room are on the list, but without a checkpoint on that floor one has to wait", squad._visits == "" and squad.callers.room == "office_apartment" and not squad.is_cleared())
	squad.callers.forget()
	check("the door stays shut: that takes the card", sealed.is_sealed())
	squad.cleared = {}


## Answers a check to its end, all right or all wrong. A picture on the way. True when it went well.
func _answer(well: bool, shot := "", room := Manifest.HOME) -> bool:
	var said := {}
	if talk() and talk()._answers.has("I live here."):
		talk().pick(0)
		await wait(0.05)
	while talk() and talk()._answers and not squad.last_check.is_done:
		var check_now := squad.last_check
		var options := check_now._options
		var best := 0
		for i in options.size():
			var worth := 0.0
			match check_now._stage:
				"room": worth = 1.0 if options[i][1] == room else (-1.0 if options[i][1] == "" else 0.0)
				"name": worth = 1.0 if Manifest.fits(check_now.room, options[i][1]) else 0.0
				_: worth = (1.0 if options[i][1] == IdentityCheck.CARD else 0.0) if options[i][1] is String else options[i][1]
			if i == 0 or (worth > said.best) == well and worth != said.best:
				best = i
				said.best = worth
		if shot:
			await wait(1.6)
			await picture("%s_%s" % [shot, check_now._stage])
		talk().pick(best)
		await wait(0.05)
	if talk():
		if shot:
			await wait(1.2)
			await picture(shot + "_end")
		talk().close()
	await wait(0.2)
	return squad.is_cleared()


func _rope() -> void:
	at(7, 8.0)
	game.resume(Building.place("hall_26_north"), 830.0)
	var gone := step(60.0, func() -> bool: return game.building.army_rope)
	check("soon after they landed they let the rope down (%d s)" % gone, game.building.army_rope and squad.task == Squad.Task.SEARCH)
	check("the survivor cannot take it yet", squad.stops_at_rope(true))
	step(20.0, func() -> bool: return squad.men[0].does == Soldier.Does.LANDS and squad.men[0]._for > 0.5)
	await wait(0.6)
	await picture("rope_in")
	step(30.0, func() -> bool: return squad.task == Squad.Task.CHECK)
	check("they come in at the window and see the survivor", squad.task == Squad.Task.CHECK and squad.men[0].place == Building.place("hall_26_north"))
	step(8.0)
	await wait(1.0)
	await picture("rope_stop")
	var man := squad.men[1]
	if talk(): # the other one was quicker
		talk().close()
		await wait(0.4)
	man.use(game)
	await wait(0.2)
	check("face to face they ask", talk() != null and talk().with == man)
	check("who it is, from the list", await _answer(true, "check") and squad.cleared.name == "Marsh")
	step(1.0)
	man.use(game)
	await wait(1.6)
	check("then one can talk", talk() != null and talk()._answers.size() > Dialogue.FEW and talk()._topics.size() == talk()._answers.size())
	await picture("talk_conner")
	var before := talk()._answers.size()
	talk().pick(talk()._answers.find("How do I know a voice is yours?"))
	await wait(0.1)
	check("what was asked once is gone", not "How do I know a voice is yours?" in talk()._answers and before > 0)
	check("the way out is open to somebody they know", not squad.stops_at_rope(false))
	check("but up only after a clean test", squad.stops_at_rope(true))
	talk().close()
	await wait(0.2)
	game.inventory.pockets.fill(null)
	game.inventory.pockets[0] = Item.new("id_card")
	squad.men[0].use(game)
	await wait(0.1)
	talk().pick(talk()._answers.find("Do you have anything to eat?"))
	await wait(1.6)
	await picture("talk_james")
	check("and share", game.inventory.has("water") and game.inventory.has("mre"))
	talk().close()
	await wait(0.2)
	gone = step(900.0, func() -> bool: return squad.is_waiting())
	print("knocked at ", squad.knocked.keys())
	check("they knock only on floor 26, and make their camp (%d s)" % gone, squad.is_waiting() and squad.knocked.keys().all(func(room: String) -> bool: return "26" in room) and game.building.army_rope)
	await wait(0.5)
	await picture("rope_waits")
	# Somebody else's name and room.
	squad.cleared = {}
	squad.check_at(squad.men[0])
	var check_now := talk()._next.get_object() as IdentityCheck
	check_now.room = "2408"
	var got := check_now._ask_name()
	check("a lie works for whoever knows the name", "Kit." in got.answers and Manifest.fits("2408", "Kit") and not Manifest.fits("2408", "Marsh"))
	talk().close()
	await wait(0.2)


func _flare() -> void:
	at(5, 10.0)
	squad._go(Squad.Task.AWAY)
	game.flight._until = 0.0
	game.flight._go(Flight.State.GONE)
	events.flare = []
	game.flight._not_before = 0.0
	events._on_flare(Building.place("hall_26_north"), 500.0)
	step(100.0)
	check("a flare on day 5 brings them a day later", game.flight.state == Flight.State.GONE and game.flight.is_called() and absf(game.flight._back_at - game.traces.now() - Flight.FLARE_TAKES) < 0.7)
	game.flight._until = 0.0
	game.flight._back_at = INF
	squad.callers.is_wanted = false
	squad.callers.room = ""
	game.clock.day = 7
	squad._last = -1.0
	game.flight._last = -1.0
	step(20.0)
	check("nor does day 7 without a flare", game.flight.state == Flight.State.GONE)
	events.flare = []
	events._on_flare(Building.place("stairs_25"), 200.0)
	step(20.0)
	check("nor one that nobody outside can see", not game.flight.is_called())
	events.flare = []
	events._on_flare(Building.place("hall_26_north"), 500.0)
	step(5.0)
	game.flight._back_at = game.traces.now()
	step(100.0, squad.is_out)
	check("one at the window of floor 26 on day 7 does", squad.is_out() and squad.men.size() == Flight.FOR_FLARE)
	game.resume(Mimic.APARTMENT, 1200.0)
	step(200.0, func() -> bool: return squad.leader().does == Soldier.Does.LISTENS and squad._lamps_left == 0)
	check("and they go where it burned", squad.leader().place == Building.place("hall_26_north") and absf(squad.leader().x - 500.0) < 5.0)


func _tries_in_daylight(event: FalseKnockEvent) -> bool:
	mimic.settle()
	mimic.place = Building.place("hall_26_north")
	mimic.x = 560.0
	mimic.state = Mimic.State.ROAM
	return not event._can_begin()


func _false_knock() -> void:
	var event := events.event("false_knock") as FalseKnockEvent
	var number: String = Building.ROOMS.apt_2602[0]
	squad._go(Squad.Task.AWAY)
	game.flight._go(Flight.State.GONE)
	squad._last = -1.0
	mimic.home_known = 0.0
	for turn in 4:
		game.clock.day = 5
		game.clock.hour = 14.0
		game.building.live[26] = false
		game.resume(Building.place("apt_2602"), 1700.0)
		check("never through a bright hall", _tries_in_daylight(event))
		game.clock.hour = 21.0
		game.building.bolted["apt_2602"] = true
		await wait(0.2)
		mimic.settle()
		mimic.place = Building.place("hall_26_north")
		mimic.x = 560.0
		mimic.state = Mimic.State.ROAM
		if turn == 0:
			mimic.knows.erase("player")
			mimic._heard_there.clear()
			check("it does not come for somebody of whom it knows nothing", not event._can_begin())
		mimic._know(Building.place("apt_2602"), 1700.0, 0.0) # it has heard them in there
		event._drawn_on = 5
		event._comes = true
		event._comes_at = 9.0
		events._process(0.3) # before it thinks of anything else
		step(1.0)
		check("it goes to the door", event.is_running and mimic.state == Mimic.State.KNOCK)
		event.slip = turn % 4 as FalseKnockEvent.Slip
		step(30.0, func() -> bool: return event._voice != null)
		var right := VoiceCall.hour_words(game.clock.hour)
		print("      %s" % game.speech.last)
		check("knocks, and one of name, branch and hour is wrong or missing", event._voice != null and not ((SoldierTalk.hails("Rynn") + "." in game.speech.last or SoldierTalk.hails("Wells") + "." in game.speech.last) and right in game.speech.last))
		if event._voice == null:
			continue
		game.survivor.place(1790.0)
		await wait(0.8)
		if turn == 0:
			await picture("knock")
		event._voice.use(game)
		await wait(0.1)
		check("one can answer", talk() != null and talk()._answers.size() == 4)
		for ask in 2:
			talk().pick(ask)
			print("        %s" % " ".join(talk()._says))
		if turn == 0:
			await wait(1.5)
			await picture("knock_talk")
		if turn < 2:
			talk().pick(3)
			talk().close()
			await wait(0.1)
			step(2.0)
			check("sent away, it goes", not event.is_running and mimic.state == Mimic.State.ROAM)
		elif turn == 2:
			talk().pick(2)
			talk().close()
			await wait(0.1)
			step(12.0)
			print("        then %s in %s, door %d" % [Mimic.State.keys()[mimic.state], Building.short(mimic.place), game.building.doors.get(Building.place("apt_2602"), -1)])
			var left: int = game.building.doors[Building.place("apt_2602")]
			check("who gives a name has it beat at the door, and a whole one holds", not event.is_running and (left < Building.ROOMS.apt_2602[4] or Building.is_metal("apt_2602")) and left > 0)
		else:
			talk().close()
			await wait(0.1)
			game.resume(Building.place("hall_26_north"), Building.ROOMS.apt_2602[2])
			step(0.3)
			var far := absf(mimic.x - game.survivor.world_x)
			check("who opens sees it a few steps off (%d)" % far, mimic.state == Mimic.State.HUNT and far > 180.0 and "not a soldier" in game.thought.text)
			await wait(0.4)
			await picture("knock_open")
			step(1.0)
			check("it gives them a moment", absf(mimic.x - game.survivor.world_x) > 180.0)
			step(2.4) # it turns first
			check("and then it comes", absf(mimic.x - game.survivor.world_x) < far - 20.0)
	mimic.settle()


func _saved() -> void:
	events.false_voices = 2
	events.all.military.standing = 0.4
	squad.men[0].memory.met = true
	squad.distrusts_until = 77.0
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	events.false_voices = 0
	events.all.military.standing = 0.0
	squad.men[0].memory.met = false
	squad.distrusts_until = 0.0
	squad.from_save(kept.squad)
	events.from_save(kept.factions)
	check("all of it is saved", events.false_voices == 2 and is_equal_approx(events.all.military.standing, 0.4) and squad.men[0].memory.met and squad.distrusts_until == 77.0)
	events.from_save({})
	check("an older save does no harm", events.false_voices == 0)
