class_name DeedsOfPeople
extends RefCounted
## What people want from each other: an answer, a meal, help, or what is in the other one's pockets. They only ever go
## after somebody whom they saw or heard, or knock at a door without knowing who is behind it.


## Whether there is anybody else. Everything in the building gets to hear that.
class CallOut:
	extends Deed

	func _init() -> void:
		words = "calls out"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var loud := clampf(one.data.loud + (one.anxiety - Company.AT_FIRST) * 0.8, 0.0, 1.0) # loneliness makes everybody call out
		if loud < 0.4 or life.is_boarded() or not life.is_due("call_out", lerpf(9.0, 2.5, loud)) or one.mind.knows_that("noise") or one.mind.sure_of(Mind.IT) > 0.2:
			return {}
		var to := one.mind.stalest(life.band._halls_around(0))
		return {place = to, x = life.band._middle(to), worth = 0.3 + 0.3 * loud} if to else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		var calls := int(job.busy / 3.2)
		if calls < 3 and calls >= int(job.get("calls", 0)):
			job.calls = calls + 1
			one.say(CivilianTalk.CALLS.pick_random(), "", 0.0)
			life.be_loud(one, 1.15)
			one.facing = -one.facing
		return job.busy > 11.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("call_out")


## Out into the halls to see how things are, who else is left and what lies about. Bold people do that all the time.
class LookAround:
	extends Deed
	const EVERY := Vector2(0.6, 4.0)
	const HALLS := 4
	const LOOKS := Vector2(8.0, 18.0)

	func _init() -> void:
		words = "has a look around"
		tires = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("look_around", lerpf(EVERY.x, EVERY.y, life.caution())) or one.mind.sure_of(Mind.IT) > 0.2:
			return {}
		var to := _next(life, one)
		return {place = to, x = _spot(life, to), worth = lerpf(0.75, 0.4, life.caution()), left = HALLS, looks = randf_range(LOOKS.x, LOOKS.y)} if to else {}

	## Where they have not been for the longest time, of what they can get to.
	func _next(life: Living, one: Civilian) -> String:
		var halls := life.band._halls_around(1).filter(func(hall: String) -> bool: return hall != one.place)
		while halls:
			var hall := one.mind.stalest(halls)
			if life.band._can_reach(hall, life.band._middle(hall)):
				return hall
			halls.erase(hall)
		return ""

	func _spot(life: Living, hall: String) -> float:
		return life.game.building.width(hall) * randf_range(0.2, 0.8)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		if job.busy < job.looks:
			if job.busy > job.looks * 0.5 and not job.get("turned", false):
				job.turned = true
				one.facing = -one.facing
			return false
		job.left -= 1
		if job.left <= 0:
			return true
		var to := _next(life, one)
		if to == "":
			return true
		job.merge({place = to, x = _spot(life, to), there = false, busy = 0.0, turned = false, looks = randf_range(LOOKS.x, LOOKS.y)}, true)
		life.band.goal = [to, job.x]
		return false

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("look_around")


