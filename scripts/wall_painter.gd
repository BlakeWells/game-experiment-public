class_name WallPainter
extends RefCounted
## Paints the wall of a place from what its map file says: which rooms it has, what their walls and floors are made of, and
## where the nodes of the place need an opening. What nobody touched is copied from the old picture to the pixel.
##
## data.wall is the recipe: {base = the old picture or "", kind, from = x of its left edge, to = of its right one,
## rooms = [{from, to, look, floor, was = [from, to] in the old picture, shift, seen, seen_floor}], had = [[kind, x]]}.
## `look` and `floor` are those of WallLooks; "" keeps what is there. `seen` and `seen_floor` describe what the old picture
## shows. `shift` is how far a room was moved with all that is in it. Between two rooms that do not touch stands a wall with
## a doorway; rooms that touch only change their finish. `had` are the openings that the old picture already has.

const HIGH := 400
const POST := 12
## The outer walls, which belong to no room.
const ENDS := {"flat": 40, "hall": 16, "closet": 40}
const TOPS := {"flat": 112, "hall": 85, "closet": 150}
## A closet has black around it, since the view is wider than the room.
const AROUND := 400
## How much of the picture each opening takes: left and right of its x, top and bottom.
const TAKES := {
	"window": [-8, 115, 136, 236], "balcony": [-6, 116, 135, 293], "slit": [-6, 50, 145, 179], "big": [-10, 254, 100, 233],
	"front": [-5, 63, 142, 292], "door": [-5, 95, 137, 292], "lift": [-22, 126, 85, 292], "niche": [-1, 67, 136, 292], "exit": [-2, 49, 150, 292],
}
const DARK := Color("191c22")
## How many columns next to an opening are looked at, to go on with them where it was.
const BESIDE := 8

static var _cut := {}


# --- what there is ---

static func looks(kind: String) -> Array:
	return _listed(WallLooks.WALLS if ENDS.has(kind) else [] if kind == "duct" else WallLooks.TINTS, "Halls" if kind == "hall" else "")


static func floors(kind: String) -> Array:
	return _listed(WallLooks.FLOORS if ENDS.has(kind) else [], "Halls" if kind == "hall" else "")


static func _listed(all: Array, first: String) -> Array:
	var found := all.map(func(one: Array) -> Dictionary: return {id = one[0], label = one[1], group = one[2]})
	return found.filter(func(one: Dictionary) -> bool: return one.group == first) + found.filter(func(one: Dictionary) -> bool: return one.group != first)


## What a room looks like now, in words.
static func label_of(room: Dictionary, of_floor := false) -> String:
	var look: Variant = room.get("floor" if of_floor else "look", "")
	var among: Array = WallLooks.FLOORS if of_floor else WallLooks.WALLS + WallLooks.TINTS
	if str(look).begins_with("own:"):
		return "Own picture"
	var id: String = look if look is String and look else look.get("id", "") if look is Dictionary else WallLooks.nearest(room.get("seen_floor" if of_floor else "seen", {}), among)
	for one: Array in among:
		if one[0] == id:
			return one[1] if look else one[1] + ", as it was"
	return "As it was"


