class_name DeedsOfWashing
extends RefCounted
## What whoever lives at the base of the police does up in its washroom: officers, and the people they took in.

const ROOM := "wash_20"


## The name of the Shower or the Toilet behind whose curtain or door somebody is right now, or "". Nobody sees them in there (see Folk.show_himself).
static func stall_of(one: Folk) -> String:
	if not one is Civilian: # soldiers and others without a life of their own never shower there
		return ""
	var life := (one as Civilian).living()
	if life == null or not life.job.get("deed", "") in ["wash", "toilet"] or life.job.get("washes", "") != one.id_of() or one.place != life.job.place:
		return ""
	return life.job.stall


## Whether they live there and nothing is urgent.
static func _may_go(life: Living, one: Civilian) -> bool:
	if life.home_path() != Building.place(Police.post()) or not (one is Officer or life.is_guest()) or one.mind.sure_of(Mind.IT) > 0.3 or not Building.short(one.place) in Building.storeys(Police.post()):
		return false
	return not life.game.alife.ascent.has_begun() and not (life is Duty and (life as Duty).engine_comes_first())


## A shower about once a day, when nothing is urgent and there is pressure in the pipes. The water can be heard, so nobody does it who
## is afraid.
class Wash:
	extends Deed
	const EVERY := 22.0
	## Seconds under the water. Nobody gets more than three minutes.
	const TAKES := 10.0
	const LOUD := 0.2
	const SANITY := 0.12

	func _init() -> void:
		words = "takes a shower"
		goes_out = false
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.game.has_water() or not life.is_due("wash " + one.id_of(), EVERY) or one.mind.is_afraid() or not DeedsOfWashing._may_go(life, one):
			return {}
		var place := Building.place(ROOM)
		var free := life.game.place_called(place).get_children().filter(func(node: Node) -> bool: return node is Shower and node.curtained and node.washes_here(life.game) == null)
		if free.is_empty():
			return {}
		var stall: Shower = free.pick_random()
		return {place = place, x = stall.position.x, worth = 0.45, stall = str(stall.name)}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not life.game.has_water():
			return true
		if not job.has("washes"):
			if not step(life, one, job.x, delta):
				return false
			job.washes = one.id_of()
			one.start(Soldier.Does.STANDS)
		var before: float = job.get("busy", 0.0)
		job.busy = before + delta
		if floorf(before / 2.0) != floorf(job.busy / 2.0):
			life.be_loud(one, LOUD)
		if job.busy < TAKES:
			return false
		_is_clean(life, one)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		_is_clean(life, one)

	func _is_clean(life: Living, one: Civilian) -> void:
		life.did("wash " + one.id_of())
		one.needs.take({"sanity": SANITY})


## A few times a day, with the door of the stall shut, and then to the sink. Without water it still has to do.
class UseToilet:
	extends Deed
	const EVERY := 9.0
	const TAKES := 9.0
	const WASHES_HANDS := 3.0
	const LOUD := 0.15

	func _init() -> void:
		words = "goes to the toilet"
		goes_out = false
		lasts = 90.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("toilet " + one.id_of(), EVERY) or not DeedsOfWashing._may_go(life, one):
			return {}
		var place := Building.place(ROOM)
		var inside := life.game.place_called(place).get_children()
		var free := inside.filter(func(node: Node) -> bool: return node is Toilet and node.has_door and node.who_is_in(life.game) == null)
		if free.is_empty():
			return {}
		var stall: Toilet = free.pick_random()
		var sinks := inside.filter(func(node: Node) -> bool: return node is Faucet)
		return {place = place, x = stall.position.x, worth = 0.5, stall = str(stall.name), sink = sinks.pick_random().position.x if sinks else NAN}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("done"):
			if not job.has("washes"):
				if not step(life, one, job.x, delta):
					return false
				job.washes = one.id_of()
				one.start(Soldier.Does.STANDS)
			job.busy = job.get("busy", 0.0) + delta
			if job.busy < TAKES:
				return false
			job.erase("washes")
			job.done = true
			job.busy = 0.0
			at_once(life, one, job)
			if life.game.has_water():
				life.be_loud(one, LOUD)
		if not life.game.has_water() or is_nan(job.sink):
			return true
		return step(life, one, job.sink, delta) and busy(life, one, job, delta, "search") >= WASHES_HANDS

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.did("toilet " + one.id_of())
