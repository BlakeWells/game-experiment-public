class_name DeedsOfEscape
extends RefCounted
## What residents do to get out of here, see Escape for why and Escape.PLANS for who. The way to a safe place is long, so they go
## in stages: look at the next floors, find a flat there, fetch their things (DeedsOfHome.Move), rest, and on.

const NERVE := 0.25


## Nobody has told them anything, and they do not want to die here: a look at floors where they have never been. What
## hangs on the walls there may tell them more.
class LookForWay:
	extends DeedsOfPeople.LookAround
	const AGAIN := Vector2(3.0, 9.0)
	const FAR := [2, 3, 1, 4]

	func _init() -> void:
		super()
		words = "looks for a way out"
		lasts = 400.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("look_for_way", lerpf(AGAIN.x, AGAIN.y, life.caution())) or life.is_afraid() or one.mind.nerve() < NERVE or one.mind.sure_of(Mind.IT) > 0.2:
			return {}
		var here: int = life.escape.floor_now()
		for side: int in [life.escape.side(), -life.escape.side()]:
			for far: int in FAR:
				var at := EscapeWay.landing(here + side * far)
				if at and life.band._can_reach(at[0], at[1]):
					life.escape.seen[here + side * far] = life.now()
					return {place = at[0], x = at[1], worth = 0.72, left = HALLS, looks = randf_range(LOOKS.x, LOOKS.y)}
		life.did("look_for_way")
		return {}

	## Round that floor.
	func _next(life: Living, one: Civilian) -> String:
		var halls: Array = Building.HALLS.get(life.game.building.floor_of(one.place), []).map(func(hall: String) -> String: return Building.place(hall)).filter(func(hall: String) -> bool: return hall != one.place)
		while halls:
			var hall := one.mind.stalest(halls)
			if life.band._can_reach(hall, life.band._middle(hall)):
				return hall
			halls.erase(hall)
		return ""

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		one.pose = ""
		life.did("look_for_way")

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("look_for_way")
		for hall: String in Building.HALLS[life.game.building.floor_of(job.place)]:
			if life.band._can_reach(Building.place(hall), life.band._middle(Building.place(hall))):
				life.escape.reads_unseen(one, Building.place(hall))


