extends "res://dev/service.gd"
## What goes through people's heads and when they say it: `Godot dev/thoughts.tscn -- part`, or nothing for all of them, or a
## folder for pictures. See Thoughts.

const THOUGHTS := ["words", "sees", "unseen", "close", "tones", "killers", "days", "aloud", "told", "finds", "shared", "hush", "others", "uniforms", "asks", "often", "keeps", "false"]

var t: Thoughts


func _all_parts() -> Array:
	return THOUGHTS


func _prepare() -> void:
	t = alife.thoughts
	t._said.clear()
	t._quiet_until.clear()


## Two residents in the hall who see each other.
func pair(likes := 0.0) -> Array:
	_prepare()
	var one := neighbor()
	one.called = "Dana Trial"
	var other := one_who("settles", HALL, one.x + 80.0, {}, "apt_2408")
	other.called = "Marcus Hill"
	for each: Array in [[one, other], [other, one]]:
		each[0].mind.opinions.all.clear()
		each[0].facing = signf(each[1].x - each[0].x)
		if likes:
			each[0].mind.opinions.remember("deep" if likes > 0.0 else "insult", each[1].id_of(), "me", "", "", likes)
		each[0].mind.senses.notice(each[1].id_of(), each[0].place, each[1].x, "saw")
		each[0].mind.senses._of(each[1].id_of()).has_it = true
		each[0].data.temper = 0.1
	return [one, other]


## Marcus dies in front of Dana.
func loses(likes := 30.0, by: Object = null) -> Civilian:
	var two := pair(likes)
	game.mimic.place = two[0].place if by is Mimic else ""
	if by is Mimic:
		game.mimic.x = two[1].x + 40.0
	if by:
		two[0].mind.senses.notice(Alife.id_of(by), two[0].place, two[1].x + 40.0, "saw")
		two[0].mind.senses._of(Alife.id_of(by)).has_it = true
	alife.lose(two[1], by)
	two[0].mind.senses.close_eyes()
	return two[0]


func loss_of(one: Soldier) -> Dictionary:
	return one.mind.losses[0] if one.mind.losses else {}


func _words() -> void:
	_prepare()
	var one := neighbor()
	var bad := []
	var all := 0
	for close: String in ThoughtsTalk.LOSS:
		for phase: String in ["fresh", "later"]:
			for by: String in ["", Mind.IT, "player"]:
				for how: String in ["saw", "told"]:
					var loss := {id = "x", name = "Marcus", close = close, how = how, by = by, kind = "civilian", at = game.traces.now() - (0.0 if phase == "fresh" else 40.0), said = -INF}
					for i in 12:
						for who: Soldier in [one, officer(820.0) if i == 0 else one, squad.men[0]]:
							var line := t.loss_words(who, loss)
							all += 1
							if "{" in line or line.length() > 90 or line[0] != line[0].to_upper():
								bad.append(line)
	check("%d lines about the dead are whole: %s" % [all, bad], bad.is_empty())
	bad = []
	for list: Dictionary in [ThoughtsTalk.OTHER, ThoughtsTalk.POLICE_OTHER, ThoughtsTalk.MILITARY_OTHER]:
		for what: String in list:
			if not ThoughtsTalk.OTHER.has(what):
				bad.append(what)
	check("every thought has a condition: %s" % [bad], bad.is_empty())


func _sees() -> void:
	var one := loses(30.0)
	check("they remember whom they saw die: %s" % loss_of(one), loss_of(one).get("name", "") == "Marcus" and loss_of(one).close == "close" and loss_of(one).how == "saw")
	for i in 6:
		print("      ", t.loss_words(one, loss_of(one)))


func _unseen() -> void:
	var two := pair(30.0)
	two[0].enter(Building.place("hall_24_north"), 500.0)
	alife.lose(two[1], null)
	check("whoever was not there knows nothing", two[0].mind.losses.is_empty() and t._picks(two[0]).get("what", "") != "loss")


func _close() -> void:
	for at: Array in [[30.0, "close"], [5.0, "known"], [-30.0, "foe"], [0.0, "stranger"]]:
		var one := loses(at[0])
		check("%s: %s" % [at[1], t.loss_words(one, loss_of(one))], loss_of(one).close == at[1])
		if at[1] == "stranger":
			check("no name for a stranger", not "Marcus" in t.loss_words(one, loss_of(one)))


func _tones() -> void:
	var one := loses(30.0)
	one.mind.brave = 0.5
	one.needs.levels.sanity = 1.0
	check("how they grieve is how they sound (%s)" % one.mind.trauma.way(), Thoughts.tone_of(one) == Thoughts.WAYS[one.mind.trauma.way()])
	one.mind.trauma.all.clear()
	check("most are sad", Thoughts.tone_of(one) == "sad")
	one.mind.brave = 0.1
	check("the timid are scared", Thoughts.tone_of(one) == "scared")
	one.mind.brave = 0.9
	check("the brave keep calm", Thoughts.tone_of(one) == "calm")
	one.data.temper = 0.9
	check("and some get angry", Thoughts.tone_of(one) == "angry")


