class_name DeedsOfFamily
extends RefCounted
## What only the Vances of floor 22 and their guards do, see VanceFamily. Garret sends his guards after his daughters, repairs his intercom, calls the
## police and the military, and boards himself in once both girls are back. The guards stand outside the door. The daughters run from
## door to door, see RunawayLife.


## The intercom of the flat if it is burnt through, or null.
static func broken_intercom(game: Game) -> Intercom:
	var intercom := _intercom(game)
	return intercom if intercom and intercom.broken else null


static func _intercom(game: Game) -> Intercom:
	var path := Building.place(VanceFamily.HOME)
	return RoomCalls.intercom_in(game.place_called(path)) if Flats.exists(path) else null


static func _is_hungry(one: Civilian) -> bool:
	return one.needs.levels.food < 0.3 or one.needs.levels.water < 0.3


# --- Garret -------------------------------------------------------------------------------------------------------------------------

## Garret himself, which happens seldom, see VanceFamily.goes_himself. Mostly his guards do it, see GuardSearch.
## He goes where he has heard or seen her last, else from hall to hall the way she ran, and shouts her name. Where furniture is in
## the way he pulls it apart.
class Search:
	extends Deed
	const EVERY := 0.9
	const SHOUTS := [0.4, 7.5]
	const LISTENS := 14.0
	const STINT := 130.0
	const FRESH := 4.0
	const LOUD := 1.5

	func _init() -> void:
		words = "looks for a daughter"
		speed = Person.HURRIES
		lasts = 420.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var misses := _misses(life, one)
		if misses.is_empty() or one.mind.is_afraid() or DeedsOfFamily._is_hungry(one) or not life.is_due("family_search", _rests_for()):
			return {}
		var step: int = one.memory.get("search_at", 0)
		var id: String = misses[step % misses.size()]
		for girl: String in misses: # one of them made a noise
			var known := one.mind.senses.last_known(girl)
			if known and known.place and known.place != Building.place(VanceFamily.HOME) and known.at > one.memory.get("looked_there", -INF) and life.now() - known.at < FRESH and life.band._can_reach(known.place, known.x):
				return {place = known.place, x = known.x, worth = 1.3, id = girl, known_at = known.at}
		var stops := _stops(life, id)
		var to: Array = stops[(step / misses.size()) % stops.size()]
		if life.band._can_reach(to[0], to[1]):
			return {place = to[0], x = to[1], worth = 1.0, id = id}
		var block := EscapeWay.first_block(life.game, one.place, one.x, to[0], to[1], one)
		if block and life.band._can_reach(block.place, block.x):
			return {place = block.place, x = block.x, worth = 1.0, id = id, block = block}
		return {}

	## Whom he goes out for.
	func _misses(life: Living, _one: Civilian) -> Array:
		var family := life.game.alife.family
		return family.missing() if family.goes_himself() else []

	func _rests_for() -> float:
		return EVERY

	func _says(_one: Civilian, what: String) -> String:
		return {"calls": FamilyTalk.CALLS_HER, "nothing": FamilyTalk.NO_ANSWER, "clears": FamilyTalk.CLEARS}[what].pick_random()

	func _stops(life: Living, id: String) -> Array:
		var building := life.game.building
		var all := []
		for hall: String in Building.HALLS[22]:
			all.append([Building.place(hall), building.width(Building.place(hall)) * 0.5])
		all.shuffle()
		all = all.slice(0, 1)
		for number: int in ([23, 24, 25] if id == VanceFamily.ALICE else [21, 20]):
			var landing := EscapeWay.landing(number)
			if landing:
				all.append(landing)
		return all

	func done(life: Living, _one: Civilian, job: Dictionary) -> float:
		return EscapeWay.done(life.game, job.block) if job.has("block") else -1.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.has("block"):
			return _clears(life, one, job, delta)
		job.busy = job.get("busy", 0.0) + delta
		one.start(Soldier.Does.LISTENS)
		if fmod(job.busy, 3.0) < delta:
			one.facing = -one.facing
		if job.get("shouted", 0) < SHOUTS.size() and job.busy > SHOUTS[job.get("shouted", 0)]:
			job.shouted = job.get("shouted", 0) + 1
			_shouts(one, job)
		if not job.id in _misses(life, one):
			return true
		if job.busy < LISTENS:
			return false
		one.say(_says(one, "nothing"), "", 0.0)
		return true

	func _shouts(one: Civilian, job: Dictionary) -> void:
		one._game.speech.say(_says(one, "calls").format({girl = VanceFamily.first_name(job.id)}), one, LOUD)

	func _clears(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if EscapeWay.is_open(life.game, job.block):
			return true
		if not job.has("busy"):
			one.say(_says(one, "clears"), "", 0.0)
			one.facing = signf(job.block.at - one.x) if job.block.at != one.x else 1.0
		var pose: Array = EscapeWay.POSES.get(job.block.what, EscapeWay.POSES[""])
		busy(life, one, job, delta, pose[0], pose[1], pose[2], pose[3])
		return EscapeWay.work_on(life.game, job.block, delta / life.game.clock.seconds_per_hour) or job.busy > STINT

	## Only a place where he has been is done. Planning alone, or being called away on the way, does not count.
	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("busy"):
			_was_there(life, one, job)

	func _was_there(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("family_search")
		if job.has("known_at"):
			one.memory.looked_there = job.known_at
		else:
			one.memory.search_at = one.memory.get("search_at", 0) + 1

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		_was_there(life, one, job)
		if job.has("block"):
			EscapeWay.work_on(life.game, job.block, 0.4)
		for girl: Folk in life.game.alife.family.daughters():
			if girl.place == job.place and girl is Runaway:
				(girl as Runaway).meets_searcher(one as VanceMan)


## With wire out of electrical scrap, by hand and with much advice for whoever built it.
class MendIntercom:
	extends Deed
	const TAKES := 11.0

	func _init() -> void:
		words = "repairs the intercom"
		goes_out = false

	func plan(life: Living, one: Civilian) -> Dictionary:
		var intercom := DeedsOfFamily.broken_intercom(life.game)
		if intercom == null:
			return {}
		if not "electric_scrap" in one.pack:
			if one.place == life.home_path() and life.is_due("wants_wire", 7.0):
				life.did("wants_wire")
				one.say(FamilyTalk.NEEDS_SCRAP.pick_random(), "", 0.0)
			return {}
		return {place = life.home_path(), x = intercom.position.x, worth = 1.3}

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		return job.get("busy", 0.0) / TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if DeedsOfFamily.broken_intercom(life.game) == null:
			return true
		if not job.has("busy"):
			one.say(FamilyTalk.MENDS.pick_random(), "", 0.0)
			one.facing = 1.0
		if busy(life, one, job, delta, "tap", "screw", 3.0, 0.25) < TAKES:
			return false
		at_once(life, one, job)
		one.say(FamilyTalk.MENDED.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		var intercom := DeedsOfFamily.broken_intercom(life.game)
		if intercom and one.loses("electric_scrap"):
			intercom.broken = false
			intercom.queue_redraw()
			life.done_at.erase("family_call") # there is a lot to say


## Over the intercom at home: to the police and to the military in turns, above all to whoever would hear him.
class CallForHelp:
	extends Deed
	const MISSES := 3.0
	const OTHERWISE := 12.0
	const RINGS := 3.0
	const TAKES := 11.0

	func _init() -> void:
		words = "calls for help over the intercom"
		goes_out = false
		lasts = 40.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var family := life.game.alife.family
		if not life.is_due("family_call", MISSES if family.missing() else OTHERWISE):
			return {}
		var intercom := DeedsOfFamily._intercom(life.game)
		if intercom == null or not intercom.can_speak(life.game):
			return {}
		var last: String = family.calls[-1].to if family.calls else "army"
		var whom := "police" if last == "army" else "army"
		if not family.is_heard_by(whom) and family.is_heard_by(last):
			whom = last
		return {place = life.home_path(), x = intercom.position.x, worth = 1.1, whom = whom}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		one.start(Soldier.Does.STANDS)
		one.facing = 1.0
		if job.busy < RINGS:
			if not job.has("rings"):
				job.rings = true
				life.be_loud(one, 0.4, "switch")
			return false
		if not job.has("said"):
			job.said = true
			life.did("family_call")
			life.game.alife.family.calls_for_help(one as VanceMan, job.whom)
		if job.busy < TAKES:
			return false
		if not life.game.alife.family.calls[-1].answered:
			one.say(FamilyTalk.NOBODY_THERE.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("family_call")
		life.game.alife.family.calls_for_help(one as VanceMan, job.whom)


## Both are home again after one of them was out: nobody leaves any more.
class ShutIn:
	extends DeedsOfHome.BoardUp

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var family := life.game.alife.family
		var girls := family.daughters()
		if life.band.home != VanceFamily.HOME or life.is_boarded() or life.boards(life.band.home) == null or girls.size() < 2 or family.missing():
			return {}
		if not girls.all(func(one: Folk) -> bool: return one is Runaway and one.is_back_home() and one.place == life.home_path()) or not girls.any(func(one: Runaway) -> bool: return one.has_run()):
			return {}
		return {place = life.home_path(), x = Building.ROOMS[life.band.home][3] - Deed.ARM, worth = 1.1}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("junk"):
			job.junk = one.pack.count("slat") < Barricade.NEEDS
			one.say(FamilyTalk.SHUTS.pick_random(), "", 0.0)
		return super(life, one, job, delta)


# --- the guards ----------------------------------------------------------------------------------------------------------------------

## One on each side of the door.
class GuardDoor:
	extends Deed
	const STINT := Vector2(120.0, 260.0)
	const BESIDE_DOOR := 58.0
	## Hours after each stint in which food and a round of the floor come first.
	const BREAK := 0.25
	const TALKS := 0.2

	func _init() -> void:
		words = "guards the door of 2202"
		lasts = STINT.y + 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var about: Array = Building.ROOMS[VanceFamily.HOME]
		var place := Building.place(about[1])
		if DeedsOfFamily._is_hungry(one) or one.needs.levels.health < 0.5:
			return {}
		var side := 1.0 if life.game.alife.family.all().filter(func(other: Folk) -> bool: return other.data.family == "guard").find(one) == 0 else -1.0
		return {place = place, x = about[2] + side * BESIDE_DOOR, worth = 0.96 if life.is_due("guard_door", BREAK) else 0.5, stint = randf_range(STINT.x, STINT.y), side = side}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy"):
			one.facing = job.side
			if randf() < TALKS:
				one.say(FamilyTalk.POST.pick_random(), "", 0.0)
		job.busy = job.get("busy", 0.0) + delta
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		if fmod(job.busy, 23.0) < delta:
			one.facing = -one.facing
		if job.busy > job.stint:
			life.did("guard_door")
			return true
		return false


class GuardHalls:
	extends DeedsOfNightGuard.Round

	func _init() -> void:
		super()
		words = "looks after the halls of floor 22"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("guard_round", EVERY) or DeedsOfFamily._is_hungry(one) or one.needs.levels.health < 0.5:
			return {}
		var stops := []
		for hall: String in Building.HALLS[22]:
			var x := life.game.building.width(Building.place(hall)) * randf_range(0.3, 0.7)
			if life.band._can_reach(Building.place(hall), x) and one.mind.fears(Building.place(hall)) < 0.5:
				stops.append([Building.place(hall), x])
		if stops.is_empty():
			return {}
		var first: Array = stops.pop_front()
		return {place = first[0], x = first[1], worth = 0.85, stops = stops, looks = randf_range(LOOKS.x, LOOKS.y), says = FamilyTalk.ROUND}


## Garret has sent him after a daughter. He looks for her as Garret would, but does not stop for long, and comes back now and then to
## say that there is nothing. Once he has her he walks her home.
class GuardSearch:
	extends Search
	const GOES_ON := 0.12
	const REPORTS_AFTER := 6
	const GETS_HER_OUT := 0.5

	func _init() -> void:
		super()
		words = "looks for a daughter of the Vances"

	func _misses(_life: Living, one: Civilian) -> Array:
		return [one.memory.sent_for] if one.memory.get("sent_for", "") else []

	func _rests_for() -> float:
		return GOES_ON

	func _says(_one: Civilian, what: String) -> String:
		return {"calls": FamilyTalk.GUARD_CALLS_HER, "nothing": FamilyTalk.GUARD_NO_ANSWER, "clears": FamilyTalk.GUARD_CLEARS}[what].pick_random()

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.needs.levels.health < 0.5:
			return {}
		if one.memory.get("brings_home", false) or _misses(life, one) and one.memory.get("looked", 0) >= REPORTS_AFTER and not DeedsOfFamily._is_hungry(one):
			var home := Building.place(VanceFamily.HOME)
			var x := life.band.spot_at_home(one)
			return {place = home, x = x, worth = 1.5, id = "", reports = true} if life.band._can_reach(home, x) else {}
		var job := _to_the_door(life, one)
		if job.is_empty():
			job = super(life, one)
		if job:
			job.worth *= 1.25
		return job

	## Somebody said in which flat she is.
	func _to_the_door(life: Living, one: Civilian) -> Dictionary:
		var clue: Dictionary = one.memory.get("clue", {})
		if clue.is_empty() or not clue.id in _misses(life, one):
			return {}
		if not clue.has("room"): # they saw her somewhere
			one.mind.senses.be_told(clue.id, clue.place, clue.x)
			one.memory.erase("clue")
			return {}
		var about: Array = Building.ROOMS[clue.room]
		var hall := Building.place(about[1])
		if DeedsOfFamily._is_hungry(one) or one.mind.is_afraid():
			return {}
		if life.band._can_reach(hall, about[2] - ARM):
			return {place = hall, x = about[2] - ARM, worth = 1.2, id = clue.id, door = clue.room}
		var block := EscapeWay.first_block(life.game, one.place, one.x, hall, about[2] - ARM, one)
		return {place = block.place, x = block.x, worth = 1.2, id = clue.id, block = block} if block and life.band._can_reach(block.place, block.x) else {}

	## He knocks. Whoever took her in lets her go with him. Whoever holds her there does so only if he makes them.
	func _asks_at_door(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		one.facing = 1.0
		if not job.has("knocks"):
			job.knocks = true
			DoorVoice.knock(life.game, job.door, 0.7, 4)
			life.game.alife.noise(one.place, one.x, 1.0, one, false, "knock")
			life.game.mimic.hear_people(one.place, one.x, 1.0, one.id_of())
			one.say((FamilyTalk.GUARD_AT_DOOR.pick_random() as String).format({girl = VanceFamily.first_name(job.id)}), "", 0.0)
		if job.busy < 8.0:
			return false
		_gets_her(life, one, job)
		return true

	func _gets_her(life: Living, one: Civilian, job: Dictionary) -> void:
		one.memory.erase("clue")
		var girl := life.game.alife.person(job.id) as Runaway
		if girl == null or girl.place != Building.place(job.door) or not girl.is_awake():
			one.say(_says(one, "nothing"), "", 0.0)
			return
		var stage: String = girl.run_of().stage
		if stage == "held" and randf() > GETS_HER_OUT:
			one.say(FamilyTalk.GUARD_IS_REFUSED.pick_random(), "", 0.0)
			one.memory.clue = {room = job.door, at = life.now(), id = job.id}
			return
		if stage in ["held", "hides"]:
			if stage == "held":
				girl.goes_free("a guard of her father came for her")
			girl.living().stop()
			girl.enter(job.place, Building.ROOMS[job.door][2])
			life.game.sounds.play_from(job.place, life.game.building.door_sound(job.place, Building.place(job.door)), life.game, one.x, 0.5)
			girl.run_of().denied = 9 # she has nowhere else to go now
			one.mind.senses.be_told(job.id, girl.place, girl.x, 1.0)
			if stage == "hides":
				girl.run_of().stage = "goes"
				girl.meets_searcher(one as VanceMan)
			else:
				one.memory.erase("sent_for")
				one.memory.merge({brings_home = true, found = job.id}, true)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.has("door"):
			return _asks_at_door(life, one, job, delta)
		if not job.has("reports"):
			return super(life, one, job, delta)
		job.busy = 1.0
		return true # what they say is up to VanceFamily: Garret has to be there

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.has("door"):
			life.game.place_called(job.place)
			one.enter(job.place, job.x)
			_gets_her(life, one, job)
		super(life, one, job)

	func _was_there(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.has("reports"):
			one.memory.has_report = not one.memory.has("brings_home")
			one.memory.erase("brings_home")
			one.memory.looked = 0
			return
		super(life, one, job)
		one.memory.looked = one.memory.get("looked", 0) + 1


## One of the two is inside, a few steps from Garret or a daughter, and goes along when that one goes out.
class GuardNear:
	extends Deed
	const STINT := Vector2(60.0, 140.0)
	const BESIDE := 74.0
	const TOO_FAR := 190.0
	const TALKS := 0.25

	func _init() -> void:
		words = "stays with the family"
		lasts = STINT.y + 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var family := life.game.alife.family
		if DeedsOfFamily._is_hungry(one) or one.needs.levels.health < 0.4 or one.memory.get("sent_for", ""):
			return {}
		var ward := family.ward_of(one)
		if ward.is_empty():
			return {}
		var is_out: bool = ward[0] != Building.place(VanceFamily.HOME)
		if not is_out and not family.is_inside(one):
			return {}
		var level := life.game.place_called(ward[0])
		var side := 1.0 if one.x > ward[1] else -1.0
		if one.place != ward[0]:
			side = 1.0 if ward[1] < life.game.building.width(ward[0]) / 2.0 else -1.0
		var x: float = ward[1] + side * BESIDE
		if x < level.walk_from + 20.0 or x > level.walk_to - 20.0:
			x = ward[1] - side * BESIDE
		x = level.to_stand(x)
		return {place = ward[0], x = x, worth = 1.05 if is_out else 0.7, stint = randf_range(STINT.x, STINT.y), side = signf(x - ward[1])} if life.band._can_reach(ward[0], x) else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy"):
			one.facing = job.side
			if randf() < TALKS:
				one.say(FamilyTalk.BESIDE_THEM.pick_random(), "", 0.0)
		job.busy = job.get("busy", 0.0) + delta
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		if fmod(job.busy, 19.0) < delta:
			one.facing = -one.facing
		if fmod(job.busy, 2.0) < delta:
			var ward := life.game.alife.family.ward_of(one)
			if ward.is_empty() or ward[0] != one.place or absf(ward[1] - one.x) > TOO_FAR:
				return true
		return job.busy > job.stint


## They have two violet lamps and do not know what those are good for. When something is about or it is dark they want more light.
class SetUpViolet:
	extends Deed
	const CARRIES := 5.0
	const EVERY := 3.0

	func _init() -> void:
		words = "sets up a violet lamp"
		goes_out = false
		lasts = 400.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.place != life.home_path() or not life.is_due("family_uv", EVERY) or not life.game.building.is_engine_on(22) or one.memory.get("sent_for", ""):
			return {}
		if one.mind.sure_of(Mind.IT) < 0.1 and one.mind.lessons.is_empty() and life.game.clock.night() < 0.5:
			return {}
		if life.game.alife.bands.any(func(band: Band) -> bool: return band != life.band and band.living and band.living.job.get("deed", "") == "family_uv"):
			return {}
		for light: UvLamps.Light in life.game.uv_lamps.lights:
			if light.flat and light.place == one.place and not light.is_up() and not light.pinned:
				return {place = one.place, x = light.x - ARM / 2.0, worth = 0.9}
		return {}

	func _lamp(life: Living, one: Civilian) -> UvLamps.Light:
		var best: UvLamps.Light = null
		for light: UvLamps.Light in life.game.uv_lamps.lights:
			if light.flat and light.place == one.place and not light.is_up() and (best == null or absf(light.x - one.x) < absf(best.x - one.x)):
				best = light
		return best

	func _spot(life: Living) -> float:
		for x: float in VanceFamily.VIOLET_STANDS:
			if not life.game.uv_lamps.lights.any(func(light: UvLamps.Light) -> bool: return light.flat and light.done > 0.0 and absf(light.x - x) < 30.0):
				return x
		return VanceFamily.VIOLET_STANDS[0]

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var uv := life.game.uv_lamps
		if job.has("to"): # it is in their hands
			if not step(life, one, job.to - ARM / 2.0, delta):
				return false
			var lamp := uv.put(one.place, job.to)
			lamp.flat = VanceFamily.HOME
			lamp.done = 0.01
			job.erase("to")
			job.lamp = lamp
			one.start(Soldier.Does.STANDS)
			return false
		var lamp: UvLamps.Light = job.get("lamp") if job.has("lamp") else _lamp(life, one)
		if lamp == null or not lamp in uv.lights:
			return true
		if busy(life, one, job, delta, "low") < CARRIES and not job.has("lamp"):
			return false
		if lamp.done <= 0.0:
			job.to = _spot(life)
			uv.lift(lamp)
			one.pose = ""
			return false
		job.lamp = lamp
		if not uv.go_on(lamp, delta / 180.0 * SPEEDS):
			return false
		life.did("family_uv")
		one.say(FamilyTalk.LAMP_UP.pick_random(), "", 0.0)
		return true

	## Nobody in this family wants to kneel before a lamp for an hour.
	const SPEEDS := 3.0

	## Called away with it in their hands: it is put down there.
	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("to"):
			life.game.uv_lamps.put(one.place, one.x).flat = VanceFamily.HOME
			job.erase("to")

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		var lamp := _lamp(life, one)
		if lamp:
			var x := _spot(life)
			life.game.uv_lamps.lift(lamp)
			lamp = life.game.uv_lamps.put(one.place, x)
			lamp.flat = VanceFamily.HOME
			life.game.uv_lamps.go_on(lamp, 1.0)
			life.did("family_uv")


# --- the daughters --------------------------------------------------------------------------------------------------------------------------

class RunOn:
	extends Deed

	func _init() -> void:
		words = "runs through the building"
		speed = Person.HURRIES
		goes_anywhere = true
		dares = true
		lasts = 900.0

	func work(life: Living, one: Civilian, job: Dictionary, _delta: float) -> bool:
		if job.why == "room":
			(life as RunawayLife).is_let_in_again(one as Runaway)
		if job.why == "police":
			(life as RunawayLife).reaches_police(one as Runaway)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.game.place_called(job.place)
		one.enter(job.place, job.x)
		work(life, one, job, 0.0)


## Somebody makes her come along, see Runaway.is_led_away. She walks a few steps behind them.
class IsLed:
	extends Deed
	const BEHIND := 62.0

	func _init() -> void:
		words = "has to come along"
		speed = Person.HURRIES
		goes_anywhere = true
		dares = true
		lasts = 900.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var girl := one as Runaway
		var who := girl.holder()
		if girl.run_of().stage != "held" or who == null or girl.is_in_that_room() and who.place == one.place:
			return true
		var gap := absf(who.x - one.x)
		if who.place == one.place and gap <= BEHIND + (4.0 if one.does == Soldier.Does.WALKS else 20.0):
			if one.does != Soldier.Does.STANDS:
				one.start(Soldier.Does.STANDS)
			return false
		life.band.travel(one, who.place, who.x - signf(who.x - one.x) * BEHIND if who.place == one.place else who.x, Person.RUNS if gap > 300.0 else Person.HURRIES if gap > 130.0 else Person.WALKS, delta)
		job.place = one.place # else Living would send her back to where they began
		job.x = one.x
		return false

	func at_once(_life: Living, one: Civilian, _job: Dictionary) -> void:
		var girl := one as Runaway
		var who := girl.holder()
		if who:
			one.enter(who.place, who.x - BEHIND)


## Loudly, at any door. Nobody knows what is out there, and most do not open.
class AskShelter:
	extends Deed
	const KNOCKS_FOR := 2.6
	const HEARS := 7.0
	const WAITS := 26.0
	const LOUD := 1.15

	func _init() -> void:
		words = "asks somebody to let her in"
		speed = Person.HURRIES
		goes_anywhere = true
		dares = true
		lasts = 200.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var girl := one as Runaway
		var game := life.game
		job.busy = job.get("busy", 0.0) + delta
		one.facing = 1.0
		if job.busy < KNOCKS_FOR:
			one.pose = "beat"
			if one.does != Soldier.Does.WORKS:
				one.start(Soldier.Does.WORKS)
			if not job.has("knocks"):
				job.knocks = true
				DoorVoice.knock(game, job.room, 0.7, 5, true)
				game.alife.noise(one.place, one.x, LOUD, one, false, "knock")
				game.mimic.hear_people(one.place, one.x, LOUD, one.id_of())
			return false
		if not job.has("asked"):
			job.asked = true
			one.pose = ""
			one.start(Soldier.Does.LISTENS)
			one.say(girl.line(FamilyTalk.KNOCKS), "", 0.0)
			if game.shown_place() == Building.place(job.room):
				girl.run_of().asked[job.room] = life.now()
				job.voice = DoorVoice.at_door(game, VoiceCall.new(false, func(at: Node2D) -> void: girl.answer_through(at)), WAITS)
			else:
				job.host = (life as RunawayLife).asks_at(girl, job.room)
		if one.is_talking():
			job.busy = HEARS
			return false
		if one.memory.get("let_in", false):
			one.memory.erase("let_in")
			(life as RunawayLife).is_let_in(girl, job.room, game.survivor)
			return true
		if one.memory.get("sent_away", false):
			one.memory.erase("sent_away")
			girl.run_of().denied += 1
			return true
		if job.busy < (HEARS if not job.has("voice") else WAITS + KNOCKS_FOR):
			return false
		if not job.has("voice"):
			_hears_answer(life as RunawayLife, girl, job)
		return true

	func _hears_answer(life: RunawayLife, girl: Runaway, job: Dictionary) -> void:
		var host := job.get("host") as Civilian
		if not is_instance_valid(host) or not host.is_out():
			girl.say(girl.line(FamilyTalk.NOBODY), "", 0.0)
			return
		if RunawayLife.opens_for_her(host, girl):
			life.game.speech.exchange([[host, FamilyTalk.ACCEPTS.pick_random()], [girl, girl.line(FamilyTalk.IS_ACCEPTED)]])
			life.is_let_in(girl, job.room, host)
			return
		girl.run_of().denied += 1
		life.game.speech.exchange([[host, (FamilyTalk.DENIES_VANCE if randf() < 0.2 else FamilyTalk.DENIES).pick_random()], [girl, girl.line(FamilyTalk.IS_DENIED)]])

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if is_instance_valid(job.get("voice")):
			job.voice.queue_free()

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.game.place_called(job.place)
		one.enter(job.place, job.x)
		if life.game.shown_place() == Building.place(job.room):
			return
		job.host = (life as RunawayLife).asks_at(one as Runaway, job.room)
		_hears_answer(life as RunawayLife, one as Runaway, job)


## Somebody has let her in. She is a guest who cannot sit still.
class HidesOut:
	extends Deed
	const TALKS := Vector2(50.0, 130.0)

	func _init() -> void:
		words = "stays with somebody who let her in"
		goes_out = false
		goes_anywhere = true
		lasts = 1e6

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var girl := one as Runaway
		var about := girl.run_of()
		if about.stage != "hides":
			return true
		if absf(one.x - about.x) > 3.0 and not job.has("settled"):
			step(life, one, about.x, delta)
			return false
		job.settled = true
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		if job.busy > job.get_or_add("talks", randf_range(TALKS.x, TALKS.y)):
			job.talks = job.busy + randf_range(TALKS.x, TALKS.y)
			if not one.is_talking():
				one.say(girl.line(FamilyTalk.STAYS), "", 0.0)
				life.be_loud(one, 0.7, "bang" if randf() < 0.3 else "")
		if life.now() < about.until:
			return false
		(life as RunawayLife).moves_on(girl)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		if life.now() >= (one as Runaway).run_of().until:
			(life as RunawayLife).moves_on(one as Runaway)
