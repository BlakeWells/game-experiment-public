class_name DeedsOfLight
extends RefCounted
## Light at home: blinds and lamps, and the power for them.


## Blinds go up by day, for the light, and down in the dark or when they are afraid that something sees them. Whoever
## knows what the sun does to it keeps them up by day all the same. Lamps that could
## burn are switched on in the evening, and by day where no window helps, unless they are afraid. In the hall in front of their
## door it is always dark, so there they press the switch whenever they come by and it would help.
class SeeToLight:
	extends Deed
	## Between dusk and dawn, see Clock.night.
	const DARK := 0.5
	const TAKES := 1.2

	func _init() -> void:
		words = "sees to the light"
		goes_out = false
		lasts = 40.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var home := life.home_path()
		if home == "":
			return {}
		var best: Node2D = null
		if one.place == home:
			var up := wants_open(life) or one.stands_tall() and life.game.clock.night() < DARK
			best = nearest(life, one, func(node: Node) -> bool: return node is WindowBlinds and node.raised != up)
			if best == null and _dares(life, one) and (life.game.clock.night() >= DARK or one.stands_tall() or not has_window(life.game, home)):
				best = dark_switch(life, one)
		elif one.place == life.game.building.section_of(home) and _dares(life, one):
			best = dark_switch(life, one)
		return job_at(one, best, 0.8 if one.place == home else 1.2)

	## Whether lamps are fine with them, whatever may see them.
	static func _dares(life: Living, one: Civilian) -> bool:
		return one.stands_tall() or not life.is_afraid()

	static func job_at(one: Civilian, thing: Node2D, worth: float) -> Dictionary:
		return {place = one.place, x = thing.position.x, worth = worth, what = str(thing.name)} if thing else {}

	static func wants_open(life: Living) -> bool:
		return life.game.clock.night() < DARK and (not life.is_afraid() or life.band.members.any(func(one: Folk) -> bool: return one.mind.knows_that("sun")))

	static func has_window(game: Game, place: String) -> bool:
		return game.place_called(place).get_children().any(func(node: Node) -> bool: return node is WindowBlinds)

	## The nearest thing around them that they can walk to and that is like that.
	static func nearest(life: Living, one: Civilian, is_it: Callable) -> Node2D:
		var best: Node2D = null
		for node: Node in life.game.place_called(one.place).get_children():
			if is_it.call(node) and (best == null or absf(node.position.x - one.x) < absf(best.position.x - one.x)) \
				and Walking.shut_between(life.game, one.place, one.x, node.position.x) == null and not life.game.building.is_barred(one.place, one.x, node.position.x):
				best = node
		return best

	## A switch around them that leaves lamps dark although there is power.
	static func dark_switch(life: Living, one: Civilian) -> LightSwitch:
		if not life.game.building.has_power(one.place):
			return null
		return nearest(life, one, func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.leaves_dark()) as LightSwitch

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search") < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var thing := life.game.place_called(job.place).get_node_or_null(job.what)
		if thing is WindowBlinds:
			thing.set_to(life.game, wants_open(life) or one.stands_tall() and life.game.clock.night() < DARK)
		elif thing is LightSwitch:
			thing.turn(true)
			life.game.sounds.play_from(job.place, "switch", life.game, thing.position.x)


## Whoever looks through a flat that is not theirs lets the day in first. Those with a gun also switch the lamps on; everybody else
## rather stays unseen there after dark. What the survivor has at home stays as it is.
class LetLightIn:
	extends SeeToLight

	func _init() -> void:
		super()
		words = "lets light in"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var name := Building.short(one.place)
		if one.place == life.home_path() or life.is_afraid() or not Building.is_apartment(name) or one.place == Building.place(Flats.HOME):
			return {}
		var best: Node2D = nearest(life, one, func(node: Node) -> bool: return node is WindowBlinds and not node.raised) if wants_open(life) else null
		if best == null and one is Officer:
			best = dark_switch(life, one)
		return job_at(one, best, 1.3)