func _killers() -> void:
	var one := loses(30.0, game.mimic)
	var said := {}
	for i in 60:
		said[t.loss_words(one, loss_of(one))] = true
	check("they saw that it was the monster: %s" % loss_of(one).by, loss_of(one).by == Mind.IT and said.has("That thing killed Marcus. I saw it."))
	one = loses(30.0, game.survivor)
	check("or the survivor, and say it to their face: %s" % t.loss_words(one, loss_of(one), true), loss_of(one).by == "player" and "you" in t.loss_words(one, loss_of(one), true).to_lower())
	check("to others: %s" % t.loss_words(one, loss_of(one)), true)


## It comes back for days, and less and less.
func _days() -> void:
	var one := loses(30.0)
	var before := []
	for days: float in [0.0, 5.0, 15.0, 31.0]:
		var loss := loss_of(one).duplicate()
		one.mind.losses = [loss]
		loss.at = game.traces.now() - days * 24.0
		one.mind.trauma.all[0].at = loss.at
		var many := 0
		for i in 200:
			many += 1 if t._picks(one).get("what", "") == "loss" else 0
		before.append(many)
	check("of 200 thoughts, today, after five, fifteen and thirty-one days: %s" % [before], before[0] > before[1] - 20 and before[1] > before[2] and before[2] > 5 and before[3] == 0)


func _aloud() -> void:
	var one := loses(30.0)
	var at: int = game.records.said.size()
	t.says(one, t._of_loss(one, loss_of(one)))
	check("aloud, to nobody: %s" % game.records.said[-1].words, game.records.said.size() == at + 1 and "Marcus" in game.records.said[-1].words)
	check("and not again right away", t._picks(one).get("what", "") != "loss" and not t._can_speak(one))


## Somebody who knew them hears of it for the first time.
func _told() -> void:
	var one := loses(30.0)
	var friend := one_who("settles", HALL, one.x + 90.0, {}, "apt_2406")
	friend.mind.opinions.remember("deep", loss_of(one).id)
	var lines := [[one, t.loss_words(one, loss_of(one))]] + t._replies(one, friend, loss_of(one))
	for line: Array in lines:
		print("      ", line[1])
	check("they are shocked, and it is on their mind from now on", lines.size() == 3 and loss_of(friend).get("how", "") == "told")
	check("later: %s" % t.loss_words(friend, loss_of(friend)), t.loss_words(friend, loss_of(friend)) in ThoughtsTalk.TOLD.map(func(line: String) -> String: return line.format({name = "Marcus"})))


## Coming upon the body of somebody they knew is no news from others any more.
func _finds() -> void:
	var one := loses(30.0)
	var id: String = loss_of(one).id
	var friend := one_who("settles", HALL, one.x + 90.0, {}, "apt_2406")
	t.found_dead(friend, Thoughts.BODY + id)
	check("a stranger's body is nobody they miss", friend.mind.losses.is_empty())
	friend.mind.opinions.remember("deep", id)
	t.found_dead(friend, Thoughts.BODY + id)
	friend.mind.found[Thoughts.BODY + id] = game.traces.now()
	check("they found somebody they knew: %s" % t.loss_words(friend, loss_of(friend)), loss_of(friend).get("how", "") == "found" and "Marcus" in t.loss_words(friend, loss_of(friend)))
	var got: Array = t._replies(one, friend, loss_of(one))
	check("and are not surprised: %s" % got[0][1], got.size() == 1 and got[0][1] in ThoughtsTalk.SHARES_FOUND)


func _shared() -> void:
	var one := loses(30.0)
	var other := one_who("settles", HALL, one.x + 90.0, {}, "apt_2406")
	other.mind.losses = [loss_of(one).duplicate()]
	check("both saw it: %s" % t._replies(one, other, loss_of(one))[0][1], t._replies(one, other, loss_of(one)).size() == 1)
	other.mind.losses.clear()
	other.mind.opinions.remember("deep", one.id_of(), "me", "", "", 30.0)
	check("a friend: %s" % t._replies(one, other, loss_of(one))[0][1], t._replies(one, other, loss_of(one))[0][1] in ThoughtsTalk.COMFORTS)
	other.mind.opinions.all.clear()
	other.mind.opinions.remember("insult", one.id_of(), "me", "", "", -10.0)
	check("somebody cold: %s" % t._replies(one, other, loss_of(one))[0][1], t._replies(one, other, loss_of(one))[0][1] in ThoughtsTalk.COLD)


