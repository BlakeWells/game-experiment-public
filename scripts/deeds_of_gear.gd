class_name DeedsOfGear
extends RefCounted
## Setting up the cameras and motion sensors of the police, see WatchGear. The officers do it themselves now and then, and ask
## somebody they took in to do one, too.

const TAKES := 5.0
const FITS := 9.0


## Hands in the case in the control room.
static func takes_out(life: Living, one: Civilian, kind: String) -> bool:
	if life.game.alife.watch_gear.take_out(kind) == null:
		return false
	one.gets(kind)
	return true


static func carried(one: Civilian) -> String:
	for kind: String in [WatchGear.CAMERA, WatchGear.SENSOR]:
		if kind in one.pack:
			return kind
	return ""


static func pose_for(kind: String) -> String:
	return "low" if kind == WatchGear.CAMERA else "search"


## An officer with one of them. One at a time, never on the first evening, and never before the generator has their hands free.
class SetUpGear:
	extends Deed
	const EVERY := 8.0
	const MOVES := 24.0
	const BATTERIES := "batteries"
	## In front of the shelves.
	const SHELF := 276.0

	func _init() -> void:
		words = "sets up a camera or a sensor"
		gets_in = true # with their keys, see Duty.lock_of
		lasts = 300.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var duty := life as Duty
		var gear := life.game.alife.watch_gear
		if duty == null or not one is Officer or life.home_path() != Building.place(Police.post()) or life.game.alife.ascent.has_begun():
			return {}
		var kind := DeedsOfGear.carried(one)
		if kind:
			var to := gear.free_spot(one, kind)
			return _at(to, "sets up", 1.2) if to else {place = WatchGear.room(), x = WatchGear.CASE_AT, worth = 0.9, does = "stores"}
		if duty.engine != "runs" or one.mind.is_afraid() or _is_taken(life) or not life.game.building.has_power(WatchGear.room()):
			return {}
		if life.is_due("set_gear", EVERY):
			var spot := gear.next(one)
			if spot:
				return {place = WatchGear.room(), x = WatchGear.CASE_AT, worth = 0.7, does = "fetches", kind = WatchGear.SPOTS[spot][0]}
		var empty := gear.empty_ones()
		if empty:
			if BATTERIES in one.pack:
				return _at(empty[0], "changes", 0.7)
			if life.game.alife.quartermaster.count(BATTERIES) > 0:
				return {place = life.store_path(), x = SHELF, worth = 0.6, does = "takes batteries"}
		if life.is_due("move_gear", MOVES):
			var move := gear.to_move(one)
			if move:
				return _at(move[0], "takes down", 0.65)
		return {}

	func _at(spot: String, does: String, much: float) -> Dictionary:
		var about: Array = WatchGear.SPOTS[spot]
		return {place = Building.place(about[1]), x = about[2] - Deed.ARM / 2.0, worth = much, does = does, spot = spot}

	func _is_taken(life: Living) -> bool:
		return life.game.alife.bands.any(func(other: Band) -> bool: return other != life.band and other.living is Duty and (other.living.job.get("deed", "") == "set_gear" or other.members.any(func(who: Folk) -> bool: return who is Officer and DeedsOfGear.carried(who) != "")))

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = 1.0
		var takes := FITS if job.does == "sets up" else TAKES
		if not job.has("said"):
			job.said = true
			if job.does == "sets up":
				one.say(GearTalk.SETS_UP.pick_random(), "", 0.0)
		if busy(life, one, job, delta, DeedsOfGear.pose_for(DeedsOfGear.carried(one)) if job.does == "sets up" else "low", "screw", 2.6, 0.08) < takes:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var gear := life.game.alife.watch_gear
		match job.does:
			"fetches":
				if DeedsOfGear.takes_out(life, one, job.kind):
					return
				life.did("set_gear")
			"stores":
				if gear.put_back(DeedsOfGear.carried(one)):
					one.loses(DeedsOfGear.carried(one))
			"takes down":
				life.did("move_gear")
				if gear.take_down(job.spot):
					one.gets(WatchGear.SPOTS[job.spot][0])
			"takes batteries":
				if life.game.alife.quartermaster.take_out(BATTERIES):
					one.gets(BATTERIES)
			"changes":
				if gear.at_spot(job.spot) != [] and one.loses(BATTERIES):
					life.game.gadgets.fill_up(gear.at_spot(job.spot)[1])
					one.say(GearTalk.NEW_BATTERIES.pick_random(), "", 0.0)
			"sets up":
				if gear.at_spot(job.spot).is_empty() and one.loses(WatchGear.SPOTS[job.spot][0]):
					gear.set_up(job.spot)
				for other: Band in life.game.alife.bands: # one of them is enough for a while
					if other.living is Duty:
						other.living.did("set_gear")


