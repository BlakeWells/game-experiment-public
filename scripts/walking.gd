class_name Walking
extends RefCounted
## How people find their way: on foot through halls, stairs and doors, not through the ventilation. A locked door, a
## chain or a barricade stops them unless it is their own. They only turn round when they stand in front of it: nobody knows
## that a door is shut before they have tried it.

const DOOR_COSTS := 60.0
const STAIRS_COST := 200.0
## Among the `keys`: they take the elevator where it runs, because somebody they follow does.
const LIFT := "lift"


## The ways to take from where somebody is, one after the other, or [] when there is none. `keys` are the rooms they can
## open, `avoids` makes places dearer, in pixels. `who` goes round what they know is dangerous, if there is a way round it.
static func find(game: Game, from: String, from_x: float, to: String, to_x: float, keys: Array = [], avoids := {}, who: Object = null) -> Array:
	var building := game.building
	var spots := [[0.0, from, from_x, []]]
	var done := {}
	var through: Variant = null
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
		if here == to and shut_between(game, here, spot[2], to_x, who) == null:
			if who == null or game.dangers.costs(who, here, spot[2], to_x) == 0.0:
				return spot[3]
			if through == null:
				through = spot[3]
		for way: Array in building.ways(here) + building.back_ways(here, keys):
			if done.has("%s %d" % [way[0], way[2]]): # it would only be passed over
				continue
			if not _is_for_feet(game, way, here, to, keys, who) or shut_between(game, here, spot[2], way[1], who) != null:
				continue
			if way[3] == Building.Way.DOOR and way[0] == to and not can_open(game, Building.short(to), keys):
				continue
			var cost: float = spot[0] + absf(spot[2] - way[1]) + 40.0 + avoids.get(way[0], 0.0) + LowGap.costs(game, here, spot[2], way[1])
			cost += game.dangers.costs(who, here, spot[2], way[1]) if who else 0.0
			cost += DOOR_COSTS if way[3] == Building.Way.DOOR else (STAIRS_COST if way[3] == Building.Way.STAIRS else 0.0)
			spots.append([cost, way[0], way[2], spot[3] + [way]])
	return through if through != null else []


static func _is_for_feet(game: Game, way: Array, here: String, to: String, keys: Array, who: Object = null) -> bool:
	match way[3]:
		Building.Way.VENT, Building.Way.RISER: return false
		Building.Way.STAIRS:
			if Building.is_shaft(here, way[0]):
				return LIFT in keys and not Building.has_no_shaft(game.building.floor_of(way[0])) and not Building.has_no_shaft(game.building.floor_of(here)) and game.building.is_lift_done() and game.building.moves_lift(game.building.floor_of(here)) and game.building.moves_lift(game.building.floor_of(way[0]))
			return (not game.building._is_chained(way, here) or VanceFamily.gets_past(game, who, here, way[0])) and (way[0] == to or not Building.is_outside(way[0]))
		Building.Way.DOOR: # nobody walks through one flat to get to the next
			return game.building.is_hall(way[0]) or way[0] == to or Building.place(Building.home_of(Building.short(to))) == way[0]
		Building.Way.INSIDE:
			return not Building.is_outside(way[0]) and (not Building.CLOSETS.has(Building.short(way[0])) or way[0] == to and game.alife.orders.goes_into(who, way[0])) and not game.building.keeps_out(way[0], keys)
	return true


static func can_open(game: Game, room: String, keys: Array) -> bool:
	return room in keys or not game.is_locked(Building.home_of(room))


## The first thing between two spots that they cannot open, or null. In a place that nobody has built yet they see none.
## `who` may be one of those who squeeze through the furniture on the stairs.
static func shut_between(game: Game, place: String, from: float, to: float, who: Object = null) -> SideDoor:
	if not game.is_loaded(place):
		return null
	for node: SideDoor in game.place_called(place).side_doors():
		if (node.position.x - from) * (node.position.x - to) < 0.0 and is_shut(node) and not (node is StairHeap and who is Runaway):
			return node
	return null


static func is_shut(door: SideDoor) -> bool:
	return door.is_blocking() and (door.locked or door.bolted or door.stops_mimics())


## Opens what is only closed, right in front of them. True when something was in the way.
static func open_ahead(game: Game, place: String, x: float, side: float) -> bool:
	for node: SideDoor in game.place_called(place).side_doors():
		if node.is_blocking() and not node is LowGap and not is_shut(node):
			var gap: float = (node.position.x + node.wall_width / 2.0 - x) * side
			if gap > -4.0 and gap < SideDoor.CLEARANCE + 14.0:
				node.is_open = true
				if not node.is_inside_tree():
					node.amount = 1.0
				game.sounds.play_from(place, node.opening_sound(), game, x, 0.4)
				return true
	return false
