extends "res://dev/hey.gd"
## Development only: "Did you hear anything nearby?" Whoever is asked tells what their own ears picked up and nothing else.
## The people are made up here. After `--`: a folder for pictures.




func _people() -> void:
	await go(HALL, 500.0)
	one = person("hears", "Dana Trial")
	var here := Building.place(HALL)
	check("nobody has heard anything yet: %s" % await asked(one), says() in HearsayTalk.NOTHING)
	# The survivor on the way to them.
	game.alife.noise(here, s.world_x, 0.4, s)
	check("they do not tell the survivor of the survivor: %s" % await asked(one), one.mind.heard.size() == 1 and says() in HearsayTalk.NOTHING)
	# Shots down the same hall, by somebody they do not see.
	for i in 6:
		game.alife.noise(here, one.x + 700.0, Alife.SHOT_LOUD, null, true)
	check("shots, where and when: %s" % await asked(one), says() == "A lot of shots, far down on the right, just now.")
	await picture("hearsay_shots")
	game.clock.hour += 1.0
	check("later it was longer ago, and the steps from before are told: %s" % await asked(one), says().begins_with("A lot of shots, far down on the right, about an hour ago."))
	# From another floor, and too quiet to be heard.
	one.mind.heard.clear()
	game.alife.noise(Building.place("hall_26_west"), 300.0, 0.3, null, false, "steps")
	check("what they cannot hear they do not know: %s" % await asked(one), one.mind.heard.is_empty() and says() in HearsayTalk.NOTHING)
	game.alife.noise(Building.place("stairs_24"), 440.0, Alife.SHOT_LOUD, null, true)
	check("shots on the stairs: %s" % await asked(one), says() == "Shots, on the stairs, just now.")
	# The monster, before and after they have learned what it sounds like.
	one.mind.heard.clear()
	game.mimic.place = here
	game.mimic.x = one.x - 200.0
	game.alife.noise(here, game.mimic.x, 0.6, game.mimic)
	check("steps they cannot place: %s" % await asked(one), says() == "Footsteps, over there on the left, just now.")
	one.mind.senses.notice(Mind.IT, here, game.mimic.x, "saw")
	one.mind.senses.knows[Mind.IT].has_it = false
	game.alife.noise(here, game.mimic.x, 0.6, game.mimic)
	check("whoever knows it says so: %s" % await asked(one), says().begins_with("That thing, walking, over there on the left, just now."))
	# Kept in a saved game, and forgotten in the end.
	var kept: Dictionary = one.mind.to_save()
	one.mind.heard = []
	one.mind.from_save(kept)
	check("a saved game keeps it", one.mind.heard.size() == 2)
	game.clock.hour += Hearsay.FORGETS + 0.1
	check("after some hours it is forgotten: %s" % await asked(one), says() in HearsayTalk.NOTHING)
	# Through a door, with the other list.
	var door := Dialogue.new(game.hearsay.talk_of(one, FolkTalk.DOOR), one)
	check("through a door as well", HearsayTalk.ASKS in door.first().answers)
	# Whoever does not like the survivor.
	game.alife.noise(here, one.x + 700.0, Alife.SHOT_LOUD, null, true)
	for i in 4:
		one.mind.opinions.remember("slight", "player")
	print("      thinks %.0f of the survivor" % one.mind.opinions.of("player"))
	while one.mind.opinions.of("player") > Opinions.DISLIKES:
		one.mind.opinions.remember("insult", "player")
	check("whoever dislikes the survivor does not tell: %s" % await asked(one), says() in HearsayTalk.REFUSES)
	await _liar(here)
	await shut()
	game.alife.remove(one) # out of its band too, else somebody asks who is not there any more
	game.alife.people.clear()
	one = null


## A resident with a temper says the opposite, and says it again when asked again.
func _liar(here: String) -> void:
	await shut()
	one.enter(Building.place("hall_25_south"), 300.0)
	one = person("lies", "Lee Trial", true)
	one.data.temper = 0.9
	while one.mind.opinions.of("player") > -17.0:
		one.mind.opinions.remember("slight", "player")
	var first := await asked(one)
	check("a liar makes something up: %s" % first, first in HearsayTalk.MAKES_IT_UP and await asked(one) == first)
	game.alife.noise(here, one.x + 700.0, Alife.SHOT_LOUD, null, true)
	check("and keeps quiet about what there was: %s" % await asked(one), one.mind.heard.size() == 1 and says() in HearsayTalk.HIDES_IT)


func person(id: String, called: String, resident := false) -> Folk:
	var about := {id = id, name = called, faction = "survivors", career = "nurse"}
	if resident:
		about.merge({does = "settles", home = "apt_2404"}, true)
	var got := game.alife.add(about)
	got.set_process(false)
	got.enter(Building.place(HALL), s.world_x + 40.0)
	got.start(Soldier.Does.STANDS)
	return got


## Opens the talk and asks. Everything else in the list has to be there too.
func asked(whom: Person) -> String:
	await shut()
	to = 0.0
	whom.use(game)
	await wait(0.2)
	var talk := Conversation.current(game)
	if talk == null or not HearsayTalk.ASKS in talk._answers:
		return "(cannot be asked: %s)" % [talk._answers if talk else "no talk"]
	talk.pick(talk._answers.find(HearsayTalk.ASKS))
	await wait(0.6)
	return says()


func says() -> String:
	return game.speech.history[-1].words if game.speech.history else ""


func _army() -> void:
	with_papers()
	await go("hall_25_south", 700.0)
	var squad := game.squad
	squad.cleared = {day = game.clock.day, name = "Trial"}
	for i in 2:
		squad.men[i].enter(Building.place("hall_25_south"), 740.0 + i * 50.0)
		squad.men[i].start(Soldier.Does.STANDS)
	var man: Soldier = squad.men[0]
	check("a soldier with nothing to report: %s" % await asked(man), says() in HearsayTalk.NOTHING_TO_REPORT)
	await picture("hearsay_soldier")
	game.alife.noise(man.place, man.x + 30.0, 0.5, squad.men[1], false, "steps")
	check("he leaves out his own people", man.mind.heard.is_empty())
	for i in 6:
		game.alife.noise(man.place, man.x - 600.0, Alife.SHOT_LOUD, null, true)
	check("he reports: %s" % await asked(man), says() == "Heavy gunfire, far down on the left, just now.")
	await shut()


func _false() -> void:
	var convert := game.converts.make(25)
	await go("hall_25_south", 900.0)
	convert.enter(Building.place("hall_25_south"), 940.0)
	convert.asks_from = INF
	convert.memory.leads = false
	game.alife.noise(convert.place, 1500.0, Alife.SHOT_LOUD, null, true)
	check("a convert can be asked too, and says what suits it: %s" % await asked(convert), says() in HearsayTalk.CONVERTS)
	await picture("hearsay_convert")
	await shut()
