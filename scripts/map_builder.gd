class_name MapBuilder
extends RefCounted
## Builds whole parts of a map: floors, halls, flats, closets, stairs and the ways between them. New ones begin empty or as a
## copy of a place that is there already. Everything it makes is plain map data, see MapCodec, and wired up so that it
## works at once.

const SIDES := ["north", "east", "south", "west"]
const HOME := "office_apartment"
const HOME_FLOOR := 25
const FLAT_WIDE := 1500.0
const HALL_WIDE := 1500.0
const LAMP_EVERY := 330.0
const LOWEST := 1
const HIGHEST := 99
## What leads somewhere, or belongs to the way to somewhere.
const WAYS := ["room_door", "locked_door", "card_door", "wedged_door", "exit_door", "floor_door", "roof_door", "vent", "lift", "shaft", "duct_riser", "high_vent", "army_rope", "escape_window", "ceiling_hatch", "weak_wall", "stair_gate"]
## What stands across a hall. A copied one is free to walk through until somebody puts something there.
const ACROSS := ["gate", "cell_door", "security_gate", "shutter", "low_gap", "hoarding", "floor_gap", "blockade"]
const AT_DOOR := 316.0


# --- maps ---

## The building of the game, to change.
static func original(called: String) -> Dictionary:
	return {format = GameMap.FORMAT, id = GameMap.new_id(), name = called, base = "original", rules = {}, places = {}, gone = [], pictures = {}}


## A building of its own. `plan`: floors above and below the survivor's, sides of the building (1 to 4), flats along each
## hall, and whether the flats are empty or furnished.
static func own(called: String, plan: Dictionary) -> Dictionary:
	var map := {format = GameMap.FORMAT, id = GameMap.new_id(), name = called, base = "", rules = {soldiers = false, extras = false, home = "map"}, places = {}, gone = [], pictures = {}, halls = {}, live = {}, below = {}}
	var above: int = plan.get("above", 0)
	var below: int = plan.get("below", 1)
	for number in range(HOME_FLOOR - below, HOME_FLOOR + above + 1):
		add_floor(map, number, plan.get("sides", 2), plan.get("flats", 2), plan.get("furnished", true))
	return map


# --- what is there ---

static func halls_of(map: Dictionary, number: int) -> Array:
	return floors_of(map).get(number, [])


## Floor: its halls in the order one walks through them.
static func floors_of(map: Dictionary) -> Dictionary:
	if map.get("base", "") == "original":
		return GameMap.tables_of(map).halls
	var all := {}
	for number: Variant in map.halls:
		all[int(number)] = Array(map.halls[number])
	return all


static func hall_name(number: int, side: String) -> String:
	return GameMap.HALL if number == HOME_FLOOR and side == "north" else "hall_%d_%s" % [number, side]


static func side_of(hall: String) -> String:
	return "north" if hall == GameMap.HALL else hall.get_slice("_", 2)


static func number_of(hall: String) -> int:
	return HOME_FLOOR if hall == GameMap.HALL else hall.get_slice("_", 1).to_int()


## A place to change. The first time it is copied from the game.
static func edit(map: Dictionary, short: String) -> Dictionary:
	if not map.places.has(short):
		var data := GameMap.open(map, short).duplicate(true)
		if data.is_empty():
			return {}
		MapCatalogue.group(data)
		map.places[short] = data
	return map.places[short]


static func taken(data: Dictionary) -> Dictionary:
	var names := {}
	for node: Dictionary in data.nodes:
		if not node.has("in"):
			names[node.n] = true
	return names


static func put(data: Dictionary, piece: String, x: float, y := NAN) -> Array:
	var about := MapCatalogue.piece(piece)
	if about.is_empty():
		push_warning("There is no piece called " + piece)
		return []
	var nodes := MapCatalogue.make(piece, Vector2(x, about.y if is_nan(y) else y), taken(data))
	data.nodes.append_array(nodes)
	return nodes


static func one_of(nodes: Array, kinds: Array) -> Dictionary:
	for node: Dictionary in nodes:
		if node.k in kinds:
			return node
	return {}


static func path(short: String) -> String:
	return Building.place(short) if short else ""


static func whole_group(data: Dictionary, node: Dictionary) -> Array:
	return data.nodes.filter(func(one: Dictionary) -> bool: return one == node or node.has("of") and one.get("of", "") == node.of)


