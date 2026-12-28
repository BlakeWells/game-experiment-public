class_name Packing
extends RefCounted
## How much room things take, and how much room bags, vests and pockets have. Rows and columns of small cells.
## A place is still a plain list: one entry for each cell, row by row, and a thing stands in the cell of its upper left
## corner. The other cells below it stay null, so taking something away is still `place[i] = null`. What is free is
## asked here.
##
## A shape is {wide, blocks}: so many cells in a row, and the pieces it consists of. Nothing lies across two pieces, as
## with the pouches of a vest. An empty shape is a row of hooks: one thing each, whatever its size.

## Of everything on the floor and in furniture.
const WIDE := 8
## No grid on the screen is higher than this without scrolling.
const MOST_ROWS := 6
const POCKET := Vector2i(1, 2)
## Four pockets side by side. Their upper cells are 0 to 3, so the first four numbers are one pocket each.
const POCKETS := {wide = 4, blocks = [Rect2i(0, 0, 1, 2), Rect2i(1, 0, 1, 2), Rect2i(2, 0, 1, 2), Rect2i(3, 0, 1, 2)]}

## Columns and rows. What is missing here gets a size by its picture, see `size_of`. Small things fit a pocket, so they
## are never more than two cells.
const SIZES := {
	"batteries": Vector2i(1, 1), "bullets_45": Vector2i(1, 1), "bullets_9mm": Vector2i(1, 1), "shells_12": Vector2i(1, 1),
	"p12_magazine": Vector2i(1, 1), "mp5_magazine": Vector2i(1, 2), "p12": Vector2i(2, 1), "mp5": Vector2i(3, 2), "shotgun": Vector2i(5, 1),
	"wallet": Vector2i(1, 1), "watch": Vector2i(1, 1), "cloth": Vector2i(1, 1), "trash_bag": Vector2i(1, 1), "can": Vector2i(1, 1),
	"mug": Vector2i(1, 1), "photo": Vector2i(1, 1), "glass_shard": Vector2i(1, 1), "scrap_metal": Vector2i(1, 1), "electric_scrap": Vector2i(1, 1),
	"lockpick": Vector2i(1, 1), "can_opener": Vector2i(1, 1), "sewing_kit": Vector2i(1, 1), "disinfectant": Vector2i(1, 1), "filter": Vector2i(1, 1),
	"latex_gloves": Vector2i(1, 1), "work_gloves": Vector2i(1, 1), "police_gloves": Vector2i(1, 1), "motion_sensor": Vector2i(1, 1), "puck_light": Vector2i(1, 1),
	"led_strip_blue": Vector2i(1, 1), "led_strip_pink": Vector2i(1, 1), "led_strip_green": Vector2i(1, 1), "usb_stick": Vector2i(1, 1),
	"sleeping_pills": Vector2i(1, 1), "beta_blockers": Vector2i(1, 1), "painkillers": Vector2i(1, 1), "candle_stub": Vector2i(1, 1),
	"cigarettes": Vector2i(1, 1), "matches": Vector2i(1, 1), "lighter": Vector2i(1, 1), "dog_tag": Vector2i(1, 1), "rf_module": Vector2i(1, 1),
	"key_2401": Vector2i(1, 1), "key_2506": Vector2i(1, 1), "master_key": Vector2i(1, 1), "escape_key": Vector2i(1, 1), "tool_belt": Vector2i(2, 1),
	"spark_plug": Vector2i(1, 1), "repaired_plug": Vector2i(1, 1), "makeshift_plug": Vector2i(1, 1), "broken_plug": Vector2i(1, 1), "silencer": Vector2i(1, 1),
	"beans": Vector2i(1, 2), "open_beans": Vector2i(1, 2), "hot_beans": Vector2i(1, 2), "noodles": Vector2i(1, 2), "hot_noodles": Vector2i(1, 2),
	"burnt_food": Vector2i(1, 2), "mre": Vector2i(1, 2), "flare": Vector2i(1, 2), "shiv": Vector2i(1, 2), "flashlight": Vector2i(1, 2),
	"alarm_clock": Vector2i(1, 2), "warning_lamp": Vector2i(1, 2), "card_breaker": Vector2i(1, 2), "headphones": Vector2i(2, 1),
	"power_driver": Vector2i(2, 1), "can_wire": Vector2i(2, 1), "field_kit": Vector2i(2, 1), "short_rope": Vector2i(2, 1),
	"broom": Vector2i(1, 4), "fire_axe": Vector2i(2, 4), "crowbar": Vector2i(3, 2), "slat": Vector2i(1, 3), "splint": Vector2i(1, 3),
	"heavy_torch": Vector2i(3, 1), "grappling_hook": Vector2i(2, 3), "bowl": Vector2i(2, 2), "toolbox": Vector2i(3, 2), "repair_kit": Vector2i(3, 2),
	"laptop": Vector2i(3, 2), "sleeping_bag": Vector2i(3, 2), "welder": Vector2i(3, 2), "spotlight": Vector2i(2, 3), "uv_stand": Vector2i(2, 4),
	"work_light": Vector2i(2, 4), "tripod_camera": Vector2i(1, 4),
	"bag": Vector2i(3, 3), "trek_pack": Vector2i(4, 4), "police_pack": Vector2i(4, 4), "duffel": Vector2i(5, 3),
}
## Clothes, folded.
const CLOTHES := {"top": Vector2i(2, 2), "jacket": Vector2i(3, 2), "trousers": Vector2i(2, 2), "shoes": Vector2i(2, 2), "bag": Vector2i(4, 4)}
const VEST := Vector2i(3, 3)
const UNIFORM := Vector2i(4, 4)

