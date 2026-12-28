class_name KnifeArms
extends Arms
## The arms of somebody in a fight with a knife, on the bodies of KnifeLook, or on those of ArmedLook while they walk: drawing
## it, stabbing, being stabbed, shoving somebody away, and going down. Folk says which and since when.

## Each step is [second, body, near hand, how it points, far hand, how that points]. Hands are counted from the near shoulder,
## ahead and down. WOUND is where it went in. Between two steps the hands glide.
const WOUND := Vector2(999, 0)
const MOTIONS := {
	"draws": [
		[0.0, "guard", Vector2(-3, 27), 1.5, Vector2(12, 26), 0.9],
		[0.16, "guard", Vector2(-9, 25), 2.0, Vector2(20, 18), 0.2],
		[0.3, "guard", Vector2(4, 24), 0.8, Vector2(24, 10), -0.4],
		[0.45, "guard", Vector2(14, 21), -0.12, Vector2(25, 9), -0.6],
	],
	"guards": [
		[0.0, "guard", Vector2(14, 21), -0.12, Vector2(25, 9), -0.6],
		[0.5, "guard", Vector2(16, 20), -0.2, Vector2(26, 8), -0.65],
		[1.0, "guard", Vector2(14, 21), -0.12, Vector2(25, 9), -0.6],
	],
	"stabs": [
		[0.0, "guard", Vector2(14, 21), -0.12, Vector2(25, 9), -0.6],
		[0.12, "winds_up", Vector2(-6, 24), 0.2, Vector2(31, 4), -0.2],
		[0.27, "winds_up", Vector2(-13, 19), 0.12, Vector2(35, -2), 0.0],
		[0.3, "lunges", Vector2(6, 16), 0.0, Vector2(35, -8), 0.1],
		[0.36, "lunges", Vector2(35, 5), -0.06, Vector2(36, -9), 0.3],
		[0.46, "lunges", Vector2(33, 3), -0.3, Vector2(35, -8), 0.4],
		[0.58, "lunges", Vector2(35, 1), -0.36, Vector2(36, -7), 0.4],
		[0.66, "pulls_out", Vector2(12, 12), -0.1, Vector2(34, 0), 0.1],
		[0.8, "pulls_out", Vector2(2, 20), 0.1, Vector2(28, 6), -0.3],
		[0.95, "guard", Vector2(14, 21), -0.12, Vector2(25, 9), -0.6],
	],
	"is_stabbed": [
		[0.0, "is_hit", Vector2(20, 14), 0.6, Vector2(24, 4), -0.6],
		[0.09, "folds", Vector2(18, 22), 0.9, Vector2(24, 12), 0.2],
		[0.2, "folds", WOUND, 2.6, Vector2(22, 14), 0.4],
		[0.34, "folds", WOUND, 2.6, Vector2(14, 24), 1.6],
		[0.42, "staggers_1", WOUND, 2.6, Vector2(24, 12), 0.0],
		[0.56, "staggers_2", WOUND, 2.6, Vector2(20, 18), 0.5],
		[0.7, "staggers_3", WOUND, 2.6, Vector2(16, 22), 0.9],
		[0.86, "hunches", WOUND, 2.6, Vector2(12, 26), 1.4],
	],
	"pleads": [
		[0.0, "backs_off", Vector2(14, 10), -0.6, Vector2(16, 6), -0.7],
		[0.18, "backs_off", Vector2(25, 0), -1.1, Vector2(27, -6), -1.2],
		[0.4, "backs_off", Vector2(27, -2), -1.2, Vector2(26, -8), -1.3],
		[0.62, "backs_off", Vector2(25, 0), -1.1, Vector2(28, -5), -1.2],
		[0.84, "backs_off", Vector2(27, -2), -1.2, Vector2(26, -8), -1.3],
		[1.1, "backs_off", Vector2(24, 1), -1.0, Vector2(27, -5), -1.1],
	],
	"shoves": [
		[0.0, "hunches", Vector2(10, 12), -0.4, Vector2(12, 10), -0.4],
		[0.1, "shoves", Vector2(22, 2), -0.7, Vector2(24, 0), -0.7],
		[0.18, "shoves", Vector2(37, -3), -0.9, Vector2(37, -5), -0.9],
		[0.32, "shoves", Vector2(36, -1), -0.8, Vector2(36, -3), -0.8],
		[0.5, "hunches", WOUND, 2.6, Vector2(24, 12), 0.0],
	],
	"is_shoved": [
		[0.0, "is_shoved", Vector2(20, -6), -0.9, Vector2(24, -12), -1.0],
		[0.16, "is_shoved", Vector2(8, -22), -1.2, Vector2(26, -16), -0.9],
		[0.34, "catches_himself", Vector2(18, 4), -0.6, Vector2(27, -2), -0.5],
		[0.52, "guard", Vector2(14, 21), -0.12, Vector2(25, 9), -0.6],
	],
	"goes_down": [
		[0.0, "is_hit", Vector2(20, 14), 0.6, Vector2(24, 4), -0.6],
		[0.09, "folds", Vector2(18, 22), 0.9, Vector2(24, 12), 0.2],
		[0.2, "folds", WOUND, 2.6, Vector2(22, 14), 0.4],
		[0.42, "hunches", WOUND, 2.6, Vector2(12, 26), 1.4],
		[0.62, "sinks_1", WOUND, 2.6, Vector2(18, 24), 1.2],
		[0.82, "sinks_2", WOUND, 2.6, Vector2(20, 26), 1.4],
		[1.02, "sits", WOUND, 2.6, Vector2(-14, 27), 2.0],
		[1.62, "sits", WOUND, 2.6, Vector2(-16, 25), 2.0],
		[1.76, "tips_1", WOUND, 2.2, Vector2(-14, 20), 2.6],
		[1.9, "tips_2", WOUND, 1.6, Vector2(-10, 20), 2.6],
	],
	"lies": [
		[0.0, "lies_1", WOUND, 1.6, Vector2(27, -3), 1.2],
		[0.9, "lies_2", WOUND, 1.7, Vector2(28, -4), 1.2],
		[1.7, "lies_1", WOUND, 1.6, Vector2(27, -3), 1.2],
		[2.6, "lies_3", WOUND, 1.6, Vector2(26, -4), 1.2],
		[3.4, "lies_1", WOUND, 1.6, Vector2(27, -3), 1.2],
	],
	"yells": [
		[0.0, "lies_1", WOUND, 1.6, Vector2(27, -3), 1.2],
		[0.12, "lies_2", WOUND, 1.6, Vector2(24, -16), -0.4],
		[0.26, "tips_2", WOUND, 1.6, Vector2(18, -25), -1.0],
		[0.5, "writhes", WOUND, 1.7, Vector2(12, -29), -1.3],
		[0.8, "tips_2", WOUND, 1.6, Vector2(20, -24), -0.8],
		[1.1, "writhes", WOUND, 1.7, Vector2(14, -28), -1.2],
		[1.4, "tips_2", WOUND, 1.6, Vector2(24, -14), -0.2],
		[1.7, "lies_2", WOUND, 1.6, Vector2(27, -6), 0.8],
		[2.0, "lies_1", WOUND, 1.6, Vector2(27, -3), 1.2],
	],
	"gets_up": [
		[0.0, "lies_1", WOUND, 1.6, Vector2(27, -3), 1.2],
		[0.7, "tips_2", WOUND, 1.6, Vector2(-10, 20), 2.6],
		[0.9, "tips_1", WOUND, 2.2, Vector2(-14, 20), 2.6],
		[1.1, "sits", WOUND, 2.6, Vector2(-16, 25), 2.0],
		[2.6, "sits", WOUND, 2.6, Vector2(-14, 27), 2.0],
		[2.9, "sinks_2", WOUND, 2.6, Vector2(20, 26), 1.4],
		[3.2, "sinks_1", WOUND, 2.6, Vector2(18, 24), 1.2],
		[3.5, "hunches", WOUND, 2.6, Vector2(12, 26), 1.4],
		[3.9, "hunches", WOUND, 2.6, Vector2(12, 26), 1.4],
	],
	"stares": [
		[0.0, "guard", Vector2(20, 14), 0.25, Vector2(16, 24), 0.6],
		[0.5, "stands", Vector2(20, 15), 0.5, Vector2(7, 29), 1.4],
		[0.62, "stands", Vector2(20, 16), 0.42, Vector2(7, 29), 1.4],
		[0.74, "stands", Vector2(20, 15), 0.55, Vector2(7, 29), 1.4],
		[0.86, "stands", Vector2(20, 16), 0.45, Vector2(7, 29), 1.4],
		[1.1, "stands", Vector2(19, 17), 0.7, Vector2(6, 30), 1.5],
		[1.4, "stands", Vector2(8, 29), 1.4, Vector2(6, 30), 1.5],
	],
}
## These begin again at their end.
const GOES_ON := ["guards", "lies"]
## The knife goes in at this second of "stabs", and stays in there until then. So does the hand against somebody in "shoves".
const GOES_IN := 0.36
const COMES_OUT := 0.6
## Once more right away: "stabs" goes on from here, and "is_stabbed" waits there meanwhile.
const AGAIN_FROM := 0.1
const HELD_AT := 0.1
const PUSHES := 0.16
## From this second to that one somebody who was stabbed or shoved stumbles back.
const STUMBLES := {"is_stabbed": Vector2(0.4, 0.86), "is_shoved": Vector2(0.0, 0.4)}
## The knife slips out of the hand in "stares".
const LETS_GO := 1.1
## The last step of "goes_down" is followed by the picture of somebody who lies there.
const LIES := 2.02
## Where it went in, from the belt, on the body from the side.
const HOLE := Vector2(8, -9)
## What is hidden of the blade inside of somebody.
const DEEP := 9
const BLADES := {
	"kitchen_knife": {grip = Vector2(3, 2), rows = ["....ssssssssss..", "hhhhbbbbbbbbbbb.", "hhhh.eeeeeeeeeee", ".h.............."]},
	"shiv": {grip = Vector2(3, 2), rows = ["................", "whwhssssssss....", "whwheeeeee......", "................"]},
}
const INKS := {"h": Color("2c2622"), "w": Color("8d8672"), "s": Color("7f8892"), "b": Color("aab4bd"), "e": Color("d3dbe0")}
const RED := {"s": Color("5a1719"), "b": Color("7a1d20"), "e": Color("96292a")}
const DRIPS_FROM := 7
## Hands follow what they are told so fast, so that one motion runs into the next.
const FOLLOWS := 34.0
const SWING := 0.5

