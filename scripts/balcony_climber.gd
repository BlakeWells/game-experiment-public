class_name BalconyClimber
extends Sprite2D
## The Mimic on the balcony at home, seen through the glass: it lets itself down from the one above, feet first, bends
## down and looks in. Only a picture, Mimic._climb says how far it is and brings it in.

## Seconds before it is inside: when its feet appear, and when it stands and bends down.
const COMES_DOWN := 4.2
const STANDS := 1.7
const LAST_HANGING := 16
const BENDS := 17
const BENT := 19
## The glass, seen from the foot of the door.
const PANES := Rect2(-55, -150, 110, 146)

var _door: BalconyDoor


static func at(door: BalconyDoor) -> BalconyClimber:
	var one := BalconyClimber.new()
	one._door = door
	var level := door.get_parent()
	level.add_child(one)
	level.move_child(one, door._blinds().get_index()) # behind blinds and door, in front of the rail
	return one


func _init() -> void:
	name = "BalconyClimber"
	visibility_layer = PixelRenderer.ART
	texture = Mimic.HOLE_ART
	hframes = Mimic.HOLE_GRID.x
	vframes = Mimic.HOLE_GRID.y
	var look := ShaderMaterial.new()
	look.shader = load("res://shaders/mimic.gdshader")
	look.set_shader_parameter("grid", Vector2(Mimic.HOLE_GRID))
	look.set_shader_parameter("head", Vector2(78.0, 130.0))
	look.set_shader_parameter("amount", 0.5)
	material = look


## `left` seconds until it is inside.
func show_at(left: float) -> void:
	visible = left < COMES_DOWN
	var up := 0.0
	if left > STANDS:
		var share := (left - STANDS) / (COMES_DOWN - STANDS)
		frame = mini(int(share * (LAST_HANGING + 1)), LAST_HANGING)
		up = 60.0 * smoothstep(0.8, 1.0, share)
	else:
		frame = mini(BENDS + int((STANDS - left) * 5.0), BENT)
	position = _door.position + Vector2(-20.0, -4.0 - Mimic.HOLE_FEET + Mimic.HOLE_CELL / 2.0 - up)
	var corner := _door.position + PANES.position - (position - Vector2.ONE * Mimic.HOLE_CELL / 2.0)
	(material as ShaderMaterial).set_shader_parameter("seen", Vector4(corner.x, corner.y, corner.x + PANES.size.x, corner.y + PANES.size.y))
