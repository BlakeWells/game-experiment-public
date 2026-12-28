class_name FolkArms
extends Arms
## The arms of somebody else who holds a gun of Guns.ALL, bent by code like those of the survivor (see GunHands), but simpler:
## carried low, up and level, and loaded. Folk decides when, and wears the body without arms meanwhile, see look_of.

enum Pose {CARRIES, RUNS, LOW, AIMS, LOADS}

## How fast the gun gets from one pose to the next.
const FOLLOWS := 13.0
## A shot throws it back this far, and that is gone again so fast.
const KICKED := 0.035
const SETTLES := 11.0

## How they carry it (the designer's picks of 27 Dec): the shotgun level at the waist, the MP5 with its barrel down across the
## body, like the soldiers in their pictures, which is its `ready`. Grip and barrel.
const CARRIED := {"shotgun": {ready = [Vector2(4, 23), 0.0]}, "p12": {ready = [Vector2(20, 17), 0.6]}}
const HAND_INK := Color("0b0c10")
## The hand at the trigger, and the fingertips of the other one around the pump.
const TRIGGER := [".kkkkk..", "khhhhmk.", "khhmmmmk", "kmkkkkkk", "khhmmdk.", "kmkkkkk.", "khmmdk..", ".kkkk..."]
const TIPS := ["kkkkkkkkk", "khkhkhkhk", "kmkmkmkmk", "kmkmkmkmk", "kdkdkdkdk", ".kkkkkkk."]
static var _looks := {}

var _kind: Dictionary
var _gun := Sprite2D.new()
var _more := Sprite2D.new()
var _at := Vector2.ZERO
var _points := 0.0
var _other := Guns.POCKET
var _worn: ArmedLook
var lamp: GunLamp
## Only with a gun that takes one.
var silencer: Sprite2D
var _tips := Sprite2D.new()


func _init(gun: String) -> void:
	super()
	_kind = Guns.ALL[gun]
	for one: Sprite2D in [_gun, _more]:
		one.texture = _kind.picture
		one.hframes = _kind.pictures
		one.centered = false
		one.material = _near[0].material
		holds.add_child(one)
	_gun.offset = -_kind.grip
	_more.offset = -_kind.joint
	_more.frame = _kind.alone
	holds.move_child(_more, 0)
	for piece: Node in _near + _far + [_gun, _more]:
		piece.add_to_group("alive") # only seen where the survivor can see
	visible = false
	if _kind.has("lamp"):
		lamp = GunLamp.new(_kind, holds, _gun.material)
		lamp._case.add_to_group("alive")
	if _kind.has("silenced"):
		silencer = Guns.silencer_on(_kind, _gun.material)
		holds.add_child(silencer)
		silencer.add_to_group("alive")
	_kind = _kind.merged(CARRIED.get(gun, {}), true)
	_tips.centered = false
	_tips.material = _gun.material
	_tips.offset = Vector2(-4, -4)
	holds.add_child(_tips)
	_tips.add_to_group("alive")


static func _picture_from(rows: Array, inks: Dictionary) -> Texture2D:
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != ".":
				image.set_pixel(x, y, inks[rows[y][x]])
	return ImageTexture.create_from_image(image)


## The body without arms, and the arms, of somebody like Folk.data.
static func look_of(about: Dictionary, key: String) -> ArmedLook:
	if not _looks.has(key):
		_looks[key] = Wardrobe.armed(wears_of(about), about.woman, int(about.get("beard", 0)), build_of(about))
	return _looks[key]


## What they have on, by slot.
static func wears_of(about: Dictionary) -> Dictionary:
	var wears: Dictionary = about.get("wears", {})
	return wears if wears else Wardrobe.worn_by(about.career if Careers.ALL.has(about.career) else Careers.DEFAULT)


## Before they aim, the barrel and its light point at the ceiling.
static func points_up(gun: String) -> bool:
	return CARRIED.has(gun) and CARRIED[gun].ready[1] < -0.4


static func build_of(about: Dictionary) -> String:
	return about.get("body", "") if Wardrobe.BUILDS.has(about.get("body", "")) else ""


static func shoulder(number: int, build: String) -> Vector2:
	return ArmedLook.spot_in(number, ArmedLook.SHOULDER) + Vector2(EatingLook.SHOULDERS.get(build, Vector2i.ZERO))


