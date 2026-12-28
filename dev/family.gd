extends "res://dev/police.gd"
## Development only: the Vances of floor 22, see VanceFamily. After `--`: parts to run only those, or a folder for pictures (those need a
## screen). With SEED in the environment the parts are dealt differently.

const ALL_OF_IT := ["dealt", "words", "runs", "arrives", "shelter", "searches", "finds", "sends", "brings", "posts", "inside", "witness", "held", "lamps", "room", "mends", "shuts", "guards", "civilian", "cop", "vanishes", "turned", "bullets"]

var father: VanceMan
var alice: Runaway
var kathrine: Runaway
var entries := {}


func _ready() -> void:
	SaveGame.file = "user://family_test.save"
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
		entries[one.id_of()] = one.data.duplicate(true)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if "/" in what:
		folder = what
		await _pictures()
	else:
		for part: String in ALL_OF_IT:
			if what == "" or part in what.split(","):
				seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
				if not part in ["dealt", "words"]:
					_at_home()
				print("- ", part)
				await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## The family and the officers in the afternoon of the second day, fed and at home. Nobody else is there.
func _at_home() -> void:
	_set_up(2, true)
	game.building.barricade_shut = true
	game.building.barricade_work = 0.0
	game.clock.hour = 14.0
	alife.family = VanceFamily.new(game)
	mimic.place = Building.place("stairs_26")
	for id: String in entries:
		if entries[id].get("family", ""):
			var one := alife.add(entries[id])
			alife._comes(one)
			one.enter(Building.place(VanceFamily.HOME), 700.0)
			one.needs.levels.merge({"food": 0.95, "water": 0.95, "rest": 0.9}, true)
			one.living()._ate = true
	father = alife.person(VanceFamily.FATHER)
	alice = alife.person(VanceFamily.ALICE)
	kathrine = alife.person(VanceFamily.KATHRINE)
	alife.social.know_their_own()
	for one: Folk in alife.people:
		alife.social._next[one.id_of()] = INF
	alife.company.acquaint()
	for one: Officer in [first, second]:
		_rests(one)
	game.resume(Building.place("apt_2506"), 600.0)


func _girl_only(one: Runaway) -> void:
	for other: Folk in [father, alice, kathrine] + _men():
		if other != one:
			alife.band_of(other)._think = 1e9


func _men() -> Array:
	return alife.family.all().filter(func(one: Folk) -> bool: return one.data.family == "guard")


func _dealt() -> void:
	var all := alife.family.all()
	check("a new game has all five: %s" % str(all.map(func(one: Folk) -> String: return "%s (%s)" % [one.called, one.living().way])), all.size() == 5)
	check("they live in %s" % str(all.map(func(one: Folk) -> String: return one.data.home)), all.all(func(one: Folk) -> bool: return one.data.home == VanceFamily.HOME))
	check("who sees them says: %s" % str(all.map(Names.describe)), Names.describe(alife.person(VanceFamily.ALICE)) == "Girl in a school uniform")
	check("Garret and his men have guns with papers, the girls have none", all.all(func(one: Folk) -> bool: return one.can_shoot() == (one is VanceMan) and one.is_licensed() == (one is VanceMan)))
	check("Livia Castellane lives in %s" % Residents.called("Livia Castellane").room, Residents.called("Livia Castellane").room == "2107")
	check("the girls have a body of their own", alife.person(VanceFamily.ALICE).data.body == "teen")
	var broken := 0
	var gone := 0
	var seed_before := Flats.seed_now
	for i in 60:
		Flats.seed_now = 200 + i
		broken += int(RoomCalls.is_broken_in(VanceFamily.HOME))
		for some: bool in [false, true]:
			Civilians.only_some = some
			gone += int(Civilians.roll().filter(func(entry: Dictionary) -> bool: return entry.get("family", "") != "").size() != 5)
		Civilians.only_some = false
	Flats.seed_now = seed_before
	check("they are in every game, also in one with few people (%d without)" % gone, gone == 0)
	check("in %d of 60 games his intercom is broken" % broken, broken > 24 and broken < 48)


## Every node, answer, method and {word} there is.
func _words() -> void:
	_at_home()
	var turned := game.converts.make_daughter("alice_vance", Building.place("hall_26_north"), 300.0)
	for each: Array in [[FamilyTalk.FATHER, father], [FamilyTalk.GUARD, _men()[0]], [FamilyTalk.GIRL, alice], [FamilyTalk.DOOR, kathrine], [TurnedDaughter.DOOR, turned], [TurnedDaughter.FACE, turned], [TurnedDaughter.LEADS, turned]]:
		var tree: Dictionary = each[0]
		var one: Person = each[1]
		var wrong := []
		var known: Array = one.words().keys()
		var starts: Array = [tree.start] if tree.start is String else tree.start.map(func(way: Array) -> String: return way[1])
		for way: Variant in (tree.start if tree.start is Array else []):
			if way[0] and not one.has_method(way[0]):
				wrong.append("start " + way[0])
		for node: String in tree.nodes:
			var about: Dictionary = tree.nodes[node]
			for answer: Dictionary in about.get("answers", []):
				if answer.has("to"):
					starts.append(answer.to)
				for key: String in ["do", "if", "unless"]:
					if answer.has(key) and answer[key] is String and not one.has_method(answer[key].trim_prefix("!")):
						wrong.append("%s: %s" % [node, answer[key]])
			for found: RegExMatch in RegEx.create_from_string("\\{(\\w+)\\}").search_all(str(about.get("says", "")) + str(about.get("answers", []).map(func(answer: Dictionary) -> String: return answer.say))):
				if not found.get_string(1) in known:
					wrong.append("%s: {%s}" % [node, found.get_string(1)])
		for to: String in starts:
			if not tree.nodes.has(to):
				wrong.append("no node " + to)
		check("the words of %s all fit %s" % [one.called, str(wrong) if wrong else ""], wrong.is_empty())
	turned.queue_free()
	game.converts.all.erase(turned)