## Whoever has the courage goes to the switch of their hall when it stays dark at home. When the game begins all of those are
## broken: it takes electrical scrap or tools, like for everybody. What they find out about it they remember. Nobody turns it on
## while they know of a cable in the water, and somebody who was careless gets a shock.
class Power:
	extends Deed
	const NERVE := 0.35
	const AGAIN := 5.0
	const DEAD_FLOOR := 30.0
	const LOOKS := 2.0
	const SWITCHES := 1.0
	const MENDS := 12.0
	## How far they look down the hall for the reason why it is off.
	const SEES := 750.0
	## How likely a slip is for somebody who understands nothing, and what it does.
	const SLIPS := 0.3
	const BITES := 0.12

	func _init() -> void:
		words = "tries to get the power on"
		tires = true
		lasts = 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var home := life.home_path()
		if home == "" or not one.data.get("cares", true) or one.mind.nerve() < NERVE or life.is_afraid() or not life.is_due("power", AGAIN) or life.game.building.has_power(home):
			return {}
		if not life.is_due("dead floor", DEAD_FLOOR) and not life.game.building.is_engine_on(life.game.building.floor_of(home)): # nothing comes here, see DeedsOfEngine. A generator that runs can be heard
			return {}
		var box := life.game.dangers.box_for(home)
		if box == null or box.get_parent() == null:
			return {}
		if life.needs_scrap and JunctionBox.means(one) == "": # they have been there, and keep their eyes open for some
			return {}
		if not _wires(life, one, box, true).is_empty():
			return {}
		return {place = (box.get_parent() as Level).scene_file_path, x = box.position.x - Deed.ARM, worth = 0.85}

	## Cables in the water that would become live: those they know of, or all they can see from the box.
	func _wires(life: Living, one: Civilian, box: JunctionBox, only_known: bool) -> Array:
		var hall := (box.get_parent() as Level).scene_file_path
		return life.game.dangers.in_place(hall).filter(func(ground: DangerousGround) -> bool:
			if not ground.is_open() or not ground.needs_power:
				return false
			return life.game.dangers.knows(one, ground) or not only_known and absf(ground.position.x - box.position.x) < SEES and Senses.doors_between(life.game, hall, box.position.x, ground.position.x).is_empty())

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		return (job.get("busy", 0.0) - LOOKS) / MENDS if job.get("source", "switch") != "switch" else -1.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var box := life.game.dangers.box_for(job.place)
		if box == null or (box.get_parent() as Level).scene_file_path != one.place:
			return true
		var takes: float = LOOKS if not job.has("source") else LOOKS + (SWITCHES if job.source == "switch" else MENDS)
		if busy(life, one, job, delta, "search", "soft", 1.6, 0.25) < takes:
			return false
		if not job.has("source"):
			job.source = _look(life, one, box)
			return job.source == ""
		if randf() < SLIPS * (1.0 - Stats.accuracy(int(one.data.intelligence))):
			_slip(life, one, box)
			return true
		_put_in(life, one, box, job.source)
		return true

	## What to do about it: "switch" when it is only off, "scrap" or "tools" for a broken one, or "" when nothing can be done.
	func _look(life: Living, one: Civilian, box: JunctionBox) -> String:
		life.did("power")
		var number := life.game.building.floor_of(one.place)
		if not life.game.building.live.get(number, false):
			life.did("dead floor")
			one.say("The generator is running, and still nothing. That's the main electrical room, up on 26." if life.game.building.is_engine_on(number) else "Nothing. The whole floor is dead. That's the generator.", "power", 0.0)
			return ""
		if box.plug:
			one.say("The switch is on. There is power here already.", "power", 0.0)
			return ""
		var wires := _wires(life, one, box, false)
		if wires:
			for ground: DangerousGround in wires:
				life.game.dangers.learn(one, ground)
			one.say("There's a cable in that water. That's why it's off. It stays off.", "power", 0.0)
			return ""
		life.needs_scrap = false
		var source := JunctionBox.means(one) if box.broken else "switch"
		if source == "":
			life.needs_scrap = true
			one.say(["The switch is burnt out. Two bits of electrical scrap, and I could fix it.", "Broken. I need electrical scrap for that."].pick_random(), "power", 0.0)
		return source

	func _put_in(life: Living, one: Civilian, box: JunctionBox, source: String) -> void:
		if source == "switch":
			box.turn_on(life.game)
		elif JunctionBox.pay(one, source):
			box.repair(life.game)
		else:
			return
		life.game.alife.orders.lit_hall(one)
		one.say(["Come on. Come on. There. Light.", "There it goes. We have power.", "Ha! It works."].pick_random(), "power", 0.0)

	func _slip(life: Living, one: Civilian, box: JunctionBox) -> void:
		life.game.sounds.play_from(one.place, "plug_out", life.game, box.position.x, 0.8)
		life.be_loud(one, 0.7)
		one.say("Ah! Damn it! It bit me!", "power", 0.0)
		one.needs.levels.health = maxf(0.05, one.needs.levels.health - BITES)
		one.needs.bloodless += BITES # a burn, and no wound
		one.start(Soldier.Does.FLINCHES)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var was := one.place
		one.place = job.place
		var box := life.game.dangers.box_for(job.place)
		var source := _look(life, one, box)
		if source:
			_put_in(life, one, box, source)
		one.place = was


