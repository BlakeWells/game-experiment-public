class_name DeskWork
extends DollArms
## Fine work on a chair at a desk: they sit down, solder, use a screwdriver, listen, lean back, and get up again. Moved by code
## like Surrender, so it fits all clothes and bodies and nothing flickers. For another motion add a line in MOTIONS.
##
## They stand in front of the chair and sit down onto it, so whoever works stands BACK further ahead than the chair does.

const BACK := 20.0
## A desk stands a little further back than they do, so all of it is so much higher in the picture.
const RAISED := 3.0
## Standing, half way down and seated: poses of Doll.
const SITS := [
	[0, 0, 0, 0, 0, 0, 0, 0, 0],
	[-BACK * 0.6, 34, -10, -44, 14, 0, -40, 20, 0],
	[-BACK, 0, 0, -84, 2, 0, -78, 16, 0],
]
const SITS_DOWN := 0.8
const GETS_UP := 0.5
## Hanging down, from the shoulder of somebody upright.
const HANGING := [Vector2(3, 31), Vector2(7, 30), 90.0]

## Seconds, how far the back and the head lean ahead in degrees, the palm of the near hand and how that points, the same of the
## far hand, and what the near hand holds from then on. Palms are counted from the floor below the hips, ahead and up, so they
## stay on the thing that they hold while the back moves. At the end it begins again.
const MOTIONS := {
	"solders": [
		[0.0, 17, 14, Vector2(31, 57), 40, Vector2(39, 50), 15, "iron"],
		[0.4, 18, 17, Vector2(32, 54), 45, Vector2(39, 50), 15, "iron"],
		[1.7, 18, 17, Vector2(32, 54), 48, Vector2(39, 50), 15, "iron"],
		[2.0, 17, 14, Vector2(31, 57), 40, Vector2(39, 50), 15, "iron"],
		[2.5, 19, 17, Vector2(35, 54), 45, Vector2(40, 50), 15, "iron"],
		[3.7, 19, 17, Vector2(35, 54), 42, Vector2(40, 50), 15, "iron"],
		[4.1, 19, 14, Vector2(30, 58), 30, Vector2(40, 50), 15, "iron"],
		[4.7, 27, 14, Vector2(30, 58), 30, Vector2(40, 51), 10, "iron"],
		[6.0, 27, 16, Vector2(30, 58), 30, Vector2(40, 51), 10, "iron"],
		[6.6, 19, 17, Vector2(33, 54), 45, Vector2(39, 50), 15, "iron"],
		[7.8, 19, 17, Vector2(33, 54), 48, Vector2(39, 50), 15, "iron"],
		[8.4, 16, 14, Vector2(25, 47), 15, Vector2(38, 50), 15, "iron"],
		[8.7, 16, 14, Vector2(25, 47), 15, Vector2(38, 50), 15, "driver"],
		[9.3, 22, 6, Vector2(36, 60), 0, Vector2(34, 70), 25, "driver"],
		[9.7, 22, 6, Vector2(37, 60), 25, Vector2(34, 70), 25, "driver"],
		[9.9, 22, 6, Vector2(37, 60), -15, Vector2(34, 70), 25, "driver"],
		[10.3, 22, 6, Vector2(37, 60), 25, Vector2(34, 70), 25, "driver"],
		[10.5, 22, 6, Vector2(37, 60), -15, Vector2(34, 70), 25, "driver"],
		[10.9, 22, 6, Vector2(37, 60), 25, Vector2(34, 70), 25, "driver"],
		[11.5, 16, 12, Vector2(25, 47), 15, Vector2(38, 50), 15, "driver"],
		[11.8, 16, 12, Vector2(25, 47), 15, Vector2(38, 50), 15, ""],
		[12.4, 14, 2, Vector2(31, 56), -10, Vector2(30, 47), 5, ""],
		[13.0, 14, 0, Vector2(31, 57), 20, Vector2(30, 47), 5, ""],
		[13.6, 14, -2, Vector2(31, 56), -5, Vector2(30, 47), 5, ""],
		[14.6, 14, 0, Vector2(31, 57), 12, Vector2(30, 47), 5, ""],
		[15.4, 0, -8, Vector2(10, 99), -120, Vector2(27, 47), 5, ""],
		[15.9, 0, -8, Vector2(7, 101), -130, Vector2(27, 47), 5, ""],
		[16.3, 0, -6, Vector2(11, 98), -115, Vector2(27, 47), 5, ""],
		[17.1, 14, 12, Vector2(25, 47), 15, Vector2(38, 50), 15, ""],
		[17.4, 14, 12, Vector2(25, 47), 15, Vector2(38, 50), 15, "iron"],
		[18.2, 17, 14, Vector2(31, 57), 40, Vector2(39, 50), 15, "iron"],
	],
	"fits": [
		[0.0, 14, 12, Vector2(26, 56), 10, Vector2(30, 50), 15, "module"],
		[0.9, 24, 10, Vector2(34, 59), 0, Vector2(32, 70), 25, "module"],
		[1.5, 26, 12, Vector2(37, 58), 0, Vector2(32, 70), 25, "module"],
		[2.3, 26, 12, Vector2(36, 59), -8, Vector2(32, 70), 25, "module"],
		[3.0, 26, 12, Vector2(37, 58), 4, Vector2(32, 70), 25, "module"],
		[4.0, 14, 12, Vector2(26, 56), 10, Vector2(30, 50), 15, "module"],
	],
	"calls": [
		[0.0, 10, 6, Vector2(16, 86), -70, Vector2(33, 56), 0, "microphone"],
		[1.4, 13, 8, Vector2(18, 85), -66, Vector2(33, 57), 14, "microphone"],
		[2.2, 10, 2, Vector2(20, 76), -40, Vector2(33, 56), -8, "microphone"],
		[3.4, 12, 0, Vector2(20, 76), -40, Vector2(33, 57), 10, "microphone"],
		[4.2, 10, 6, Vector2(16, 86), -70, Vector2(33, 56), 0, "microphone"],
	],
	"rests": [
		[0.0, 3, -2, Vector2(17, 44), 25, Vector2(27, 47), 5, ""],
		[1.6, 4, -1, Vector2(17, 44), 25, Vector2(27, 47), 5, ""],
		[3.2, 3, -2, Vector2(17, 44), 25, Vector2(27, 47), 5, ""],
	],
}
## The near hand is at the solder below this height, and smoke comes off it.
const TOUCHES := 54.5
## The tools point ahead: [picture, where the palm is in it].
const TOOLS := {
	"iron": [["........k......", ".kkkkkkkskkkk..", "kbbBbbbbsssssoy", ".kkkkkkkskkkk..", "........k......"], Vector2(4, 2)],
	"driver": [["kkkkk........", "krRrrkkkkkkk.", "krrrrsssssssk", "kkkkkkkkkkkk."], Vector2(2, 2)],
	"module": [[".kkkkkkk.", "kgGgggggk", "kgssgsygk", "kggggggsk", ".kykykyk."], Vector2(1, 3)],
	"microphone": [["kkkkkk", "kddddk", "kdDsDk", "kdddsk", "kkkkkk"], Vector2(1, 3)],
}
## The part of the set that they have taken out, on the desk in front of them, and where that and the iron lie.
const BOARD := ["...s..kk...s....", "..ksk.kck.yky.s.", "gGgggggggggggggg", "kkkkkkkkkkkkkkkk"]
const BOARD_AT := Vector2(35, 47)
const IRON_AT := Vector2(23, 47)
## The cord of the microphone goes in here.
const PLUGGED_IN := Vector2(36, 50)
const INKS := {"k": Color("15171b"), "b": Color("2f5f86"), "B": Color("4d86b0"), "s": Color("9aa4ac"), "o": Color("ff8a3c"), "y": Color("ffd27a"), "r": Color("8c2f2a"), "R": Color("b8493f"),
	"g": Color("2c6b45"), "G": Color("4a946a"), "c": Color("a5683a"), "d": Color("2b2f36"), "D": Color("4b525c")}