## 48 by 32.
static func swatch(look: Variant, of_floor := false) -> ImageTexture:
	var image := Image.create_empty(96, HIGH, false, Image.FORMAT_RGBA8)
	var part := Rect2i(0, 200, 96, 64)
	var about := WallLooks.resolve(look, WallLooks.FLOORS if of_floor else WallLooks.WALLS + WallLooks.TINTS)
	if about.is_empty():
		image.fill(Color("2f343c"))
	elif of_floor:
		WallLooks.ground(image, 0, 96, about, 0)
		part = Rect2i(0, 292, 72, 48)
	elif about.type == "tint":
		image.fill(Color("7f8890").lerp(Color(about.color), WallLooks.TINTS_BY))
	else:
		WallLooks.wall(image, 0, 96, 85, about, 0)
	image = image.get_region(part)
	image.resize(48, 32, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


# --- recipes ---

static func kind_of(data: Dictionary) -> String:
	var level: Dictionary = data.get("level", {})
	var base := _base_of(data).get_file()
	if level.get("low", false):
		return "duct"
	if level.get("outdoors", false) or "roof." in base or "roof_" in base or "escape" in base:
		return "roof"
	if "stairs" in base or level.has("steps"):
		return "stairs"
	if data.nodes.any(func(node: Dictionary) -> bool: return node.k == "closet_exit"):
		return "closet"
	return "hall" if level.get("ceiling", 85.0) == 85.0 else "flat"


static func _base_of(data: Dictionary) -> String:
	return MapCodec.called(data, "Wall").get("p", {}).get("texture", {}).get("art", "")


## A place that nobody has painted yet. A closet is `width` wide between its outer edges.
static func new_recipe(kind: String, width: float, look: Variant = "", ground: Variant = "") -> Dictionary:
	var end: int = ENDS.get(kind, 0)
	var room := {from = end, to = int(width) - end, look = look if look else {"hall": "hall_25", "closet": "plaster_brown"}.get(kind, "plaster_cream"), floor = ground if ground else "hall_25" if kind == "hall" else "wood"}
	var around: int = AROUND if kind == "closet" else 0
	return {base = "", kind = kind, from = -around, to = int(width) + around, rooms = [room], had = []}


## What the picture of a place from the game shows.
static func recipe_of(data: Dictionary) -> Dictionary:
	var kind := kind_of(data)
	var base := _base_of(data)
	var wall := MapCodec.called(data, "Wall")
	if base == "" or not ResourceLoader.exists(base):
		return new_recipe(kind, data.get("level", {}).get("width", 1680.0))
	var image := WallLooks.picture(base)
	var from := roundi(MapCodec.place_of(wall).x)
	var recipe := {base = base, kind = kind, from = from, to = from + image.get_width(), rooms = [], had = _openings(data, kind)}
	if not ENDS.has(kind):
		recipe.rooms = [_room(recipe.from, recipe.to)]
		return recipe
	var end: int = ENDS[kind] + (AROUND if kind == "closet" else 0)
	var x: int = recipe.from + end
	for post: int in _posts(image) if kind == "flat" else []:
		recipe.rooms.append(_room(x, post + from))
		x = post + from + POST
	recipe.rooms.append(_room(x, recipe.to - end))
	for room: Dictionary in recipe.rooms:
		room.seen = _see_wall(image, room, recipe)
		room.seen_floor = _see_floor(image, room, from)
	return recipe


static func _room(from: int, to: int) -> Dictionary:
	return {from = from, to = to, look = "", floor = "", was = [from, to], shift = 0}


## Where the inner walls stand in an old picture: grey sills across the whole floor.
static func _posts(image: Image) -> Array[int]:
	var found: Array[int] = []
	var x := 41
	while x < image.get_width() - 41:
		if [296, 310, 335].all(func(y: int) -> bool: return _near(image.get_pixel(x, y), Color("4e555f"), 0.02)) and [296, 310, 335].all(func(y: int) -> bool: return _near(image.get_pixel(x + POST - 1, y), Color("4e555f"), 0.02)):
			found.append(x)
			x += POST
		x += 1
	return found


static func _near(a: Color, b: Color, by := 0.05) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) <= by * 3.0


# --- changing a recipe, for the map maker ---

## Which room a spot is in, or -1.
static func room_at(recipe: Dictionary, x: float) -> int:
	for i in recipe.rooms.size():
		if x >= recipe.rooms[i].from and x < recipe.rooms[i].to:
			return i
	return -1


## Divides a room. With a wall it needs a SideDoor at that x, or it is an open doorway. False when there is no space.
static func split(recipe: Dictionary, x: int, wall := true) -> bool:
	var i := room_at(recipe, x)
	if i < 0 or x - recipe.rooms[i].from < 40 or recipe.rooms[i].to - x < 40 + POST:
		return false
	var left: Dictionary = recipe.rooms[i]
	var right := left.duplicate(true)
	left.to = x
	right.from = x + (POST if wall else 0)
	recipe.rooms.insert(i + 1, right)
	return true


## Takes the border right of a room away. The room on the left keeps its finish and gets all of the space.
static func merge(recipe: Dictionary, i: int) -> void:
	recipe.rooms[i].to = recipe.rooms[i + 1].to
	recipe.rooms.remove_at(i + 1)


## Moves the border right of a room. What stands in the rooms stays where it is.
static func move_border(recipe: Dictionary, i: int, to: int) -> int:
	var left: Dictionary = recipe.rooms[i]
	var right: Dictionary = recipe.rooms[i + 1]
	var gap: int = right.from - left.to
	left.to = clampi(to, left.from + 40, right.to - gap - 40)
	right.from = left.to + gap
	return left.to


