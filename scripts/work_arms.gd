class_name WorkArms
extends KnifeArms
## Hard work with the hands, bent by code like a fight with a knife: prying with a crowbar, hammering, pulling on a strap,
## digging low. The body is one and the same picture that leans a pixel or two at a time over feet that stay where they are, so
## nothing on it flickers, and it fits all clothes and builds. For another motion add a line in WORKS; nothing is drawn.

## How they stand: the picture that the legs come from, where the belt sits on them, how far the back leans at one end and at
## the other (see KnifeLook.POSES), and whether the knees are in front of the belly.
const STANCES := {
	"upright": [0, Vector2(52, 64), 0.0, 0.16, false],
	"ahead": [132, Vector2(57, 67), -0.08, 0.36, false],
	"back": [133, Vector2(51, 70), -0.3, 0.1, false],
	"bent": [73, Vector2(43, 70), 0.24, 0.36, false],
	"squats": [78, Vector2(42, 96), 0.16, 0.36, true],
}
## Between two pictures the back leans by so much, which moves the head by two pixels.
const LEAN := 0.04
## Seconds, how they stand, how far the back leans, where the palms are and how the hands point, near and far. Palms are
## counted in the picture of the body, so a hand on something stays on it while the back moves. With `bar` there are the tip of
## the crowbar and how it points instead, and both hands are on it. With `stuck` it stays where it is, tip and how it points. `hits`: when it is heard. At the end it begins again.
const WORKS := {
	"pries": {hits = 1.95, tool = "crowbar", bar = [
		[0.0, "ahead", 0.08, Vector2(106, 56), 0.5],
		[0.45, "ahead", 0.12, Vector2(108, 57), 0.46],
		[1.05, "ahead", 0.22, Vector2(108, 57), 0.2],
		[1.25, "ahead", 0.2, Vector2(108, 57), 0.26],
		[1.75, "ahead", 0.28, Vector2(108, 57), 0.02],
		[1.95, "ahead", 0.36, Vector2(108, 56), -0.42],
		[2.35, "ahead", 0.34, Vector2(108, 56), -0.36],
		[2.8, "ahead", 0.12, Vector2(102, 54), 0.06],
		[3.2, "ahead", 0.04, Vector2(102, 53), 0.4],
		[3.5, "ahead", 0.08, Vector2(106, 56), 0.5],
	]},
	"strikes": {hits = 0.42, tool = "crowbar", hands = [
		[0.0, "ahead", 0.0, Vector2(60, 13), -1.9, Vector2(86, 58), 0.1],
		[0.24, "ahead", -0.04, Vector2(54, 12), -2.3, Vector2(86, 58), 0.1],
		[0.42, "ahead", 0.24, Vector2(90, 48), 0.15, Vector2(86, 58), 0.1],
		[0.54, "ahead", 0.24, Vector2(90, 48), 0.1, Vector2(86, 58), 0.1],
		[0.68, "ahead", 0.16, Vector2(86, 36), -0.5, Vector2(86, 58), 0.1],
		[1.2, "ahead", 0.0, Vector2(60, 13), -1.9, Vector2(86, 58), 0.1],
	]},
	"hauls": {hits = 2.1, tool = "strap", hands = [
		[0.0, "ahead", 0.24, Vector2(84, 57), 0.12, Vector2(94, 58), 0.12],
		[0.5, "ahead", 0.04, Vector2(82, 57), 0.12, Vector2(91, 58), 0.12],
		[0.8, "back", 0.06, Vector2(80, 57), 0.12, Vector2(87, 58), 0.12],
		[1.3, "back", -0.12, Vector2(77, 56), 0.14, Vector2(83, 57), 0.14],
		[1.6, "back", -0.1, Vector2(78, 56), 0.14, Vector2(84, 57), 0.14],
		[1.9, "back", -0.18, Vector2(76, 56), 0.16, Vector2(82, 57), 0.16],
		[2.2, "back", -0.3, Vector2(70, 55), 0.18, Vector2(76, 56), 0.18],
		[2.7, "back", -0.26, Vector2(71, 55), 0.18, Vector2(77, 56), 0.18],
		[3.1, "back", 0.02, Vector2(72, 57), 0.14, Vector2(85, 58), 0.14],
		[3.35, "ahead", 0.08, Vector2(75, 57), 0.12, Vector2(90, 58), 0.12],
		[4.0, "ahead", 0.24, Vector2(84, 57), 0.12, Vector2(94, 58), 0.12],
	]},
	"digs": {hits = 0.9, tool = "", hands = [
		[0.0, "squats", 0.32, Vector2(74, 95), 0.5, Vector2(68, 89), 0.6],
		[0.35, "squats", 0.36, Vector2(78, 97), 0.4, Vector2(74, 93), 0.5],
		[0.9, "squats", 0.24, Vector2(67, 95), 0.5, Vector2(68, 91), 0.5],
		[1.2, "squats", 0.2, Vector2(64, 94), 0.6, Vector2(66, 90), 0.5],
		[1.7, "squats", 0.28, Vector2(68, 95), 0.5, Vector2(78, 93), 0.3],
		[2.2, "squats", 0.24, Vector2(74, 94), 0.4, Vector2(70, 92), 0.4],
		[3.0, "squats", 0.32, Vector2(74, 95), 0.5, Vector2(68, 89), 0.6],
	]},
	"bags": {hits = 2.1, tool = "", hands = [
		[0.0, "squats", 0.24, Vector2(70, 92), 0.5, Vector2(66, 90), 0.5],
		[0.7, "squats", 0.34, Vector2(77, 94), 0.5, Vector2(75, 92), 0.5],
		[1.2, "squats", 0.36, Vector2(77, 96), 0.7, Vector2(76, 94), 0.6],
		[2.1, "squats", 0.2, Vector2(66, 90), 0.3, Vector2(66, 88), 0.3],
		[2.6, "squats", 0.2, Vector2(67, 91), 0.5, Vector2(65, 89), 0.4],
		[3.3, "squats", 0.3, Vector2(74, 95), 0.8, Vector2(69, 93), 0.4],
		[3.9, "squats", 0.3, Vector2(69, 96), 0.8, Vector2(74, 92), 0.4],
		[4.5, "squats", 0.3, Vector2(74, 95), 0.8, Vector2(70, 93), 0.4],
		[5.2, "squats", 0.24, Vector2(70, 92), 0.5, Vector2(66, 90), 0.5],
	]},
	"breathes": {hits = 0.0, tool = "", hands = [
		[0.0, "bent", 0.36, Vector2(64, 73), 1.2, Vector2(69, 73), 1.1],
		[1.2, "bent", 0.28, Vector2(64, 73), 1.2, Vector2(69, 73), 1.1],
		[2.5, "bent", 0.36, Vector2(64, 73), 1.2, Vector2(69, 73), 1.1],
		[3.7, "bent", 0.28, Vector2(64, 73), 1.2, Vector2(69, 73), 1.1],
		[5.0, "bent", 0.36, Vector2(64, 73), 1.2, Vector2(69, 73), 1.1],
	]},
	"wipes": {hits = 0.0, tool = "crowbar", stuck = [Vector2(108, 56), 0.46], hands = [
		[0.0, "ahead", 0.08, Vector2(82, 43), 0.46, Vector2(92, 48), 0.46],
		[0.8, "ahead", 0.0, Vector2(74, 22), -1.6, Vector2(91, 48), 0.46],
		[1.2, "ahead", -0.04, Vector2(69, 15), -2.1, Vector2(90, 48), 0.46],
		[1.6, "ahead", -0.04, Vector2(73, 17), -1.8, Vector2(90, 48), 0.46],
		[2.0, "ahead", -0.04, Vector2(69, 14), -2.1, Vector2(90, 48), 0.46],
		[2.8, "ahead", 0.0, Vector2(62, 68), 1.4, Vector2(90, 48), 0.46],
		[4.2, "ahead", 0.04, Vector2(62, 69), 1.4, Vector2(90, 48), 0.46],
		[5.0, "ahead", 0.08, Vector2(82, 43), 0.46, Vector2(92, 48), 0.46],
	]},
	# Robbing somebody on their knees, alone: the pistol stays on them, and the other hand goes through their pockets.
	"robs_alone": {hits = 0.0, tool = "gun", takes = [[0.9, 1.75], [3.1, 3.9]], hands = [
		[0.0, "ahead", 0.16, Vector2(80, 40), 0.42, Vector2(86, 66), 0.6],
		[0.35, "ahead", 0.28, Vector2(82, 42), 0.5, Vector2(90, 72), 0.7],
		[0.65, "ahead", 0.32, Vector2(82, 42), 0.5, Vector2(91, 71), 0.9],
		[0.9, "ahead", 0.28, Vector2(82, 42), 0.46, Vector2(91, 71), 0.5],
		[1.3, "ahead", 0.12, Vector2(79, 38), 0.4, Vector2(76, 56), -0.3],
		[1.75, "ahead", 0.04, Vector2(77, 36), 0.36, Vector2(62, 58), 1.9],
		[2.2, "ahead", 0.12, Vector2(79, 38), 0.42, Vector2(78, 62), 0.6],
		[2.7, "ahead", 0.32, Vector2(82, 42), 0.5, Vector2(94, 69), 0.6],
		[3.1, "ahead", 0.28, Vector2(82, 42), 0.46, Vector2(93, 69), 0.3],
		[3.5, "ahead", 0.12, Vector2(79, 38), 0.4, Vector2(76, 54), -0.3],
		[3.9, "ahead", 0.04, Vector2(77, 36), 0.36, Vector2(61, 58), 1.9],
		[4.6, "ahead", 0.16, Vector2(80, 40), 0.42, Vector2(86, 66), 0.6],
	]},
	# With somebody else who holds the gun: both hands, and a bag to put it in.
	"robs_both": {hits = 0.0, tool = "sack", takes = [[0.6, 1.15], [1.9, 2.4], [3.0, 3.5]], hands = [
		[0.0, "ahead", 0.24, Vector2(86, 66), 0.6, Vector2(76, 60), 0.9],
		[0.3, "ahead", 0.36, Vector2(90, 70), 0.8, Vector2(78, 64), 0.9],
		[0.6, "ahead", 0.32, Vector2(89, 69), 0.5, Vector2(77, 62), 0.9],
		[0.9, "ahead", 0.2, Vector2(80, 56), 0.4, Vector2(74, 60), 0.9],
		[1.15, "ahead", 0.24, Vector2(77, 66), 1.3, Vector2(76, 60), 0.9],
		[1.55, "ahead", 0.36, Vector2(94, 65), 0.4, Vector2(78, 64), 0.9],
		[1.9, "ahead", 0.32, Vector2(94, 65), 0.2, Vector2(77, 62), 0.9],
		[2.15, "ahead", 0.2, Vector2(80, 55), 0.4, Vector2(74, 60), 0.9],
		[2.4, "ahead", 0.24, Vector2(77, 66), 1.3, Vector2(76, 60), 0.9],
		[2.75, "ahead", 0.36, Vector2(89, 70), 0.9, Vector2(78, 64), 0.9],
		[3.0, "ahead", 0.32, Vector2(89, 70), 0.6, Vector2(77, 62), 0.9],
		[3.25, "ahead", 0.2, Vector2(80, 56), 0.4, Vector2(74, 60), 0.9],
		[3.5, "ahead", 0.24, Vector2(77, 66), 1.3, Vector2(76, 60), 0.9],
		[3.8, "ahead", 0.24, Vector2(86, 66), 0.6, Vector2(76, 60), 0.9],
	]},
	# Meanwhile: one arm out with the pistol, and the other hand tells them to hurry. And a look down the hall, with the pistol low.
	"covers": {hits = 0.0, tool = "gun", hands = [
		[0.0, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(60, 64), 1.5],
		[0.8, "upright", 0.08, Vector2(87, 43), 0.34, Vector2(60, 64), 1.5],
		[1.4, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(72, 48), 0.0],
		[1.6, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(68, 42), -0.7],
		[1.8, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(73, 48), 0.1],
		[2.0, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(68, 42), -0.7],
		[2.5, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(60, 64), 1.5],
		[4.2, "upright", 0.04, Vector2(86, 42), 0.3, Vector2(60, 64), 1.5],
	]},
	"looks_out": {hits = 0.0, tool = "gun", hands = [
		[0.0, "upright", 0.0, Vector2(70, 60), 0.9, Vector2(74, 60), 0.9],
		[0.9, "upright", 0.04, Vector2(71, 59), 0.8, Vector2(75, 59), 0.8],
		[1.8, "upright", 0.0, Vector2(70, 60), 0.9, Vector2(74, 60), 0.9],
	]},
	# A bandage around somebody who sits there, or around the own arm.
	"winds": {hits = 0.0, tool = "roll", hands = [
		[0.0, "squats", 0.24, Vector2(84, 80), 0.2, Vector2(78, 92), 0.4],
		[0.3, "squats", 0.28, Vector2(87, 82), 0.7, Vector2(79, 92), 0.4],
		[0.6, "squats", 0.32, Vector2(81, 90), 1.6, Vector2(80, 92), 0.4],
		[0.9, "squats", 0.28, Vector2(75, 92), 2.4, Vector2(80, 91), 0.4],
		[1.2, "squats", 0.24, Vector2(76, 86), -0.6, Vector2(79, 91), 0.4],
		[1.5, "squats", 0.24, Vector2(84, 80), 0.2, Vector2(78, 92), 0.4],
	]},
	"knocks": {hits = 0.0, tool = "", hands = [
		[0.0, "upright", 0.08, Vector2(85, 26), -0.9, Vector2(62, 66), 1.6],
		[0.08, "upright", 0.08, Vector2(84, 26), -0.9, Vector2(62, 66), 1.6],
		[0.22, "upright", 0.04, Vector2(74, 22), -1.2, Vector2(61, 66), 1.6],
		[0.4, "upright", 0.08, Vector2(85, 26), -0.9, Vector2(62, 66), 1.6],
	]},
	"mops": {hits = 0.4, tool = "mop", bar = [
		[0.0, "ahead", 0.04, Vector2(90, 136), 1.28],
		[0.65, "ahead", 0.2, Vector2(110, 136), 1.04],
		[0.85, "ahead", 0.2, Vector2(110, 136), 1.04],
		[1.5, "ahead", 0.04, Vector2(90, 136), 1.28],
		[1.7, "ahead", 0.04, Vector2(90, 136), 1.28],
	]},
}
## From the tip of the tool to the hands on it.
const GRIPS := {"crowbar": [29.0, 18.0], "mop": [72.0, 88.0]}
const CROWBAR := ["...............................sk.", "k............................kssk.", "ssssssssssssssssssssssssssssssbk..", "kbbbbbbbbbbbbbbbbbbbbbbbbbbbbbk...", ".kkkkkkkkkkkkkkkkkkkkkkkkkkkkk...."]
const IRON := {"s": Color("8a929a"), "b": Color("4a5058"), "k": Color("15171b")}
const HELD_BY := {"crowbar": Vector2(4, 3), "mop": Vector2(22, 7)}
## Its stick, and the wet strings at the end of it.
const MOP := {"stick": Color("8a6f4a"), "shade": Color("5c4830"), "edge": Color("15171b"), "strings": [Color("9a968c"), Color("7d7a72"), Color("8f7f78"), Color("6a6862")]}
## Where the strap is tied, in the picture of the body, how wide it is, and its colours.
const TIED := Vector2(112, 64)
## What comes out of the pockets, by turns, and the roll of a bandage and the bag, from the hand that has them.
const LOOT := [
	[".kkkkk.", "kttttsk", "krrrrdk", "krwwrdk", "krrrrdk", "kttttsk", ".kkkkk."],
	["..kk..", "..bb..", ".kiik.", "kiiwik", "kwwwwk", "kiiiik", "kiiiik", "kiiiik", ".kkkk."],
	["kkkkkkk", "kggggnk", "kgwwgnk", "kggggnk", "kkkkkkk"],
]
const ROLL := [".kkk.", "kwwsk", "kwksk", "kwwsk", ".kkk."]
const SACK := ["kkkkkkkkkkkk", "kooooooooook", ".kuuoooooouk", ".kuooooouook", ".kuooooooouk", "kuuooouooouk", "kuoooooooouk", "kuoouoooooook", "kuuooooouoook", ".kuuuooouuuk.", "..kkkkkkkkk.."]
const THINGS := {"k": Color("15171b"), "t": Color("aeb4b8"), "s": Color("858c92"), "r": Color("9c3b2e"), "d": Color("6e271f"), "w": Color("dcd8c8"), "b": Color("4a78a8"), "i": Color("88a8bc"), "g": Color("6e7a4a"), "n": Color("4e5834"), "o": Color("4c4438"), "u": Color("38322a")}
const STRAP := [Color("a08a5c"), Color("5e4f34")]
const HANGS_DOWN := 11.0
## On the way: how far a hand gets ahead, and where it is when it passes the hip. The same while they run.
const SWINGS := [Vector2(14, 38), Vector2(14, 19)]

