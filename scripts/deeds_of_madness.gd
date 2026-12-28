class_name DeedsOfMadness
extends RefCounted
## What people do who have lost their mind, one Deed for each of Madness.KINDS. None of them minds the Mimic, and most of them are
## loud, so it finds them.

const SEES := 420.0


## Whom they go for right now, or null: only somebody they have before their eyes.
static func attacks(life: Living, one: Civilian) -> Object:
	if not one.mind.madness in ["stabs", "accuses", "hoards"] or not one.is_fit():
		return null
	var best: Object = null
	var least := SEES
	for id: String in one.mind.senses.knows:
		if id == Mind.IT or not one.mind.senses.has(id):
			continue
		if one.mind.madness == "accuses" and (id != one.mind.mad.get("whom", "") or life.now() - one.mind.mad.get("since", 0.0) < Accuses.TALKS_FOR):
			continue
		if one.mind.madness == "hoards" and (one.place != DeedsOfMadness._den(life, one) or not one.has_blade()):
			continue
		var other: Object = life.game.alife.who_is(id)
		if other == null or life.game.alife.place_of(other) != one.place or other is Folk and (other.dying or not other.is_out()) or other is Soldier and other.does in [Soldier.Does.DOWN, Soldier.Does.DEAD]:
			continue
		var gap := absf(Alife.x_of(other) - one.x)
		if gap < least and life.game.alife.clear_to(one, other) > 0.0:
			least = gap
			best = other
	return best


## A body they have found and know the place of: {id, place, x}, or {}.
static func body_for(one: Civilian) -> Dictionary:
	for body in one._game.carrion.all():
		var known: Array = one.mind.bodies.get("body " + body.id, [])
		if known and known[0] == body.place:
			return {id = body.id, place = body.place, x = body.x}
	return {}


static func _den(life: Living, one: Civilian) -> String:
	return life.home_path() if life.home_path() else one.mind.mad.get("den", one.place)


## The nearest wall that one can stand at, at home or else in a room that they know: [place, where to stand, which way it is, where
## it begins], or [].
static func wall_for(life: Living, one: Civilian) -> Array:
	var rooms := [life.home_path()] if life.home_path() else [one.place] + one.mind.been.keys()
	for place: String in rooms:
		if place != one.place and not life.game.is_loaded(place):
			continue
		var walls := WallArms.walls(life.game, place)
		if one.place == place:
			walls.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[0] - one.x) < absf(b[0] - one.x))
		if walls:
			return [place] + walls[0]
	return []


## A spot in front of them where they stay from then on.
static func _somewhere(life: Living, one: Civilian, place: String) -> float:
	return clampf(one.x if one.place == place else life.game.building.width(place) / 2.0, 60.0, life.game.building.width(place) - 60.0)


static func _raves(one: Civilian, job: Dictionary, delta: float, every: Vector2, loud := 0.0) -> bool:
	job.speaks = job.get("speaks", randf_range(1.0, 3.0)) - delta
	if job.speaks > 0.0:
		return false
	job.speaks = randf_range(every.x, every.y)
	var line: String = MadnessTalk.lines(one).pick_random()
	if loud > 0.0:
		one._game.speech.say(line, one, loud)
	else:
		one.say(line, "", 0.0)
	return true


## Out into the hall, and a few screams, and then it is quiet for a while. All of the building hears it, and so does the Mimic.
class Screams:
	extends Deed
	const IN_A_ROW := 4
	const LOUD := 1.2

	func _init() -> void:
		words = "screams"
		goes_anywhere = true
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var hall: String = life.game.building.section_of(one.place) if not life.game.building.is_hall(one.place) else one.place
		if hall == "":
			hall = one.place
		return {place = hall, x = clampf(randf_range(0.2, 0.8) * life.game.building.width(hall), 60.0, life.game.building.width(hall) - 60.0), worth = 2.0}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		if job.get("n", 0) < IN_A_ROW and DeedsOfMadness._raves(one, job, delta, Vector2(3.0, 7.0), Speech.SHOUT):
			job.n = job.get("n", 0) + 1
			life.be_loud(one, LOUD, "yell")
		return job.busy > 75.0

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.be_loud(one, LOUD)