## At any door of their floor. Whoever is in there may give something, may keep still, or may be me.
class Beg:
	extends Deed
	const WAITS := 22.0
	## With less to eat than this they knock like somebody in a panic, and so they do after a fright.
	const STARVES := 0.15
	const EVERY := 4.0
	## Where nobody answers they go on to the next door, so many in a row.
	const DOORS := 3
	const NEXT_DOOR := 0.1
	## Hours until they knock at the same door again. They go back sooner to where somebody answered.
	const SAME_DOOR := 14.0
	const ANSWERED := 6.0

	func _init() -> void:
		words = "asks at a door"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.meals() > 1 and life.bottles() > 0 or not life.is_due("beg", (2.0 if life.way == "begs" else EVERY) * lerpf(1.0, 0.5, life.desperation())):
			return {}
		var here := life.game.building.floor_of(one.place)
		var doors := Building.ROOMS.keys().filter(func(room: String) -> bool:
			return Building.is_apartment(room) and not life.is_mine(room) and life.game.building.floor_of(Building.place(room)) == here and life.is_due("beg " + room, ANSWERED if life.done_at.has("answers " + room) else SAME_DOOR))
		if doors.is_empty():
			return {}
		var known := doors.filter(func(room: String) -> bool: return life.done_at.has("answers " + room))
		var room: String = (known if known else doors).pick_random()
		return {place = Building.place(Building.ROOMS[room][1]), x = Building.ROOMS[room][2] - Deed.ARM, worth = 0.35 + (0.3 if life.way == "begs" else 0.0) + (0.4 if one.needs.levels.food < 0.35 or _is_thirsty(life, one) and one.needs.levels.water < 0.35 else 0.0), room = room}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		var game := life.game
		one.facing = 1.0
		if job.busy < 2.4:
			one.pose = "beat"
			if one.does != Soldier.Does.WORKS:
				one.start(Soldier.Does.WORKS)
			if not job.has("knocks"):
				job.knocks = true
				DoorVoice.knock(game, job.room, 0.5, 3, one.mind.is_afraid() or one.needs.levels.food < STARVES)
				game.alife.noise(one.place, one.x, 0.7, one, false, "knock")
				game.mimic.hear_people(one.place, one.x, 0.7)
			return false
		if not job.has("asked"):
			job.asked = true
			one.start(Soldier.Does.LISTENS)
			var for_water: bool = _is_thirsty(life, one) and life.meals() > 1 and game.shown_place() != Building.place(job.room)
			one.say(TradeTalk.ASKS_IN_VAIN.water if for_water else CivilianTalk.BEGS.pick_random(), "", 0.0)
			if game.shown_place() == Building.place(job.room):
				job.voice = DoorVoice.at_door(game, VoiceCall.new(false, func(at: Node2D) -> void:
					Conversation.open(game, at.global_position, "At the door", Dialogue.new(game.doings.talk_of(one, game.hearsay.talk_of(one, CivilianTalk.BEGGAR)), one).step, null, false)), WAITS)
			else:
				_ask_who_lives_there(life, one, job)
		if one.memory.get("sent_away", false) or one.memory.get("was_fed", false):
			one.memory.erase("sent_away")
			one.memory.erase("was_fed")
			return true
		return job.busy > WAITS + 2.4 if job.has("voice") or one.is_shown() else job.busy > 7.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		_has_asked(life, job)
		if job.has("voice") and is_instance_valid(job.voice):
			job.voice.queue_free()

	func _has_asked(life: Living, job: Dictionary) -> void:
		life.did("beg " + job.room)
		if job.get("asked", false) and not job.get("answered", false) and not job.has("voice"):
			life.done_at.erase("answers " + job.room)
			var in_a_row: int = life.done_at.keys().filter(func(what: String) -> bool: return what.begins_with("beg ") and not life.is_due(what, 1.0)).size()
			if in_a_row < DOORS:
				life.done_at["beg"] = life.now() - EVERY + NEXT_DOOR
				return
		life.did("beg")

	func _is_thirsty(life: Living, one: Civilian) -> bool:
		return life.bottles() == 0 and one.needs.levels.water < Barter.BEGINS_TO_ASK

	## They give something for it if they can. Otherwise it is up to whoever lives there.
	func _ask_who_lives_there(life: Living, one: Civilian, job: Dictionary) -> void:
		var other := life.game.alife.holder_of(Building.place(job.room))
		if other == null or other.living == null or other.place() != Building.place(job.room) or other.leader() is not Civilian:
			return
		var giver := other.leader() as Civilian
		job.answered = true
		life.did("answers " + job.room)
		if life.game.alife.barter.through_door(one, giver, ["water"] if life.meals() > 1 else ["food"]):
			return
		if life.meals() > 1: # it was about water
			giver.say(TradeTalk.HAS_NONE.pick_random(), "", 0.0)
		elif giver.kit.rations + other.living.stored(Civilian.FOOD) >= 3 and randf() < 0.75 - 0.5 * giver.data.temper and giver.a_meal():
			var meal := giver.a_meal()
			giver.loses(meal)
			one.gets(meal)
			life.game.alife.social.did(giver, "fed", one)
			life.game.speech.exchange([[giver, "Step back from the door. I'll put it down outside."], [one, "Thank you. God, thank you."]])
		else:
			one.mind.opinions.remember("refused", giver.id_of())
			giver.say(["Go away!", "I have nothing. Go!", "I can't open. I'm sorry. I can't."].pick_random(), "", 0.0)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		job.asked = true
		_ask_who_lives_there(life, one, job)
		_has_asked(life, job)