static var _bodies := {}
static var _iron: Texture2D
static var _mop: Texture2D
static var _stands := {}
static var _cells := []
static var _small := {}

var _strap := Node2D.new()
## Something small in the hand that is not at the gun, and the bag.
var _thing := Sprite2D.new()
var _bag := Sprite2D.new()
var _tube: Sprite2D
## Whether the pistol has something on its barrel.
var silenced := false
var _strap_to := Vector2.ZERO
var _inks := STRAP


func _init(body: Sprite2D) -> void:
	super(body)
	if _iron == null:
		_iron = FolkArms._picture_from(CROWBAR, IRON)
		_mop = _make_mop()
	for one: Sprite2D in [_bag, _thing]:
		one.centered = false
		one.material = _near[0].material
		one.add_to_group("alive")
		holds.add_child(one)
	_strap.draw.connect(_draw_strap)
	holds.add_child(_strap)
	_strap.add_to_group("alive")
	_tube = Guns.silencer_on(Guns.ALL.p12, _near[0].material)
	holds.add_child(_tube)
	_tube.add_to_group("alive")
	put_away()


## Lying, with the strings on the right. They hang apart, some longer than others.
static func _make_mop() -> Texture2D:
	var image := Image.create_empty(98, 15, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 5, 86, 4), MOP.edge)
	image.fill_rect(Rect2i(1, 6, 84, 1), MOP.stick)
	image.fill_rect(Rect2i(1, 7, 84, 1), MOP.shade)
	image.fill_rect(Rect2i(82, 3, 4, 8), MOP.edge)
	for y in 13:
		var from := 84 + absi(y - 6) / 3
		var to := 93 + (y * 5) % 4
		image.fill_rect(Rect2i(from - 1, y, to - from + 2, 3), MOP.edge)
	for y in 13:
		var from := 84 + absi(y - 6) / 3
		image.fill_rect(Rect2i(from, y + 1, 9 + (y * 5) % 4 - absi(y - 6) / 3, 1), MOP.strings[(y * 3) % 4])
	return ImageTexture.create_from_image(image)