## Moves the right end of a place.
static func resize(recipe: Dictionary, width: int) -> void:
	var around: int = AROUND if recipe.kind == "closet" else 0
	recipe.to = maxi(width, recipe.rooms[-1].from + ENDS.get(recipe.kind, 0) + 60) + around
	recipe.rooms[-1].to = recipe.to - around - ENDS.get(recipe.kind, 0)


## Makes one room wider or narrower and moves all rooms behind it along. Whoever calls it moves the nodes from `the old end`
## on by what this gives back.
static func widen(recipe: Dictionary, i: int, by: int) -> int:
	by = maxi(by, 60 - (recipe.rooms[i].to - recipe.rooms[i].from))
	recipe.rooms[i].to += by
	for k in range(i + 1, recipe.rooms.size()):
		recipe.rooms[k].from += by
		recipe.rooms[k].to += by
		recipe.rooms[k].shift = recipe.rooms[k].get("shift", 0) + by
	recipe.to += by
	return by


# --- openings ---

## [kind, x] of everything that the wall makes way for.
static func _openings(data: Dictionary, kind: String) -> Array:
	var found := []
	for node: Dictionary in data.nodes:
		if node.has("in"):
			continue
		var p: Dictionary = node.get("p", {})
		var x := MapCodec.place_of(node).x
		match node.k:
			"window_light":
				var panes := []
				for part: Array in p.get("panes", {}).get("points", [[111, 159], [162, 209]]):
					panes.append([roundi(part[0] + x), roundi(part[1] + x)])
				if panes.is_empty() or kind in ["roof", "stairs", "duct"]:
					continue
				var first: int = panes[0][1] - panes[0][0]
				found.append(["big" if panes.size() > 2 else "slit" if panes.size() == 1 else "balcony" if panes[1][0] - panes[0][1] == 2 else "window", panes[0][0]])
			"lift":
				found.append(["lift", roundi(x) - 45])
			"closet":
				if p.get("bare", false):
					found.append(["niche", roundi(x) - 33])
			"Sprite2D":
				var art: String = p.get("texture", {}).get("art", "").get_file().get_basename()
				if art == "closet_door":
					found.append(["exit", roundi(x)])
				elif (art == "door" or art.begins_with("door_")) and not p.get("centered", true) and MapCodec.place_of(node).y > 120.0 and (art in ["door", "door_broken"] or MapCodec.picture(p.texture.art).get_width() == 58):
					found.append(["door" if kind == "hall" else "front", roundi(x)])
	return found


static func _cut_opening(on: Image, kind: String, x: int, top: int) -> void:
	match kind:
		"window":
			WallLooks.box(on, x - 4, 136, x + 111, 232, DARK)
			WallLooks.box(on, x - 8, 232, x + 115, 236, Color("bdbfbd"))
			WallLooks.box(on, x, 139, x + 52, 229, Color.TRANSPARENT)
			WallLooks.box(on, x + 55, 139, x + 107, 229, Color.TRANSPARENT)
		"balcony":
			WallLooks.box(on, x - 5, 135, x + 115, 292, Color("23272e"))
			WallLooks.box(on, x - 5, 135, x + 115, 137, Color("4e555f"))
			WallLooks.box(on, x - 6, 290, x + 116, 293, Color("8d9396"))
			WallLooks.box(on, x, 140, x + 110, 289, Color.TRANSPARENT)
		"slit":
			WallLooks.box(on, x - 5, 145, x + 49, 177, DARK)
			WallLooks.box(on, x - 3, 147, x + 47, 175, Color("8d9396"))
			WallLooks.box(on, x - 3, 147, x + 47, 148, Color("b8bdbf"))
			WallLooks.box(on, x - 6, 175, x + 50, 179, Color("bdbfbd"))
			WallLooks.box(on, x - 6, 178, x + 50, 179, Color("838a91"))
			WallLooks.box(on, x, 151, x + 44, 171, Color.TRANSPARENT)
		"big":
			WallLooks.box(on, x - 7, 100, x + 251, 230, Color("3d434c"))
			WallLooks.box(on, x - 4, 102, x + 248, 228, DARK)
			WallLooks.box(on, x - 10, 227, x + 254, 232, Color("bdbfbd"))
			WallLooks.box(on, x - 10, 231, x + 254, 233, Color("838a91"))
			for i in 4:
				WallLooks.box(on, x + i * 62, 105, x + i * 62 + 58, 226, Color.TRANSPARENT)
		"front":
			WallLooks.box(on, x - 5, 142, x + 63, 292, DARK)
		"exit":
			WallLooks.box(on, x - 2, 150, x + 49, 292, DARK)
		"door":
			_stick(on, Rect2i(254, 137, 68, 155), Vector2i(x - 5, 137))
			_stick(on, Rect2i(330, 184, 24, 42), Vector2i(x + 71, 184))
		"lift":
			_stick(on, Rect2i(504, top, 148, 292 - top), Vector2i(x - 22, top))
		"niche":
			_niche(on, x)


