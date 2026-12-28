class_name MapPage
extends RefCounted
## The map on the phone: one floor at a time, seen from above. Four halls in a ring with the apartments outside of it.
## Floor 26 only has two of the halls. North is up. Walking to the right in a hall goes round clockwise. Rooms fill in once the survivor was there.

## Two doors close together: how much further along the hall they are drawn, so that both can be read.
const ASIDE := {"maintenance_23": -110.0}
const RING := Rect2(34, 74, 74, 92)
const WIDE := 9.0
const ROOM := Vector2(17, 13)
const OUT: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const HALL := Color("33404b")
const SEEN := Color("4b5f6d")
const LINE := Color("52606b")
const HAS := Color("7fd08a")
const DEAD := Color("d09a4a")
const EMPTY := Color("b0563f")
## Rooms without a number: what fits on the map, and what they are.
const NAMES := {"Tech": ["T", "Machine room"], "Power": ["E", "Main electrical room"], "Store": ["S", "Storeroom"], "Main": ["M", "Main maintenance room"], "Wash": ["W", "Laundry"], "StoreA": ["S", "Storage closet"], "StoreB": ["S", "Storage closet"], "Work": ["M", "Maintenance room"], "Snack": ["V", "Vending machines"], "Linen": ["W", "Laundry"], "Mail": ["Ma", "Mail room"], "Guard": ["G", "Security room"], "NYPD": ["PD", "Police checkpoint"]}
## The gates that are drawn: where they are.
const GATES := {25: [["hallway", 134.0]], 23: [["hall_23_south", 640.0], ["hall_23_west", 640.0]]}


## Which side of the building a hall is on: 0 is north, then clockwise.
static func side_of(_floor_number: int, hall: String) -> int:
	return 0 if hall == GameMap.HALL else maxi(["north", "east", "south", "west"].find(hall.get_slice("_", 2)), 0)


## Where a spot of a hall is on the page, measured from the glass.
static func spot(floor_number: int, hall: String, x: float, ring := RING) -> Vector2:
	var part := clampf(x / Building.WIDTHS[hall], 0.0, 1.0)
	match side_of(floor_number, hall):
		0: return ring.position + Vector2(ring.size.x * part, 0)
		1: return Vector2(ring.end.x, ring.position.y + ring.size.y * part)
		2: return ring.end - Vector2(ring.size.x * part, 0)
	return Vector2(ring.position.x, ring.end.y - ring.size.y * part)


## The same for a duct, which runs just outside of its hall.
static func in_duct(floor_number: int, duct: String, x: float) -> Vector2:
	for hall: String in Building.HALLS[floor_number]:
		if Building.duct_by(hall) == duct:
			return spot(floor_number, hall, Building.WIDTHS[hall] * x / Building.WIDTHS[duct]) + OUT[side_of(floor_number, hall)] * (WIDE / 2.0 + 4.0)
	return RING.get_center()


static func room_at(floor_number: int, room: String) -> Rect2:
	var door: Array = Building.ROOMS[room]
	var way := OUT[side_of(floor_number, door[1])]
	var middle := spot(floor_number, door[1], door[2] + ASIDE.get(room, 0.0)) + way * (WIDE / 2.0 + 1.0 + (ROOM.x if way.x != 0.0 else ROOM.y) / 2.0)
	return Rect2((middle - ROOM / 2.0).floor(), ROOM)


