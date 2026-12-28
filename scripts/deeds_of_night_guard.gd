class_name DeedsOfNightGuard
extends RefCounted
## What the night guard does with his day, see NightGuard and Deed. What he has agreed to do for the officers is in his memory:
## police_job = {what: "food" or "stairs", until, found: [ids], rooms}.

## Hours after which a job has gone on long enough.
const JOB_LASTS := 14.0


static func job_of(one: Civilian) -> Dictionary:
	return one.memory.get("police_job", {})


## Where the officers live, as long as that is still his floor, or "".
static func nypd(life: Living) -> String:
	var post := Police.post()
	return Building.place(post) if post and life.game.alife.ascent.home() == post else ""


## Before he goes and stands somewhere for long he eats and drinks what he has.
static func _eats_first(one: Civilian) -> bool:
	return one.needs.levels.food < Person.EATS_BELOW and one.kit.rations > 0 or one.needs.levels.water < Person.EATS_BELOW and one.kit.water > 0


## Stands there and looks one way and then the other. True once the time is up.
static func _stands(one: Civilian, job: Dictionary, delta: float) -> bool:
	job.busy = job.get("busy", 0.0) + delta
	job.turns = job.get("turns", 0.0) - delta
	if job.turns <= 0.0:
		job.turns = randf_range(7.0, 16.0)
		one.facing = -one.facing if one.facing else 1.0
		one.start(Soldier.Does.LISTENS if randf() < 0.25 else Soldier.Does.STANDS)
	elif not one.does in [Soldier.Does.STANDS, Soldier.Does.LISTENS]:
		one.start(Soldier.Does.STANDS)
	return job.busy > job.stint


## At the scanner or outside the door of the police, by turns.
class StandWatch:
	extends Deed
	const POSTS := [["hall_20_north", 640.0, NightGuardTalk.AT_SCANNER], ["hall_20_north", 978.0, NightGuardTalk.AT_DOOR]]
	const STINT := Vector2(110.0, 230.0)
	## How often he says something there.
	const TALKS := 0.35

	func _init() -> void:
		words = "stands guard"
		lasts = STINT.y + 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if DeedsOfNightGuard._eats_first(one) or one.needs.levels.health < 0.5:
			return {}
		var which: int = (int(one.memory.get("stood_at", 1)) + 1) % POSTS.size()
		var place := Building.place(POSTS[which][0])
		if not Flats.exists(place):
			return {}
		return {place = place, x = POSTS[which][1], which = which, worth = 0.5 - 0.3 * one.mind.fears(place), stint = randf_range(STINT.x, STINT.y)}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy") and not step(life, one, job.x, delta):
			return false
		if not job.has("busy") and randf() < TALKS:
			one.say(POSTS[job.which][2].pick_random(), "", 0.0)
		one.memory.stood_at = job.which
		return DeedsOfNightGuard._stands(one, job, delta) or DeedsOfNightGuard._eats_first(one)

	func at_once(_life: Living, one: Civilian, job: Dictionary) -> void:
		one.memory.stood_at = job.which


## Once through all four halls of floor 20.
class Round:
	extends Deed
	const EVERY := 4.0
	const LOOKS := Vector2(4.0, 9.0)

	func _init() -> void:
		words = "walks his round"
		lasts = 420.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("guard_round", EVERY) or DeedsOfNightGuard._eats_first(one) or one.needs.levels.health < 0.5:
			return {}
		var halls: Array = Building.HALLS.get(Flats.GUARDS_FLOOR, []).map(func(hall: String) -> String: return Building.place(hall))
		var from := maxi(0, halls.find(one.place))
		var stops := []
		for i in halls.size(): # in a ring
			var hall: String = halls[(from + i) % halls.size()]
			var x := life.game.building.width(hall) * randf_range(0.3, 0.7)
			if life.band._can_reach(hall, x) and one.mind.fears(hall) < 0.5:
				stops.append([hall, x])
		if stops.is_empty():
			return {}
		var first: Array = stops.pop_front()
		return {place = first[0], x = first[1], worth = 0.65, stops = stops, looks = randf_range(LOOKS.x, LOOKS.y)}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		if job.busy < job.looks:
			if one.does != Soldier.Does.LISTENS:
				one.start(Soldier.Does.LISTENS)
			return false
		if job.stops.is_empty():
			life.did("guard_round")
			one.say(NightGuardTalk.ROUND_DONE.pick_random(), "", 0.0)
			return true
		var next: Array = job.stops.pop_front()
		job.merge({place = next[0], x = next[1], there = false, busy = 0.0, looks = randf_range(LOOKS.x, LOOKS.y)}, true)
		return false

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("guard_round")
		for stop: Array in [[job.place, job.x]] + job.stops:
			one.mind.been[stop[0]] = life.now()


