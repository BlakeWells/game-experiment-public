class_name DeedsOfLamps
extends RefCounted
## Officers and the light of their base: the lamps on the ceiling, and the three violet ones that they carry about (see UvLamps).


## Once there is power, whoever is at home switches on what is still dark. Unlike residents they do it at any hour, and fear does not
## keep them from it. The same goes for the halls of their floor in which they saw lamps that are off (Duty.unlit): at once where
## they stand, since they have just put the plug in there, and the others when nothing else is urgent.
class LightTheBase:
	extends DeedsOfLight.SeeToLight

	func _init() -> void:
		super()
		words = "switches the lights on"
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or life.home_path() == "":
			return {}
		if one.place in (life as Duty).halls():
			var near := job_at(one, dark_switch(life, one), 1.9)
			if near:
				return near
		var home := life.home_path()
		# Their base waits until somebody is on its floor: nobody turns away from a stranger two floors up to press a switch at home.
		var rooms := Building.storeys(Building.short(UvLamps.STORE)).map(Building.place) if home == Building.place(UvLamps.STORE) else [home]
		var is_near: bool = one.place in rooms or life.game.building.floor_of(one.place) == life.game.building.floor_of(home)
		for place: String in (rooms if is_near else []) + (life as Duty).unlit.keys():
			if not life.game.building.has_power(place):
				continue
			for node: Node in life.game.place_called(place).get_children():
				if node is LightSwitch and node.on_wall and node.leaves_dark():
					return {place = place, x = node.position.x, worth = 1.4 if place == home else 0.9, what = str(node.name)}
		return {}

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if life is Duty and job.place in (life as Duty).halls():
			(life as Duty)._mind_lamps(job.place)


## The violet lights. One officer at a time fetches one, carries it over and sets it up, and whoever was called away goes on with it
## later. They think about it again every MOVES hours, and only carry one elsewhere when they know a reason. Nothing before one
## of them knows what those are good for, see LightLore, and before the generator runs, since they burn on nothing else.
class SetUpLights:
	extends Deed
	const PICKS_UP := 4.0
	const MOVES := 12.0
	const LOUD := 0.12

	func _init() -> void:
		words = "sets up a UV light"
		lasts = 420.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var game := life.game
		var uv := game.uv_lamps
		if not life is Duty or life.home_path() != Building.place(UvLamps.STORE) or game.alife.ascent.has_begun():
			return {}
		var has := UvLamps.ITEM in one.pack
		if not has and not life.band.members.any(func(who: Folk) -> bool: return who.mind.knows_that("uv")): # to them it is an old lamp
			return {}
		if uv.by_me or (life as Duty).engine != "runs":
			return {place = life.home_path(), x = UvLamps.STORED_AT[0], worth = 1.0, does = "stores"} if has else {}
		if _is_taken(life):
			return {}
		if has:
			var spot := uv.free_spot(one)
			if spot == "":
				return {place = life.home_path(), x = UvLamps.STORED_AT[0], worth = 1.0, does = "stores"}
			return {place = Building.place(UvLamps.SPOTS[spot][0]), x = UvLamps.SPOTS[spot][1] - Deed.ARM / 2.0, worth = 1.3, does = "sets up", spot = spot}
		var begun := uv.unfinished()
		if begun:
			return {place = begun.place, x = begun.x - Deed.ARM / 2.0, worth = 1.1, does = "sets up"}
		var next := uv.spare(one, life.is_due("move_uv", MOVES))
		return {place = next.place, x = next.x - Deed.ARM / 2.0, worth = 0.95, does = "fetches"} if next else {}

	func _is_taken(life: Living) -> bool:
		return life.game.alife.bands.any(func(other: Band) -> bool: return other != life.band and other.living is Duty and (other.living.job.get("deed", "") in ["set_uv", "order_uv"] or other.members.any(func(who: Folk) -> bool: return who is Officer and UvLamps.ITEM in who.pack)))

	## The one that lies or stands there.
	func _here(life: Living, job: Dictionary) -> UvLamps.Light:
		for light: UvLamps.Light in life.game.uv_lamps.lights:
			if light.place == job.place and absf(light.x - job.x - Deed.ARM / 2.0) < 6.0 and not light.pinned:
				return light
		return null

	func done(life: Living, _one: Civilian, job: Dictionary) -> float:
		var light := _here(life, job) if job.does == "sets up" else null
		return light.done if light else -1.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var uv := life.game.uv_lamps
		if job.does != "sets up":
			if busy(life, one, job, delta, "low", "screw", 1.3, LOUD) < PICKS_UP:
				return false
			_hands_on(life, one, job)
			return true
		var light := _here(life, job)
		if light == null:
			if not one.loses(UvLamps.ITEM):
				return true
			light = uv.put(job.place, job.x + Deed.ARM / 2.0)
			one.say(PoliceTalk.SETS_LIGHT.pick_random(), "", 0.0)
		one.facing = 1.0
		busy(life, one, job, delta, "low", "screw", 5.0, LOUD)
		if not uv.go_on(light, delta / life.game.clock.seconds_per_hour):
			return false
		_stands(life, one)
		return true

	func _hands_on(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.does == "stores":
			if one.loses(UvLamps.ITEM):
				life.game.uv_lamps.put(job.place, job.x + 20.0 * life.game.uv_lamps.lights.size())
			return
		var light := _here(life, job)
		if light:
			life.game.uv_lamps.lift(light)
			one.gets(UvLamps.ITEM)

	func _stands(life: Living, one: Civilian) -> void:
		life.did("move_uv")
		one.say(PoliceTalk.LIGHT_STANDS.pick_random(), "", 0.0)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var uv := life.game.uv_lamps
		_hands_on(life, one, job)
		if job.does == "stores":
			return
		var light := _here(life, job) if job.does == "sets up" else null
		if light == null:
			var spot := uv.free_spot(one)
			if spot == "" or not one.loses(UvLamps.ITEM):
				return
			light = uv.put(Building.place(UvLamps.SPOTS[spot][0]), UvLamps.SPOTS[spot][1])
		uv.go_on(light, UvLamps.TAKES)
		life.did("move_uv")