## Before they move they go and see the next floor, and which flat there is free.
class ScoutAhead:
	extends Deed
	const LOOKS := 9.0
	const AGAIN := 2.0
	const FAR := [2, 1, 3]

	func _init() -> void:
		words = "scouts the way"
		lasts = 400.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var way := life.escape
		if life.next_home != "" or way.no_stop or not way.is_ready() or not way.has_rested() or not life.is_due("scout_ahead", AGAIN) or one.mind.nerve() < NERVE:
			return {}
		var here := way.floor_now()
		var left := absi(way.target_floor() - here)
		if left <= GetThere.FROM:
			return {}
		for far: int in FAR:
			var number := here + way.side() * far
			if far > left or way.seen.get(number, -INF) > life.now() - 12.0:
				continue
			var at := EscapeWay.landing(number)
			if at and one.mind.fears(at[0]) < DeedsOfHome.Scout.TOO_SCARED and life.band._can_reach(at[0], at[1]):
				return {place = at[0], x = at[1], worth = 0.98, number = number}
		if not way.seen.is_empty() and here + way.side() in way.seen: # there is nothing to stay in, so all the way at once
			way.no_stop = true
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		var before: float = job.get("busy", 0.0)
		job.busy = before + delta
		if int(before / 3.0) != int(job.busy / 3.0):
			one.facing = -one.facing
		if job.busy < LOOKS:
			return false
		at_once(life, one, job)
		one.say((EscapeTalk.SCOUTS if life.next_home else EscapeTalk.NO_PLACE).pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("scout_ahead")
		life.escape.seen[job.number] = life.now()
		life.escape.reads_unseen(one, job.place)
		var rooms: Array = Building.ROOMS.keys().filter(func(room: String) -> bool: return life.game.building.floor_of(Building.place(room)) == job.number and DeedsOfHome.Scout.is_free(life, one, room))
		rooms.shuffle()
		for room: String in rooms:
			if life.band._can_reach(Building.place(room), life.game.building.width(Building.place(room)) * 0.5):
				life.next_home = room
				return

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("scout_ahead")


## Something stands in the way and will not go away by itself. An hour of hard and loud work at a time, and whoever else wants to get through goes on
## with it.
class OpenWay:
	extends Deed
	const AGAIN := 1.6
	## For those who know where they are going.
	const KEEPS_AT_IT := 0.4
	const STINT := 190.0
	const UNSEEN := 1.0
	const APART := 54.0
	## With food put by, and without: then whatever else they can still find comes first. The third is for the last bit of the way.
	const WORTH := [0.8, 0.45, 1.15]

	func _init() -> void:
		by_light = true
		words = "opens a way"
		dares = true
		tires = true
		lasts = STINT + 200.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("open_way", KEEPS_AT_IT if life.escape.travels() else AGAIN) or life.is_afraid() or one.mind.nerve() < NERVE or life._is_starving(one) or one.needs.levels.health < Escape.FIT:
			return {}
		var to := _target(life)
		if to.is_empty() or life.band._can_reach(to[0], to[1], true):
			return {}
		var block := EscapeWay.first_block(life.game, one.place, one.x, to[0], to[1])
		if block.is_empty() or not block.has("what") or one.mind.fears(block.place) > 0.5 or not life.band._can_reach(block.place, block.x, true):
			return {}
		return {place = block.place, x = block.x, worth = (WORTH[2] if life.escape.is_near() else WORTH[0 if life.meals() > 0 and life.escape.is_ready() else 1]), block = block}

	## The next floor on their way, or the end of it.
	func _target(life: Living) -> Array:
		var way := life.escape
		var here := life.game.building.floor_of(life.band.place())
		if way.plan == "down" and here - way.target_floor() <= 1:
			var room := way.police_room()
			return [Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2]] if room and here != way.target_floor() else []
		if way.plan == "up" and here >= way.target_floor():
			return [Squad.ROOF, GetThere.OUTSIDE] if Building.WIDTHS.has("roof_access") else []
		for far in range(1, 4): # what no floor lies behind is no way
			var at := EscapeWay.landing(here + way.side() * far)
			if at:
				return at
		return []

	func done(life: Living, _one: Civilian, job: Dictionary) -> float:
		return EscapeWay.done(life.game, job.block)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if EscapeWay.is_open(life.game, job.block):
			return true
		one.facing = signf(job.block.at - one.x) if job.block.at != one.x else one.facing
		var how: Array = EscapeWay.POSES.get(job.block.what, EscapeWay.POSES[""])
		var worked := busy(life, one, job, delta, how[0], how[1], how[2], how[3])
		if fmod(worked, 60.0) < delta:
			one.say(EscapeTalk.WORKS.pick_random(), "", 0.0)
		var tools := Toolbox.beside(one) if job.block.what in EscapeWay.YIELDS else null
		var hours := delta / life.game.clock.seconds_per_hour
		if tools and worked >= Toolbox.FORCES_FOR and Toolbox.spend(tools):
			hours = 24.0
		if EscapeWay.work_on(life.game, job.block, hours):
			one.say(EscapeTalk.OPENED.pick_random(), "", 0.0)
			life.game.event_log.note("escape", "%s has opened %s" % [one.called, EscapeWay.words_of(job.block)], one.place)
			life.done_at.erase("open_way")
			job.opened = true
			return true
		return worked > STINT

	## Whoever goes along lends a hand: at furniture they pull on a strap behind the first one. Everywhere else there is only room for
	## one, and they stand further back and watch, so that he can go on without a break.
	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var away := signf(job.x - job.block.at) if job.x != job.block.at else 1.0
		var pose: String = EscapeWay.POSES.get(job.block.what, EscapeWay.POSES[""])[0]
		var pulls := pose == "hauls"
		one.strap = (APART if pulls else GUARDS_FROM) * rank(life, one)
		if not pulls:
			one.pose = ""
		if not step(life, one, job.x + away * one.strap, delta):
			return true
		one.facing = -away if pulls else away
		var does := Soldier.Does.WORKS if pulls else (Soldier.Does.GUARDS if one is Officer else Soldier.Does.STANDS)
		if one.does != does or one.pose != (pose if pulls else ""):
			one.start(does)
			one.pose = pose if pulls else ""
		EscapeWay.work_on(life.game, job.block, delta / life.game.clock.seconds_per_hour)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("open_way")
		var tools := Toolbox.beside(one) if job.block.what in EscapeWay.YIELDS else null
		EscapeWay.work_on(life.game, job.block, 24.0 if tools and Toolbox.spend(tools) else UNSEEN * life.band.fit().size())

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if not job.has("opened"):
			life.did("open_way")
		for other: Civilian in life.own():
			if other.does == Soldier.Does.WORKS:
				other.pose = ""
				other.start(Soldier.Does.STANDS)


