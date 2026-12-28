extends "res://dev/service.gd"
## "What are you doing?": `Godot dev/doings.tscn -- part`, or nothing for all of them, or a folder for a picture. See Doings.

const ASKED := ["lines", "deeds", "places", "trust", "asked", "busy", "groups", "soldiers", "pilot", "cops", "false", "doors"]


func _all_parts() -> Array:
	return ASKED


func says(one: Person) -> String:
	return game.doings.answer(one)


func at_it(one: Civilian, deed: String, place: String, is_there := false) -> String:
	alife.band_of(one).wants = Band.Wants.DO
	one.living().job = {deed = deed, place = Building.place(place), x = 500.0, there = is_there}
	return says(one)


## Every deed has its words, whoever does it, and none of them is left with a gap.
func _lines() -> void:
	var bad := Deeds.ALL.keys().filter(func(id: String) -> bool: return not DoingsTalk.DEEDS.has(id) and not DoingsTalk.POLICE_DEEDS.has(id) and id != "rob")
	check("every deed has words: %s" % [bad], bad.is_empty())
	var one := neighbor()
	var cop := officer(800.0)
	for who: Civilian in [one, cop]:
		for id: String in Deeds.ALL.keys().filter(func(each: String) -> bool: return each != "rob"):
			for is_there: bool in [false, true]:
				var line := at_it(who, id, "apt_2408", is_there)
				if "{" in line or "%" in line or line.length() > 90 or not line.right(1) in [".", "?", "!"] or line == DoingsTalk.BUSY:
					check("%s: %s" % [id, line], false)
	check("all of them can be said", true)
	bad = DoingsTalk.CONVERTS.keys().filter(func(id: String) -> bool: return id and not id in Convert.Does.keys())
	check("the false ones are at things that exist: %s" % [bad], bad.is_empty())


func _deeds() -> void:
	var one := neighbor()
	one.needs.levels.food = 0.9
	check("on the way: %s" % at_it(one, "search", "apt_2408"), says(one) == "Going to 2408. There might be food.")
	one.needs.levels.food = 0.4
	check("and why: %s" % says(one), says(one).ends_with("I'm hungry."))
	check("there: %s" % at_it(one, "search", "apt_2408", true), "Looking for food" in says(one))
	check("home: %s" % at_it(one, "store", "apt_2404"), says(one) == "Taking food home.")
	check("to me: %s" % at_it(one, "guest", Flats.HOME), "your place" in says(one))
	alife.band_of(one).wants = Band.Wants.REST
	one.living().job = {}
	check("nothing to do, on the way home: %s" % says(one), says(one) == "Going home.")
	one.place = Building.place("apt_2404")
	check("at home: %s" % says(one), says(one) in DoingsTalk.FOLK.home)


func _places() -> void:
	var one := neighbor()
	for at: Array in [["stairs_23", "to the stairs on floor 23"], ["roof", "to the roof"], ["machine_23", "to the generator room on floor 23"], ["hall_24_north", "around the corner"], ["hall_22_west", "to floor 22"], ["apt_2201_up", "to 2201"], ["apt_2404", "home"], ["laundry_23", "to the laundry on floor 23"]]:
		var got := game.doings.place_words(one, Building.place(at[0]), true)
		check("%s is %s" % [at[0], got], got == at[1])


func _trust() -> void:
	var one := neighbor()
	one.data.temper = 0.1
	one.mind.opinions.remember("slight", "player")
	check("not quite trusted (%d), they leave out where: %s" % [one.mind.opinions.of("player"), at_it(one, "search", "apt_2408")], says(one) == "Looking for food.")
	while one.mind.opinions.of("player") > Opinions.DISLIKES:
		one.mind.opinions.remember("insult", "player")
	check("disliked, they say nothing: %s" % says(one), says(one) in DoingsTalk.REFUSES)
	one.data.temper = 0.9
	check("or lie: %s" % says(one), says(one) in DoingsTalk.LIES)
	var robber := neighbor(30.0)
	robber.data.temper = 0.1
	check("nobody tells that they are out to rob somebody: %s" % at_it(robber, "rob", "apt_2408"), says(robber) in DoingsTalk.LIES)


## In a real conversation, and it does not change what they are at.
func _asked() -> void:
	var one := neighbor()
	at_it(one, "search", "apt_2408")
	game.resume(Building.place(HALL), one.x - 60.0)
	await wait(0.3)
	one.living().job = {deed = "search", place = Building.place("apt_2408"), x = 500.0}
	alife.band_of(one).wants = Band.Wants.DO
	one.use(game)
	await wait(0.2)
	var talk := Conversation.current(game)
	var at: int = talk._answers.find(DoingsTalk.ASKS) if talk else -1
	check("it can be asked", at >= 0)
	if at < 0:
		return
	check("without looking for it (%d)" % at, at <= 3)
	talk.pick(at)
	await wait(0.6)
	check("and is answered: %s" % game.speech.history[-1].words, "food" in game.speech.history[-1].words)
	check("once more, if you like", DoingsTalk.ASKS in Conversation.current(game)._answers)
	check("they are still at it", one.living().job.get("deed", "") == "search")


