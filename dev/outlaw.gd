extends "res://dev/police.gd"
## Development only: the two robbers, see Outlaw. After `--`: a part to run only that, or a folder for pictures (needs a screen).

const ROBBERY := ["dealt", "crowded", "rounds", "starves", "stopped", "robs", "together", "patches", "ransom", "paid", "refused", "girl_talk", "goes_on", "faces", "leaves", "refuses", "uniforms", "officers", "fights", "thing", "monster", "unseen", "asks_me", "pays", "talks", "silent", "dressed", "cuffed", "returns", "kept"]
## Films of it: every so many seconds a picture, so many of them.
const FILMS := ["alone", "together", "bandages"]
const EVERY := 0.2
const FRAMES := 60
const SCENE := "hall_24_south"

var he: Outlaw
var mate: Outlaw
var entries := {}
var father: VanceMan
var girl: Runaway


func _ready() -> void:
	SaveGame.file = "user://outlaw_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	squad_waits = true
	post = Building.place(Police.post())
	for one: Folk in alife.people:
		if one.data.get("family", ""):
			entries[one.id_of()] = one.data.duplicate(true)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if "/" in what:
		folder = what
		for how: String in OS.get_environment("FILM").split(",", false) if OS.has_environment("FILM") else FILMS:
			await _film(how)
		if not OS.has_environment("FILM"):
			await _pictures()
	else:
		for part: String in ROBBERY:
			if what == "" or part in what.split(","):
				seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
				if part != "dealt":
					_alone()
				await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Only him, in a lit hall in the middle of the day, with nobody else in the building.
func _alone() -> void:
	mate = null
	for talk: Node in get_tree().get_nodes_in_group("conversations"):
		talk.remove_from_group("conversations")
		talk.queue_free()
	_clear_all()
	for one: Convert in game.converts.all.duplicate():
		one.queue_free()
	game.converts.all.clear()
	alife.stops = Stops.new(game)
	alife.stops.leaves_cuffed = 0.0
	alife.greetings.from_save({})
	alife.greetings._me_next = INF
	game.clock.day = 2
	game.clock.hour = 13.0
	mimic.place = Building.place("stairs_26")
	var path := Building.place(SCENE)
	game.place_called(path)
	if game.dangers.box_for(path):
		game.dangers.box_for(path).repair(game)
		game.dangers.box_for(path).set_on(true)
	game.survivor.yields.set_at_once(Surrender.Pose.STANDS)
	he = alife.add(Outlaw.ENTRY.merged({home = "apt_2408"})) as Outlaw
	alife._comes(he)
	he.enter(path, 700.0)
	he.facing = -1.0
	he.needs.levels.merge({"food": 0.9, "water": 0.9}, true)
	alife.social._next[he.id_of()] = INF


func _victim(x := 420.0, more := {}) -> Civilian:
	var one := _person(SCENE, x, {pack = ["water", "beans", "kitchen_knife", "staff_card"], brave = 0.2}.merged(more, true))
	alife.band_of(one).want(Band.Wants.REST)
	alife.band_of(one)._think = 90.0
	alife.social._next[one.id_of()] = INF
	one.set_light(true)
	return one


## He has seen them, and thinks about what to do.
func _sees(who: Object) -> void:
	he.mind.watch(STEP)
	he.mind.senses.be_told(Alife.id_of(who), he.place, Alife.x_of(who), 1.0)
	he.living().choose()