static func draw(page: PhonePage, on: BagScreen, game: Game) -> void:
	var glass := page._glass().position
	var number := page.map_floor
	var pointed := ""
	var slept := ""
	var ring := Rect2(glass + RING.position, RING.size)
	for hall: String in Building.HALLS[number]:
		var from := spot(number, hall, 0.0)
		var to := spot(number, hall, INF)
		on.draw_rect(Rect2(glass + from.min(to) - Vector2.ONE * WIDE / 2.0, (from - to).abs() + Vector2.ONE * WIDE).abs(), HALL)
	for hall: String in Building.HALLS[number]:
		if game.visited.has(hall):
			var a := spot(number, hall, 0.0)
			var b := spot(number, hall, INF)
			on.draw_rect(Rect2(glass + a.min(b) - Vector2.ONE * WIDE / 2.0, (a - b).abs() + Vector2.ONE * WIDE).abs(), SEEN)
			if Rect2(glass + a.min(b), (a - b).abs()).grow(WIDE / 2.0).has_point(on.pointer):
				pointed = _hall_words(game, number, hall)
	on.draw_rect(ring.grow(-WIDE / 2.0), PhonePage.BACK)
	for room: String in Building.ROOMS:
		var door: Array = Building.ROOMS[room]
		if not door[1] in Building.HALLS[number]:
			continue
		var cell := room_at(number, room)
		cell.position += glass
		var been: bool = game.visited.has(room)
		on.draw_rect(cell, SEEN if been else PhonePage.CARD)
		on.draw_rect(cell, PhonePage.INK if cell.has_point(on.pointer) else LINE, false, 1.0)
		var words := short_name(door[0])
		on._write(cell.position + Vector2(ceilf((ROOM.x - PhonePage._wide(words)) / 2.0), 10), words, PhonePage.INK if been else PhonePage.FAINT)
		var bed := Camp.best_in(game, Building.place(room)) if been else -1.0
		if bed >= 0.0: # a line below the number, longer the better the bed is
			on.draw_rect(Rect2(cell.position + Vector2(2, ROOM.y - 2.0), Vector2(ceilf((ROOM.x - 4.0) * bed), 1)), HAS if bed >= 0.75 else (DEAD if bed >= 0.5 else EMPTY))
		if cell.has_point(on.pointer):
			slept = "It has " + Camp.words_for_bed(bed) if bed >= 0.0 else ""
			pointed = (NAMES[door[0]][1] if NAMES.has(door[0]) else "Apartment " + door[0]) + ("" if been else ": not been there") + _engine_words(game, room, been)
	for mark: Array in _marks(number):
		on._write(glass + spot(number, mark[0], mark[1]) + Vector2(-2, 4), mark[2], EMPTY if mark[2] == "L" and Building.has_no_shaft(number) else PhonePage.INK) # red: broken
	var shafts := false
	for riser: Array in Building.RISERS: # shafts between the ducts, once seen
		for i: int in [0, 2]:
			var duct: String = riser[i]
			if Building.is_duct(riser[0]) and duct.get_slice("_", 1).to_int() == number and game.visited.has(duct):
				shafts = true
				on._write(glass + in_duct(number, duct, riser[i + 1]) + Vector2(-2, 4), "V", HAS if game.building.duct_ropes.has(riser[0]) else PhonePage.INK)
	if game.visited.has("escape_%d" % number) and Building.ROOMS.has("apt_%d06" % number): # the fire escape, outside along one apartment
		on._write(glass + room_at(number, "apt_%d06" % number).get_center() + Vector2(ROOM.x / 2.0 + 3.0, 4), "F", PhonePage.INK)
	for hall: String in Building.HALLS[number]: # the boxes, on the inner side
		var box := box_in(game, hall)
		if box and game.visited.has(hall):
			var at := glass + spot(number, hall, box.position.x) - OUT[side_of(number, hall)] * 9.0
			on.draw_rect(Rect2(at.floor() - Vector2(2, 2), Vector2(5, 5)), color_of(game, box, number))
	var you := you_are(game)
	if you[0] == number:
		on.draw_rect(Rect2((glass + you[1]).floor() - Vector2(3, 3), Vector2(7, 7)), PhonePage.BACK)
		on.draw_rect(Rect2((glass + you[1]).floor() - Vector2(2, 2), Vector2(5, 5)), Color("f0d27a"))
	page._middle(on, 116.0, "You", Color("f0d27a") if you[0] == number else PhonePage.BACK)
	page._middle(on, 128.0, "Floor %d" % number, PhonePage.FAINT)
	var y := 198.0
	if pointed:
		page._middle(on, y, pointed, PhonePage.INK)
	else:
		var x := 8.0
		for one: Array in [[HAS, "Plug"], [DEAD, "No power"], [EMPTY, "Empty"]]:
			on.draw_rect(Rect2(glass + Vector2(x, y - 6.0), Vector2(5, 5)), one[0])
			on._write(glass + Vector2(x + 8.0, y), one[1], PhonePage.FAINT)
			x += PhonePage._wide(one[1]) + 14.0
	page._middle(on, 212.0, slept if slept else ("S stairs   L lift" if GameMap.is_own() else "S up   D down   L lift" if number == 24 else "S stairs   L lift   G gate" if GATES.has(number) else "S stairs   L lift"), PhonePage.FAINT)
	var more: PackedStringArray = []
	if game.visited.has("escape_%d" % number):
		more.append("F fire escape")
	if shafts:
		more.append("V shaft")
	page._middle(on, 223.0, "   ".join(more), PhonePage.FAINT)


