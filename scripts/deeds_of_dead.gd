class_name DeedsOfDead
extends RefCounted
## What people do about the dead, see Deed and Undertaking.


## Into a bag with them, and off to the landing, where nobody lives. They do it for the air first of all: a body that they smell, at home
## above all, and then any that lies on their floor. The squeamish wait until they smell it. What is worse than the cloth over
## their mouth can take they leave to those with a gas mask, see KeepOut.chokes_in.
class Bag:
	extends Deed

	const AT_HOME := 1.15
	const SMELLS := 0.95
	const ON_FLOOR := 0.55
	const SQUEAMISH := 0.75
	const FOR_AIR := ["We have to get them out of here. The smell.", "I can't breathe next to that any longer.", "It's in the walls already. Come on."]
	const FOR_THEM := ["I won't leave you lying here.", "I'm sorry. This is all I have.", "Before it starts to smell."]
	const MOVES := "It moved. Oh God, it moved."

	func _init() -> void:
		words = "gets rid of a body"
		lasts = 480.0
		tires = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		var game := life.game
		var gas := one.mind.keep_out.gas
		var stinks_at_home := gas.has(life.home_path())
		var number: int = (life as Duty).post_floor() if life is Duty else game.building.floor_of(life.home_path() if life.home_path() else one.place)
		var best := {}
		for lies in game.carrion.all():
			if not game.undertaking.is_in_the_way(one, lies, number) or Band._is_theirs(Undertaking.known(one, lies.id)[0]):
				continue
			var at := Undertaking.known(one, lies.id)
			if at[2] and game.undertaking.away_from(at[0], one).is_empty(): # it is in a bag, and there is nowhere to go with it
				continue
			var smells: bool = gas.has(at[0])
			if one.data.careful > SQUEAMISH and not smells and not stinks_at_home and not one is Officer:
				continue
			var worth := AT_HOME if stinks_at_home and not at[2] or at[0] == life.home_path() else (SMELLS if smells and not at[2] else ON_FLOOR)
			worth -= 0.2 * (1.0 - nearness(life, one, at[0], at[1]))
			if best.is_empty() or worth > best.worth:
				var side := signf(one.x - at[1]) if one.place == at[0] and one.x != at[1] else 1.0
				best = {place = at[0], x = at[1] + side * Undertaking.KNEELS_FROM, worth = worth, body = lies.id, smells = smells or stinks_at_home}
		return best

	## Called on every step of the way.
	func waits(life: Living, one: Civilian, job: Dictionary) -> bool:
		if job.has("pace"):
			life.game.undertaking.follow(one)
			if one.tows == null: # out of their hands
				job.lost = true
				job.place = one.place
				job.x = one.x
		return false

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var game := life.game
		if job.has("pace"):
			return true
		var lies := game.carrion.called(job.body)
		if lies == null or lies.place != one.place or absf(lies.x - one.x) > 160.0 or lies.body.left <= 0.0 or game.undertaking.is_taken(lies, one):
			Undertaking.forget(one, job.body)
			return true
		if lies.body.changes:
			one.say(MOVES, "", 0.0)
			one.mind.be_scared(one.place, 0.4)
			Undertaking.forget(one, job.body)
			return true
		if one is Officer:
			game.alife.teams.duty.takes_before_bagging(one, lies)
		if lies.body.bagged == "":
			if not job.has("spoke"):
				job.spoke = true
				one.say((FOR_AIR if job.smells else FOR_THEM).pick_random(), "bags", 0.0)
			busy(life, one, job, delta, "bags", "cloth", Undertaking.RUSTLES, Undertaking.RUSTLES_LOUD)
			if not game.undertaking.wraps(one, lies, delta):
				return false
		Undertaking.knows_it_lies(one, lies)
		var to := game.undertaking.away_from(one.place, one)
		if to.is_empty() or not life.band.is_way_to(to[0], to[1]):
			return true
		one.pose = ""
		one.start(Soldier.Does.STANDS)
		one.tows = lies
		job.merge({place = to[0], x = to[1], there = false, pace = Undertaking.PACE}, true)
		return false

	## A second pair of hands, from the other side.
	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var lies := life.game.carrion.called(job.body)
		if job.has("pace") or lies == null or lies.place != one.place or not lies.body.can_be_bagged():
			return false
		var first := life.band.leader()
		var side := signf(lies.x - first.x) if first.x != lies.x else 1.0
		if one.pose != "bags" and not step(life, one, lies.x + side * Undertaking.KNEELS_FROM, delta):
			return true
		one.facing = -side
		if one.does != Soldier.Does.WORKS or one.pose != "bags":
			one.start(Soldier.Does.WORKS)
			one.pose = "bags"
		lies.body.wrap(delta / (Undertaking.TAKES * life.game.clock.seconds_per_hour), Undertaking.bag_of(first))
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var game := life.game
		var lies := game.carrion.called(job.body)
		if lies == null or lies.place != job.place or lies.body.changes or lies.body.left <= 0.0:
			Undertaking.forget(one, job.body)
			return
		if one is Officer:
			game.alife.teams.duty.takes_before_bagging(one, lies)
		lies.body.wrap(1.0, Undertaking.bag_of(one))
		var to := game.undertaking.away_from(lies.place, one)
		if to and not game.building.route(lies.place, lies.x, to[0], to[1]).is_empty():
			game.carrion.put(lies, to[0], game.undertaking.left_at(to))
		Undertaking.knows_it_lies(one, lies)

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.game.undertaking.drop(one)
		for other: Folk in life.band.members:
			if other is Civilian and other.pose == "bags":
				other.pose = ""
				other.start(Soldier.Does.STANDS)
