class_name Guise
extends Node2D
## The person that the Father looks like while it has a plan that needs one: one of the residents, walking about.
## When it turns the face goes first, then the rest of the body comes apart and what is behind it stands there.
## Nobody ever sees it become a person: that happens out of sight, and it is somebody else each time.

## Seconds from the first tear in the face to the whole of it, and how much of that is the face alone.
const TURNS := 2.0
const FACE_FIRST := 0.6

var _body := Sprite2D.new()
var _claws := Sprite2D.new()
var _face := Sprite2D.new()
var _wears := ""
var _has_on := {}


func _init() -> void:
	for sprite: Sprite2D in [_body, _claws, _face]:
		sprite.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
		sprite.hframes = Wardrobe.COLUMNS
		sprite.vframes = Wardrobe.ROWS if sprite == _body else Wardrobe.SHEET_ROWS
		sprite.add_to_group("alive")
		add_child(sprite)
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER


## How bad the picture is at that point of turning, for the glitch in it: worst when the body goes.
static func shakes(turned: float) -> float:
	return clampf(minf(turned / FACE_FIRST * 0.9, (1.0 - turned) / (1.0 - FACE_FIRST) * 1.3 + 0.6), 0.0, 1.4)


## The glitch on somebody's clothes. See mimic.gdshader. `there` is how much of them has not come apart yet.
static func disturb(sprites: Array, amount: float, there := 1.0) -> void:
	for sprite: Sprite2D in sprites:
		if amount <= 0.0 and there >= 1.0:
			sprite.material = null
			continue
		var look := sprite.material as ShaderMaterial
		if look == null:
			look = ShaderMaterial.new()
			look.shader = preload("res://shaders/mimic.gdshader")
			look.set_shader_parameter("head", Vector2(0.0, 40.0))
			sprite.material = look
		look.set_shader_parameter("grid", Vector2(sprite.hframes, sprite.vframes)) # it may have another sheet by now
		look.set_shader_parameter("amount", amount * PixelLight.restless)
		look.set_shader_parameter("there", there)


## `turned` is 0 for a person and 1 for the thing, `way` how far it has walked, `clip` one of its own movements.
func show_as(career: String, turned: float, facing: float, clip: String, time: float, way: float) -> void:
	visible = turned < 1.0 and career != ""
	if not visible:
		return
	if career != _wears:
		_wears = career
		_has_on = Wardrobe.worn_by(career)
		_body.texture = Wardrobe.person(career, Residents.is_woman(career), "")
	var of := "w_" if Residents.is_woman(career) else ""
	var open := 0 if turned <= 0.0 else clampi(1 + int(turned / FACE_FIRST * 4.0), 1, 4)
	_face.texture = load(Convert.ART % Wardrobe.open_face(of != "", open, _has_on)) if open > 0 else null
	_claws.texture = load(Convert.CLAWS % [of, 1 if open < 3 else 2]) if open > 1 else null
	var moves: String = {"walk": "walk", "limp": "walk", "run": "run", "dash": "run", "crouch": "crouch"}.get(clip, "idle")
	var pictures: Array = Wardrobe.CLIPS[moves]
	var index := int(time * 4.0) % (pictures[1] as int)
	match moves:
		"walk": index = int(way / 63.0 * pictures[1]) % (pictures[1] as int)
		"run": index = int(way / 150.0 * pictures[1]) % (pictures[1] as int)
		"crouch": index = mini(int(time * 6.0), pictures[1] - 1)
	for sprite: Sprite2D in [_body, _claws, _face]:
		sprite.frame = pictures[0] + index
		sprite.flip_h = facing < 0.0
	disturb([_body, _claws, _face], shakes(turned) if turned > 0.0 else 0.0, 1.0 - smoothstep(FACE_FIRST, 0.95, turned))


## What a camera sees of it: the sheet, and the part of it.
func picture() -> Array:
	var piece := _body.texture.get_size() / Vector2(_body.hframes, _body.vframes) if _body.texture else Vector2.ZERO
	return [_body.texture, Rect2(piece * Vector2(_body.frame_coords), piece)]
