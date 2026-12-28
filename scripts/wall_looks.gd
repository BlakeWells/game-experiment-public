class_name WallLooks
extends RefCounted
## What walls and floors can be made of, and the brushes that paint them. Everything here draws straight into a picture
## that is 400 pixels high; x counts from its left edge. Used by WallPainter.
## A look is the id of one in WALLS or FLOORS, {id, color} for one in another colour, "own:<name>" for a picture of the
## map, or a whole description {type, color, ...} as found in an old picture. "" leaves things as they are.

const HIGH := 400
const FLOOR := 292
const EDGE := 342
const SKIRT := 284
const HALL_WALL := "res://art/hallway_wall.png"

const HALLS := {
	20: {type = "hall", floor = 20, color = "a5a79c", seam = "8f9187", skirt = "1c2422"},
	21: {type = "hall", floor = 21, color = "83919a", seam = "6f7d87", skirt = "1f272c"},
	22: {type = "hall", floor = 22, color = "a89f92", seam = "9d9488", skirt = "1f1a1a"},
	23: {type = "hall", floor = 23, color = "8f979d", seam = "7a828a", skirt = "1f2328"},
	24: {type = "hall", floor = 24, color = "9aa094", seam = "7f877c", skirt = "2a2f2c"},
	25: {type = "hall", floor = 25, color = "b9aea1", seam = "9b9187", skirt = "23272e"},
	26: {type = "hall", floor = 26, color = "b3aa9c", seam = "aaa193", skirt = "23272e"},
}