## From hall to hall with the knife, for anybody they meet. See attacks.
class Stabs:
	extends Deed

	func _init() -> void:
		words = "looks for somebody to stab"
		goes_anywhere = true
		speed = Person.HURRIES
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		for news: Dictionary in one.mind.news(): # where they believe somebody to be
			if news.who != Mind.IT and news.sure > 0.3 and life.now() - one.mind.been.get(news.place, -INF) > 0.5 and life.can_go(one, {place = news.place, x = news.x}, self):
				return {place = news.place, x = news.x, worth = 2.0}
		var to: String = one.mind.stalest(life.band._halls_around(1))
		return {place = to, x = life.game.building.width(to) / 2.0, worth = 2.0} if to else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		one.mind.been[one.place] = life.now()
		job.busy = job.get("busy", 0.0) + delta
		DeedsOfMadness._raves(one, job, delta, Vector2(6.0, 14.0))
		return job.busy > 5.0


## At a wall at home, with the forehead or with both fists, again and again. In between they lean there and mumble, or hold their
## head. It is heard next door. After a while there is blood on the wall and on them, but it never does them much harm.
class Bangs:
	extends Deed
	const LOUD := 0.35
	const HURTS := 0.001
	## All of it together, and not at all for whoever is worse off than this.
	const MOST_HURT := 0.06
	const NO_FURTHER := 0.4
	## How often in a row, and for how many seconds they rest after it. Longer after somebody has talked to them.
	const IN_A_ROW := {"bangs_head": Vector2i(4, 8), "bangs_fists": Vector2i(2, 5)}
	const RESTS := Vector2(4.0, 10.0)
	const LISTENED := Vector2(14.0, 24.0)
	const MUMBLES := 0.7
	## The blood gets more after so many blows with the head. With the fists it takes so many times longer, and it is only on the wall.
	const BLOODY := [10, 35, 90]
	const FISTS_TAKE := 3.0
	## Blows in the part of an hour that nobody saw.
	const UNSEEN := 40
	## What they turn round for when they hear it in the same room, and for so many hours.
	const TURNS_FOR := [Mind.IT, Alife.SHOTS]
	const TURNS := 0.03

	func _init() -> void:
		words = "bangs against the wall"
		goes_anywhere = true
		lasts = 200.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var wall := DeedsOfMadness.wall_for(life, one)
		return {place = wall[0], x = wall[1], way = wall[2], wall = wall[3], worth = 2.0} if wall else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		for what: String in TURNS_FOR:
			var heard: Dictionary = one.mind.senses.knows.get(what, {})
			if heard and heard.place == one.place and life.now() - heard.at < TURNS:
				one.start(Soldier.Does.STANDS)
				one.pose = ""
				one.facing = signf(heard.x - one.x) if heard.x != one.x else -float(job.way)
				return false
		one.facing = job.way
		one.x = move_toward(one.x, job.x, 40.0 * delta) # right in front of it
		job.busy = job.get("busy", 0.0) + delta
		if job.has("motion") and one.does != Soldier.Does.WORKS: # somebody talked to them
			_begin(one, job, "leans", randf_range(LISTENED.x, LISTENED.y))
		elif job.get("until", 0.0) <= job.get("at", 0.0):
			if job.get("motion", "") in IN_A_ROW:
				_begin(one, job, "leans" if randf() < 0.65 else "clutches", randf_range(RESTS.x, RESTS.y))
				if randf() < MUMBLES:
					one.say(MadnessTalk.lines(one).pick_random(), "", 0.0)
			else:
				var how := style(one)
				_begin(one, job, how, WallArms.lasts_for(how) * randi_range(IN_A_ROW[how].x, IN_A_ROW[how].y))
		var before := WallArms.heard(job.motion, job.at)
		job.at += delta
		one.beats_for = job.at
		if job.motion in IN_A_ROW and WallArms.heard(job.motion, minf(job.at, job.until - 0.001)) > before:
			life.be_loud(one, LOUD, "thud")
			_hits(life, one, job)
		return job.busy > 180.0

	## With the fists rather if they are hot-tempered.
	static func style(one: Civilian) -> String:
		if not one.mind.mad.has("style"):
			one.mind.mad.style = "bangs_fists" if randf() < lerpf(0.15, 0.75, one.data.temper) else "bangs_head"
		return one.mind.mad.style

	func _begin(one: Civilian, job: Dictionary, motion: String, seconds: float) -> void:
		one.start(Soldier.Does.WORKS)
		one.pose = motion
		job.motion = motion
		job.at = 0.0
		job.until = seconds

	func _hits(life: Living, one: Civilian, job: Dictionary, many := 1) -> void:
		var mad := one.mind.mad
		var how := style(one)
		mad.hits = mad.get("hits", 0) + many
		var hurts := minf(HURTS * many, minf(MOST_HURT - mad.get("hurt", 0.0), one.needs.levels.health - NO_FURTHER))
		if hurts > 0.0:
			mad.hurt = mad.get("hurt", 0.0) + hurts
			one.needs.levels.health -= hurts
			one.needs.bloodless += hurts
		var much := BLOODY.filter(func(from: int) -> bool: return mad.hits >= from * (1.0 if how == "bangs_head" else FISTS_TAKE)).size()
		if how == "bangs_head":
			one.brow = maxf(one.brow, much)
		if much:
			life.game.bullets.scars.beaten(job.place, job.wall, job.way, WallArms.HIGH[how], much)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.be_loud(one, LOUD)
		_hits(life, one, job, UNSEEN)