func _hush() -> void:
	var one := loses(30.0)
	check("they could say it", t._can_speak(one))
	one.mind.senses.notice(Mind.IT, one.place, one.x + 300.0, "saw")
	check("not while they know that it is near", not t._can_speak(one))


func _others() -> void:
	_prepare()
	var one := neighbor()
	one.needs.levels.food = 0.1
	check("starving", t.fits(one, "starving") > 0.0 and t.fits(one, "hungry") == 0.0)
	one.needs.levels.food = 0.9
	check("not hungry", t.fits(one, "starving") == 0.0 and t.fits(one, "hungry") == 0.0)
	check("never saw it", t.fits(one, "saw_it") == 0.0 and t.fits(one, "holes") == 0.0)
	one.mind.met_it = game.traces.now() - 1.0
	check("saw it an hour ago", t.fits(one, "saw_it") > 2.0)
	check("grateful to nobody", t.fits(one, "grateful") == 0.0)
	one.mind.opinions.remember("fed", "player")
	check("grateful to me: %s" % t._of_other(one, "grateful").words, t.fits(one, "grateful") > 0.0 and not "{" in t._of_other(one, "grateful").words)


func _uniforms() -> void:
	var two := pair(0.0)
	var cop := officer(two[1].x - 60.0)
	cop.facing = 1.0
	var man := sailor(two[1].x + 60.0)
	man.facing = -1.0
	alife.lose(two[1], null)
	check("an officer: %s" % (t.loss_words(cop, loss_of(cop)) if loss_of(cop) else "nothing"), not loss_of(cop).is_empty())
	check("a soldier: %s" % (t.loss_words(man, loss_of(man)) if loss_of(man) else "nothing"), not loss_of(man).is_empty())
	two[0].mind.losses.clear()
	two[0].x = man.x - 90.0
	t.soldier_died(man, null)
	check("a resident about a soldier: %s" % (t.loss_words(two[0], loss_of(two[0])) if loss_of(two[0]) else "nothing"), loss_of(two[0]).get("kind", "") == "soldier")
	man.mind.losses.clear()


func _asks() -> void:
	var one := loses(30.0)
	check("nothing on their mind yet", t.answer(one) == "")
	one.mind.thought = t._of_loss(one, loss_of(one))
	one.ask_after()
	check("How are you holding up? %s" % one.memory.answer, "Marcus" in one.memory.answer)


## Four people in one place for a day.
func _often() -> void:
	_prepare()
	var all := []
	for i in 4:
		all.append(one_who("settles", HALL, 640.0 + 220.0 * i))
	t._next.clear()
	var at: int = game.records.said.size()
	var hours := 0.0
	while hours < 24.0:
		t._wait = 0.0
		t.run(1.0)
		game.speech._exchanges.clear()
		alife.social.talking.clear()
		game.clock.advance(0.02)
		hours += 0.02
	var said: int = mini(game.records.said.size() - at, Records.SAID_MOST)
	check("four people say %d thoughts in a day" % said, said >= 12 and said <= 60)


func _keeps() -> void:
	var one := loses(30.0)
	one.mind.thought = t._of_loss(one, loss_of(one))
	var kept: Dictionary = one.mind.to_save()
	one.mind.losses = []
	one.mind.thought = {}
	one.mind.from_save(kept)
	check("a saved game keeps it", loss_of(one).get("name", "") == "Marcus" and one.mind.thought.has("words"))
	var pages := WatchPages.new(game)
	pages.who = one
	var shown := pages.memory()
	check("and the screen for watching shows it: %s, %s" % [shown[1].words, shown[2].words], shown[1].words == one.mind.thought.words and shown.any(func(block: Dictionary) -> bool: return "Marcus" in str(block.get("words", ""))))


func _false() -> void:
	_prepare()
	var it := game.converts.make()
	it.does = Convert.Does.ROAMS
	it.mind.met_it = game.traces.now()
	check("what only looks like a person misses nobody", it.mind.losses.is_empty() and ThoughtsTalk.CONVERTS.all(func(line: String) -> bool: return not "{" in line))


func _shots(what: String) -> void:
	alife.set_process(true)
	alife.are_still = true
	var one := loses(30.0)
	one.memory.met = true
	var friend := one_who("settles", HALL, one.x + 90.0, {woman = true, name = "Emi Sato"}, "apt_2406")
	friend.memory.met = true
	friend.mind.opinions.remember("deep", one.id_of(), "me", "", "", 30.0)
	friend.mind.losses = [loss_of(one).duplicate()]
	game.resume(Building.place(HALL), one.x - 150.0)
	await wait(0.6)
	game.level.set_power(true)
	t.says(one, t._of_loss(one, loss_of(one)), friend)
	one.facing = 1.0
	friend.facing = -1.0
	await wait(5.0)
	await _take(what, "about_the_dead")
