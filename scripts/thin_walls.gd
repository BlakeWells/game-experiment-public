class_name ThinWalls
extends RefCounted
## Walls between two flats that a heavy tool gets through. Flats with something to protect have steel in theirs, see
## Building.is_fortified. Where the thin spot is depends on what stands along the wall.

const BETWEEN := [["apt_2501", "apt_2502"], ["apt_2501", "apt_2507"], ["apt_2504", "apt_2506"], ["apt_2403", "apt_2404"], ["storage_24", "apt_2408"], ["machine_room", "apt_2406"],
	["apt_2303", "apt_2304"], ["laundry_23", "apt_2306"], ["maintenance_23", "apt_2308"],
	["apt_2101", "apt_2102"], ["apt_2001", "apt_2002"], ["apt_2005", "apt_2006"]]
## While the survivor lives on floor 21: their left wall.
const AT_HOME := ["apt_2102", Flats.HOME]
const HIGH := Vector2(188, 282)
const WIDE := 80.0


static func add_to(level: Level, here: String) -> void:
	var taken := []
	for pair: Array in BETWEEN + ([AT_HOME] if Flats.home_door == Flats.HOME_DOOR else []):
		if not here in pair or not GameMap.has_extras() or pair.any(func(room: String) -> bool: return not GameMap.has(Flats.file_of(room))) or pair.any(func(room: String) -> bool: return Building.is_fortified(room)):
			continue
		var other: String = pair[1] if pair[0] == here else pair[0]
		var wall := WeakWall.new()
		wall.name = "Thin_" + other
		wall.twin_place = Building.place(other)
		wall.twin_name = "Thin_" + here
		wall.position = Vector2(_spot(level, taken, pair[0] == here), 236.0)
		taken.append(wall.position.x)
		level.add_child(wall)
		wall.owner = level


## The first stretch of bare wall, from the right or from the left, or else the one with the least in front of it.
static func _spot(level: Level, taken: Array, from_right: bool) -> float:
	var boxes: Array[Rect2] = []
	for node in level.get_children():
		if node is Sprite2D and node.texture and node.visible:
			var box := Rect2(node.position - (node.texture.get_size() * node.scale / 2.0 if node.centered else Vector2.ZERO), node.texture.get_size() * node.scale / Vector2(node.hframes, node.vframes))
			if box.size.x < 420.0:
				boxes.append(box)
		elif node is ColorRect:
			boxes.append(node.get_rect())
		elif node is SideDoor:
			boxes.append(Rect2(node.position.x - 20.0, 100.0, node.wall_width + 40.0, 220.0))
		elif node is Interactable:
			boxes.append(Rect2(node.position.x - 22.0, HIGH.x, 44.0, 60.0))
	for x: float in taken:
		boxes.append(Rect2(x - WIDE, HIGH.x, WIDE * 2.0, 60.0))
	var best := level.width / 2.0
	var least := INF
	var steps := int((level.walk_to - level.walk_from - 160.0) / 12.0)
	for i in steps:
		var x := level.walk_to - 80.0 - i * 12.0 if from_right else level.walk_from + 80.0 + i * 12.0
		var spot := Rect2(x - WIDE / 2.0, HIGH.x, WIDE, HIGH.y - HIGH.x)
		var there := 0.0
		for box in boxes:
			there += spot.intersection(box).get_area()
		if there < least:
			least = there
			best = x
		if there == 0.0:
			break
	return best