## Notes on every wall at home, and in the hall in front of it. Some of what they say is true.
class Writes:
	extends Deed
	const TAKES := 9.0
	const MOST := 24

	func _init() -> void:
		words = "writes notes"
		goes_anywhere = true
		lasts = 80.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var place := DeedsOfMadness._den(life, one)
		if one.mind.mad.n % 4 == 3 and life.game.building.section_of(place):
			place = life.game.building.section_of(place)
		var level := life.game.place_called(place)
		return {place = place, x = randf_range(level.walk_from + 40.0, level.walk_to - 40.0), worth = 2.0}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		DeedsOfMadness._raves(one, job, delta, Vector2(8.0, 20.0))
		if busy(life, one, job, delta, "search") < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		one.mind.mad.n += 1
		if one.mind.mad.n <= MOST:
			life.game.left_notes.leave(one.id_of(), job.place, job.x, "Scrawled note", MadnessTalk.note(one))


## It saves them, so they leave it food where they believe it to be, and open doors for it in the night. The survivor's own door is
## left alone.
class Worships:
	extends Deed
	const TAKES := 30.0
	const DOORS := 3

	func _init() -> void:
		words = "worships the Mimic"
		goes_anywhere = true
		lasts = 200.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.game.clock.night() > 0.5 and one.mind.mad.n < DOORS:
			var room := _door(life, one)
			if room:
				var at: Array = Building.ROOMS[room]
				return {place = Building.place(at[1]), x = at[2], worth = 2.0, room = room}
		if one.a_meal() and life.now() - one.mind.mad.get("gave", -INF) > 10.0:
			var it := one.mind.senses.last_known(Mind.IT)
			var to: String = it.place if it and not life.game.building.is_outside(it.place) and not Building.short(it.place).begins_with("duct") else life.game.building.section_of(DeedsOfMadness._den(life, one))
			if to and life.can_go(one, {place = to, x = life.game.building.width(to) / 2.0}, self):
				return {place = to, x = it.x if it and to == it.place else life.game.building.width(to) * randf_range(0.3, 0.7), worth = 2.0, gives = true}
		var home := DeedsOfMadness._den(life, one)
		return {place = home, x = DeedsOfMadness._somewhere(life, one, home), worth = 2.0}

	## The next one near their own that is locked and no metal, their own first.
	func _door(life: Living, one: Civilian) -> String:
		var number: int = life.game.building.floor_of(one.place)
		var rooms: Array = Building.ROOMS.keys().filter(func(room: String) -> bool:
			return room != Flats.HOME and Building.is_apartment(room) and Flats.exists(Building.place(room)) and not Building.is_metal(room) and life.game.building.floor_of(Building.place(room)) == number and life.game.building.doors.get(Building.place(room), 0) > 0 and _lock(life, room) != null and _lock(life, room).locked)
		if rooms.is_empty():
			return ""
		return life.band.home if life.band.home in rooms else rooms.pick_random()

	func _lock(life: Living, room: String) -> LockedDoor:
		return life.game.place_called(Building.place(Building.ROOMS[room][1])).get_node_or_null("To" + Building.ROOMS[room][0]) as LockedDoor

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		DeedsOfMadness._raves(one, job, delta, Vector2(10.0, 25.0), Speech.LOW)
		if job.has("room"):
			if busy(life, one, job, delta, "search", "pin_slips", 6.0, 0.1) < TAKES:
				return false
			at_once(life, one, job)
			return true
		one.start(Soldier.Does.STANDS)
		one.kneels = true
		job.busy = job.get("busy", 0.0) + delta
		if job.get("gives", false) and job.busy > 3.0:
			at_once(life, one, job)
			job.gives = false
		return job.busy > 60.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		one.kneels = false

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.has("room"):
			var door := _lock(life, job.room)
			if door:
				door.locked = false
				life.game.sounds.play_from(job.place, "pin_sets", life.game, job.x, 0.5)
			one.mind.mad.n += 1
		elif job.get("gives", false):
			var meal := one.a_meal()
			if meal and one.loses(meal):
				Stash.drop(life.game.place_called(job.place), Item.new(meal), job.x)
			one.mind.mad.gave = life.now()


