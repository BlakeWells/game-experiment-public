class_name DeedsOfRadio
extends RefCounted
## What the police do to get their two-way radio to work, see PoliceRadio: up to floor 23 for the part, back with it, and then
## hours at the desk. Two of them go, the one at the post repairs as well.


static func _radio(life: Living) -> PoliceRadio:
	return life.game.alife.police_radio


## Two floors and more above them, so not before every door of their floor and the next one is checked, the stairs are free, their own power runs, and they have something to eat.
static func _may_go(life: Living, one: Civilian) -> bool:
	var duty := life as Duty
	var radio := _radio(life)
	return duty != null and radio.is_to_be_fetched() and not duty.is_cut_off() and not duty.engine_comes_first() \
		and not life.game.alife.ascent.has_begun() and not life.game.alife.ascent.has_joined and Building.ROOMS.has(PoliceRadio.LIES_IN) and not life._is_starving(one) \
		and not DoorRounds.FIRST.any(func(number: int) -> bool: return life.game.alife.door_rounds.holds_up(duty, number))


static func _worth(one: Civilian, place: String) -> float:
	return 1.0 - 0.6 * one.mind.fears(place)


## The furniture between floor 22 and 23. They need hours for it, and it is heard far away.
class ClearWay:
	extends Deed
	const AT := 236.0
	const STINT := 300.0

	func _init() -> void:
		by_light = true
		words = "clears the stairs to floor 23"
		lasts = STINT + 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.game.building.barricade_shut or not DeedsOfRadio._may_go(life, one):
			return {}
		var place := Building.place("stairs_22")
		return {place = place, x = AT + DeedsOfPolice.ClearPost.ROOM, worth = DeedsOfRadio._worth(one, place)}

	func done(life: Living, _one: Civilian, _job: Dictionary) -> float:
		return life.game.building.barricade_work / Building.BARRICADE_TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		return _pulls(life, one, job, delta) or job.busy > STINT

	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		_pulls(life, one, job, delta)
		return true

	## As at the big heap: the first one breaks it apart, the others pull on a strap behind them.
	func _pulls(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var heap := DeedsOfPolice.ClearPost
		var behind := rank(life, one)
		one.strap = heap.ROOM + heap.APART * behind
		if not step(life, one, AT + one.strap, delta):
			return not life.game.building.barricade_shut
		one.facing = -1.0
		var hands: Dictionary = job.get_or_add("hands", {}).get_or_add(one.id_of(), {})
		if moves_on(life, one, hands, heap.MOVES_BEHIND if behind else heap.MOVES, delta):
			one.say(RadioTalk.CLEARS.pick_random(), "clears", 0.2)
		return life.game.building.clear_barricade(delta / life.game.clock.seconds_per_hour)

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.game.building.clear_barricade((life as Duty).skips * life.band.fit().size())


## The main maintenance room has a steel door and nobody has its key. They pry it open, and all of the floor hears
## that: the floor on which the monster lives. Only one crowbar fits into the gap. The others watch the hall with their backs to it,
## and because they take turns nobody gets tired, so it goes faster with every one of them.
class ForceDoor:
	extends Deed
	const STINT := 300.0
	## From the middle of the door to whoever works on its lock, at an arm's and a crowbar's length.
	const BESIDE := 80.0
	const TURN := 60.0
	const MOVES := [["pries", 4, "bang", 0.8], ["wipes", 1, "", 0.0], ["strikes", 5, "bang", 0.6], ["pries", 3, "bang", 0.8]]

	func _init() -> void:
		by_light = true
		words = "breaks a steel door open"
		lasts = STINT + 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.game.building.barricade_shut or not life.game.is_locked(PoliceRadio.LIES_IN) or not DeedsOfRadio._may_go(life, one):
			return {}
		var room: Array = Building.ROOMS[PoliceRadio.LIES_IN]
		var place := Building.place(room[1])
		return {place = place, x = room[2] + BESIDE, worth = DeedsOfRadio._worth(one, place)}

	func done(life: Living, _one: Civilian, _job: Dictionary) -> float:
		return DeedsOfRadio._radio(life).pried / DeedsOfRadio._radio(life).pries_for

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("spoke"):
			job.spoke = true
			one.say(RadioTalk.FORCES.pick_random(), "", 0.0)
		job.busy = job.get("busy", 0.0) + delta
		_takes_part(life, one, job, delta)
		return not life.game.is_locked(PoliceRadio.LIES_IN) or job.busy > STINT

	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		_takes_part(life, one, job, delta)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		_pries(life, one, (life as Duty).skips * life.band.fit().size())

	func _here(life: Living, job: Dictionary) -> Array:
		return life.band.fit().filter(func(one: Folk) -> bool: return one.place == job.place)

	## Whose turn it is with the crowbar.
	func _worker(life: Living, job: Dictionary) -> Civilian:
		var here := _here(life, job)
		var first := maxi(0, here.find(life.band.leader()))
		return here[(first + int(job.get("busy", 0.0) / TURN)) % here.size()] if here else null

	func _takes_part(life: Living, one: Civilian, job: Dictionary, delta: float) -> void:
		var worker := _worker(life, job)
		if one != worker:
			guards(life, one, job.x, worker, delta)
			return
		if one.does != Soldier.Does.WORKS: # not into each other while they change places
			var in_way := _here(life, job).any(func(other: Folk) -> bool: return other != one and absf(other.x - job.x) < GUARDS_FROM * 0.6)
			if in_way:
				one.pose = ""
				if one.does != Soldier.Does.STANDS:
					one.start(Soldier.Does.STANDS)
				return
		if not step(life, one, job.x, delta):
			return
		one.facing = -1.0
		moves_on(life, one, job.get_or_add("hands", {}).get_or_add(one.id_of(), {}), MOVES, delta)
		_pries(life, one, delta / life.game.clock.seconds_per_hour * _here(life, job).size())

	func _pries(life: Living, one: Civilian, hours: float) -> bool:
		if not life.game.is_locked(PoliceRadio.LIES_IN):
			return true
		if not DeedsOfRadio._radio(life).pry(hours):
			return false
		life.band.break_in(PoliceRadio.LIES_IN)
		life.game.sounds.play_from(one.place, "door_breaks", life.game, one.x, 0.9)
		return true


## Through its drawers and shelves until they have it. If somebody else took it they find out here.
class FetchPart:
	extends Deed
	const LOOKS := 5.0

	func _init() -> void:
		words = "looks for the part for the radio"
		lasts = 240.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.game.building.barricade_shut or life.game.is_locked(PoliceRadio.LIES_IN) or not DeedsOfRadio._may_go(life, one):
			return {}
		var place := Building.place(PoliceRadio.LIES_IN)
		return {place = place, x = life.game.building.width(place) * 0.45, worth = DeedsOfRadio._worth(one, place)}

	func _all_in(life: Living, place: String) -> Array:
		return life.game.place_called(place).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("left"):
			job.left = _all_in(life, one.place)
			job.left.sort_custom(func(a: Stash, b: Stash) -> bool: return absf(a.position.x - one.x) < absf(b.position.x - one.x))
		if job.left.is_empty():
			DeedsOfRadio._radio(life).is_gone = true
			one.say(RadioTalk.NOT_HERE.pick_random(), "", 0.0)
			return true
		var heap: Stash = job.left[0]
		if not step(life, one, heap.position.x, delta):
			return false
		if busy(life, one, job, delta, "low" if heap.on_floor else "search", "soft", 1.5, 0.3) < LOOKS:
			return false
		job.busy = 0.0
		job.left.pop_front()
		return _takes(life, one, heap)

	func _takes(life: Living, one: Civilian, heap: Stash) -> bool:
		heap._fill()
		var at := heap.items.find_custom(func(item: Item) -> bool: return item != null and item.id == PoliceRadio.PART)
		if at < 0:
			return false
		heap.items[at] = null
		heap.changed()
		one.gets(PoliceRadio.PART)
		DeedsOfRadio._radio(life).was_found(one)
		one.say(RadioTalk.FOUND.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		for heap: Stash in _all_in(life, job.place):
			if _takes(life, one, heap):
				return
		DeedsOfRadio._radio(life).is_gone = true


## Home with it, before anything but danger and thirst, and into the radio.
class FitPart:
	extends Deed
	const TAKES := 12.0

	func _init() -> void:
		words = "brings the part for the radio home"
		speed = Person.HURRIES
		lasts = 900.0

	## Whoever of them has it on them, or the drawer that it lies in.
	func _source(life: Living) -> Object:
		for one: Civilian in life.own():
			if PoliceRadio.PART in one.pack:
				return one
		for drawer: Stash in life.drawers():
			if drawer.items.any(func(item: Item) -> bool: return item != null and item.id == PoliceRadio.PART):
				return drawer
		return null

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var radio := DeedsOfRadio._radio(life)
		if not life is Duty or not radio.needs_part() or _source(life) == null:
			return {}
		var at := radio.desk()
		return at.merged({worth = 1.8}) if at else {}

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		return job.get("busy", 0.0) / TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = 1.0
		if busy(life, one, job, delta, "fits", "pin_sets", 4.0, 0.15) < TAKES:
			return false
		at_once(life, one, job)
		one.say(RadioTalk.FITS.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		var from := _source(life)
		if from is Civilian:
			from.loses(PoliceRadio.PART)
		elif from is Stash:
			from.items[from.items.find_custom(func(item: Item) -> bool: return item != null and item.id == PoliceRadio.PART)] = null
			from.changed()
		if from:
			DeedsOfRadio._radio(life).fit(from.called if from is Civilian else "")


## Hours of solder and patience at the desk, one of them at a time.
class Repair:
	extends Deed
	const STINT := 300.0
	const ASIDE := 74.0

	func _init() -> void:
		words = "repairs the radio"
		goes_out = false
		lasts = STINT + 60.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var radio := DeedsOfRadio._radio(life)
		if not life is Duty or radio.stage != PoliceRadio.Stage.FITTED or radio.is_mine or life.game.alife.bands.any(func(band: Band) -> bool: return band.living is Duty and band.living != life and band.is_alive() and band.living.job.get("deed", "") == "repair_radio"):
			return {}
		var at := radio.desk()
		return at.merged({worth = 1.25}) if at else {}

	func done(life: Living, _one: Civilian, _job: Dictionary) -> float:
		return DeedsOfRadio._radio(life).worked / PoliceRadio.TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var radio := DeedsOfRadio._radio(life)
		if radio.is_mine or radio.is_lent: # they make room and watch
			one.pose = ""
			if step(life, one, job.x - ASIDE, delta):
				one.facing = 1.0
				if one.does != Soldier.Does.STANDS:
					one.start(Soldier.Does.STANDS)
			return false
		if randf() < delta / 60.0:
			one.say(RadioTalk.SOLDERS.pick_random(), "solders", 0.2)
		one.facing = 1.0
		var so_far := busy(life, one, job, delta, "solders", "pin_sets", 6.0, 0.12)
		if radio.work(delta / life.game.clock.seconds_per_hour):
			one.say(RadioTalk.DONE.pick_random(), "", 0.0)
			return true
		return so_far > STINT

	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		guards(life, one, job.x, life.band.leader(), delta)
		return true

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		if not DeedsOfRadio._radio(life).is_mine:
			DeedsOfRadio._radio(life).work((life as Duty).skips)


## Into the microphone, until somebody answers.
class CallThem:
	extends Deed
	const TAKES := 3.0

	func _init() -> void:
		words = "calls over the radio"
		goes_out = false
		speed = Person.HURRIES

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var radio := DeedsOfRadio._radio(life)
		if not life is Duty or not radio.may_call():
			return {}
		var at := radio.desk()
		return at.merged({worth = 2.4}) if at else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = 1.0
		if busy(life, one, job, delta, "calls", "radio_click", 2.0, 0.2) < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		if DeedsOfRadio._radio(life).may_call():
			DeedsOfRadio._radio(life).call_them(one as Officer)


## The soldiers are on the stairs. So now they are where they said they would be. Until then they go on with their rounds.
class HoldPost:
	extends Deed

	func _init() -> void:
		words = "waits for the soldiers"
		goes_out = false
		lasts = 90.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var radio := DeedsOfRadio._radio(life)
		if not life is Duty or (life as Duty).is_cut_off() or life.home_path() == "" or life.game.alife.ascent.has_joined or not radio.has_contact or radio.tries > PoliceRadio.TRIES or not radio.are_near():
			return {}
		return {place = life.home_path(), x = life.game.building.width(life.home_path()) * (0.3 if life.way == "guards" else 0.5), worth = 1.05}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if Deeds.of("report").plan(life, one): # they are at the door
			return true
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > 45.0
