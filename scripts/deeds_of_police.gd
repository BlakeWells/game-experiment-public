class_name DeedsOfPolice
extends RefCounted
## What officers do for the floor and for whoever lives on it. They go by what they saw, heard or were told, like everybody.


## Through one flat after the other, for a flare, plugs, scrap metal and food. All of it is real, and gone from there.
class Supply:
	extends DeedsOfFood.Search

	func _init() -> void:
		super()
		words = "searches for supplies"
		gets_in = true # with their keys, see Duty.lock_of

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		if duty == null or not duty.lacks() or not duty.needs_part() and life.way == "guards" and not duty.may_leave_post(): # whoever holds the post goes out for that, or while nobody needs them there
			return {}
		var worths := {}
		var around: Array = life.band._unsearched_around(0) if duty.keeps_in() else []
		for path: String in around if around else life.band._unsearched_around(Duty.SEARCHES):
			worths[path] = (nearness(life, one, path, 0.0) * 0.7 + 0.5) * (0.55 if life.game.is_locked(Building.short(path)) else 1.0) * randf_range(0.7, 1.0) - one.mind.fears(path)
		var places := worths.keys()
		places.sort_custom(func(a: String, b: String) -> bool: return worths[a] > worths[b])
		for path: String in places.slice(0, 8):
			if life.way == "guards" and not duty.needs_part() and life.game.building.floor_of(path) != duty.post_floor(): # never far from the post
				continue
			if worths[path] > 0.0 and life.can_go(one, {place = path, x = life.game.building.width(path) / 2.0}, self):
				return {place = path, x = life.game.building.width(path) / 2.0, worth = (1.9 if duty.needs_part() else 0.75) + (0.6 if life._is_starving(one) else 0.0)}
		return {}

	func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
		return Entry.KICKS

	func _has_enough(_life: Living, _one: Civilian) -> bool:
		return false

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not super(life, one, job, delta):
			return false
		(life as Duty).reads_in(one.place, one)
		life.game.glowsticks.marks(one, Building.home_of(Building.short(one.place)))
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		(life as Duty).reads_in(job.place, one)
		life.game.glowsticks.marks_unseen(one, Building.home_of(Building.short(job.place)))


## What they found goes into the locker, but for what they are about to need.
class Deposit:
	extends Deed

	func _init() -> void:
		words = "puts supplies into the locker"

	func _spare(life: Living, one: Civilian) -> Array:
		var needs: Dictionary = (life as Duty).needs_now(one)
		var spare := []
		for id: String in Officer.KEEPS:
			for i in one.pack.count(id) - int(needs.get(id, 0)):
				spare.append(id)
		for i in one.kit.rations - 2:
			spare.append(one.a_meal())
		for i in one.kit.water - 2:
			spare.append("water")
		return spare

	func plan(life: Living, one: Civilian) -> Dictionary:
		var spare := _spare(life, one).size() if life is Duty else 0
		if spare == 0 or life.home_path() == "" or not life.game.is_loaded(life.store_path()):
			return {}
		for drawer: Stash in life.drawers():
			if null in drawer.items:
				return {place = life.store_path(), x = drawer.position.x, worth = 0.3 + 0.12 * spare}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.5, 0.25) < 3.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		for id: String in _spare(life, one):
			for drawer: Stash in life.drawers():
				if null in drawer.items and id in one.pack:
					one.loses(id)
					drawer.items[drawer.items.find(null)] = Item.new(id)
					drawer.changed()
					break


## Out of the locker again, what the next job takes.
class KitUp:
	extends Deed

	func _init() -> void:
		words = "gets what the next job needs"

	func _missing(life: Living, one: Civilian) -> Array:
		var needs: Dictionary = (life as Duty).needs_now(one)
		if Plugs.own(one): # one of any kind will do
			for id: String in Plugs.FIT:
				needs.erase(id)
		return needs.keys().filter(func(id: String) -> bool: return one.pack.count(id) < needs[id] and life.stored([id]) > 0)

	## Those who fill their guns out of the safe. It stays in the checkpoint when they move on.
	func _shooters(life: Living) -> Array:
		return life.band.fit().filter(func(who: Folk) -> bool: return who is Officer and life.game.alife.armory.has_for(who)) if life.band.home == Police.post() else []

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or life.home_path() == "" or not life.game.is_loaded(life.store_path()):
			return {}
		if _shooters(life): # nobody goes anywhere with an empty gun
			return {place = life.store_path(), x = Police.safe_at(life.game), worth = 2.6}
		if _missing(life, one).is_empty():
			return {}
		return {place = life.store_path(), x = life.store().position.x if life.store() else life.game.building.width(life.store_path()) / 2.0, worth = 2.0 if (life as Duty).is_engine_down() else 0.9}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search") < 2.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		for who: Officer in _shooters(life):
			if who.place == one.place:
				life.game.alife.armory.fill(who)
		for id: String in _missing(life, one):
			for drawer: Stash in life.drawers():
				var at := drawer.items.find_custom(func(item: Item) -> bool: return item != null and item.id == id)
				if at >= 0:
					drawer.items[at] = null
					drawer.changed()
					one.gets(id)
					break