## First they tell everybody who is near. Then they go and look for whom they mean, to kill them.
class Accuses:
	extends Deed
	const TALKS_FOR := 1.5

	func _init() -> void:
		words = "accuses a neighbor"
		goes_anywhere = true
		speed = Person.HURRIES
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var whom: String = one.mind.mad.get("whom", "")
		var after_them: bool = life.now() - one.mind.mad.get("since", 0.0) >= TALKS_FOR
		for news: Dictionary in one.mind.news():
			if (news.who == whom) == after_them and news.who != Mind.IT and news.sure > 0.1 and life.now() - one.mind.been.get(news.place, -INF) > 0.5 and life.can_go(one, {place = news.place, x = news.x}, self):
				return {place = news.place, x = news.x, worth = 2.0}
		var to: String = one.mind.stalest(life.band._halls_around(1))
		return {place = to, x = life.game.building.width(to) / 2.0, worth = 2.0} if to else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		one.mind.been[one.place] = life.now()
		job.busy = job.get("busy", 0.0) + delta
		if DeedsOfMadness._raves(one, job, delta, Vector2(6.0, 12.0), Speech.SHOUT):
			for other: Soldier in life.game.alife.overhears.who_hears(one.place, one.x, Voice.NOISE[Loudness.Kind.LOUD], one):
				if other is Folk and other.id_of() != one.mind.mad.get("whom", ""):
					other.mind.opinions.remember("called_it", one.mind.mad.get("whom", ""))
		return job.busy > 14.0