## In to the officers: he tells them what he saw, they tell him what they know, and he asks what he can do for them. Whoever of
## them is up shares food with him when he has none, and gives him some rounds when he runs out.
class CheckIn:
	extends Deed
	const EVERY := 6.0
	const NEAR := 150.0
	## Where he looks for them: at the desk first, then towards either end. And hours until he tries again when nobody was up.
	const LOOKS_AT := [1140.0, 1900.0, 420.0]
	const NOBODY := 2.0
	## Hours in which an officer he saw in a hall is worth going back to.
	const STILL_THERE := 0.7
	const FEW_ROUNDS := 12
	## How often they have something to do for him although they lack nothing.
	const HAS_JOB := 0.5

	func _init() -> void:
		words = "checks in with the police"
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var room := DeedsOfNightGuard.nypd(life)
		if room == "":
			return {}
		if DeedsOfNightGuard.job_of(one) and life.now() > DeedsOfNightGuard.job_of(one).until:
			one.memory.erase("police_job")
		var saw := one.mind.senses.last_known(Mind.IT)
		var is_urgent: bool = not saw.is_empty() and saw.at > life.done_at.get("check_in", -INF) and life.is_due("check_in", 1.0)
		if not is_urgent and (not life.is_due("check_in", EVERY) or DeedsOfNightGuard.job_of(one)) or life.now() < one.memory.get("nobody_up", -INF) + NOBODY:
			return {}
		var out := _met_outside(life, one)
		if out:
			return {place = out.place, x = out.x, worth = 0.95 if is_urgent else 0.75, looks = [out.x]}
		return {place = room, x = LOOKS_AT[0], worth = 0.95 if is_urgent else 0.75, looks = LOOKS_AT}

	## The last officer he saw in the halls or on the stairs of his floor, if that was not long ago.
	func _met_outside(life: Living, one: Civilian) -> Dictionary:
		var last := {}
		for who: String in one.mind.senses.knows:
			var known := one.mind.senses.last_known(who)
			if life.game.alife.person(who) is Officer and known and life.now() - known.at < STILL_THERE and known.at > last.get("at", -INF) and (Building.short(known.place) in Building.HALLS[20] or Building.short(known.place) == "stairs_20"):
				last = known
		return last

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		if job.has("asked"):
			return not life.game.speech.is_in_exchange(one)
		var by := _officer(life, one)
		if by == null:
			var which: int = job.get("looked", 0)
			if which < job.looks.size():
				if step(life, one, job.looks[which], delta):
					job.looked = which + 1
				return false
			one.say(NightGuardTalk.NOBODY_UP.pick_random(), "", 0.0)
			one.memory.nobody_up = life.now()
			return true
		if absf(by.x - one.x) > NEAR and job.busy < 45.0:
			step(life, one, by.x - signf(by.x - one.x) * (NEAR - 60.0), delta)
			return false
		if (by.is_talking() or by.is_chatting() or life.game.speech.is_in_exchange(by) or life.game.speech.is_in_exchange(one)) and job.busy < 60.0:
			one.start(Soldier.Does.STANDS)
			return false
		one.facing = signf(by.x - one.x) if by.x != one.x else one.facing
		one.start(Soldier.Does.STANDS)
		job.asked = true
		life.game.speech.exchange(_talks(life, one, by))
		return false

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var by := _officer(life, one, job.place)
		if by:
			_talks(life, one, by)
		else:
			one.memory.nobody_up = life.now()

	## Whoever of them he sees, or with a room whoever is in it, for hours that nobody watches.
	func _officer(life: Living, one: Civilian, unseen := "") -> Officer:
		var room := unseen if unseen else one.place
		var all := life.game.alife.alive().filter(func(who: Folk) -> bool: return who is Officer and who.place == room and who.is_fit() and who.is_awake() and not who.is_in_fight() and (unseen != "" or one.mind.senses.has(who.id_of())))
		all.sort_custom(func(a: Officer, b: Officer) -> bool: return absf(a.x - one.x) < absf(b.x - one.x))
		return all[0] if all else null

	## What is said, and what comes of it.
	func _talks(life: Living, one: Civilian, by: Officer) -> Array:
		var saw := one.mind.senses.last_known(Mind.IT)
		var is_new: bool = not saw.is_empty() and saw.at > life.done_at.get("check_in", -INF) and life.now() - saw.at < 24.0
		life.did("check_in")
		one.mind.talk_with(by.mind)
		var report: String = NightGuardTalk.REPORTS.pick_random()
		if is_new:
			report = NightGuardTalk.SAW_IT.pick_random() % [life.game.building.called_floor(saw.place), "just now" if life.now() - saw.at < 0.5 else "a few hours ago" if life.now() - saw.at < 10.0 else "yesterday"]
		var lines := [[one, report], [by, (NightGuardTalk.HEARD_BAD if is_new else NightGuardTalk.HEARD_HIM).pick_random()]]
		if one.kit.rations == 0 and life.meals() == 0 and life.game.alife.custody._shares(one, by):
			lines.append([by, NightGuardTalk.GETS_FOOD.pick_random()])
		if (one as ArmedResident).rounds_left() < FEW_ROUNDS:
			var rounds := life.game.alife.armory.spares(FEW_ROUNDS)
			if rounds:
				one.gets(rounds)
				lines.append([by, NightGuardTalk.GETS_ROUNDS.pick_random()])
		var guard := one as NightGuard
		if guard and life.game.alife.quartermaster.is_head(by) and not one.memory.get("was_asked_in", false) and guard.may_join_crew(): # once, a detective can ask again
			lines.append([by, NightGuardTalk.STAY_WITH_US.pick_random()])
			lines.append([one, NightGuardTalk.STAYS_WITH_THEM.pick_random()])
			guard.joins_crew.call_deferred()
			return lines
		if DeedsOfNightGuard.job_of(one).is_empty() and one.needs.levels.health > 0.6 and not one.mind.is_afraid():
			var what := _needs(by)
			lines.append([one, NightGuardTalk.OFFERS.pick_random()])
			lines.append([by, (NightGuardTalk.JOBS[what] if what else NightGuardTalk.NO_JOB).pick_random()])
			if what:
				one.memory.police_job = {what = what, until = life.now() + DeedsOfNightGuard.JOB_LASTS, found = [], rooms = 0}
				lines.append([one, NightGuardTalk.TAKES_JOB[what].pick_random()])
		return lines

	func _needs(by: Officer) -> String:
		var duty := by.living() as Duty
		if duty and not duty.content():
			return "food"
		return "stairs" if randf() < HAS_JOB else ""


