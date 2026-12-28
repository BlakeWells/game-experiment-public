class_name FolkTorch
extends Arms
## The arms of somebody else with a flashlight in the near hand, held up in front of them as HeldLight does it for the survivor.

const FOLLOWS := 16.0
## The beam goes level, a little down.
const POINTS := 0.1
## What residents have, by chance. Two of four have the ordinary one.
const KINDS := ["hand_torch", "penlight", "hand_torch", "heavy_torch"]

var id := ""
var _light := Sprite2D.new()
var _palm := Vector2(3, 28)
var _points := 1.2
var _worn: ArmedLook
var _time := randf() * HeldLight.BREATHES
## How high the shoulder was in the last picture.
var _stood := 0.0
## Where it lies beside somebody who sits.
const LIES := Vector2(26, -3)


func _init(what: String) -> void:
	super()
	id = what
	HeldLight.sprite(_light, self)
	_light.frame = Flashlight.KINDS[id].at
	_light.visible = true
	for piece: Node in _near + _far + [_light]:
		piece.add_to_group("alive") # only seen where the survivor can see
	visible = false


## Which one they have, the same every time.
static func of(one: Folk) -> String:
	return "hand_torch" if one is Officer else KINDS[posmod(hash([one.data.id, "torch"]), KINDS.size())]


## Lays the arms over `body`, which shows the picture `ahead` of the look.
func hold(body: Sprite2D, look: ArmedLook, build: String, side: float, delta: float) -> void:
	if _worn != look:
		_worn = look
		wear(look.pieces)
	if not visible: # out of the pocket
		_palm = Vector2(3, 28)
		_points = 1.2
		far = HeldLight.RESTS
		far_turn = PI / 2.0
	visible = true
	_show_arms(true)
	_time += delta
	var moves := HeldLight.swing(body.frame, _time)
	var shoulder := FolkArms.shoulder(body.frame, build)
	var near_it := 1.0 - exp(-delta * FOLLOWS)
	_palm.y += clampf(_stood - shoulder.y, -4.0, 4.0) * HeldLight.STEADY
	_stood = shoulder.y
	_palm = _palm.lerp(HeldLight.palm_at(POINTS) + moves[0], near_it)
	_points = lerp_angle(_points, POINTS, near_it)
	near = _palm
	near_turn = snappedf(_points, STEP)
	var other_it := 1.0 - exp(-delta * HeldLight.OTHER_FOLLOWS)
	far = far.lerp(moves[1], other_it)
	far_turn = lerp_angle(far_turn, moves[2], other_it)
	_light.position = _palm.round()
	_light.rotation = near_turn
	position = body.position + shoulder * Vector2(side, 1.0)
	scale.x = side
	put_far_behind(body)
	set_layers(body.visibility_layer)
	update()


## On the floor in front of them, still burning, and no hand on it.
func lie(side: float, layers: int) -> void:
	_show_arms(false)
	_palm = LIES
	_points = 0.0
	_light.position = LIES
	_light.rotation = 0.0
	position = Vector2.ZERO
	scale.x = side
	set_layers(layers)


func is_held() -> bool:
	return _near[0].visible


func _show_arms(on: bool) -> void:
	for piece: Sprite2D in _near + _far:
		piece.visible = on


## The glass, from where they stand.
func glass() -> Vector2:
	return position + (_light.position + Vector2.from_angle(_points) * Flashlight.KINDS[id].long) * Vector2(scale.x, 1.0)
