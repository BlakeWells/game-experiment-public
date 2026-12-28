class_name EscapeWay
extends RefCounted
## What stands between people and the next floor, and how long it takes them to get it out of the way with their bare hands
## (see DeedsOfEscape.OpenWay). They have no keys, so it takes hours without tools (Toolbox), everybody around hears it, and whoever comes
## along can go on with it. What has been done so far is kept in Building.worked. Once it is open it stays open.

## What a toolbox makes short work of.
const YIELDS := ["chained", "exit_shut", "floor_22_shut", "Shutter", "SecurityGate", "Gate"]
## Hours for one of them, by what it is. The furniture on the stairs has its own count, see Building.clear_barricade and clear_post.
const TAKES := {"chained": 2.0, "exit_shut": 2.0, "roof_open": 3.0, "hook_up": 0.5, "Shutter": 0.6, "SecurityGate": 1.5, "Gate": 1.5, "Blockade": 1.5}
## These are true once they are open, the others as long as they are shut.
const OPENS := ["hook_up", "roof_open"]
## What the building calls it, the places on both sides, and where one stands to work on it.
const ON_STAIRS := [
	{what = "chained", sides = {"stairs_25": 292.0, "stairs_26": 826.0}},
	{what = "exit_shut", sides = {"hall_24_south": 718.0, "stairs_low": 480.0}},
	{what = "barricade_shut", sides = {"stairs_23": 650.0, "stairs_22": 236.0}},
	{what = "post_shut", sides = {"stairs_21": 650.0, "stairs_20": 236.0}},
	{what = "floor_22_shut", sides = {"stairs_22": 440.0, "hall_22_south": 818.0}},
	{what = "hook_up", sides = {"stairs_26": 178.0}},
	{what = "roof_open", sides = {"roof_access": 760.0}},
]
const CALLED := {"chained": "the chained gate to floor 26", "exit_shut": "the exit door", "barricade_shut": "the furniture between 23 and 22", "post_shut": "the furniture between 21 and 20", "floor_22_shut": "the door to floor 22",
	"hook_up": "the way up to the construction site", "roof_open": "the steel door to the roof", "Shutter": "a shutter", "SecurityGate": "a security gate", "Gate": "a gate", "Blockade": "a blocked hall"}
const POSES := {"hook_up": ["beat", "cloth", 2.0, 0.3], "barricade_shut": ["hauls", "drag", 4.0, 0.5], "post_shut": ["hauls", "drag", 4.0, 0.5], "Blockade": ["beat", "bang", 2.4, 0.6], "Shutter": ["low", "cord", 2.8, 0.5], "": ["kick", "kick", 2.2, 0.7]}
## An hour of work looks as long as so much of a walk, so they rather go round.
const HOUR := 4000.0


## The hall of a floor where the stairs come out, and where in it, or [].
static func landing(number: int) -> Array:
	for flight: Array in Building.STAIRS:
		if flight[2] == "stairs_%d" % number and flight[0].begins_with("hall_%d_" % number):
			return [Building.place(flight[0]), flight[1]]
	return []


## The first thing in the way there that somebody could open: {what, place, x, at}, or {} when the way is free or hopeless.
static func first_block(game: Game, from: String, from_x: float, to: String, to_x: float, who: Object = null) -> Dictionary:
	var spots := [[0.0, from, from_x, {}]]
	var done := {}
	while not spots.is_empty():
		var nearest := 0
		for i in spots.size():
			if spots[i][0] < spots[nearest][0]:
				nearest = i
		var spot: Array = spots.pop_at(nearest)
		var here: String = spot[1]
		var key := "%s %d" % [here, spot[2]]
		if done.has(key):
			continue
		done[key] = true
		if here == to:
			var last := _inside(game, here, spot[2], to_x)
			if not last.has("never"):
				return spot[3] if spot[3] else last
		for way: Array in game.building.ways(here):
			if not _is_for_feet(way, here, to) or Building.is_shaft(here, way[0]):
				continue
			var cost: float = spot[0] + absf(spot[2] - way[1]) + 100.0
			var block := _inside(game, here, spot[2], way[1])
			if block.has("never"):
				continue
			cost += block.get("hours", 0.0) * HOUR
			if way[3] == Building.Way.STAIRS and game.building._is_chained(way, here) and not VanceFamily.gets_past(game, who, here, way[0]):
				var shut := _on_stairs(game, here, way[0])
				if shut.is_empty():
					continue
				cost += shut.hours * HOUR
				block = block if block else shut
			spots.append([cost, way[0], way[2], spot[3] if spot[3] else block])
	return {}


static func _is_for_feet(way: Array, here: String, to: String) -> bool:
	match way[3]:
		Building.Way.CORNER: return true
		Building.Way.STAIRS: return way[0] == to or not Building.is_outside(way[0]) and not Building.is_outside(here)
		Building.Way.DOOR: return way[0] == to or Building.short(here).begins_with("apt_")
	return false