## Seconds until a motion begins again.
static func lasts_for(motion: String) -> float:
	return _steps(motion)[-1][0]


## The second of a motion in which it is heard. 0 for everything else.
static func hits(motion: String) -> float:
	return WORKS[motion].hits if WORKS.has(motion) else 0.0


static func _steps(motion: String) -> Array:
	return WORKS[motion].get("bar", WORKS[motion].get("hands"))


## The bodies for all stances, made when somebody dressed like that first works.
static func look_of(about: Dictionary, key: String) -> KnifeLook:
	if not _bodies.has(key):
		_list_cells()
		_bodies[key] = KnifeLook.make(about, _cells.map(func(cell: Array) -> Array: return cell[0]), _cells.map(func(cell: Array) -> bool: return cell[1]))
	return _bodies[key]


static func _list_cells() -> void:
	if _cells:
		return
	for called: String in STANCES:
		var one: Array = STANCES[called]
		_stands[called] = _cells.size()
		for i in roundi((one[3] - one[2]) / LEAN) + 1:
			_cells.append([[one[0], one[1], one[2] + i * LEAN, Vector2i(1, 0), 0.0], one[4]])


## One moment of a motion: {cell, pose, shoulder, hands, tool_at, tool_turn}, all in the picture of the body.
static func moment(motion: String, time: float, build := "") -> Dictionary:
	_list_cells()
	var steps := _steps(motion)
	time = fposmod(time, steps[-1][0])
	var i := 0
	while i < steps.size() - 2 and time >= steps[i + 1][0]:
		i += 1
	var one: Array = steps[i]
	var next: Array = steps[i + 1]
	var part := smoothstep(0.0, 1.0, (time - one[0]) / (next[0] - one[0]))
	var stance: Array = STANCES[one[1]]
	var leans := clampf(lerpf(one[2], next[2], part), stance[2], stance[3])
	var cell: int = _stands[one[1]] + roundi((leans - stance[2]) / LEAN)
	var pose: Array = _cells[cell][0]
	var now := {cell = cell, shoulder = KnifeLook.spot(pose, KnifeLook.SHOULDER + Vector2(EatingLook.SHOULDERS.get(build, Vector2i.ZERO))).round()}
	if WORKS[motion].has("bar"):
		var turn := lerp_angle(one[4], next[4], part)
		var tip: Vector2 = one[3].lerp(next[3], part)
		var way := Vector2.from_angle(turn)
		var grips: Array = GRIPS[WORKS[motion].tool]
		now.hands = [tip - way * grips[0], turn, tip - way * grips[1], turn]
	else:
		now.hands = [one[3].lerp(next[3], part), lerp_angle(one[4], next[4], part), one[5].lerp(next[5], part), lerp_angle(one[6], next[6], part)]
	return now