## What is worn and has room in it. A row is [column, row, columns, rows]. Bags are one piece and grow by a row with
## strength, see `shape_of`.
const ROOM := {
	# On the back. Much room, but whatever is in there has to be dug out.
	"bag": [4, 3], "trek_pack": [5, 4], "police_pack": [5, 4], "duffel": [7, 3],
	# Vests and jackets. Little room, and all of it as quick as a pocket. Plates cost room.
	"police_vest": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 1, 2], [3, 0, 2, 2]],
	"body_armor": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 3, 1]], # with a holster, long enough for a silencer
	"guard_vest": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 2, 2]],
	"hi_vis": [[0, 0, 1, 2], [1, 0, 1, 2]],
	"jacket": [[0, 0, 1, 2], [1, 0, 1, 2]],
	"suit": [[0, 0, 1, 2]],
	"coat": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 1, 2]],
	"guard_jacket": [[0, 0, 1, 2], [1, 0, 1, 2]],
	"cardigan": [[0, 0, 1, 1], [1, 0, 1, 1]],
	"flight_jacket": [[0, 0, 1, 2], [1, 0, 1, 2]],
	"courier_jacket": [[0, 0, 1, 2], [1, 0, 2, 2]],
	# Deep pockets on the legs, and the few that shirts have.
	"cargo": [[0, 0, 1, 2], [1, 0, 1, 2]], "police_trousers": [[0, 0, 1, 2], [1, 0, 1, 2]],
	"flight_trousers": [[0, 0, 1, 2], [1, 0, 1, 2]],
	"overalls": [[0, 0, 2, 1]],
	"hoodie": [[0, 0, 2, 1]], "old_hoodie": [[0, 0, 2, 1]], "red_hoodie": [[0, 0, 2, 1]], "black_hoodie": [[0, 0, 2, 1]],
	"scrubs": [[0, 0, 1, 1], [1, 0, 1, 1]], "scrubs_green": [[0, 0, 1, 1], [1, 0, 1, 1]],
	"police_shirt": [[0, 0, 1, 1], [1, 0, 1, 1]], "guard_shirt": [[0, 0, 1, 1], [1, 0, 1, 1]],
	"army_shirt": [[0, 0, 1, 1], [1, 0, 1, 1]], "work_shirt": [[0, 0, 1, 1]],
	# The pouches of a whole uniform.
	"navy_olive": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 1, 2], [3, 0, 1, 2], [4, 0, 2, 2], [0, 2, 2, 2], [2, 2, 2, 2], [4, 2, 2, 2]],
	"navy_grey": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 1, 2], [3, 0, 1, 2], [4, 0, 2, 2], [0, 2, 2, 2], [2, 2, 2, 2], [4, 2, 2, 2]],
	"navy_flight": [[0, 0, 1, 2], [1, 0, 1, 2], [2, 0, 1, 2], [3, 0, 1, 2], [0, 2, 2, 2], [2, 2, 2, 2]],
}