## The last stretch: to the door of the police, or up to the roof.
class GetThere:
	extends Deed
	## From so many floors away they go there in one.
	const FROM := 2
	const WAITS := 40.0
	## Hours until they go up again while a helicopter stands there or is on its way.
	const SOON := 0.3
	const DOOR := ["roof_access", 760.0]
	const OUTSIDE := 1420.0

	func _init() -> void:
		words = "goes where help is"
		dares = true
		speed = Person.HURRIES
		lasts = 700.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var way := life.escape
		if not life.is_due("get_there", Escape.TRIES_AGAIN if not (way.plan == "up" and life.game.flight.is_called()) else SOON) or life.is_afraid() or life._is_starving(one) or not way.has_rested() and way.plan == "down":
			return {}
		if absi(way.floor_now() - way.target_floor()) > FROM and not (way.no_stop and way.is_ready()):
			return {}
		if way.plan == "down":
			var room := way.police_room()
			var at := life.game.building.width(Building.place(room)) * 0.5 if room else 0.0
			return {place = Building.place(room), x = at, worth = 1.25} if room and life.band._can_reach(Building.place(room), at, true) else {}
		if life.band._can_reach(Squad.ROOF, OUTSIDE, true):
			return {place = Squad.ROOF, x = OUTSIDE, worth = 1.25}
		if life.game.building.roof_open or one.mind.believes("card") and not Ascent.CARD in one.pack or not life.band._can_reach(Building.place(DOOR[0]), DOOR[1], true):
			return {}
		return {place = Building.place(DOOR[0]), x = DOOR[1], worth = 1.2}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		if not job.has("called"):
			job.called = true
			one.start(Soldier.Does.STANDS)
			one.say((EscapeTalk.ARRIVES if life.escape.plan == "down" else (EscapeTalk.ON_ROOF if job.place == Squad.ROOF else ["Is this it? Is this the door?"])).pick_random(), "", 0.0)
		if job.busy < 3.0:
			return false
		if at_once_there(life, one, job):
			job.over = true
			return true
		if fmod(job.busy, 8.0) < delta:
			one.facing = -one.facing
		if job.busy < WAITS or job.place == Squad.ROOF and life.game.flight.is_called() and not life.is_afraid(): # it is on its way
			return false
		job.over = true
		if life.escape.plan == "down":
			_nobody(life, one)
		return true

	## True when there is nothing more to wait for.
	func at_once_there(life: Living, one: Civilian, job: Dictionary) -> bool:
		if life.escape.plan == "down":
			if job.has("asked"): # once is enough
				return false
			job.asked = true
			return _comes_in(life, one)
		if job.place == Squad.ROOF:
			return life.game.squad.men.any(func(man: Soldier) -> bool: return one.mind.senses.has(man.id_of()))
		if Ascent.CARD in one.pack:
			(Deeds.of("open_roof") as DeedsOfAscent.OpenRoof).at_once(life, one, job)
			life.done_at.erase("get_there")
			job.opened = true
			return true
		one.mind.hears_of("card", 1.0, "found")
		one.say(EscapeTalk.NEEDS_CARD.pick_random(), "", 0.0)
		return true

	## Whoever is wanted there may sit down and wait even while all officers are out.
	func _comes_in(life: Living, one: Civilian) -> bool:
		if not life.game.alife.custody.receives(one):
			return false
		life.game.event_log.note("escape", "%s got to the police" % one.called, one.place)
		return true

	func _nobody(life: Living, one: Civilian) -> void:
		one.say(EscapeTalk.NOBODY_HERE.pick_random(), "", 0.0)
		_forgets(life, one)

	## There is nothing for them here, so another way has to do.
	func _forgets(life: Living, one: Civilian) -> void:
		if one.mind.ways.has("police"):
			one.mind.ways.police.sure = 0.1
			one.mind.ways.police.at = life.now()

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("get_there")
		if not at_once_there(life, one, job) and life.escape.plan == "down":
			_nobody(life, one)

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("over") and not job.has("opened"): # whoever was interrupted comes back to it
			life.did("get_there")