## [id, label, group, description].
const WALLS := [
	["plaster_cream", "Cream plaster", "Plaster", {type = "plaster", color = "9b9187"}],
	["plaster_sand", "Sand plaster", "Plaster", {type = "plaster", color = "9a8a72"}],
	["plaster_brown", "Brown plaster", "Plaster", {type = "plaster", color = "7f7468"}],
	["plaster_rust", "Rust plaster", "Plaster", {type = "plaster", color = "8c6a50"}],
	["plaster_red", "Dark red plaster", "Plaster", {type = "plaster", color = "7c5548"}],
	["plaster_white", "Pale plaster", "Plaster", {type = "plaster", color = "a3aba8"}],
	["plaster_grey", "Grey plaster", "Plaster", {type = "plaster", color = "7f8890"}],
	["plaster_slate", "Slate plaster", "Plaster", {type = "plaster", color = "55606b"}],
	["plaster_blue", "Blue plaster", "Plaster", {type = "plaster", color = "5f7d8c"}],
	["plaster_green", "Green plaster", "Plaster", {type = "plaster", color = "4d5b52"}],
	["plaster_sage", "Sage plaster", "Plaster", {type = "plaster", color = "93a09c"}],
	["plaster_olive", "Olive plaster", "Plaster", {type = "plaster", color = "626750"}],
	["plaster_violet", "Violet plaster", "Plaster", {type = "plaster", color = "55506a"}],
	["plaster_dark", "Dark plaster", "Plaster", {type = "plaster", color = "454c52"}],
	["paper_beige", "Beige stripes", "Wallpaper", {type = "paper", color = "978c78", back = "857d74", step = 14}],
	["paper_brown", "Brown stripes", "Wallpaper", {type = "paper", color = "94806a", back = "8a7a68", step = 12}],
	["paper_rose", "Rose stripes", "Wallpaper", {type = "paper", color = "8a7468", back = "7a665c", step = 16}],
	["paper_green", "Green stripes", "Wallpaper", {type = "paper", color = "8fa08c", back = "9aa39c", step = 14}],
	["paper_blue", "Blue stripes", "Wallpaper", {type = "paper", color = "6f8090", back = "7f8890", step = 14}],
	["panel_walnut", "Walnut slats", "Panels", {type = "panel", color = "5d4032"}],
	["panel_oak", "Oak slats", "Panels", {type = "panel", color = "877564"}],
	["panel_dark", "Dark slats", "Panels", {type = "panel", color = "3d434c"}],
	["boarded_brown", "Painted boards, brown", "Panels", {type = "boarded", color = "86807a"}],
	["boarded_grey", "Painted boards, grey", "Panels", {type = "boarded", color = "777d80"}],
	["boarded_green", "Painted boards, green", "Panels", {type = "boarded", color = "66705f"}],
	["steel", "Steel sheets", "Panels", {type = "steel", color = "565f6a"}],
	["steel_rust", "Rusty sheets", "Panels", {type = "steel", color = "6b5a4e"}],
	["steel_army", "Army green sheets", "Panels", {type = "steel", color = "59624f"}],
	["bath_teal", "Teal tiles", "Tiles", {type = "bath", color = "2f5a60"}],
	["bath_green", "Green tiles", "Tiles", {type = "bath", color = "3f5a48"}],
	["bath_blue", "Blue tiles", "Tiles", {type = "bath", color = "3f6a7c"}],
	["bath_navy", "Navy tiles", "Tiles", {type = "bath", color = "3a3f58"}],
	["bath_red", "Red tiles", "Tiles", {type = "bath", color = "8a3f34"}],
	["bath_brown", "Brown tiles", "Tiles", {type = "bath", color = "5f5a48"}],
	["bath_black", "Black tiles", "Tiles", {type = "bath", color = "2f343c"}],
	["bath_white", "White tiles", "Tiles", {type = "bath", color = "8d9396"}],
	["concrete", "Concrete", "Concrete", {type = "concrete", color = "6d7274"}],
	["concrete_light", "Light concrete", "Concrete", {type = "concrete", color = "7b7f82"}],
	["concrete_warm", "Warm concrete", "Concrete", {type = "concrete", color = "857f78"}],
	["concrete_green", "Damp concrete", "Concrete", {type = "concrete", color = "6a716c"}],
	["concrete_dark", "Dark concrete", "Concrete", {type = "concrete", color = "4e5457"}],
	["hall_25", "Hall of floor 25, beige", "Halls", HALLS[25]],
	["hall_24", "Hall of floor 24, green below", "Halls", HALLS[24]],
	["hall_23", "Hall of floor 23, steel below", "Halls", HALLS[23]],
	["hall_26", "Hall of floor 26, walnut below", "Halls", HALLS[26]],
	["hall_22", "Hall of floor 22, walnut panels below", "Halls", HALLS[22]],
	["hall_21", "Hall of floor 21, once under water", "Halls", HALLS[21]],
	["hall_20", "Hall of floor 20, green stone below", "Halls", HALLS[20]],
	["slats", "Hall slats", "Halls", {type = "slats", color = "6d5346"}],
]
const FLOORS := [
	["wood", "Dark wood", "Wood", {type = "boards", color = "6c5444"}],
	["wood_warm", "Warm wood", "Wood", {type = "boards", color = "765a48"}],
	["oak", "Oak", "Wood", {type = "boards", color = "877564"}],
	["wood_grey", "Grey wood", "Wood", {type = "boards", color = "62605c"}],
	["wood_black", "Black wood", "Wood", {type = "boards", color = "423a37"}],
	["tiles_grey", "Grey tiles", "Tiles", {type = "tiles", color = "79818a"}],
	["tiles_dark", "Dark tiles", "Tiles", {type = "tiles", color = "54595c"}],
	["tiles_green", "Green tiles", "Tiles", {type = "tiles", color = "8a968c"}],
	["tiles_brown", "Brown tiles", "Tiles", {type = "tiles", color = "7a6656"}],
	["tiles_white", "White tiles", "Tiles", {type = "tiles", color = "a4a9a8"}],
	["concrete", "Bare concrete", "Concrete", {type = "bare", color = "5b5f60"}],
	["concrete_warm", "Warm concrete", "Concrete", {type = "bare", color = "6a645e"}],
	["carpet_teal", "Teal carpet", "Carpet", {type = "carpet", color = "46555a"}],
	["carpet_red", "Red carpet", "Carpet", {type = "carpet", color = "5e3f3d"}],
	["carpet_grey", "Grey carpet", "Carpet", {type = "carpet", color = "4b5057"}],
	["carpet_brown", "Brown carpet", "Carpet", {type = "carpet", color = "5a4c40"}],
	["hall_25", "Hall of floor 25", "Halls", {type = "slabs", color = "626a74", seam = "4e555f"}],
	["hall_24", "Hall of floor 24", "Halls", {type = "slabs", color = "5b5f60", seam = "474c4e"}],
	["hall_23", "Hall of floor 23", "Halls", {type = "slabs", color = "53595f", seam = "40464c"}],
	["hall_22", "Hall of floor 22", "Halls", {type = "carpet", color = "5e3f3d", seam = "583b39"}],
	["hall_21", "Hall of floor 21", "Halls", {type = "slabs", color = "4c5860", seam = "3d484f"}],
	["hall_20", "Hall of floor 20", "Halls", {type = "slabs", color = "6b6f6c", seam = "575b58"}],
]
## For places that are one whole painting: a breath of colour over all of it.
const TINTS := [
	["tint_cold", "Colder", "Tint", {type = "tint", color = "3a5a7a"}],
	["tint_green", "Mouldy", "Tint", {type = "tint", color = "4a6a48"}],
	["tint_warm", "Warmer", "Tint", {type = "tint", color = "8a6440"}],
	["tint_red", "Rusty", "Tint", {type = "tint", color = "7a3a30"}],
	["tint_dark", "Darker", "Tint", {type = "tint", color = "08090b"}],
]
const TINTS_BY := 0.3