static var _shapes := {}
static var _guessed := {}


## Columns and rows as it lies when nobody turned it. A pistol with a silencer on is longer than a pocket.
static func size_of(item: Item) -> Vector2i:
	if item.silenced:
		return size_of_id(item.id) + Vector2i(1, 0)
	return size_of_id(item.id)


static func size_of_id(id: String) -> Vector2i:
	if SIZES.has(id):
		return SIZES[id]
	if id in Item.CARDS:
		return Vector2i.ONE
	if not _guessed.has(id):
		_guessed[id] = _guess(id)
	return _guessed[id]


static func _guess(id: String) -> Vector2i:
	var about: Dictionary = Item.ALL[id]
	if about.get("whole_outfit", false):
		return UNIFORM
	if about.get("stops", {}).has("torso"):
		return VEST
	var small: bool = about.get("size", Item.Size.NORMAL) == Item.Size.SMALL
	if not small:
		return CLOTHES.get(about.get("slot", ""), Vector2i(2, 2))
	var file := "res://art/clothes/icon_%s.png" % id
	if not ResourceLoader.exists(file):
		return Vector2i.ONE
	var used := (load(file) as Texture2D).get_size()
	return Vector2i(1, 2) if used.y > used.x * 1.25 else (Vector2i(2, 1) if used.x > used.y * 1.25 else Vector2i.ONE)


## So many cells of it can hold something.
static func room_in(shape: Dictionary) -> int:
	return shape.blocks.reduce(func(sum: int, block: Rect2i) -> int: return sum + block.get_area(), 0) if shape else 0


## The room in something worn, or an empty shape. `strong` only counts for bags.
static func shape_of(id: String, strong := 0) -> Dictionary:
	if not ROOM.has(id):
		return {}
	var key := "%s%d" % [id, strong]
	if not _shapes.has(key):
		var rows: Array = ROOM[id]
		if rows[0] is Array:
			var blocks: Array = rows.map(func(one: Array) -> Rect2i: return Rect2i(one[0], one[1], one[2], one[3]))
			_shapes[key] = {wide = blocks.reduce(func(most: int, block: Rect2i) -> int: return maxi(most, block.end.x), 0), blocks = blocks}
		else:
			_shapes[key] = {wide = rows[0], blocks = [Rect2i(0, 0, rows[0], mini(MOST_ROWS, rows[1] + strong / 2))]}
	return _shapes[key]


## The floor, a drawer, a crate: one piece of so many rows.
static func box(rows: int) -> Dictionary:
	var key := "box%d" % rows
	if not _shapes.has(key):
		_shapes[key] = {wide = WIDE, blocks = [Rect2i(0, 0, WIDE, rows)]}
	return _shapes[key]


static func rows_of(shape: Dictionary) -> int:
	return shape.blocks.reduce(func(most: int, block: Rect2i) -> int: return maxi(most, block.end.y), 0)


## So long is the list for it.
static func places(shape: Dictionary) -> int:
	return shape.wide * rows_of(shape)


static func _turned(size: Vector2i, is_turned: bool) -> Vector2i:
	return Vector2i(size.y, size.x) if is_turned else size