static func take_out(data: Dictionary, nodes: Array) -> void:
	var names := nodes.filter(func(node: Dictionary) -> bool: return not node.has("in")).map(func(node: Dictionary) -> String: return node.n)
	data.nodes = data.nodes.filter(func(node: Dictionary) -> bool: return not node in nodes and not node.get("in", "").get_slice("/", 0) in names)


## Another name for a node, and for everything that points at it.
static func rename(data: Dictionary, node: Dictionary, to: String) -> void:
	var from: String = node.n
	if from == to:
		return
	for one: Dictionary in data.nodes:
		if one != node and one.n == to and not one.has("in"):
			return
	node.n = to
	for one: Dictionary in data.nodes:
		if one.get("in", "") == from:
			one["in"] = to
		for called: String in one.p:
			var value: Variant = one.p[called]
			if value is Dictionary and value.get("to", "") == "../" + from:
				value.to = "../" + to
			elif value is Dictionary and value.has("tos"):
				value.tos = value.tos.map(func(way: String) -> String: return "../" + to if way == "../" + from else way)


# --- floors and halls ---

static func add_floor(map: Dictionary, number: int, sides := 2, flats := 2, furnished := true) -> void:
	var walk: Array = SIDES.slice(0, clampi(sides, 1, 4))
	for side: String in walk:
		add_hall(map, number, side, "" if not furnished else _like(number, side))
	for side: String in walk:
		for i in flats:
			add_flat(map, hall_name(number, side), "" if not furnished else _some_flat(number, side, i))
	map.live[str(number)] = true
	add_stairs(map, number)


## Which hall of the game a new one looks like.
static func _like(number: int, side: String) -> String:
	var like := clampi(number, 20, 26)
	var short := hall_name(like, side)
	return short if ResourceLoader.exists(Building.place(short)) else hall_name(25, side)


## A different one behind every door, as far as there are enough.
static func _some_flat(number: int, side: String, i: int) -> String:
	var all := ["apt_2504", "apt_2502", "apt_2501", "apt_2507", "apt_2508", "apt_2506", "apt_2403", "apt_2404", "apt_2401", "flat_chef", "flat_nurse", "flat_retired", "flat_gamer", "flat_guard", "flat_courier", "flat_police"]
	if number == HOME_FLOOR and side == "north" and i == 0:
		return HOME
	return all[posmod(number * 5 + SIDES.find(side) * 3 + i, all.size())]


## `like` is a hall that it is copied from, without its doors, or "" for bare walls and lamps.
static func add_hall(map: Dictionary, number: int, side: String, like := "", width := HALL_WIDE) -> String:
	var short := hall_name(number, side)
	if map.places.has(short) or map.get("base", "") == "original" and short in halls_of(map, number):
		return short
	var data := {}
	if like:
		data = _bare(GameMap.original(like).duplicate(true))
	else:
		data = {name = short, level = {visibility_layer = 15, width = width, walk_from = 14.0, walk_to = width - 14.0, gloom = 0.02, haze = 1.2, lamps_work_by_day = true}, nodes = WallPainter.empty_nodes("hall", width)}
		data.wall = WallPainter.new_recipe("hall", width, "hall_%d" % clampi(number, 20, 26), "hall_%d" % clampi(number, 20, 25))
		var lamps := []
		for i in maxi(int(width / LAMP_EVERY), 1):
			for node: Dictionary in put(data, "hall_lamp", (i + 0.5) * width / maxi(int(width / LAMP_EVERY), 1)):
				if node.k == "pixel_light":
					lamps.append("../" + node.n)
		one_of(put(data, "switch", width - 180.0), ["light_switch"]).p.lights = {tos = lamps}
		one_of(put(data, "junction_box", width - 240.0), ["junction_box"]).p.plug = true
	data.name = short
	data.level.floor_number = number
	data.level.place_name = side.capitalize() + " hall"
	data.level.erase("power")
	for node: Dictionary in data.nodes:
		if node.k == "junction_box":
			node.p.plug = true
		elif node.n == "FloorNumber":
			node.p.text = str(number)
	MapCatalogue.group(data)
	map.places[short] = data
	map.gone.erase(short)
	_insert_hall(map, number, short)
	return short


static func _insert_hall(map: Dictionary, number: int, short: String) -> void:
	if not map.has("halls"):
		map.halls = {}
	var ring: Array = floors_of(map).get(number, [])
	if not short in ring:
		ring.append(short)
	ring.sort_custom(func(a: String, b: String) -> bool: return SIDES.find(side_of(a)) < SIDES.find(side_of(b)))
	map.halls[str(number)] = ring
	join_halls(map, number)


