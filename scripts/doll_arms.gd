class_name DollArms
extends Arms
## Somebody drawn by Doll, with Arms on it, in place of their usual picture: whatever they wear and whatever their body is.
## Surrender and DeskWork say how they move.

## A picture that is empty in every ArmedLook: whoever is drawn by Doll shows this one meanwhile.
const NOTHING := 148

var _doll := Doll.new()
var _body: Sprite2D
var _worn: Array
var _stains: Array[Vector3] = []


## `body` is the sprite that shows them as ever.
func _init(body: Sprite2D) -> void:
	super()
	_body = body
	remove_child(_behind) # behind the whole body
	body.add_child(_behind)
	add_child(_doll)
	move_child(_doll, 0)
	for piece: Node in _near + _far:
		piece.add_to_group("alive") # only seen where the survivor can see
	_doll.trunk().draw.connect(_draw_blood)
	_hide()


## Something else draws them now.
func put_away() -> void:
	if visible:
		_hide()


func _hide() -> void:
	visible = false
	_behind.visible = false


func _dress(look: ArmedLook) -> void:
	if _worn != look.pieces:
		_worn = look.pieces
		wear(look.pieces)


func _bleed(stains: Array[Vector3]) -> void:
	if _stains != stains:
		_stains = stains.duplicate()
	_doll.trunk().queue_redraw()


## The middle of the usual picture.
func _from() -> Vector2:
	return Vector2.ZERO if _body == get_parent() else _body.position


## Everything in its place. `shoulder` is counted from the ground below them, which is at `ground` in the node that this is in.
func _put(shoulder: Vector2, side: float, ground: float) -> void:
	visible = true
	_behind.visible = true
	scale.x = side
	position = Vector2(0, ground)
	_front.position = shoulder
	holds.position = shoulder
	_behind.position = Vector2(shoulder.x * side, shoulder.y + ground) - _from()
	_behind.scale.x = side
	set_layers(_body.visibility_layer)
	_doll.set_layers(_body.visibility_layer)
	update()


func _draw_blood() -> void:
	if _stains.is_empty():
		return
	var trunk := _doll.trunk()
	var lower: Array[Vector3] = []
	for stain in _stains: # they are counted on the whole body, and the trunk is the part from the neck to the hips
		if stain.y > 0.22 and stain.y < 0.6:
			lower.append(Vector3(stain.x, inverse_lerp(0.22, 0.6, stain.y), stain.z))
	trunk.draw_set_transform(trunk.offset)
	Blood.paint(trunk, trunk.texture, Rect2i(Vector2i.ZERO, trunk.texture.get_size()), lower, false, false)