## A piece of the old hall without the wall around it.
static func _stick(on: Image, part: Rect2i, at: Vector2i) -> void:
	if not _cut.has(part):
		var piece := WallLooks.picture(WallLooks.HALL_WALL).get_region(part)
		for y in part.size.y:
			for x in part.size.x:
				if _near(piece.get_pixel(x, y), Color("b9aea1"), 0.034):
					piece.set_pixel(x, y, Color.TRANSPARENT)
		_cut[part] = piece
	on.blend_rect(_cut[part], Rect2i(Vector2i.ZERO, part.size), at)


## A recess for the pipes: the wall goes on inside it, darker, with no frame, so nobody takes it for a door.
static func _niche(on: Image, x: int) -> void:
	WallLooks.shade(on, x, 137, x + 66, 292, 0.56)
	for i in 9: # the sides run to the back, and the light comes from above on the right
		WallLooks.shade(on, x + i, 137, x + i + 1, 292 - i / 2, 0.55)
		WallLooks.shade(on, x + 65 - i, 137, x + 66 - i, 292 - i / 2, 1.38)
	WallLooks.box(on, x, 137, x + 66, 143, DARK)
	WallLooks.box(on, x + 9, 286, x + 57, 292, Color("3d434c"))
	WallLooks.box(on, x + 9, 285, x + 57, 286, DARK)
	for pipe: Array in [[x + 42, "59616b", "7c858e"], [x + 34, "6b4a3a", "8a6650"]]:
		var at: int = pipe[0]
		WallLooks.box(on, at, 143, at + 5, 286, Color(pipe[1]))
		WallLooks.box(on, at + 1, 143, at + 2, 286, Color(pipe[2]))
		WallLooks.box(on, at + 5, 143, at + 6, 286, DARK)
		for y: int in [164, 232]:
			WallLooks.box(on, at - 1, y, at + 6, y + 3, Color(pipe[2]))
			WallLooks.box(on, at - 1, y + 3, at + 6, y + 4, Color("23272e"))
	for side: int in [x - 1, x + 66]:
		WallLooks.shade(on, side, 137, side + 1, 292, 1.14)
	WallLooks.shade(on, x - 1, 136, x + 67, 137, 1.1)


# --- painting ---

static func paint(data: Dictionary) -> Image:
	var recipe: Dictionary = data.get("wall", {})
	if recipe.is_empty():
		recipe = recipe_of(data)
	if recipe.kind == "duct" and recipe.get("base", "") == "":
		return DuctMaker.paint(data)
	return _Job.new(data, recipe).done()