## Food, or else. Who gives something is left alone. With bare hands it stays at threats.
class Rob:
	extends Deed
	const NEAR := 62.0
	const WAITS := 9.0
	const EVERY := 6.0
	## Whoever lives like that robs somebody after so many hours even with enough at home, see Living.prowls.
	const ANYHOW := 6.0

	func _init() -> void:
		words = "robs somebody"
		gets_in = true
		speed = Person.HURRIES
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.content() and not (life.prowls() and life.is_due("rob", ANYHOW)) or not life.is_due("rob", 1.0) or _are_soldiers_near(life, one):
			return {}
		for news: Dictionary in one.mind.news():
			if news.sure < 0.35 or news.who in [Mind.IT, Alife.SHOTS] or not life.is_due("rob " + news.who, EVERY) or life.band._is_theirs(news.place) or Building.is_outside(news.place) or Building.is_duct(news.place):
				continue
			if one.mind.opinions.of(news.who) >= Opinions.LIKES: # not whoever was good to them
				continue
			var who: Object = null if news.who == Alife.SOMEBODY else life.game.alife.who_is(news.who)
			if who is Survivor and life.game.looks_like_soldier(): # a rifleman, for all they know
				continue
			if who is Survivor and not one.can_shoot() and life.game.alife.gunpoint.knows_gun(one):
				continue
			if news.who != Alife.SOMEBODY and who is not Survivor and who is not Folk or who is Folk and who.faction == Living.ROBBERS or who is Officer:
				continue
			return {place = news.place, x = before(one, news, NEAR - 8.0), worth = 1.5 if life.prowls() and news.place == one.place else 0.9, who = news.who}
		return {}

	func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
		return Entry.KICKS

	static func _are_soldiers_near(life: Living, one: Civilian) -> bool:
		return one.mind.news().any(func(news: Dictionary) -> bool:
			var who := life.game.alife.who_is(news.who)
			return who is Soldier and who is not Folk and news.sure > 0.3)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var senses := one.mind.senses
		if not senses.has(job.who): # whoever is there will do
			var seen: Array = senses.knows.keys().filter(func(id: String) -> bool: return senses.has(id) and (id == "player" or life.game.alife.person(id) is Civilian and not life.game.alife.person(id) is Officer and life.game.alife.person(id).faction != Living.ROBBERS))
			job.waits = job.get("waits", 0.0) + delta
			if seen:
				job.who = seen[0]
			elif job.waits > 4.0:
				return true
			else:
				one.start(Soldier.Does.LISTENS)
				return false
		var victim := life.game.alife.who_is(job.who)
		if victim == null or life.game.alife.place_of(victim) != one.place:
			return true
		var at := Alife.x_of(victim)
		if absf(at - one.x) > NEAR and not job.has("asked"):
			step(life, one, at - signf(at - one.x) * (NEAR - 8.0), delta, Person.HURRIES)
			job.busy = job.get("busy", 0.0) + delta
			return job.busy > 14.0 # they were faster
		one.facing = signf(at - one.x) if at != one.x else one.facing
		if not job.has("asked"):
			job.asked = true
			job.since = 0.0
			one.start(Soldier.Does.STANDS)
			one.say(CopTalk.theirs(CivilianTalk.THREATS.pick_random(), one, life.game) if victim is Survivor else CivilianTalk.THREATS.pick_random(), "", 0.0)
			life.be_loud(one, 0.7)
		job.since += delta
		if victim is Survivor:
			if job.get("paid", false):
				one.say(["Good. Now you never saw me.", "Smart. Go."].pick_random(), "", 0.0)
				return true
			if job.since < WAITS and not job.get("refused", false) and absf(at - one.x) < 260.0:
				return false
			_gets_ugly(life, one, "player")
			return true
		if job.since < 2.5:
			return false
		_from(life, one, victim)
		return true

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("asked"):
			life.did("rob")
			life.did("rob " + job.who)

	## With nothing in hand they only curse.
	func _gets_ugly(life: Living, one: Civilian, id: String) -> void:
		if one.has_blade() or one.can_shoot():
			one.say("Then I take it.", "", 0.0)
			one.mind.opinions.remember("defied", id)
		else:
			one.say(["Fine. Starve with it.", "I'll remember you."].pick_random(), "", 0.0)
		_is_seen_by_soldiers(life, one)

	func _is_seen_by_soldiers(life: Living, one: Civilian) -> void:
		if life.game.squad.everybody().any(func(man: Soldier) -> bool: return man.is_awake() and man.place == one.place):
			life.game.factions.offend(Living.ROBBERS, "military", 0.8)

	func _from(life: Living, one: Civilian, victim: Civilian) -> void:
		life.game.alife.social.did(one, "robbed", victim)
		_is_seen_by_soldiers(life, one)
		if victim.mind.nerve() > 0.7 and victim.has_blade() and randf() < 0.6:
			victim.say("No. Not today.", "", 0.0)
			_gets_ugly(life, one, victim.id_of())
			return
		var took := 0
		for id: String in victim.pack.duplicate():
			if (id in Civilian.FOOD or id == "water") and took < 3 and victim.loses(id):
				one.gets(id)
				took += 1
		victim.pose = "hands_up"
		victim.say("Take it! Take it, just go!" if took else "I have nothing! Look at me! Nothing!", "", 0.0)
		victim.mind.be_scared(one.place, 0.3)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var victim := life.game.alife.person(job.who)
		if victim is Civilian and victim.place == job.place:
			_from(life, one, victim)
		life.did("rob " + job.who)