func _dealt() -> void:
	var one := alife.person(Outlaw.ID) as Outlaw
	check("a new game has him", one != null)
	check("with thirty rounds (%d)" % one.rounds_left(), one.has_gun() and one.rounds_left() == 30)
	var hacker := alife.person(Civilians.ID + Civilians.ROBBER) as Outlaw
	check("and the hacker, with a pistol too (%d)" % (hacker.rounds_left() if hacker else 0), hacker != null and hacker.is_robber() and hacker.has_gun() and hacker.rounds_left() == 18)
	check("in the same flat on floor 21 (%s, %s)" % [one.place, hacker.place], Flats.door_of(Flats.HACKERS) == Building.home_of(Building.short(one.place)) and Building.home_of(Building.short(hacker.place)) == Building.home_of(Building.short(one.place)) and game.building.floor_of(one.place) == Flats.ROBBERS_FLOOR)
	check("one band, and he leads it", alife.band_of(one) == alife.band_of(hacker) and alife.band_of(one).members == [one, hacker])
	check("both pistols are silenced, and each has a bandage", one.data.silenced and hacker.data.silenced and one.pack.count("bandage") == 1 and hacker.pack.count("bandage") == 1)
	check("they do not stand in each other", absf(one.x - hacker.x) > 30.0 or one.place != hacker.place)
	check("they are the robbers, and nobody else is", alife.people.filter(func(who: Folk) -> bool: return who.faction == Living.ROBBERS) == [one, hacker] or alife.people.filter(func(who: Folk) -> bool: return who.faction == Living.ROBBERS) == [hacker, one])
	check("nobody else begins with it", not alife.people.any(func(who: Folk) -> bool: return who is Civilian and who.is_robber() and who != one and who != hacker))
	check("and they leave each other alone", not DeedsOfOutlaw.HoldUp.may_rob(one.living(), one, hacker) and not alife.is_hostile(one, hacker) and not alife.is_hostile(hacker, one))
	var doors := {}
	var wrong := []
	for career: String in ["office", "nurse", "hacker", "criminal", "gamer"]:
		for i in 60:
			var deal := Flats.roll(100 + i, career)
			for file: String in [Flats.RENTED if career == "hacker" else Flats.HACKERS, Flats.GAMERS]:
				if file == Flats.flat_of(career):
					continue
				var door: Variant = deal.find_key(file)
				if door == null or door == Flats.TAKEN or Flats.floor_of_door(door) != (Flats.GUARDS_FLOOR if file == Flats.GAMERS else Flats.ROBBERS_FLOOR):
					wrong.append([career, i, file, door])
				doors[door] = true
			if Flats.floor_of_door(deal.find_key(Flats.GUARDS)) != Flats.GUARDS_FLOOR or deal.values().any(func(file: String) -> bool: return deal.values().count(file) > 1):
				wrong.append([career, i])
	check("they live there in every game, behind %d doors (%s)" % [doors.size(), str(wrong.slice(0, 3))], wrong.is_empty() and doors.size() > 4)
	var before := Careers.chosen
	Careers.chosen = "criminal"
	check("whoever plays the criminal meets only the hacker", Outlaw.for_this_game([]).is_empty())
	Careers.chosen = Civilians.ROBBER
	check("and the hacker only the criminal", not Civilians.roll().any(func(who: Dictionary) -> bool: return who.faction == Living.ROBBERS) and Outlaw.for_this_game([]).size() == 1)
	Careers.chosen = before
	Civilians.only_some = true
	check("they are there when few are alive as well", Civilians.roll().any(func(who: Dictionary) -> bool: return who.career == Civilians.ROBBER))
	Civilians.only_some = false
	check("nobody knows his name", Names.describe(one) == "Man in a balaclava")


## Somebody lives in every flat.
func _crowded() -> void:
	var all := Building.ROOMS.keys().filter(Building.is_apartment).map(func(room: String) -> Dictionary: return {home = room})
	var rooms := {}
	for i in 40:
		Flats.seed_now = 100 + i
		for each: Dictionary in Outlaw.for_this_game(all):
			rooms[each.home] = rooms.get(each.home, 0) + 1
	check("without an empty flat he has a service room (%s)" % str(rooms), rooms.values().reduce(func(a: int, b: int) -> int: return a + b, 0) == 40 and rooms.keys().all(func(room: String) -> bool: return room in Outlaw.SERVICE))
	for room: String in Outlaw.SERVICE:
		alife.remove(he)
		he = alife.add(Outlaw.ENTRY.merged({home = room})) as Outlaw
		alife._comes(he)
		var began := he.place
		goes(150.0, func() -> bool: return game.building.is_hall(he.place))
		check("he gets out of %s (%s to %s, %s)" % [room, Building.short(began), Building.short(he.place), str(he.living().job.get("deed", ""))], Building.short(began) == room and game.building.is_hall(he.place))


func _rounds() -> void:
	var shots := 0
	for i in 4000:
		he.live(0.1)
		if he.out_of_ammo():
			break
		if he.does != Soldier.Does.RELOADS and he.is_ready() and he.fire():
			shots += 1
	check("thirty shots and not one more (%d)" % shots, shots == 30 and he.out_of_ammo())
	he.gets("bullets_45:7")
	check("what he finds fits", he.rounds_left() == 7 and not he.out_of_ammo())