static var _pictures := {}

var _on_desk := Node2D.new()
var _tool := Sprite2D.new()
## 0 on their feet, 1 on the chair, and what they do there. It stays the last one while they get up.
var _seated := 0.0
var _motion := ""
var _wants := false
var _side := 1.0
var _time := 0.0
var _holds := ""
var _tip := Vector2.ZERO
var _touches := false


func _init(body: Sprite2D) -> void:
	super(body)
	if _pictures.is_empty():
		for called: String in TOOLS:
			_pictures[called] = FolkArms._picture_from(TOOLS[called][0], INKS)
		_pictures.board = FolkArms._picture_from(BOARD, INKS)
	_on_desk.draw.connect(_draw_desk)
	add_child(_on_desk)
	move_child(_on_desk, 1)
	_tool.centered = false
	holds.add_child(_tool)
	for thing: Node2D in [_on_desk, _tool]:
		thing.visibility_layer = PixelRenderer.ART
		thing.add_to_group("alive")


# --- what others say --------------------------------------------------------------------------------------------------------

## Sits down for one of MOTIONS, or gets up for "".
func go(motion: String) -> void:
	_wants = motion != ""
	if _wants and motion != _motion:
		if motion != "rests" or _motion == "": # afterwards they go on where they were
			_time = 0.0
		_motion = motion


func is_on() -> bool:
	return _wants or _seated > 0.0


func is_seated() -> bool:
	return _wants and _seated >= 1.0


## The side they face stays the same until they are up again.
func keeps_to(side: float) -> float:
	if _seated <= 0.0 and side != 0.0:
		_side = side
	return _side