func put_away() -> void:
	super()
	_strap.visible = false
	_thing.visible = false
	_bag.visible = false


## `further`: so much longer is the strap.
func work(body: Sprite2D, look: KnifeLook, side: float, motion: String, time: float, further := 0.0) -> void:
	var now := moment(motion, time, look.build)
	body.texture = look.sheet
	body.vframes = 1
	body.hframes = _cells.size()
	body.frame = now.cell
	body.rotation = 0.0
	body.flip_h = side < 0.0
	body.position = Vector2(0, -Folk.FEET)
	var shoulder: Vector2 = now.shoulder
	_reach_for(body, look.pieces, side, shoulder - Vector2(Wardrobe.FRAME) / 2.0, [now.hands[0] - shoulder, now.hands[1], now.hands[2] - shoulder, now.hands[3]], INF)
	var tool: String = WORKS[motion].tool
	_knife.visible = GRIPS.has(tool)
	if _knife.visible:
		_knife.region_enabled = false
		_knife.texture = _mop if tool == "mop" else _iron
		_knife.offset = -HELD_BY[tool]
		_knife.position = near.round()
		_knife.rotation = snappedf(near_turn, STEP)
		if WORKS[motion].has("stuck"):
			var stuck: Array = WORKS[motion].stuck
			_knife.position = (stuck[0] - Vector2.from_angle(stuck[1]) * GRIPS.crowbar[0] - shoulder).round()
			_knife.rotation = snappedf(stuck[1], STEP)
	if tool == "gun":
		_hold_gun()
	_tube.visible = silenced and tool == "gun"
	_tube.position = _knife.position
	_tube.rotation = _knife.rotation
	_show_things(motion, tool, time)
	_strap.visible = tool == "strap"
	if _strap.visible:
		_inks = STRAP
		_strap_to = TIED + Vector2(further, 0) - shoulder
		_strap.queue_redraw()


