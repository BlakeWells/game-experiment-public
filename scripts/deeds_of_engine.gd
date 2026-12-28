class_name DeedsOfEngine
extends RefCounted
## What residents do about the generator of their floor. Nobody else brings the power back for them, so somebody has to care
## for it at all (`cares` in Folk.DATA) and dare to go there. First they go and look what is wrong with it. Then they look for
## a plug, or for what repairs one, and whoever finds none may take one out of the generator of another floor.

## The courage that it takes.
const NERVE := 0.3


static func is_up_to_it(life: Living, one: Civilian) -> bool:
	return life.home_path() != "" and one.data.get("cares", true) and one.mind.nerve() >= NERVE and not life.is_afraid() and not life._is_starving(one)


static func floor_of(life: Living) -> int:
	return life.game.building.floor_of(life.home_path())


## The generator of the floor where they live, once they know that nothing comes from there.
class Run:
	extends DeedsOfPolice.StartEngine
	const AGAIN := 5.0

	func _init() -> void:
		super()
		speed = Person.WALKS
		tires = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not DeedsOfEngine.is_up_to_it(life, one) or not life.is_due("engine", AGAIN) and not life.needs_plug:
			return {}
		var number := DeedsOfEngine.floor_of(life)
		var at := Sweep.engine_at(number)
		# whether it runs can be heard on the whole floor
		if at.is_empty() or life.game.building.is_engine_on(number) or life.game.building.has_power(life.home_path()) or life.is_due("dead floor", DeedsOfLight.Power.DEAD_FLOOR):
			return {}
		if life.engine in ["no plug", "wrecked"] and Plugs.source(one, life.engine == "wrecked") == "" or one.mind.fears(Building.place(at[0])) > 0.5:
			return {}
		return {place = Building.place(at[0]), x = at[1] - Deed.ARM, worth = 0.9}

	func _number(life: Living, _one: Civilian) -> int:
		return DeedsOfEngine.floor_of(life)

	func _learns(life: Living, _one: Civilian, what: String) -> void:
		life.did("engine")
		if life.engine != what and what in ["no plug", "wrecked"]:
			life.did("lacks plug")
		life.engine = what
		life.needs_plug = what in ["no plug", "wrecked"]
		if what == "runs":
			life.done_at.erase("dead floor")
			life.done_at.erase("power")



## Nobody likes to go to a dark machine room alone. Before that whoever is brave enough knocks at the doors of their floor and
## asks for company. Brave neighbors who don't dislike them come along, and from then on they are one group (Company).
## The others stay behind their door.
class Gather:
	extends DeedsOfPeople.Visit
	const NERVE := 0.45
	const AGAIN := 3.0
	const SAME_DOOR := 20.0
	const REACH := 90.0

	func _init() -> void:
		super()
		words = "asks neighbors to come along to the generator"

	static func is_brave(one: Civilian) -> bool:
		return one.mind.nerve() >= NERVE and one.data.get("cares", true)

	## Whether they look for company at all. Before they have been in their dark hall they do not know that the whole floor is dead.
	static func is_wanted(life: Living, one: Civilian) -> bool:
		if life == null or life.own().size() > 1 or life.is_shared() or not is_brave(one) or not DeedsOfEngine.is_up_to_it(life, one) or not life.is_due("gather", AGAIN) or one.mind.sure_of(Mind.IT) > 0.2:
			return false
		var number := DeedsOfEngine.floor_of(life)
		return not Sweep.engine_at(number).is_empty() and not life.game.building.is_engine_on(number) and not life.game.building.has_power(life.home_path()) and not life.is_due("dead floor", DeedsOfLight.Power.DEAD_FLOOR)

	## Two neighbors talk somewhere. What they say about it, or [].
	static func brings_up(one: Object, other: Object) -> Array:
		if one is not Civilian or other is not Civilian or not is_wanted(one.living(), one) or other.living() == null or other.living().home_path() == "" or other.living() == one.living() or DeedsOfEngine.floor_of(other.living()) != DeedsOfEngine.floor_of(one.living()):
			return []
		one.living().did("gather")
		return [[one, CompanyTalk.TO_ENGINE.pick_random()], [other, answers(one.living(), one, other)]]

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not is_wanted(life, one):
			return {}
		var game := life.game
		var number := DeedsOfEngine.floor_of(life)
		var doors := Building.ROOMS.keys().filter(func(room: String) -> bool:
			return room != Flats.HOME and Building.is_apartment(room) and not life.is_mine(room) and game.building.floor_of(Building.place(room)) == number and life.is_due("gather " + room, SAME_DOOR) and life.band._can_reach(_hall(room), Building.ROOMS[room][2] - ARM))
		if doors.is_empty():
			return {}
		var homes: Dictionary = one.memory.get("homes", {})
		var known := doors.filter(func(room: String) -> bool: return room in homes.values())
		var room: String = (known if known else doors).pick_random()
		return {place = _hall(room), x = Building.ROOMS[room][2] - ARM, worth = 1.0, room = room}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.is_chatting(): # they ask after that
			return false
		if not job.has("asked"):
			for id: String in one.mind.senses.knows: # somebody out here will do as well
				var other := life.game.alife.person(id) as Civilian
				if other and one.mind.senses.has(id) and other.place == one.place and absf(other.x - one.x) < REACH and _can_ask(life, one, other):
					job.asked = true
					job.talks = _asks(life, one, other)
					job.busy = 0.0
					return false
		if job.has("asked") and job.get("talks", false):
			job.busy += delta
			return job.busy > 6.0
		return super(life, one, job, delta)

	func _can_ask(life: Living, one: Civilian, other: Civilian) -> bool:
		return other.is_awake() and other.is_fit() and not other.is_in_fight() and not other.is_robber() and not other in life.band.members and not life.game.alife.is_hostile(one, other)

	func _talks_through_door(life: Living, one: Civilian, job: Dictionary) -> bool:
		for who: Folk in life.game.alife.alive():
			if who is Civilian and who.place == Building.place(job.room) and _can_ask(life, one, who):
				return _asks(life, one, who)
		one.say(CompanyTalk.TO_ENGINE.pick_random(), "", 0.0)
		return false

	func _asks(life: Living, one: Civilian, other: Civilian) -> bool:
		one.say(CompanyTalk.TO_ENGINE.pick_random(), "", 0.0)
		if other.living():
			one.memory.get_or_add("homes", {})[other.id_of()] = other.living().band.home
		other.say(answers(life, one, other), "", 0.0)
		return true

	## Yes or no. After a yes they are one group.
	static func answers(life: Living, one: Civilian, other: Civilian) -> String:
		if not is_brave(other) or other.living() == null or other.living()._is_starving(other):
			return CompanyTalk.ENGINE_AFRAID.pick_random()
		if not life.game.alife.company.could_join(one, other, Opinions.DISLIKES):
			return CompanyTalk.ENGINE_NO.pick_random()
		var band := life.game.alife.company.join(one, other)
		band.living.done_at.erase("engine")
		band.living.did("dead floor")
		return CompanyTalk.ENGINE_YES.pick_random()

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		one.pose = ""
		_tried(life, job)
		if job.has("voice") and is_instance_valid(job.voice):
			job.voice.queue_free()

	func _tried(life: Living, job: Dictionary) -> void:
		life.did("gather")
		life.did("gather " + job.room)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		_tried(life, job)
		_talks_through_door(life, one, job)


