class_name RoomRadios
extends RefCounted
## A radio on a table, a shelf or a counter in most rooms where people live. See Radio for what it does.

## The share of the rooms that have none, and rooms that never have one: the Mimic sleeps in the first.
const WITHOUT := 0.2
const NEVER := ["laundry_23", "machine_room", "storage_24", "maintenance_23", "storage_22_north", "storage_22_east", "maintenance_22", "machine_22", "laundry_22"]
const ART := preload("res://art/radio.png")
## Where it stands best, from the first to the last. Everything else in Hauling.TOPS comes after these.
const BEST := ["dresser", "nightstand", "nightstand_lux", "console", "desk", "desk_student", "desk_lux", "coffee_table", "kitchen", "kitchen_wood", "kitchen_white", "kitchen_green", "kitchen_lux"]
const NOT_ON := ["record_player", "washer", "footlocker", "med_trolley"]


## Always the same for a room of the same building. At home there always is one.
static func has_one(room: String) -> bool:
	if room in NEVER or room.begins_with("machine_") or not Building.ROOMS.has(room):
		return false
	return room == Flats.HOME or absi(("radio " + room + Flats.file_of(room)).hash()) % 100 >= WITHOUT * 100.0


## Before a saved game fills the place in, so that what was done to it is kept.
static func add_to(level: Level, room: String) -> void:
	if not has_one(room):
		return
	var at := spot_in(level)
	if at == Vector2.INF:
		at = spot_on_floor(level)
	if at == Vector2.INF:
		return
	var sprite := Sprite2D.new()
	sprite.name = "RadioSet"
	sprite.texture = ART
	sprite.centered = false
	sprite.position = at
	sprite.visibility_layer = PixelRenderer.ART
	level.add_child(sprite)
	var works := Radio.new()
	works.name = "Radio"
	works.own_look = false
	works.reach = 22.0
	works.position = at + ART.get_size() / 2.0
	works.grab = Vector2(18, 15)
	works.label_at = Vector2(0, -30)
	level.add_child(works)


## The upper left corner of it on the best top with room for it, or INF.
static func spot_in(level: Level) -> Vector2:
	var tables := level.get_children().filter(func(node: Node) -> bool:
		return node is Sprite2D and node.visible and not node.centered and Hauling.TOPS.has(Hauling.picture_of(node)) and not Hauling.picture_of(node) in NOT_ON)
	var rank := func(node: Node) -> int:
		var found := BEST.find(Hauling.picture_of(node))
		return found if found >= 0 else BEST.size()
	tables.sort_custom(func(a: Node, b: Node) -> bool:
		var one: int = rank.call(a)
		var other: int = rank.call(b)
		return one < other or one == other and a.get_index() < b.get_index())
	var taken := _taken(level)
	var wide := ART.get_size()
	for sprite: Sprite2D in tables:
		var tops: Variant = Hauling.TOPS[Hauling.picture_of(sprite)]
		for top: float in tops if tops is Array else [tops]:
			for x in range(0, sprite.texture.get_width() - int(wide.x) + 1, 2):
				var mine := Rect2(sprite.position + Vector2(x, top - wide.y), wide)
				if Hauling._holds(sprite, x, wide, top) and not taken.any(func(other: Rect2) -> bool: return other.intersects(mine)):
					return mine.position
	return Vector2.INF


## Where there is no table it stands on the floor, by a wall between the furniture, as near as possible to the middle.
static func spot_on_floor(level: Level) -> Vector2:
	var wide := ART.get_size()
	var stands := []
	for node in level.get_children():
		if node is Sprite2D and node.visible and not node.centered and node.texture.get_width() < 400 and node.position.y + node.texture.get_height() > Hauling.FOOT - 40.0:
			stands.append(Vector2(node.position.x, node.position.x + node.texture.get_width()))
		elif node is Interactable and not node is LightSwitch and not node is Intercom:
			stands.append(Vector2(node.position.x - 34.0, node.position.x + 34.0))
	var middle := (level.walk_from + level.walk_to) / 2.0
	for away in range(0, int((level.walk_to - level.walk_from) / 2.0 - 60.0), 8):
		for x: float in [middle - away, middle + away]:
			if not stands.any(func(one: Vector2) -> bool: return x + wide.x + 4.0 > one.x and x - 4.0 < one.y):
				return Vector2(roundf(x), Hauling.FOOT - wide.y)
	return Vector2.INF


## What stands on the furniture already, and what is laid there later by Hauling.
static func _taken(level: Level) -> Array:
	var all := []
	for node in level.get_children():
		if node is Laptop or node is Television or node is Microwave or node is LightSwitch or node is Intercom:
			all.append(Rect2(node.position - Vector2(14, 14), Vector2(28, 28)))
		elif node is Sprite2D and node.visible and not node.centered:
			var on := Hauling.picture_of(node)
			if Hauling.CARRY.has(on) or node.has_meta("loose"):
				all.append(Hauling.box_of(node).grow(-1.0))
			for one: Array in Loose.ON.get(on, []):
				all.append(Rect2(node.position + Vector2(one[1], one[2]), (load("res://art/%s.png" % one[3]) as Texture2D).get_size()).grow(-1.0))
	return all