## The generator of the floor where they are, before anything else that can wait: a plug that they found or made, and the cord.
class StartEngine:
	extends Deed
	const LOOKS := 1.5
	const PUTS_IN := 3.0
	const MAKES := 14.0
	const MENDS := 8.0
	const CLANKS_EVERY := 4.0
	const PULLS_EVERY := 1.5

	func _init() -> void:
		by_light = true
		words = "gets the generator to run"
		gets_in = true
		speed = Person.HURRIES
		lasts = 400.0 # a wrecked one takes an hour

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		if duty == null or not duty.is_engine_down() or duty.engine in ["no plug", "wrecked"] and Plugs.source(one, duty.engine == "wrecked") == "" or _one_of_us_is_at_it(duty):
			return {}
		var at := duty.engine_at()
		return {place = Building.place(at[0]), x = at[1] - Deed.ARM, worth = 2.2 if not life._is_starving(one) else 0.9}

	## They tell each other over the radio: one goes there, with whoever is with them.
	func _one_of_us_is_at_it(duty: Duty) -> bool:
		return duty.game.alife.bands.any(func(other: Band) -> bool: return other != duty.band and other.living is Duty and other.leader() != null and other.living.job.get("deed", "") == "start_engine" and (other.living as Duty).post_floor() == duty.post_floor())

	## Somebody else who works on it already, as they see now that they stand there. Only one has room at it.
	func _works_already(life: Living, one: Civilian) -> Civilian:
		for band: Band in life.game.alife.bands:
			var first := band.leader() as Civilian
			if band != life.band and band.living and first and first.place == one.place and band.living.job.get("at_engine", false):
				return first
		return null

	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		guards(life, one, job.x, life.band.leader(), delta)
		return true

	func wants_light(job: Dictionary) -> bool:
		return job.has("source")

	## The floor whose generator it is, and who hears how it is.
	func _number(life: Living, _one: Civilian) -> int:
		return (life as Duty).post_floor()

	func _learns(life: Living, _one: Civilian, what: String) -> void:
		(life as Duty).knows_engine(what)

	func done(life: Living, one: Civilian, job: Dictionary) -> float:
		var engine := life.game.building.generator_of(_number(life, one))
		if engine == null or engine.running or not job.has("source"):
			return -1.0
		if engine.wrecked:
			return engine.repaired
		return -1.0 if job.has("in") or not job.source in ["makes", "mends"] else job.get("busy", 0.0) / (MAKES if job.source == "makes" else MENDS)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var engine := life.game.building.generator_of(_number(life, one))
		if engine == null:
			return true
		if engine.running:
			_learns(life, one, "runs")
			return true
		if DeedsOfEngine.stops_thief(life, one):
			job.busy = 0.0
		if not job.get("at_engine", false):
			var worker := _works_already(life, one)
			if worker:
				guards(life, one, job.x, worker, delta)
				return false
			if absf(one.x - job.x) > 3.0 and not step(life, one, job.x, delta): # they stood aside until now
				return false
			job.at_engine = true
		one.facing = signf(engine.position.x - one.x) if engine.position.x != one.x else one.facing
		if not job.has("source"):
			if busy(life, one, job, delta, "low") < LOOKS:
				return false
			job.busy = 0.0
			job.source = "there" if engine.has_plug else Plugs.source(one, engine.wrecked)
			_learns(life, one, "wrecked" if engine.wrecked else ("has plug" if engine.has_plug else "no plug"))
			if engine.wrecked:
				one.say((PoliceTalk.ENGINE_WRECKED if job.source else PoliceTalk.ENGINE_LOST).pick_random(), "", 0.0)
			elif job.source != "own":
				one.say({"": PoliceTalk.ENGINE_EMPTY, "makes": PoliceTalk.ENGINE_MAKES, "mends": PoliceTalk.ENGINE_MENDS, "there": PoliceTalk.ENGINE_STOOD}[job.source].pick_random(), "", 0.0)
			return job.source == ""
		if engine.wrecked:
			if engine.repaired <= 0.0 and not Plugs.pay_for_wreck(one):
				return true
			busy(life, one, job, delta, "low", "hammer", CLANKS_EVERY, 0.35)
			if engine.repair(delta / life.game.clock.seconds_per_hour):
				job.busy = 0.0
			return false
		if not job.has("in"):
			if engine.has_plug: # somebody else was quicker
				job.source = "there"
			if job.source != "there" and busy(life, one, job, delta, "low", "soft", 1.6, 0.25) < {"makes": MAKES, "mends": MENDS}.get(job.source, PUTS_IN):
				return false
			job["in"] = true
			job.busy = 0.0
			if job.source != "there":
				var item := Plugs.spend(one, job.source)
				if item == null:
					return true
				engine.fit(item)
				life.game.sounds.play_from(one.place, "pin_sets", life.game, engine.position.x)
			_learns(life, one, "has plug")
			return false
		if busy(life, one, job, delta, "low", "cord", PULLS_EVERY, Generator.PULL_NOISE) < PULLS_EVERY * Generator.PULLS:
			return false
		_runs(life, one, engine)
		one.say(PoliceTalk.ENGINE_RUNS.pick_random(), "", 0.0)
		return true

	func _runs(life: Living, one: Civilian, engine: Generator) -> void:
		var room := Sweep.engine_at(_number(life, one))
		engine.start_for(life.game, Building.place(room[0]))
		life.game.mimic.hear_people(Building.place(room[0]), one.x, Squad.GENERATOR_LOUD)
		_learns(life, one, "runs")

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		var engine := life.game.building.generator_of(_number(life, one))
		if engine and not engine.running:
			var source := "there" if engine.has_plug else Plugs.source(one, engine.wrecked and engine.repaired <= 0.0)
			if source == "":
				_learns(life, one, "wrecked" if engine.wrecked else "no plug")
				return
			if engine.wrecked:
				if engine.repaired <= 0.0:
					Plugs.pay_for_wreck(one)
				engine.repair(Generator.REPAIR_TAKES)
			if source != "there":
				engine.fit(Plugs.spend(one, source))
			_runs(life, one, engine)
		_learns(life, one, "runs")


