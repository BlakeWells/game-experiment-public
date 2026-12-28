class_name DeedsOfOutlaw
extends RefCounted
## What only the two robbers do, see Outlaw and Deed.


## Up to somebody with the gun out. Those who live here are put in handcuffs and robbed, me too if I say yes to it.
class HoldUp:
	extends DeedsOfPeople.Rob
	## From here he aims and says it, and as near as this whoever has a knife may try it.
	const FROM := 130.0
	## Hours until he robs anybody again, when he has enough and when he has not, and the same person.
	const REST := Vector2(8.0, 2.5)
	const SAME := 24.0
	## Seconds that he aims at me until I have to say something, and that he runs after somebody.
	const LOOKS_BUSY := 5.0
	const FOLLOWS := 14.0
	## How brave somebody with a knife has to be to go for him, and how often they do.
	const DARES := 0.7
	const TRIES := 0.6
	## Somebody in the same place comes before any cupboard.
	const CLOSE_BY := 1.5
	## As near as this he sees somebody who stands in the dark.
	const IN_THE_DARK := 60.0
	## So far from each other they stand.
	const BESIDE := 58.0

	func _init() -> void:
		super()
		words = "holds somebody up"
		after_somebody = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not one is Outlaw or not life.is_due("rob", REST.x if life.content() else REST.y) or _are_soldiers_near(life, one) or has_wound_to_dress(one):
			return {}
		for news: Dictionary in one.mind.news():
			if news.sure < 0.35 or news.who in [Mind.IT, Alife.SHOTS] or not life.is_due("rob " + news.who, SAME) or life.band._is_theirs(news.place) or Building.is_outside(news.place) or Building.is_duct(news.place):
				continue
			if news.who != Alife.SOMEBODY and not may_rob(life, one, life.game.alife.who_is(news.who)):
				continue
			return {place = news.place, x = before(one, news, FROM - 10.0), worth = CLOSE_BY if news.place == one.place else 0.95, who = news.who}
		return {}

	## Wounds first: one of them bleeds, and one of them has a bandage.
	static func has_wound_to_dress(one: Outlaw) -> bool:
		var both := one._game.alife.band_of(one).members.filter(func(each: Folk) -> bool: return each is Outlaw and each.place == one.place)
		return both.any(func(each: Outlaw) -> bool: return each.needs.is_bleeding()) and both.any(func(each: Outlaw) -> bool: return "bandage" in each.pack)

	## What only looks like somebody is somebody, for him.
	static func may_rob(life: Living, one: Civilian, who: Object) -> bool:
		if who is Survivor:
			return not Outlaw.is_soldier(who, life.game) and not life.game._dying
		if who == null or who is Officer or who is TurnedSoldier or who is Folk and (who.is_licensed() or who.is_child() or who.faction == one.faction) or life.game.alife.is_hostile(one, who):
			return false
		return who is Civilian and not who.yields.cuffed or who is Convert and not who.is_open()

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var stops := life.game.alife.stops
		var he := one as Outlaw
		if stops.holds(one):
			return false
		if job.has("asked"):
			return he.has_ended() or not stops.robs_me(he)
		job.busy = job.get("busy", 0.0) + delta
		var senses := one.mind.senses
		if not senses.has(job.who): # whoever is there will do
			var seen: Array = senses.knows.keys().filter(func(id: String) -> bool: return senses.has(id) and life.is_due("rob " + id, SAME) and id != Mind.IT and may_rob(life, one, life.game.alife.who_is(id)))
			if seen:
				job.who = seen[0]
			else:
				var known := senses.last_known(job.who)
				if known and known.place == one.place and absf(known.x - one.x) > IN_THE_DARK: # it is dark there, so he goes and looks
					step(life, one, known.x + signf(one.x - known.x) * (IN_THE_DARK - 5.0), delta)
					return job.busy > FOLLOWS
				one.start(Soldier.Does.LISTENS)
				job.waits = job.get("waits", 0.0) + delta
				return job.waits > 4.0
		var who := life.game.alife.who_is(job.who)
		if who == null or life.game.alife.place_of(who) != one.place or job.busy > FOLLOWS or not may_rob(life, one, who):
			return true
		var at := Alife.x_of(who)
		if absf(at - one.x) > FROM:
			step(life, one, at - signf(at - one.x) * (FROM - 10.0), delta, Person.HURRIES)
			return false
		one.facing = signf(at - one.x) if at != one.x else one.facing
		if one.does != Soldier.Does.AIMS:
			one.start(Soldier.Does.AIMS)
		if who is Survivor:
			he.begins_hold_up()
			stops.tells_me(he, true)
			if stops.robs_me(he) and Conversation.current(life.game) != null:
				job.asked = true
				return false
			stops.lets_me_be(he) # I am busy with something else
			job.looks = job.get("looks", 0.0) + delta
			return job.looks > LOOKS_BUSY
		job.asked = true
		he.begins_hold_up()
		if who is Civilian and _tries_it(who):
			who.say("No. Not today.", "", 0.0)
			he.refused_by(who)
			return true
		stops.begins(who, he)
		return false

	## The partner stays beside him and points his pistol at the same one. Once it is a robbery he covers, see Stops.
	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var who := life.game.alife.who_is(job.who)
		var first := life.band.leader()
		if who == null or first == null or life.game.alife.place_of(who) != one.place:
			return false
		var at := Alife.x_of(who)
		var away := signf(first.x - at) if first.x != at else 1.0
		var to := first.x + away * BESIDE
		var level := life.game.place_called(one.place)
		if to < level.walk_from or to > level.walk_to:
			to = first.x - away * BESIDE
		if absf(one.x - to) > 12.0 and absf(one.x - first.x) < BESIDE - 12.0 or absf(one.x - first.x) > BESIDE * 2.0:
			step(life, one, to, delta, Person.HURRIES)
			return true
		one.facing = signf(at - one.x) if at != one.x else one.facing
		one.start(Soldier.Does.AIMS if one.has_gun() else Soldier.Does.STANDS)
		return true

	static func _tries_it(who: Civilian) -> bool:
		return who.mind.nerve() > DARES and who.has_blade() and randf() < TRIES

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var who := life.game.alife.person(job.who)
		if who is Civilian and who.place == job.place and not who.is_shown() and may_rob(life, one, who):
			life.game.alife.stops.unseen_robbery(who, one as Outlaw)
		life.did("rob")
		life.did("rob " + job.who)
