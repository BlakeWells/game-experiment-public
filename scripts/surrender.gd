class_name Surrender
extends DollArms
## Somebody gives up: hands up, down on the knees with the hands behind the head, or flat on the belly, and handcuffs on
## their back. The survivor and everybody of Folk have one, as `yields`. Whoever has them under their gun says what they do
## with `go` and `cuff`; every step in between plays by itself, and back again.
##
## Upright they are drawn as ever, only without their own arms. On the way down and on the floor Doll takes their place.
## This only shows it, and keeps them from walking while they are down. What happens to them is up to others.

enum Pose {STANDS, HANDS_UP, KNEELS, LIES, HANDLES} ## HANDLES is for whoever puts the cuffs on or searches them: on one knee, both hands on them.

## Somebody on the way down, by second: a pose of Doll, the palms of the near and the far arm from the near shoulder, how
## both hands are turned, and how much they hold on to something ON_FLOOR above the floor instead of being that high.
const DOWN := [
	[0.0, [0, 0, 0, 0, 0, 0, 0, 0, 0], Vector2(17, -27), Vector2(22, -24), -90, 0],
	[0.32, [1, 10, 4, 14, 58, 40, -46, 12, 0], Vector2(18, -24), Vector2(23, -21), -90, 0],
	[0.62, [-1, 7, 2, 4, 82, 95, -98, 3, 0], Vector2(17, -26), Vector2(22, -23), -90, 0],
	[0.85, [-1, 5, 4, 4, 83, 120, -40, 80, 60], Vector2(12, -26), Vector2(17, -25), -110, 0],
	[KNEELS_AT, [-1, 3, 8, 3, 84, 145, 0, 84, 145], BEHIND_HEAD[0], BEHIND_HEAD[1], -160, 0],
	[1.45, [2, 36, 22, 14, 85, 145, 11, 85, 145], Vector2(20, 14), Vector2(24, 12), 30, 0],
	[1.75, [6, 76, 44, 34, 87, 148, 31, 87, 148], Vector2(8, 30), Vector2(12, 29), 15, 1],
	[2.05, [6, 85, 54, 60, 90, 155, 58, 90, 152], Vector2(29, 20), Vector2(33, 19), 5, 1],
	[LIES_AT, [4, 90, 72, 79, 91, 162, 78, 90, 158], Vector2(32, 9), Vector2(36, 7), 0, 1],
]
const ON_FLOOR := 3.0
## From here on the elbows no longer point at the floor.
const ELBOWS_UP := 2.0
const KNEELS_AT := 1.1
const LIES_AT := 2.3
const BEHIND_HEAD := [Vector2(-7, -26), Vector2(-3, -27)]
## The head of other bodies is so far from where it usually is, seen from the shoulder.
const HEADS := {"old": Vector2(5, 5)}
## Down beside somebody who lies there.
const HANDLING := [
	[0.0, [0, 0, 0, 0, 0, 0, 0, 0, 0], Vector2(3, 31), Vector2(7, 30), 90, 0],
	[0.32, [1, 16, 10, 14, 58, 40, -46, 12, 0], Vector2(12, 27), Vector2(16, 26), 70, 0],
	[HANDLES_AT, [-1, 40, 34, 4, 82, 95, -98, 3, 0], Vector2(13, 28), Vector2(21, 26), 60, 1],
]
## The back of somebody who lies there is so high.
const ON_BACK := 21.0
const HANDLES_AT := 0.7
## Getting up takes so much longer, and longer still without hands.
const RISES := 0.8
const RISES_BOUND := 0.55
## How far around a spot the hands of HANDLES work, and how often in a second.
const WORKS := Vector2(3.0, 2.0)
const WORKS_FAST := 1.3

## Both hands on the small of the back, from the shoulder of somebody upright, and how they are turned.
const BOUND := [Vector2(-13, 24), Vector2(-12, 26), 150]
## So fast the arms are pulled there, and let go.
const PULLED := 2.2
const HANGING := [Vector2(3, 31), Vector2(7, 30), 90]
const RAISES := 9.0
## They tremble by so many pixels, so many times in a second.
const TREMBLES := 0.7
const SHAKES := 5.0
## Breathing: seconds, and degrees that the back goes up.
const BREATHES := 2.6
const HEAVES := 1.2
## Walking with the hands on the back.
const PACE := 0.78
## Steel around a wrist, across the arm, and the chain between both.
const STEEL := [Color("dfe6ea"), Color("9aa4ac"), Color("5b646c")]