## One wall on its way from recipe to picture. In here x counts from the left edge of the new picture.
class _Job:
	var recipe: Dictionary
	var from: int
	var wide: int
	var top: int
	var hall: bool
	var end: int
	var old: Image
	var out: Image
	## Every room as it would be with nothing in it, painted when it is needed.
	var _fresh := {}
	var _openings: Array
	var _had: Array

	func _init(data: Dictionary, with: Dictionary) -> void:
		recipe = with
		from = int(recipe.from)
		wide = int(recipe.to) - from
		top = TOPS.get(recipe.kind, 112)
		hall = recipe.kind == "hall"
		end = ENDS.get(recipe.kind, 0) + (AROUND if recipe.kind == "closet" else 0)
		if recipe.get("base", "") and ResourceLoader.exists(recipe.base):
			old = WallLooks.picture(recipe.base)
		out = Image.create_empty(wide, HIGH, false, Image.FORMAT_RGBA8)
		_openings = WallPainter._openings(data, recipe.kind)
		_had = recipe.get("had", [])

	func done() -> Image:
		_ends()
		for i: int in recipe.rooms.size():
			_do_room(i)
		for i: int in recipe.rooms.size() - 1:
			_do_post(recipe.rooms[i], recipe.rooms[i + 1])
		return out

	## Where in the old picture a room was: [from, to], or [] when it is a new one.
	func _was(room: Dictionary) -> Array:
		return [int(room.was[0]) - from, int(room.was[1]) - from] if old and room.has("was") else []

	func _ends() -> void:
		if end == 0:
			return
		if old:
			out.blit_rect(old, Rect2i(0, 0, end, HIGH), Vector2i.ZERO)
			out.blit_rect(old, Rect2i(old.get_width() - end, 0, end, HIGH), Vector2i(wide - end, 0))
			return
		WallLooks.shell(out, 0, wide, hall, top)
		if hall: # both ends disappear round a corner: a pillar, then the dark
			WallLooks.ground(out, 0, wide, _look(recipe.rooms[0], "floor"), 0)
			for band: Array in [[0, 8, "0a0b0e"], [8, 14, "3d434c"], [14, 16, "191c22"]]:
				WallLooks.box(out, band[0], top, band[1], 292, Color(band[2]))
				WallLooks.box(out, wide - band[1], top, wide - band[0], 292, Color(band[2]))
			return
		var outer := end - 40
		for side: Array in [[0, end, end - 3], [wide - end, wide, wide - end]]:
			WallLooks.box(out, side[0], 60 if outer == 0 else 0, side[1], 368 if outer == 0 else HIGH, DARK if outer == 0 else Color("08090b"))
			if outer == 0:
				WallLooks.speck(out, side[0], 60, side[1], 368, Color("23272e"), 0.06)
			WallLooks.box(out, side[2], top, side[2] + 3, 342, Color("3d434c"))

	## What a wall or floor is made of now: what was chosen, or else what the old picture shows.
	func _look(room: Dictionary, what: String) -> Dictionary:
		var among: Array = WallLooks.FLOORS if what == "floor" else WallLooks.WALLS + WallLooks.TINTS
		var chosen := WallLooks.resolve(room.get(what, ""), among)
		return chosen if chosen else room.get("seen_floor" if what == "floor" else "seen", {})

	func _do_room(i: int) -> void:
		var room: Dictionary = recipe.rooms[i]
		var x0: int = int(room.from) - from
		var x1: int = int(room.to) - from
		var shift: int = room.get("shift", 0)
		var was := _was(room)
		var kept := [maxi(x0, was[0] + shift), mini(x1, was[1] + shift)] if was else [x0, x0]
		if kept[1] <= kept[0]:
			kept = [x0, x0]
		if kept[0] > x0:
			out.blit_rect(_empty(i), Rect2i(0, 0, kept[0] - x0, HIGH), Vector2i(x0, 0))
		if kept[1] < x1:
			out.blit_rect(_empty(i), Rect2i(kept[1] - x0, 0, x1 - kept[1], HIGH), Vector2i(kept[1], 0))
		if kept[1] > kept[0]:
			out.blit_rect(old, Rect2i(kept[0] - shift, 0, kept[1] - kept[0], HIGH), Vector2i(kept[0], 0))
		if room.get("look", "") and _look(room, "look").type == "tint":
			WallLooks.veil(out, x0, 0, x1, HIGH, Color(Color(_look(room, "look").color), WallLooks.TINTS_BY))
			_reopen(x0, x1, shift)
			return
		if room.get("floor", ""):
			out.blit_rect(_empty(i), Rect2i(0, 292, x1 - x0, 50), Vector2i(x0, 292))
			if hall: # it goes on round the corners
				if i == 0:
					WallLooks.ground(out, 0, end, _look(room, "floor"), 0)
				if i == recipe.rooms.size() - 1:
					WallLooks.ground(out, wide - end, wide, _look(room, "floor"), 0)
		var repainted := true if room.get("look", "") else false
		if repainted:
			out.blit_rect(_empty(i), Rect2i(0, top, x1 - x0, 292 - top), Vector2i(x0, top))
			if recipe.kind == "closet":
				_shelf(x0 + 78, x1 - 8)
		var here := func(one: Array) -> bool: return one[1] - from >= x0 - 8 and one[1] - from < x1
		var before := [] if not was else _had.map(func(one: Array) -> Array: return [one[0], int(one[1]) + shift]).filter(func(one: Array) -> bool: return here.call(one) and one[1] - from - shift >= was[0] - 8 and one[1] - from - shift < was[1])
		var now := _openings.filter(here)
		for one: Array in before:
			if not one in now and not repainted:
				_close(i, one[0], one[1] - from, before, kept)
		for one: Array in now:
			if repainted or not one in before or one[1] - from < kept[0] - 8 or one[1] - from >= kept[1]:
				WallPainter._cut_opening(out, one[0], one[1] - from, top)

	## A veil also covers what was cut out of the old picture.
	func _reopen(x0: int, x1: int, shift: int) -> void:
		if old == null:
			return
		for x in range(maxi(x0, shift), mini(x1, old.get_width() + shift)):
			for y in range(0, HIGH):
				if old.get_pixel(x - shift, y).a == 0.0:
					out.set_pixel(x, y, Color.TRANSPARENT)

	## The wall closes where something was taken away.
	func _close(i: int, kind: String, x: int, others: Array, kept: Array) -> void:
		var takes: Array = TAKES[kind]
		var room: Dictionary = recipe.rooms[i]
		var x0: int = maxi(x + takes[0] - 2, int(room.from) - from)
		var x1: int = mini(x + takes[1] + 2, int(room.to) - from)
		var y0: int = maxi(takes[2] - 3, top)
		var y1: int = takes[3] + (0 if takes[3] == 292 else 2)
		var beside := _beside(x0, x1, others, kept)
		if beside.is_empty() or room.get("seen", {}) and beside.any(func(at: int) -> bool: return _fits(i, at)):
			out.blit_rect(_empty(i), Rect2i(x0 - (int(room.from) - from), y0, x1 - x0, y1 - y0), Vector2i(x0, y0))
			return
		var at := x0
		while at < x1:
			var part := mini(BESIDE, x1 - at)
			out.blit_rect(out, Rect2i(beside[0], y0, part, y1 - y0), Vector2i(at, y0))
			at += part

	## Where bare wall begins, a few columns wide: the nearest on either side of an opening.
	func _beside(x0: int, x1: int, others: Array, kept: Array) -> Array:
		var found := []
		for side: Array in [range(x0 - BESIDE, x0 - 200, -16), range(x1, x1 + 200, 16)]:
			for at: int in side:
				if at >= kept[0] and at + BESIDE <= kept[1] and not others.any(func(one: Array) -> bool: return at < one[1] - from + TAKES[one[0]][1] and at + BESIDE > one[1] - from + TAKES[one[0]][0]):
					found.append(at)
					break
		return found

	## Whether what is known about a room is true for these columns.
	func _fits(i: int, at: int) -> bool:
		var fresh := _empty(i)
		var same := 0
		var all := 0
		for x in range(at, at + BESIDE):
			for y in range(top + 6, 282, 9):
				all += 1
				same += int(WallPainter._near(out.get_pixel(x, y), fresh.get_pixel(x - (int(recipe.rooms[i].from) - from), y)))
		return same > all * 0.7

	## A room with nothing in it, as its own picture.
	func _empty(i: int) -> Image:
		if _fresh.has(i):
			return _fresh[i]
		var room: Dictionary = recipe.rooms[i]
		var x0: int = int(room.from) - from
		var long: int = int(room.to) - int(room.from)
		var wall := _look(room, "look")
		var ground := _look(room, "floor")
		var image := Image.create_empty(x0 + long, HIGH, false, Image.FORMAT_RGBA8)
		var counts: int = _was(room)[0] + int(room.get("shift", 0)) if _was(room) and not room.get("look", "") else x0
		if old == null or wall and ground and wall.type != "tint":
			WallLooks.shell(image, x0, x0 + long, hall, top)
		else:
			_repeat(image, i, x0, x0 + long)
		if wall and wall.type != "tint":
			WallLooks.wall(image, x0, x0 + long, top, wall, counts)
		if ground:
			WallLooks.ground(image, x0, x0 + long, ground, counts)
		_fresh[i] = image.get_region(Rect2i(x0, 0, long, HIGH))
		return _fresh[i]

	## The longest stretch of an old room without anything in it, again and again.
	func _repeat(on: Image, i: int, x0: int, x1: int) -> void:
		var was := _was(recipe.rooms[i])
		if not was:
			was = [0, old.get_width()]
		var taken := _had.map(func(one: Array) -> Array: return [int(one[1]) - from + TAKES[one[0]][0], int(one[1]) - from + TAKES[one[0]][1]])
		taken.append([was[1], was[1]])
		taken.sort()
		var best := [was[0], mini(was[0] + 24, was[1])]
		var at: int = was[0]
		for gap: Array in taken:
			if mini(gap[0], was[1]) - at > best[1] - best[0]:
				best = [at, mini(gap[0], was[1])]
			at = maxi(at, gap[1])
		if ENDS.has(recipe.kind) == false: # whole paintings only go on as they end
			best = [maxi(was[1] - 120, was[0]), was[1]]
		var x := x0
		while x < x1:
			var part := mini(best[1] - best[0], x1 - x)
			on.blit_rect(old, Rect2i(best[0], 0, part, HIGH), Vector2i(x, 0))
			x += part

	func _do_post(left: Dictionary, right: Dictionary) -> void:
		var x: int = int(left.to) - from
		var gap: int = int(right.from) - int(left.to)
		if gap <= 0:
			return
		if old and left.has("was") and right.has("was") and left.get("shift", 0) == right.get("shift", 0) and left.to - left.get("shift", 0) == left.was[1] and right.from - right.get("shift", 0) == right.was[0]:
			out.blit_rect(old, Rect2i(x - int(left.get("shift", 0)), 0, gap, HIGH), Vector2i(x, 0))
			return
		WallLooks.shell(out, x, x + gap, hall, top)
		WallLooks.box(out, x, top, x + gap, 148, Color("23272e"))
		WallLooks.box(out, x, 146, x + gap, 148, Color("4e555f"))
		WallLooks.box(out, x, 148, x + gap, 292, Color("3d434c"))
		WallLooks.box(out, x + 2, 148, x + gap - 2, 292, Color("2f343c"))
		WallLooks.box(out, x, 292, x + gap, 342, Color("4e555f"))
		WallLooks.box(out, x, 292, x + gap, 293, Color("2f343c"))

	## The board above the clothes, with boxes on it.
	func _shelf(x0: int, x1: int) -> void:
		if x1 - x0 < 40:
			return
		WallLooks.box(out, x0, 176, x1, 179, Color("5b4334"))
		WallLooks.box(out, x0, 176, x1, 177, Color("7a5c46"))
		for x: int in [x0 + 4, x1 - 6]:
			WallLooks.box(out, x, 179, x + 2, 185, Color("2f343c"))
		var at := x0 + 6
		for one: Array in [[24, 10, "4d5a66"], [30, 8, "6a4a3a"], [18, 12, "7b6a4f"], [26, 9, "56604f"], [22, 11, "6b5560"], [28, 8, "4d5a66"]]:
			if at + one[0] > x1 - 6:
				break
			WallLooks.box(out, at, 176 - one[1], at + one[0], 176, Color(one[2]))
			WallLooks.box(out, at, 176 - one[1], at + one[0], 177 - one[1], WallLooks.tone(Color(one[2]), 1.2))
			at += one[0] + 7