## The chest, in the node that this is in.
func chest() -> Vector2:
	return position + _doll.chest * scale


func live(delta: float, seen := true) -> void:
	_seated = move_toward(_seated, float(_wants), delta / (SITS_DOWN if _wants else GETS_UP)) if seen else float(_wants)
	if _seated >= 1.0:
		_time += delta
	elif _seated <= 0.0:
		_motion = ""


## Draws them, see Surrender.show_on. False if there is nothing to draw.
func show_on(look: ArmedLook, about: Dictionary, key: String, side: float, ground: float, stains: Array[Vector3]) -> bool:
	if not is_on() or _motion == "":
		put_away()
		return false
	_dress(look)
	_doll.dress(about, key)
	var now := moment(_motion, _time)
	var down := smoothstep(0.0, 1.0, _seated)
	var pose := pose_at(down, now)
	_doll.bend(pose)
	_bleed(stains)
	var shoulder := _doll.shoulder
	tilts = _doll.trunk_turn
	near = (HANGING[0] as Vector2).lerp(_spot(now.near) - shoulder, down)
	far = (HANGING[1] as Vector2).lerp(_spot(now.far) - shoulder, down)
	near_turn = lerp_angle(deg_to_rad(HANGING[2]), now.near_turn, down)
	far_turn = lerp_angle(deg_to_rad(HANGING[2]), now.far_turn, down)
	_put(shoulder, side, ground)
	_holds = now.holds if down > 0.6 else ""
	_tool.visible = _holds != ""
	if _tool.visible:
		_tool.texture = _pictures[_holds]
		_tool.offset = -TOOLS[_holds][1]
		_tool.position = near.round()
		_tool.rotation = snappedf(near_turn, STEP)
		_tip = near.round() + shoulder + Vector2(_tool.texture.get_width() - TOOLS[_holds][1].x - 1.0, 0).rotated(_tool.rotation)
	_touches = _holds == "iron" and now.near.y < TOUCHES and now.near.y > 50.0
	_on_desk.queue_redraw()
	return true


## From the floor below the hips to where Doll counts from.
static func _spot(palm: Vector2) -> Vector2:
	return Vector2(palm.x - BACK, -palm.y - RAISED)


## The body, `down` from 0 to 1.
static func pose_at(down: float, now: Dictionary) -> Array:
	var i := 0 if down < 0.5 else 1
	var bent := []
	for k in SITS[0].size():
		bent.append(lerpf(SITS[i][k], SITS[i + 1][k], down * 2.0 - i))
	var there := clampf(down * 2.0 - 1.0, 0.0, 1.0)
	bent[Doll.TRUNK] += now.trunk * there
	bent[Doll.HEAD] += (now.trunk + now.head) * there # a head is turned as a whole, and not on top of the back
	return bent


## {trunk, head, near, near_turn, far, far_turn, holds} at a second of a motion.
static func moment(motion: String, time: float) -> Dictionary:
	var steps: Array = MOTIONS[motion]
	time = fposmod(time, steps[-1][0])
	var i := 0
	while i < steps.size() - 2 and time >= steps[i + 1][0]:
		i += 1
	var one: Array = steps[i]
	var next: Array = steps[i + 1]
	var part := smoothstep(0.0, 1.0, inverse_lerp(one[0], next[0], time))
	return {trunk = lerpf(one[1], next[1], part), head = lerpf(one[2], next[2], part), near = one[3].lerp(next[3], part), near_turn = deg_to_rad(lerpf(one[4], next[4], part)),
		far = one[5].lerp(next[5], part), far_turn = deg_to_rad(lerpf(one[6], next[6], part)), holds = one[7]}


# --- what lies there --------------------------------------------------------------------------------------------------------

func _draw_desk() -> void:
	if _seated < 0.5:
		return
	if _motion == "calls": # a cord that hangs through
		var to := _spot(PLUGGED_IN)
		var from := near.round() + _doll.shoulder + Vector2(1, 3)
		var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
		for i in steps:
			var part := i / float(steps)
			_on_desk.draw_rect(Rect2((from.lerp(to, part) + Vector2(0, sin(part * PI) * 7.0)).round(), Vector2.ONE), INKS.k)
		return
	if _motion == "fits":
		return
	_on_desk.draw_texture(_pictures.board, _spot(BOARD_AT))
	if _holds != "iron":
		_on_desk.draw_texture(_pictures.iron, _spot(IRON_AT))
	if _touches: # thin smoke
		for i in 9:
			var up := fposmod(_time * 9.0 + i * 2.6, 23.0)
			_on_desk.draw_rect(Rect2((_tip + Vector2(sin(up * 0.32 + _time * 1.4) * (1.0 + up * 0.12), -up)).round(), Vector2.ONE), Color(0.78, 0.8, 0.82, 0.55 * (1.0 - up / 23.0)))
