class_name Seats
extends RefCounted
## Where people settle down who are at rest: on the edge of a bed or a steel chair, else with the back against a wall or something
## heavy, on the floor or on their feet, and only then freely on the floor. Nobody sits on wooden chairs, armchairs and sofas: from
## the side that looked awkward. See Band.rests_at for who asks, and WaitLook for how it looks.
## Everybody keeps their spot until the furniture moves or they live somewhere else.

## By picture: [first and last place for the hips from its left edge, the row of the seat from its top, which way they face]. 0 is
## either way. A new steel chair needs a line here, else nobody ever sits on it. All beds of InBed.MATTRESS count too.
const ON := {"folding_chairs": [[17, 17, 36, 0], [58, 58, 36, 0], [105, 105, 36, 0]], "cell_bench": [[16, 140, 6, 0]], "pool_bench": [[14, 90, 18, 0]]}
## Nobody sits on the lower one of two beds: there is no room for the head.
const NO_SEAT := ["bunk_bed", "steel_bunk"]
## The ends of a bed where nobody sits: the pillow and the board.
const BED_ENDS := 46.0
## Heavy enough to lean on, and tall enough.
const LEANS := ["fridge", "fridge_lux", "wardrobe_old", "wardrobe_lux", "bookcase", "dresser", "file_cabinet", "washer", "server_rack", "kitchen",
	"kitchen_wood", "kitchen_white", "kitchen_green", "kitchen_lux", "kitchen_small", "island", "tool_shelf", "parts_shelf", "tv_stand"]
## From such a thing to the hips of whoever leans on it.
const BACK := 17.0
const GROUND := 302.0
## Higher than that the feet would hang in the air.
const HIGHEST := 42.0
## So far apart they are, and so far from doors they stay when they are on the floor.
const BESIDE := 50.0
const DOOR := 40.0
const LEGS := 62.0
## Above this row nobody can lean on it who stands.
const SHOULDERS := 205.0
## Somebody walks so much further for a seat than for a thing to lean on.
const RATHER := 700.0
## So near to it is on it.
const ON_IT := 5.0

var _game: Game
## By id: {place, x, how, high, side, node, at}. `how` is one of WaitLook.MOTIONS, `node` what they sit on.
var _has := {}


func _init(game: Game) -> void:
	_game = game


## Where they settle down there, as near to `near` as there is something: {x, how, high, side}.
func of(id: String, place: String, near: float) -> Dictionary:
	var mine: Dictionary = _has.get(id, {})
	if mine and mine.place == place and _is_there(mine):
		return mine
	_has.erase(id)
	if not _game.is_loaded(place):
		return {x = near, how = "floor", high = 0.0, side = 0.0}
	mine = _best(id, place, near)
	_has[id] = mine
	return mine


## What they have below them where they are now: their own seat, or any that is free, else {}.
func under(id: String, place: String, x: float) -> Dictionary:
	var mine: Dictionary = _has.get(id, {})
	if mine and mine.place == place and absf(mine.x - x) < ON_IT and _is_there(mine):
		return mine
	if not _game.is_loaded(place):
		return {}
	for seat: Dictionary in _seats(place):
		if x > seat.from - ON_IT and x < seat.to + ON_IT:
			return seat.merged({x = x, how = "seat"})
	return {}


func forget(id: String) -> void:
	_has.erase(id)


func _is_there(spot: Dictionary) -> bool:
	if not _game.is_loaded(spot.place):
		return false
	return spot.node == null and spot.at == Vector2.ZERO or is_instance_valid(spot.node) and spot.node.visible and spot.node.position == spot.at


func _best(id: String, place: String, near: float) -> Dictionary:
	var level := _game.place_called(place)
	var others := []
	for other: String in _has.keys():
		if _game.alife.who_is(other) == null:
			_has.erase(other)
		elif other != id and _has[other].place == place:
			others.append(_has[other].x)
	var room: Array = Building.ROOMS.get(Building.home_of(Building.short(place)), [])
	var door: float = room[3] if room and Building.place(Building.home_of(Building.short(place))) == place else INF
	var best := {}
	var least := INF
	for seat: Dictionary in _seats(place):
		var x := clampf(near, seat.from, seat.to)
		while x <= seat.to and _is_taken(x, others, BESIDE):
			x += 10.0
		if x > seat.to:
			x = seat.from
			while x < seat.to and _is_taken(x, others, BESIDE):
				x += 10.0
		var far := absf(x - near)
		if far < least and not _is_taken(x, others, BESIDE) and _hears_door(door, near, x) and _can_be_at(level, place, near, x) and not _is_slept_in(seat, place):
			least = far
			best = seat.merged({x = x, how = "seat"})
	for lean: Dictionary in _leans(place):
		var far := absf(lean.x - near) + RATHER
		if far < least and not _is_taken(lean.x + lean.side * LEGS / 3.0, others, LEGS) and _hears_door(door, near, lean.x) and _can_be_at(level, place, near, lean.x) and _is_free_floor(level, lean.x, lean.side):
			least = far
			best = lean
	return best if best else {place = place, x = near, how = "floor", high = 0.0, side = 0.0, node = null, at = Vector2.ZERO}