## A note on a wall far from where they live, for whoever comes by.
class HangNote:
	extends Deed
	const EVERY := 1.5
	const TAKES := 5.0

	func _init() -> void:
		words = "hangs up a note"
		lasts = 240.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		if duty == null or duty.is_cut_off() or duty.keeps_in() or life.game.alife.ascent.home() == "" or not life.is_due("hang_note", EVERY):
			return {}
		var worths := {}
		for i in range(-Duty.SEARCHES, Duty.SEARCHES + 1):
			var halls: Array = Building.HALLS.get(duty.post_floor() + i, []) if i != 0 else []
			if halls.filter(func(hall: String) -> bool: return Police.has_note(life.game, Building.place(hall))).size() >= Police.NOTES_EACH:
				continue
			for hall: String in halls:
				var place := Building.place(hall)
				if not Police.has_note(life.game, place): # whoever is there anyway does it at once
					worths[place] = (1.2 if one.place == place else 0.3 + 0.4 * nearness(life, one, place, 0.0)) - one.mind.fears(place)
		var places := worths.keys()
		places.sort_custom(func(a: String, b: String) -> bool: return worths[a] > worths[b])
		for place: String in places.slice(0, 3):
			var to := {place = place, x = Police.note_spot(life.game, place), worth = worths[place]}
			if to.worth > 0.0 and life.can_go(one, to, self):
				return to
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "knocks") < TAKES:
			return false
		at_once(life, one, job)
		one.say(PoliceTalk.HANGS.pick_random(), "hangs", 0.05)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("hang_note")
		Police.hang_note(life.game, one, job.place)


## Light for the whole floor, hall by hall.
class Secure:
	extends DeedsOfLight.Power
	const OURS := 1.4 ## below Collect: a stranger who stands in front of them comes before any lamp
	const ALL_OF_THEM := 1.2 ## the other halls of their floor, before the furniture on the stairs

	func _init() -> void:
		super()
		words = "gets the light back in a hall"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		if duty == null or duty.engine_comes_first(): # the switches are no good without it
			return {}
		var best := {}
		for hall: String in duty.dark:
			var box := life.game.dangers.box_for(hall)
			if box and duty.can_mend(one, hall) and one.mind.fears(hall) < 0.6 and _wires(life, one, box, true).is_empty():
				best = _better(best, {place = hall, x = box.position.x - Deed.ARM, worth = OURS if duty.is_our_hall(hall) else ALL_OF_THEM + 0.05 * nearness(life, one, hall, box.position.x)})
		return best

	## The hall of their own base comes first, and among the others the first that they know of.
	static func _better(best: Dictionary, next: Dictionary) -> Dictionary:
		return next if best.is_empty() or next.worth >= OURS else best

	func _look(life: Living, one: Civilian, box: JunctionBox) -> String:
		var found := super(life, one, box)
		var duty := life as Duty
		duty.needs_scrap = false
		if found == "":
			var dead: bool = not life.game.building.live.get(life.game.building.floor_of(one.place), false)
			var looked: bool = duty.engine == "runs" and not duty.is_due("engine", Duty.DOUBTS) # since the last time that nothing arrived here
			duty.dark[one.place] = {why = ("mains" if looked and MainPower.exists() else "dead") if dead or box.plug else ("broken" if _wires(life, one, box, false).is_empty() else "wire"), at = life.now()}
		return found

	func _put_in(life: Living, one: Civilian, box: JunctionBox, source: String) -> void:
		super(life, one, box, source)
		(life as Duty).dark.erase(one.place)


## The generator runs and still nothing arrives at the switches of their floor: up to the main electrical room, if they get there.
class MendMains:
	extends DeedsOfLight.Mains
	const EVERY := 24.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		if duty == null or life.is_afraid() or not duty.dark.values().any(func(it: Dictionary) -> bool: return it.why == "mains") or not life.is_due("mains", EVERY) or one.mind.fears(MainPower.path()) > 0.5:
			return {}
		return {place = MainPower.path(), x = life.game.mains.x_of(MainPower.cabinet_for(duty.post_floor())) - Deed.ARM, worth = 0.7}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var is_done := super(life, one, job, delta)
		if is_done:
			_looks_at_halls(life)
		return is_done

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		_looks_at_halls(life)

	func _looks_at_halls(life: Living) -> void:
		for other: Band in life.game.alife.bands: # they tell the others
			if other.living is Duty:
				for hall: String in other.living.dark:
					if other.living.dark[hall].why == "mains":
						other.living.dark[hall].why = "dark"