static var _specks := {}
static var _slab_tiles := {}


## A look as a whole description, or {} for "".
static func resolve(look: Variant, among: Array = WALLS) -> Dictionary:
	if look is Dictionary:
		if look.has("type"):
			return look
		var plain := resolve(look.get("id", ""), among).duplicate()
		if plain and look.has("color"):
			plain.color = str(look.color).trim_prefix("#").left(6)
			plain.erase("seam")
		return plain
	if str(look).begins_with("own:"):
		return {type = "own", name = str(look).trim_prefix("own:"), color = "7f7468"}
	for one: Array in among:
		if one[0] == look:
			return one[3]
	return {}


## The id of the look in the list that comes nearest to a description, or "".
static func nearest(look: Dictionary, among: Array = WALLS) -> String:
	var best := ""
	var off := 1000.0
	for one: Array in among:
		if look and one[3].type == look.type and one[3].get("floor", 0) == look.get("floor", 0):
			var a := Color(one[3].color)
			var b := Color(look.color)
			var far := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
			if far < off:
				off = far
				best = one[0]
	return best


static func tone(color: Color, by: float) -> Color:
	return Color(minf(color.r * by, 1.0), minf(color.g * by, 1.0), minf(color.b * by, 1.0))


static func box(on: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	if x1 > x0 and y1 > y0:
		on.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0).intersection(Rect2i(Vector2i.ZERO, on.get_size())), color)


## Single pixels of another colour, so many of a hundred.
static func speck(on: Image, x0: int, y0: int, x1: int, y1: int, color: Color, share: float) -> void:
	var key := "%s %s" % [color.to_html(false), share]
	if not _specks.has(key):
		var tile := Image.create_empty(256, 192, false, Image.FORMAT_RGBA8)
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(key)
		for i in int(256 * 192 * share):
			tile.set_pixel(dice.randi_range(0, 255), dice.randi_range(0, 191), color)
		_specks[key] = tile
	cover(on, _specks[key], x0, y0, x1, y1)