## The middle of a flat is about as far as a knock at the front door carries. Nobody settles down where they would miss it.
static func _hears_door(door: float, near: float, x: float) -> bool:
	return door == INF or absf(x - door) < absf(near - door) + ON_IT


static func _is_taken(x: float, others: Array, apart: float) -> bool:
	return others.any(func(other: float) -> bool: return absf(other - x) < apart)


func _can_be_at(level: Level, place: String, from: float, x: float) -> bool:
	return x > level.walk_from + 4.0 and x < level.walk_to - 4.0 and level.height_at(x) == 0.0 and level.height_at(from) == 0.0 and Walking.shut_between(_game, place, from, x) == null


func _is_slept_in(seat: Dictionary, place: String) -> bool:
	return seat.is_bed and _game.alife.people.any(func(other: Folk) -> bool: return other.does == Soldier.Does.SLEEPS and other.is_out() and other.place == place and absf(other.x - (seat.from + seat.to) / 2.0) < InBed.NEAR)


## With the legs out they would lie in front of a door, or in the wall.
static func _is_free_floor(level: Level, x: float, side: float) -> bool:
	if x + side * LEGS < level.walk_from or x + side * LEGS > level.walk_to:
		return false
	return not level.get_children().any(func(node: Node) -> bool: return (node is RoomDoor or node is SideDoor or node is Lift) and absf(node.position.x - x) < DOOR)


func _seats(place: String) -> Array:
	var all := []
	for sprite: Sprite2D in _things(place):
		var called := Hauling.picture_of(sprite).get_slice("_bare", 0)
		var wide: float = sprite.texture.get_width()
		var rows: Array = ON.get(called, [])
		var is_bed: bool = InBed.MATTRESS.has(called) and not called in NO_SEAT
		if is_bed:
			rows = [[BED_ENDS, wide - 14.0, InBed.MATTRESS[called], 0]]
		for row: Array in rows:
			var from: float = row[0] if row[0] >= 0 else wide + row[0]
			var to: float = row[1] if row[1] >= 0 else wide + row[1]
			var side: float = row[3]
			if sprite.flip_h:
				var was := from
				from = wide - to
				to = wide - was
				side = -side
			all.append({place = place, from = sprite.position.x + from, to = sprite.position.x + to, side = side, is_bed = is_bed,
				high = minf(GROUND - sprite.position.y - row[2], HIGHEST), node = sprite, at = sprite.position})
	return all


func _leans(place: String) -> Array:
	var all := []
	for sprite: Sprite2D in _things(place):
		if Hauling.picture_of(sprite) in LEANS:
			all.append({place = place, x = sprite.position.x - BACK, how = "leans", high = 0.0, side = -1.0, tall = sprite.position.y < SHOULDERS, node = sprite, at = sprite.position})
			all.append({place = place, x = sprite.position.x + sprite.texture.get_width() + BACK, how = "leans", high = 0.0, side = 1.0, tall = sprite.position.y < SHOULDERS, node = sprite, at = sprite.position})
	for wall: Array in WallArms.walls(_game, place):
		var x: float = wall[2] - BACK * wall[1]
		if not _is_filled(place, x):
			all.append({place = place, x = x, how = "leans", high = 0.0, side = -wall[1], tall = true, node = null, at = Vector2.ZERO})
	return all


## Furniture stands in that corner.
func _is_filled(place: String, x: float) -> bool:
	return _things(place).any(func(sprite: Sprite2D) -> bool: return x > sprite.position.x - BACK and x < sprite.position.x + sprite.texture.get_width() + BACK)


## Furniture that stands on the floor as it should.
func _things(place: String) -> Array:
	return _game.place_called(place).get_children().filter(func(node: Node) -> bool:
		return node is Sprite2D and node.visible and not node.centered and node.texture != null and node.rotation == 0.0 and node.scale == Vector2.ONE and absf(node.position.y + node.texture.get_height() - GROUND) < 14.0)