func _trace(one: Civilian, seconds: float, until: Callable) -> Array:
	var seen := []
	var was := [""]
	goes(seconds, func() -> bool:
		var here := "%s %s" % [Building.short(one.place), one.living().job.get("deed", Band.Wants.keys()[alife.band_of(one).wants] if one.living().job.is_empty() else "")]
		if here != was[0]:
			was[0] = here
			seen.append(here)
		return until.call())
	return seen


## One after the other, with a way for nobody else.
func _runs() -> void:
	for each: Array in [[alice, 23], [kathrine, 21]]:
		_at_home()
		var one: Runaway = alice if each[1] == 23 else kathrine
		_girl_only(one)
		one.run_of().from = game.traces.now() + 0.01
		var way := _trace(one, 420.0, func() -> bool: return one.run_of().get("denied", 0) + one.run_of().get("accepted", 0) > 0 or one.run_of().get("asked", {}).size() > 1)
		check("%s runs to floor %d and knocks: %s" % [one.called, each[1], str(way)], game.building.floor_of(one.place) in [each[1], each[1] + 1] and one.run_of().asked.size() > 0 or game.building.floor_of(one.place) == 24)
		check("the way stays shut for everybody else", game.building.floor_22_shut and game.building.barricade_shut and game.building.post_shut and not alife.band_of(_men()[0]).is_way_to(Building.place("stairs_23"), 400.0) and not alife.band_of(first).is_way_to(Building.place("hall_22_south"), 500.0))
		check("Garret misses %s" % str(alife.family.missing()), alife.family.missing() == [one.id_of()])


## Down to the police, with all of it.
func _arrives() -> void:
	_girl_only(kathrine)
	kathrine.run_of().from = game.traces.now()
	kathrine.living().what_next(kathrine)
	kathrine.run_of().floors = [20]
	kathrine.enter(Building.place("stairs_21"), 500.0)
	var way := _trace(kathrine, 500.0, func() -> bool: return kathrine.run_of().stage == "police" or kathrine.run_of().has("at_police"))
	check("Kathrine gets to the police: %s, %s" % [str(way), kathrine.living().way], kathrine.run_of().stage == "police" and kathrine.living().way in ["shelters", "volunteers"])


func _shelter() -> void:
	_girl_only(alice)
	var host := alife.add(entries.values().filter(func(about: Dictionary) -> bool: return about.id.begins_with(Civilians.ID) and Building.ROOMS.has(about.home) and Building.ROOMS[about.home][1] in Building.HALLS[24] and about.does != "robs")[0]) as Civilian
	alife._comes(host)
	host.enter(Building.place(host.data.home), 500.0)
	alife.band_of(host)._think = 1e9
	var said_yes := 0
	for i in 400:
		said_yes += int(RunawayLife.opens_for_her(host, alice))
	check("%s would open in %d of 100 cases" % [host.called, said_yes / 4], said_yes > 15 and said_yes < 260)
	alice.run_of().merge({stage = "goes", floors = [24, 25], asked = {}, denied = 0, accepted = 0}, true)
	host.data.temper = 0.0
	host.mind.opinions.remember("saved", alice.id_of())
	alice.enter(Building.place(Building.ROOMS[host.data.home][1]), 400.0)
	alice.run_of().doors = [host.data.home]
	var way := []
	for i in 6: # sooner or later
		way = _trace(alice, 200.0, func() -> bool: return alice.run_of().stage == "hides" or alice.run_of().denied > i)
		if alice.run_of().stage == "hides":
			break
		alice.run_of().asked.clear()
		alice.run_of().doors = [host.data.home]
		alice.living().stop()
	check("somebody lets her in: %s" % str(way), alice.run_of().stage == "hides" and alice.place == host.place)
	goes(60.0)
	check("she stays with them", alice.place == host.place and alice.living().job.get("deed", "") == "hides_out")
	alice.run_of().until = game.traces.now()
	goes(60.0, func() -> bool: return alice.place != host.place)
	check("and goes on after that: %s" % Building.short(alice.place), alice.place != host.place and alice.run_of().stage == "goes")


