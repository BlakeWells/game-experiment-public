class_name BodyBag
extends RefCounted
## What a wrapped body looks like: one bag for everybody, whatever state they are in. It is worked out from a shape and a few inks,
## once for each kind, and laid over the body from the head down while somebody is at it. See Corpse.bagged and Undertaking.

const WIDE := 136
const TALL := 34
## How high the bag is from one end to the other: the head, the shoulders, the hips, the knees, the feet. Every WIDE / 17 pixels.
const TOPS := [8, 17, 21, 18, 23, 28, 30, 29, 26, 23, 21, 20, 18, 17, 18, 20, 14, 7]
## Where tape or a cord goes round it.
const TIES := [27, 66, 104]
## The inks of each kind: the edge, the shade, the rest, a fold in the light, where it shines, and what it is tied with.
const KINDS := {
	"plastic": {name = "trash bags", inks = [Color("0b0d10"), Color("1e2329"), Color("2d343c"), Color("4a5561"), Color("9aa8b5"), Color("a9ada8")]},
	"sheet": {name = "a sheet", inks = [Color("4e5250"), Color("8f9390"), Color("b3b6b1"), Color("cdcfca"), Color("dcded9"), Color("6d5a3e")]},
	"army": {name = "a body bag", inks = [Color("0f120d"), Color("2b3223"), Color("424b34"), Color("5b6747"), Color("7f8c64"), Color("1b1f14")]},
}

static var _made := {}


static func picture(kind: String) -> Texture2D:
	if not _made.has(kind):
		_made[kind] = ImageTexture.create_from_image(_make(KINDS[kind].inks, kind == "plastic"))
	return _made[kind]


static func _make(inks: Array, shines: bool) -> Image:
	var image := Image.create_empty(WIDE, TALL, false, Image.FORMAT_RGBA8)
	var folds := FastNoiseLite.new()
	folds.seed = 11
	folds.frequency = 0.11
	var step := WIDE / float(TOPS.size() - 1)
	for x in WIDE:
		var at := x / step
		var top := lerpf(TOPS[int(at)], TOPS[mini(int(at) + 1, TOPS.size() - 1)], smoothstep(0.0, 1.0, at - int(at)))
		var tie := TIES.any(func(where: int) -> bool: return absi(where - x) < 2)
		var near_tie := TIES.any(func(where: int) -> bool: return absi(where - x) < 4)
		var tall := roundi(top + folds.get_noise_2d(x * 2.0, 60.0) * 2.0) - (2 if tie else (1 if near_tie else 0))
		for up in tall:
			var part := up / float(maxi(1, tall - 1))
			var fold := folds.get_noise_2d(x * 1.6 + up * 2.2, up * 3.4) # they run across, from where it is tied
			var ink := 2
			if up == 0 or up == tall - 1:
				ink = 0
			elif part < 0.24 or fold < -0.22:
				ink = 1
			elif part > 0.4 and fold > 0.12:
				ink = 4 if shines and fold > 0.26 else 3
			if tie and ink > 0:
				ink = 5
			image.set_pixel(x, TALL - 1 - up, inks[ink])
	return image


## Draws it on a body that lies `at` a spot of the floor with that slope. `done` goes from 0 to 1 while it is wrapped, `left` is
## how much of the body there is, and `turned` whether the picture was turned round: in the usual one the head is on the right.
static func lay(on: CanvasItem, kind: String, at: Vector2, slope: float, done: float, left: float, turned: bool) -> void:
	var wide := roundf(WIDE * done)
	var tall := roundf(TALL * lerpf(0.55, 1.0, left))
	if wide < 2.0:
		return
	var from := WIDE - wide # from the head down
	var to := -WIDE / 2.0 + from
	on.draw_set_transform(at, slope, Vector2(1 if turned else -1, 1))
	on.draw_texture_rect_region(picture(kind), Rect2(to, -tall, wide, tall), Rect2(from, 0, wide, TALL))
	on.draw_set_transform(Vector2.ZERO)


## What is left of it once something tore it open.
static func scraps(on: CanvasItem, kind: String, at: Vector2, slope: float) -> void:
	var inks: Array = KINDS[kind].inks
	on.draw_set_transform(at, slope)
	for one: Array in [[-74, 9, 2], [-66, 4, 4], [-41, 7, 2], [-12, 5, 1], [18, 11, 2], [24, 4, 4], [47, 6, 2], [62, 13, 3], [70, 5, 5]]:
		on.draw_rect(Rect2(one[0], -one[2], one[1], one[2]), inks[0])
		on.draw_rect(Rect2(one[0] + 1, -one[2], one[1] - 2, 1), inks[3])
	on.draw_set_transform(Vector2.ZERO)