## Once a day somebody they took in is asked to put one up in a hall of the floor.
class AskToSetUp:
	extends DeedsOfPolice.AskHelp
	const ONCE_A_DAY := 22.0

	func _init() -> void:
		super()
		words = "asks somebody to set up a camera"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or one.place != life.home_path() or not life.is_due("ask_gear", ONCE_A_DAY) or life.game.alife.ascent.has_begun():
			return {}
		if (life as Duty).engine != "runs" or life.game.alife.watch_gear.next(one, true) == "":
			return {}
		for who: Civilian in life.game.alife.custody.guests():
			if may_ask_for_it(life, who) and Building.home_of(Building.short(who.place)) == life.band.home: # whoever lives there is easy to find
				return {place = who.place, x = who.x - signf(who.x - one.x) * (NEAR - 10.0), worth = 0.85, who = who.id_of()}
		return {}

	static func may_ask_for_it(life: Living, who: Civilian) -> bool:
		return who.living() != null and Living.WAYS[who.living().way].get("guest", false) and who.is_fit() and who.is_awake() and not who.is_talking() and not who.is_chatting() and not life.game.alife.custody.has(who) and not who.memory.has("sets_gear")

	func may_be_asked(life: Living, who: Civilian) -> bool:
		return may_ask_for_it(life, who)

	func words_for(yes: bool) -> Array:
		return [GearTalk.ASKS.pick_random(), (GearTalk.WILL if yes else GearTalk.WONT).pick_random(), (GearTalk.THANKS if yes else GearTalk.NO_HARM).pick_random()]

	func says_yes(life: Living, one: Civilian, who: Civilian) -> bool:
		var spot := life.game.alife.watch_gear.next(one, true)
		var yes := spot != "" and randf() < 0.65 + (who.mind.nerve() - 0.5) * 0.5 + who.mind.opinions.of(one.id_of()) / 250.0 - 0.4 * float(who.mind.is_afraid())
		if yes and DeedsOfGear.takes_out(life, who, WatchGear.SPOTS[spot][0]):
			who.memory.sets_gear = spot
			who.living().stop()
		return yes

	## None of them asks again before tomorrow.
	func has_asked(life: Living) -> void:
		for other: Band in life.game.alife.bands:
			if other.living is Duty:
				other.living.did("ask_gear")

## Whoever said yes goes there, sets it up and comes back.
class DoesIt:
	extends Deed

	func _init() -> void:
		words = "sets up a camera for the police"
		lasts = 300.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var spot: String = one.memory.get("sets_gear", "")
		if spot == "":
			return {}
		if DeedsOfGear.carried(one) == "":
			one.memory.erase("sets_gear")
			return {}
		if one.mind.is_afraid() or not life.game.alife.watch_gear.at_spot(spot).is_empty(): # back to them with it
			return {place = life.home_path(), x = WatchGear.HANDED_IN_AT, worth = 0.9, spot = "", kind = DeedsOfGear.carried(one)}
		return {place = Building.place(WatchGear.SPOTS[spot][1]), x = WatchGear.SPOTS[spot][2] - Deed.ARM / 2.0, worth = 1.3, spot = spot, kind = WatchGear.SPOTS[spot][0]}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = 1.0
		if busy(life, one, job, delta, DeedsOfGear.pose_for(job.kind), "screw", 2.6, 0.1) < (FITS * 1.5 if job.spot else 1.5):
			return false
		at_once(life, one, job)
		one.say(GearTalk.STANDS.pick_random() if job.spot else GearTalk.BRINGS_BACK.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var gear := life.game.alife.watch_gear
		one.memory.erase("sets_gear")
		if not one.loses(job.kind):
			return
		if job.spot:
			gear.set_up(job.spot)
		else:
			gear.put_back(job.kind)


## Whoever runs the base pins on the map in the office where it was, so that everybody can read it. See SightingMap.
class PinTheMap:
	extends Deed
	const EVERY := 2.0
	const EACH := 3.0

	func _init() -> void:
		words = "marks sightings on the map"
		goes_out = false

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or not life.game.alife.quartermaster.is_head(one) or life.home_path() != Building.place(Police.post()) or not life.is_due("pin_map", EVERY) or not life.game.building.has_power(life.home_path()):
			return {}
		var many := life.game.alife.watch_gear.unpinned(one).size()
		return {place = life.home_path(), x = Building.NYPD.map.at, worth = 0.66, takes = minf(4.0 + EACH * many, 20.0)} if many else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search") < job.takes:
			return false
		at_once(life, one, job)
		one.say(GearTalk.PINS.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.did("pin_map")
		life.game.alife.watch_gear.pin_all(one)
		for node in life.game.place_called(life.home_path()).get_children():
			if node is SightingMap:
				node.queue_redraw()