## A plate over a grille. What comes out of the ceiling does not come out there any more.
class Weld:
	extends Deed
	const TAKES := 11.0

	func _init() -> void:
		by_light = true
		words = "welds a grille shut"
		tires = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or not "scrap_metal" in one.pack or (life as Duty).is_engine_down() and not (life as Duty).has_plug() and (life as Duty).total("scrap_metal") <= 2:
			return {}
		for room: String in (life as Duty).open_vents(one).slice(0, 4):
			var path := Building.place(room)
			var at: float = Building.VENTS[room][1]
			if life.band._can_reach(path, at):
				return {place = path, x = at, worth = (1.3 if one.mind.knows_that("holes") else 0.8) if room == life.band.home else 0.55, room = room}
		return {}

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		return job.get("busy", 0.0) / TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "low", "weld", 1.4, 0.5) < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if not one.loses("scrap_metal"):
			return
		life.game.building.vents_open.erase(job.room)
		life.game.building.vents_sealed[job.room] = true
		for node: Node in life.game.place_called(job.place).get_children():
			if node is Vent:
				node._show()


## Somebody is there, and they do not leave people behind. Nobody can see what that somebody is.
class Collect:
	extends Deed
	const NEAR := 92.0
	## Hours until they try again when something came between, on the floor of their base.
	const SOON := 0.1

	func _init() -> void:
		words = "goes to get somebody"
		speed = Person.HURRIES
		lasts = 90.0

	func _near(one: Civilian) -> float:
		return Officer.EYES_FROM if one is Officer and one.is_schooled() else NEAR

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not one is Officer or life.home_path() == "":
			return {}
		for news: Dictionary in one.mind.news():
			if news.sure < 0.3 or news.who in [Mind.IT, Alife.SHOTS, Alife.SOMEBODY] or not (life as Duty).is_in_reach(news.place) or news.place == life.home_path() or not life.is_due("collect " + news.who, SOON if life.game.building.floor_of(news.place) == (life as Duty).post_floor() else 1.0):
				continue
			if life.game.alife.custody.may_take(life.game.alife.who_is(news.who), one):
				return {place = news.place, x = before(one, news, _near(one) - 12.0), worth = 1.5, who = news.who, seen = news.at}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if life.game.alife.stops.holds(one): # it takes as long as it takes, see Stops
			return false
		job.busy = job.get("busy", 0.0) + delta
		var custody := life.game.alife.custody
		var who := life.game.alife.who_is(job.who) as Person
		if who == null or not who.is_out() or job.busy > 30.0:
			return true
		if custody.has(who): # it came along by itself
			return true
		if not one.mind.senses.has(job.who) or who.place != one.place:
			one.start(Soldier.Does.LISTENS)
			return job.busy > 6.0
		if absf(who.x - one.x) > _near(one):
			step(life, one, who.x - signf(who.x - one.x) * (_near(one) - 12.0), delta, Person.HURRIES)
			return false
		one.facing = signf(who.x - one.x) if who.x != one.x else one.facing
		one.start(Soldier.Does.STANDS)
		if not custody.may_take(who, one):
			return job.busy > 8.0
		if job.has("stopped"):
			return true
		if life.game.alife.stops.may_stop(who, one as Officer):
			job.stopped = true
			life.game.alife.stops.begins(who, one as Officer)
			return false
		custody.ask(who, one as Officer)
		return true

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("collect " + job.get("who", ""))

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var who := life.game.alife.who_is(job.who) as Person
		if who is Convert:
			life.game.alife.custody.comes_in_unseen(who, life.band)
		elif who is Civilian and not who.is_shown() and life.game.alife.stops.unseen(who, one as Officer):
			life.game.place_called(life.home_path())
			who.enter(life.home_path(), life.game.building.width(life.home_path()) * randf_range(0.3, 0.7))
			life.game.alife.custody.arrives(who)