static var _pictures := {}

var _knife := Sprite2D.new()
var _pieces: Array
var _fresh := true


func _init(body: Sprite2D) -> void:
	super()
	_knife.centered = false
	_knife.material = _near[0].material
	holds.add_child(_knife)
	remove_child(_behind) # behind the whole body
	body.add_child(_behind)
	_behind.show_behind_parent = true
	for piece: Node in _near + _far + [_knife]:
		piece.add_to_group("alive") # only seen where the survivor can see
	put_away()


static func lasts(motion: String) -> float:
	return MOTIONS[motion][-1][0]


func put_away() -> void:
	visible = false
	_behind.visible = false
	_fresh = true


## One moment of a motion, on the body that belongs to it. `blade` is an id, or "".
func play(body: Sprite2D, look: KnifeLook, side: float, motion: String, time: float, blade: String, bloody: bool, delta: float) -> void:
	var steps: Array = MOTIONS[motion]
	if motion in GOES_ON:
		time = fposmod(time, lasts(motion))
	var i := 0
	while i < steps.size() - 1 and time >= steps[i + 1][0]:
		i += 1
	var one: Array = steps[i]
	var next: Array = steps[mini(i + 1, steps.size() - 1)]
	var part := clampf((time - one[0]) / maxf(0.001, next[0] - one[0]), 0.0, 1.0)
	var pose: Array = KnifeLook.POSES[one[1]]
	body.texture = look.sheet
	body.vframes = 1
	body.hframes = KnifeLook.NAMES.size()
	body.frame = KnifeLook.number(one[1])
	body.rotation = 0.0
	body.flip_h = side < 0.0
	body.position = Vector2(0, -Folk.FEET)
	var shoulder := KnifeLook.spot(pose, KnifeLook.SHOULDER + Vector2(EatingLook.SHOULDERS.get(look.build, Vector2i.ZERO)))
	tilts = pose[2] if absf(pose[2]) > KnifeLook.ROWS_LEAN else 0.0
	var hole := KnifeLook.spot(pose, KnifeLook.BELT + HOLE) - shoulder
	var hands := []
	for hand in [2, 4]:
		var from: Vector2 = hole if one[hand] == WOUND else one[hand]
		var to: Vector2 = hole if next[hand] == WOUND else next[hand]
		hands.append(from.lerp(to, part))
		hands.append(lerp_angle(one[hand + 1], next[hand + 1], part))
	var is_in := motion == "stabs" and time >= GOES_IN - 0.02 and time < COMES_OUT
	_reach_for(body, look.pieces, side, shoulder - Vector2(Wardrobe.FRAME) / 2.0, hands, delta)
	_show_knife(blade, bloody or is_in, DEEP if is_in else 0)