# --- seeing what an old picture shows ---

static func _most(image: Image, columns: Array, y: int) -> Color:
	var count := {}
	for x: int in columns:
		var seen := image.get_pixel(x, y)
		count[seen] = count.get(seen, 0) + 1
	var best := Color.BLACK
	for seen: Color in count:
		if count[seen] > count.get(best, 0):
			best = seen
	return best


static func _hex(color: Color) -> String:
	return color.to_html(false)


static func _bare_columns(room: Dictionary, recipe: Dictionary) -> Array:
	var taken: Array = recipe.had.map(func(one: Array) -> Array: return [one[1] + TAKES[one[0]][0], one[1] + TAKES[one[0]][1]])
	return range(room.from + 2, room.to - 2).filter(func(x: int) -> bool: return not taken.any(func(gap: Array) -> bool: return x >= gap[0] and x < gap[1])).map(func(x: int) -> int: return x - recipe.from)


static func _see_wall(image: Image, room: Dictionary, recipe: Dictionary) -> Dictionary:
	var columns := _bare_columns(room, recipe)
	if columns.size() < 10:
		return {}
	var from: int = room.from - recipe.from
	var top: int = TOPS[recipe.kind]
	var high := _most(image, columns, 187)
	var low := _most(image, columns, 247)
	var foot := _most(image, columns, 290)
	var guesses := []
	if recipe.kind == "hall":
		for number: int in WallLooks.HALLS:
			if _near(high, Color(WallLooks.HALLS[number].color)):
				guesses.append(WallLooks.HALLS[number])
	elif not _near(high, low, 0.03) and _near(foot, Color("4e555f")):
		guesses.append({type = "bath", color = _hex(low), upper = _hex(high)})
	elif _near(foot, Color("2a2d31"), 0.02):
		guesses.append({type = "concrete", color = _hex(high)})
	else:
		for type: String in ["plaster", "boarded", "steel"]:
			guesses.append({type = type, color = _hex(high)})
		for off in 8:
			guesses.append({type = "panel", color = _hex(high), off = off})
	var best := _likest(image, columns, room, recipe, guesses)
	return best if best or recipe.kind == "hall" else _likest(image, columns, room, recipe, _striped(image, columns, from))