## Back to the checkpoint with whoever walks behind them. They do not leave until everybody is inside.
class BringIn:
	extends Deed

	func _init() -> void:
		words = "brings somebody to the checkpoint"
		lasts = 900.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var all := life.game.alife.custody.led(life.band)
		if all.is_empty() or life.home_path() == "":
			return {}
		for who: Person in all: # those without an ID go into a cell
			if life.game.alife.custody.is_held(who) and life.game.alife.holding.can_hold():
				var cell := life.game.alife.holding.free_cell()
				var before: float = life.game.alife.holding.before(cell)
				if life.band._can_reach(Holding.cells(), before):
					return {place = Holding.cells(), x = before, worth = 3.0, who = who.id_of(), cell = cell}
		var at := life.game.building.width(life.home_path()) * 0.62
		return {place = life.home_path(), x = at, worth = 3.0, who = all[0].id_of()} if life.band._can_reach(life.home_path(), at) else {}

	func waits(life: Living, one: Civilian, job: Dictionary) -> bool:
		return one.place != job.place and life.game.alife.custody.waits_for(life.band)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		if not job.get("said", false):
			job.said = true
			one.say(((HoldingTalk.IN_THERE_FIRST if life.game.alife.custody.with.get(job.who, {}).get("look", false) else HoldingTalk.IN_THERE) if job.has("cell") else PoliceTalk.ARRIVES).pick_random(), "", 0.0)
			if job.has("cell"):
				life.game.alife.holding.opens_for_next(job.cell)
		if job.has("cell") and not life.game.alife.custody.led(life.band).any(life.game.alife.custody.is_held):
			return true
		if life.game.alife.custody.is_done(life.band):
			return true
		if job.busy > Custody.GIVES_UP * 1.5:
			life.game.alife.custody.drop_all(life.band)
			return true
		if job.has("cell"):
			return false
		var door: float = Building.ROOMS[life.band.home][3]
		one.facing = signf(door - one.x) if job.busy < 3.0 and door != one.x else one.facing
		return false


## Uniforms from the Navy: somebody who still has an answer. They go to them, tell them what they know and hand over whoever
## they have with them.
class Report:
	extends Deed
	const NEAR := 88.0

	func _init() -> void:
		words = "reports to the soldiers"
		speed = Person.HURRIES
		lasts = 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("report", 6.0):
			return {}
		for news: Dictionary in one.mind.news():
			var man := life.game.alife.who_is(news.who) as Soldier
			if man == null or man is Folk or news.sure < 0.25 or life.game.alife.is_hostile(man, one) or life.game.alife.is_hostile(one, man):
				continue
			return {place = news.place, x = before(one, news, NEAR - 10.0), worth = 1.6, who = news.who}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		var man := life.game.alife.who_is(job.who) as Soldier
		if man == null or not one.mind.senses.has(job.who) or man.place != one.place:
			one.start(Soldier.Does.LISTENS)
			return job.busy > 5.0
		if absf(man.x - one.x) > NEAR:
			step(life, one, man.x - signf(man.x - one.x) * (NEAR - 10.0), delta, Person.HURRIES)
			return job.busy > 20.0
		one.facing = signf(man.x - one.x) if man.x != one.x else one.facing
		one.start(Soldier.Does.STANDS)
		if man.is_in_fight() or not man.is_awake():
			return job.busy > 20.0
		if not job.has("asked"):
			job.asked = 0.0
			life.game.speech.exchange(PoliceTalk.with_soldier(life.game, one, man))
			one.mind.talk_with(man.mind)
			one.mind.opinions.remember("deep", man.id_of())
			man.mind.opinions.remember("deep", one.id_of())
		job.asked += delta
		return job.asked > 12.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.has("asked"):
			life.did("report")
			if life.game.alife.ascent.fired or life.game.alife.ascent.found_none or life.game.alife.police_radio.has_contact: # the ones they called, or waited for
				life.game.alife.ascent.joins()


## In the middle of a hall, as loud as they can: whoever hears it knows where help is. So does everything else.
class SoundOff:
	extends Deed
	const EVERY := 3.5

	func _init() -> void:
		words = "calls into the halls"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or one.mind.knows_that("noise") or not life.is_due("sound_off", EVERY) or one.mind.sure_of(Mind.IT) > 0.2:
			return {}
		var to := one.mind.stalest(life.band._halls_around(2))
		return {place = to, x = life.band._middle(to), worth = 0.62} if to else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		var calls := int(job.busy / 5.0)
		if calls < 2 and calls >= int(job.get("calls", 0)):
			job.calls = calls + 1
			one.say(PoliceTalk.at_home(life.game, PoliceTalk.CALLS.pick_random()), "", 0.0)
			life.be_loud(one, 1.15)
			Escape.is_called_out(life.game, one, 1.15)
			one.facing = -one.facing
		return job.busy > 14.0

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("sound_off")