func _searches() -> void:
	alife.band_of(alice)._think = 1e9
	alife.band_of(kathrine)._think = 1e9
	alice.enter(Building.place("hall_24_north"), 500.0)
	alife.family.misses(alice.id_of())
	father.memory.goes_himself = true
	for one: Folk in _men():
		alife.band_of(one)._think = 1e9
	var been := {}
	var said := {}
	goes(900.0, func() -> bool:
		if father.living().job.get("deed", "") == "family_search":
			been[Building.short(father.place)] = true
			said[father.living().job.has("block")] = true
		return been.size() > 3)
	check("Garret looks for her in %s, and at the furniture: %s, %.1f of %.1f hours" % [str(been.keys()), said.has(true), game.building.barricade_work, Building.BARRICADE_TAKES], been.size() > 1)
	father.living().done_at.erase("family_search")
	father.living().stop()
	father.enter(Building.place("hall_22_south"), 600.0)
	father.needs.levels.merge({"food": 0.95, "water": 0.95}, true)
	father.memory.search_at = 1
	var way := _trace(father, 500.0, func() -> bool: return game.building.barricade_work > 0.0)
	print("     ", way, " afraid ", father.mind.is_afraid(), " missing ", alife.family.missing(), " step ", father.memory.search_at)
	check("he pulls at the furniture on the stairs (%.2f hours of work)" % game.building.barricade_work, game.building.barricade_work > 0.0)


func _finds() -> void:
	alife.band_of(kathrine)._think = 1e9
	alice.run_of().merge({stage = "goes", floors = [24], asked = {}, denied = 5, accepted = 0}, true)
	alife.family.misses(alice.id_of())
	var hall := Building.place("hall_22_north")
	alice.enter(hall, 700.0)
	father.enter(hall, 900.0)
	father.mind.senses.be_told(alice.id_of(), hall, 700.0, 1.0)
	goes(10.0, func() -> bool: return alice.run_of().stage == "walks_home")
	check("he finds her and she comes along", alice.run_of().stage == "walks_home" and alife.family.missing().is_empty())
	goes(120.0, func() -> bool: return alice.run_of().stage == "back")
	check("she is home again (%s)" % Building.short(alice.place), alice.is_back_home() and alice.place == Building.place(VanceFamily.HOME))


## Garret stays at home and sends one man or both.
func _sends() -> void:
	check("the two men are the ones in the code", VanceFamily.GUARDS.all(func(id: String) -> bool: return alife.person(id) in _men()))
	for girl: Runaway in [alice, kathrine]:
		alife.band_of(girl)._think = 1e9
	alice.enter(Building.place("hall_24_north"), 500.0)
	for team: int in [1, 2]:
		father.memory.erase("misses")
		alife.family.misses(alice.id_of())
		father.memory.merge({team = team, goes_himself = false}, true)
		for one: Folk in _men():
			one.memory.erase("sent_for")
		goes(40.0, func() -> bool: return alife.family.searchers(alice.id_of()).size() == 2)
		check("with a team of %d he sends %s" % [team, str(alife.family.searchers(alice.id_of()).map(func(one: Folk) -> String: return one.called))], alife.family.searchers(alice.id_of()).size() == team)
	var been := {}
	var out := [0]
	var stands := {}
	goes(700.0, func() -> bool:
		stands[Building.short(father.place)] = stands.get(Building.short(father.place), 0) + 1
		for one: Folk in _men():
			if one.living().job.get("deed", "") == "guard_search":
				been[Building.short(one.place)] = true
		if father.living().job.get("deed", "") == "family_search":
			out[0] += 1
		return game.building.barricade_work > 0.0)
	print("     Garret, ticks by place: ", stands)
	check("they look for her in %s and pull at the furniture (%.2f), and he stays: %s" % [str(been.keys()), game.building.barricade_work, Building.short(father.place)], been.size() > 1 and game.building.barricade_work > 0.0 and out[0] == 0)
	var man: Folk = _men()[0]
	man.memory.looked = 99
	man.memory.erase("has_report")
	man.living().stop()
	goes(300.0, func() -> bool: return man.memory.get("looked", 0) < 99)
	check("he comes home to report (%s)" % Building.short(man.place), man.memory.get("looked", 0) < 99)
	kathrine.enter(Building.place("hall_21_north"), 500.0)
	alife.family.misses(kathrine.id_of())
	man.memory.looked = 99
	man.living().stop()
	goes(300.0, func() -> bool: return alife.family.searchers(kathrine.id_of()).size() > 0)
	check("one of the two goes for Kathrine once she is gone too", alife.family.searchers(kathrine.id_of()).size() == 1 and alife.family.searchers(alice.id_of()).size() == 1)
	alife.family.is_found(alice.id_of())
	alife.family.is_found(kathrine.id_of())
	goes(200.0, func() -> bool: return man.memory.get("sent_for", "") == "")
	check("and is called off when she is back", man.memory.get("sent_for", "") == "")


## A guard finds her, and Garret hears of it when one of them is back.
func _brings() -> void:
	alife.band_of(kathrine)._think = 1e9
	alice.run_of().merge({stage = "goes", floors = [24], asked = {}, denied = 5, accepted = 0}, true)
	alife.family.misses(alice.id_of())
	father.memory.merge({team = 1, goes_himself = false}, true)
	var man: Folk = _men()[0]
	alife.band_of(_men()[1])._think = 1e9
	man.memory.sent_for = alice.id_of()
	var hall := Building.place("hall_22_north")
	alice.enter(hall, 700.0)
	man.enter(hall, 900.0)
	man.mind.senses.be_told(alice.id_of(), hall, 700.0, 1.0)
	goes(15.0, func() -> bool: return alice.run_of().stage == "walks_home")
	check("the guard finds her, she comes along, and Garret does not know yet", alice.run_of().stage == "walks_home" and alife.family.missing() == [alice.id_of()])
	goes(200.0, func() -> bool: return alice.run_of().stage == "back" and alife.family.missing().is_empty())
	check("she is home and Garret has seen her (%s)" % Building.short(alice.place), alice.is_back_home() and alife.family.missing().is_empty())
	goes(60.0, func() -> bool: return man.memory.get("sent_for", "") == "" and not man.memory.has("brings_home"))
	check("the guard is back at his post (%s)" % Building.short(man.place), man.memory.get("sent_for", "") == "" and not man.memory.has("brings_home"))