## Room after room for what is still missing in the generator or in the switch of their hall. They do not kick in a door for that.
class FindParts:
	extends DeedsOfFood.Search

	func _init() -> void:
		super()
		words = "looks for a spark plug"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not (life.needs_plug or life.needs_scrap) or not DeedsOfEngine.is_up_to_it(life, one) or _has_enough(life, one) or life.game.building.has_power(life.home_path()):
			return {}
		var best := best_flat(life, one)
		return {place = best, x = life.game.building.width(best) / 2.0, worth = 0.6} if best else {}

	func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
		return Entry.LEAVES

	func _has_enough(life: Living, one: Civilian) -> bool:
		return Plugs.source(one, life.engine == "wrecked") != "" if life.needs_plug else JunctionBox.means(one) != ""


## Out of the generator of another floor. It has to stand still for that, so it gets dark there, and it takes half an hour of
## the game: long enough for somebody to come and look.
class TakePlug:
	extends Deed
	const TAKES := 0.5
	const LOOKS := 2.0
	## So long they look for another way, and how even-tempered somebody can be and still do that. Every day lowers that.
	const FIRST_LOOKS := 10.0
	const TEMPER := 0.5
	const AGAIN := 12.0
	const HEARS_EVERY := 6.0
	const REMEMBERS := 72.0
	const CLANKS_EVERY := 5.0
	const LOUD := 0.3
	## While nobody watches: how often they are not caught.
	const UNSEEN := 0.8

	func _init() -> void:
		words = "steals a spark plug"
		tires = true
		lasts = 260.0

	## The floors that they would take one from.
	static func where(life: Living, one: Civilian) -> Array:
		if not life.needs_plug or not DeedsOfEngine.is_up_to_it(life, one) or Plugs.source(one, life.engine == "wrecked") != "":
			return []
		if not life.is_due("take plug", AGAIN) or not life.is_due("lacks plug", FIRST_LOOKS) or one.data.temper < TEMPER * (1.0 - life.desperation()) and not Living.WAYS[life.way].get("robs", false):
			return []
		if life.engine == "wrecked" and one.pack.count("electric_scrap") < Plugs.WRECK.electric_scrap: # a plug alone is no help
			return []
		var home := DeedsOfEngine.floor_of(life)
		var mine := life.game.building.floor_of(Building.place(Flats.HOME))
		return Building.GENERATORS.keys().filter(func(number: int) -> bool:
			var at := Sweep.engine_at(number)
			if number == home or at.is_empty() or life.is_due("hum %d" % number, REMEMBERS) or number == mine and one.mind.opinions.of("player") >= Opinions.LIKES:
				return false
			return one.mind.fears(Building.place(at[0])) <= 0.5)

	func plan(life: Living, one: Civilian) -> Dictionary:
		var best := {}
		for number: int in where(life, one):
			var at := Sweep.engine_at(number)
			var job := {place = Building.place(at[0]), x = at[1] - Deed.ARM, worth = 0.45 + 0.3 * nearness(life, one, Building.place(at[0]), at[1])}
			if (best.is_empty() or job.worth > best.worth) and life.can_go(one, job, self):
				best = job
		return best

	func _engine(life: Living, job: Dictionary) -> Generator:
		return life.game.building.generator_of(life.game.building.floor_of(job.place))

	func done(life: Living, _one: Civilian, job: Dictionary) -> float:
		return _engine(life, job).loosened if _engine(life, job) else -1.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var engine := _engine(life, job)
		if engine == null or not engine.has_plug:
			_leaves(life, job)
			return true
		one.facing = signf(engine.position.x - one.x) if engine.position.x != one.x else one.facing
		var been := busy(life, one, job, delta, "low", "pin_sets", CLANKS_EVERY, LOUD)
		if been < LOOKS:
			return false
		if engine.running:
			engine.stop()
			one.say(["We need this more than they do.", "Sorry. We're sitting in the dark down there.", "Quiet now. Half an hour, and it's mine."].pick_random(), "", 0.0)
		engine.loosened = minf(1.0, engine.loosened + delta / life.game.clock.seconds_per_hour / TAKES)
		if engine.loosened < 1.0:
			return false
		_takes(life, one, engine, job)
		return true

	func _takes(life: Living, one: Civilian, engine: Generator, job: Dictionary) -> void:
		var item := engine.take_plug()
		if item:
			one.gets(item.id)
			life.game.sounds.play_from(job.place, "plug_out", life.game, engine.position.x, 0.5)
			life.game.alife.social.did(one, "took_plug")
			life.game.traces.add(job.place, engine.position.x, "touch", 1.0, 0.0, one.id_of())
		_leaves(life, job)

	func _leaves(life: Living, job: Dictionary) -> void:
		life.did("take plug")
		life.done_at.erase("hum %d" % life.game.building.floor_of(job.place))

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var engine := _engine(life, job)
		if engine and engine.has_plug and randf() < UNSEEN:
			_takes(life, one, engine, job)
		else:
			_leaves(life, job)