## The pistol in the near hand alone.
func _hold_gun() -> void:
	var kind: Dictionary = Guns.ALL.p12
	_knife.visible = true
	_knife.texture = kind.picture
	var wide: float = kind.picture.get_width() / float(kind.pictures)
	_knife.region_enabled = true
	_knife.region_rect = Rect2(wide * kind.shut, 0, wide, kind.picture.get_height())
	_knife.offset = -kind.grip
	_knife.position = near.round()
	_knife.rotation = snappedf(near_turn, STEP)


## What they have just found, on its way out of the pocket, and what they put it in.
func _show_things(motion: String, tool: String, time: float) -> void:
	_bag.visible = tool == "sack"
	_thing.visible = tool == "roll"
	if _bag.visible:
		_bag.texture = _picture_of(SACK)
		_bag.offset = Vector2(-6, -1)
		_bag.position = far.round()
	if _thing.visible:
		_thing.texture = _picture_of(ROLL)
		_thing.position = near.round() + Vector2(-2, -2)
	var goes_on := fposmod(time, lasts_for(motion))
	var all: Array = WORKS[motion].get("takes", [])
	for i in all.size():
		if goes_on >= all[i][0] and goes_on < all[i][1]:
			_thing.visible = true
			_thing.texture = _picture_of(LOOT[(i + int(time / lasts_for(motion))) % LOOT.size()])
			_thing.position = (far if tool == "gun" else near).round() + Vector2(-2, -4)