## One guard at the door, one inside, and nobody of them hides.
func _posts() -> void:
	for girl: Runaway in [alice, kathrine]:
		alife.band_of(girl)._think = 1e9
	var at_door := [0, 0]
	var inside := [0, 0]
	var else_ := {}
	goes(900.0, func() -> bool:
		at_door[1] += 1
		for one: Folk in _men():
			var does := "%s %s%s" % [one.called.left(6), one.living().job.get("deed", "-"), "" if one.living().job.get("there", false) else ", on the way"]
			else_[does] = else_.get(does, 0) + 1
			if one.living().job.get("deed", "") == "guard_family" and one.living().job.get("there", false):
				at_door[0] += 1
			if one.living().job.get("deed", "") == "guard_near" and one.living().job.get("there", false):
				inside[0] += 1
		return false)
	print("     ", else_)
	check("one stands at the door %d%% of the time, one inside beside them %d%%" % [100 * at_door[0] / at_door[1], 100 * inside[0] / at_door[1]], at_door[0] > at_door[1] * 0.25 and inside[0] > at_door[1] * 0.4)
	for one: Folk in _men() + [father]:
		alife.band_of(one).want(Band.Wants.REST)
		one.mind.senses.be_told(Mind.IT, Building.place("hall_22_east"), 300.0, 0.9)
	var hid := [false]
	goes(40.0, func() -> bool:
		for one: Folk in _men() + [father]:
			hid[0] = hid[0] or one.kneels or alife.band_of(one).wants == Band.Wants.HIDE
		return hid[0])
	check("none of them kneels in a corner when it is about", not hid[0])


## Kathrine sat in the hall while she stayed with somebody.
func _inside() -> void:
	var host := _host("apt_2104")
	var life := kathrine.living() as RunawayLife
	kathrine.run_of().merge({stage = "goes", floors = [21], asked = {}, denied = 0, accepted = 0}, true)
	kathrine.enter(Building.place("hall_21_north"), 900.0)
	life.is_let_in(kathrine, "apt_2104", host)
	life.stop()
	life.choose()
	kathrine.mind.senses.be_told(Alife.SOMEBODY, Building.place("hall_21_north"), 400.0, 1.0)
	var out := [false]
	goes(60.0, func() -> bool:
		out[0] = out[0] or kathrine.place != Building.place("apt_2104")
		return out[0])
	check("she stays in there although something makes noise outside (%s)" % Building.short(kathrine.place), not out[0])
	kathrine.enter(Building.place("hall_21_north"), 500.0)
	life.stop()
	life.choose()
	goes(60.0, func() -> bool: return kathrine.place == Building.place("apt_2104"))
	check("chased out of there she goes back in (%s)" % Building.short(kathrine.place), kathrine.place == Building.place("apt_2104"))
	host.enter(Building.place("apt_2506"), 300.0)
	kathrine.enter(Building.place("hall_21_north"), 500.0)
	life.stop()
	life.choose()
	goes(60.0, func() -> bool: return kathrine.run_of().stage == "goes")
	check("and not once nobody is there any more", kathrine.run_of().stage == "goes")


## Somebody who lives there now.
func _host(room: String) -> Civilian:
	var there := alife.alive().map(func(one: Folk) -> String: return one.id_of())
	var added := alife.add(entries.values().filter(func(about: Dictionary) -> bool: return about.id.begins_with(Civilians.ID) and not about.get("family", "") and Building.ROOMS.has(about.home) and about.does != "robs" and not about.id in there)[0]) as Civilian
	alife._comes(added)
	alife.band_of(added).home = room
	alife.band_of(added)._think = 1e9
	added.enter(Building.place(room), 500.0)
	return added


func _witness() -> void:
	var host := _host("apt_2404")
	alife.band_of(alice)._think = 1e9
	alife.band_of(kathrine)._think = 1e9
	alice.run_of().merge({stage = "goes", floors = [24], asked = {}, denied = 0, accepted = 0}, true)
	alife.family.misses(alice.id_of())
	alice.enter(Building.place(Building.ROOMS.apt_2404[1]), 700.0)
	(alice.living() as RunawayLife).is_let_in(alice, "apt_2404", host)
	alice.living().stop()
	alice.living().choose()
	print("     host: ", alife.family.tells_of(host, alice.id_of()))
	check("the host knows where she is", alife.family.clue_of(host, alice.id_of()).get("room", "") == "apt_2404")
	check("nobody can be asked before Garret has told me", not host.am_i_after_her())
	father.talk()
	check("then I can ask about her: %s" % host.words().lost_girl, host.am_i_after_her() and host.words().lost_girl == "Alice")
	var man: Folk = _men()[0]
	man.memory.sent_for = alice.id_of()
	man.memory.sent_for = alice.id_of()
	var other := _host("apt_2402")
	other.enter(Building.place(Building.ROOMS.apt_2404[1]), 420.0)
	man.enter(other.place, 500.0)
	other.memory.erase("girls_seen")
	alife.band_of(man)._think = 1e9
	man.living().stop()
	alife.band_of(man).want(Band.Wants.REST)
	alife.band_of(man).home = ""
	man.facing = -1.0
	goes(3.0, func() -> bool: return man.memory.get("asked_about", {}).size() > 0)
	check("whoever knows nothing gives him nothing to go by", not man.memory.has("clue") and man.memory.get("asked_about", {}).size() > 0)
	other.memory.girls_seen = {alice.id_of(): {room = "apt_2404", at = game.traces.now()}}
	man.memory.erase("asked_about")
	alife.family._asks_around(man)
	check("a neighbor who saw it says where: %s" % str(man.memory.get("clue", {})), man.memory.get("clue", {}).get("room", "") == "apt_2404")
	man.memory.clue = {room = "apt_2404", at = game.traces.now(), id = alice.id_of()}
	alife.band_of(man).home = VanceFamily.HOME
	man.enter(Building.place(Building.ROOMS.apt_2404[1]), 500.0)
	man.living().stop()
	man.living().choose()
	print("     ", man.living().job, " ", _trace(man, 60.0, func() -> bool: return alice.run_of().stage == "walks_home"), man.memory)
	check("the guard knocks there and takes her home (%s, %s)" % [alice.run_of().stage, Building.short(alice.place)], alice.run_of().stage == "walks_home")