static var _steel: Texture2D

## What they do, or are about to.
var pose := Pose.STANDS
var cuffed := false
## Children: they never go down on the floor before a gun, and nobody puts them in handcuffs.
var stays_up := false
## Seconds into DOWN or HANDLING.
var _at := 0.0
var _keys := DOWN
var _side := 1.0
var _raised := 0.0
var _pulled := 0.0
var _cuffs := []


## `body` is the sprite that shows them as ever.
func _init(body: Sprite2D) -> void:
	super(body)
	if _steel == null:
		var image := Image.create_empty(3, 9, false, Image.FORMAT_RGBA8)
		for x in 3:
			image.fill_rect(Rect2i(x, 0, 1, 9), STEEL[x])
		_steel = ImageTexture.create_from_image(image)
	for layer: Node2D in [_front, _behind]:
		var ring := Sprite2D.new()
		ring.texture = _steel
		ring.material = _near[0].material
		layer.add_child(ring)
		_cuffs.append(ring)
	for ring: Node in _cuffs:
		ring.add_to_group("alive") # only seen where the survivor can see


# --- what others say ----------------------------------------------------------------------------------------------------

func go(to: Pose) -> void:
	pose = Pose.STANDS if stays_up else to


func cuff() -> void:
	cuffed = not stays_up


func uncuff() -> void:
	cuffed = false


## At once, for somebody who was not seen meanwhile, or whose body does something else now.
func set_at_once(to: Pose) -> void:
	pose = Pose.STANDS if stays_up else to
	_keys = HANDLING if to == Pose.HANDLES else DOWN
	_at = _goal()
	_raised = float(to != Pose.STANDS)
	_pulled = float(cuffed)


## Arrived in what they were told, hands included.
func is_there() -> bool:
	return is_equal_approx(_at, _goal()) and _pulled == float(cuffed) and (_keys == HANDLING) == (pose == Pose.HANDLES) and (pose != Pose.HANDS_UP or _raised > 0.95 or cuffed)


## On the knees or lower, or on the way there or back.
func is_down() -> bool:
	return _at > 0.0 or pose > Pose.HANDS_UP


func is_lying() -> bool:
	return _keys == DOWN and _at > (KNEELS_AT + LIES_AT) / 2.0


## Whether the arms or all of them are drawn here.
func is_on() -> bool:
	return is_down() or _raised > 0.02 or _pulled > 0.0 or cuffed or pose == Pose.HANDS_UP


## The side they face: whoever is down does not turn round.
func keeps_to(side: float) -> float:
	if _at <= 0.0 and side != 0.0:
		_side = side
	return _side


## 0 on their feet, 1 flat on the floor.
func how_low() -> float:
	return clampf(inverse_lerp(KNEELS_AT, LIES_AT, _at), 0.0, 1.0) if _keys == DOWN else 0.0


## The chest, in the node that this is in.
func chest() -> Vector2:
	return position + _doll.chest * scale


func _goal() -> float:
	match pose:
		Pose.KNEELS: return KNEELS_AT
		Pose.LIES: return LIES_AT
		Pose.HANDLES: return HANDLES_AT
	return 0.0


# --- moving ---------------------------------------------------------------------------------------------------------------

## Every frame, seen or not.
func live(delta: float, seen := true) -> void:
	if not seen: # they simply are where they were told to be
		if not is_there():
			set_at_once(pose)
		return
	var handles := pose == Pose.HANDLES
	if _at <= 0.0:
		_keys = HANDLING if handles else DOWN
	var goal := _goal() if (_keys == HANDLING) == handles else 0.0
	_at = move_toward(_at, goal, delta * (1.0 if goal > _at else (RISES_BOUND if cuffed else RISES)))
	_raised = lerpf(_raised, float(pose in [Pose.HANDS_UP, Pose.KNEELS, Pose.LIES]), 1.0 - exp(-delta * RAISES))
	if _raised < 0.02 and pose == Pose.STANDS:
		_raised = 0.0
	_pulled = move_toward(_pulled, float(cuffed), delta * PULLED)