## Each hall goes on round the corner to the next one. Only with all four is there a way round.
static func join_halls(map: Dictionary, number: int) -> void:
	var ring: Array = halls_of(map, number)
	for i in ring.size():
		var data := edit(map, ring[i])
		data.level.left_to = Building.place(ring[posmod(i - 1, ring.size())]) if ring.size() == 4 or i > 0 else ""
		data.level.right_to = Building.place(ring[posmod(i + 1, ring.size())]) if ring.size() == 4 or i < ring.size() - 1 else ""


## Without anything that leads somewhere or that only one place can have.
static func _bare(data: Dictionary) -> Dictionary:
	MapCatalogue.group(data)
	for node: Dictionary in data.nodes.duplicate():
		if node in data.nodes and (node.k in WAYS or node.k in ACROSS or node.k == "note" or node.k == "corpse" or node.k == "closet" and node.p.get("leads_to", "")):
			take_out(data, whole_group(data, node))
	data.level.left_to = ""
	data.level.right_to = ""
	return data


# --- flats and doors ---

## The next number that nobody has on a floor: 2501, 2502 ...
static func free_number(map: Dictionary, number: int) -> String:
	for i in range(1, 100):
		var room := "apt_%d%02d" % [number, i]
		if not map.places.has(room) and not (map.get("base", "") == "original" and GameMap.first_tables().rooms.has(room)) and _number_free(map, "%d%02d" % [number, i]):
			return "%d%02d" % [number, i]
	return ""


static func _number_free(map: Dictionary, number: String) -> bool:
	return not map.places.values().any(func(data: Dictionary) -> bool: return data.get("number", "") == number)


## A flat with its door in a hall. `like` is what it is copied from, or "" for an empty room: a flat of the game, or one of
## the map with its changes. Returns its name, or "".
static func add_flat(map: Dictionary, hall: String, like := "", at := NAN, from_game := true) -> String:
	var outside := edit(map, hall)
	var number := free_number(map, number_of(hall))
	if outside.is_empty() or number == "":
		return ""
	var short := "apt_" + number
	if hall == GameMap.HALL and not map.places.has(HOME) and map.get("base", "") != "original":
		short = HOME
	var x := at if not is_nan(at) else free_spot(outside, 70.0)
	var data := _copy_of(map, like, short, from_game) if like else empty_flat(map)
	data.name = short
	data.number = number
	map.places[short] = data
	var door := put(outside, "door_hall", x)
	name_door(outside, door, short, number)
	move_in(map, short, hall)
	return short


static func empty_flat(_map: Dictionary, width := FLAT_WIDE) -> Dictionary:
	var data := {level = {visibility_layer = 15, width = width, walk_from = 66.0, walk_to = width - 66.0, ceiling = 112.0, window_top = 139.0, city_y = 128.0, gloom = 0.03, reflection = 0.7, lamps_work_by_day = true}, nodes = WallPainter.empty_nodes("flat", width)}
	data.wall = WallPainter.new_recipe("flat", width, "plaster_cream", "wood")
	put(data, "door_inside", 110.0)
	put(data, "vent", 320.0)
	var bulbs := []
	for x: float in [width * 0.3, width * 0.72]:
		for node: Dictionary in put(data, "ceiling_lamp", x):
			if node.k == "pixel_light":
				bulbs.append("../" + node.n)
	one_of(put(data, "switch", 180.0), ["light_switch"]).p.lights = {tos = bulbs}
	return data


## The place itself, its closets and its upper storey, all under new names.
static func _copy_of(map: Dictionary, like: String, short: String, from_game: bool) -> Dictionary:
	var data := (GameMap.original(like) if from_game else GameMap.open(map, like)).duplicate(true)
	MapCatalogue.group(data)
	for node: Dictionary in data.nodes.duplicate():
		if not node in data.nodes:
			continue
		if node.k in ["weak_wall", "shaft", "escape_window", "ceiling_hatch"] or node.k == "vent" and node.p.get("kind", "") == "drop" or node.n == "ShaftHere":
			take_out(data, whole_group(data, node))
		elif node.k in ["closet", "inner_stairs"] and node.p.get("leads_to", ""):
			var there := MapCodec.leads(node)
			var behind := short + ("_up" if node.k == "inner_stairs" else "_closet")
			if there == like.trim_suffix("_up") or map.places.has(behind) and map.places[behind].get("copied", "") != there:
				continue
			if not map.places.has(behind):
				map.places[behind] = {name = behind, level = {}, nodes = [], copied = there} # so that a way back does not begin again
				map.places[behind] = _copy_of(map, there, behind, from_game)
				map.places[behind].name = behind
				map.places[behind].copied = there
				for back: Dictionary in map.places[behind].nodes:
					if back.k in ["closet_exit", "inner_stairs"] and MapCodec.leads(back) == like:
						back.p.leads_to = Building.place(short)
				map.places[behind].level.section = Building.place(short)
			node.p.leads_to = Building.place(behind)
	return data