func _held() -> void:
	var one := _host("apt_2106")
	alife.band_of(alice)._think = 1e9
	for man: Folk in _men() + [father]:
		alife.band_of(man)._think = 1e9
	kathrine.run_of().merge({stage = "goes", floors = [21], asked = {}, denied = 0, accepted = 0}, true)
	check("nobody takes her out of 2202", not kathrine.can_be_led_away())
	var hall := Building.place(Building.ROOMS.apt_2106[1])
	kathrine.enter(hall, 500.0)
	one.enter(hall, 560.0)
	check("in the hall they can", kathrine.can_be_led_away())
	_men()[0].enter(hall, 900.0)
	check("but not beside a guard", not kathrine.can_be_led_away())
	_men()[0].enter(Building.place(VanceFamily.HOME), 700.0)
	kathrine.is_led_away(one, "apt_2106")
	var farthest := [0.0]
	goes(30.0, func() -> bool:
		alife.band_of(one).travel(one, Building.place("apt_2106"), 600.0, Person.WALKS, STEP)
		if kathrine.place == one.place:
			farthest[0] = maxf(farthest[0], absf(kathrine.x - one.x))
		return kathrine.is_in_that_room())
	check("she walks along into their flat (%s, at most %.0f px behind)" % [Building.short(kathrine.place), farthest[0]], kathrine.is_in_that_room())
	goes(40.0, func() -> bool: return false)
	check("and stays there (%s, %s)" % [Building.short(kathrine.place), str(kathrine.run_of())], kathrine.is_in_that_room() and kathrine.run_of().stage == "held")
	kathrine.goes_free("paid")
	goes(200.0, func() -> bool: return kathrine.run_of().stage == "back")
	check("set free she walks home (%s)" % Building.short(kathrine.place), kathrine.is_back_home())


## Lamps burn although something is about, and the violet ones go up.
func _lamps() -> void:
	for girl: Runaway in [alice, kathrine]:
		alife.band_of(girl)._think = 1e9
	game.uv_lamps.update()
	var flat := Building.place(VanceFamily.HOME)
	var mine := game.uv_lamps.lights.filter(func(light: UvLamps.Light) -> bool: return light.flat != "")
	check("two violet lamps lie in the flat", mine.size() == 2)
	check("the police count three", game.uv_lamps.wanted(first).size() == 3)
	game.building.live[22] = true
	for man: Folk in _men() + [father]:
		man.mind.senses.be_told(Mind.IT, Building.place("hall_22_east"), 300.0, 0.5)
	for node: Node in game.place_called(Building.place(Building.GENERATORS[22][0])).get_children():
		if node is Generator:
			node.has_plug = true
			node.start_for(game, Building.place(Building.GENERATORS[22][0]))
	print("     power ", game.building.has_power(flat), " engine ", game.building.is_engine_on(22))
	goes(500.0, func() -> bool: return game.uv_lamps.of(flat).size() > 0 and DeedsOfLight.SeeToLight.dark_switch(father.living(), father) == null)
	check("every lamp is on", DeedsOfLight.SeeToLight.dark_switch(father.living(), father) == null)
	check("a violet one is up: %s" % str(game.uv_lamps.lights.filter(func(light: UvLamps.Light) -> bool: return light.flat != "").map(func(light: UvLamps.Light) -> Array: return [light.x, light.done])), game.uv_lamps.of(flat).size() > 0)


## Four people at the same spot.
func _room() -> void:
	var flat := Building.place("hall_22_north")
	game.place_called(flat)
	var all: Array = _men() + [father, alice, kathrine]
	for one: Folk in all:
		alife.band_of(one)._think = 1e9
		alife.band_of(one).home = ""
		alife.band_of(one).want(Band.Wants.REST)
		one.enter(flat, 800.0)
		one.start(Soldier.Does.STANDS)
	goes(9.0, func() -> bool: return false)
	var at := all.map(func(one: Folk) -> int: return roundi(one.x))
	at.sort()
	var least := INF
	for i in at.size() - 1:
		least = minf(least, at[i + 1] - at[i])
	print("     ", all.map(func(one: Folk) -> Array: return [one.called, one.x, alife.elbow_room._rank(one), Soldier.Does.keys()[one.does]]))
	check("they make room for each other: %s" % str(at), least >= 26.0)