## The cells that something covers.
static func covers(item: Item, shape: Dictionary, i: int) -> Rect2i:
	return Rect2i(Vector2i(i % int(shape.wide), i / int(shape.wide)), item.cells())


## The number of whatever covers this cell, or -1.
static func at_cell(place: Array, shape: Dictionary, cell: Vector2i) -> int:
	for i in place.size():
		if place[i] and covers(place[i], shape, i).has_point(cell):
			return i
	return -1


## Whether so much is free there. `but` are things that don't count, because they are about to leave.
static func is_free(place: Array, shape: Dictionary, area: Rect2i, but: Array = []) -> bool:
	if not shape.blocks.any(func(block: Rect2i) -> bool: return block.encloses(area)):
		return false
	for i in place.size():
		if place[i] and not place[i] in but and covers(place[i], shape, i).intersects(area):
			return false
	return true


## Whether it can lie at `i`: 1 as it is, 2 after turning it, 0 not at all.
static func fits_at(item: Item, place: Array, shape: Dictionary, i: int, but: Array = []) -> int:
	if i < 0 or i >= place.size():
		return 0
	var corner := Vector2i(i % int(shape.wide), i / int(shape.wide))
	var others := but + [item]
	var size := item.cells()
	if is_free(place, shape, Rect2i(corner, size), others):
		return 1
	return 2 if size.x != size.y and is_free(place, shape, Rect2i(corner, Vector2i(size.y, size.x)), others) else 0


## The first place for it as [number, 1 or 2], piece by piece, so that small things don't take a pocket each. [] without.
static func find_room(item: Item, place: Array, shape: Dictionary, but: Array = []) -> Array:
	for block: Rect2i in shape.blocks:
		for turn: int in [1, 2]: # better all of them upright than one more squeezed in
			for y in range(block.position.y, block.end.y):
				for x in range(block.position.x, block.end.x):
					if fits_at(item, place, shape, y * int(shape.wide) + x, but) == turn:
						return [y * int(shape.wide) + x, turn]
	return []


## Puts everything that lies across something else, or across an edge, where there is room. Other code only knows lists
## and writes wherever there is a null. Returns what found no room; it is no longer in there.
static func settle(place: Array, shape: Dictionary) -> Array:
	var loose := []
	for i in place.size():
		if place[i]:
			var area := covers(place[i], shape, i)
			if not shape.blocks.any(func(block: Rect2i) -> bool: return block.encloses(area)) or _is_across(place, shape, i, area):
				loose.append(place[i])
				place[i] = null
	loose.sort_custom(func(one: Item, other: Item) -> bool: return one.cells().x * one.cells().y > other.cells().x * other.cells().y)
	return loose.filter(func(item: Item) -> bool:
		var where := find_room(item, place, shape)
		if where:
			put(item, place, where)
		return not where)


static func _is_across(place: Array, shape: Dictionary, i: int, area: Rect2i) -> bool:
	for k in i:
		if place[k] and covers(place[k], shape, k).intersects(area):
			return true
	return false


## At [number, 1 or 2], see `find_room`.
static func put(item: Item, place: Array, where: Array) -> void:
	if where[1] == 2:
		item.turned = not item.turned
	place[where[0]] = item


## A list that was filled by numbers becomes a grid with everything in it, at least so many rows.
static func lay_out(place: Array, rows: int) -> void:
	if place.size() <= WIDE:
		place.resize(WIDE * maxi(2, rows))
	var over := settle(place, box(place.size() / WIDE))
	while over: # it has to go somewhere
		place.resize(place.size() + WIDE)
		over = over.filter(func(item: Item) -> bool:
			var where := find_room(item, place, box(place.size() / WIDE))
			if where:
				put(item, place, where)
			return not where)


## Whether a list outside of the inventory is such a grid. Until somebody looks into a drawer it is a plain list.
static func is_grid(place: Array) -> bool:
	return place.size() > WIDE and place.size() % WIDE == 0
