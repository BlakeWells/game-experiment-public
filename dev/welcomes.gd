extends "res://dev/requests.gd"
## People who see the survivor again after a while: `Godot dev/welcomes.tscn -- part`, or nothing for all of them.

const WELCOMES := ["names", "again", "unnamed", "tones", "not_now", "asks", "army", "converts", "keeps"]


func _all_parts() -> Array:
	return WELCOMES


## They see me, and have not for so many hours.
func sees_me(one: Person, hours: float) -> void:
	one.mind.senses.be_told("player", one.place, game.survivor.world_x)
	one.mind.senses._of("player").has_it = true
	one.memory.saw_me = game.traces.now() - hours
	one.memory.erase("saw_me_as_soldier")
	game.welcomes._quiet = 0.0
	alife.greetings.around.clear()
	one.memory.greeted_me = game.traces.now() # that is dev/company, says_hi


## Runs only this for a while. What was said last, or "".
func soon_says(one: Person, seconds := 3.0) -> String:
	var many: int = game.speech.history.size()
	for i in int(seconds / 0.1):
		if one.mind.senses.knows.has("player"):
			one.mind.senses._of("player").has_it = true
		game.welcomes.run(0.1)
	return game.speech.history[-1].words if game.speech.history.size() > many else ""


func stands(opinion_of_me := 0.0) -> Civilian:
	var one := neighbor(opinion_of_me)
	one.show_himself(0.1)
	one.memory.met = true
	return one


func _names() -> void:
	var one := stands()
	check("nobody knows my name", game.welcomes.name_for(one) == "")
	one.use(game)
	await wait(0.2)
	pick("I'm %s." % Careers.first_name())
	var talk := Conversation.current(game)
	check("I can tell them: %s" % " ".join(talk._says), game.welcomes.name_for(one) == Careers.first_name() and not "I'm %s." % Careers.first_name() in talk._answers and talk._answers.size() > 5)
	talk.close()


func _again() -> void:
	var one := stands()
	one.memory.knows_name = true
	sees_me(one, 7.0)
	var said := soon_says(one)
	check("after seven hours they say hey with my name: %s" % said, Careers.first_name() in said)
	check("once", soon_says(one, 10.0) == "")
	sees_me(one, 3.0)
	check("and not after three", soon_says(one) == "")
	var all := {}
	for i in 30:
		sees_me(one, 7.0)
		all[soon_says(one)] = true
	check("not always the same (%d lines)" % all.size(), all.size() >= 5)


func _unnamed() -> void:
	var one := stands()
	sees_me(one, 7.0)
	var said := soon_says(one)
	check("without my name: %s" % said, said != "" and not Careers.first_name() in said)
	one.memory.erase("saw_me")
	check("somebody who never saw me before says nothing of the kind", soon_says(one) == "")


func _tones() -> void:
	for likes: float in [-40.0, 40.0]:
		var one := stands(maxf(0.0, likes))
		sees_me(one, 7.0)
		if likes < 0.0:
			one.mind.opinions.remember("slight", "player", "did", "", "", -25.0)
		var tone := "bad" if one.mind.opinions.of("player") <= Opinions.DISLIKES else "good"
		var said := soon_says(one)
		check("%.0f: %s" % [one.mind.opinions.of("player"), said], tone == ("bad" if likes < 0.0 else "good") and said in WelcomeTalk.CIVILIAN[tone][false])


func _not_now() -> void:
	var one := stands()
	sees_me(one, 7.0)
	one.mind.senses.be_told(Mind.IT, one.place, one.x + 100.0)
	check("not with the monster near", soon_says(one) == "")
	one.mind.senses.forget()
	one.memory.saw_me = game.traces.now() - 9.0
	check("not without seeing me", soon_says(one) == "")
	sees_me(one, 7.0)
	alife.band_of(one).want(Band.Wants.HIDE)
	check("not in hiding", soon_says(one) == "")
	alife.band_of(one).want(Band.Wants.REST)
	check("but a moment later, if it is over soon", soon_says(one) != "")


func _asks() -> void:
	var one := stands()
	one.memory.knows_name = true
	sees_me(one, 7.0)
	game.welcomes.run(0.3)
	var said := CivilianTalk.asks_to_talk(one, "player", Openers._reason("food", "need", one.id_of()))
	check("who wants to talk begins with it: %s" % said, Careers.first_name() in said and "food" in said or "eat" in said)
	check("and does not say it twice", soon_says(one) == "")


func _army() -> void:
	var man: Soldier = game.squad._all[0]
	man.does = Soldier.Does.STANDS
	man.enter(Building.place(HALL), game.survivor.world_x + 90.0)
	man.show_himself(0.1)
	game.squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = 1}
	sees_me(man, 7.0)
	var said := soon_says(man)
	check("a soldier has my last name from the check: %s" % said, Careers.surname() in said)


func _converts() -> void:
	var it := game.converts.make(25)
	it.enter(Building.place(HALL), game.survivor.world_x + 90.0)
	it.visible = true
	it.start(Convert.Does.STAYS)
	sees_me(it, 7.0)
	var said := soon_says(it)
	check("a convert says the same (%s): %s" % [it.prompt(), said], said in WelcomeTalk.CIVILIAN.plain[false])
	it.memory.knows_name = true
	sees_me(it, 7.0)
	said = soon_says(it)
	check("also with my name: %s" % said, Careers.first_name() in said)
	it.queue_free()
	game.converts.all.clear()


func _keeps() -> void:
	var one := stands()
	one.memory.knows_name = true
	one.memory.saw_me = 3.0
	var kept: Dictionary = one.to_save()
	check("a saved game keeps both", str(kept).contains("knows_name") and str(kept).contains("saw_me"))
