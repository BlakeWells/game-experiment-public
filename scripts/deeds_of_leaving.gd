class_name DeedsOfLeaving
extends RefCounted
## They were told to go, and they go: see KeepOut and Threat. Both come before everything else, see Living.choose.
## `who` in their job keeps them from stopping for a chat or a noise.


## Out of there, to the nearest place they may be in.
class Leave:
	extends Deed
	const STANDS := 3.0

	func _init() -> void:
		words = "leaves"
		speed = Person.HURRIES
		goes_anywhere = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not one.mind.keep_out.bars(one.place):
			return {}
		var to := way_out(life, one)
		return {place = to[0], x = to[1], worth = 4.0, who = ""} if to else {}

	## [place, x], or [] when they are locked in with whoever wants them gone. The own flat first, if it is somewhere else.
	static func way_out(life: Living, one: Civilian) -> Array:
		if life.band.home and not one.mind.keep_out.bars(life.home_path()) and life.band.is_way_to(life.home_path(), life.band.spot_at_home(one)):
			return [life.home_path(), life.band.spot_at_home(one)]
		var building := life.game.building
		var here := building.floor_of(one.place)
		var halls := []
		for number: int in Building.HALLS:
			for hall: String in Building.HALLS[number]:
				if not one.mind.keep_out.bars(Building.place(hall)):
					halls.append([absi(number - here) + randf() * 0.5, Building.place(hall)])
		halls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for hall: Array in halls:
			var x := building.width(hall[1]) * randf_range(0.3, 0.7)
			if life.band.is_way_to(hall[1], x):
				return [hall[1], x]
		return []

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > STANDS


## Their things first, as whoever sent them away allowed. What they cannot carry any more stays behind.
class Pack:
	extends Deed
	const TAKES := 9.0

	func _init() -> void:
		words = "packs to leave"
		speed = Person.HURRIES
		goes_anywhere = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.packs or life.band.home == "":
			return {}
		var drawer := life.store()
		var home := life.store_path() if drawer else life.home_path()
		var x: float = drawer.position.x if drawer else life.band.spot_at_home(one)
		if not life.band.is_way_to(home, x):
			life.lose_home()
			return {}
		return {place = home, x = x, worth = 4.5, who = ""}

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		return job.get("busy", 0.0) / TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.4, 0.3) < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		(Deeds.of("fetch") as DeedsOfHome.Fetch).at_once(life, one, job, true)
		life.take_down_at_once()
		life.lose_home()