## Uniforms: somebody who might help. What comes then is up to them, see Rescue.
class AskSoldiers:
	extends Deed
	const EVERY := 16.0
	## With nothing left to eat or to drink, unless they were sent home: whoever comes back out is shot.
	const EVERY_HUNGRY := 6.0

	func _init() -> void:
		words = "goes to the soldiers"
		speed = Person.HURRIES
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var every := EVERY_HUNGRY if _is_short(life) and not life.game.squad.rescue.sent.has(one.id_of()) else EVERY
		if not life.is_due("ask_soldiers", every if life.escape.plan != "up" else 1.0):
			return {}
		for news: Dictionary in one.mind.news():
			var man := life.game.alife.who_is(news.who) as Soldier
			if man == null or man is Folk or news.sure < 0.25 or life.game.building.floor_of(news.place) != life.game.building.floor_of(one.place) and life.escape.plan != "up" or life.game.alife.is_hostile(man, one):
				continue
			return {place = news.place, x = before(one, news, 74.0), worth = 1.1, who = news.who}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		var man := life.game.alife.who_is(job.who) as Soldier
		if man == null or not one.mind.senses.has(job.who) or man.place != one.place:
			one.start(Soldier.Does.LISTENS)
			return job.busy > 5.0
		if absf(man.x - one.x) > 95.0:
			step(life, one, man.x, delta, Person.HURRIES)
			return job.busy > 20.0
		one.facing = signf(man.x - one.x) if man.x != one.x else one.facing
		one.start(Soldier.Does.STANDS)
		if man.is_in_fight() or not man.is_awake():
			return job.busy > 20.0
		if not job.has("asked"):
			job.asked = 0.0
			one.say((CivilianTalk.HUNGRY_TO_SOLDIERS if _is_short(life) else CivilianTalk.TO_SOLDIERS).pick_random(), "", 0.0)
			if life.game.squad.rescue.begin(one, man):
				return false
			_talk(life, one, man)
		job.asked += delta
		return job.asked > 9.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("asked"):
			life.did("ask_soldiers")

	func _is_short(life: Living) -> bool:
		return life.meals() == 0 or life.bottles() == 0

	## They have no time for more than something to eat now.
	func _talk(life: Living, one: Civilian, man: Soldier) -> void:
		if _is_short(life) and man in life.game.squad.everybody() and life.game.squad.supplies.feeds(one, man):
			life.game.speech.exchange([[man, CivilianTalk.SOLDIERS_GIVE.pick_random()], [one, "Thank you. Thank you."]])
			return
		life.game.speech.exchange([[man, CivilianTalk.FROM_SOLDIERS.pick_random()], [one, "Right. Of course. Right."]])
		one.mind.talk_with(man.mind)
		one.mind.hears_of("evacuation", 0.7, "heard", man.id_of())


## Somebody they found, or somebody they saw die.
class Mourn:
	extends Deed

	func _init() -> void:
		words = "mourns"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.data.temper > 0.7 or one.mind.knows_that("turns"): # nobody who knows that goes near one
			return {}
		for body in life.game.carrion.all():
			if body.place == one.place and absf(body.x - one.x) < 500.0 and one.mind.found.has("body " + body.id) and life.is_due("mourn " + body.id, 900.0):
				return {place = body.place, x = body.x - 46.0 * signf(body.x - one.x), worth = 0.5, body = body.id, at = body.x}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = signf(job.at - one.x) if job.at != one.x else one.facing
		if not job.has("busy"):
			one.say(CivilianTalk.MOURNS.pick_random(), "", 0.0)
		return busy(life, one, job, delta, "weep", "", 2.5, 0.45 * one.data.loud + 0.2) > 10.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("mourn " + job.body)


