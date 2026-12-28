class_name KnifeLook
extends RefCounted
## The bodies of a fight with a knife, for whatever is worn and for every build: legs out of the pictures there are, and the
## upper body from the side, without its arms, bent over or thrown back on top of them. KnifeArms adds the arms. Nothing has
## to be drawn for new clothes. Made once for each look, when somebody first needs it.

## By name: the picture that the legs come from, where the belt sits on them, how far the back leans ahead (in turns of a
## clock hand, so 0.5 is bent over), how much the head moves besides, and how far it nods.
const POSES := {
	"guard": [73, Vector2(43, 70), 0.14, Vector2i(1, 0), 0.0],
	"winds_up": [133, Vector2(51, 70), -0.12, Vector2i(1, 1), 0.0],
	"lunges": [137, Vector2(54, 80), 0.3, Vector2i(0, 0), 0.0],
	"pulls_out": [132, Vector2(57, 67), 0.1, Vector2i(1, 0), 0.0],
	"shoves": [132, Vector2(57, 67), 0.24, Vector2i(0, 0), 0.0],
	"backs_off": [75, Vector2(44, 69), -0.12, Vector2i(1, 1), 0.0],
	"stands": [0, Vector2(52, 64), 0.08, Vector2i(1, 1), 0.24],
	"is_shoved": [24, Vector2(51, 64), -0.26, Vector2i(2, 1), -0.2],
	"catches_himself": [28, Vector2(51, 66), -0.1, Vector2i(1, 1), 0.0],
	"is_hit": [72, Vector2(47, 70), 0.34, Vector2i(1, -1), 0.0],
	"folds": [74, Vector2(42, 70), 0.62, Vector2i(-1, 1), 0.42],
	"staggers_1": [28, Vector2(51, 66), 0.44, Vector2i(0, 1), 0.34],
	"staggers_2": [26, Vector2(51, 64), 0.4, Vector2i(0, 1), 0.34],
	"staggers_3": [22, Vector2(51, 65), 0.36, Vector2i(0, 1), 0.3],
	"hunches": [75, Vector2(44, 69), 0.32, Vector2i(0, 1), 0.26],
	"sinks_1": [77, Vector2(45, 74), 0.36, Vector2i(0, 2), 0.3],
	"sinks_2": [78, Vector2(42, 96), 0.34, Vector2i(0, 2), 0.34],
	"sits": [187, Vector2(40, 120), 0.1, Vector2i(2, 2), 0.3],
	"tips_1": [187, Vector2(40, 120), -0.5, Vector2i(3, 1), -0.3],
	"tips_2": [187, Vector2(40, 121), -1.05, Vector2i(2, 0), -0.75],
	"lies_1": [187, Vector2(40, 122), -1.42, Vector2i(1, 0), -1.3],
	"lies_2": [187, Vector2(40, 122), -1.36, Vector2i(1, 0), -1.1],
	"lies_3": [188, Vector2(40, 122), -1.44, Vector2i(1, 0), -1.4],
	"writhes": [188, Vector2(40, 121), -1.12, Vector2i(1, 0), -1.25],
}
static var NAMES := POSES.keys()
## In these the knees are in front of the belly.
const LOW := ["sinks_2", "sits", "tips_1", "tips_2", "lies_1", "lies_2", "lies_3", "writhes"]
## The belt and the shoulder in the picture that stands for somebody from the side.
const BELT := Vector2(52, 64)
const SHOULDER := Vector2(54, 36)
## Up to here whole rows move, which keeps every pixel. Beyond that the back is turned.
const ROWS_LEAN := 0.37
## Below the belt so much of the coat hangs down.
const HEM := 8
## On both sides of the usual picture, for whoever lies there.
const ROOM := 24

static var _made := {}
static var _head_moves := {}

var sheet: ImageTexture
var pieces: Array
var build := ""


## Of somebody like Folk.data.
static func of(about: Dictionary, key: String) -> KnifeLook:
	if not _made.has(key):
		_made[key] = _make(about)
	return _made[key]


static func number(pose: String) -> int:
	return NAMES.find(pose)


static func _make(about: Dictionary) -> KnifeLook:
	return make(about, POSES.values(), POSES.keys().map(func(called: String) -> bool: return called in LOW))


