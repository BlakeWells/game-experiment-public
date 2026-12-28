class_name ShotLook
extends RefCounted
## The pictures of somebody who is shot, falls and lies there, made for whatever they wear, like those of GrabbedLook: legs
## from the movements there are, the body without arms on top of them, both arms bent to where they are needed, and the head
## turned on its neck. So nothing has to be drawn for new clothes or bodies, and a line drawn around the clothes is on
## these as well. How they follow each other is in ShotFall. The ones in LIES are also what is left of the dead: see `lying`.
##
## Of a convert the face comes open meanwhile, the hands are claws, and its skin turns grey. It lies there with its arms and
## knees drawn up, like an insect, so nobody takes it for one of the neighbours.

const FRAME := Vector2i(160, 180)
## Where a picture of the Wardrobe is in one of these. There is room for arms over the head.
const AT := Vector2i(30, 34)
const COLUMNS := 6
## The column in them on which somebody stands.
const MIDDLE := 80.0

## By picture: the legs, how far the body leans ahead besides what these legs ask for, how the head is turned, the palms of the near and the
## far arm, counted from the near shoulder, and how big the wound is. "open" is how far the face of a convert is, "grey" how
## much of the color has left its skin.
const PEOPLE := {
	"hit": {legs = 0, leans = -0.2, head = -0.4, near = Vector2(19, 3), far = Vector2(23, -7), wound = 2},
	"holds": {legs = 23, leans = 0.16, head = 0.25, near = Vector2(8, 13), far = Vector2(12, 17), wound = 3},
	"reels": {legs = 19, leans = -0.14, head = -0.2, near = Vector2(8, 13), far = Vector2(-13, 20), wound = 4},
	"buckles": {legs = 77, leans = -0.05, head = 0.35, near = Vector2(9, 14), far = Vector2(18, 24), wound = 4},
	"sinks": {legs = 78, leans = -0.42, head = -0.15, near = Vector2(-7, 27), far = Vector2(10, 29), wound = 5},
	"flops": {legs = 65, leans = -0.3, head = -0.4, near = Vector2(-12, 22), far = Vector2(20, -16), wound = 5},
	"back": {legs = 17, leans = -0.06, head = -0.3, near = Vector2(-13, 30), far = Vector2(8, -30), wound = 7},
	"arches": {legs = 23, leans = -0.24, head = -0.5, near = Vector2(-16, 8), far = Vector2(20, -12), wound = 3},
	"pitches": {legs = 77, leans = 0.3, head = 0.5, near = Vector2(22, 20), far = Vector2(26, 12), wound = 4},
	"drops": {legs = 65, leans = 0.12, head = -0.2, near = Vector2(27, -4), far = Vector2(20, -16), wound = 5},
	"front": {legs = 9, leans = 0.04, head = 0.3, near = Vector2(-8, 34), far = Vector2(9, -30), wound = 4},
	"limp": {legs = 0, leans = 0.0, head = -1.0, near = Vector2(1, 35), far = Vector2(-3, 34), wound = 0},
	"hurt_1": {legs = 17, leans = -0.06, head = -0.12, near = Vector2(9, 13), far = Vector2(12, 26), wound = 5},
	"hurt_2": {legs = 17, leans = -0.04, head = -0.02, near = Vector2(10, 14), far = Vector2(12, 26), wound = 5},
}
const CONVERTS := {
	"hit": {legs = 0, leans = -0.24, head = -0.3, near = Vector2(22, -9), far = Vector2(20, -18), wound = 2, open = 3},
	"holds": {legs = 23, leans = 0.22, head = 0.35, near = Vector2(20, 14), far = Vector2(25, 5), wound = 3, open = 4},
	"reels": {legs = 66, leans = -0.4, head = -0.6, near = Vector2(-14, -22), far = Vector2(22, -20), wound = 4, open = 4},
	"buckles": {legs = 77, leans = -0.15, head = 0.2, near = Vector2(24, -4), far = Vector2(24, 14), wound = 4, open = 4, grey = 0.2},
	"sinks": {legs = 78, leans = -0.42, head = -0.4, near = Vector2(25, 2), far = Vector2(20, -10), wound = 5, open = 4, grey = 0.35},
	"flops": {legs = 78, leans = -0.3, head = -0.2, near = Vector2(27, -8), far = Vector2(29, 8), wound = 6, open = 4, grey = 0.5},
	"back": {legs = 78, leans = -0.2, head = -0.45, near = Vector2(28, 7), far = Vector2(28, -10), wound = 7, open = 4, grey = 0.65, curls = 0.6},
	"arches": {legs = 23, leans = -0.3, head = -0.7, near = Vector2(-20, -8), far = Vector2(20, -20), wound = 3, open = 4},
	"pitches": {legs = 77, leans = 0.3, head = 0.5, near = Vector2(26, 14), far = Vector2(28, 4), wound = 4, open = 4, grey = 0.2},
	"drops": {legs = 65, leans = 0.12, head = -0.2, near = Vector2(27, -4), far = Vector2(20, -16), wound = 5, open = 4, grey = 0.5},
	"front": {legs = 25, leans = 0.05, head = -0.35, near = Vector2(-6, 32), far = Vector2(8, -28), wound = 6, open = 4, grey = 0.65},
}
const LIES := ["back", "front", "limp"]
## The color of its skin once nothing is left in it.
const GREY := Color("8d8f8a")
## Where the wrist is in the claw.
const WRIST := Vector2(13, 3)
## Where the bullet went in, in the picture ArmedLook.FROM.
const WOUND := Vector2i(64, 47)

