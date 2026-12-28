class_name LightHiss
extends Node2D
## What light does to it: its skin smokes, thin grey wisps that rise from head, shoulders and hands, and every now and then
## it hisses, with a breath that can be seen. The more light, the more of it.

## Wisps a second in full light, how long one lasts, and how fast it rises.
const WISPS := 70.0
const LASTS := Vector2(0.9, 1.9)
const RISES := Vector2(20.0, 52.0)
## Between one hiss and the next, in seconds, and how many wisps come out with it.
const HISSES := Vector2(3.5, 6.5)
const BREATH := 26
const SMOKE := Color("cfd3c8")
## How much one hides of what is behind it. They catch the light by themselves.
const THICK := 0.75
const SKIN := Color("a9afa4")

## How much light is on it. A beam is 1.
var light := 0.0
var _wisps := []
var _due := 0.0
var _hiss_in := 0.6
var _feet := Vector2.ZERO


func _init() -> void:
	visibility_layer = PixelRenderer.SCREEN
	z_index = 3


## What is in the air already stays where it is, wherever it goes. `mouth` is seen from its feet, and it is `tall` pixels high. True when it hisses now.
func burn(delta: float, how_much: float, feet: Vector2, mouth: Vector2, tall: float) -> bool:
	if feet.distance_to(_feet) > 80.0:
		_wisps.clear()
	_feet = feet
	light = move_toward(light, how_much, delta * 2.5)
	for wisp: Dictionary in _wisps:
		wisp.age += delta
		wisp.at += wisp.goes * delta
		wisp.goes.x = lerpf(wisp.goes.x, sin(wisp.age * 5.0 + wisp.turn) * 9.0, delta * 2.0)
	_wisps = _wisps.filter(func(wisp: Dictionary) -> bool: return wisp.age < wisp.lasts)
	var hisses := false
	if light > 0.2:
		_due += delta * WISPS * light
		while _due > 1.0:
			_due -= 1.0
			var high := tall * sqrt(randf_range(0.12, 1.0)) # most of it from head and shoulders
			_let_out(Vector2(mouth.x * maxf(0.0, high / tall * 2.0 - 1.0) + randf_range(-15.0, 15.0), -high), Vector2(randf_range(-5.0, 5.0), -randf_range(RISES.x, RISES.y)), 1)
		_hiss_in -= delta
		if _hiss_in <= 0.0:
			_hiss_in = randf_range(HISSES.x, HISSES.y)
			hisses = true
			for i in BREATH:
				_let_out(mouth + Vector2(randf_range(-2.0, 2.0), randf_range(-3.0, 3.0)), Vector2(signf(mouth.x) * randf_range(25.0, 110.0), randf_range(-26.0, 10.0)), 2)
	else:
		_hiss_in = minf(_hiss_in, 0.6)
	if _wisps or light > 0.0:
		queue_redraw()
	return hisses


func _let_out(at: Vector2, goes: Vector2, wide: int) -> void:
	_wisps.append({at = _feet + at, goes = goes, age = 0.0, lasts = randf_range(LASTS.x, LASTS.y), turn = randf() * TAU, wide = wide + randi() % 2})


func _draw() -> void:
	for wisp: Dictionary in _wisps:
		var gone: float = wisp.age / wisp.lasts
		var at: Vector2 = wisp.at.round()
		var wide: int = wisp.wide + int(gone * 3.0)
		var look := SKIN.lerp(SMOKE, minf(gone * 3.0, 1.0))
		var tint := Color(look, THICK * (1.0 - gone) * (0.7 if wide > 3 else 1.0))
		if wide < 3:
			draw_rect(Rect2(at, Vector2(wide, wide + 1)), tint)
		else: # round, not a block
			draw_rect(Rect2(at + Vector2(1, 0), Vector2(wide - 2, 1)), tint)
			draw_rect(Rect2(at + Vector2(0, 1), Vector2(wide, wide - 2)), tint)
			draw_rect(Rect2(at + Vector2(1, wide - 1), Vector2(wide - 2, 1)), tint)