## Those they took in know the building. Somebody among them may want to go out for food and water, for all of them.
class AskHelp:
	extends Deed
	const NEAR := 84.0
	const EVERY := 5.0
	## Hours until the same person is asked again, and how many are out for them at the most.
	const ASKS_AGAIN := 20.0
	const MOST := 2
	const SAYS_YES := 0.6

	func _init() -> void:
		words = "asks somebody to look for food"
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or life.content() or one.place != life.home_path() or not life.is_due("ask_help", EVERY):
			return {}
		var guests := life.game.alife.custody.guests()
		if guests.filter(func(who: Civilian) -> bool: return who.memory.has("helps_police")).size() >= MOST:
			return {}
		for who: Civilian in guests:
			if may_ask(life, who) and Building.home_of(Building.short(who.place)) == life.band.home: # whoever lives there is easy to find
				return {place = who.place, x = who.x - signf(who.x - one.x) * (NEAR - 10.0), worth = 0.95, who = who.id_of()}
		return {}

	static func may_ask(life: Living, who: Civilian) -> bool:
		return who.living() != null and who.living().way == "shelters" and who.is_fit() and who.is_awake() and not who.is_talking() and not who.is_chatting() and not life.game.alife.custody.has(who) and life.now() - who.memory.get("asked_help", -INF) > ASKS_AGAIN

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		var who := life.game.alife.person(job.who) as Civilian
		if job.has("asked"):
			return not life.game.speech.is_in_exchange(one)
		if who == null or who.place != one.place or not may_be_asked(life, who) or job.busy > 20.0:
			return true
		if absf(who.x - one.x) > NEAR:
			step(life, one, who.x - signf(who.x - one.x) * (NEAR - 10.0), delta)
			return false
		one.facing = signf(who.x - one.x) if who.x != one.x else one.facing
		one.start(Soldier.Does.STANDS)
		who.stand_still()
		who.facing = -one.facing
		job.asked = true
		var lines := words_for(says_yes(life, one, who))
		life.game.speech.exchange([[one, lines[0]], [who, lines[1]], [one, lines[2]]])
		return false

	# What differs when they are asked for something else, see DeedsOfGear.AskToSetUp.

	func may_be_asked(life: Living, who: Civilian) -> bool:
		return may_ask(life, who)

	func says_yes(life: Living, one: Civilian, who: Civilian) -> bool:
		return asks(life, one, who)

	## The question, the answer, and what is said to that.
	func words_for(yes: bool) -> Array:
		return [StopTalk.ASKS_HELP.pick_random(), (StopTalk.WILL_HELP if yes else StopTalk.WONT_HELP).pick_random(), (StopTalk.THANKS if yes else StopTalk.NO_HARM).pick_random()]

	## Whoever is brave, and whoever thinks well of them.
	static func asks(life: Living, one: Civilian, who: Civilian) -> bool:
		who.memory.asked_help = life.now()
		var yes := randf() < SAYS_YES + (who.mind.nerve() - 0.5) * 0.6 + who.mind.opinions.of(one.id_of()) / 250.0 - 0.4 * float(who.mind.is_afraid())
		if yes:
			who.memory.helps_police = life.now()
			who.living().stop()
			who.living().live_so("volunteers")
		return yes

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		has_asked(life)
		var who := life.game.alife.person(job.who) as Civilian
		if who and may_be_asked(life, who):
			says_yes(life, one, who)

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		has_asked(life)

	func has_asked(life: Living) -> void:
		life.did("ask_help")