## Whoever runs short of something, or has only food or only water, goes up to somebody they see and asks for a trade. What they agree on is up to Barter.
class Swap:
	extends Deed

	const ASKS_AGAIN := 2.0

	func _init() -> void:
		words = "trades"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var barter := life.game.alife.barter
		if barter.runs_short_of(one).is_empty() and (one.owns("food") > 0 and one.owns("water") > 0 or one.to_trade().is_empty()):
			return {}
		for id: String in one.mind.senses.knows:
			var other := life.game.alife.person(id) as Soldier
			if other and one.mind.senses.has(id) and life.is_due("swap " + id, ASKS_AGAIN) and barter.is_due(one, other) and barter.may_trade(one, other):
				return {place = one.place, x = other.x - 50.0 * signf(other.x - one.x), worth = 0.8, who = id}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var barter := life.game.alife.barter
		var other := life.game.alife.person(job.who) as Soldier
		if other == null or other.place != one.place or absf(other.x - one.x) > Trading.APART:
			return true
		one.start(Soldier.Does.STANDS)
		if one.x != other.x:
			one.facing = signf(other.x - one.x)
		if not job.has("asked"):
			var short := barter.runs_short_of(one)
			if life.game.speech.is_in_exchange(other) or barter.is_at_it(other): # after them
				job.busy = job.get("busy", 0.0) + delta
				if job.busy > 10.0: # another time
					life.did("swap " + job.who)
				return job.busy > 10.0
			job.asked = true
			job.busy = 0.0
			life.did("swap " + job.who)
			if not barter.meet(one, other) and short:
				life.game.alife.social.begin(one, other, TradeTalk.in_vain(one, other, short[0]))
			var theirs: Living = other.living() if other is Civilian else null
			if theirs and theirs.band.wants in [Band.Wants.REST, Band.Wants.DO, Band.Wants.ROAM] and not theirs.job.has("asked"): # they stay for it
				theirs.stop()
				theirs.job = {deed = "swap", place = other.place, x = other.x, worth = 0.8, who = one.id_of(), asked = true, there = true}
				theirs.band.want(Band.Wants.DO, [other.place, other.x])
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > Barter.TAKES + 0.5

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("swap " + job.who)
		var other := life.game.alife.person(job.who) as Soldier
		if other:
			life.game.alife.barter.at_once(one, other)


## Face to face, with whoever they see: people who have nothing and cannot get into any flat. Me too.
class Plead:
	extends Deed
	const NEAR := 64.0
	const WAITS := 14.0

	func _init() -> void:
		words = "asks somebody for food"
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if _asks_for(life, one) == "" or one.mind.sure_of(Mind.IT) > 0.4:
			return {}
		for news: Dictionary in one.mind.news():
			if news.sure < 0.5 or not life.is_due("plead " + news.who, 6.0) or life.band._is_theirs(news.place) or Building.is_outside(news.place) or Building.is_duct(news.place) or one.mind.opinions.of(news.who) <= Opinions.DISLIKES:
				continue
			var who := life.game.alife.who_is(news.who)
			if not (who is Survivor or who is Civilian and not who.is_robber() and not who in life.band.members):
				continue
			return {place = news.place, x = before(one, news, NEAR - 8.0), worth = 1.0, who = news.who}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var whom := life.game.alife.who_is(job.who)
		job.busy = job.get("busy", 0.0) + delta
		if whom == null or not one.mind.senses.has(job.who) or life.game.alife.place_of(whom) != one.place:
			one.start(Soldier.Does.LISTENS)
			return job.busy > 6.0
		var at := Alife.x_of(whom)
		if not job.has("asked"):
			if absf(at - one.x) > NEAR + 10.0:
				step(life, one, at - signf(at - one.x) * (NEAR - 8.0), delta)
				return job.busy > 16.0
			job.asked = 0.0
			job.what = _asks_for(life, one)
			job.had = one.kit.rations + one.kit.water
			one.facing = signf(at - one.x) if at != one.x else one.facing
			one.start(Soldier.Does.WORKS)
			one.pose = "plead"
			if whom is Survivor:
				one.say(_words(job.what), "", 0.0)
			else:
				_answers(life, one, whom, job.what)
		job.asked += delta
		if whom is not Survivor:
			return job.asked > 7.0
		if one.kit.rations + one.kit.water > job.had:
			return true # they have said thank you already
		if job.asked < WAITS or one.is_talking():
			return false
		one.say(CompanyTalk.GIVES_UP.pick_random(), "", 0.0)
		return true

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("asked"):
			life.did("plead " + job.who)

	## What they have nothing left of, food before water, or "". Whoever lives by asking does not wait until they need it.
	func _asks_for(life: Living, one: Civilian) -> String:
		if life.meals() == 0 and (life.way == "begs" or one.needs.levels.food < Person.EATS_BELOW):
			return "food"
		return "water" if life.bottles() == 0 and one.needs.levels.water < Person.EATS_BELOW else ""

	func _words(what: String) -> String:
		return (CompanyTalk.PLEADS if what == "food" else CompanyTalk.PLEADS_WATER).pick_random()

	func _answers(life: Living, one: Civilian, giver: Civilian, what: String) -> void:
		var likes := giver.mind.opinions.of(one.id_of())
		var gives: float = 0.75 - 0.6 * giver.data.temper + 0.01 * likes - 0.3 * giver.living().desperation()
		var meal := giver.a_meal() if what == "food" else ("water" if giver.kit.water > 0 else "")
		life.game.alife.company.talked(one, giver, "news")
		if meal and giver.kit["rations" if what == "food" else "water"] >= (1 if likes >= Opinions.LIKES else 2) and randf() < gives:
			giver.loses(meal)
			one.gets(meal)
			life.game.speech.exchange([[one, _words(what)], [giver, (CompanyTalk.GIVES if what == "food" else CompanyTalk.GIVES_WATER).pick_random()], [one, CompanyTalk.THANKS.pick_random()]])
			life.game.alife.social.did(giver, "fed" if what == "food" else "watered", one)
		else:
			life.game.speech.exchange([[one, _words(what)], [giver, (CompanyTalk.REFUSES if what == "food" else CompanyTalk.REFUSES_WATER).pick_random()]])
			one.mind.opinions.remember("refused", giver.id_of())

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var whom := life.game.alife.who_is(job.who) as Civilian
		life.did("plead " + job.who)
		if whom and whom.place == job.place and _asks_for(life, one):
			_answers(life, one, whom, _asks_for(life, one))