## What he told them he would do: go through flats for food and water, or stand at the stairs for a while.
class PoliceJob:
	extends DeedsOfFood.Search
	const FINDS_FOR_THEM := 4
	const ROOMS := 3
	const STINT := Vector2(150.0, 260.0)
	const BEHIND_DOOR := 46.0

	func _init() -> void:
		super()
		words = "does a job for the police"
		tires = false
		lasts = 400.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var job := DeedsOfNightGuard.job_of(one)
		if job.is_empty() or DeedsOfNightGuard._eats_first(one) or one.needs.levels.health < 0.5:
			return {}
		if job.what == "stairs":
			var place := Building.place("stairs_%d" % Flats.GUARDS_FLOOR)
			for way: Array in life.game.building.ways(place):
				if way[0] in Building.HALLS[Flats.GUARDS_FLOOR].map(func(hall: String) -> String: return Building.place(hall)):
					return {place = place, x = way[1] + BEHIND_DOOR, worth = 0.8 - 0.3 * one.mind.fears(place), stint = randf_range(STINT.x, STINT.y)}
			return {}
		if is_over(job):
			return {}
		var best := best_flat(life, one)
		if best == "":
			job.rooms = ROOMS
			if job.found.is_empty(): # they hear that the next time
				one.memory.erase("police_job")
			return {}
		return {place = best, x = life.game.building.width(best) / 2.0, worth = 0.8}

	static func is_over(job: Dictionary) -> bool:
		return job.found.size() >= FINDS_FOR_THEM or job.rooms >= ROOMS

	func _has_enough(_life: Living, one: Civilian) -> bool:
		var job := DeedsOfNightGuard.job_of(one)
		return job.is_empty() or job.found.size() >= FINDS_FOR_THEM

	func _picks(life: Living, one: Civilian, item: Item) -> bool:
		return (item.id in Civilian.FOOD or item.id == "water") and not _has_enough(life, one) or one.wants_thing(item.id)

	func _take(life: Living, one: Civilian, drawer: Stash) -> int:
		var had := one.pack.size()
		var got := super(life, one, drawer)
		for id: String in one.pack.slice(had):
			if id in Civilian.FOOD or id == "water":
				DeedsOfNightGuard.job_of(one).get_or_add("found", []).append(id)
		return got

	func _has_searched(life: Living, path: String) -> void:
		super(life, path)
		var job := DeedsOfNightGuard.job_of(life.band.leader() as Civilian)
		if job:
			job.rooms += 1
			if is_over(job) and job.found.is_empty():
				life.band.leader().memory.erase("police_job")

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("stint"):
			return super(life, one, job, delta)
		if not job.has("busy"):
			if not step(life, one, job.x, delta):
				return false
			one.say(NightGuardTalk.AT_STAIRS.pick_random(), "", 0.0)
		if not DeedsOfNightGuard._stands(one, job, delta):
			return false
		one.memory.erase("police_job")
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.has("stint"):
			one.memory.erase("police_job")
		else:
			super(life, one, job)