## The guess that comes nearest to the picture, or {} when none is much like it.
static func _likest(image: Image, columns: Array, room: Dictionary, recipe: Dictionary, guesses: Array) -> Dictionary:
	var from: int = room.from - recipe.from
	var top: int = TOPS[recipe.kind]
	var best := {}
	var most := 0.6
	for look: Dictionary in guesses:
		var trial := Image.create_empty(room.to - recipe.from, HIGH, false, Image.FORMAT_RGBA8)
		WallLooks.wall(trial, from, room.to - recipe.from, top, look, from)
		var same := 0
		var all := 0
		for i in range(0, columns.size(), 2):
			for y in range(top + 8, 292, 11):
				all += 1
				same += int(_near(image.get_pixel(columns[i], y), trial.get_pixel(columns[i], y), 0.015))
		if float(same) / all > most:
			most = float(same) / all
			best = look
	return best


## Wallpaper: two colours in turns. How wide they are and where they begin shows in one row of pixels.
static func _striped(image: Image, columns: Array, from: int) -> Array:
	var row := columns.map(func(x: int) -> Color: return image.get_pixel(x, 187))
	var runs := {}
	var began := 0
	for i in range(1, row.size()):
		if row[i] != row[i - 1] or columns[i] != columns[i - 1] + 1:
			var key := [row[i - 1], i - began]
			if i - began > 3:
				runs.get_or_add(key, []).append(columns[began])
			began = i
	var often := runs.keys()
	often.sort_custom(func(a: Array, b: Array) -> bool: return runs[a].size() > runs[b].size())
	if often.size() < 2:
		return []
	var found := []
	for two: Array in [[often[0], often[1]], [often[1], often[0]]]: # the dark edge belongs to the first of the two
		var step: int = two[0][1] + 1 + two[1][1]
		found.append({type = "paper", color = _hex(two[0][0]), back = _hex(two[1][0]), step = step, off = posmod(runs[two[0]][0] - 1 - from, step)})
	return found