## Somebody who starves turns to it, and stays a resident.
func _starves() -> void:
	var one := _victim(420.0, {does = "settles"})
	one.living().turn_to_robbing()
	check("whoever starves can still rob", one.is_robber() and one.living().way == "robs")
	check("and is no member of the robbers", one.faction == "survivors")
	one.pack.clear()
	one.kit.rations = 0
	var other := _victim(560.0)
	one.mind.senses.be_told(other.id_of(), other.place, other.x, 1.0)
	check("they do rob: %s" % str(Deeds.of("rob").plan(one.living(), one).get("who", "")), Deeds.of("rob").plan(one.living(), one).get("who", "") == other.id_of())


func _stopped() -> void:
	var officer := put("cop", "police", SCENE, 500.0, {does = "patrols", gun = "shotgun", rounds = 8}) as Officer
	var armed := he
	check("officers stop a robber like anybody", alife.custody.may_take(armed, officer))
	alife.stops.kills = 0.0
	alife.stops.begins(armed, officer)
	goes(60.0, func() -> bool: return not armed.is_out() or not alife.stops.holds(armed))
	check("they find his pistol and shoot him, or he gets away (%s, %d rounds)" % ["out" if armed.is_out() else "dead", officer.kit.rounds], not alife.stops.holds(armed) and (not armed.is_out() or not armed.yields.cuffed))


func _robs() -> void:
	var one := _victim()
	_sees(one)
	check("he goes for them (%s)" % str(he.living().job.get("deed", "")), he.is_holding_up())
	var seen := {}
	goes(60.0, func() -> bool:
		seen.aims = seen.get("aims", false) or he.shows_gun()
		seen.cuffed = seen.get("cuffed", false) or one.yields.cuffed
		seen.words = seen.get("words", "") if seen.get("words", "") else ("robbed" if alife.stops.is_robbed(one) else "")
		return one.memory.has("was_robbed") and not alife.stops.holds(one))
	check("gun out, handcuffs on (%s)" % str(seen), seen.get("aims", false) and seen.get("cuffed", false) and seen.words == "robbed")
	check("he has their food, water and knife (%s)" % str(he.pack), he.pack.count("beans") == 2 and he.pack.count("water") == 2 and "kitchen_knife" in he.pack)
	check("and leaves them what is of no use to him (%s)" % str(one.pack), one.pack == ["staff_card"])
	goes(4.0)
	check("then they are free, and alive", not one.yields.cuffed and one.yields.pose == Surrender.Pose.STANDS and one.is_out())
	check("and hate him (%.0f)" % one.mind.opinions.of(Outlaw.ID), one.mind.opinions.of(Outlaw.ID) <= Opinions.HATES)
	check("he does not come back at once", Deeds.of("hold_up").plan(he.living(), he).is_empty())
	check("no round was fired", he.rounds_left() == 30)


func _both() -> void:
	mate = alife.add({id = "resident_hacker", name = "Emi Sato", faction = Living.ROBBERS, does = Outlaw.WAY, career = "hacker", home = "apt_2408"}.merged(Outlaw.PARTNER.duplicate(true), true)) as Outlaw
	alife._comes(mate)
	mate.enter(he.place, 770.0)
	mate.facing = -1.0
	mate.needs.levels.merge({"food": 0.9, "water": 0.9}, true)
	alife.social._next[mate.id_of()] = INF


func _together() -> void:
	_both()
	var one := _victim()
	_sees(one)
	var seen := {poses = {}, least = INF}
	goes(60.0, func() -> bool:
		if alife.stops.scenes:
			seen.poses[he.pose] = true
			seen.poses[mate.pose] = true
			if alife.stops.scenes.values()[0].step == Stops.Step.ROBS:
				seen.least = minf(seen.least, absf(he.x - mate.x))
				seen.sides = (he.x - one.x) * (mate.x - one.x) < 0.0
		return one.memory.has("was_robbed") and not alife.stops.holds(one))
	check("one goes through the pockets, the other one covers (%s)" % str(seen.poses.keys()), seen.poses.has("robs_both") and seen.poses.has("covers") and not seen.poses.has("robs_alone"))
	check("on both sides of them, %.0f px apart" % seen.least, seen.get("sides", false) and seen.least > 60.0)
	check("robbed once (%s)" % str(one.pack), one.pack == ["staff_card"])
	goes(6.0)
	check("then both are free for something else (%s, %s)" % [mate.pose, he.pose], not mate.pose in Stops.COVERS and not he.pose.begins_with("robs"))