func _mends() -> void:
	alife.band_of(alice)._think = 1e9
	alife.band_of(kathrine)._think = 1e9
	alife.family.misses(alice.id_of())
	father.living().did("family_search")
	var intercom := DeedsOfFamily._intercom(game)
	check("there is an intercom at home", intercom != null)
	game.building.live[22] = true
	intercom.broken = true
	father.pack.erase("electric_scrap")
	check("he wants scrap for it", father.wants_thing("electric_scrap"))
	father.gets("electric_scrap")
	var way := _trace(father, 200.0, func() -> bool: return not intercom.broken)
	check("he repairs it: %s (%s)" % [str(way), str(father.pack)], not intercom.broken and not "electric_scrap" in father.pack)
	goes(400.0, func() -> bool: return alife.family.calls.size() > 0)
	print("     line: ", intercom.can_speak(game), ", heard by the police: ", alife.family.is_heard_by("police"), ", by the army: ", alife.family.is_heard_by("army"))
	check("and calls for help: %s" % str(alife.family.calls), alife.family.calls.size() > 0)
	father.living().done_at.erase("family_call")
	alife.family.calls_for_help(father, "police")
	check("the police answer him: %s" % str(alife.family.calls[-1]), alife.family.calls[-1].answered == alife.family.is_heard_by("police"))


func _shuts() -> void:
	for one: Runaway in [alice, kathrine]:
		alife.band_of(one)._think = 1e9
	alice.run_of().merge({stage = "back", was_out = true}, true)
	alice.has_run()
	goes(300.0, func() -> bool: return father.living().is_boarded())
	check("with both girls back he nails the door shut", father.living().is_boarded())


func _guards_at() -> Array:
	return _men().map(func(one: Folk) -> String: return "%s %d %s" % [Building.short(one.place), one.x, one.living().job.get("deed", "")])


func _guards() -> void:
	for one: Runaway in [alice, kathrine]:
		alife.band_of(one)._think = 1e9
	var did := {}
	goes(800.0, func() -> bool:
		for one: Folk in _men():
			if one.living()._there > 0.0 or one.living().job.has("busy"):
				did["%s %s" % [one.called, one.living().job.get("deed", "")]] = true
		return "guard_halls" in str(did) and "guard_family" in str(did))
	print("     keep out: ", _men()[0].mind.keep_out.all, _men()[0].mind.keep_out.gas, ", shuns home: ", _men()[0].mind.hive.shuns(Building.place(VanceFamily.HOME)), ", the Mimic lives on ", mimic.lives_on)
	check("they guard the door and walk the halls: %s, now %s" % [str(did.keys()), str(_guards_at())], "guard_halls" in str(did) and "guard_family" in str(did))


func _civilian() -> void:
	await _bring_home("office")
	check("he owes me something", father.owes_thanks() and not father.is_captain())
	var before: Array = game.inventory.carried().filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id)
	father.gives_reward()
	var now: Array = game.inventory.carried().filter(func(item: Item) -> bool: return item != null)
	var floor_: Array = []
	for node in game.level.get_children():
		if node is Stash and node.on_floor:
			floor_ += node.items.filter(func(item: Item) -> bool: return item != null)
	var got := (now + floor_).filter(func(item: Item) -> bool: return item.id in ["p12", "p12_magazine", "bullets_45"])
	print("     had ", before, ", got ", got.map(func(item: Item) -> String: return "%s:%d" % [item.id, _rounds(item)]))
	check("a pistol, two magazines and forty rounds", got.filter(func(item: Item) -> bool: return item.id == "p12").size() == 1 and got.filter(func(item: Item) -> bool: return item.id == "p12_magazine").size() == 2 and got.reduce(func(sum: int, item: Item) -> int: return sum + _rounds(item), 0) == 40)
	check("and only once", not father.owes_thanks())


func _rounds(item: Item) -> int:
	return item.count if item.id == "bullets_45" else item.rounds


func _cop() -> void:
	await _bring_home("police")
	check("he knows that I am from the police", father.is_captain() and father.owes_thanks())
	if not alife.custody.has_method("moves_in"):
		check("nobody can move into the base yet, and he does not offer it", not father.could_move_down())
		Careers.chosen = "office"
		return
	check("he offers to come down", father.could_move_down())
	var says := father.moves_down()
	check("they come down to the base: %s" % says, says == "goes_down")
	goes(400.0, func() -> bool: return alife.family.all().filter(func(one: Folk) -> bool: return alife.custody.lives_here(one)).size() >= 4)
	check("and live there: %s" % str(alife.family.all().filter(func(one: Folk) -> bool: return alife.custody.lives_here(one)).map(func(one: Folk) -> String: return one.called)), alife.family.all().filter(func(one: Folk) -> bool: return alife.custody.lives_here(one)).size() >= 4)
	Careers.chosen = "office"