func _has_nothing_small() -> void:
	for one: Sprite2D in [_bag, _thing, _tube]:
		one.visible = false


static func _picture_of(rows: Array) -> Texture2D:
	if not _small.has(rows):
		var wide: int = rows.map(func(row: String) -> int: return row.length()).max()
		_small[rows] = FolkArms._picture_from(rows.map(func(row: String) -> String: return row.rpad(wide, ".")), THINGS)
	return _small[rows]


## On the way with empty hands. `strides` is how many of them they have walked.
func swing(body: Sprite2D, look: ArmedLook, build: String, side: float, strides: float, runs: bool, delta: float) -> void:
	body.texture = look.ahead
	var by := cos(strides * TAU) * (1.0 if runs else -1.0) # as in the drawn steps
	var how: Vector2 = SWINGS[int(runs)]
	var hands := []
	for ahead: float in [by, -by]:
		hands.append(Vector2(ahead * how.x + (10.0 if runs else 2.0), how.y - absf(ahead) * 3.0 - (maxf(0.0, ahead) * 13.0 if runs else 0.0)))
		hands.append(-0.5 * ahead - 0.2 if runs else PI / 2.0 - ahead * 0.5)
	_reach_for(body, look.pieces, side, FolkArms.shoulder(body.frame, build), hands, delta)
	_knife.visible = false
	_strap.visible = false
	_has_nothing_small()


