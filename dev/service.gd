extends "res://dev/requests.gd"
## What people who live here and people in uniform say to each other: `Godot dev/service.tscn -- part`, or nothing for all of
## them, or a folder for pictures. See ServiceTalk.

const SERVICE := ["words", "whole", "military", "conditions", "police", "guests", "camp", "seldom", "hears"]


func _all_parts() -> Array:
	return SERVICE


func officer(x: float, called := "Officer Nina Kowalski") -> Officer:
	var one := put("test_officer_%d" % alife.people.size(), "police", HALL, x, {does = "guards", home = "apt_2404", pack = [], gun = "p12", rounds = 12, brave = 0.8, careful = 0.3, loud = 0.4, temper = 0.1, sleeps = [2.0, 3.0]}) as Officer
	one.called = called
	return one


func sailor(x: float, which := 0) -> Soldier:
	var man: Soldier = game.squad._all[which]
	game.squad.men.assign([man])
	man.does = Soldier.Does.STANDS
	man.enter(Building.place(HALL), x)
	return man


func meets(one: Soldier, other: Soldier) -> Array:
	alife.social._next.clear()
	alife.social._next[Social.pair_key(one, other)] = 0.0
	alife.social._next_served.clear()
	game.speech._exchanges.clear()
	if not alife.social.meet(one, other):
		return []
	var said: Array = game.speech._exchanges[-1].lines.map(func(line: Array) -> String: return line[1])
	for i in 400:
		game.speech._go_on(0.1)
	alife.social.talking.clear()
	return said


## Everything in the lists is sound: known kinds, known conditions, and everybody who speaks.
func _words() -> void:
	var one := neighbor()
	var man := sailor(760.0)
	var police := officer(800.0)
	var bad := []
	var seen := {}
	for list: Array in [ServiceTalk.MILITARY, ServiceTalk.POLICE, ServiceTalk.COLLEAGUES]:
		var who: Soldier = police if list == ServiceTalk.COLLEAGUES else one
		var uniform: Soldier = police if list == ServiceTalk.POLICE else man
		for talk: Array in list:
			for what: String in talk[1].split(" ", false):
				ServiceTalk.holds(game, who, uniform, what)
			var lines := ServiceTalk.lines_of(game, who, uniform, talk)
			var sound: bool = SocialTalk.ALL.has(talk[0]) and lines.size() in range(2, 6) and not seen.has(talk[2][0])
			seen[talk[2][0]] = true
			for i in talk[2].size():
				var said: String = lines[i][1]
				sound = sound and talk[2][i].left(2) in ["c ", "s "] and not "{" in said and said.length() < 100 and (i == 0 or talk[2][i][0] != talk[2][i - 1][0])
			if not sound:
				bad.append(talk[2][0])
	check("all %d conversations are whole: %s" % [seen.size(), bad], bad.is_empty() and seen.size() > 120)


func _whole() -> void:
	var one := neighbor()
	for uniform: Soldier in [sailor(760.0), officer(800.0)]:
		var fits := 0
		for kind: String in SocialTalk.ALL:
			var talk := ServiceTalk.pick(game, one, uniform, kind)
			fits += 1 if talk else 0
		check("there is something for every mood", fits == SocialTalk.ALL.size())


func _military() -> void:
	var one := neighbor()
	var man := sailor(one.x + 70.0)
	var openers := {}
	for i in 25:
		var said := meets(one, man)
		if said.is_empty():
			continue
		if i < 6:
			print("      ", said)
		openers[said[0]] = openers.get(said[0], 0) + 1
	check("a resident and a soldier talk, and it does not repeat (%d of 25)" % openers.size(), openers.size() >= 18)
	for i in 30:
		if meets(one, man).size() < 2:
			check("they never run out of words", false)
			return
	check("they never run out of words", true)


func _conditions() -> void:
	var one := neighbor()
	var man := sailor(one.x + 70.0)
	var holds := func(what: String) -> bool: return ServiceTalk.holds(game, one, man, what)
	check("a stranger with a home, who was not hurt and saw nothing", holds.call("stranger") and holds.call("home") and not holds.call("wounded") and not holds.call("saw_it") and not holds.call("rescued"))
	one.mind.senses.be_told(Mind.IT, one.place, 900.0)
	check("told of it is not seen", holds.call("knows_it") and not holds.call("saw_it"))
	check("nobody of theirs is missing", not holds.call("lost_one"))
	alife.teams.tags["conner"] = {called = "PFC Conner Wells", side = "military", she = false, place = one.place, x = 0.0, at = -100.0, asked = false, accepted = false, done = false}
	man.mind.trauma.loses("conner", "told", one.place)
	check("until one is, by the last name", holds.call("lost_one") and ServiceTalk.words(game, one, man).dead == "Wells")
	alife.teams.tags.clear()
	check("each only says what is theirs", holds.call("james") and not holds.call("conner"))
	game.squad.rescue.with[one.id_of()] = {sampled = true, result_at = game.traces.now() + 2.0, clean = false, man = man}
	check("who waits for the result knows for how long (%s)" % ServiceTalk.words(game, one, man).Hours, holds.call("waiting") and not holds.call("stranger") and ServiceTalk.words(game, one, man).Hours == "About two hours")
	game.squad.rescue.with.clear()