static var _made := {}
static var _bodies := {}
static var _claw: Image

var sheet: ImageTexture
var poses: Dictionary
var is_convert := false
## By picture, in the picture: the outline of what is there, and the hips, on which everything turns.
var outlines := {}
var hips := {}
var _lying := {}
var _names: Array
var _pictures: Image
var _done := 0
var _parts: GrabbedLook
var _heads := []
var _tones := {}


## Everybody dressed alike shares one. `convert` is for what comes out from behind a face.
static func of(about: Dictionary, convert := false) -> ShotLook:
	var key := Folk.key_of(about) + (" convert" if convert else "")
	if not _made.has(key):
		if _made.size() >= 24:
			_made.erase(_made.keys()[0])
		_made[key] = ShotLook.new()
		_made[key]._begin(about, convert)
	return _made[key]


func _begin(about: Dictionary, convert: bool) -> void:
	var build: String = about.get("body", "") if Wardrobe.BUILDS.has(about.get("body", "")) else ""
	var wears: Dictionary = about.wears if about.get("wears", {}) else Wardrobe.worn_by(about.career if Careers.ALL.has(about.career) else "unemployed")
	is_convert = convert
	poses = CONVERTS if convert else PEOPLE
	_names = poses.keys()
	_parts = GrabbedLook.make(wears, about.woman, int(about.get("beard", 0)), build)
	_heads = [_parts._head]
	if convert:
		_open_up(about.woman)


## The picture of that name in the sheet.
func number(pose: String) -> int:
	return _names.find(pose)


func cell(pose: String) -> Rect2i:
	var i := number(pose)
	return Rect2i(Vector2i(i % COLUMNS, i / COLUMNS) * FRAME, FRAME)


## What they take up once they lie on their back, or on their face in "front", around the corner on which they turned.
func lies_in(pose: String) -> Rect2:
	var turn := Transform2D(PI / 2.0 if pose == "front" else -PI / 2.0, Vector2.ZERO)
	var box := Rect2(turn * (outlines[pose][0] as Vector2), Vector2.ZERO)
	for spot: Vector2 in outlines[pose]:
		box = box.expand(turn * spot)
	return box


func rows() -> int:
	return ceili(_names.size() / float(COLUMNS))


