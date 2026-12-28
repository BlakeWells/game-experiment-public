class_name DuctMaker
extends RefCounted
## Builds the ventilation behind a hall from the tables of Building: one stretch of tin with a grille for every room along
## it, joined round the corners like the halls. It comes as the data of a place (see MapCodec), and `paint` draws its tin.

const PLATES := {"machine_room": "M", "laundry_23": "WA", "storage_22_north": "S", "storage_22_east": "S", "laundry_22": "WA", "maintenance_22": "M", "maintenance_23": "M", "mailroom_20": "MA", "checkpoint_20": "PD"}
## The colour of the tin where it is another one, by floor.
const TINS := {24: "737c7b", 23: "737c7b", 22: "737c7b", 21: "66737b", 20: "6f7a84"}
const TOP := 228
const FLOOR := 292
const LIP := 334
const NARROWEST := 720.0
## So much tin each opening needs.
const APART := 92.0
const ENDS_AT := 100.0
const SIDES := {"north": "N", "east": "E", "south": "S", "west": "W"}


static func side_of(hall: String) -> String:
	return "north" if hall == "hallway" else hall.get_slice("_", 2)


static func floor_of(hall: String) -> int:
	return 25 if hall == "hallway" else hall.get_slice("_", 1).to_int()


## The ducts round both corners of a hall: [left, right], "" where the tin ends.
static func beside(hall: String) -> Array:
	for ring: Array in Building.HALLS.values():
		var i := ring.find(hall)
		if i < 0:
			continue
		var closed := ring.size() < 4
		return ["" if closed and i == 0 else Building.duct_by(ring[i - 1]), "" if closed and i == ring.size() - 1 else Building.duct_by(ring[(i + 1) % ring.size()])]
	return ["", ""]


## Everything that opens into a duct: [kind, whose, x]. Kinds are "vent", "drop", "up" and "down".
static func openings(hall: String) -> Array:
	var me := Building.duct_by(hall)
	var found := []
	for room: String in Building.VENTS:
		if Building.duct_of(room) == me:
			found.append(["vent", room, Building.VENTS[room][2]])
	for drop: Array in Building.DROPS:
		if drop[3] == me:
			found.append(["drop", drop[0], drop[1]])
	for riser: Array in Building.RISERS:
		if Building.is_duct(riser[0]) and me in [riser[0], riser[2]]:
			found.append(["up", riser[2], riser[1]] if me == riser[0] else ["down", riser[0], riser[3]])
	return found


## How long the tin has to be. An old one never gets shorter.
static func width_for(hall: String) -> float:
	var needs := openings(hall)
	var wide: float = maxf(Building.WIDTHS.get(Building.duct_by(hall), NARROWEST), ENDS_AT * 2.0 + APART * (needs.size() + 1))
	for one: Array in needs:
		if not is_nan(one[2]): # not decided yet, see GameMap
			wide = maxf(wide, one[2] + ENDS_AT)
	return ceilf(wide / 10.0) * 10.0


## Where in the tin the opening of something goes that is at `hall_x` in the hall: as near as others let it.
static func duct_x(hall: String, hall_x: float, whose := "") -> float:
	var wide := width_for(hall)
	var wish := roundf(remap(hall_x, 0.0, Building.WIDTHS.get(hall, 1500.0), ENDS_AT, wide - ENDS_AT))
	var others := openings(hall).filter(func(one: Array) -> bool: return one[1] != whose)
	for off in range(0, int(wide), 4):
		for x: float in [wish - off, wish + off]:
			if x >= ENDS_AT and x <= wide - ENDS_AT and not others.any(func(one: Array) -> bool: return absf(one[2] - x) < APART):
				return x
	return clampf(wish, ENDS_AT, wide - ENDS_AT)


