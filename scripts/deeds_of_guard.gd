class_name DeedsOfGuard
extends RefCounted
## What the officer does who stays behind while the other two are out: stand at the stairs, and walk the floor. Neither has
## somebody covering their back, so nobody does it on the first day, hurt, without anything to shoot with, or before the
## generator runs. They go by what they see and hear there, like everybody.


## Whether somebody goes out to do that now.
static func is_free(life: Living, one: Civilian) -> bool:
	var duty := life as Duty
	return duty != null and one is Officer and one.can_shoot() and one.needs.levels.health > 0.6 and not one.mind.is_afraid() and life.game.clock.day > Duty.STAYS_TOGETHER \
		and not duty.engine_comes_first() and not life.game.alife.ascent.has_begun() and duty._all_of_them().size() > 1


## Beside the door of the stairwell, with the eyes on the flight that comes down from above. It is the only way in.
class GuardStairs:
	extends Deed
	const EVERY := 6.0
	## The same while people sit at the base who cannot defend themselves.
	const WITH_GUESTS := 3.0
	## Seconds there, and how far behind the door to the hall.
	const STINT := Vector2(130.0, 240.0)
	const BEHIND_DOOR := 46.0
	## How often they say that nothing is there.
	const REPORTS := 75.0
	## Seconds that they look over their shoulder, and how often.
	const LOOKS_BACK := Vector2(2.5, 24.0)

	func _init() -> void:
		words = "guards the stairs"
		lasts = STINT.y + 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not DeedsOfGuard.is_free(life, one) or not life.is_due("guard_stairs", EVERY if (life as Duty).has_nobody_to_guard() else WITH_GUESTS):
			return {}
		var place := Building.place("stairs_%d" % (life as Duty).post_floor())
		if not Flats.exists(place):
			return {}
		return {place = place, x = _door(life, place) + BEHIND_DOOR, worth = 0.6 - 0.3 * one.mind.fears(place), stint = randf_range(STINT.x, STINT.y)}

	## Where the hall is, seen from the stairs.
	func _door(life: Living, place: String) -> float:
		for way: Array in life.game.building.ways(place):
			if way[0] in (life as Duty).halls():
				return way[1]
		return life.game.building.width(place) / 2.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		if not step(life, one, job.x, delta):
			return false
		var looks_back := one.mind.sure_of(Mind.IT) < 0.15 and fmod(job.busy, LOOKS_BACK.y) > LOOKS_BACK.y - LOOKS_BACK.x
		one.facing = 1.0 if looks_back else -1.0 # the flight down from above ends on the left in every stairwell
		if one.does != Soldier.Does.STANDS and one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.STANDS)
		if job.busy - job.get("said", 20.0 - REPORTS) > REPORTS:
			job.said = job.busy
			one.say(PoliceTalk.AT_STAIRS.pick_random(), "", 0.0)
		return job.busy > job.stint

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.did("guard_stairs")

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.get("there", false):
			life.did("guard_stairs")


## Once through every hall of the floor, and to the generator. Whatever is wrong with the lamps and the engine they notice on
## the way, see Duty._look_at_floor.
class WalkFloor:
	extends Deed
	const EVERY := 9.0
	## Seconds that they stand and listen in each of them.
	const LOOKS := Vector2(3.0, 6.0)
	## And beside the generator, which everything at their base hangs on.
	const STAYS := Vector2(40.0, 80.0)

	func _init() -> void:
		words = "walks the floor"
		lasts = 420.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not DeedsOfGuard.is_free(life, one) or not life.is_due("walk_floor", EVERY):
			return {}
		var stops := _stops(life, one)
		if stops.is_empty():
			return {}
		var first: Array = stops.pop_front()
		return {place = first[0], x = first[1], worth = 0.5, stops = stops, looks = randf_range(LOOKS.x, LOOKS.y)}

	## The nearest hall first, then on in a ring, and the generator last.
	func _stops(life: Living, one: Civilian) -> Array:
		var duty := life as Duty
		var stops := []
		var halls := duty.halls()
		var from := maxi(0, halls.find(one.place))
		for i in halls.size():
			var hall: String = halls[(from + i) % halls.size()]
			stops.append([hall, life.game.building.width(hall) * randf_range(0.35, 0.65)])
		var engine := duty.engine_at()
		if engine:
			stops.append([Building.place(engine[0]), engine[1]])
		return stops.filter(func(stop: Array) -> bool: return life.band._can_reach(stop[0], stop[1]) and one.mind.fears(stop[0]) < 0.5)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		if one.does != Soldier.Does.LISTENS and job.busy < job.looks:
			one.start(Soldier.Does.LISTENS)
		if job.busy < job.looks:
			return false
		(life as Duty)._look_at_floor()
		if job.stops.is_empty():
			life.did("walk_floor")
			one.say((PoliceTalk.FLOOR_CLEAR if not (life as Duty).is_engine_down() else PoliceTalk.ENGINE_IS_OUT).pick_random(), "", 0.0)
			return true
		if (life as Duty).is_engine_down(): # that cannot wait until the round is over
			one.say(PoliceTalk.ENGINE_IS_OUT.pick_random(), "", 0.0)
			return true
		var next: Array = job.stops.pop_front()
		job.merge({place = next[0], x = next[1], there = false, busy = 0.0, looks = randf_range(LOOKS.x, LOOKS.y) if job.stops else randf_range(STAYS.x, STAYS.y)}, true)
		return false

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("walk_floor")
		var duty := life as Duty
		for stop: Array in [[job.place, job.x]] + job.stops:
			if stop[0] in duty.halls():
				if life.game.building.has_power(stop[0]):
					duty.dark.erase(stop[0])
				elif not duty.dark.has(stop[0]):
					duty.dark[stop[0]] = {why = "dark", at = life.now()}
			duty._mind_engine(stop[0])
			one.mind.been[stop[0]] = life.now()