## Where the barrel ends while they aim, from the middle of the body as if facing right.
static func muzzle_of(gun: String, build: String, silenced := false) -> Vector2:
	var kind: Dictionary = Guns.ALL[gun]
	return shoulder(0, build) + Guns.turns_around(kind, 0.0) + Vector2(kind.reaches, 0) + Guns.muzzle(kind, silenced) - kind.grip


## `time` is how long they load already, out of `takes` seconds. `strides` is how many times both feet went forward, 0 while they stand.
func hold(body: Sprite2D, look: ArmedLook, build: String, side: float, pose: Pose, time: float, takes: float, since_shot: float, strides: float, delta: float) -> void:
	if _worn != look:
		_worn = look
		wear(look.pieces)
		var inks := {"k": HAND_INK, "h": look.tones[0], "m": look.tones[1], "d": look.tones[2]}
		_near[2].texture = _picture_from(TRIGGER, inks)
		_near[2].offset = Vector2(PALM, 0) - Vector2(3, 3)
		_tips.texture = _picture_from(TIPS, inks)
	var sways := Vector2.ZERO
	if strides: # down with the body when a foot comes down, twice in a stride
		sways = Vector2(sin(strides * TAU) * 0.8, 0.7 + 0.7 * cos(strides * TAU * 2.0))
	var goal: Array = _kind.ready
	var job := Guns.Job.HOLDS
	match pose:
		Pose.RUNS: goal = _kind.running
		Pose.LOW: goal = _kind.low
		Pose.AIMS: goal = [Guns.turns_around(_kind, 0.0) + Vector2(_kind.reaches, 0), 0.0]
		Pose.LOADS:
			goal = _kind.fills if _kind.has("cycle") else _kind.works
			job = Guns.Job.FILLS if _kind.has("cycle") else Guns.Job.SWAPS
			if job == Guns.Job.SWAPS: # as slowly as they are
				time *= _kind.swap.done / maxf(0.1, takes)
	if not visible: # out of the belt, or from the back
		_at = _kind.kept[0]
		_points = _kind.kept[1]
		_other = Guns.POCKET
	visible = true
	var near_it := 1.0 - exp(-delta * FOLLOWS)
	_at = _at.lerp(goal[0] + sways, near_it)
	_points = lerp_angle(_points, goal[1], near_it)
	var kicks := exp(-since_shot * SETTLES) if since_shot < 1.0 else 0.0
	var at: Vector2 = _at + (_kind.kick as Vector2) * KICKED * kicks
	var turn := snappedf(_points + _kind.kicks_turn * KICKED * kicks, STEP)
	var cycle: float = since_shot - _kind.cycle.after if _kind.has("cycle") else INF
	var goes := Guns.other_hand(_kind, job, time, true, cycle, at, turn)
	_other = _other.lerp(goes[0], 1.0 - exp(-delta * goes[1]))
	near = at
	near_turn = turn
	far = _other
	far_turn = turn
	_gun.position = at.round()
	_gun.rotation = turn
	_gun.frame = _picture(job, time, since_shot, cycle)
	if silencer:
		silencer.position = _gun.position
		silencer.rotation = turn
	if lamp:
		lamp.show_at(at, turn, side, delta)
	_tips.position = _other.round()
	_tips.rotation = turn
	_tips.visible = job == Guns.Job.HOLDS and _kind.has("cycle")
	_more.visible = goes[2]
	_more.position = (_other + Vector2.ONE).round()
	_more.rotation = turn
	position = body.position + shoulder(body.frame, build) * Vector2(side, 1.0)
	scale.x = side
	set_layers(body.visibility_layer)
	put_far_behind(body, false)
	update()


## From where the gun was at the end of a breach.
func take_over(from: BreachLook) -> void:
	_at = BreachLook.CARRIES[1]
	_points = 0.0
	_other = from.far
	if lamp:
		lamp.shine_like(from.lamp)


func _picture(job: Guns.Job, time: float, since_shot: float, cycle: float) -> int:
	if _kind.has("cycle"):
		return Guns.pump_picture(_kind, cycle)
	if job == Guns.Job.SWAPS and time > _kind.swap.out and time < _kind.swap.goes_in:
		return _kind.bare
	return _kind.back if since_shot < 0.05 else _kind.halfway if since_shot < 0.1 else _kind.shut