## On the way: the knife low at the side, or a hand pressed on the wound, while the other arm swings.
func walk(body: Sprite2D, look: ArmedLook, build: String, side: float, way: float, stride: float, holds_wound: bool, blade: String, bloody: bool, delta: float) -> void:
	body.texture = look.ahead
	tilts = 0.0
	var shoulder := FolkArms.shoulder(body.frame, build)
	var swing := sin(way / stride * TAU) * SWING
	var hands := [Vector2(9, 25) + Vector2(3.0 * swing, 0), 0.3, Vector2(0, 30).rotated(-swing) + Vector2(4, 0), PI / 2.0 - swing]
	if holds_wound:
		var fit: Array = ArmedLook.FITS[body.frame]
		hands[0] = ArmedLook.spot_in(body.frame, ArmedLook.BELT + Vector2i(HOLE)) - shoulder
		hands[1] = 2.6 + float(fit[1])
	_reach_for(body, look.pieces, side, shoulder, hands, delta)
	_show_knife(blade, bloody, 0)


func _reach_for(body: Sprite2D, worn: Array, side: float, shoulder: Vector2, hands: Array, delta: float) -> void:
	if _pieces != worn:
		_pieces = worn
		wear(worn)
	var part := 1.0 if _fresh else 1.0 - exp(-delta * FOLLOWS)
	_fresh = false
	near = near.lerp(hands[0], part)
	near_turn = lerp_angle(near_turn, hands[1], part)
	far = far.lerp(hands[2], part)
	far_turn = lerp_angle(far_turn, hands[3], part)
	visible = true
	_behind.visible = true
	position = body.position + shoulder * Vector2(side, 1.0)
	scale.x = side
	_behind.position = shoulder * Vector2(side, 1.0)
	_behind.scale.x = side
	set_layers(body.visibility_layer)
	update()


func _show_knife(blade: String, bloody: bool, deep: int) -> void:
	_knife.visible = blade != ""
	if blade == "":
		return
	_knife.texture = picture_of(blade, bloody)
	var size := _knife.texture.get_size()
	_knife.region_enabled = true
	_knife.region_rect = Rect2(0, 0, size.x - deep, size.y)
	_knife.offset = -BLADES[blade].grip
	_knife.position = near.round()
	_knife.rotation = snappedf(near_turn, STEP)


static func picture_of(blade: String, bloody: bool) -> Texture2D:
	var key := "%s %s" % [blade, bloody]
	if not _pictures.has(key):
		var rows: Array = BLADES[blade].rows
		var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var kind: String = rows[y][x]
				if kind != ".":
					image.set_pixel(x, y, RED[kind] if bloody and RED.has(kind) and x >= DRIPS_FROM + y % 2 else INKS[kind])
		_pictures[key] = ImageTexture.create_from_image(image)
	return _pictures[key]