## Draws them. `look` is their body without arms, `about` is like Folk.data, `ground` is where the floor is
## in the node that this is in. `upright` is false when what they do now has pictures of its own, with arms. False if there is nothing to draw.
func show_on(look: ArmedLook, about: Dictionary, key: String, side: float, ground: float, time: float, upright: bool, stains: Array[Vector3]) -> bool:
	var on_floor := _at > 0.0
	if not is_on() or not on_floor and not upright:
		_hide()
		return false
	_dress(look)
	var now := _now(time)
	var shoulder: Vector2
	var turn := 0.0
	_doll.visible = on_floor
	if on_floor:
		_doll.dress(about, key)
		_doll.bend(now[1])
		turn = _doll.trunk_turn
		shoulder = _doll.shoulder + Vector2(0, ground)
		_bleed(stains)
	else:
		shoulder = _from() + FolkArms.shoulder(_body.frame, FolkArms.build_of(about))
	tilts = turn
	var hands := [now[2], now[3], deg_to_rad(now[4])]
	var build := FolkArms.build_of(about)
	if on_floor and _keys == DOWN and HEADS.has(build):
		var behind_head := smoothstep(0.62, KNEELS_AT, _at) * (1.0 - smoothstep(KNEELS_AT, 1.45, _at))
		for i in 2:
			hands[i] += HEADS[build] * behind_head
	if on_floor:
		var holds_on := -_doll.shoulder.y - (ON_BACK if _keys == HANDLING else ON_FLOOR)
		for i in 2:
			hands[i].y = minf(lerpf(hands[i].y, holds_on - 2.0 * i, now[5]), -_doll.shoulder.y - ON_FLOOR)
	if _keys == DOWN and _at < DOWN[1][0]: # down at their sides, or up
		var up := lerpf(_raised, 1.0, _at / DOWN[1][0])
		for i in 2:
			hands[i] = (HANGING[i] as Vector2).lerp(hands[i], up)
		hands[2] = lerpf(deg_to_rad(HANGING[2]), hands[2], up)
	if _keys == HANDLING and _at == HANDLES_AT:
		var works := time * TAU * WORKS_FAST
		hands[0] += Vector2(sin(works), cos(works * 0.7)) * WORKS
		hands[1] += Vector2(cos(works * 0.8), sin(works * 1.1)) * WORKS
	elif _raised > 0.5 and how_low() < 1.0:
		var shakes := Vector2(0, roundf(sin(time * TAU * SHAKES) * TREMBLES))
		hands[0] += shakes
		hands[1] -= shakes
	var pulled := smoothstep(0.0, 1.0, _pulled)
	if pulled > 0.0:
		for i in 2: # round the side, not through the body
			hands[i] = hands[i].lerp((BOUND[i] as Vector2).rotated(turn), pulled)
		hands[2] = lerp_angle(hands[2], deg_to_rad(BOUND[2]) + turn, pulled)
	bends = -1.0 if on_floor and _keys == DOWN and _at > ELBOWS_UP and pulled < 0.5 else 1.0
	near = hands[0]
	far = hands[1]
	near_turn = hands[2]
	far_turn = hands[2]
	_put(shoulder - Vector2(0, ground), side, ground)
	return true


func _put(shoulder: Vector2, side: float, ground: float) -> void:
	super(shoulder, side, ground)
	for i in 2:
		var ring: Sprite2D = _cuffs[i]
		var hand: Sprite2D = [_near, _far][i][2]
		var arm: Sprite2D = [_near, _far][i][1]
		ring.visible = cuffed and _pulled > 0.7
		ring.position = hand.position - Vector2.from_angle(arm.rotation) * 1.0
		ring.rotation = arm.rotation
		ring.visibility_layer = _body.visibility_layer


## All of them is drawn here, and not only the arms.
func is_drawn_down() -> bool:
	return visible and _at > 0.0


## The moment between two lines of the table.
func _now(time: float) -> Array:
	var i := 0
	while i < _keys.size() - 2 and _at >= _keys[i + 1][0]:
		i += 1
	var one: Array = _keys[i]
	var next: Array = _keys[i + 1]
	var part := smoothstep(0.0, 1.0, inverse_lerp(one[0], next[0], _at))
	var bent := []
	for k in one[1].size():
		bent.append(lerpf(one[1][k], next[1][k], part))
	var breath := sin(time * TAU / BREATHES) * HEAVES
	bent[Doll.TRUNK] += breath * (1.0 - 0.6 * how_low())
	bent[Doll.HEAD] += breath
	return [_at, bent, one[2].lerp(next[2], part), one[3].lerp(next[3], part), lerpf(one[4], next[4], part), lerpf(one[5], next[5], part)]


# --- keeping it -------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {pose = pose, cuffed = cuffed}


func from_save(kept: Dictionary) -> void:
	cuffed = kept.get("cuffed", false)
	set_at_once(int(kept.get("pose", Pose.STANDS)))