func _patches() -> void:
	_both()
	mate.enter(he.place, 760.0)
	he.needs.levels.health = 0.35
	he.needs.wound(0.35) if he.needs.has_method("wound") else null
	he.needs.bleeds = 0.12
	check("nobody is robbed before that", DeedsOfOutlaw.HoldUp.has_wound_to_dress(he) and DeedsOfOutlaw.HoldUp.has_wound_to_dress(mate))
	var seen := {}
	goes(60.0, func() -> bool:
		seen[mate.pose] = true
		return not he.needs.is_bleeding())
	check("the partner bandages him (%s, health %.2f)" % [str(seen.keys()), he.needs.levels.health], seen.has("winds") and not he.needs.is_bleeding())
	check("with the bandage of the partner", not "bandage" in mate.pack and "bandage" in he.pack)
	alife.remove(mate)
	he.needs.bleeds = 0.12
	goes(30.0, func() -> bool: return not he.needs.is_bleeding())
	check("alone he does it himself", not he.needs.is_bleeding() and not "bandage" in he.pack)


## The two of them live on 21, her father and one guard are at home, and Kathrine walks through the hall in front of the two.
func _family(their_home := "apt_2106") -> void:
	_both()
	alife.family = VanceFamily.new(game)
	alife.ransom = Ransom.new(game)
	game.building.live[21] = true
	game.building.live[22] = true
	for id: String in [VanceFamily.FATHER, VanceFamily.GUARDS[0], VanceFamily.KATHRINE]:
		var one := alife.add(entries[id])
		alife._comes(one)
		one.enter(Building.place(VanceFamily.HOME), 500.0 + 90.0 * alife.people.size())
		one.needs.levels.merge({"food": 0.95, "water": 0.95, "rest": 0.9}, true)
		one.living()._ate = true
		alife.social._next[one.id_of()] = INF
	father = alife.person(VanceFamily.FATHER)
	girl = alife.person(VanceFamily.KATHRINE)
	father.living()._has_a_stockpile()
	father.living().count()
	alife.band_of(he).home = their_home
	alife.band_of(girl)._think = 1e9
	girl.run_of().merge({stage = "goes", floors = [21], asked = {}, denied = 0, accepted = 0, stubborn_until = -INF}, true)
	var hall := Building.place(Building.ROOMS[their_home][1])
	for each: Array in [[girl, 420.0], [he, 520.0], [mate, 590.0]]:
		game.place_called(hall)
		each[0].enter(hall, each[1])
	for one: Outlaw in [he, mate]:
		one.mind.watch(STEP)
		one.mind.senses.be_told(girl.id_of(), hall, 420.0, 1.0)
		one.mind.senses.knows[girl.id_of()].has_it = true
		one.living().did("rob")
	alife.family.run()
	he.living().choose()


## She comes along, waits in their flat, and goes home for nothing after two days.
func _ransom() -> void:
	_family()
	he.living().did("ask_ransom")
	var nearest := [INF]
	goes(90.0, func() -> bool:
		if girl.place == he.place:
			nearest[0] = minf(nearest[0], absf(girl.x - he.x))
		return not alife.ransom.held.is_empty() and girl.is_in_that_room() and he.place == girl.place)
	check("they take her along into their flat (%s, %s, nearest %.0f px, %s)" % [str(alife.ransom.held), Building.short(girl.place), nearest[0], str(he.living().job)], alife.ransom.held and girl.is_in_that_room())
	check("nobody hurts her", girl.needs.levels.health > 0.95 and not girl.yields.cuffed)
	goes(60.0, func() -> bool: return false)
	check("she stays there", girl.is_in_that_room() and girl.run_of().stage == "held")
	alife.ransom.held.since -= Ransom.KEEPS
	goes(3.0, func() -> bool: return false)
	check("after two days they let her go (%s)" % girl.run_of().stage, alife.ransom.held.is_empty() and girl.run_of().stage == "walks_home")


## Everything after she is in there, with her father saying what `pays` wants.
func _is_held_there(pays: bool) -> void:
	_family()
	alife.ransom.begins(girl, he)
	var flat := Building.place("apt_2106")
	game.place_called(flat)
	girl.enter(flat, 420.0)
	he.enter(flat, 560.0)
	mate.enter(flat, 640.0)
	he.living().stop()
	for drawer: Stash in father.living().drawers():
		drawer.items.fill(null)
	if pays:
		var drawer := father.living().store()
		for id: String in ["beans", "beans", "beans", "noodles", "water", "water", "water"]:
			drawer.items[drawer.items.find(null)] = Item.new(id)


