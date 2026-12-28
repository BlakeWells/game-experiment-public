class_name EatingLook
extends RefCounted
## The pictures of eating out of a can with a spoon, made for whatever is worn when somebody is dressed: the body without
## arms from ArmedLook, standing still, and both arms bent to where the can and the mouth are. They fill the last row of
## what Wardrobe.compose() makes, behind the pictures that come from the sheets, so nothing has to be drawn for new clothes.

## By picture: where the palm with the spoon is, counted from the near shoulder, how the spoon points, how much the head
## comes to meet it, and whether there is something on the spoon.
const PICTURES := [
	[Vector2(21, 8), 1.0, Vector2i(1, 1), false], # in the can
	[Vector2(20, 11), 1.2, Vector2i(1, 1), false], # to the bottom of it
	[Vector2(19, 1), 0.1, Vector2i(0, 0), true],
	[MOUTH, -2.6, Vector2i(1, 0), false], # in the mouth
	[Vector2(20, 0), -0.5, Vector2i(0, 0), false],
	[Vector2(20, 7), 0.7, Vector2i(0, 1), false], # chewing
]
const MOUTH := Vector2(15, -7)
## The palm of the other hand, where the can is from there, and the fingers that come round it.
const FAR := Vector2(23, 21)
const CAN_AT := Vector2i(-2, -7)
const FINGERS := [Vector2i(0, 5), Vector2i(1, 5), Vector2i(0, 7), Vector2i(1, 7)]
const CAN := ["9f9eae 6a3420 6a3420 6a3420 6a3420 7b798d", "446356 5c766e 526b64 4a635b 2b413b 20392d", "a68965 8c886c 7d7c61 78765c 5d543c 6a4d35",
	"e99962 eea169 eb9d64 e1925b c77b4a a45d3b", "e99962 eea169 ed9f67 e1935c c77b4a a45d3b", "e99962 eea169 eda068 e1935c c77a4a a45d3b",
	"907c5a c29367 cf9462 c68b5a 926642 5d4a34", "406255 4d6d5f 3f6053 3f6053 294337 20392e", "838997 758286 69777b 5b686c 49535b 555a69"]
const STEEL := Color("a9adb8")
const BEANS := Color("a4532f")
const SPOON := 8
## How far the shoulders and the mouth of the other bodies are from where they usually are.
const SHOULDERS := {"old": Vector2i(3, 3)}
const MOUTHS := {"old": Vector2i(7, 6)}
## In these rows, where a hand hung before it was taken away, nothing narrower than this is left standing on its own.
const HUNG := [64, 90]
const THREAD := 3


## `legs` is the whole sheet of what is worn below, before anything lies on it.
static func make(legs: Image, wears: Dictionary, woman: bool, beard: int, build: String) -> Array:
	var before := Wardrobe._only
	Wardrobe._only = Wardrobe._cell(ArmedLook.FROM)
	var chest := Wardrobe._layers(wears, woman, false, 0, ["chest"])
	var bare := wears.duplicate()
	bare.erase("face") # no mask while eating
	var head := Wardrobe._layers(bare, woman, false, beard, ["head"], build)
	var over := Wardrobe._layers(wears, woman, false, 0, ["over"])
	var behind := Wardrobe._layers(wears, woman, false, 0, ["behind"])
	var of := "w_" if woman else ""
	var skin := Wardrobe._sheet(of + "torso")
	var vest := Wardrobe._sheet(of + wears.jacket) if wears.get("jacket", "") in Wardrobe.OPEN_SIDED else null
	Wardrobe._only = before
	var ready := Wardrobe._sheet(wears.armed) if wears.has("armed") else null
	var arm := (ArmedLook._ready_arm(ready) if ready else ArmedLook._cut_arm(chest, skin)).map(func(piece: Array) -> Array: return [(piece[0] as Texture2D).get_image(), piece[1], piece[2]] + piece.slice(4))
	var shaded := arm.map(func(piece: Array) -> Array: return [_shaded(piece[0]), piece[1], piece[2]])
	ArmedLook._put_strap(over)
	var plain := ready.get_region(Rect2i(Vector2i.ZERO, Wardrobe.FRAME)) if ready else ArmedLook.body_of(chest, woman, vest)
	plain = ArmedLook._before(behind, plain)
	var bodies := {}
	var pictures := []
	for one: Array in PICTURES:
		if not bodies.has(one[2]):
			bodies[one[2]] = _body(legs, plain, head, one[2], over, build)
		pictures.append(_picture(bodies[one[2]], arm, shaded, one, build))
	return pictures


