class_name DeedsOfRounds
extends RefCounted
## How the police go through a floor door by door, see DoorRounds for when and which.


## One door after the other: knock and listen, and where nobody answers and it is open, or they have its key, a look inside. They
## go into no flat that somebody lives in, unless nobody answers and one of them has a shotgun, see DeedsOfBreach.may. The other
## one stands beside them and watches the hall.
## job = {room, step: "knocks", "unlocks", "breach" or "looks", ...}
class CheckDoors:
	extends DeedsOfPolice.Knock
	const WORTH := 0.98
	## Hours for one door while nobody watches.
	const EACH := 0.12

	func _init() -> void:
		super()
		words = "checks every door of a floor"
		lasts = 180.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		if duty == null or not one is Officer or life.game.alife.ascent.has_begun() or life.game.alife.ascent.has_joined or life._is_starving(one):
			return {}
		if duty.way == "guards" and duty._all_of_them().size() > 1: # somebody stays at the post
			return {}
		var number := life.game.alife.door_rounds.floor_now(duty)
		return _next(life, one, number) if number else {}

	## The nearest door that they get to and nobody is at, or {}.
	func _next(life: Living, one: Civilian, number: int) -> Dictionary:
		var rooms := life.game.alife.door_rounds.left(number)
		rooms.sort_custom(func(a: String, b: String) -> bool: return _away(life, one, a) < _away(life, one, b))
		for room: String in rooms:
			var hall := Building.place(Building.ROOMS[room][1])
			var x: float = Building.ROOMS[room][2] - Deed.ARM
			if not _is_someone_at(life, room) and life.band._can_reach(hall, x):
				return {place = hall, x = x, room = room, number = number, step = "knocks", there = false, worth = WORTH - 0.4 * one.mind.fears(hall)}
		return {}

	func _away(life: Living, one: Civilian, room: String) -> float:
		return distance(life, one, Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2])

	func _is_someone_at(life: Living, room: String) -> bool:
		return life.game.alife.bands.any(func(other: Band) -> bool: return other != life.band and other.living is Duty and other.living.job.get("deed", "") == "check_doors" and other.living.job.room == room)

	func says(life: Living, _one: Civilian, job: Dictionary) -> String:
		return life.game.alife.door_rounds.words(job.number)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("tries"):
			job.tries = true
			life.game.alife.door_rounds.tries(job.room)
		match job.step:
			"knocks":
				if Building.is_apartment(job.room) and not _has_waited(life, one, job, delta):
					return false
				if job.get("voice") or job.get("answers", false):
					return _is_done(life, one, job, "lives")
				if not _may_go_in(life, job.room):
					if DeedsOfBreach.may(life, one, job.room):
						job.step = "breach"
						return false
					return _is_done(life, one, job, "locked")
				job.step = "unlocks"
				job.busy = 0.0
				if life.game.is_locked(job.room):
					one.say(PoliceTalk.UNLOCKS.pick_random(), "picks", 0.3)
			"unlocks":
				if life.game.is_locked(job.room):
					if busy(life, one, job, delta, "tap", "pin_sets", 2.0, Living.PICKS_LOUD) < Duty.UNLOCKS_FOR:
						return false
					life.pick_open(job.room)
				one.pose = ""
				_goes_in(life, job)
			"breach":
				if DeedsOfBreach.goes_on(life, one, job, delta):
					if life.game.is_locked(job.room):
						return _is_done(life, one, job, "locked")
					_goes_in(life, job)
			"looks":
				job.busy += delta
				if one.does != Soldier.Does.LISTENS:
					one.start(Soldier.Does.LISTENS)
				if job.busy < LOOKS:
					return false
				one.say(PoliceTalk.DOOR_CLEAR.pick_random(), "clear", 0.3)
				return _is_done(life, one, job, "empty")
		return false

	## Its number goes on the list, and on to the next one. True when there is none.
	func _is_done(life: Living, one: Civilian, job: Dictionary, what: String) -> bool:
		var rounds := life.game.alife.door_rounds
		rounds.note(job.room, what)
		if job.get("voice") and is_instance_valid(job.voice):
			job.voice.queue_free()
		one.pose = ""
		if rounds.is_secure(job.number):
			one.say(PoliceTalk.DOORS_DONE.pick_random().format({floor = job.number}), "", 0.0)
			return true
		var next := _next(life, one, job.number)
		if next.is_empty() or life._is_starving(one):
			return true
		for key: String in ["voice", "asked", "answers", "knocks", "busy", "tries", "warned"]:
			job.erase(key)
		job.merge(next, true)
		life.band._for = 0.0
		return false

	## Not where people live, even if nobody answers. Metal and foreign locks stay shut.
	func _may_go_in(life: Living, room: String) -> bool:
		var holder := life.game.alife.holder_of(Building.place(room))
		if holder != null and holder != life.band or life.band._is_theirs(Building.place(room)):
			return false
		return not life.game.is_locked(room) and not life.game.building.is_shut_in(Building.place(room)) or (life as Duty).lock_of(room) != null

	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		guards(life, one, job.x, life.band.leader() as Civilian, delta)
		return true

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		one.pose = ""
		DeedsOfBreach.stops(one)
		if job.get("voice") and is_instance_valid(job.voice):
			job.voice.queue_free()

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var rounds := life.game.alife.door_rounds
		for i in maxi(1, int((life as Duty).skips / EACH)):
			var next := _next(life, one, job.number)
			if next.is_empty():
				return
			var enters := _may_go_in(life, next.room)
			if enters and life.game.is_locked(next.room):
				life.pick_open(next.room)
			elif not enters and not _answers(life, next.room) and DeedsOfBreach.may(life, one, next.room):
				DeedsOfBreach.at_once(life, one, next.room)
				enters = true
			var holder := life.game.alife.holder_of(Building.place(next.room))
			rounds.note(next.room, "empty" if enters else "lives" if holder else "locked")
			one.mind.been[next.place] = life.now()