func _bring_home(career: String) -> void:
	Careers.chosen = career
	alife.band_of(father)._think = 1e9
	alife.band_of(kathrine)._think = 1e9
	alice.run_of().merge({stage = "goes", floors = [24], asked = {}, denied = 3, accepted = 0}, true)
	alife.family.misses(alice.id_of())
	game.resume(Building.place(VanceFamily.HOME), 600.0)
	await wait(0.2)
	alice.enter(game.level.scene_file_path, 560.0)
	var says := alice.comes_home_with_me()
	check("she comes with me (%s)" % says, says == "comes" and alife.partners.has(alice))
	father.enter(game.level.scene_file_path, 760.0)
	father.mind.senses.be_told(alice.id_of(), father.place, alice.x, 1.0)
	goes(4.0, func() -> bool: return father.owes_thanks())
	check("her father has her back", alice.is_back_home() and not alife.partners.has(alice) and alife.family.missing().is_empty())


func _vanishes() -> void:
	game.resume(Building.place("hall_23_south"), 500.0)
	await wait(0.2)
	alice.enter(game.level.scene_file_path, 560.0)
	alice.run_of().merge({stage = "goes", floors = [23], asked = {}, denied = 0, accepted = 0}, true)
	var bodies: int = game.carrion.all().size()
	alice.be_shot(500.0, 9.0, first)
	check("a bullet does nothing to her", alice.is_fit() and alice.needs.levels.health > 0.9)
	alice.yields.go(Surrender.Pose.LIES)
	alice.yields.cuff()
	check("she never lies down before a gun or wears handcuffs", alice.yields.pose == Surrender.Pose.STANDS and not alice.yields.cuffed)
	mimic.enter(alice.place, 600.0) if mimic.has_method("enter") else mimic.set("place", alice.place)
	mimic.x = 590.0
	mimic.state = Mimic.State.PURSUE
	check("the Mimic gets her", alife.seize(alice, true) and not alice.is_out())
	check("there is no body and nothing to search (%d)" % game.carrion.all().size(), game.carrion.all().size() == bodies and game.level.get_children().any(func(node: Node) -> bool: return node is Vanishing))
	check("she will come back as something else", alife.family.taken.has(alice.id_of()))
	mimic.state = Mimic.State.ROAM
	mimic.place = Building.place("stairs_26")
	alife.family.taken[alice.id_of()].at = game.traces.now()
	game.resume(Building.place("apt_2506"), 600.0)
	await wait(0.2)
	while not game.converts.is_full():
		game.converts.make()
	var many := game.converts.counted().size()
	print("     nest ", mimic.nest, ", shown ", game.shown_place(), ", most ", Cast.of("convert", "most"), ", on the map: ", GameMap.has_converts())
	alife.family.run()
	check("and does: %s" % str(game.converts.alive().map(func(one: Convert) -> String: return "%s in %s" % [one.called, Building.short(one.place)])), game.converts.alive().any(func(one: Convert) -> bool: return one is TurnedDaughter))
	check("also with %d of them about, as she does not count" % many, many == Converts.MOST and game.converts.counted().size() == many and game.converts.alive().size() == many + 1)
	game.converts.counted()[0].die()
	check("and there is room for another one with her there", not game.converts.is_full())


func _turned() -> void:
	game.resume(Building.place("hall_22_north"), 500.0)
	await wait(0.2)
	var it := game.converts.make_daughter("kathrine_vance", Building.place("hall_22_north"), 900.0)
	it.asks_from = 0.0
	check("she looks as before from outside: %s" % Names.describe(it), Names.describe(it) == "Girl in a school uniform")
	check("she goes home first", it._door_to_try() == VanceFamily.HOME)
	it.show_themselves()
	it.facing = -1.0
	it.open_up()
	var movements := {}
	for i in 60:
		it.live(0.1)
		it.show_themselves()
		movements[it._movement()] = true
	check("with an open face she has movements of her own: %s" % str(movements.keys()), movements.has("scream") and (movements.has("run") or movements.has("stand") or movements.has("reach")))
	var bodies: int = game.carrion.all().size()
	it.die()
	check("shot, she comes apart without a body", not it.is_out() and game.carrion.all().size() == bodies)


func _bullets() -> void:
	var it := game.converts.make_daughter("alice_vance", Building.place("hall_22_north"), 900.0)
	check("she takes %d bullets" % it.bears(), it.bears() >= 6 and it.bears() <= 14)


func _pictures() -> void:
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	_at_home()
	if OS.has_environment("ONLY_TIGHT"):
		await _tight()
		return
	if OS.has_environment("ONLY_TURNED"):
		await _opens(OS.get_environment("ONLY_TURNED"), Building.place("hall_24_north"))
		return
	var flat := Building.place(VanceFamily.HOME)
	game.resume(flat, 700.0)
	await wait(0.3)
	game.level.set_power(true)
	for node: Node in game.level.find_children("*", "", true, false):
		if node is LightSwitch:
			node.turn(true)
	game.survivor.facing = 1.0
	for shot: Array in [[father, 790.0], [alice, 850.0], [kathrine, 905.0], [_men()[0], 645.0], [_men()[1], 590.0]]:
		alife.band_of(shot[0])._think = 1e9
		shot[0].enter(flat, shot[1])
	await wait(0.6)
	for one: Folk in alife.family.all():
		one.facing = signf(game.survivor.world_x - one.x)
		one.show_himself(0.1)
	await _shoot("family")
	alife.band_of(alice).wants = Band.Wants.REST
	alice.start(Soldier.Does.STANDS)
	alice._for = 9.0
	kathrine.start(Soldier.Does.SLEEPS)
	for one: Folk in [alice, kathrine]:
		one.show_himself(0.1)
	await _shoot("rests")
	if OS.has_environment("ONLY_FAMILY"):
		return
	alife.set_process(true)
	for each: Array in [["alice_vance", "hall_24_north"], ["kathrine_vance", "hall_24_north"]]:
		await _opens(each[0], Building.place(each[1]))
	for each: Array in [[alice, "hall_24_north", "alice", 960.0, 700.0], [kathrine, "hall_22_north", "kathrine", 420.0, 700.0]]:
		await _runs_by(each[0], Building.place(each[1]), each[2], each[3], each[4])


