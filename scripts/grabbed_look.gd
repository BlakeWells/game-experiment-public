class_name GrabbedLook
extends RefCounted
## The pictures of somebody whom the Mimic has by the throat, made for whatever they wear, like those of EatingLook: legs from
## the running pictures, which look like kicking in the air, the body without arms, both arms bent to the throat, and the
## head turned on its neck. Nothing has to be drawn for new clothes or bodies.

const FRAME := Vector2i(120, 172)
const COLUMNS := 5
const ROWS := 2
## Where a picture of the Wardrobe is in one of these. There is room for feet that hang down.
const AT := Vector2i(10, 12)
## The throat, in these pictures. This is where the hand is.
const THROAT := Vector2(64, 40)
## The neck in the picture ArmedLook.FROM, which the head turns on.
const NECK := Vector2(57, 31)
## The neck of the other bodies is so far from there.
const NECKS := {"old": Vector2i(6, 6)}
const HELD := 0
const KICKS := [1, 2, 3, 4]
const SNAPS := 5
const LIMP := [6, 7]
const LANDS := [8, 9]
## By picture: the legs, whether they hang, how the head is turned, and the palms of the near and the far arm, counted from the
## near shoulder.
const PICTURES := [
	[0, 0.0, -0.12, Vector2(10, -4), Vector2(12, -7)],
	[63, 0.0, -0.28, Vector2(9, -4), Vector2(12, -8)],
	[65, 0.0, -0.36, Vector2(12, -5), Vector2(11, -7)],
	[67, 0.0, -0.3, Vector2(9, -5), Vector2(14, -6)],
	[68, 0.0, -0.38, Vector2(11, -3), Vector2(12, -8)],
	[65, 0.0, -0.75, Vector2(26, 9), Vector2(-14, 20)],
	[0, 0.62, -1.0, Vector2(1, 35), Vector2(-3, 34)],
	[0, 0.78, -0.92, Vector2(4, 34), Vector2(0, 35)],
	[77, 0.0, 0.35, Vector2(8, 32), Vector2(12, 30)],
	[78, 0.0, 0.6, Vector2(10, 28), Vector2(14, 27)],
]
## From this row on it is foot, and this is the ankle that it turns on.
const FOOT_FROM := 127
const ANKLES := Vector2(52, 127)


var sheet: ImageTexture
var _pictures: Image
var _done := 0
var _wears: Dictionary
var _of := ""
var _build := ""
var _hips: Image
var _body: Image
var _head: Image
var _neck := NECK
var _arm: Array
var _shaded: Array


static func make(wears: Dictionary, woman: bool, beard := 0, build := "") -> GrabbedLook:
	var made := GrabbedLook.new()
	made._wears = Wardrobe.OUTFITS.get(wears.get("top", ""), wears)
	made._build = build
	made._of = "w_" if woman and not build else ""
	made._cut(beard)
	return made


## One picture more. They take a hundredth of a second each, so they are made one by one before they are needed. True when
## there are no more to make.
func step() -> bool:
	if _done < PICTURES.size():
		_add(_done)
		_done += 1
		if _done == PICTURES.size():
			sheet = ImageTexture.create_from_image(_pictures)
	return sheet != null


func finish() -> void:
	while not step():
		pass


func _cut(beard: int) -> void:
	var before := Wardrobe._only
	var woman := _of != ""
	Wardrobe._only = Wardrobe._cell(ArmedLook.FROM)
	var chest := Wardrobe._layers(_wears, woman, false, 0, ["chest"])
	var over := Wardrobe._layers(_wears, woman, false, 0, ["over"])
	_head = Wardrobe._layers(_wears, woman, false, beard, ["head"], _build)
	var vest := Wardrobe._sheet(_of + _wears.jacket) if _wears.get("jacket", "") in Wardrobe.OPEN_SIDED else null
	_arm = ArmedLook._cut_arm(chest, Wardrobe._sheet(_of + "torso")).map(func(piece: Array) -> Array: return [(piece[0] as Texture2D).get_image(), piece[1], piece[2]])
	_shaded = _arm.map(func(piece: Array) -> Array: return [EatingLook._shaded(piece[0]), piece[1], piece[2]])
	_hips = Wardrobe._sheet(_of + _wears.get("trousers", "legs")).duplicate() as Image
	_hips.fill_rect(Rect2i(0, 0, ArmedLook.BACK[-1][1], Wardrobe.FRAME.y), Color.TRANSPARENT)
	_hips.fill_rect(Rect2i(0, 82, Wardrobe.FRAME.x, Wardrobe.FRAME.y), Color.TRANSPARENT)
	ArmedLook._put_strap(over)
	_body = ArmedLook.body_of(chest, woman, vest)
	Wardrobe._lay(_body, over)
	_body = ArmedLook._before(Wardrobe._layers(_wears, woman, false, 0, ["behind"]), _body)
	if _build: # their heads only get their shape in the picture that they were drawn for: standing upright
		Wardrobe._only = Wardrobe._cell(Wardrobe.SIDE)
		var upright := Wardrobe._layers(_wears, woman, false, beard, ["head"], _build)
		_head = Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)
		_head.blend_rect(Wardrobe._reshaped(upright, _build), Rect2i(Vector2i.ZERO, Wardrobe.FRAME), -(ArmedLook.FITS[Wardrobe.SIDE][0] as Vector2i))
		_neck = NECK + Vector2(NECKS.get(_build, Vector2i.ZERO))
	Wardrobe._only = before
	_pictures = Image.create_empty(FRAME.x * COLUMNS, FRAME.y * ROWS, false, Image.FORMAT_RGBA8)