## One picture more, so that nothing stops when somebody falls. True when there are no more to make.
func step() -> bool:
	if sheet == null:
		if _pictures == null:
			_pictures = Image.create_empty(FRAME.x * COLUMNS, FRAME.y * rows(), false, Image.FORMAT_RGBA8)
		var pose: String = _names[_done]
		var picture := draw(pose)
		outlines[pose] = _outline(picture)
		var fit: Array = ArmedLook.FITS[poses[pose].legs]
		hips[pose] = Vector2(ArmedLook.BELT + fit[0] + AT + Vector2i(0, 8))
		if pose in LIES:
			_lying[pose] = picture
		_pictures.blit_rect(picture, Rect2i(Vector2i.ZERO, FRAME), cell(pose).position)
		_done += 1
		if _done == _names.size():
			sheet = ImageTexture.create_from_image(_pictures)
			_pictures = null
	return sheet != null


static func _outline(picture: Image) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var used := picture.get_used_rect()
	for y in range(used.position.y, used.end.y):
		var row := picture.get_region(Rect2i(0, y, FRAME.x, 1)).get_used_rect()
		if row.has_area():
			for x: int in [row.position.x, row.end.x]:
				spots.append(Vector2(x, y))
				spots.append(Vector2(x, y + 1))
	return Geometry2D.convex_hull(spots)


func finish() -> void:
	while not step():
		pass


## The heads by how far the face is open.
func _open_up(woman: bool) -> void:
	for open in range(1, 5):
		var head := _parts._head.duplicate() as Image
		var face := Wardrobe._sheet(Wardrobe.open_face(woman, open, _parts._wears)).get_region(Wardrobe._cell(ArmedLook.FROM))
		head.blend_rect(face, Rect2i(Vector2i.ZERO, Wardrobe.FRAME), Vector2i.ZERO)
		_heads.append(head)
	if _claw == null:
		var from := Wardrobe._cell(14).position
		_claw = Wardrobe._sheet("claws_2").get_region(Rect2i(from + Vector2i(16, 74), Vector2i(26, 42)))


## Head, near arm and far arm, with so much of the color gone. A claw hangs from the wrist where a hand was.
func _in_tone(open: int, grey: float) -> Array:
	var key := "%d %.2f" % [open, grey]
	if not _tones.has(key):
		var arm := _parts._arm.duplicate()
		var shaded := _parts._shaded.duplicate()
		if is_convert:
			arm[2] = [_claw, WRIST, PI / 2.0]
			shaded[2] = [EatingLook._shaded(_claw), WRIST, PI / 2.0]
		var pale := func(piece: Array) -> Array: return [_pale(piece[0], grey), piece[1], piece[2]]
		_tones[key] = [_pale(_heads[open], grey), arm.map(pale), shaded.map(pale)]
	return _tones[key]


static func _pale(piece: Image, grey: float) -> Image:
	if grey <= 0.0:
		return piece
	var done := piece.duplicate() as Image
	for y in done.get_height():
		for x in done.get_width():
			var ink := done.get_pixel(x, y)
			if ink.a > 0.0 and ink.h < 0.12 and ink.s > 0.15 and ink.s < 0.5 and ink.v > 0.4 or Wardrobe.is_tanned(ink): # skin, also in the shade
				done.set_pixel(x, y, ink.lerp(GREY * Color(ink.v, ink.v, ink.v) * 1.25, grey))
	return done


func draw(pose: String) -> Image:
	var one: Dictionary = poses[pose]
	var tone := _in_tone(one.get("open", 0), one.get("grey", 0.0))
	var fit: Array = ArmedLook.FITS[one.legs]
	var by: Vector2i = fit[0]
	var leans: float = fit[1] + one.leans
	var belt := ArmedLook.BELT.y
	var picture := _body(one, by, leans)
	var neck := Vector2(by + AT + Vector2i(roundi((belt - ArmedLook.NECK) * leans), 0)) + _parts._neck
	var shoulder := Vector2(ArmedLook.SHOULDER + by + AT + EatingLook.SHOULDERS.get(_parts._build, Vector2i.ZERO) + Vector2i(roundi((belt - ArmedLook.SHOULDER.y) * leans), 0))
	var done := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	EatingLook._reach(done, tone[2], shoulder + Arms.FAR_SHOULDER, shoulder + one.far, _turn_of(one, one.far))
	done.blend_rect(picture, Rect2i(Vector2i.ZERO, FRAME), Vector2i.ZERO)
	EatingLook._turn(done, [tone[0], _parts._neck, 0.0], neck, one.head)
	EatingLook._reach(done, tone[1], shoulder, shoulder + one.near, _turn_of(one, one.near))
	return done