## Everything in a flat that says where it is: its hall, its number, and the way out and into the duct.
static func move_in(map: Dictionary, short: String, hall: String) -> void:
	var data: Dictionary = map.places[short]
	var number: String = data.get("number", short.trim_prefix("apt_"))
	data.level.section = Building.place(hall)
	data.level.floor_number = number_of(hall)
	data.level.place_name = "Apartment " + number if number.is_valid_int() else number
	data.level.erase("power")
	for node: Dictionary in data.nodes:
		if node.k in ["room_door", "locked_door", "card_door", "wedged_door"] and node.n == "ToHallway":
			node.p.leads_to = Building.place(hall)
			node.p.arrive_at = "OutsideMyDoor" if short == HOME else "From" + number
		elif node.k == "vent":
			node.p.room = short
			node.p.leads_to = Building.place(Building.duct_by(hall))
			node.p.arrive_at = "To_" + short
		elif node.n == "FrontNumber" or node.k == "pixel_text" and node.n.begins_with("RoomNumber"):
			node.p.text = number
	for behind: String in [short + "_closet", short + "_up", short + "_up_closet"]:
		if map.places.has(behind):
			map.places[behind].level.floor_number = number_of(hall)
	if short == HOME and MapCodec.called(data, "StartHere").is_empty():
		var x := 0.0
		for node: Dictionary in data.nodes:
			if node.n == "WayIn":
				x = MapCodec.place_of(node).x
		data.nodes.append({n = "StartHere", k = "Marker2D", p = {position = {xy = [x + (120.0 if x < MapLinks.width_of(data) / 2.0 else -120.0), AT_DOOR]}}})


## Tells a door in a hall whose it is. The game finds doors by these names.
static func name_door(outside: Dictionary, door: Array, short: String, number: String) -> void:
	var named := number if number else short
	for node: Dictionary in door:
		var ending: String = ""
		for one: String in ["Number", "LockGlow", "Lock", "Gap"]:
			if node.k != "Sprite2D" and node.n.contains(one):
				ending = one
				break
		if node.k in ["room_door", "locked_door", "card_door"]:
			rename(outside, node, "ToApartment" if short == HOME else "To" + named)
			node.p.leads_to = Building.place(short)
			node.p.arrive_at = "WayIn"
			node.p.where = "Go home" if short == HOME else "Go in"
		elif node.k == "Marker2D":
			rename(outside, node, "OutsideMyDoor" if short == HOME else "From" + named)
		elif node.k == "pixel_text":
			node.p.text = number
			rename(outside, node, "Door" + named + "Number")
		elif node.k == "Sprite2D" or ending:
			rename(outside, node, "Door" + named + ending)


## The middle of the longest free stretch along a wall that is near its middle, for something so wide.
static func free_spot(data: Dictionary, wide: float) -> float:
	var from: float = data.level.get("walk_from", 24.0) + wide
	var to: float = data.level.get("walk_to", 1656.0) - wide
	var best := (from + to) / 2.0
	var most := -INF
	var boxes: Array[Rect2] = []
	for node: Dictionary in data.nodes:
		if node.n == "Wall" or node.k in ["Marker2D", "litter", "pixel_light"] or node.has("in"):
			continue
		var box := MapCatalogue.box_of(node)
		if box.size.x < 420.0 and box.end.y > 110.0:
			boxes.append(box)
	var x := from
	while x <= to:
		var free := 260.0
		for box in boxes:
			free = minf(free, maxf(box.position.x - x, x - box.end.x) - wide / 2.0)
		if free > most:
			most = free
			best = x
		x += 10.0
	return roundf(best)