func _police() -> void:
	var one := neighbor()
	var cop := officer(one.x + 70.0)
	var openers := {}
	for i in 25:
		var said := meets(cop, one)
		if said.is_empty():
			continue
		if i < 6:
			print("      ", said)
		openers[said[0]] = true
	check("a resident and an officer talk (%d of 25)" % openers.size(), openers.size() >= 18)
	check("by the last name too, not only the rank", cop.spoken_name().ends_with(" Kowalski") and alife.social.name_of(cop.id_of()) == cop.spoken_name())
	var holds := func(what: String) -> bool: return ServiceTalk.holds(game, one, cop, what)
	check("no cuffs, nothing taken", not holds.call("cuffed") and not holds.call("robbed") and not holds.call("helps"))
	one.memory.was_cuffed = game.traces.now()
	one.memory.helps_police = game.traces.now()
	alife.social.did(cop, "robbed", one)
	check("what the police did is talked about", holds.call("cuffed") and holds.call("robbed") and holds.call("helps"))
	cop.living().job = {deed = "search", place = cop.place, x = cop.x}
	check("not in the middle of a search", meets(cop, one).is_empty())


func _guests() -> void:
	var cop := officer(700.0)
	var all := []
	for i in 4:
		var one := one_who("settles", HALL, 740.0 + 20.0 * i)
		alife.custody.settle(one, false)
		all.append(one)
	check("they are guests", all.all(ServiceTalk.is_guest) and ServiceTalk.guests(game) == 4)
	check("and have time for a word", all.all(func(one: Civilian) -> bool: return ServiceTalk.may_talk(game, one)))
	check("with an officer beside them", meets(cop, all[0]).size() >= 2)
	check("four are a full house (%s)" % ServiceTalk.words(game, all[0], cop).guests, ServiceTalk.holds(game, all[0], cop, "full") and ServiceTalk.words(game, all[0], cop).guests == "four")
	var crowd := 0
	for i in 40:
		ServiceTalk._told.clear()
		crowd += 1 if "full" in ServiceTalk.pick(game, all[0], cop, "chat")[1] else 0
	check("and it comes up now and then (%d of 40)" % crowd, crowd > 2 and crowd < 25)


func _camp() -> void:
	var one := neighbor()
	var man := sailor(one.x + 70.0)
	game.squad.task = Squad.Task.CAMP
	game.squad.rescue.with[one.id_of()] = {sampled = true, result_at = game.traces.now() + 3.0, clean = false, man = man}
	check("who is with the soldiers has no time, but talks", not alife.social.has_time(one) and ServiceTalk.may_talk(game, one))
	var got := meets(one, man)
	check("while they wait: %s" % [got], got.size() >= 2)
	game.squad.rescue._check = {one = one, man = man, step = Rescue.Step.SAMPLE, time = 0.0}
	check("not under the needle", meets(one, man).is_empty())
	game.squad.rescue._check = {}
	game.squad.rescue.with.clear()


## A camp full of people is not one long conversation.
func _seldom() -> void:
	var man := sailor(760.0)
	var all := []
	for i in 4:
		all.append(one_who("settles", HALL, 700.0 + 25.0 * i))
	var began := 0
	alife.social._next_served.clear()
	var hours := 0.0
	while hours < 2.0:
		for one: Civilian in all:
			if alife.social.meet(one, man):
				began += 1
				game.speech._exchanges.clear()
				alife.social.talking.clear()
		game.clock.advance(0.01)
		hours += 0.01
	check("four people and a soldier begin %d talks in two hours" % began, began >= 4 and began <= 17)


func _hears() -> void:
	var one := neighbor()
	for uniform: Soldier in [sailor(760.0), officer(800.0)]:
		var it := {who = Mind.IT, place = one.place, x = 500.0, at = game.traces.now(), how = "saw"}
		var lines := FolkTalk.between(game, one, uniform, [it])
		check("told of the monster: %s" % lines[1][1], lines[1][1] in ServiceTalk.HEARS[ServiceTalk.side_of(uniform)].it)


func _shots(what: String) -> void:
	alife.are_still = true
	alife.set_process(true) # it draws them
	for part in 2:
		alife.set_process(true)
		var one := one_who("settles", HALL, 690.0, {woman = part == 0, name = ["Emi Sato", "Tom Reiter"][part]}, "apt_2404")
		one.memory.met = true
		game.resume(Building.place(HALL), 560.0)
		await wait(0.6)
		game.level.set_power(true)
		var uniform: Soldier = sailor(770.0) if part == 0 else officer(770.0)
		uniform.memory.met = true
		for i in 3:
			one.show_himself(0.1)
			uniform.show_himself(0.1)
		var list: Array = ServiceTalk.MILITARY if part == 0 else ServiceTalk.POLICE
		var talk: Array = list.filter(func(each: Array) -> bool: return each[2][0] == ["c How do I know it's you at the door?", "c Did you try the radio?"][part])[0]
		alife.social.begin(one, uniform, ServiceTalk.lines_of(game, one, uniform, talk))
		one.facing = 1.0
		uniform.facing = -1.0
		await wait(3.5)
		await _take(what, ["with_soldier", "with_police"][part])
		game.speech._exchanges.clear()
		alife.social.talking.clear()
		uniform.enter(Building.place("hall_26_north"), 300.0)
		alife.remove(one)