func _runs_by(one: Runaway, hall: String, called: String, from: float, me: float) -> void:
	alife.band_of(one)._think = 0.0
	game.resume(hall, me)
	await wait(0.2)
	game.level.set_power(true)
	one.run_of().from = game.traces.now()
	one.living().what_next(one)
	one.enter(hall, from)
	await wait(0.5)
	one.enter(hall, me - signf(one.x - from) * absf(me - from)) # she comes towards me and runs past, whichever way she goes
	await _film(called + "_runs", 4.5, func(_time: float) -> void: game.survivor.facing = signf(one.x - game.survivor.world_x))


## One with open legs where there is little room: stairs, the end of a hall, small rooms, and a door.
func _tight() -> void:
	var it := game.converts.make_daughter("alice_vance", Building.place("laundry_23"), 300.0)
	it.start(Convert.Does.PROWLS)
	it.unmasked = true
	it._body.remove_from_group("alive") # seen in the dark, too, see Sight
	for each: Array in [["stairs_26", 600.0, 1], ["stairs_26", 700.0, 1], ["stairs_26", 780.0, 1], ["stairs_24", 205.0, -1], ["hall_24_north", 90.0, -1], ["apt_2403_closet", 215.0, 1], ["apt_2403", 570.0, -1]]:
		var where := Building.place(each[0])
		game.resume(where, each[1] - 105.0 * each[2])
		await wait(0.2)
		game.level.set_power(true)
		game.survivor.facing = each[2]
		it.place = where
		it.x = each[1]
		it.facing = -each[2]
		it._clip = "walk"
		it._way = 30.0
		it.show_themselves()
		check("%s: she is there, %s" % [each[0], it._movement()], it.visible)
		await _shoot("tight_%s_%d" % [each[0], each[1]], "jpg")
	var hall := Building.place("hall_24_north")
	var door: Array = game.building.ways(hall).filter(func(way: Array) -> bool: return way[3] == Building.Way.DOOR and "apt_" in way[0])[0]
	var back: Array = game.building.way_to(door[0], hall)
	game.resume(hall, back[2] - 150.0)
	await wait(0.2)
	game.level.set_power(true)
	it.place = door[0]
	it.x = door[2]
	it.enter(hall, back[2])
	await _film("tight_door", 2.0, func(_time: float) -> void:
		it._clip = "walk"
		it.show_themselves())


func _opens(id: String, hall: String) -> void:
	PixelLight.restless = 1.0 # with all that it does to the picture
	game.resume(hall, 660.0)
	await wait(0.2)
	game.level.set_power(true)
	var it := game.converts.make_daughter(id, hall, 900.0) # under the lamp
	it.asks_from = INF
	it.start(Convert.Does.STAYS)
	it.facing = -1.0
	if DisplayServer.get_name() != "headless":
		Folk.dressed(it._dressed_as()).get_image().save_png(folder.path_join(id + "_disguise.png"))
	var open_since := [-1.0]
	await _film(id + "_turned", 7.6, func(time: float) -> void:
		var delta := 1.0 / 30.0
		game.survivor.facing = 1.0
		if time > 0.8 and it.does == Convert.Does.STAYS:
			it.facing = -1.0
			it.open_up()
		if it.is_open() and it.does != Convert.Does.OPENS_UP and open_since[0] < 0.0:
			open_since[0] = time
		var since: float = time - open_since[0] if open_since[0] >= 0.0 else -1.0
		if since >= 0.0 and since < 2.8: # it stands there first, then comes on slowly, so that one can see how it moves
			it._time += delta
			it._clip = "walk" if since > 1.4 else "idle"
			if since > 1.4:
				it.x -= 40.0 * delta
				it._way += 40.0 * delta
		elif it.does != Convert.Does.STAYS:
			it.live(delta)
		it.show_themselves()
		game.converts.distortion.run(delta))
	it.place = Building.place("stairs_26") # before it gets me
	it.show_themselves()


func _shoot(called: String, kind := "png") -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in 4 if kind == "png" else 1:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if kind == "png":
		image.save_png(folder.path_join(called + ".png"))
	else:
		image.save_jpg(folder.path_join(called + ".jpg"), 0.92)
	RenderingServer.render_loop_enabled = false


## 30 pictures a second, to be joined with ffmpeg.
func _film(called: String, seconds: float, each := Callable()) -> void:
	for i in int(seconds * 30.0):
		if i % 20 == 0 and DisplayServer.get_name() == "headless":
			for one: Folk in alife.family.all():
				print("     ", called, " ", one.called, " ", one.place, " ", one.x, " ", one.visible, " ", one.living().job.get("deed", ""), " ", alife.is_processing())
		if each.is_valid():
			each.call(i / 30.0)
		await get_tree().process_frame
		await _shoot("%s_%03d" % [called, i], "jpg")

