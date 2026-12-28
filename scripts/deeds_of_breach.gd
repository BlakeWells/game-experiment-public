class_name DeedsOfBreach
extends RefCounted
## Somebody with a shotgun shoots the lock out of a front door and kicks it open, see DoorBreach for the door and BreachLook for
## how it looks. The police do it where nobody answers their knock (`may`), and whoever takes orders from me does it when I say so.


## With an order: job = {place, x, room, ordered}. Nobody plans it.
class ShootOpen:
	extends Deed

	func _init() -> void:
		words = "breaches a door"
		lasts = 60.0

	## Why this one cannot do it now, in a few words for a menu, or "".
	static func trouble(one: Civilian, room: String) -> String:
		return DeedsOfBreach.trouble(one, room)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.get("room", ""):
			job.room = DoorBreach.door_near(life.game, job.place, job.x)
		return DeedsOfBreach.goes_on(life, one, job, delta)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		DeedsOfBreach.at_once(life, one, job.room)

	func done(_life: Living, one: Civilian, _job: Dictionary) -> float:
		return clampf(one.breaching.time / BreachLook.lands_at(one.breaching.shots), 0.0, 1.0) if one.breaching else -1.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		DeedsOfBreach.stops(one)


const GUN := "shotgun"
## Shells that they keep for themselves when they knock at doors on their own.
const KEEPS := 4
## Hours until the police do that again on their own.
const AGAIN := 3.0


static func shells_of(one: Folk) -> int:
	return one.kit.rounds + one.kit.get("loose", 0) + one.kit.magazines * Folk.GUNS[GUN].holds if one.data.gun == GUN else 0


static func trouble(one: Civilian, room: String) -> String:
	if one.data.gun != GUN:
		return "no shotgun"
	var no := DoorBreach.trouble(one._game, room)
	if no:
		return no
	if shells_of(one) < DoorBreach.shells(room):
		return "needs %d shells" % DoorBreach.shells(room)
	return "" if one.is_fit() else "hurt"


## Nobody has answered. They go in anyway, as long as none of them has understood that the monster comes to shots, and never
## on the day on which they keep together: see Duty.may_kick.
static func may(life: Living, one: Civilian, room: String) -> bool:
	if not life is Duty or life.game.clock.day <= Duty.STAYS_TOGETHER or not life.is_due("breach", AGAIN) or knows_better(life):
		return false
	if Band._is_theirs(Building.place(room)) and life.game.alife.holding.knows_me: # they know that I live there, and who I am
		return false
	return trouble(one, room) == "" and shells_of(one) >= DoorBreach.shells(room) + KEEPS


static func knows_better(life: Living) -> bool:
	return life.band.fit().any(func(other: Folk) -> bool: return other.mind.knows_that("noise"))


## Every frame, for any job with a `room`. True once the door is open and they have the gun down again.
static func goes_on(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
	var game := life.game
	if one.breaching == null:
		if trouble(one, job.room):
			return true
		if one.does == Soldier.Does.RELOADS:
			return false
		if one.kit.rounds < DoorBreach.shells(job.room):
			one.start(Soldier.Does.RELOADS)
			return false
		var spot := DoorBreach.stand(game, job.room)
		one.pose = ""
		if not job.get("warned", false):
			job.warned = true
			one.say((PoliceTalk.BREACHES if one is Officer else OrdersTalk.BREACHES).pick_random(), "", 0.0)
		if not one.go(spot[0], Person.WALKS, delta):
			return false
		one.facing = spot[1]
		one.start(Soldier.Does.WORKS)
		one.pose = "breach"
		one.breaching = DoorBreach.new(game, job.room, spot[1])
	var breach := one.breaching
	match breach.live(delta):
		"shot":
			_knows_it(life, one)
			one.kit.rounds -= 1
			one._blaze = 1.0
			game.sounds.play_shot(one.place, "shotgun_shot", game, one.x)
			game.hint_from(one.place, one.x, Squad.SHOT_LOUD)
			game.mimic.hear_people(one.place, one.x, Squad.SHOT_LOUD, one.id_of())
			game.alife.noise(one.place, one.x, Alife.SHOT_LOUD, one, true)
		"pump":
			game.sounds.play_from(one.place, "shotgun_pump", game, one.x, 0.7)
		"open":
			_knows_it(life, one)
			life.did("breach")
			game.sounds.play_from(one.place, "door_breaks", game, one.x, 1.0)
			game.hint_from(one.place, one.x, Band.KICK_LOUD)
			game.alife.noise(one.place, one.x, Band.KICK_LOUD, one, false, "bang")
	if not breach.is_over():
		return false
	one.x = breach.ends_at(one.x)
	stops(one)
	one.start(Soldier.Does.STANDS)
	return true


## The shells on the floor and the hole in the door are nothing to wonder about for whoever was there.
static func _knows_it(life: Living, one: Civilian) -> void:
	var game := life.game
	for other: Folk in life.band.members:
		if other.place != one.place:
			continue
		other.mind.found["brass " + one.place] = game.traces.now()
		for thing: Array in game.squad.leads._things_in(one.place):
			if absf(thing[1] - one.x) < BreachLook.STANDS * 2.0:
				other.mind.found[Alife._sign(thing[0], one.place, thing[1], 0.0, "", 0.0).key] = game.traces.now()


static func stops(one: Civilian) -> void:
	if one.breaching:
		one.breaching.drop()
		one.breaching = null
	if one.pose == "breach":
		one.pose = ""


## The same while nobody could see it. It is as loud as ever.
static func at_once(life: Living, one: Civilian, room: String) -> void:
	if trouble(one, room):
		return
	life.did("breach")
	for i in DoorBreach.shells(room):
		if one.kit.rounds > 0:
			one.kit.rounds -= 1
		elif one.kit.get("loose", 0) > 0:
			one.kit.loose -= 1
	DoorBreach.open_for_good(life.game, room)
	life.game.mimic.hear_people(DoorBreach.hall_of(room), Building.ROOMS[room][2], Squad.SHOT_LOUD, one.id_of())
	life.game.alife.noise(DoorBreach.hall_of(room), Building.ROOMS[room][2], Alife.SHOT_LOUD, one, true)
