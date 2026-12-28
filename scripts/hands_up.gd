class_name HandsUp
extends Arms
## The arms of somebody who has nothing in them and shows it: both hands beside the head, or together in front of the chest to
## beg. Bent by code, so they fit every body and all clothes (see Arms), over the body without arms.

## Where the palms are, near and far, and how both hands are turned: hanging down, up, and begging.
const DOWN := [Vector2(3, 31), Vector2(7, 30), PI / 2.0]
const UP := [Vector2(17, -27), Vector2(22, -24), -PI / 2.0]
const BEGS := [Vector2(21, -3), Vector2(19, -2), -1.0]
## How fast they go up and down.
const FOLLOWS := 11.0
## They tremble by so many pixels, so many times in a second.
const TREMBLES := 0.7
const SHAKES := 5.0

var _worn: ArmedLook
var _raised := 0.0
var _goal := UP


func _init() -> void:
	super()
	for piece: Node in _near + _far:
		piece.add_to_group("alive") # only seen where the survivor can see
	visible = false


## Whether there is anything of it to see, on the way down too.
func is_on() -> bool:
	return _raised > 0.02


## Every frame, also while they are down.
func move(up: bool, begs: bool, delta: float) -> void:
	_raised = lerpf(_raised, float(up), 1.0 - exp(-delta * FOLLOWS))
	if up:
		_goal = BEGS if begs else UP
	elif not is_on():
		_raised = 0.0
	visible = is_on()


## `body` shows the picture `ahead` of the look.
func lay_on(body: Sprite2D, look: ArmedLook, build: String, side: float, time: float) -> void:
	if _worn != look:
		_worn = look
		wear(look.pieces)
	var shakes := Vector2(0, roundf(sin(time * TAU * SHAKES) * TREMBLES) * _raised)
	near = (DOWN[0] as Vector2).lerp(_goal[0], _raised) + shakes
	far = (DOWN[1] as Vector2).lerp(_goal[1], _raised) - shakes
	near_turn = lerpf(DOWN[2], _goal[2], _raised)
	far_turn = near_turn
	position = body.position + FolkArms.shoulder(body.frame, build) * Vector2(side, 1.0)
	scale.x = side
	set_layers(body.visibility_layer)
	update()
