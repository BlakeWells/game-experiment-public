class_name Whisper
extends Control
## Words that are not the survivor's, from somewhere in the room or past its edge. They come and go slowly.

const FONT := preload("res://art/pixel_font.fnt")
const COLOR := Color("a9a59a")
const LASTS := 4.5
const COMES := 1.2

var words := ""
var _x := 0.0
var _time := INF
var _game: Game


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func speak(game: Game, line: String, at_x: float) -> void:
	_game = game
	words = twisted(line)
	game.speech.note("?", words, COLOR)
	_x = at_x
	_time = 0.0


## Exactly these words.
func say(game: Game, line: String, at_x: float) -> void:
	_game = game
	words = line
	game.speech.note("?", words, COLOR)
	_x = at_x
	_time = 0.0


## Almost what was said: a word is missing, or two have changed places.
static func twisted(line: String) -> String:
	var parts := Array(line.to_lower().replace(".", "").replace(",", "").replace("?", "").split(" ", false))
	if parts.size() > 3:
		parts.remove_at(randi() % parts.size())
	if parts.size() > 1:
		var i := randi() % (parts.size() - 1)
		var one: String = parts[i]
		parts[i] = parts[i + 1]
		parts[i + 1] = one
	elif parts:
		parts.append(parts[0])
	return " ".join(parts) + "..."


func _process(delta: float) -> void:
	visible = _time < LASTS and _game != null
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	scale = Vector2.ONE * BagScreen.zoom_for(get_viewport_rect().size)
	var wide := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var room := get_viewport_rect().size.x / scale.x
	var at := _game.screen.to_screen(Vector2(_x, 190.0)) / scale
	at.x = clampf(at.x - wide / 2.0, 10.0, room - wide - 10.0)
	var clear := smoothstep(0.0, COMES, _time) * smoothstep(LASTS, LASTS - COMES, _time) * 0.8
	draw_string(FONT, at.floor() + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, clear * 0.8))
	draw_string(FONT, at.floor(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(COLOR, clear))
