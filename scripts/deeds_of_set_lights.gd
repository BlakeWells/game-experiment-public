class_name DeedsOfSetLights
extends RefCounted
## What residents do with battery lights, see SetLights. In the dark at home they switch one on, give it new batteries or set up
## one of their own, and once there is power again they save it. An alarm goes behind the front door. What stands in a flat that is
## no longer theirs they fetch. Before they sleep they switch it off, see DeedsOfCandles.LightsOut.

## Where an alarm stands, seen from the front door.
const BEHIND_DOOR := 110.0
## Where hands put a light on the wall, and how far from themselves they look for a free spot.
const ON_WALL := 196.0
const SPOTS := [24.0, -24.0, 60.0, -60.0, 100.0, -100.0, 150.0, -150.0]


static func can_get_to(game: Game, one: Soldier, x: float) -> bool:
	return Walking.shut_between(game, one.place, one.x, x) == null


## Where they put it: [middle, whether on the wall], or [] when there is no room.
static func spot_for(game: Game, one: Soldier, id: String, around: float) -> Array:
	var level := game.place_called(one.place)
	var wide := Gadgets.picture(id).get_size()
	var where: String = SetLights.ALL[id].where
	for off: float in SPOTS:
		var x := roundf(around + off)
		if x < level.walk_from + wide.x / 2.0 or x > level.walk_to - wide.x / 2.0 or level.is_on_stairs(x) or not can_get_to(game, one, x):
			continue
		if game.set_lights.all(one.place).any(func(found: Array) -> bool: return absf(SetLights.middle_of(found[1]) - x) < wide.x / 2.0 + 24.0):
			continue
		if where != "floor" and id != SetLights.WARNER and [-0.5, 0.0, 0.5].all(func(part: float) -> bool: return Gadgets.trouble_on_wall(level, Vector2(x + wide.x * part, ON_WALL)) == ""):
			return [x, id != "lantern"]
		if where != "wall":
			return [x, false]
	return []


## Puts one that they had with them there and returns its row, see SetLights.
static func put(game: Game, one: Soldier, item: Item, spot: Array) -> Array:
	var level := game.place_called(one.place)
	var wide := Gadgets.picture(item.id).get_size()
	var ground: float = (Gadgets.FOOT if item.id == "work_light" else Stash.FLOOR) - level.height_at(spot[0])
	var y: float = ON_WALL - level.height_at(spot[0]) - roundf(wide.y / 2.0) if spot[1] else ground - wide.y
	var row := SetLights.row_of(item, Vector2(spot[0] - floorf(wide.x / 2.0), y), 1.0, one.id_of())
	game.set_lights.add(one.place, row)
	return row


## The nearest that stands where they are and is like that, or [].
static func nearest(life: Living, one: Civilian, wanted: Callable) -> Array:
	var best := []
	for found: Array in life.game.set_lights.all(one.place):
		var x := SetLights.middle_of(found[1])
		if wanted.call(found[1][4]) and can_get_to(life.game, one, x) and (best.is_empty() or absf(x - one.x) < absf(SetLights.middle_of(best) - one.x)):
			best = found[1]
	return best