## At a door they do not know anything about. Whoever opens is asked to come along. Where nobody answers, one with a shotgun
## breaches it and they look inside, see DeedsOfBreach.may.
class Knock:
	extends Deed
	const WAITS := 20.0
	## Seconds that they look round behind a door they have opened, and how far from it.
	const LOOKS := 4.0
	const INSIDE := 150.0

	func _init() -> void:
		words = "knocks at a door"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or not life.is_due("knock", 9.0 if one.mind.knows_that("noise") else 1.5):
			return {}
		var doors := Building.ROOMS.keys().filter(func(room: String) -> bool:
			return Building.is_apartment(room) and life.game.is_locked(room) and Flats.exists(Building.place(room)) and (life as Duty).is_in_reach(Building.place(Building.ROOMS[room][1])) and life.is_due("knock " + room, 30.0))
		if doors.is_empty():
			return {}
		var room: String = doors.pick_random()
		return {place = Building.place(Building.ROOMS[room][1]), x = Building.ROOMS[room][2] - Deed.ARM, worth = 0.6, room = room}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		match job.get("step", "knocks"):
			"breach":
				if not DeedsOfBreach.goes_on(life, one, job, delta):
					return false
				if life.game.is_locked(job.room):
					return true
				_goes_in(life, job)
				return false
			"looks":
				job.busy += delta
				if one.does != Soldier.Does.LISTENS:
					one.start(Soldier.Does.LISTENS)
				if job.busy < LOOKS:
					return false
				one.say(PoliceTalk.DOOR_CLEAR.pick_random(), "clear", 0.3)
				return true
		if not _has_waited(life, one, job, delta):
			return false
		if not job.get("answers", false) and DeedsOfBreach.may(life, one, job.room):
			job.step = "breach"
			return false
		return true

	## They knock and wait for an answer. True when they have waited long enough.
	func _has_waited(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		var game := life.game
		one.facing = 1.0
		if job.busy < 2.4:
			one.pose = "beat"
			if one.does != Soldier.Does.WORKS:
				one.start(Soldier.Does.WORKS)
			if int(job.busy / 0.8) >= int(job.get("knocks", 0)):
				job.knocks = int(job.busy / 0.8) + 1
				DoorVoice.knock(game, job.room, 0.6)
				game.alife.noise(one.place, one.x, 0.8, one)
				game.mimic.hear_people(one.place, one.x, 0.8)
			return false
		if not job.has("asked"):
			job.asked = true
			one.start(Soldier.Does.LISTENS)
			one.say(PoliceTalk.KNOCKS.pick_random(), "", 0.0)
			if game.shown_place() == Building.place(job.room):
				job.voice = DoorVoice.at_door(game, VoiceCall.new(false, func(at: Node2D) -> void:
					job.answers = true
					Conversation.open(game, at.global_position, "At the door", Dialogue.new(PoliceTalk.DOOR, one).step, null, false)), WAITS)
			else:
				_ask_who_lives_there(life, one, job)
		if job.has("voice"): # I may be about to open
			return job.busy > WAITS + 2.4
		if job.busy <= 8.0:
			return false
		game.glowsticks.marks(one, job.room)
		return true

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("knock")
		life.did("knock " + job.room)
		DeedsOfBreach.stops(one)
		if job.has("voice") and is_instance_valid(job.voice):
			job.voice.queue_free()

	## Some steps into the room, away from its door.
	func _inside(life: Living, room: String) -> float:
		var path := Building.place(room)
		var wide: float = life.game.building.width(path)
		for way: Array in life.game.building.ways(path):
			if way[0] == Building.place(Building.ROOMS[room][1]):
				return clampf(way[1] + INSIDE * (1.0 if way[1] < wide / 2.0 else -1.0), 60.0, wide - 60.0)
		return wide / 2.0

	func _goes_in(life: Living, job: Dictionary) -> void:
		job.merge({step = "looks", place = Building.place(job.room), x = _inside(life, job.room), there = false, busy = 0.0}, true)

	## Whether somebody in there hears them and calls back.
	func _answers(life: Living, room: String) -> bool:
		var holder := life.game.alife.holder_of(Building.place(room))
		return holder != null and holder.leader() != null and holder.leader().is_awake() and holder.place() == Building.place(room)

	func _ask_who_lives_there(life: Living, one: Civilian, job: Dictionary) -> void:
		job.answers = _answers(life, job.room)
		if job.room == Important.ROOM and life.game.alife.important.is_there():
			job.answers = true
			life.game.alife.important.answers_police(one as Officer)
			return
		var other := life.game.alife.holder_of(Building.place(job.room))
		if other == null or other.living == null or other.place() != Building.place(job.room) or not life.game.alife.custody.may_take(other.leader(), one):
			return
		if life.game.alife.custody.ask(other.leader(), one as Officer) and other.leader().is_shown() == false:
			other.leader().enter(one.place, one.x + Deed.ARM)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("knock")
		life.did("knock " + job.room)
		life.game.glowsticks.marks_unseen(one, job.room)
		if not _answers(life, job.room) and DeedsOfBreach.may(life, one, job.room):
			DeedsOfBreach.at_once(life, one, job.room)


## The furniture on the stairs up from their floor. They pulled it there themselves when the building fell, and it takes them
## Building.POST_TAKES hours to get it out again, less when several are at it. All of it is heard far away.
class ClearPost:
	extends Deed
	## Seconds at a time, before they eat, sleep or look after the floor again.
	const STINT := 360.0
	## It comes before everything on their floor that can wait. Not before food, when there is not one meal and one bottle for each of them.
	const WORTH := 0.98
	const SHORT := 0.7
	const APART := 54.0
	## The first one stands so far in front of it, with room for a crowbar.
	const ROOM := 16.0
	## What the first one does to it, one after the other: the motion of WorkArms, how many times, its sound, and how loud that is.
	const MOVES := [["pries", 4, "door_breaks", 0.45], ["digs", 2, "drag", 0.3], ["strikes", 8, "hammer", 0.35], ["digs", 2, "drag", 0.3]]
	## Those behind do not reach it. They pull on a strap that is tied to it, and catch their breath.
	const MOVES_BEHIND := [["hauls", 5, "drag", 0.45], ["breathes", 1, "", 0.0]]

	func _init() -> void:
		by_light = true
		words = "takes the furniture on the stairs apart"
		tires = true
		lasts = STINT + 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or not (life as Duty).is_cut_off() or (life as Duty).engine_comes_first() or life.game.alife.door_rounds.holds_up(life as Duty, Police.FLOOR):
			return {}
		return {place = Building.place("stairs_20"), x = _stands_at(life, one), worth = (WORTH if life.meals() >= life.own().size() and life.bottles() >= life.own().size() else SHORT) - 0.4 * one.mind.fears(Building.place("stairs_20"))}

	func done(life: Living, _one: Civilian, _job: Dictionary) -> float:
		return life.game.building.post_work / Building.POST_TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not (life as Duty).is_cut_off():
			return true
		takes_part(life, one, delta)
		job.busy = job.get("busy", 0.0) + delta
		if not (life as Duty).is_cut_off():
			one.say(PoliceTalk.CLEARED.pick_random(), "", 0.0)
			return true
		return job.busy > STINT

	## Everybody who came along works as well.
	func takes_part(life: Living, one: Civilian, delta: float) -> void:
		var building := life.game.building
		var behind := _spot(life, one)
		var spot := _stands_at(life, one)
		if not step(life, one, spot, delta):
			return
		one.facing = signf(Building.POST_AT["stairs_20"] - spot)
		life.game.glowsticks.lights_work(one)
		var hands: Dictionary = (life as Duty).at_furniture.get_or_add(one.id_of(), {move = randi() % MOVES.size(), since = 0.0})
		var moves := MOVES_BEHIND if behind > 0 else MOVES
		one.strap = ROOM + APART * behind
		if moves_on(life, one, hands, moves, delta):
			one.say(PoliceTalk.CLEARS.pick_random(), "clears", 0.2)
		building.clear_post(delta / life.game.clock.seconds_per_hour)

	## They go there right away, not past the others to the furniture and back.
	func _stands_at(life: Living, one: Civilian) -> float:
		var at: float = Building.POST_AT["stairs_20"]
		return at + signf(life.game.building.width(Building.place("stairs_20")) / 2.0 - at) * (ROOM + APART * _spot(life, one))

	## Side by side, whichever group they belong to.
	func _spot(life: Living, one: Civilian) -> int:
		return life.game.alife.people.filter(func(other: Folk) -> bool: return other is Officer and other.is_out() and other.is_fit()).find(one)

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.game.building.clear_post((life as Duty).skips * life.band.fit().size())

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		for other: Folk in life.band.members:
			if other is Civilian and other.does == Soldier.Does.WORKS:
				other.pose = ""
				other.start(Soldier.Does.STANDS)


## The dog tag of a colleague who died near them, as soon as it is safe, see TagDuty. Whoever leads takes it for all of them.
class TakeTag:
	extends Deed

	func _init() -> void:
		words = "gets the dog tag of a colleague"
		speed = Person.HURRIES
		dares = true

	func _whose(life: Living, one: Civilian) -> Array:
		var duty := life.game.alife.teams.duty
		for who: Folk in life.band.fit():
			var id := duty.goes_for(who)
			if id and duty.is_safe(one):
				return [id, who]
		return []

	func plan(life: Living, one: Civilian) -> Dictionary:
		var whose := _whose(life, one)
		if whose.is_empty():
			return {}
		var tag: Dictionary = life.game.alife.teams.tags[whose[0]]
		var side := signf(one.x - tag.x) if one.place == tag.place and one.x != tag.x else 1.0
		return {place = tag.place, x = tag.x + side * TagDuty.BESIDE, worth = 2.5, dead = whose[0], who_goes = whose[1].id_of()}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var tag: Dictionary = life.game.alife.teams.tags[job.dead]
		if tag.done:
			return true
		one.facing = signf(tag.x - one.x) if tag.x != one.x else one.facing
		if busy(life, one, job, delta, "low") < TagDuty.TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var team := life.game.alife.teams
		if not team.tags[job.dead].done:
			team.duty.takes(one, job.dead, job.who_goes)


## A medic goes to somebody on their floor who is hurt, as far as they know, and first to the storage or home when they have nothing on
## them. Once they see that one, Medics does the rest. Residents do it too, with whoever lives with them, see Living.goes_to_the_hurt.
class Tend:
	extends Deed
	const LOOKS_FOR := 3.0
	const PICKS_UP := 1.5
	## Hours until a resident looks again for somebody with a small wound whom they did not find.
	const LETS_GO := 1.0

	func _init() -> void:
		words = "goes to somebody who is hurt"
		speed = Person.HURRIES
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var medics := life.game.medics
		var medic := medics.medic_in(life.band)
		var is_police := life is Duty
		if medic == null or is_police and (medic != one or life.home_path() == "") or not medics._has_first_aid(medic) or not medics._is_quiet(one):
			return {}
		var number := (life as Duty).post_floor() if is_police else life.game.building.floor_of(one.place)
		var known: Dictionary = medics.knows_of.get(medic.id_of(), {})
		var best := {}
		for id: String in known:
			var it: Dictionary = known[id]
			if life.game.building.floor_of(it.place) != number or medics._rests.get(id, 0.0) > life.now() or it.place == one.place and medic.mind.senses.has(id) or not life.is_due("tend " + id, Medics.AGAIN if is_police or it.get("cries", false) else LETS_GO):
				continue
			if not is_police and not medics.dares(medic, it):
				continue
			var held: Dictionary = life.game.alife.holding.inside.get(id, {})
			var x: float = life.game.alife.holding.before(held.cell) if held and it.place == Holding.cells() else it.x
			var worth := 2.0 + nearness(life, one, it.place, x)
			if best.is_empty() or worth > best.worth:
				best = {place = it.place, x = x, worth = worth, who = id}
		if best and best.place != life.store_path() and not Medics.FIRST_AID.any(func(id: String) -> bool: return id in medic.pack): # out of the drawers first
			for drawer: Stash in life.drawers():
				if drawer.items.any(func(item: Item) -> bool: return item != null and item.id in Medics.FIRST_AID):
					return {place = life.store_path(), x = drawer.position.x, worth = best.worth, who = best.who, fetches = true}
		return best

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.get("fetches", false):
			if busy(life, one, job, delta, "low") < PICKS_UP:
				return false
			_packs(life, one)
			return true
		job.busy = job.get("busy", 0.0) + delta
		one.start(Soldier.Does.LISTENS)
		return job.busy > LOOKS_FOR

	func _packs(life: Living, one: Civilian) -> void:
		var medic: Civilian = life.game.medics.medic_in(life.band)
		var id := life.game.medics._first_aid_of(medic) if medic else ""
		for what: String in [id, "disinfectant"] if id == "bandage" else [id]:
			if what and life.takes_from_drawer(what, one):
				medic.gets(what)

	## Nobody was there: they wait for the next word of it.
	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if not job.get("fetches", false):
			life.did("tend " + job.get("who", ""))

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.get("fetches", false):
			_packs(life, one)
