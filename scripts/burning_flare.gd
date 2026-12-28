class_name BurningFlare
extends Node2D
## A signal flare on the floor. It burns with a steady red light for a few minutes: anybody who looks this way sees it.

const BURNS := 240.0
const FADES := 12.0
const RED := Color(1.0, 0.22, 0.14)

var _left := BURNS
var _lights: Array[PixelLight] = []


func _ready() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.ACTOR
	for kind: PixelLight.Kind in [PixelLight.Kind.GLOW, PixelLight.Kind.GLOW]:
		var light := PixelLight.new()
		light.kind = kind
		light.color = RED
		light.needs_power = false
		light.position = Vector2(8, -2 if _lights.is_empty() else -40)
		light.reach = 60.0 if _lights.is_empty() else 170.0
		light.halo = 1.0 if _lights.is_empty() else 0.4
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	_left -= delta
	var much := clampf(_left / FADES, 0.0, 1.0)
	_lights[0].energy = 1.0 * much
	_lights[1].energy = 0.38 * much
	if _left <= 0.0:
		queue_free()


func _draw() -> void:
	draw_texture(preload("res://art/flare_lit.png"), Vector2(-9, -4))