## Something stands in the way to the generator of their floor, or to that of another one. An hour of loud work at a time.
class OpenWay:
	extends DeedsOfEscape.OpenWay

	func _init() -> void:
		super()
		words = "opens the way to a generator"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.needs_plug and life.is_due("dead floor", DeedsOfLight.Power.DEAD_FLOOR) or not DeedsOfEngine.is_up_to_it(life, one):
			return {}
		var job := super(life, one)
		return job.merged({worth = 0.55}, true) if job else {}

	func _target(life: Living) -> Array:
		var one: Civilian = life.band.leader()
		var home := DeedsOfEngine.floor_of(life)
		var goals := ([home] if not life.game.building.is_engine_on(home) else []) + TakePlug.where(life, one)
		goals.sort_custom(func(a: int, b: int) -> bool: return absi(a - home) < absi(b - home))
		for number: int in goals:
			var at := Sweep.engine_at(number)
			if at and not life.has_key(at[0]) and not life.band._can_reach(Building.place(at[0]), at[1]):
				return [Building.place(at[0]), at[1]]
		return []


## Whoever sees a thief at work on the generator chases them away from it. True when there was one.
static func stops_thief(life: Living, one: Civilian) -> bool:
	for other: Folk in life.game.alife.alive():
		if other != one and other is Civilian and other.place == one.place and other.living() and other.living().job.get("deed", "") == "take_plug":
			one.say(["Hey! Hands off our generator!", "That is our plug! Get away from there!"].pick_random(), "", 0.0)
			life.game.alife.social.did(other, "took_plug", one)
			other.living().did("take plug")
			other.living().stop()
			return true
	return false


## Which generators they hear from where they are now, or whose lamps burn in the hall where they stand. They remember it for a while.
static func listens(life: Living, one: Civilian) -> void:
	if one.data.get("cares", true):
		var here := life.game.building.floor_of(one.place)
		if life.game.building.is_hall(one.place) and life.game.building.has_power(one.place):
			life.did("hum %d" % here)
		for number: int in Building.GENERATORS:
			if life.is_due("hum %d" % number, TakePlug.HEARS_EVERY) and Plugs.hum_at(life.game, number, one.place, one.x) > 0.0:
				life.did("hum %d" % number)