func _paid() -> void:
	_is_held_there(true)
	var had := father.living().meals()
	for i in 30: # he says yes to it sooner or later
		if alife.ransom.is_asked(father):
			break
	father.memory.erase("held") # he has not sent anybody there before that
	alife.family.is_found(girl.who())
	check("her father says yes (he has %d meals)" % had, alife.ransom.held.has("agreed"))
	goes(400.0, func() -> bool: return alife.ransom.held.is_empty() or alife.ransom.held.has("lies"))
	check("somebody of them puts it on the stairs of 21 (%s, %s)" % [str(alife.ransom.held), str(father.living().job)], alife.ransom.held.has("lies"))
	if alife.ransom.held:
		alife.ransom.held.agreed -= 1.0
	he.living().done_at.erase("fetch_ransom")
	var before := he.living().meals()
	goes(500.0, func() -> bool: return alife.ransom.held.is_empty()) # they finish what they are at first
	check("they get it and let her go (%s, %d meals, before %d, %s)" % [girl.run_of().stage, he.living().meals(), before, str(he.living().job)], girl.run_of().stage in ["walks_home", "back"] and he.living().meals() > before)


func _refused() -> void:
	_is_held_there(false)
	goes(500.0, func() -> bool: return not he.living().is_due("ask_ransom", 1.0))
	check("they ask him (%s)" % str(he.living().job), not he.living().is_due("ask_ransom", 1.0))
	if not father.memory.get("held", {}):
		alife.ransom.is_asked(father)
	check("without food in the house he sends his men there", father.memory.get("held", {}).get(girl.who(), "") == "apt_2106" and not alife.ransom.held.has("agreed"))


func _girl_talk() -> void:
	_is_held_there(false)
	check("I can speak of her where she is", he.has_girl_here())
	var worked := 0
	for i in 40:
		_is_held_there(false) if alife.ransom.held.is_empty() else null
		he.living().done_at.erase("girl_talk")
		worked += int(he.is_talked_into_it() == "frees")
		if worked and alife.ransom.held.is_empty():
			break
	check("sometimes they listen", worked > 0 and girl.run_of().stage == "walks_home")
	var tree := OutlawTalk.FACE
	var wrong := []
	for node: String in tree.nodes:
		for answer: Dictionary in tree.nodes[node].get("answers", []):
			for key: String in ["do", "if"]:
				if answer.has(key) and not he.has_method(answer[key]):
					wrong.append(answer[key])
			if answer.has("to") and not tree.nodes.has(answer.to):
				wrong.append(answer.to)
	check("every answer leads somewhere: %s" % str(wrong), wrong.is_empty())


func _goes_on() -> void:
	_both()
	check("he leads", alife.band_of(he).leader() == he)
	he.yields.cuff()
	check("in handcuffs the other one does", alife.band_of(he).leader() == mate and mate.partner() == null)


## Once they know that faces lie.
func _faces() -> void:
	_both()
	var one := _victim()
	check("before that nobody is shot", not alife.is_hostile(he, one) and not alife.is_hostile(he, game.survivor))
	he.mind.learn("faces", 1.0)
	mate.mind.learn("faces", 1.0)
	check("then everybody is an enemy, me too", alife.is_hostile(he, one) and alife.is_hostile(he, game.survivor))
	check("but not the partner", not alife.is_hostile(he, mate) and not he.trusts_nobody(mate))
	var girl := alife.add({id = "girl", name = "Girl", faction = "survivors", does = "runs_off", family = "up", woman = true})
	check("and never a child", not he.trusts_nobody(girl))
	alife.remove(girl)
	_sees(one)
	goes(20.0, func() -> bool: return not one.is_fit())
	check("they shoot at sight (%d and %d rounds left)" % [he.rounds_left(), mate.rounds_left()], he.rounds_left() < 30 and not one.is_fit())


func _leaves() -> void:
	alife.stops.leaves_cuffed = 1.0
	var one := _victim()
	_sees(one)
	goes(60.0, func() -> bool: return one.memory.has("was_robbed") and not alife.stops.holds(one))
	check("some stay in handcuffs", one.yields.cuffed and one.memory.get("cuffed_by", "") == Outlaw.ID)
	he.enter(post, 300.0)
	one.memory.was_cuffed = game.traces.now() - Stops.WORKS_OUT - 0.1
	goes(2.0)
	check("until they work a hand out", not one.yields.cuffed)


