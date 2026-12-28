class_name TurnedPieces
extends RefCounted
## A turned soldier in pieces like those of Doll and Arms, so that it can fall like everybody else, see Tumble. All other pieces are
## made out of clothes. These are cut out of the picture of it standing there with its head burst, source_art/turned, so they are
## the thing that everybody knows.

## What somebody like Folk.data has on who is one of them. Their career is one of TurnedSoldier.LOOKS.
const TOP := "turned"
const STANDS := 20
## Of each drawing: the head and the near arm as outlines, where the legs part by row, the joints, what was hidden behind the arm
## and where in the picture its color is, and how much the head sticks out behind and ahead more than that of a person.
const SOLDIER := {
	head = [50, 5, 150, 5, 150, 92, 119, 92, 119, 64, 110, 60, 110, 68, 100, 68, 99, 60, 95, 65, 50, 65],
	arm = [88, 69, 97, 69, 101, 74, 101, 84, 97, 89, 89, 90, 88, 94, 89, 160, 60, 160, 60, 90, 80, 78],
	other_arm = [119, 94, 150, 94, 150, 156, 118.5, 156, 118.5, 101],
	parts = [[0, 105]],
	neck = Vector2(106, 66), hips = Vector2(104, 116), shoulder = Vector2(94, 76), elbow = Vector2(81, 97), wrist = Vector2(80, 126),
	legs = [[Vector2(97, 118), Vector2(98, 144), Vector2(95, 165)], [Vector2(111, 118), Vector2(112, 143), Vector2(111, 165)]],
	hidden = [90, 71, 101, 71, 101, 89, 90, 91], ink = Vector2i(93, 93), sticks_out = Vector2(18, 24),
}
const PILOT := {
	head = [60, 5, 150, 5, 150, 80, 117, 80, 117, 62, 111, 60, 109, 67, 102, 66, 100, 60, 95, 60, 95, 64, 93, 73, 60, 73],
	arm = [88, 67, 99, 67, 101, 72, 102, 82, 97, 86, 94, 93, 92, 96, 90, 98, 91, 124, 97, 136, 97, 141, 92, 140, 94, 152, 76, 152, 76, 80],
	other_arm = [117, 102, 150, 102, 150, 156, 116, 156, 118, 138],
	parts = [[0, 107], [130, 105], [142, 103]],
	neck = Vector2(106, 64), hips = Vector2(107, 108), shoulder = Vector2(96, 73), elbow = Vector2(87, 94), wrist = Vector2(87, 129),
	legs = [[Vector2(101, 110), Vector2(101, 137), Vector2(97, 162)], [Vector2(112, 110), Vector2(111, 138), Vector2(109, 162)]],
	hidden = [94, 68, 102, 68, 102, 84, 94, 92], ink = Vector2i(97, 90), sticks_out = Vector2(14, 16),
}

static var _made := {}


static func about_of(career: String) -> Dictionary:
	return {career = career, woman = career == "pilot", wears = {top = TOP}, beard = 0, body = ""}


static func is_one(about: Dictionary) -> bool:
	return about.get("wears", {}).get("top", "") == TOP


## {cut: as in Doll, arms: as Arms wears them}. The cut also says how long the arms are and how the head sticks out.
static func of(career: String) -> Dictionary:
	if not _made.has(career):
		_made[career] = _make(career, PILOT if career == "pilot" else SOLDIER)
	return _made[career]


static func _make(career: String, by: Dictionary) -> Dictionary:
	var sheet := (load("res://art/turned_%s.png" % career) as Texture2D).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	var size := Vector2i(TurnedSoldier.PICTURE)
	var all := sheet.get_region(Rect2i(Vector2i(STANDS % TurnedSoldier.SHEET.x, STANDS / TurnedSoldier.SHEET.x) * size, size))
	var ink := all.get_pixelv(by.ink)
	var head := _taken(all, _outline(by.head))
	var arm := _taken(all, _outline(by.arm))
	var hidden := _outline(by.hidden)
	# The other arm hangs beside the body, to the right of it. The near one does for both.
	_taken(all, _outline(by.other_arm))
	var cut := {stands = by.hips.x - size.x / 2.0, arm = Vector2(by.shoulder.distance_to(by.elbow), by.elbow.distance_to(by.wrist)), sticks_out = by.sticks_out}
	for i in 2:
		var leg := all.duplicate() as Image
		leg.fill_rect(Rect2i(0, 0, size.x, int(by.hips.y) - 4), Color.TRANSPARENT)
		for y in range(int(by.hips.y) - 4, size.y):
			var parts := 0
			for row: Array in by.parts:
				if y >= row[0]:
					parts = row[1]
			leg.fill_rect(Rect2i(parts, y, size.x, 1) if i == 0 else Rect2i(0, y, parts, 1), Color.TRANSPARENT)
		var joints: Array = by.legs[i]
		var side := "far_" if i else ""
		cut[side + "hip"] = joints[0] - by.hips
		cut[side + "knee"] = joints[1] - joints[0]
		cut[side + "ankle"] = joints[2] - joints[1]
		for k in 3:
			cut[side + Doll.LIMBS[k]] = Doll._piece(leg, joints[k], joints[k + 1] if k < 2 else Vector2.INF)
	for y in range(int(hidden[0].y), int(by.hips.y)):
		for x in range(int(hidden[0].x), int(hidden[1].x) + 1):
			if all.get_pixel(x, y).a == 0.0 and Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), hidden):
				all.set_pixel(x, y, ink)
	Doll._round_off(all, by.hips, 1.0)
	cut.trunk = Doll._cut_out(all, by.hips)
	cut.head = Doll._cut_out(head, by.neck)
	cut.neck = by.neck - by.hips
	cut.shoulder = by.shoulder - by.hips
	var arms := []
	for piece: Array in [[by.shoulder, by.elbow, 0, by.elbow.y + 2], [by.elbow, by.wrist, by.elbow.y - 1, by.wrist.y + 2], [by.wrist, by.wrist + Vector2(0, 20), by.wrist.y, size.y]]:
		var part := arm.duplicate() as Image
		part.fill_rect(Rect2i(0, 0, size.x, int(piece[2])), Color.TRANSPARENT)
		part.fill_rect(Rect2i(0, int(piece[3]), size.x, size.y), Color.TRANSPARENT)
		var one := Doll._cut_out(part, piece[0])
		arms.append([one[0], one[1], (piece[1] - piece[0]).angle()])
	return {cut = cut, arms = arms}


static func _outline(numbers: Array) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		spots.append(Vector2(numbers[i], numbers[i + 1]))
	return spots


## What is inside of that, and no longer in `from`.
static func _taken(from: Image, inside: PackedVector2Array) -> Image:
	var part := Image.create_empty(from.get_width(), from.get_height(), false, Image.FORMAT_RGBA8)
	for y in from.get_height():
		for x in from.get_width():
			if from.get_pixel(x, y).a > 0.0 and Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), inside):
				part.set_pixel(x, y, from.get_pixel(x, y))
				from.set_pixel(x, y, Color.TRANSPARENT)
	return part