## Candles and spark plugs, wherever they have seen some. All of it goes into one room, and there they sit with the knife.
class Hoards:
	extends Deed
	const TAKES := 6.0
	const TRIPS := 5
	const APART := 130.0

	func _init() -> void:
		words = "hoards light"
		goes_anywhere = true
		lasts = 200.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var den := DeedsOfMadness._den(life, one)
		one.mind.mad.den = den
		if one.mind.mad.n < TRIPS:
			var trip := _trip(life, one, den)
			if trip:
				return trip
		var x := DeedsOfMadness._somewhere(life, one, den)
		if Candle.ID in one.pack and life.game.brightness.still(den, x) >= Brightness.DIM: # beside those that burn already
			x = clampf(x + APART * [-1.0, 1.0].pick_random(), 60.0, life.game.building.width(den) - 60.0)
		return {place = den, x = x, worth = 2.0}

	func _trip(life: Living, one: Civilian, den: String) -> Dictionary:
		var building := life.game.building
		var here := building.floor_of(den)
		for path: String in [one.place] + one.mind.been.keys():
			if path == den or path == Building.place(Flats.HOME) or not life.game.is_loaded(path) or absi(building.floor_of(path) - here) > 1:
				continue
			for lit: bool in [true, false]:
				for each: Array in Candle.all_in(life.game.place_called(path), lit):
					if life.can_go(one, {place = path, x = each[0].position.x}, self):
						return {place = path, x = each[0].position.x, worth = 2.0, takes = "candle"}
		for number: int in [here, here - 1, here + 1]:
			var at := Sweep.engine_at(number)
			if at and one.mind.been.has(Building.place(at[0])):
				var engine := building.generator_of(number)
				if engine and engine.has_plug and life.can_go(one, {place = Building.place(at[0]), x = at[1] - Deed.ARM}, self):
					return {place = Building.place(at[0]), x = at[1] - Deed.ARM, worth = 2.0, takes = "plug"}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		DeedsOfMadness._raves(one, job, delta, Vector2(12.0, 30.0))
		if job.has("takes"):
			if busy(life, one, job, delta, "low", "pin_sets", 3.0, 0.2) < TAKES * (4.0 if job.takes == "plug" else 0.5):
				return false
			at_once(life, one, job)
			return true
		if not job.get("lit", false):
			job.lit = true
			at_once(life, one, job)
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > (4.0 if Candle.ID in one.pack else 90.0)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var level := life.game.place_called(job.place)
		if job.has("takes"):
			one.mind.mad.n += 1
			if job.takes == "plug":
				var engine := life.game.building.generator_of(life.game.building.floor_of(job.place))
				if engine and engine.has_plug:
					if engine.running:
						engine.stop()
					var plug := engine.take_plug()
					if plug:
						one.gets(plug.id)
						life.game.sounds.play_from(job.place, "plug_out", life.game, job.x, 0.5)
				return
			for lit: bool in [true, false]:
				for each: Array in Candle.all_in(level, lit):
					if absf(each[0].position.x - job.x) < 40.0:
						each[0].items[each[1]] = null
						each[0].changed()
						one.gets(Candle.ID)
						Brightness.stir(true)
						return
			return
		if one.loses(Candle.ID):
			var item := Item.new(Candle.ID)
			Candle.light(item)
			Stash.drop(level, item, job.x + 20.0)


## Beside somebody dead whom they found, for as long as it lasts, whatever is in the air there. They only whisper.
class Whispers:
	extends Deed

	func _init() -> void:
		words = "whispers to a body"
		goes_anywhere = true
		lasts = 260.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var body := DeedsOfMadness.body_for(one)
		if body.is_empty(): # somebody took it away
			one.mind.mad.until = life.now()
			return {}
		return {place = body.place, x = clampf(body.x - 44.0 * (signf(body.x - one.x) if one.place == body.place and body.x != one.x else 1.0), 40.0, life.game.building.width(body.place) - 40.0), worth = 2.0, at = body.x}

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		one.kneels = true
		one.facing = signf(job.at - one.x) if job.at != one.x else one.facing
		DeedsOfMadness._raves(one, job, delta, Vector2(7.0, 18.0), Speech.LOW)
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > 240.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		one.kneels = false