func _refuses() -> void:
	var one := _victim(420.0, {brave = 1.0})
	he.refused_by(one)
	he.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	goes(20.0, func() -> bool: return not one.is_fit() or he.rounds_left() < 28)
	check("whoever says no is shot at (%d left)" % he.rounds_left(), he.rounds_left() < 30)


func _uniforms() -> void:
	var man: Soldier = squad._all[0]
	squad.men.assign([man])
	man.does = Soldier.Does.STANDS
	man.enter(he.place, 300.0)
	man.facing = -1.0
	_sees(man)
	check("a soldier is an enemy", alife.is_hostile(he, man))
	goes(8.0, func() -> bool: return he.rounds_left() < 30)
	check("he stands against one", alife.band_of(he).wants == Band.Wants.FIGHT)
	check("and fires first", he.rounds_left() < 30)
	he.needs.levels.health = 0.3
	check("badly hurt he runs", not alife.band_of(he)._dares(man))
	squad.men.clear()
	man.enter("", 0.0)
	man.does = Soldier.Does.ABOARD


func _officers() -> void:
	for about: Dictionary in Police.roster():
		alife.add(about)
	first = alife.person("nypd_delgado")
	second = alife.person("nypd_boyd")
	for one: Officer in [first, second]:
		alife._comes(one)
		one.enter(he.place, 300.0 if one == first else 240.0)
		he.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	check("he does not rob officers", not DeedsOfOutlaw.HoldUp.may_rob(he.living(), he, first))
	check("but he stands against two of them", alife.is_hostile(he, first) and alife.band_of(he)._dares(first))
	goes(6.0, func() -> bool: return he.rounds_left() < 30)
	check("and fires at sight", he.rounds_left() < 30)
	he.needs.levels.health = 0.3
	check("badly hurt he runs", not alife.band_of(he)._dares(first))


## Both of them against one or two officers, from near and far, both sides seeing each other. The officers nearly always win.
func _fights() -> void:
	var runs := int(OS.get_environment("RUNS")) if OS.has_environment("RUNS") else 4
	for many: int in [1, 2]:
		var ends := {}
		var lost := 0
		for i in runs:
			_alone()
			seed(100 * many + i + (int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 0) * 1000)
			_both()
			var cops := []
			for about: Dictionary in Police.roster().slice(0, many):
				var one := alife.add(about) as Officer
				alife._comes(one)
				one.enter(he.place, (260.0 if i % 2 else 420.0) - 50.0 * cops.size())
				one.facing = 1.0
				cops.append(one)
			for one: Officer in cops:
				for robber: Outlaw in [he, mate]:
					robber.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0)
					one.mind.senses.be_told(robber.id_of(), robber.place, robber.x, 0.6)
			var robbers := [he, mate]
			var stands := func(one: Folk) -> bool: return is_instance_valid(one) and one.is_out() and one.is_fit() and not one.yields.is_on()
			goes(60.0, func() -> bool: return not robbers.any(stands) or not cops.any(stands) or not robbers.any(func(one: Folk) -> bool: return stands.call(one) and one.place == cops[0].place))
			var left := robbers.filter(stands)
			var how := "%d robbers left%s, %d of %d officers" % [left.size(), "" if left.is_empty() or left.any(func(one: Folk) -> bool: return one.place == cops[0].place) else " (ran)", cops.filter(stands).size(), many]
			ends[how] = ends.get(how, 0) + 1
			lost += int(cops.any(stands))
		print("     %d officers: %s" % [many, str(ends)])
		check("against %d officers they lose or run (%d of %d)" % [many, lost, runs], lost >= runs * 0.75)


## Something that only looks like a person.
func _thing() -> void:
	var one: Convert = game.converts.make(24)
	one.enter(he.place, 420.0)
	_sees(one)
	goes(60.0, func() -> bool: return one.is_open() and not alife.stops.holds(he))
	check("he puts his hands in the wrong pockets", one.is_open() and not alife.stops.holds(he))


func _monster() -> void:
	check("the monster is too much for him", not alife.band_of(he)._dares(mimic))


func _unseen() -> void:
	var one := _victim()
	_sees(one)
	var job := he.living().job.duplicate()
	he.living().stop()
	he.living().done_at.clear()
	Deeds.of("hold_up").at_once(he.living(), he, job)
	check("where nobody looks it goes the same way (%s)" % str(one.pack), one.pack == ["staff_card"] and one.memory.has("was_robbed"))


