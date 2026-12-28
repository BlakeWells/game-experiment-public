extends "res://dev/checkup.gd"
## Development only: errands for the soldiers, and what a civilian pilot means to them. After `--`: a folder for pictures and
## "errands", "flies" or "abandoned".


func carry(what: Array) -> void:
	for place: Array in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		place.fill(null)
	for id: String in what:
		game.inventory.take([Item.new(id)], 0)


func near(man: Soldier) -> void:
	if talk():
		talk().close()
	await wait(0.2)
	game.survivor.place(man.x - 50.0)
	await wait(0.2)


func says_now() -> String:
	return " ".join(talk()._says) if talk() else ""


func note() -> bool:
	return game.inventory.find("phone").notes.any(func(one: Array) -> bool: return one[0] == Volunteer.TITLE)


func _errands() -> void:
	with_papers()
	await stand_at(560.0)
	await post()
	know_me()
	var james := squad.called("james")
	var conner := squad.called("conner")
	var help := squad.volunteer
	carry(["phone"])
	await near(james)
	check("one can offer to help", await ask(james, "want to help"))
	check("after a blood test: %s" % says_now(), help.open == "" and "blood sample first" in says_now())
	squad.screening.rounds = 1
	await near(james)
	await ask(james, "want to help")
	check("then he wants dressings: %s" % says_now(), help.open == "dressings" and "bandages" in says_now())
	await picture("errand")
	check("the phone knows", note())
	check("one errand at a time", not james.can_volunteer() and await ask(james, "need again") and "3 bandages" in says_now())
	carry(["phone", "bandage", "bandage"])
	check("two are not enough", not help.has_goods())
	carry(["phone", "bandage", "bandage", "bandage"])
	var name_was := game.alife.social.name_with("military")
	await near(james)
	check("three are", await ask(james, "what you asked for") and help.done == ["dressings"] and not game.inventory.has("bandage"))
	check("it is worth something with them, and the note is gone", game.alife.social.name_with("military") > name_was + 5.0 and not note())
	await near(james)
	check("next, parts for the elevator", await ask(james, "want to help") and help.open == "parts" and not james.can_supply())
	var kept: Dictionary = bytes_to_var(var_to_bytes(help.to_save()))
	help.open = ""
	help.from_save(kept)
	check("saved", help.open == "parts" and help.helped == 1)
	carry(["phone", "scrap_metal", "scrap_metal", "electric_scrap"])
	var work := game.building.lift_work
	await near(conner)
	check("Wells takes them too: %s" % says_now(), await ask(conner, "what you asked for") and is_equal_approx(game.building.lift_work, work + Volunteer.PARTS_SAVE) and "gear" in says_now())
	await near(conner)
	check("after two they hand out gear", await ask(conner, "spare any gear") and squad.has_supplied)
	await near(conner)
	await ask(conner, "want to help")
	check("Wells has his own list", help.open == "batteries")
	carry(["phone", "batteries", "batteries"])
	await near(conner)
	await ask(conner, "what you asked for")
	await near(conner)
	await ask(conner, "want to help")
	check("then a watch", help.open == "watch")
	talk().close()
	for i in 14:
		game.clock.advance(0.05)
		await wait(0.1)
	check("time there counts (%.2f h)" % help.stood, help.stood > 0.6 and help.open == "watch")
	var before := help.stood
	game.clock.advance(2.0)
	await wait(0.1)
	check("time asleep does not", help.stood < before + 0.05)
	for i in 12:
		game.clock.advance(0.05)
		await wait(0.1)
	check("after an hour it is done: %s" % game.speech.last, help.done.size() == 4 and help.open == "")
	await near(james)
	await ask(james, "want to help")
	check("then there is nothing left: %s" % says_now(), "Nothing" in says_now())
	talk().close()
	Careers.chosen = "soldier"
	help.start_over()
	help.helped = 0
	squad.screening.end()
	know_me()
	await near(james)
	check("one of their own starts right away", await ask(james, "want to help") and help.open == "dressings")
	Careers.chosen = Careers.DEFAULT


func _craft() -> Helicopter:
	return game.level.get_children().filter(func(node: Node) -> bool: return node is Helicopter)[0]


func _take_off() -> void:
	Engine.time_scale = 1.0
	_craft().use(game)
	await wait(0.4)
	check("a pilot knows the switches", Handwork.current is StartWork and Handwork.current.knows)
	key(KEY_E, true)
	await until(func() -> bool: return game.get_children().any(func(node: Node) -> bool: return node is StolenFlight), 30.0)
	key(KEY_E, false)
	check("and flies", await until(func() -> bool: return ended() != null, 30.0))
	print("      %s" % [ended()._lines])


## Reyes is dead, the two others are not.
func _flies() -> void:
	Careers.chosen = "pilot"
	with_papers()
	await stand_at(560.0)
	await post()
	know_me()
	var james := squad.called("james")
	carry(["phone"])
	await near(james)
	check("and says so: ", await ask(james, "civilian pilot") and "worth keeping" in says_now())
	await picture("pilot")
	check("gear for a pilot", await ask(james, "spare any gear") and squad.has_supplied)
	check("not needed yet", not squad.needs_pilot())
	squad.bury(squad.pilot)
	await near(james)
	check("without Reyes: %s" % squad.way_out(james), squad.needs_pilot())
	await ask(james, "can't promise") # first he wants to have her dog tag
	if talk():
		talk().close()
	await wait(0.3)
	check("they need a pilot", await ask(james, "Reyes is dead") and "one clean blood sample" in says_now())
	squad.screening.stage = Screening.Stage.WAITS
	squad.screening._ready_at = game.traces.now()
	await near(james)
	check("clean, and no cuffs: %s" % says_now(), await ask(james, "Is it done") and squad.screening.is_clean() and "No cuffs" in says_now() and not james.no_cuffs())
	talk().close()
	await stand_at(2004.0, "roof")
	await _take_off()
	check("with both of them", "Rynn and Wells" in ended()._lines[0])
	Careers.chosen = Careers.DEFAULT


## All three are dead. The helicopter stays, for days.
func _abandoned() -> void:
	Careers.chosen = "pilot"
	with_papers()
	await stand_at(1200.0, "roof")
	await _alone_up_there(10.0)
	squad.bury(squad.pilot)
	for man: Soldier in squad.men.duplicate():
		squad._lose(man)
	await wait(1.0)
	for i in 6:
		game.clock.advance(20.0)
		await wait(0.4)
	check("it still stands there after five days (%s)" % Flight.State.keys()[game.flight.state], game.flight.is_open())
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	SaveGame.apply(game, kept)
	await wait(1.0)
	check("also in a saved game", game.flight.is_open())
	await stand_at(2004.0, "roof")
	await _take_off()
	check("alone", "forgotten" in ended()._lines[0])
	Careers.chosen = Careers.DEFAULT