static func _on_stairs(game: Game, here: String, there: String) -> Dictionary:
	for one: Dictionary in ON_STAIRS:
		var from := Building.short(here)
		if not one.sides.has(from) or game.building.get(one.what) == (one.what in OPENS): # open by now
			continue
		if not (Building.short(there) == {"hook_up": "site_west", "roof_open": "roof"}[one.what] if one.what in OPENS else one.sides.has(Building.short(there))):
			continue
		return {what = one.what, place = here, x = one.sides[from], at = one.sides[from], hours = left(game, one.what, one.what)}
	return {}


static func _inside(game: Game, place: String, from: float, to: float) -> Dictionary:
	var door := Walking.shut_between(game, place, from, to)
	if door == null:
		return {}
	var what := kind_of(door)
	if what == "":
		return {never = true}
	if ON_STAIRS.any(func(one: Dictionary) -> bool: return one.what == what): # the thing itself, on one side of the flight
		var at: float = ON_STAIRS.filter(func(one: Dictionary) -> bool: return one.what == what)[0].sides[Building.short(place)]
		return {what = what, place = place, x = at, at = door.position.x, hours = left(game, what, what)}
	var away := signf(from - door.position.x)
	return {what = what, place = place, x = door.position.x + door.wall_width / 2.0 + away * 34.0, at = door.position.x, node = str(door.name), hours = left(game, what, "%s %s" % [Building.short(place), door.name])}


static func kind_of(door: SideDoor) -> String:
	if door is StairHeap:
		return "barricade_shut" if (door as StairHeap).is_small else "post_shut"
	if door is StairGate:
		return "chained" if (door as StairGate).clears == "chained" else ""
	if door is Blockade:
		return "Blockade" if (door as Blockade).minutes <= Breach.TOO_MUCH else ""
	return "Shutter" if door is Shutter else ("SecurityGate" if door is SecurityGate else ("Gate" if door is Gate else ""))


static func key_of(block: Dictionary) -> String:
	return "%s %s" % [Building.short(block.place), block.node] if block.has("node") else block.what


## For the log.
static func words_of(block: Dictionary) -> String:
	return CALLED.get(block.what, "the way")


static func left(game: Game, what: String, key: String) -> float:
	var building := game.building
	match what:
		"barricade_shut": return Building.BARRICADE_TAKES - building.barricade_work
		"post_shut": return Building.POST_TAKES - building.post_work
		"exit_shut":
			if building.has_power(Building.place("hall_24_south")): # the lock lets go by itself
				return 0.02
		"floor_22_shut": return TAKES.exit_shut - building.worked.get(key, 0.0)
	return maxf(0.0, TAKES[what] - building.worked.get(key, 0.0))


## How much of the work on it is done, from 0 to 1.
static func done(game: Game, block: Dictionary) -> float:
	var all: float = {"barricade_shut": Building.BARRICADE_TAKES, "post_shut": Building.POST_TAKES, "floor_22_shut": TAKES.exit_shut}.get(block.what, TAKES.get(block.what, 1.0))
	return 1.0 - left(game, block.what, key_of(block)) / all


## Somebody has worked on it for so many hours. True once it is open.
static func work_on(game: Game, block: Dictionary, hours: float) -> bool:
	var building := game.building
	match block.what:
		"barricade_shut": return building.clear_barricade(hours)
		"post_shut": return building.clear_post(hours)
	var key := key_of(block)
	building.worked[key] = building.worked.get(key, 0.0) + hours
	if left(game, block.what, key) > 0.03:
		return false
	building.worked.erase(key)
	_open(game, block)
	return true


static func _open(game: Game, block: Dictionary) -> void:
	var building := game.building
	match block.what:
		"chained": game.squad._cut_chain()
		"exit_shut":
			building.exit_shut = false
			game.sounds.play_from(block.place, "locked", game, block.x, 0.6)
		"floor_22_shut": building.open_floor_22()
		"roof_open":
			for door: RoofDoor in game.place_called(block.place).find_children("*", "RoofDoor", true, false):
				door.open_up(true)
			building.roof_open = true
			game.sounds.play_from(block.place, "door_breaks", game, block.x, 0.8)
		"hook_up":
			building.hook_up = true
			game.sounds.play_from(block.place, "cloth", game, block.x, 0.5)
		_:
			var door := game.place_called(block.place).get_node_or_null(block.node) as SideDoor
			if door == null:
				return
			door.locked = false
			door.bolted = false
			door.is_open = true
			if door is Blockade:
				door.break_open()
			if not door.is_inside_tree():
				door.amount = 1.0
			game.sounds.play_from(block.place, "bang", game, block.x, 0.7)


## Whether it is open by now, whoever did it.
static func is_open(game: Game, block: Dictionary) -> bool:
	if block.has("node"):
		var door := game.place_called(block.place).get_node_or_null(block.node) as SideDoor
		return door == null or not Walking.is_shut(door)
	return game.building.get(block.what) == (block.what in OPENS)