# --- me -------------------------------------------------------------------------------------------------------------------------------

func _meets_me(things: Array, x := 420.0) -> void:
	game.squad.escort.cuffs.take_off(false)
	for item: Item in game.inventory.carried():
		if item.id in Outlaw.WEAPONS + Outlaw.LOOT:
			game.inventory.remove(item)
	game.resume(Building.place(SCENE), x)
	await wait(0.2)
	for id: String in things:
		game.inventory.take([Item.new(id)], 0)
	await get_tree().process_frame
	he.facing = -1.0
	_sees(game.survivor)


func _runs(seconds: float, until: Callable) -> void:
	for i in int(seconds / STEP / 3.0):
		goes(STEP * 3.0)
		game.survivor.yields.live(STEP * 3.0) # no frame here takes as long as that
		await get_tree().process_frame
		if until.call():
			return


func _asks_me() -> void:
	await _meets_me(["p12:9", "beans", "beans", "water", "bandage", "flare"])
	check("he comes for me", he.is_robbing_me())
	await _runs(20.0, func() -> bool: return Conversation.current(game) != null)
	var talk := Conversation.current(game)
	check("and says it (%s)" % str(talk._answers if talk else []), talk != null and talk._answers.size() == 4 and he.does == Soldier.Does.AIMS)
	check("nothing happens before I answer", not alife.stops.has_me() and game.inventory.has("p12"))
	he.gets_me_down()
	talk.close()
	await _runs(20.0, func() -> bool: return game.survivor.yields.cuffed)
	check("a yes: on the ground, in handcuffs", alife.stops.has_me() and game.survivor.yields.cuffed)
	await _runs(40.0, func() -> bool: return not alife.stops.has_me())
	check("he takes the gun and the food (%s)" % str(he.pack), not game.inventory.has("p12") and not game.inventory.has("beans") and he.pack.any(func(id: String) -> bool: return id.begins_with("p12")))
	check("not what I need to get out", game.inventory.has("flare"))
	check("and I am free again", not game.survivor.yields.cuffed and not game.squad.escort.cuffs.is_on and game.survivor.yields.pose == Surrender.Pose.STANDS)
	await _runs(3.0, func() -> bool: return false)
	check("he goes on with something else", not he.is_holding_up() and he.rounds_left() == 30)


func _pays() -> void:
	await _meets_me(["p12:9", "beans", "water", "bandage"])
	await _runs(20.0, func() -> bool: return Conversation.current(game) != null)
	he.is_paid_off()
	Conversation.current(game).close()
	await _runs(4.0, func() -> bool: return false)
	check("food and water buy me off", not game.inventory.has("beans") and not game.inventory.has("water") and game.inventory.has("p12") and game.inventory.has("bandage"))
	check("without handcuffs or a shot", not alife.stops.has_me() and he.rounds_left() == 30 and not he.is_holding_up())


func _talks() -> void:
	var worked := 0
	for i in 200:
		worked += int(he.is_talked_to() == "talked")
	check("words work now and then (%d of 200)" % worked, worked > 30 and worked < 160)


func _silent() -> void:
	await _meets_me(["beans"])
	await _runs(20.0, func() -> bool: return Conversation.current(game) != null)
	Conversation.current(game).close()
	await _runs(12.0, func() -> bool: return he.rounds_left() < 30)
	check("no answer is a no, and he shoots", he.rounds_left() < 30 and not alife.stops.has_me())
	game.resume(post, 300.0)
	await _runs(40.0, func() -> bool: return not he.is_in_fight())
	check("away from him it is over (%.0f)" % he.mind.opinions.of("player"), not he.is_in_fight() and not he.mind.opinions.all.any(func(one: Dictionary) -> bool: return one.what == "defied"))
	game._dying = false
	game.needs.levels.health = 1.0


func _dressed() -> void:
	check("in my own clothes I am somebody to rob", DeedsOfOutlaw.HoldUp.may_rob(he.living(), he, game.survivor) and not alife.is_hostile(he, game.survivor))
	var had: Array = game.inventory.worn.duplicate()
	var uniform := Item.new("navy_grey")
	game.inventory.worn[0] = uniform
	if game.looks_like_soldier():
		check("in uniform he shoots at sight", alife.is_hostile(he, game.survivor) and alife.band_of(he)._dares(game.survivor))
	else:
		print("   the uniform is worn somewhere else")
	game.inventory.worn.assign(had)