static func _see_floor(image: Image, room: Dictionary, from: int) -> Dictionary:
	var columns := range(room.from - from + 2, room.to - from - 2)
	var main := _most(image, columns, 312)
	if room.get("seen", {}).get("type", "") == "hall":
		var number: int = room.seen.floor
		return WallLooks.resolve("carpet_teal" if number == 26 else "hall_%d" % number, WallLooks.FLOORS)
	if main.r > main.b + 0.03 and main.r > main.g + 0.02 and not _near(_most(image, columns, 304), main, 0.02):
		return {type = "boards", color = _hex(main)}
	return {type = "tiles", color = _hex(main)}


# --- what every place of a kind has ---

static func empty_nodes(kind: String, width: float) -> Array:
	var wall := {n = "Wall", k = "Sprite2D", p = {visibility_layer = 1, centered = false}}
	if kind == "closet":
		wall.p.position = {"xy": [-AROUND, 0]}
	match kind:
		"hall":
			return [wall, _spot("FromLeft", 14.0), _spot("FromRight", width - 14.0)]
		"stairs":
			var made := (load("res://scenes/stairs_25.tscn") as PackedScene).instantiate() as Level
			var all: Array = MapCodec.take(made).nodes
			made.free()
			return all.filter(func(node: Dictionary) -> bool: return node.n in ["Wall", "FrontRail", "FromLeft", "FromRight"])
	return [wall]


static func _spot(called: String, x: float) -> Dictionary:
	return {n = called, k = "Marker2D", p = {position = {"xy": [x, 316.0]}}}