func _add(i: int) -> void:
	var one: Array = PICTURES[i]
	var before := Wardrobe._only
	Wardrobe._only = Wardrobe._cell(one[0])
	var legs := Wardrobe._sheet(_of + _wears.get("trousers", "legs")).duplicate() as Image
	Wardrobe._lay(legs, Wardrobe._sheet(_of + _wears.get("shoes", "feet")))
	var picture := _picture(one, legs)
	Wardrobe._only = before
	var fit: Array = ArmedLook.FITS[one[0]]
	var shoulder := Vector2(ArmedLook.SHOULDER + fit[0] + EatingLook.SHOULDERS.get(_build, Vector2i.ZERO) + AT + Vector2i(roundi((ArmedLook.BELT.y - ArmedLook.SHOULDER.y) * fit[1]), 0))
	var done := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	EatingLook._reach(done, _shaded, shoulder + Arms.FAR_SHOULDER, shoulder + one[4], _turn_of(one[4]))
	Wardrobe._lay(done, picture)
	EatingLook._reach(done, _arm, shoulder, shoulder + one[3], _turn_of(one[3]))
	var by := Vector2i.ZERO
	if not i in LANDS: # in all the others the throat is in the same spot
		by = Vector2i(THROAT - _neck) - (fit[0] as Vector2i) - AT
	_pictures.blit_rect(done, Rect2i(Vector2i.ZERO, FRAME).intersection(Rect2i(-by, FRAME)), Vector2i(i % COLUMNS, i / COLUMNS) * FRAME + by.maxi(0))


## A hand at the throat closes round it, a hand that hangs points down.
static func _turn_of(palm: Vector2) -> float:
	return 1.35 if palm.y > 15.0 else (0.4 if palm.y > 0.0 else -0.9)


func _picture(one: Array, legs: Image) -> Image:
	var all := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
	var fit: Array = ArmedLook.FITS[one[0]]
	var by: Vector2i = fit[0]
	var low: bool = one[0] >= Wardrobe.CLIPS.crouch[0]
	var belt := ArmedLook.BELT.y + by.y
	# What sticks out above the belt was an arm.
	legs.fill_rect(Rect2i(0, 0, ArmedLook.BELT.x + by.x - 8 if low else all.size.x, belt - (6 if low else 1)), Color.TRANSPARENT)
	var done := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
	ArmedLook._lean(done, _hips, by, fit[1])
	if not low:
		done.blend_rect(legs, all, Vector2i.ZERO)
		ArmedLook._mend(done, belt + 6, belt + 26)
	ArmedLook._lean(done, ArmedLook._shorter(_body) if low else _body, by, fit[1])
	if low: # the knees are in front of the belly
		done.blend_rect(legs, all, Vector2i.ZERO)
	EatingLook._clear_threads(done)
	if _build:
		done = Wardrobe._reshaped(done, _build)
	var turned := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
	var neck := _neck + Vector2(by + Vector2i(roundi((ArmedLook.BELT.y - ArmedLook.NECK) * fit[1]), 0))
	EatingLook._turn(turned, [_head, _neck, 0.0], neck, one[2])
	Wardrobe._lay(done, turned)
	var big := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	big.blit_rect(done, all, AT)
	if one[1] > 0.0: # the feet point down
		var feet := big.get_region(Rect2i(0, FOOT_FROM + AT.y, FRAME.x, FRAME.y - FOOT_FROM - AT.y))
		big.fill_rect(Rect2i(0, FOOT_FROM + AT.y + 1, FRAME.x, FRAME.y), Color.TRANSPARENT)
		EatingLook._turn(big, [feet, Vector2(ANKLES.x + AT.x, 0), 0.0], ANKLES + Vector2(AT), one[1])
	return big
