class_name ShaftBody
extends Sprite2D
## What one sees of the Mimic inside the elevator shaft, behind the doors, see ItsShaft. Its own picture stays hidden meanwhile.
## Everything is measured from the elevator, whose opening is OPENING.

const OPENING := Rect2(-45, -40, 90, 130)
## The picture of it crouching with its face to the front, and the first row that has anything of it.
const CROUCHED := 147
const HEAD := 84


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	visible = false
	texture = load("res://art/mimic.png")
	hframes = Mimic.COLUMNS
	vframes = Mimic.ROWS
	frame = CROUCHED
	var look := ShaderMaterial.new()
	look.shader = load("res://shaders/mimic.gdshader")
	look.set_shader_parameter("grid", Vector2(hframes, vframes))
	look.set_shader_parameter("head", Vector2(HEAD, 128.0))
	look.set_shader_parameter("sinks", 0.35) # it is dark enough in there
	material = look


func gone() -> void:
	visible = false


## Head down along the wall like a spider, with the top of its head so far below the upper edge of the opening.
func hang(down: float, light: float, amount: float) -> void:
	flip_v = true
	_put(Vector2(-6.0, OPENING.position.y + roundf(down) + HEAD - Mimic.TALL / 2.0), light, amount)


## Crouched, so far above the floor of the shaft, looking out.
func crouch(up: float, light: float, amount: float) -> void:
	flip_v = false
	_put(Vector2(-4.0, OPENING.end.y - 1.0 - roundf(up) - Mimic.FEET + Mimic.TALL / 2.0), light, amount)


func _put(to: Vector2, light: float, amount: float) -> void:
	visible = true
	position = to
	modulate = Color(light, light, light * 1.05)
	var look := material as ShaderMaterial
	look.set_shader_parameter("amount", amount * PixelLight.restless)
	var half := texture.get_size() / Vector2(hframes, vframes) / 2.0
	var from := OPENING.position - to
	var until := OPENING.end - to
	if flip_v: # the shader goes by the picture, which is upside down then
		look.set_shader_parameter("seen", Vector4(from.x + half.x, half.y - until.y, until.x + half.x, half.y - from.y))
	else:
		look.set_shader_parameter("seen", Vector4(from.x + half.x, from.y + half.y, until.x + half.x, until.y + half.y))