static func make(hall: String) -> Dictionary:
	var me := Building.duct_by(hall)
	var ends := beside(hall)
	var wide := width_for(hall)
	var side := side_of(hall)
	var level := {place_name = "Vents, %s side" % side, floor_number = floor_of(hall), width = wide, walk_from = 40.0 if ends[0] else 52.0, walk_to = wide - (40.0 if ends[1] else 52.0),
		window_top = 139.0, ceiling = float(TOP), city_y = 128.0, gloom = 0.015, reflection = 0.35, haze = 0.7, lamps_work_by_day = true, low = true}
	if ends[0]:
		level.left_to = Building.place(ends[0])
	if ends[1]:
		level.right_to = Building.place(ends[1])
	var nodes := [_node("Wall", "Sprite2D", 0.0, 0.0, {visibility_layer = 1, centered = false})]
	for i in 2:
		if ends[i]:
			var called := "Right" if i else "Left"
			var letter: String = SIDES.get(ends[i].get_slice("_", 2) if ends[i].get_slice_count("_") > 2 else "north", "-")
			nodes.append(_node("From" + called, "Marker2D", wide - 54.0 if i else 54.0, 316.0))
			nodes.append(_node("Sign" + called, "pixel_text", (wide - 84.0 if i else 84.0) - 6.0, TOP + 10.0, {visibility_layer = 1, text = letter + " -" if i else "- " + letter, color = {"rgba": [0.62, 0.65, 0.66, 1.0]}}))
	var risers := 0
	for one: Array in openings(hall):
		var room: String = one[1]
		var x: float = one[2]
		match one[0]:
			"vent":
				nodes.append(_node("Grille_" + room, "Sprite2D", x - 30.0, 244.0, {visibility_layer = 1, texture = {"art": "res://art/vent.png"}, centered = false}))
				nodes.append(_node("Number_" + room, "pixel_text", x + 36.0, 254.0, {visibility_layer = 1, text = _plate(room), color = {"rgba": [0.788, 0.698, 0.478, 1.0]}}))
				nodes.append(_node("Out_" + room, "vent", x, 262.0, {visibility_layer = 1, room = room, kind = Building.VENTS[room][0], grille = {"to": "../Grille_" + room}, leads_to = Building.place(room), arrive_at = "VentHere", label_at = {"xy": [0, -30]}}))
				nodes.append(_node("To_" + room, "Marker2D", x, 316.0))
			"drop":
				nodes.append(_node("Drop_" + room, "vent", x, 304.0, {visibility_layer = 1, room = room, kind = "drop", leads_to = Building.place(room), arrive_at = "ShaftHere", label_at = {"xy": [0, -46]}, grab = {"xy": [36, 14]}}))
				nodes.append(_node("Top_" + room, "Marker2D", x - 44.0, 316.0))
			"up", "down":
				risers += 1
				var up: bool = one[0] == "up"
				var again := "" if risers == 1 else str(risers)
				nodes.append(_node("Riser" + again, "duct_riser", x, 276.0 if up else 304.0, {visibility_layer = 1, above = not up, shaft = me if up else room, leads_to = Building.place(room),
					label_at = {"xy": [0, -60 if up else -46]}, grab = {"xy": [30, 60] if up else [36, 14]}}))
				nodes.append(_node("AtRiser" + again, "Marker2D", x - (0.0 if up else 44.0), 316.0))
	return {name = "".join(Array(me.split("_")).map(func(part: String) -> String: return part.capitalize())), level = level, nodes = nodes,
		wall = {base = "", kind = "duct", from = 0, to = int(wide), rooms = [{from = 0, to = int(wide), look = "", floor = ""}], had = []}}


static func _node(called: String, kind: String, x: float, y: float, more := {}) -> Dictionary:
	var p := {position = {"xy": [x, y]}}
	p.merge(more)
	return {n = called, k = kind, p = p}


## The number beside a grille, as far as there are letters for it.
static func _plate(room: String) -> String:
	if not Building.ROOMS.has(room):
		return "S" if room.begins_with("stairs") else "H"
	var number: String = Building.ROOMS[room][0]
	if number.is_valid_int():
		return number
	if PLATES.has(room):
		return PLATES[room]
	var short := ""
	for letter in number.to_upper():
		if PixelText.GLYPHS.has(letter) and short.length() < 4:
			short += letter
	return short if short else "-"


# --- the tin ---