## A hand goes on the way its arm goes. Those of a convert that lies there curl in.
static func _turn_of(one: Dictionary, palm: Vector2) -> float:
	return palm.angle() + one.get("curls", 0.0)


func _body(one: Dictionary, by: Vector2i, leans: float) -> Image:
	var all := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
	var low: bool = one.legs >= Wardrobe.CLIPS.crouch[0]
	var belt := ArmedLook.BELT.y + by.y
	var before := Wardrobe._only
	Wardrobe._only = Wardrobe._cell(one.legs)
	var legs := Wardrobe._sheet(_parts._of + _parts._wears.get("trousers", "legs")).duplicate() as Image
	Wardrobe._lay(legs, Wardrobe._sheet(_parts._of + _parts._wears.get("shoes", "feet")))
	# What sticks out above the belt was an arm.
	legs.fill_rect(Rect2i(0, 0, ArmedLook.BELT.x + by.x - 8 if low else all.size.x, belt - (6 if low else 1)), Color.TRANSPARENT)
	var body := _parts._body.duplicate() as Image
	if one.wound:
		_bleed(body, one.wound)
	var done := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
	ArmedLook._lean(done, _parts._hips, by, leans)
	if not low:
		done.blend_rect(legs, all, Vector2i.ZERO)
		ArmedLook._mend(done, belt + 6, belt + 26)
	ArmedLook._lean(done, ArmedLook._shorter(body) if low else body, by, leans)
	if low: # the knees are in front of the belly
		done.blend_rect(legs, all, Vector2i.ZERO)
	EatingLook._clear_threads(done)
	if _parts._build:
		done = Wardrobe._reshaped(done, _parts._build)
	Wardrobe._only = before
	var big := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	big.blit_rect(done, all, AT)
	return big


## A ragged stain around where it went in, and what runs down from there.
static func _bleed(body: Image, big: int) -> void:
	for y in range(-big, big * 3):
		for x in range(-big, big + 1):
			var ragged := fposmod(sin(x * 12.9 + y * 78.2) * 437.5, 1.0)
			var far := Vector2(x, y * (1.0 if y < 0 else 0.42)).length() + ragged * 1.8
			var at := WOUND + Vector2i(x, y)
			if far < big and body.get_pixelv(at).a > 0.5:
				body.set_pixelv(at, Color("2a0a0d") if absi(x) + absi(y) < 2 else (Blood.WET if far < big * 0.6 else Blood.DARK))


# --- the dead ------------------------------------------------------------------------------------------------------------

## What Carrion keeps of somebody who lies there like that, see Folk.lying. `pose` is one of LIES.
static func key_of(about: Dictionary, pose := "back", convert := false) -> String:
	return Folk.LOOK + JSON.stringify([about.career, about.woman, about.get("wears", {}), about.get("beard", 0), about.get("body", ""), pose, convert])


## Who that is: what Folk.DATA says about their looks, how they lie there, and whether it was a convert.
static func read(key: String) -> Dictionary:
	var one: Array = JSON.parse_string(key.trim_prefix(Folk.LOOK))
	return {about = {career = one[0], woman = one[1], wears = one[2], beard = int(one[3]), body = one[4] if one.size() > 4 else ""},
		pose = one[5] if one.size() > 5 else LIES[0], convert = one.size() > 6 and one[6]}


## Lying with the face up, or down in "front". The head is on the left, and in "front" on the right.
static func lying(about: Dictionary, pose: String, convert: bool) -> ImageTexture:
	var look := ShotLook.of(about, convert)
	if not look.poses.has(pose):
		pose = LIES[0]
	var image := (look._lying[pose] if look._lying.has(pose) else look.draw(pose)).duplicate() as Image
	image.rotate_90(CLOCKWISE if pose == "front" else COUNTERCLOCKWISE)
	return ImageTexture.create_from_image(image.get_region(image.get_used_rect()))