static func _marks(number: int) -> Array:
	var stairs := Building.at_stairs(number) + ["S"]
	var all := [stairs] if stairs.size() > 1 else []
	if Building.SHAFT_AT.has(number):
		all.append(Building.SHAFT_AT[number] + ["L"])
	if not GameMap.now:
		all.append_array(GATES.get(number, []).map(func(gate: Array) -> Array: return gate + ["G"]))
		if number == 24:
			all.append(["hall_24_south", 718.0, "D"])
	return all


static func short_name(number: String) -> String:
	return NAMES[number][0] if NAMES.has(number) else number.right(2)


static func box_in(game: Game, hall: String) -> JunctionBox:
	var path := Building.place(hall)
	return game.place_called(path).get_node_or_null("JunctionBox") as JunctionBox if game.is_loaded(path) else null


static func color_of(game: Game, box: JunctionBox, number: int) -> Color:
	return EMPTY if not box.plug else (HAS if game.building.live[number] else DEAD)


## Known once somebody has been in there.
static func _engine_words(game: Game, room: String, been: bool) -> String:
	if not been or not Building.GENERATORS.values().any(func(at: Array) -> bool: return at[0] == room):
		return ""
	var engine := game.place_called(Building.place(room)).get_node_or_null("Generator") as Generator
	return "" if engine == null else (": running" if engine.running else (": stands still" if engine.has_plug else ": no spark plug"))


static func hall_name(number: int, hall: String) -> String:
	return ["North", "East", "South", "West"][side_of(number, hall)] + " hall"


static func _hall_words(game: Game, number: int, hall: String) -> String:
	var side := hall_name(number, hall)
	var box := box_in(game, hall)
	if box == null:
		return side
	return side + ((": switch broken" if box.broken else ": switched off") if not box.plug else (": has power" if game.building.live[number] else ": no power"))


## The floor, and the spot on the page.
static func you_are(game: Game) -> Array:
	return where(game, Building.place(game.balcony_of) if game.level.scene_file_path == Game.BALCONY else game.level.scene_file_path, game.survivor.world_x)


static func where(game: Game, path: String, x: float) -> Array:
	var here := Building.short(path)
	var number := game.building.floor_of(Building.place(here))
	if Building.ROOMS.has(Building.home_of(here)):
		return [number, room_at(number, Building.home_of(here)).get_center()]
	if here.begins_with("escape") and Building.ROOMS.has("apt_%d06" % number): # outside, along the apartment at its window
		return [number, room_at(number, "apt_%d06" % number).get_center() + Vector2(ROOM.x / 2.0 + 6.0, 0)]
	if here.begins_with("stairs") or here.begins_with("roof") or Building.is_site(here):
		if Building.at_stairs(number).is_empty():
			return [number, RING.get_center()]
		return [number, spot(number, Building.at_stairs(number)[0], Building.at_stairs(number)[1])]
	if here.begins_with("duct"): # it runs behind the rooms of a hall
		return [number, in_duct(number, here, x)]
	return [number, spot(number, here, x) if here in Building.HALLS.get(number, []) else RING.get_center()]