static func paint(data: Dictionary) -> Image:
	var wide := int(data.wall.to) - int(data.wall.from)
	var left: bool = data.level.get("left_to", "") != ""
	var right: bool = data.level.get("right_to", "") != ""
	var on := Image.create_empty(wide, WallLooks.HIGH, false, Image.FORMAT_RGBA8)
	on.fill(Color("08090b"))
	var tin := Color(TINS.get(int(data.level.get("floor_number", 25)), "79818a"))
	var t := func(by: float) -> Color: return WallLooks.tone(tin, by)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(data.name)
	var a := 0 if left else 30
	var z := wide if right else wide - 30
	for band: Array in [[TOP - 8, TOP, 0.0], [TOP - 2, TOP, 0.5], [TOP, FLOOR, 0.86], [TOP, TOP + 5, 0.6], [FLOOR - 3, FLOOR, 0.66], [FLOOR, LIP, 1.0], [FLOOR, FLOOR + 1, 1.15], [LIP, LIP + 3, 1.25], [LIP + 3, LIP + 9, 0.45], [LIP + 9, LIP + 10, 0.0]]:
		WallLooks.box(on, a, band[0], z, band[1], t.call(band[2]) if band[2] else Color("191c22"))
	for y in range(TOP + 14, FLOOR - 4, 14):
		WallLooks.box(on, a, y, z, y + 1, t.call(0.83))
	for x in range(82, wide - 40, 104): # seams with their rivets
		WallLooks.box(on, x, TOP, x + 5, FLOOR, t.call(1.02))
		WallLooks.box(on, x, TOP, x + 1, FLOOR, t.call(1.2))
		WallLooks.box(on, x + 5, TOP, x + 6, FLOOR, t.call(0.55))
		for y in range(TOP + 8, FLOOR - 4, 16):
			WallLooks.box(on, x + 2, y, x + 4, y + 2, t.call(0.55))
		for y in range(FLOOR, LIP):
			var at := int(x - (y - FLOOR) * 0.8)
			WallLooks.box(on, at, y, at + 4, y + 1, t.call(1.12))
			WallLooks.box(on, at + 4, y, at + 5, y + 1, t.call(0.6))
	for i in wide / 18: # scratches
		var x := dice.randi_range(40, wide - 70)
		var y := dice.randi_range(FLOOR + 4, LIP - 4)
		WallLooks.box(on, x, y, x + dice.randi_range(6, 34), y + 1, t.call(0.88 if dice.randf() < 0.6 else 1.1))
	for i in wide / 160: # dust
		var x := dice.randi_range(60, wide - 80)
		for k in dice.randi_range(8, 30):
			WallLooks.box(on, x + k, FLOOR - 3 - dice.randi_range(0, 3), x + k + 1, FLOOR, Color("3d434c"))
	if not left:
		WallLooks.box(on, 24, TOP - 8, 34, LIP + 10, Color("23272e"))
		WallLooks.box(on, 33, TOP, 35, FLOOR, t.call(0.5))
	if not right:
		WallLooks.box(on, wide - 34, TOP - 8, wide - 24, LIP + 10, Color("23272e"))
		WallLooks.box(on, wide - 35, TOP, wide - 33, FLOOR, t.call(0.5))
	for end: Array in [[left, 0, 1], [right, wide - 1, -1]]: # the tin bends away into the dark, with a seam at the bend
		if not end[0]:
			continue
		for k in 60:
			var x: int = end[1] + k * end[2]
			WallLooks.veil(on, x, TOP - 8, x + 1, LIP + 10, Color(0, 0, 0, 0.88 - 0.88 * pow(k / 60.0, 0.8)))
		var bend: int = end[1] + 34 * end[2]
		WallLooks.box(on, bend, TOP, bend + 2, FLOOR, t.call(0.35))
		WallLooks.box(on, bend + 2, TOP, bend + 3, FLOOR, t.call(0.95))
	for node: Dictionary in data.nodes:
		var x := int(MapCodec.place_of(node).x) - int(data.wall.from)
		if node.k == "vent" and node.p.get("kind", "") == "drop" or node.k == "duct_riser" and node.p.get("above", false):
			_hole(on, x, t)
		elif node.k == "duct_riser":
			_tube(on, x, t)
	return on


## An opening in the floor of the tin.
static func _hole(on: Image, x: int, t: Callable) -> void:
	for y in range(FLOOR + 1, FLOOR + 21):
		var lean := int((y - FLOOR) * 0.8)
		if y > FLOOR + 1 and y < FLOOR + 20:
			WallLooks.box(on, x - 28 - lean, y, x + 34 - lean, y + 1, Color("08090b") if y > FLOOR + 5 else Color("23272e"))
		WallLooks.box(on, x - 30 - lean, y, x - 28 - lean, y + 1, t.call(1.25))
		WallLooks.box(on, x + 34 - lean, y, x + 36 - lean, y + 1, t.call(0.6))


## Upright tin, open towards us, up to the next floor.
static func _tube(on: Image, x: int, t: Callable) -> void:
	WallLooks.box(on, x - 32, 0, x + 32, TOP + 1, Color("191c22"))
	for band: Array in [[-29, 29, 0.62], [-29, -25, 0.95], [25, 29, 0.4], [-25, -22, 0.45]]:
		WallLooks.box(on, x + band[0], 0, x + band[1], TOP + 3, t.call(band[2]))
	for y in range(18, TOP - 4, 52):
		WallLooks.box(on, x - 29, y, x + 29, y + 4, t.call(0.8))
		WallLooks.box(on, x - 29, y + 4, x + 29, y + 5, t.call(0.35))
		for at in range(x - 22, x + 24, 12):
			WallLooks.box(on, at, y + 1, at + 2, y + 3, t.call(0.45))
	for y in 130:
		WallLooks.veil(on, x - 32, y, x + 32, y + 1, Color(0, 0, 0, 0.94 - 0.94 * pow(y / 130.0, 1.6)))
	WallLooks.box(on, x - 34, TOP - 2, x - 29, TOP + 6, t.call(1.2))
	WallLooks.box(on, x + 29, TOP - 2, x + 34, TOP + 6, t.call(0.7))