## Whoever stops eating for the survivor was eating.
func _busy() -> void:
	var one := neighbor()
	one.start(Soldier.Does.EATS)
	game.doings.notes(one)
	one.start(Soldier.Does.STANDS)
	check("they were eating a moment ago: %s" % says(one), says(one) == "Eating.")
	game.doings._was[one.id_of()][1] -= int(Doings.JUST_NOW * 1000.0) + 1
	check("later that is over: %s" % says(one), says(one) != "Eating.")


func _groups() -> void:
	var one := neighbor()
	alife.partners.with[one.id_of()] = {waits = 0.0}
	check("with me: %s" % says(one), says(one) in DoingsTalk.FOLK.follows)
	alife.partners.with.clear()
	var man := sailor(one.x + 70.0)
	game.squad.task = Squad.Task.CAMP
	game.squad.rescue.with[one.id_of()] = {sampled = true, result_at = game.traces.now() + 3.0, clean = false, man = man}
	check("with the soldiers: %s" % says(one), says(one) in DoingsTalk.FOLK.result)
	game.squad.rescue.with[one.id_of()].clean = true
	check("clean: %s" % says(one), says(one) in DoingsTalk.FOLK.clean)
	game.squad.rescue.with.clear()
	alife.holding.inside[one.id_of()] = {until = game.traces.now() + 5.0}
	check("in a cell: %s" % says(one), says(one) == "Sitting in a cell. I have no ID. They let me out in 5 hours.")
	alife.holding.inside.clear()
	one.mind.keep_out.gas[Building.place("apt_2408")] = [3, game.traces.now()]
	check("because of the smell: %s" % at_it(one, "leave", "stairs_24"), says(one) == DoingsTalk.GAS.leave)


func _soldiers() -> void:
	var man := sailor(760.0)
	game.squad.task = Squad.Task.CAMP
	game.clock.hour = 9.0
	check("on guard: %s" % says(man), says(man) == "On guard until 1100.")
	game.clock.hour = 3.0
	check("off: %s" % says(man), "Off shift" in says(man))
	game.squad.task = Squad.Task.SEARCH
	game.squad.sweep.solo = false
	game.squad.sweep.floor_now = 24
	check("searching: %s" % says(man), says(man) == "Searching floor 24 for survivors.")
	game.squad._door = "apt_2404"
	check("at a door: %s" % says(man), "door" in says(man))
	game.squad._door = ""
	man.start(Soldier.Does.READS)
	check("reading: %s" % says(man), "Reading" in says(man))


func _pilot() -> void:
	var pilot: Pilot = game.squad.pilot
	pilot.start(Soldier.Does.STANDS)
	check("the pilot: %s" % says(pilot), says(pilot) == DoingsTalk.PILOT.guards)
	game.squad.supplies.step = Supplies.Step.THERE
	check("on a trip: %s" % says(pilot), says(pilot) == DoingsTalk.PILOT.there)
	game.squad.supplies.step = Supplies.Step.NONE


func _cops() -> void:
	var cop := officer(760.0)
	check("police: %s" % at_it(cop, "search", "apt_2408"), says(cop) == "Heading to 2408 for supplies.")
	alife.band_of(cop).wants = Band.Wants.REST
	cop.place = Building.place("apt_2404")
	alife.holding._asks = cop.id_of()
	check("at an ID: %s" % says(cop), says(cop) == "Checking your ID.")
	alife.holding._asks = ""
	check("at their base: %s" % says(cop), says(cop) == "Holding this floor.")


func _false() -> void:
	var it := game.converts.make()
	it.does = Convert.Does.BEGS
	check("what only looks like a person: %s" % says(it), says(it) in DoingsTalk.CONVERTS.BEGS)
	it.does = Convert.Does.ROAMS
	check("walking about: %s" % says(it), says(it) in DoingsTalk.CONVERTS[""])


func _doors() -> void:
	var one := neighbor()
	for tree: Dictionary in [FolkTalk.DOOR, CivilianTalk.BEGGAR, ConvertTalk.DOOR]:
		var talk := Dialogue.new(game.doings.talk_of(one, game.hearsay.talk_of(one, tree)), one)
		check("through a door as well", DoingsTalk.ASKS in talk.first().answers)


func _shots(what: String) -> void:
	alife.set_process(true)
	var one := neighbor(30.0)
	one.memory.met = true
	game.resume(Building.place(HALL), one.x - 90.0)
	await wait(0.6)
	game.level.set_power(true)
	one.needs.levels.food = 0.4
	one.use(game)
	await wait(0.4)
	at_it(one, "search", "apt_2408")
	var talk := Conversation.current(game)
	talk.pick(talk._answers.find(DoingsTalk.ASKS))
	await wait(1.2)
	await _take(what, "what_are_you_doing")