## Takes a flat out of the map, with its closets, its upper storey and its door.
static func remove_place(map: Dictionary, short: String) -> void:
	for behind: String in [short + "_up_closet", short + "_up", short + "_closet", short]:
		var was_there: bool = map.places.erase(behind)
		if map.get("base", "") == "original" and ResourceLoader.exists(Building.place(behind)) and not behind in map.gone:
			map.gone.append(behind)
		elif not was_there:
			continue
	var tables := GameMap.first_tables() if map.get("base", "") == "original" else {}
	var hall: String = tables.rooms[short][1] if tables and tables.rooms.has(short) else ""
	var beside := [hall] if hall else []
	for row: Array in tables.get("windows", []) + tables.get("stairs", []):
		if short in row:
			beside.append(row[2] if row[0] == short else row[0])
	for other: String in beside:
		if GameMap.is_in(map, other):
			edit(map, other)
	for other: String in map.places:
		var data: Dictionary = map.places[other]
		for node: Dictionary in data.nodes.duplicate():
			if node in data.nodes and MapCodec.leads(node) == short:
				take_out(data, whole_group(data, node))
	map.below.erase(short) if map.has("below") else null


static func remove_hall(map: Dictionary, hall: String) -> void:
	var number := number_of(hall)
	for room: String in GameMap.tables_of(map).rooms.keys():
		if GameMap.tables_of(map).rooms.get(room, ["", ""])[1] == hall and room != HOME:
			remove_place(map, room)
	remove_place(map, hall)
	var ring := halls_of(map, number)
	ring.erase(hall)
	if map.has("halls") and map.halls.has(str(number)):
		map.halls[str(number)] = ring
		if ring.is_empty():
			map.halls.erase(str(number))
	if ring:
		join_halls(map, number)


static func remove_floor(map: Dictionary, number: int) -> void:
	for hall: String in halls_of(map, number):
		remove_hall(map, hall)
	for short: String in ["stairs_%d" % number, "escape_%d" % number]:
		if GameMap.is_in(map, short):
			remove_place(map, short)
	if map.has("halls"):
		map.halls.erase(str(number))
	if map.has("live"):
		map.live.erase(str(number))
	join_stairs(map)


# --- stairs, closets and storeys ---

## The stairwell of a floor, with a door in one of its halls: the west one, or else the last.
static func add_stairs(map: Dictionary, number: int, hall := "", at := NAN) -> void:
	var short := "stairs_%d" % number
	var halls := halls_of(map, number)
	if halls.is_empty() or map.places.has(short):
		return
	if hall == "":
		hall = hall_name(number, "west") if hall_name(number, "west") in halls else halls[-1]
	var data := GameMap.original("stairs_25").duplicate(true)
	data.name = short
	data.level.floor_number = number
	data.nodes = data.nodes.filter(func(node: Dictionary) -> bool: return node.k != "stair_gate")
	for node: Dictionary in data.nodes:
		match node.n:
			"Number": node.p.text = str(number)
			"SignUp": node.p.text = str(number + 1)
			"SignDown": node.p.text = str(number - 1)
			"ToHallway":
				node.p.leads_to = Building.place(hall)
				node.p.where = "Floor %d" % number
	MapCatalogue.group(data)
	map.places[short] = data
	var outside := edit(map, hall)
	var door := put(outside, "door_stairs", free_spot(outside, 84.0) if is_nan(at) else at)
	for node: Dictionary in door:
		if node.k == "pixel_text":
			node.p.text = str(number)
		elif node.k == "room_door":
			node.p.leads_to = Building.place(short)
			node.p.arrive_at = "WayIn"
			node.p.where = "Take the stairs"
		elif node.k == "Marker2D":
			for back: Dictionary in data.nodes:
				if back.n == "ToHallway":
					back.p.arrive_at = node.n
	join_stairs(map)


## Flights go on where there is a floor with stairs above or below. Where not, they are blocked by a heap of furniture.
static func join_stairs(map: Dictionary) -> void:
	if map.get("base", "") == "original":
		return
	for short: String in map.places:
		if not short.begins_with("stairs_") or not short.trim_prefix("stairs_").is_valid_int():
			continue
		var number := short.trim_prefix("stairs_").to_int()
		var data: Dictionary = map.places[short]
		var wide := MapLinks.width_of(data)
		for up: bool in [true, false]:
			var there := "stairs_%d" % (number + (1 if up else -1))
			var goes: bool = map.places.has(there)
			data.level["left_to" if up else "right_to"] = Building.place(there) if goes else ""
			data.level["walk_from" if up else "walk_to"] = (72.0 if up else wide - 72.0) if goes else (272.0 if up else wide - 278.0)
			var heap := MapCodec.called(data, "NoWay" + ("Up" if up else "Down"))
			if goes and heap:
				take_out(data, [heap])
			elif not goes and heap.is_empty():
				data.nodes.append({n = "NoWay" + ("Up" if up else "Down"), k = "Sprite2D", of = "NoWay" + ("Up" if up else "Down"), p = {centered = false, position = {xy = [168.0 if up else wide - 262.0, 172.0 if up else 206.0]}, texture = {art = "res://art/barricade.png"}}})


