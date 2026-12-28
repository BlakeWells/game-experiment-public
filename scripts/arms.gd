class_name Arms
extends Node2D
## Both arms of somebody as pieces of their own: they reach for real spots, and shoulders and elbows follow by themselves.
## The drawn body underneath stands or walks as it likes. The pieces are cut from whatever is worn, see ArmedLook.
##
## Everything here is counted from the near shoulder, ahead and down, as if facing right. Whoever uses it sets `near` and
## `far` in every frame: a gun does (GunHands), and a door handle or a rope could do the same.
## Three layers: the far arm behind the body, then `holds` for things in the hands, then the near arm.

const UPPER := 18.0
const FORE := 17.0
## From the wrist to the middle of the palm.
const PALM := 4.0
const FAR_SHOULDER := Vector2(4, 1)
## The far arm gets less light.
const SHADE := Color(0.74, 0.74, 0.8)
## Turned in steps this fine. Any finer and single pixels would tremble.
const STEP := TAU / 160.0

## Where the palms should be, and which way the hands point.
var near := Vector2(20, 20)
var far := Vector2(20, 20)
var near_turn := 0.0
var far_turn := 0.0
## Where the near arm starts, for bodies that are turned towards us, and how far such a body is turned over.
var starts := Vector2.ZERO
var tilts := 0.0
## 1 bends an elbow down, -1 up.
var bends := 1.0
var holds := Node2D.new()
var _behind := Node2D.new()
var _front := Node2D.new()
var _near := []
var _far := []


func _init() -> void:
	var clean := ShaderMaterial.new()
	clean.shader = preload("res://shaders/turned_pixels.gdshader")
	_behind.show_behind_parent = true
	for layer: Node2D in [_behind, holds, _front]:
		add_child(layer)
	for side: Array in [[_near, _front], [_far, _behind]]:
		for i in 3: # upper arm, forearm, hand
			var piece := Sprite2D.new()
			piece.centered = false
			piece.material = clean
			side[0].append(piece)
			side[1].add_child(piece)
		side[1].move_child(side[0][1], 0) # the sleeve of the upper arm lies over the forearm
	_behind.modulate = SHADE


## The pieces of what is worn now, each [picture, joint in it, how it is turned in the picture]: see ArmedLook.
func wear(pieces: Array) -> void:
	for side: Array in [_near, _far]:
		for i in 3:
			side[i].texture = pieces[i][3] if side == _far and pieces[i].size() > 3 else pieces[i][0]
			side[i].offset = -pieces[i][1]
			side[i].set_meta("turned", pieces[i][2])
	starts = pieces[0][4] if pieces[0].size() > 4 else Vector2.ZERO


## In all the layers of the picture that the body is in.
func set_layers(layers: int) -> void:
	for node: Node in [self, _behind, holds, _front] + _near + _far:
		(node as CanvasItem).visibility_layer = layers
	for node: CanvasItem in holds.get_children(): # small things would be nothing but bright edges
		node.visibility_layer = PixelRenderer.ART


## Puts the far arm behind `body`, the sprite that this lies on, or back in front of it: two hands on a gun are both seen.
## Call it after this has its place.
func put_far_behind(body: Sprite2D, is_behind := true) -> void:
	is_behind = is_behind or starts != Vector2.ZERO # a chest that is turned towards us hides most of that arm
	if (_behind.get_parent() == body) != is_behind:
		_behind.reparent(body if is_behind else self, false)
		if not is_behind:
			move_child(_behind, 0)
		if not visibility_changed.is_connected(_hide_far):
			visibility_changed.connect(_hide_far)
	_behind.position = position - (Vector2.ZERO if body == get_parent() else body.position) if is_behind else Vector2.ZERO
	_behind.scale = scale if is_behind else Vector2.ONE
	_hide_far()


## The far arm goes with the rest, wherever it hangs.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_behind) and _behind.get_parent() != self:
		_behind.queue_free()


func _hide_far() -> void:
	_behind.visible = visible


func update() -> void:
	_reach(_near, start(starts.rotated(tilts), near - Vector2.from_angle(near_turn) * PALM), near, near_turn)
	_reach(_far, FAR_SHOULDER, far, far_turn)


## The near shoulder. It comes ahead for what the arm would not reach from there.
static func start(from: Vector2, wrist: Vector2) -> Vector2:
	for i in 8:
		var at := from * (1.0 - i / 8.0)
		if at.distance_to(wrist) < UPPER + FORE - 1.0:
			return at
	return Vector2.ZERO


func _reach(arm: Array, shoulder: Vector2, palm: Vector2, turn: float) -> void:
	var wrist := palm - Vector2.from_angle(turn) * PALM
	var joint := elbow(shoulder, wrist, bends)
	var way := (wrist - joint).normalized()
	_turn(arm[0], shoulder, (joint - shoulder).angle())
	_turn(arm[1], joint, way.angle())
	_turn(arm[2], joint + way * FORE, turn)


func _turn(piece: Sprite2D, at: Vector2, turn: float) -> void:
	piece.position = at.round()
	piece.rotation = snappedf(turn - piece.get_meta("turned", 0.0), STEP)


## Where the elbow goes when the wrist is at `wrist`. A spot out of reach stretches the arm towards it.
static func elbow(shoulder: Vector2, wrist: Vector2, bend := 1.0) -> Vector2:
	var away := wrist - shoulder
	var gap := clampf(away.length(), absf(UPPER - FORE) + 1.0, UPPER + FORE - 0.1)
	var way := away.normalized() if away.length() > 0.01 else Vector2.DOWN
	var along := (UPPER * UPPER - FORE * FORE + gap * gap) / (2.0 * gap)
	return shoulder + way * along + Vector2(-way.y, way.x) * bend * sqrt(maxf(0.0, UPPER * UPPER - along * along))
