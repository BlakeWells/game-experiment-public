class_name GasHaze
extends Node2D
## How the gas of the dead looks in the place that is shown, see CorpseGas: smoke over the floor, and in the light. It comes and goes
## slowly, so nothing about it flickers. It hangs in the room twice: once lit by whatever light there is, and once very faintly over
## everybody, so that one sees it in the dark in time.

const NAME := "GasHaze"
const TINTS := [Color(0.60, 0.65, 0.42, 0.75), Color(0.60, 0.65, 0.32, 0.85), Color(0.66, 0.66, 0.24, 0.97)]
const IN_THE_DARK := [Color(0.27, 0.30, 0.19, 0.55), Color(0.27, 0.30, 0.15, 0.6), Color(0.30, 0.30, 0.12, 0.65)]
const BEYOND := 200.0

static var _white: Texture2D

var thick := 0.0
var _size := Vector2.ONE
var _tints := TINTS


## Every frame. `thick` goes from 0 to 3.
static func show_in(game: Game, how_thick: float) -> void:
	var level := game.level
	var haze := level.get_node_or_null(NAME) as GasHaze
	if haze == null:
		if how_thick <= 0.0:
			return
		haze = GasHaze.new()
		haze.name = NAME
		level.add_child(haze)
		haze._fill(level)
		var faint := GasHaze.new()
		faint.name = "Faint"
		faint.visibility_layer = PixelRenderer.SCREEN
		faint.z_index = 1
		faint._tints = IN_THE_DARK
		haze.add_child(faint)
		faint._fill(level)
		faint.position = Vector2.ZERO
	if is_equal_approx(haze.thick, how_thick):
		return
	for one: GasHaze in [haze, haze.get_node("Faint")]:
		one.thick = how_thick
		one.visible = how_thick > 0.0
		(one.material as ShaderMaterial).set_shader_parameter("thick", how_thick)
		one.queue_redraw()
	var step := mini(int(how_thick), 2)
	var smoke := lerpf(ToxicAir.HAZES[step], ToxicAir.HAZES[step + 1], how_thick - step)
	game.screen.set_haze(maxf(level.haze, smoke))


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	if _white == null:
		var image := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	var air := ShaderMaterial.new()
	air.shader = load("res://shaders/gas_haze.gdshader")
	material = air


func _fill(level: Level) -> void:
	position = Vector2(level.start - BEYOND, level.ceiling)
	_size = Vector2(level.width - level.start + BEYOND * 2.0, level.floor_bottom - level.ceiling)
	(material as ShaderMaterial).set_shader_parameter("size", _size)


func _draw() -> void:
	var step := clampf(thick - 1.0, 0.0, 2.0)
	draw_texture_rect(_white, Rect2(Vector2.ZERO, _size), false, (_tints[int(step)] as Color).lerp(_tints[mini(int(step) + 1, 2)], fposmod(step, 1.0)))