## Into a drawer at the police, all that he found for them.
class BringToPolice:
	extends Deed

	func _init() -> void:
		words = "brings the police what he found"
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var job := DeedsOfNightGuard.job_of(one)
		var room := Police.storage() if DeedsOfNightGuard.nypd(life) else ""
		if job.is_empty() or job.what != "food" or job.found.is_empty() or not PoliceJob.is_over(job) or room == "":
			return {}
		var drawer := _free(life, room)
		return {place = room, x = drawer.position.x, worth = 0.9} if drawer else {}

	func _free(life: Living, room: String) -> Stash:
		for node: Node in life.game.place_called(room).get_children():
			if node is Stash and not node is Corpse and not node.on_floor and not node.is_queued_for_deletion():
				node._fill()
				if null in node.items:
					return node
		return null

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.has("asked"):
			return not life.game.speech.is_in_exchange(one)
		if not job.get("busy", 0.0) > 0.0 and not step(life, one, job.x, delta):
			return false
		if busy(life, one, job, delta, "search", "soft", 1.5, 0.2) < 3.0:
			return false
		at_once(life, one, job)
		one.pose = ""
		one.start(Soldier.Does.STANDS)
		job.asked = true
		var by := (Deeds.of("check_in") as CheckIn)._officer(life, one)
		if by and not by.is_talking() and not life.game.speech.is_in_exchange(by):
			life.game.speech.exchange([[one, NightGuardTalk.BRINGS.pick_random()], [by, NightGuardTalk.IS_THANKED.pick_random()]])
			life.game.alife.social.did(one, "brought", by)
		return false

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		for id: String in DeedsOfNightGuard.job_of(one).get("found", []):
			var drawer := _free(life, job.place)
			if drawer and one.loses(id):
				drawer.items[drawer.items.find(null)] = Item.new(id)
				drawer.changed()
		one.memory.erase("police_job")
