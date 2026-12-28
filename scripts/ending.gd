class_name Ending
extends CanvasLayer
## The way out: the picture goes dark, a few lines about how long it took, then back to the title.

const FADES := 2.5
const FONT := BagScreen.FONT

var _game: Game
var _lines: PackedStringArray = []
var _since := 0.0
var _page := Control.new()


static func begin(game: Game, first: String) -> Ending:
	for node in game.get_children():
		if node is Ending:
			return node
	var it := Ending.new()
	it._game = game
	it._lines = [first, "Day %d, %02d:%02d." % [game.clock.day, int(game.clock.hour), int(fmod(game.clock.hour, 1.0) * 60.0)],
		"%d places seen." % game.visited.size(), "" if game.mimic.home_known < 1.0 else "It knew where I lived.", "", "Click to go back to the title."]
	game.save()
	SaveGame.shelve()
	game.add_child(it)
	return it


func _ready() -> void:
	layer = 90
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.draw.connect(_draw_page)
	add_child(_page)


func is_readable() -> bool:
	return _since > FADES + 0.5


func _process(delta: float) -> void:
	_since += delta
	_page.queue_redraw()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if is_readable() and (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		_game.menu.back_to_title()


func _draw_page() -> void:
	var size := _page.size
	_page.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.03, clampf(_since / FADES, 0.0, 1.0)))
	var big := maxi(1, int(size.y / 360.0))
	var y := size.y * 0.38
	for i in _lines.size():
		var shown := clampf((_since - FADES - i * 0.5) / 0.8, 0.0, 1.0)
		var ink := Color(0.82, 0.8, 0.74, shown) if i < _lines.size() - 1 else Color(0.5, 0.52, 0.52, shown)
		if _lines[i]:
			_page.draw_string(FONT, Vector2(0, y).round(), _lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 10 * big, ink)
			y += 18.0 * big
		else:
			y += 9.0 * big