## On the way with a bag behind them, both hands at the end of it. `to` is where that comes out of it, from the middle of the body.
func tow(body: Sprite2D, look: ArmedLook, build: String, side: float, strides: float, kind: String, to: Vector2, delta: float) -> void:
	body.texture = look.ahead
	var pulls := sin(strides * TAU * 2.0)
	var shoulder := FolkArms.shoulder(body.frame, build)
	_reach_for(body, look.pieces, side, shoulder, [Vector2(-17.0 + pulls, 23), 2.5, Vector2(-11.0 + pulls, 25), 2.4], delta)
	_knife.visible = false
	_has_nothing_small()
	_strap.visible = true
	_inks = BodyBag.KINDS[kind].inks
	_strap_to = to * Vector2(side, 1.0) - shoulder
	_strap.queue_redraw()


## From what it is tied to, through both hands. Behind them the end hangs down.
func _draw_strap() -> void:
	var from := near.round()
	var length := int(_strap_to.x - from.x)
	if _inks != STRAP: # the end of a bag
		_draw_end(from)
		return
	for x in length:
		var y := roundf(lerpf(from.y, _strap_to.y, x / float(length)))
		_strap.draw_rect(Rect2(from.x + x, y - 1.0, 1, 2), _inks[0])
		_strap.draw_rect(Rect2(from.x + x, y + 1.0, 1, 1), _inks[1])
	for y in int(HANGS_DOWN):
		_strap.draw_rect(Rect2(from.x - 2.0 - y / 5, from.y + y, 2, 1), STRAP[int(y % 4 == 3)])


## Pulled tight and twisted in the hands, wider and lower where the rest of it begins.
func _draw_end(from: Vector2) -> void:
	var gap := _strap_to - from
	var many := int(maxf(absf(gap.x), absf(gap.y)))
	for edge in 2: # the edge first, so that it stays outside
		for i in many + 1:
			var part := i / float(maxi(1, many))
			var at := (from + Vector2(gap.x * part * part, gap.y * part)).round() # it hangs down before it goes back
			var wide := 3.0 + roundf(5.0 * part * part) + (1.0 if (i / 5) % 2 else 0.0)
			if edge == 0:
				_strap.draw_rect(Rect2(at - Vector2(floorf(wide / 2.0) + 1.0, 1.0), Vector2(wide + 2.0, 3)), _inks[0])
			else:
				_strap.draw_rect(Rect2(at - Vector2(floorf(wide / 2.0), 0.0), Vector2(wide, 1)), _inks[2])
				_strap.draw_rect(Rect2(at - Vector2(floorf(wide / 2.0) - (i / 3) % 3, 0.0), Vector2(1, 1)), _inks[4 if i % 7 < 3 else 3])