## Whoever is brave enough goes up to the main electrical room when one of its cabinets is why it is dark at home, and puts them
## right, one after the other. They live here, so they know what that room is. Without electrical scrap it takes them longer.
class Mains:
	extends Deed
	const NERVE := 0.7
	const AGAIN := 8.0
	## They do not go up from further down than this.
	const FROM := 24
	const TAKES := 24.0
	const WITHOUT := 2.0
	const LOUD := 0.35

	func _init() -> void:
		by_light = true
		words = "goes to repair the main power"
		tires = true
		lasts = 300.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var home := life.home_path()
		if home == "" or not one.data.get("cares", true) or one.mind.nerve() < NERVE or life.is_afraid() or not life.is_due("mains", AGAIN) or life.game.building.has_power(home):
			return {}
		var number := life.game.building.floor_of(home)
		if number < FROM or life.game.mains.carries(number) or one.mind.fears(MainPower.path()) > 0.5:
			return {}
		var which: int = life.game.mains.broken()[0]
		return {place = MainPower.path(), x = life.game.mains.x_of(which) - Deed.ARM, worth = 0.8}

	func _takes(one: Civilian) -> float:
		return TAKES * (1.0 if "electric_scrap" in one.pack else WITHOUT)

	## All cabinets that were broken when they came, one after the other.
	func done(life: Living, one: Civilian, job: Dictionary) -> float:
		if not job.has("cabinets"):
			return -1.0
		return 1.0 - (life.game.mains.broken().size() - (job.get("busy", 0.0) / _takes(one) if job.get("beside", false) else 0.0)) / job.cabinets

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var left := life.game.mains.broken()
		life.did("mains")
		if left.is_empty() or one.place != MainPower.path():
			return true
		job.get_or_add("cabinets", float(left.size()))
		if not job.get("beside", false):
			job.beside = step(life, one, life.game.mains.x_of(left[0]) - Deed.ARM, delta)
			job.busy = 0.0
			return false
		if busy(life, one, job, delta, "search", "pin_sets", 2.2, LOUD) < _takes(one):
			return false
		one.loses("electric_scrap")
		life.game.mains.mend(left[0])
		life.game.alife.orders.mended_mains(one)
		job.beside = false
		if left.size() > 1:
			return false
		one.say(["There. That's all of them.", "Come on, hold. There. Light."].pick_random(), "power", 0.0)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.did("mains")
		for which: int in life.game.mains.broken():
			one.loses("electric_scrap")
			life.game.mains.mend(which)