## The survivor asked them over: to the door, a knock, in once they are let in or see that I am home, a talk, and home again.
class Guest:
	extends Deed
	const KNOCKS_FOR := 1.8
	## Seconds that they wait at the door, and game hours that they stay.
	const WAITS := 150.0
	const STAYS := 0.9
	const CALLS_EVERY := 40.0
	const NEAR := 64.0
	const SITS_WELL := 0.2

	func _init() -> void:
		words = "visits the player"
		lasts = 600.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.game.requests.is_invited(one) or one.mind.keep_out.bars(Building.place(Flats.HOME)): # sent away again
			return {}
		if life.band._is_theirs(one.place):
			return {place = one.place, x = one.x, worth = 2.5, who = "player", inside = true}
		var to := life.game.requests._door()
		return {place = to[0], x = to[1], worth = 2.5, who = "player"}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not life.game.requests.is_invited(one) and not job.has("inside"): # turned away
			return true
		job.busy = job.get("busy", 0.0) + delta
		if job.has("inside"):
			return _is_visiting(life, one, job, delta)
		return _is_waiting(life, one, job)

	## A few steps in, off the door.
	func _inside(life: Living) -> float:
		var door: float = Building.ROOMS[Flats.HOME][3]
		return door + (60.0 if door < life.game.building.width(Building.place(Flats.HOME)) / 2.0 else -60.0)

	func _is_waiting(life: Living, one: Civilian, job: Dictionary) -> bool:
		var game := life.game
		if one.is_talking():
			return false
		if (one.memory.get("let_in", false) or _saw_me_go_in(one)) and one.can_come_in():
			one.memory.erase("let_in")
			_end_voice(job)
			job.merge({place = Building.place(Flats.HOME), x = _inside(life), there = false, busy = 0.0, inside = true}, true)
			life.band.goal = [job.place, job.x]
			return false
		if one.mind.senses.has("player"): # I am out here with them, and have the key
			one.pose = ""
			one.start(Soldier.Does.STANDS)
			one.facing = signf(one.mind.senses.last_known("player").x - one.x)
		elif job.busy < KNOCKS_FOR:
			one.facing = 1.0
			one.pose = "beat"
			if one.does != Soldier.Does.WORKS:
				one.start(Soldier.Does.WORKS)
			if int(job.busy / 0.6) >= int(job.get("knocks", 0)):
				job.knocks = int(job.busy / 0.6) + 1
				DoorVoice.knock(game, Flats.HOME, 0.4)
				game.alife.noise(one.place, one.x, 0.55, one, false, "knock")
				game.mimic.hear_people(one.place, one.x, 0.55, one.id_of())
			return false
		else:
			one.pose = ""
			if one.does != Soldier.Does.LISTENS:
				one.start(Soldier.Does.LISTENS)
			if not job.has("asked") or job.busy > job.asked + CALLS_EVERY:
				one.say((RequestsTalk.KNOCKS.pick_random() as String).format({name = one.spoken_name()}) if not job.has("asked") else RequestsTalk.WAITS.pick_random(), "", 0.0)
				job.asked = job.busy
			if game.shown_place() == Building.place(Flats.HOME) and not is_instance_valid(job.get("voice")):
				job.voice = DoorVoice.at_door(game, VoiceCall.new(false, func(at: Node2D) -> void:
					Conversation.open(game, at.global_position, "At the door", Dialogue.new(RequestsTalk.GUEST, one).step, null, false)), WAITS)
		if job.busy > WAITS:
			one.say(RequestsTalk.NOBODY.pick_random(), "", 0.0)
			one.is_turned_away()
			return true
		return false

	## Not where I am, only where they saw me go.
	func _saw_me_go_in(one: Civilian) -> bool:
		var known := one.mind.senses.last_known("player")
		return not known.is_empty() and Band._is_theirs(known.place) and one.memory.invited - known.at < Requests.STANDS_FOR

	func _is_visiting(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not one.memory.has("guest_since"): # it goes on after something has distracted them
			one.memory.guest_since = life.now()
			one.say(RequestsTalk.COMES_IN.pick_random(), "", 0.0)
			one.mind.opinions.remember("hosted", "player")
			one.anxiety = maxf(0.0, one.anxiety - SITS_WELL)
		if one.is_talking():
			return false
		var known := one.mind.senses.last_known("player")
		if one.mind.senses.has("player") and known.place == one.place and absf(known.x - one.x) > NEAR * 1.8:
			step(life, one, before(one, known, NEAR), delta)
		elif not one.mind.senses.has("player") and not job.has("looked"): # further in, to where I must be
			if step(life, one, life.game.building.width(one.place) / 2.0, delta):
				job.looked = true
		elif one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		if life.now() - one.memory.guest_since < STAYS:
			return false
		one.say(RequestsTalk.GOES_HOME.pick_random(), "", 0.0)
		life.game.requests.end_visit(one) # what comes next is up to Living, right after this
		return true

	func _end_voice(job: Dictionary) -> void:
		if is_instance_valid(job.get("voice")):
			job.voice.queue_free()
		job.erase("voice")

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		_end_voice(job)

	func at_once(_life: Living, one: Civilian, _job: Dictionary) -> void:
		one.memory.erase("invited")


## Too long alone. They go to a friend, to where they last saw somebody, or knock at any door of their floor, only to talk.
class Visit:
	extends Deed
	const WAITS := 9.0
	const STAYS := 26.0
	const EVERY := Vector2(7.0, 1.5)
	const SAME := 5.0

	func _init() -> void:
		words = "goes to talk to somebody"
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.anxiety < Company.SEEKS and not _misses_friend(one) or one.mind.sure_of(Mind.IT) > 0.2 or life.own().size() > 1 and one.anxiety < Company.GNAWS or not life.is_due("visit", lerpf(EVERY.x, EVERY.y, clampf((one.anxiety - 0.4) * 1.8, 0.0, 1.0))):
			return {}
		var worth := 0.35 + 0.6 * one.anxiety
		var homes: Dictionary = one.memory.get("homes", {})
		var best := ""
		for id: String in homes: # nobody tells them when a friend has died
			if one.mind.opinions.of(id) > -5.0 and life.is_due("visit " + id, SAME) and not life.is_mine(homes[id]) and life.band._can_reach(_hall(homes[id]), Building.ROOMS[homes[id]][2] - ARM) and (best == "" or one.mind.opinions.of(id) > one.mind.opinions.of(best)):
				best = id
		if best:
			return {place = _hall(homes[best]), x = Building.ROOMS[homes[best]][2] - ARM, worth = worth, room = homes[best], whom = best}
		for news: Dictionary in one.mind.news():
			var who := life.game.alife.who_is(news.who)
			if news.sure > 0.3 and who is Civilian and not who.is_robber() and not who in life.band.members and one.mind.opinions.of(news.who) > Opinions.DISLIKES and life.is_due("visit " + news.who, SAME) and not Building.is_duct(news.place):
				return {place = news.place, x = before(one, news, 70.0), worth = worth, whom = news.who}
		var here := life.game.building.floor_of(one.place)
		var doors := Building.ROOMS.keys().filter(func(room: String) -> bool:
			return Building.is_apartment(room) and not life.is_mine(room) and life.game.building.floor_of(Building.place(room)) == here and life.is_due("visit " + room, 18.0))
		if doors.is_empty():
			return {}
		var room: String = doors.pick_random()
		return {place = _hall(room), x = Building.ROOMS[room][2] - ARM, worth = worth, room = room}

	static func _hall(room: String) -> String:
		return Building.place(Building.ROOMS[room][1])

	## Friends look in on each other also when they are not at their end.
	func _misses_friend(one: Civilian) -> bool:
		return one.anxiety > 0.35 and one.memory.get("homes", {}).keys().any(func(id: String) -> bool: return one.mind.opinions.of(id) >= Opinions.LIKES)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var game := life.game
		job.busy = job.get("busy", 0.0) + delta
		if one.is_chatting():
			job.met = true
			return false
		if job.get("met", false):
			return true
		for id: String in one.mind.senses.knows: # whoever is out here will do as well
			var other := game.alife.person(id) as Civilian
			if other and one.mind.senses.has(id) and other.place == one.place and other.is_fit() and not other.is_robber() and not other in life.band.members and not game.alife.is_hostile(one, other) and job.busy < STAYS - 4.0 and not job.get("talks", false):
				if absf(other.x - one.x) > Alife.TALKS - 30.0:
					step(life, one, other.x - signf(other.x - one.x) * 70.0, delta)
				else:
					one.start(Soldier.Does.STANDS)
					game.alife.social.at_once(one, other)
				return false
		if not job.has("room"):
			one.start(Soldier.Does.LISTENS)
			return job.busy > WAITS
		if job.busy < 1.8 and not job.get("talks", false):
			one.facing = 1.0
			one.pose = "beat"
			if one.does != Soldier.Does.WORKS:
				one.start(Soldier.Does.WORKS)
			if int(job.busy / 0.8) >= int(job.get("knocks", 0)):
				job.knocks = int(job.busy / 0.8) + 1
				DoorVoice.knock(game, job.room, 0.4)
				game.alife.noise(one.place, one.x, 0.55, one)
				game.mimic.hear_people(one.place, one.x, 0.55, one.id_of())
			return false
		if not job.has("asked"):
			job.asked = true
			one.pose = ""
			one.start(Soldier.Does.LISTENS)
			if game.shown_place() == Building.place(job.room):
				one.say(CompanyTalk.KNOCKS.pick_random(), "", 0.0)
				job.voice = DoorVoice.at_door(game, VoiceCall.new(false, func(at: Node2D) -> void:
					Conversation.open(game, at.global_position, "At the door", Dialogue.new(CivilianTalk.LONELY, one).step, null, false)), WAITS + 8.0)
			else:
				job.talks = _talks_through_door(life, one, job)
		if job.has("voice"):
			if one.memory.get("was_heard", false):
				one.memory.erase("was_heard")
				return true
			return job.busy > WAITS + 10.0
		if job.get("talks", false):
			return job.busy > 14.0
		if job.busy > WAITS:
			one.say(CompanyTalk.NOBODY.pick_random(), "", 0.0)
			return true
		return false

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("visit")
		if job.has("room"):
			life.did("visit " + job.room)
		if job.has("whom"):
			life.did("visit " + job.whom)
		if job.has("voice") and is_instance_valid(job.voice):
			job.voice.queue_free()

	## Whoever is really in there may answer. Friends may come to stay together that way.
	func _talks_through_door(life: Living, one: Civilian, job: Dictionary) -> bool:
		var game := life.game
		var hello: String = CompanyTalk.KNOCKS.pick_random()
		var friend := game.alife.person(job.get("whom", "")) as Civilian
		if friend:
			hello = CompanyTalk.named(CompanyTalk.VISITS.pick_random(), friend)
		var inside := game.alife.alive().filter(func(who: Folk) -> bool: return who is Civilian and who.place == Building.place(job.room) and who.is_awake() and who.is_fit() and not who.is_in_fight() and not who.is_robber() and not who in life.band.members)
		if inside.is_empty():
			one.say(hello, "", 0.0)
			return false
		var other: Civilian = inside[0]
		if other.mind.opinions.of(one.id_of()) <= Opinions.DISLIKES or friend == null and randf() < 0.5 * other.data.temper - 0.4 * (other.anxiety - 0.5):
			game.speech.exchange([[one, hello]])
			other.say(CompanyTalk.GO_AWAY.pick_random(), "", 0.0)
			return true
		one.say(hello, "", 0.0)
		other.say(CompanyTalk.THROUGH_DOOR.pick_random(), "", 0.0)
		one.mind.talk_with(other.mind)
		game.alife.social.felt(one, other, game.alife.social.kind_between(one, other))
		one.memory.get_or_add("homes", {})[other.id_of()] = job.room
		for line: Array in game.alife.company.bring_up(one, other):
			line[0].say(line[1], "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("visit")
		if job.has("room"):
			life.did("visit " + job.room)
			_talks_through_door(life, one, job)
		if job.has("whom"):
			life.did("visit " + job.whom)


## They have seen it, or what it did, and tell every room that has an intercom, see Sightings. They do that from home, behind
## their own door.
class Warn:
	extends Deed
	const TAKES := 3.0

	func _init() -> void:
		words = "warns the others over the intercom"
		goes_out = false
		lasts = 40.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var home := life.home_path()
		if home == "" or life.game.sightings.to_warn(one).is_empty() or not life.game.room_calls.can_ring(home):
			return {}
		var intercom := RoomCalls.intercom_in(life.game.place_called(home))
		return {place = home, x = intercom.position.x, worth = 0.93} if intercom and intercom.can_speak(life.game) else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		if not job.get("said", false):
			job.said = true
			at_once(life, one, job)
		job.busy = job.get("busy", 0.0) + delta
		return job.busy >= TAKES

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		var it := life.game.sightings.to_warn(one)
		if it:
			life.game.sightings.warn(one, it)