## Lays a tile over an area again and again. Its pattern starts at the left edge of the whole picture.
static func cover(on: Image, tile: Image, x0: int, y0: int, x1: int, y1: int, from := 0, from_y := 0) -> void:
	var size := tile.get_size()
	var x := x0
	while x < x1:
		var into := posmod(x - from, size.x)
		var wide := mini(size.x - into, x1 - x)
		var y := y0
		while y < y1:
			var down := posmod(y - from_y, size.y)
			var high := mini(size.y - down, y1 - y)
			on.blend_rect(tile, Rect2i(into, down, wide, high), Vector2i(x, y))
			y += high
		x += wide


static func shade(on: Image, x0: int, y0: int, x1: int, y1: int, by: float) -> void:
	veil(on, x0, y0, x1, y1, Color(0, 0, 0, 1.0 - by) if by < 1.0 else Color(1, 1, 1, (by - 1.0) * 0.6))


static func veil(on: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	if x1 <= x0 or y1 <= y0:
		return
	var glass := Image.create_empty(x1 - x0, y1 - y0, false, Image.FORMAT_RGBA8)
	glass.fill(color)
	on.blend_rect(glass, Rect2i(0, 0, x1 - x0, y1 - y0), Vector2i(x0, y0))


# --- walls ---

## Paints the wall from `top` down to the floor. `from` is where its room begins, which patterns count from.
static func wall(on: Image, x0: int, x1: int, top: int, look: Dictionary, from: int) -> void:
	var color := Color(look.color)
	from += int(look.get("off", 0))
	match look.type:
		"plaster":
			_plaster(on, x0, x1, top, color)
		"paper":
			_plaster(on, x0, x1, top, Color(look.get("back", look.color)))
			var step := int(look.get("step", 14))
			for x in range(from, x1, step):
				box(on, maxi(x, x0), top + 4, mini(x + step / 2, x1), SKIRT, color)
				if x >= x0:
					box(on, x, top + 4, x + 1, SKIRT, tone(color, 0.86))
		"panel":
			_plaster(on, x0, x1, top, color)
			box(on, x0, top + 4, x1, SKIRT, color)
			for x in range(from, x1, 8):
				if x >= x0:
					box(on, x, top + 4, mini(x + 2, x1), SKIRT, tone(color, 0.62))
					box(on, x + 2, top + 4, mini(x + 3, x1), SKIRT, tone(color, 1.25))
		"boarded":
			_plaster(on, x0, x1, top, color)
			for x in range(from, x1, 9):
				if x >= x0:
					box(on, x, top, x + 1, SKIRT, tone(color, 0.88))
		"steel":
			box(on, x0, top, x1, FLOOR, color)
			for x in range(from + 34, x1, 46):
				if x >= x0:
					box(on, x, top, x + 1, FLOOR, tone(color, 0.71))
					box(on, x + 1, top, mini(x + 2, x1), FLOOR, tone(color, 1.22))
			box(on, x0, top + 60, x1, top + 61, tone(color, 0.71))
		"bath":
			_bath(on, x0, x1, top, look, from)
		"concrete":
			box(on, x0, top, x1, FLOOR, color)
			speck(on, x0, top, x1, FLOOR, tone(color, 0.93), 0.05)
			for x in range(from + 97, x1, 97):
				if x >= x0:
					box(on, x, top, x + 1, 288, tone(color, 0.8))
			for y: int in [168, 226]:
				box(on, x0, y, x1, y + 1, tone(color, 0.86))
			box(on, x0, 288, x1, FLOOR, Color("2a2d31"))
		"hall":
			_hall(on, x0, x1, top, look)
		"slats":
			_slats(on, x0, x1, top, from, look)
		"own":
			_own(on, x0, x1, top, look, from)


static func _plaster(on: Image, x0: int, x1: int, top: int, color: Color) -> void:
	box(on, x0, top, x1, FLOOR, color)
	speck(on, x0, top, x1, FLOOR, tone(color, 0.95), 0.03)
	box(on, x0, top, x1, top + 4, tone(color, 1.14))
	_skirting(on, x0, x1, Color("23272e"), Color("101216"))


static func _skirting(on: Image, x0: int, x1: int, color: Color, below: Color) -> void:
	box(on, x0, SKIRT, x1, 290, color)
	box(on, x0, 290, x1, FLOOR, below)


static func _bath(on: Image, x0: int, x1: int, top: int, look: Dictionary, from: int) -> void:
	var upper := Color(look.get("upper", "9ea4a8"))
	var lower := Color(look.color)
	box(on, x0, top, x1, FLOOR, upper)
	_brick(on, x0, x1, top, FLOOR, tone(upper, 0.83), from)
	box(on, x0, 232, x1, SKIRT, lower)
	_brick(on, x0, x1, 232, SKIRT, tone(lower, 0.78), from)
	box(on, x0, 230, x1, 232, tone(upper, 1.35))
	box(on, x0, SKIRT, x1, FLOOR, Color("4e555f"))


static func _brick(on: Image, x0: int, x1: int, y0: int, y1: int, joint: Color, from: int) -> void:
	for y in range(82, y1, 10):
		if y + 10 <= y0:
			continue
		box(on, x0, maxi(y, y0), x1, maxi(y, y0) + 1, joint)
		for x in range(from + (y / 10 % 2) * 8, x1, 16):
			if x >= x0:
				box(on, x, maxi(y, y0), x + 1, mini(y + 10, y1), joint)


static func _hall(on: Image, x0: int, x1: int, top: int, look: Dictionary) -> void:
	var color := Color(look.color)
	box(on, x0, top, x1, SKIRT, color)
	_each(on, x0, x1, 54, 108, top, SKIRT, Color(look.seam) if look.has("seam") else tone(color, 0.84))
	match int(look.get("floor", 25)):
		24: # painted panel below
			box(on, x0, 238, x1, SKIRT, Color("6f786f"))
			box(on, x0, 236, x1, 238, Color("4c544e"))
		26: # walnut below a brass line
			box(on, x0, 232, x1, SKIRT, Color("5d4032"))
			_each(on, x0, x1, 6, 12, 234, SKIRT, Color("4a3228"))
			box(on, x0, 230, x1, 232, Color("b59a5c"))
			box(on, x0, 232, x1, 233, Color("4a3228"))
		23: # steel sheets up to the hip, and a yellow line
			box(on, x0, 226, x1, SKIRT, Color("5a646d"))
			box(on, x0, 224, x1, 226, Color("3a4149"))
			box(on, x0, 226, x1, 227, Color("76818a"))
			box(on, x0, 232, x1, 235, Color("a08a45"))
			box(on, x0, 235, x1, 236, Color("46505a"))
			_each(on, x0, x1, 20, 72, 227, SKIRT, Color("434c55"))
			_each(on, x0, x1, 21, 72, 227, SKIRT, Color("6b757e"))
			for off: int in [14, 15, 24, 25]:
				for y: int in [240, 276]:
					_each(on, x0, x1, off + 1, 72, y, y + 2, Color("3a4149"))
		22: # walnut in wide panels between two brass lines
			for band: Array in [[232, SKIRT, "4c342a"], [230, 232, "b59a5c"], [232, 233, "34221b"], [281, 282, "8a7443"]]:
				box(on, x0, band[0], x1, band[1], Color(band[2]))
			for k in 46:
				_each(on, x0, x1, 4 + k, 54, 239, 276, Color("34221b" if k == 0 else "6e4e3f" if k == 45 else "563c31"))
				_each(on, x0, x1, 4 + k, 54, 239, 240, Color("34221b"))
				if k > 0:
					_each(on, x0, x1, 4 + k, 54, 275, 276, Color("6e4e3f"))
		21: # the water stood up to the hip, and left a line
			box(on, x0, 244, x1, SKIRT, Color("65747c"))
			for x in range(x0, x1):
				var high := 240 - int(3.0 + 2.5 * sin(x / 37.0) + 1.5 * sin(x / 11.0))
				box(on, x, high, x + 1, high + 1, Color("4a575f"))
				box(on, x, high + 1, x + 1, 244, Color("5c6a72"))
		20: # green stone below a brass line
			box(on, x0, 226, x1, SKIRT, Color("3f5048"))
			box(on, x0, 222, x1, 226, Color("a58d54"))
			box(on, x0, 222, x1, 223, Color("c4ab6c"))
			box(on, x0, 226, x1, 227, Color("2c3a34"))
			_each(on, x0, x1, 30, 60, 227, SKIRT, Color("33423b"))
	_skirting(on, x0, x1, Color(look.get("skirt", "23272e")), Color("3d434c"))


## An upright line every so often, counted from the left edge of the picture.
static func _each(on: Image, x0: int, x1: int, first: int, every: int, y0: int, y1: int, color: Color) -> void:
	for x in range(x0 + posmod(first - x0, every), x1, every):
		box(on, x, y0, x + 1, y1, color)


static func _slats(on: Image, x0: int, x1: int, top: int, from: int, look: Dictionary) -> void:
	var old := picture(HALL_WALL)
	var main := Color(look.color)
	for x in range(x0, x1):
		var seen := old.get_pixel(1168 + posmod(x - from, 6), 120)
		box(on, x, top, x + 1, SKIRT, seen if look.color == "6d5346" else tone(main, seen.v / 0.43))
	_skirting(on, x0, x1, Color("23272e"), Color("3d434c"))


static func _own(on: Image, x0: int, x1: int, top: int, look: Dictionary, from: int) -> void:
	_plaster(on, x0, x1, top, Color(look.color))
	var mine := GameMap.own_picture(look.name)
	if mine:
		var tile := mine.get_image()
		if tile.is_compressed():
			tile.decompress()
		tile.convert(Image.FORMAT_RGBA8)
		cover(on, tile, x0, top, x1, SKIRT, from, top)


# --- floors ---

static func ground(on: Image, x0: int, x1: int, look: Dictionary, from: int) -> void:
	var color := Color(look.color)
	match look.type:
		"boards":
			_boards(on, x0, x1, color, from)
		"tiles":
			box(on, x0, FLOOR, x1, EDGE, color)
			_slanted(on, x0, x1, 20, 30, tone(color, 0.7), from)
			for y: int in [FLOOR + 12, FLOOR + 28]:
				box(on, x0, y, x1, y + 1, tone(color, 0.78))
		"slabs", "carpet":
			if not _slab_tiles.has(look):
				_slab_tiles[look] = _slab_tile(look, color)
			cover(on, _slab_tiles[look], x0, FLOOR, x1, EDGE, 0, FLOOR)
		"bare":
			box(on, x0, FLOOR, x1, EDGE, color)
			speck(on, x0, FLOOR, x1, EDGE, tone(color, 0.93), 0.07)
			speck(on, x0, FLOOR, x1, EDGE, tone(color, 1.08), 0.05)
			_slanted(on, x0, x1, 40, 260, tone(color, 0.72), from)
		"own":
			box(on, x0, FLOOR, x1, EDGE, color)
			var mine := GameMap.own_picture(look.name)
			if mine:
				var tile := mine.get_image()
				if tile.is_compressed():
					tile.decompress()
				tile.convert(Image.FORMAT_RGBA8)
				cover(on, tile, x0, FLOOR, x1, EDGE, from, FLOOR)


static func _boards(on: Image, x0: int, x1: int, color: Color, from: int) -> void:
	var dice := RandomNumberGenerator.new()
	for row: Array in [[FLOOR, 304], [304, 320], [320, EDGE]]:
		box(on, x0, row[0], x1, row[1], color)
		dice.seed = row[0] + from
		for x in range(from + (row[0] * 37) % 70, x1, 92):
			box(on, maxi(x + 1, x0), row[0], mini(x + dice.randi_range(30, 90), x1), row[1], tone(color, 0.9))
			if x >= x0:
				box(on, x, row[0], x + 1, row[1], tone(color, 0.6))
		box(on, x0, row[0], x1, row[0] + 1, tone(color, 0.65))


static func _slanted(on: Image, x0: int, x1: int, first: int, every: int, color: Color, from: int) -> void:
	for x in range(from + first - every, x1 + 60, every):
		for y in range(FLOOR, EDGE):
			var at := int(x - (y - FLOOR) * 0.8)
			if at >= x0 and at < x1:
				on.set_pixel(at, y, color)


static func _slab_tile(look: Dictionary, color: Color) -> Image:
	var tile := Image.create_empty(224, EDGE - FLOOR, false, Image.FORMAT_RGBA8)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for y in range(0, EDGE - FLOOR, 3):
		for x in range(0, 224, 4):
			tile.fill_rect(Rect2i(x, y, 4, 3), tone(color, 1.0 + 0.035 * (dice.randf() - 0.5)))
	var joint := Color(look.seam) if look.has("seam") else tone(color, 0.94 if look.type == "carpet" else 0.8)
	for x in range(16, 224 + 56, 56):
		for y in EDGE - FLOOR:
			tile.set_pixel(posmod(int(x - y * 0.8), 224), y, joint)
	if look.type == "slabs":
		for y: int in [13, 30]:
			veil(tile, 0, y, 224, y + 1, Color(0, 0, 0, 0.12))
	return tile


# --- above the ceiling and below the floor ---

static func shell(on: Image, x0: int, x1: int, hall: bool, top := 112) -> void:
	box(on, x0, 0, x1, HIGH, Color("08090b"))
	if hall:
		for band: Array in [[77, 81, "79818a"], [81, 85, "626a74"], [40, 77, "101216"], [46, 66, "2f343c"], [46, 48, "4e555f"], [63, 66, "191c22"]]:
			box(on, x0, band[0], x1, band[1], Color(band[2]))
		for k in 5:
			_each(on, x0, x1, 28 + k, 84, 44, 68, Color("3d434c" if k < 4 else "191c22"))
		for band: Array in [[70, 72, "47342a"], [73, 75, "23272e"], [22, 40, "191c22"], [38, 40, "2f343c"]]:
			box(on, x0, band[0], x1, band[1], Color(band[2]))
		for k in 30:
			_each(on, x0, x1, 240 + k, 420, 52, 60, Color("3d434c" if k % 4 < 2 else "101216"))
		for band: Array in [[EDGE, EDGE + 3, "3d434c"], [EDGE + 3, EDGE + 26, "23272e"], [EDGE + 10, EDGE + 12, "191c22"], [EDGE + 26, EDGE + 28, "101216"]]:
			box(on, x0, band[0], x1, band[1], Color(band[2]))
		return
	if top == 112:
		box(on, x0, 60, x1, top, Color("191c22"))
		speck(on, x0, 60, x1, top, Color("23272e"), 0.05)
		for band: Array in [[top - 6, top, "2f343c"], [72, 77, "3d434c"], [72, 73, "4e555f"], [84, 87, "47342a"]]:
			box(on, x0, band[0], x1, band[1], Color(band[2]))
		for k in 5:
			_each(on, x0, x1, 60 + k, 150, 69, 80, Color("4e555f"))
	else: # a closet: nothing above but the beam
		box(on, x0, top - 5, x1, top, Color("2f343c"))
	box(on, x0, EDGE, x1, EDGE + 3, Color("3d434c"))
	box(on, x0, EDGE + 3, x1, EDGE + 26, Color("23272e"))
	speck(on, x0, EDGE + 3, x1, EDGE + 26, Color("191c22"), 0.07)


static func picture(path: String) -> Image:
	var image := (load(path) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image
