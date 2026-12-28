class_name DeedsOfLocks
extends RefCounted
## Locks that people work on with a pick. A pick is good for one lock, or for one mistake, and two pieces of metal make another.


## The door between the stairs and floor 22, see FloorDoor. Officers want it open once it is on their way up. Residents only try
## it when they are curious enough.
class PickFloorDoor:
	extends Deed
	const WHERE := "stairs_22"
	const AT := 440.0
	const METAL := 2
	## Seconds to bend a pick, and to work on the lock with it. How often that does it, for somebody of average patience.
	const BENDS := 9.0
	const PICKS := 16.0
	const DOES_IT := 0.6
	## Hours until somebody tries again who has nothing left to try it with.
	const AGAIN := 8.0
	const CURIOUS := 0.55

	func _init() -> void:
		by_light = true
		words = "picks the lock of floor 22"
		lasts = 200.0

	static func is_shut(game: Game) -> bool:
		return game.building.floor_22_shut and not game.building.live.get(22, false)

	## Whether officers have to get through there next.
	static func is_on_the_way(life: Living) -> bool:
		var up := life.game.alife.ascent
		return is_shut(life.game) and life is Duty and up.has_begun() and not up.has_joined and not up.route.is_there() and up.route.next_floor() == 22 and up.route.floor_now < 22

	static func can_try(one: Civilian) -> bool:
		return "lockpick" in one.pack or one.pack.count("scrap_metal") >= METAL

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not is_shut(life.game) or not can_try(one):
			return {}
		var to := {place = Building.place(WHERE), x = AT}
		if life is Duty:
			if not is_on_the_way(life) or not life.game.alife.ascent.route.has_rested(life.now()):
				return {}
			to.worth = 1.1
			return to
		if one.data.curious < CURIOUS or life.is_afraid() or not life.is_due("pick_door", AGAIN) or absi(life.game.building.floor_of(one.place) - 22) > 2:
			return {}
		to.worth = 0.5 * nearness(life, one, to.place, AT)
		return to

	func done(_life: Living, one: Civilian, job: Dictionary) -> float:
		return job.get("busy", 0.0) / PICKS if "lockpick" in one.pack else -1.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not is_shut(life.game):
			return true
		if not "lockpick" in one.pack:
			if busy(life, one, job, delta, "low", "soft", 2.0, 0.2) < BENDS:
				return false
			job.busy = 0.0
			if not _makes_one(one):
				return true
			one.say(PICKED.made.pick_random(), "lock", 0.0)
			return false
		if busy(life, one, job, delta, "search", "pin_sets", 3.0, 0.2) < PICKS:
			return false
		job.busy = 0.0
		var opens := _tries(life, one)
		one.say(PICKED.open.pick_random() if opens else PICKED.broke.pick_random(), "lock", 0.0)
		return opens or not can_try(one)

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		while can_try(one):
			if "lockpick" in one.pack or _makes_one(one):
				if _tries(life, one):
					break
		life.did("pick_door")

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("pick_door")

	func _makes_one(one: Civilian) -> bool:
		if one.pack.count("scrap_metal") < METAL:
			return false
		for i in METAL:
			one.loses("scrap_metal")
		one.gets("lockpick")
		return true

	## The pick is gone either way.
	func _tries(life: Living, one: Civilian) -> bool:
		one.loses("lockpick")
		if randf() > DOES_IT:
			life.game.sounds.play_from(Building.place(WHERE), "locked", life.game, AT, 0.4)
			return false
		life.game.building.open_floor_22()
		return true

	const PICKED := {
		made = ["That should fit.", "Thin enough. Let's see.", "Not pretty. It only has to work once."],
		open = ["Got it. It's open.", "There. Last pin.", "That's it. It gives."],
		broke = ["Damn. It snapped.", "Broke off. I need another one.", "No. No, no. It's stuck in there."]}