## The pictures of any `poses`, side by side, each like a line of POSES. `low` says of each whether the knees are in front.
static func make(about: Dictionary, poses: Array, low: Array) -> KnifeLook:
	var made := KnifeLook.new()
	made.build = FolkArms.build_of(about)
	var wears := FolkArms.wears_of(about)
	wears = Wardrobe.OUTFITS.get(wears.get("top", ""), wears)
	var woman: bool = about.woman and not made.build
	var of_her := "w_" if woman else ""
	var before := Wardrobe._only
	Wardrobe._only = Wardrobe._cell(ArmedLook.FROM)
	var chest := Wardrobe._layers(wears, woman, false, 0, ["chest"])
	var over := Wardrobe._layers(wears, woman, false, 0, ["over"])
	var head := Wardrobe._layers(wears, woman, false, int(about.get("beard", 0)), ["head"], made.build)
	var bare := Wardrobe._sheet(of_her + "torso")
	var vest := Wardrobe._sheet(of_her + wears.jacket) if wears.get("jacket", "") in Wardrobe.OPEN_SIDED else null
	var ready := Wardrobe._whole(wears.armed) if wears.has("armed") else null
	made.pieces = ArmedLook._ready_arm(ready) if ready else ArmedLook._cut_arm(chest, bare)
	var body := ready.get_region(Rect2i(Vector2i.ZERO, Wardrobe.FRAME)) if ready else ArmedLook.body_of(chest, woman, vest)
	ArmedLook._put_strap(over)
	Wardrobe._lay(body, over)
	body = ArmedLook._before(Wardrobe._layers(wears, woman, false, 0, ["behind"]), body)
	body = _from_side(body, made.build)
	head = _head_from_side(head, made.build)
	body.fill_rect(Rect2i(0, int(BELT.y) + HEM, Wardrobe.FRAME.x, Wardrobe.FRAME.y), Color.TRANSPARENT)
	Wardrobe._only = Rect2i()
	var trousers := Wardrobe._sheet(of_her + wears.get("trousers", "legs")).duplicate() as Image
	Wardrobe._lay(trousers, Wardrobe._sheet(of_her + wears.get("shoes", "feet")))
	var hips := _from_side(ArmedLook._hips(trousers), made.build)
	var whole := Image.create_empty((Wardrobe.FRAME.x + 2 * ROOM) * poses.size(), Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)
	for i in poses.size():
		var pose: Array = poses[i]
		Wardrobe._only = Wardrobe._cell(pose[0])
		var legs := trousers.get_region(Wardrobe._only)
		if made.build:
			legs = Wardrobe._reshaped(legs, made.build)
			EatingLook._clear_threads(legs)
		whole.blit_rect(_picture(legs, hips, body, head, pose, low[i]), Rect2i(0, 0, Wardrobe.FRAME.x + 2 * ROOM, Wardrobe.FRAME.y), Vector2i(i * (Wardrobe.FRAME.x + 2 * ROOM), 0))
	Wardrobe._only = before
	made.sheet = ImageTexture.create_from_image(whole)
	return made


## A layer of the picture that the arm is cut from, put where it is in the picture from the side, on the body it is for.
static func _from_side(layer: Image, build_of: String) -> Image:
	var moved := Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)
	moved.blend_rect(layer, Rect2i(Vector2i.ZERO, Wardrobe.FRAME), ArmedLook.FITS[Wardrobe.SIDE][0])
	if build_of:
		var before := Wardrobe._only
		Wardrobe._only = Wardrobe._cell(Wardrobe.SIDE)
		moved = Wardrobe._reshaped(moved, build_of)
		Wardrobe._only = before
	return moved


## A head is drawn for its build already. Shaped once more it would lose its forehead, so it only moves to where that would be.
static func _head_from_side(head: Image, build_of: String) -> Image:
	var plain := _from_side(head, "")
	if not build_of:
		return plain
	if not _head_moves.has(build_of):
		_head_moves[build_of] = _moved_by(plain, _from_side(head, build_of))
	var moved := Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)
	moved.blend_rect(plain, Rect2i(Vector2i.ZERO, Wardrobe.FRAME), _head_moves[build_of])
	return moved


## The way by which most pixels of one picture come to lie on the same ones of the other.
static func _moved_by(from: Image, to: Image) -> Vector2i:
	var wide := from.get_width()
	var a := from.get_data().to_int32_array()
	var b := to.get_data().to_int32_array()
	var used: Array[int] = []
	for i in a.size():
		if (a[i] >> 24) & 0xff:
			used.append(i)
	var best := Vector2i.ZERO
	var most := -1
	for y in range(-4, 11):
		for x in range(-12, 13):
			var same := 0
			for i in used:
				var at := i + y * wide + x
				if at >= 0 and at < b.size() and b[at] == a[i]:
					same += 1
			if same > most:
				most = same
				best = Vector2i(x, y)
	return best


static func _picture(legs: Image, hips: Image, body: Image, head: Image, pose: Array, low: bool) -> Image:
	var aside := Vector2i(ROOM, 0)
	var all := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
	var done := Image.create_empty(all.size.x + 2 * ROOM, all.size.y, false, Image.FORMAT_RGBA8)
	if not low: # where a hand hung in front of them there is nothing
		done.blend_rect(hips, all, Vector2i((pose[1] - BELT).round()) + aside)
		done.blend_rect(legs, all, aside)
		ArmedLook._mend(done, int(pose[1].y) + 4, int(pose[1].y) + 26)
	_bend(done, body, pose[1] + Vector2(aside), pose[2])
	if low:
		done.blend_rect(legs, all, aside)
	# A face would be pulled out of shape, so the head moves as a whole, and only nods.
	var neck := Vector2(BELT.x, ArmedLook.NECK + ArmedLook.FITS[Wardrobe.SIDE][0].y)
	if pose[4] == 0.0:
		done.blend_rect(head, all, Vector2i((spot(pose, neck) - neck).round()) + pose[3] + aside)
	else:
		EatingLook._turn(done, [head, neck, 0.0], spot(pose, neck) + Vector2(pose[3] + aside), pose[4])
	return done


static func _bend(on: Image, body: Image, belt: Vector2, lean: float) -> void:
	if absf(lean) <= ROWS_LEAN:
		for y in range(0, int(BELT.y) + HEM):
			on.blend_rect(body, Rect2i(0, y, Wardrobe.FRAME.x, 1), Vector2i(roundi(belt.x - BELT.x + (BELT.y - y) * lean), y + int(belt.y - BELT.y)))
		return
	EatingLook._turn(on, [body, BELT, 0.0], belt, lean)


## Where a spot of the upper body from the side is in a pose.
static func spot(pose: Array, of_side: Vector2) -> Vector2:
	var from := of_side - BELT
	if absf(pose[2]) <= ROWS_LEAN:
		return pose[1] + from + Vector2(-from.y * pose[2], 0)
	return pose[1] + from.rotated(pose[2])