static func _body(legs: Image, plain: Image, head: Image, nods: Vector2i, over: Image, build: String) -> Image:
	var body := plain.duplicate() as Image
	body.blend_rect(head, Rect2i(Vector2i.ZERO, Wardrobe.FRAME), nods)
	Wardrobe._lay(body, over)
	var done := Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)
	ArmedLook._put([done], Wardrobe.SIDE, legs, ArmedLook._hips(legs), [body], [Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)])
	if build:
		var before := Wardrobe._only
		Wardrobe._only = Wardrobe._cell(Wardrobe.SIDE)
		done = Wardrobe._reshaped(done, build)
		Wardrobe._only = before
		_clear_threads(done)
	return done


static func _clear_threads(body: Image) -> void:
	for y in range(HUNG[0], HUNG[1]):
		var many := 0
		for x in range(Wardrobe.FRAME.x - 1, -1, -1):
			if body.get_pixel(x, y).a > 0.0:
				many += 1
			elif many > 0:
				if many <= THREAD:
					body.fill_rect(Rect2i(x + 1, y, many, 1), Color.TRANSPARENT)
				break


static func _picture(body: Image, arm: Array, shaded: Array, how: Array, build: String) -> Image:
	var fit: Array = ArmedLook.FITS[Wardrobe.SIDE]
	var shoulder := Vector2(ArmedLook.SHOULDER + fit[0] + SHOULDERS.get(build, Vector2i.ZERO))
	var picture := Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)
	_reach(picture, shaded, shoulder + Arms.FAR_SHOULDER, shoulder + FAR, 0.2)
	Wardrobe._lay(picture, body)
	var palm: Vector2 = shoulder + how[0]
	if how[0] == MOUTH:
		palm += Vector2(MOUTHS.get(build, Vector2i.ZERO) - SHOULDERS.get(build, Vector2i.ZERO))
	_spoon(picture, palm, how[1], how[3], SPOON - 3 if how[0] == MOUTH else SPOON)
	var can := Vector2i(shoulder + FAR) + CAN_AT
	for y in CAN.size():
		var row: PackedStringArray = CAN[y].split(" ")
		for x in row.size():
			picture.set_pixel(can.x + x, can.y + y, Color(row[x]))
	for spot: Vector2i in FINGERS:
		picture.set_pixelv(can + spot, (shaded[2][0] as Image).get_pixel(3, 3))
	_reach(picture, arm, shoulder, palm, 0.0)
	return picture


## An arm like those of Arms, painted: the forearm, the sleeve of the upper arm over it, and the hand.
static func _reach(on: Image, arm: Array, shoulder: Vector2, palm: Vector2, turn: float) -> void:
	var wrist := palm - Vector2.from_angle(turn) * Arms.PALM
	if arm[0].size() > 3: # the near arm of a drawn uniform
		shoulder += Arms.start(arm[0][3], wrist - shoulder)
	var joint := Arms.elbow(shoulder, wrist)
	var way := (wrist - joint).normalized()
	_turn(on, arm[1], joint, way.angle())
	_turn(on, arm[0], shoulder, (joint - shoulder).angle())
	_turn(on, arm[2], joint + way * Arms.FORE, turn)


## Every pixel is taken whole from the piece, so the edges stay hard.
static func _turn(on: Image, piece: Array, at: Vector2, turn: float) -> void:
	var from: Image = piece[0]
	var turned := Transform2D(turn - piece[2], at.round()) * Transform2D(0.0, -piece[1])
	var back := turned.affine_inverse()
	var box := Rect2i((turned * Rect2(Vector2.ZERO, from.get_size())).grow(1.0)).intersection(Rect2i(Vector2i.ZERO, on.get_size()))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var spot := Vector2i((back * Vector2(x + 0.5, y + 0.5)).floor())
			if Rect2i(Vector2i.ZERO, from.get_size()).has_point(spot):
				var ink := from.get_pixelv(spot)
				if ink.a > 0.5:
					on.set_pixel(x, y, ink)


static func _spoon(on: Image, palm: Vector2, turn: float, full: bool, shows: int) -> void:
	var way := Vector2.from_angle(turn)
	for i in shows:
		on.set_pixelv(Vector2i((palm + way * i).round()), STEEL if i % 3 else STEEL.lightened(0.2))
	if full:
		on.fill_rect(Rect2i(Vector2i((palm + way * (SPOON - 2)).round()) - Vector2i(0, 1), Vector2i(2, 1)), BEANS)


static func _shaded(piece: Image) -> Image:
	var dark := piece.duplicate() as Image
	for y in dark.get_height():
		for x in dark.get_width():
			dark.set_pixel(x, y, dark.get_pixel(x, y) * Arms.SHADE)
	return dark
