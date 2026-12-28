class_name LedBoard
extends Node2D
## Running text on a board of small lamps. It runs while its light burns.

## How big the part with the lamps is, how fast the words go, and how much stays empty before they come again.
const WINDOW := Vector2(120, 16)
const SPEED := 26.0
const GAP := 40.0
const FONT := preload("res://art/pixel_font.fnt")
const SIZE := 10

@export_multiline var text := "STAY INSIDE. LOCK YOUR DOOR. HELP IS ON ITS WAY."
@export var color := Color(1.0, 0.45, 0.2)
@export var light: NodePath

var _window := Control.new()
var _words := Label.new()
var _long := 0.0
var _gone := 0.0


func _ready() -> void:
	_window.clip_contents = true
	_window.size = WINDOW
	_window.position = -WINDOW / 2.0
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_font_override("font", FONT)
	_words.add_theme_font_size_override("font_size", SIZE)
	_words.add_theme_color_override("font_color", color)
	_words.text = text
	_words.position.y = 3.0
	_long = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	for one: CanvasItem in [self, _window, _words]:
		one.visibility_layer = PixelRenderer.SCREEN
	_window.add_child(_words)
	add_child(_window)


func _process(delta: float) -> void:
	var lamp := get_node_or_null(light) as PixelLight
	_window.visible = lamp != null and lamp.current_energy() > 0.0
	if not _window.visible:
		return
	_gone = fmod(_gone + delta * SPEED, WINDOW.x + _long + GAP)
	_words.position.x = roundf(WINDOW.x - _gone)
	_words.modulate.a = lamp.current_energy() / lamp.energy