## A closet to walk into, behind the doors that stand in a flat already.
static func add_closet_room(map: Dictionary, short: String, closet: Dictionary) -> String:
	var behind := short + "_closet"
	if map.places.has(behind) or GameMap.is_in(map, behind):
		return ""
	var data := GameMap.original("office_apartment_closet").duplicate(true)
	MapCatalogue.group(data)
	data.name = behind
	data.level.section = Building.place(short)
	data.level.floor_number = map.places[short].level.get("floor_number", HOME_FLOOR)
	for node: Dictionary in data.nodes:
		if node.k == "closet_exit":
			node.p.leads_to = Building.place(short)
			node.p.arrive_at = closet.n
	map.places[behind] = data
	map.gone.erase(behind)
	closet.p.leads_to = Building.place(behind)
	closet.p.erase("bare")
	return behind


## A storey above a flat, reached by the stairs that stand in it already.
static func add_storey(map: Dictionary, short: String, stairs: Dictionary) -> String:
	var above := short + "_up"
	if short.ends_with("_up") or map.places.has(above):
		return ""
	var data := empty_flat(map)
	for node: Dictionary in data.nodes.duplicate():
		if node in data.nodes and node.k in ["room_door", "vent"]:
			take_out(data, whole_group(data, node))
	data.name = above
	data.level.section = Building.place(short)
	data.level.floor_number = map.places[short].level.get("floor_number", HOME_FLOOR)
	data.level.place_name = map.places[short].level.get("place_name", "") + ", upstairs"
	var down := one_of(put(data, "stairs_down", 260.0), ["inner_stairs"])
	down.p.leads_to = Building.place(short)
	down.p.arrive_at = stairs.n
	stairs.p.leads_to = Building.place(above)
	stairs.p.arrive_at = down.n
	MapCatalogue.group(data)
	map.places[above] = data
	return above


## A hall and the duct behind it.
static func add_hall_vent(map: Dictionary, hall: String, x := NAN) -> void:
	var data := edit(map, hall)
	wire_vent(hall, hall, one_of(put(data, "vent_low", free_spot(data, 64.0) if is_nan(x) else x), ["vent"]))


static func wire_vent(short: String, hall: String, vent: Dictionary) -> void:
	vent.p.room = short
	vent.p.leads_to = Building.place(Building.duct_by(hall))
	vent.p.arrive_at = "To_" + short


## A thin wall in each of two flats, so that whoever breaks one comes out at the other.
static func join_walls(a: String, one: Dictionary, b: String, other: Dictionary) -> void:
	for pair: Array in [[one, b, other], [other, a, one]]:
		pair[0].p.leads_to = Building.place(pair[1])
		pair[0].p.twin_place = Building.place(pair[1])
		pair[0].p.twin_name = pair[2].n
		pair[0].p.arrive_at = pair[2].n


## Puts an elevator into a hall, at the same distance as on the other floors when that is free.
static func add_lift(map: Dictionary, hall: String, x := NAN) -> void:
	var data := edit(map, hall)
	if is_nan(MapLinks.lift_in(data)):
		put(data, "lift", free_spot(data, 110.0) if is_nan(x) else x)


## Somebody chose how a door looks before it was known whose it is: that one stays, under the names of the new one.
static func keep_door(outside: Dictionary, wanted: Array, short: String) -> void:
	var made: Array = outside.nodes.filter(func(node: Dictionary) -> bool: return MapCodec.leads(node) == short and node.k in ["room_door", "locked_door", "card_door"])
	if made.is_empty() or one_of(wanted, ["locked_door"]).is_empty():
		return
	var plain: Dictionary = made[0]
	var lock := one_of(wanted, ["locked_door"])
	plain.k = "locked_door"
	for called: String in lock.p:
		if not plain.p.has(called) and called != "leaf":
			plain.p[called] = lock.p[called]
	for node: Dictionary in whole_group(outside, plain):
		if node.k == "Sprite2D" and MapCatalogue.box_of(node).size.x > 50.0:
			plain.p.leaf = {to = "../" + node.n}