class SetUp:
	extends Deed
	const TAKES := 2.2
	const REFILLS := 3.0

	func _init() -> void:
		words = "sees to a battery light"
		goes_out = false
		lasts = 40.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.place != life.home_path() or life.game.place_called(one.place).low:
			return {}
		var alarm := _alarm(life, one)
		if alarm:
			return alarm
		if not DeedsOfCandles.is_dark_at_home(life, one):
			if not life.game.building.has_power(one.place) or not life.game.building.is_bright(one.place):
				return {}
			var wasted := DeedsOfSetLights.nearest(life, one, func(about: Dictionary) -> bool: return about.id != SetLights.WARNER and SetLights.is_lit(about))
			return _at(one, wasted, "off", 0.5) if wasted else {}
		if DeedsOfLight.SeeToLight.dark_switch(life, one) and DeedsOfLight.SeeToLight._dares(life, one): # the lamp on the ceiling costs nothing
			return {}
		var ready := DeedsOfSetLights.nearest(life, one, func(about: Dictionary) -> bool: return about.id != SetLights.WARNER and not about.on and about.charge > 0.0)
		if ready:
			return _at(one, ready, "on", 1.1)
		if "batteries" in one.pack:
			var empty := DeedsOfSetLights.nearest(life, one, func(about: Dictionary) -> bool: return not SetLights.is_lit(about) and about.charge <= 0.0)
			if empty:
				return _at(one, empty, "fill", 1.1)
		var code := SetLights.in_pack(one.pack, func(id: String) -> bool: return id != SetLights.WARNER)
		if code and Item.new(code).charge > 0.0:
			var spot := DeedsOfSetLights.spot_for(life.game, one, Item.new(code).id, one.x)
			if spot:
				return {place = one.place, x = spot[0], worth = 1.1, what = "place", code = code, spot = spot}
		return {}

	func _at(one: Civilian, row: Array, what: String, worth: float) -> Dictionary:
		return {place = one.place, x = SetLights.middle_of(row), worth = worth, what = what, row = row}

	## The lamp that wails, else a wire with cans, and one that lies there they hang up again.
	func _alarm(life: Living, one: Civilian) -> Dictionary:
		var wires := life.game.can_wires.all(one.place)
		for found: Array in wires:
			if not found[1][4].up and life.game.set_lights.wears_tag(found[1][4].by, one) and DeedsOfSetLights.can_get_to(life.game, one, CanWires.middle_of(found[1])):
				return {place = one.place, x = CanWires.middle_of(found[1]), worth = 0.8, what = "hang", row = found[1]}
		var code := SetLights.in_pack(one.pack, func(id: String) -> bool: return id == SetLights.WARNER)
		var door := life.game.place_called(one.place).get_node_or_null("ToHallway") as Node2D
		var middle := life.game.building.width(one.place) / 2.0
		if door and CanWires.ITEM in one.pack and wires.is_empty():
			return {place = one.place, x = door.position.x + BEHIND_DOOR * signf(middle - door.position.x), worth = 0.8, what = "wire", code = CanWires.ITEM}
		if code == "" or door == null or Item.new(code).charge <= 0.0:
			return {}
		var spot := DeedsOfSetLights.spot_for(life.game, one, SetLights.WARNER, door.position.x + BEHIND_DOOR * signf(middle - door.position.x))
		return {place = one.place, x = spot[0], worth = 0.8, what = "place", code = code, spot = spot} if spot else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var is_low: bool = not job.spot[1] if job.has("spot") else job.what == "wire" or job.row[2] > 230.0
		if busy(life, one, job, delta, "low" if is_low else "search") < (REFILLS if job.what == "fill" else TAKES):
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.what == "place":
			if not one.loses(job.code):
				return
			DeedsOfSetLights.put(life.game, one, Item.new(job.code), job.spot)
			var words_of_it := ["If that thing goes off, I'm awake.", "Anybody comes through that door, I'll know."] if job.code.begins_with(SetLights.WARNER) else ["That's better. I can see my hands.", "Batteries. Better than nothing.", "No flame. Nothing to burn down."]
			one.say(words_of_it.pick_random(), "set_light", 6.0)
		elif job.what == "wire":
			if one.loses(job.code):
				var level := life.game.place_called(one.place)
				var wide := Gadgets.picture(CanWires.ITEM).get_size()
				life.game.can_wires.add(one.place, CanWires.row_of(Vector2(roundf(job.x) - floorf(wide.x / 2.0), CanWires.FOOT - level.height_at(job.x) - wide.y), one.data.id))
				one.say(["Mind the wire.", "Cans on a wire. Old trick. Works.", "Nobody gets past that quietly."].pick_random(), "set_light", 6.0)
			life.game.sounds.play_from(job.place, "cloth", life.game, job.x, 0.3)
			return
		elif job.what == "hang":
			job.row[4].up = life.game.can_wires.all(job.place).any(func(found: Array) -> bool: return is_same(found[1], job.row))
			life.game.sounds.play_from(job.place, "cloth", life.game, job.x, 0.3)
			return
		elif not life.game.set_lights.all(job.place).any(func(found: Array) -> bool: return is_same(found[1], job.row)): # somebody took it
			return
		elif job.what == "fill":
			if one.loses("batteries"):
				SetLights.fill(job.row[4])
				SetLights.turn(job.row[4], true)
		else:
			SetLights.turn(job.row[4], job.what == "on")
		life.game.sounds.play_from(job.place, "switch", life.game, job.x, 0.3)


## Theirs, in a flat where they live no longer.
class TakeAlong:
	extends Deed
	const TAKES := 2.0
	const TOO_SCARED := 0.5

	func _init() -> void:
		words = "fetches a battery light"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.band.home == "":
			return {}
		var ours := life.own().map(func(each: Civilian) -> String: return each.data.id)
		var game := life.game
		for found: Array in game.set_lights.all():
			var about: Dictionary = found[1][4]
			var is_ours: bool = about.by in ours or life is Duty and game.alife.person(about.by) is Officer
			# officers need theirs out there, so at the base they put one away as soon as the lamps burn
			if not is_ours or found[0] == life.home_path() and not (life is Duty and about.id == "work_light" and not about.on and game.building.is_bright(found[0])):
				continue
			if one.mind.fears(found[0]) < TOO_SCARED and not game.work_lights.is_needed(found[0], found[1]):
				return {place = found[0], x = SetLights.middle_of(found[1]), worth = 0.55, row = found[1]}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "low" if job.row[2] > 230.0 else "search") < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if life.game.set_lights.all(job.place).any(func(found: Array) -> bool: return is_same(found[1], job.row)):
			one.gets(life.game.set_lights.remove(job.place, job.row).code())
			life.game.sounds.play_from(job.place, "soft", life.game, job.x, 0.3)