## Left in handcuffs, I can always open them.
func _cuffed() -> void:
	alife.stops.leaves_cuffed = 1.0
	await _meets_me(["water"])
	await _runs(20.0, func() -> bool: return Conversation.current(game) != null)
	he.gets_me_down()
	Conversation.current(game).close()
	await _runs(40.0, func() -> bool: return game.survivor.yields.cuffed and not alife.stops.has_me())
	var cuffs: Cuffs = game.squad.escort.cuffs
	check("he leaves me in them, on my feet", cuffs.is_on and game.survivor.yields.pose == Surrender.Pose.STANDS)
	check("not while he looks", not cuffs.is_known())
	he.enter(post, 300.0)
	await _runs(3.0, func() -> bool: return not game.survivor.yields.is_down())
	check("then I can work on the lock", cuffs.is_known())
	cuffs._come_off()
	await get_tree().process_frame
	check("and it opens", not cuffs.is_on and not game.survivor.yields.cuffed)


func _returns() -> void:
	he.pack.append("mp5:12")
	he.kit.rounds = 5
	he.kit.loose = 9
	alife.lose(he, game.survivor)
	var body: Corpse
	for one: Carrion.Remains in game.carrion.all():
		if one.made:
			body = one.body
	var has := body.items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.code())
	for node: Node in body.get_parent().get_children():
		if node is Stash and node != body and node.on_floor:
			has.append_array(node.items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.code()))
	check("dead he has the pistol, his rounds and what he took (%s)" % str(has), has.any(func(code: String) -> bool: return code.begins_with("p12")) and has.any(func(code: String) -> bool: return code.begins_with("mp5")) and has.any(func(code: String) -> bool: return code.begins_with("bullets_45")))


func _kept() -> void:
	he.kit.rounds = 4
	he.kit.loose = 6
	he.pack.append("medkit")
	var kept := he.to_save().duplicate(true)
	he.kit.loose = 0
	he.pack.clear()
	he.from_save(kept)
	check("a saved game keeps his rounds and his loot", he.rounds_left() == 10 and "medkit" in he.pack)


# --- to look at --------------------------------------------------------------------------------------------------------------------------

func _pictures() -> void:
	_alone()
	await _meets_me(["p12:9", "beans", "water"], 520.0)
	game.level.set_power(true)
	alife.set_process(true)
	var steps := {"holds_up": func() -> bool: return Conversation.current(game) != null, "cuffs": func() -> bool: return game.survivor.yields.cuffed, "robs": func() -> bool: return alife.stops.scenes.has(Outlaw.ID) and alife.stops.scenes[Outlaw.ID].step == Stops.Step.ROBS}
	for step: String in steps:
		for i in 900:
			await get_tree().process_frame
			if steps[step].call():
				break
		await wait(2.5 if step == "holds_up" else 0.8)
		await _picture(folder.path_join(step + ".png"))
		if step == "holds_up":
			he.gets_me_down()
			Conversation.current(game).close()


## Somebody who lives here is robbed, by one of them or by both, or one of them bandages the other. Cut out of the picture.
func _film(how: String) -> void:
	_alone()
	await _meets_me([], 590.0)
	he.enter(he.place, 800.0)
	he.living().did("rob player")
	game.level.set_power(true)
	DirAccess.make_dir_recursive_absolute(folder.path_join(how))
	alife.set_process(false)
	if how != "alone":
		_both()
		mate.living().did("rob player")
	var one: Civilian = null
	if how == "bandages":
		mate.enter(he.place, 780.0)
		he.enter(he.place, 690.0)
		he.needs.levels.health = 0.35
		he.needs.bleeds = 0.12
		he.living().did("rob")
		mate.living().did("rob")
		alife.stops.lets_me_be(he)
		he.living().stop()
	else:
		one = _victim(690.0)
		if mate:
			mate.enter(he.place, 860.0)
		one.facing = 1.0
		_sees(one)
	alife.set_process(true)
	RenderingServer.render_loop_enabled = false
	for i in 900:
		await get_tree().process_frame
		if alife.stops.scenes or mate and mate.pose == "winds":
			break
	for i in FRAMES:
		RenderingServer.render_loop_enabled = false # only what is saved is drawn, see --fixed-fps 60
		await wait(EVERY)
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join(how).path_join("%03d.png" % i))