## By daylight, while no soldiers are here. Nobody lands for anything but a flare on the roof, so they keep one that they have until
## they get up there. Without one they look into the red locker. Then they wait.
class LightFlare:
	extends DeedsOfAscent.SendSignal

	func _init() -> void:
		super()
		words = "signals from the roof"
		lasts = 400.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var hour := life.game.clock.hour
		if not life.game.flight.would_come() or life.game.squad.task != Squad.Task.AWAY or hour < Evacuation.HOURS.x or hour >= Evacuation.HOURS.y:
			return {}
		if not life.is_due("signal", 8.0) or not "flare" in one.pack and life.escape.plan != "up" or not life.band._can_reach(Squad.ROOF, AT):
			return {}
		return {place = Squad.ROOF, x = AT, worth = 1.5}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not super(life, one, job, delta):
			return false
		if job.has("left") and job.left.is_empty() and not job.has("lit"):
			one.mind.ways.erase("flares_on_roof")
			one.say(EscapeTalk.NONE_LEFT.pick_random(), "", 0.0)
		return true

	## Unseen they find it as well.
	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("signal")
		if not "flare" in one.pack:
			var locker := life.game.place_called(Squad.ROOF).get_node_or_null("FlareLocker") as Stash
			if locker == null or not locker.takes("flare"):
				one.mind.ways.erase("flares_on_roof")
				return
			one.gets("flare")
		life.done_at.erase("get_there") # to be there when they come
		life.done_at.erase("ask_soldiers")
		one.loses("flare")
		job.lit = true
		life.game.burn_flare(job.place, job.x + 20.0, one.id_of())
		life.game.event_log.note("escape", "%s has lit a flare on the roof" % one.called, job.place)
		one.say(EscapeTalk.LIGHTS.pick_random(), "", 0.0)


## They have read that a flare brings the helicopter, and there is hardly one left in the building. So they go through one flat after
## the other, farther away than for food, and read what lies about there.
class SeekFlare:
	extends DeedsOfFood.Search
	const AGAIN := 2.5
	const FAR := 2

	func _init() -> void:
		super()
		words = "looks for a flare"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("seek_flare", AGAIN) or life.is_afraid() or one.mind.nerve() < NERVE or "flare" in one.pack:
			return {}
		var hides := _knows_where(one)
		if hides:
			var job := {place = Building.place(hides), x = life.game.building.width(Building.place(hides)) / 2.0, worth = 1.1}
			return job if one.mind.fears(job.place) < 0.6 and life.can_go(one, job, self) else {}
		var places: Array = life.band._flats_around(FAR)
		places.shuffle()
		for path: String in places.slice(0, 16):
			if one.mind.fears(path) < 0.3 and life.can_go(one, {place = path, x = life.game.building.width(path) / 2.0}, self):
				return {place = path, x = life.game.building.width(path) / 2.0, worth = 0.7}
		return {}

	## The room that they have read or heard of.
	func _knows_where(one: Civilian) -> String:
		var room: String = one.mind.ways.flare_left.get("room", "") if one.mind.believes("flare_left") else ""
		return room if Building.ROOMS.has(room) else ""

	func _has_enough(_life: Living, one: Civilian) -> bool:
		return "flare" in one.pack

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not super(life, one, job, delta):
			return false
		_reads_up(life, one, one.place)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		_reads_up(life, one, job.place)

	func _reads_up(life: Living, one: Civilian, place: String) -> void:
		var clue := FlareClue.on_computer(life.game, place)
		if "flare" in one.pack:
			one.say(EscapeTalk.FOUND.pick_random(), "", 0.0)
			_forgets(life, one)
		elif Building.home_of(Building.short(place)) == _knows_where(one):
			one.say(EscapeTalk.GONE.pick_random(), "", 0.0)
			_forgets(life, one)
		elif clue and one.mind.hears_of("flare_left", 0.9, "read", "", clue):
			one.say(EscapeTalk.READS.flare_left.pick_random(), "", 0.0)
		elif Escape.says_where_flares_are(life.game, place) and one.mind.hears_of("flares_on_roof", 0.9, "read"):
			one.mind.hears_of("evacuation", 0.6, "read")
			one.say(EscapeTalk.RED_LOCKER.pick_random(), "", 0.0)
		elif not "flare" in one.pack:
			life.escape.in_vain += 1
			life.escape.since = -INF # time to think again
			one.say(EscapeTalk.NO_FLARE.pick_random(), "", 0.5)

	## Where they know that it lies they look into every drawer, however much food they find.
	func _counts(life: Living, one: Civilian, id: String) -> int:
		return 0 if Building.home_of(Building.short(one.place)) == _knows_where(one) else super(life, one, id)

	## Nothing is hidden there any more, for all who live with them.
	func _forgets(life: Living, one: Civilian) -> void:
		for other: Civilian in life.own() + [one]:
			other.mind.ways.erase("flare_left")
		life.escape.since = -INF

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("seek_flare")
