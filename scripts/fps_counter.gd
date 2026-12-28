class_name FpsCounter
extends Control
## How many pictures per second the computer really draws, faint in the lower left corner and over everything, the menu too. F3
## adds where the time goes, in thousandths of a second for each picture (see `Times`), and once more turns it off, as does
## `FPS counter` in the settings. Checks and films under dev/ do not have it, so that it is on none of their pictures.

const INK := Color("d9d6c6")
const FAINT := 0.6
## From the left and the lower edge, or the line of keys there.
const AT := Vector2(4, 3)
const TALL := 9.0

var words := ""
## Also where the time goes. Only until the game is closed.
var tells_more := false
var times: Times
var _game: Game
var _spot := Rect2()


func setup(game: Game) -> void:
	_game = game
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Hidden, shown, or shown with the times. Whether it is shown stays that way for the next time.
func switch() -> void:
	tells_more = Settings.fps and not tells_more
	Settings.fps = tells_more or not Settings.fps
	if times:
		times.stop()
		times = null
	if tells_more:
		times = Times.new(_game)
		add_child(times)
	if _game.saves:
		Settings.keep()


## Before anything else gets the key, so that it works on every screen.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_F3:
		switch()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	visible = Settings.fps and _game.saves
	var now := "%d FPS" % Engine.get_frames_per_second() # the engine counts anew once a second
	if times and Settings.fps:
		now += times.words
	var spot := place()
	if now != words or spot != _spot:
		words = now
		_spot = spot
		queue_redraw()


## Where the words are, in the pixels of the window.
func place() -> Rect2:
	var zoom := BagScreen.zoom_for(_game.size)
	var floor_at := _game.help.position.y if _game.help.visible else _game.size.y
	return Rect2(Vector2(AT.x * zoom, floor_at - (AT.y + TALL) * zoom), Vector2(Words.width(words), TALL) * zoom)


func _draw() -> void:
	var zoom := BagScreen.zoom_for(_game.size)
	draw_set_transform(place().position, 0.0, Vector2.ONE * zoom)
	draw_string(BagScreen.FONT, Vector2(1, 9), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, FAINT))
	draw_string(BagScreen.FONT, Vector2(0, 8), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK, FAINT))


## Where the time of a picture goes: what the game thinks about, handing the picture to the graphics card, and what that one
## draws, all as a mean over a second. When `game` is about as long as a picture takes, somebody or a panel thinks too much; when
## `graphics card` is, it is light, shaders and the size of the window. `worst` is the longest that the game took for one picture.
class Times:
	extends Node

	const EVERY := 1.0

	var words := "   measuring"
	var game := 0.0
	var worst := 0.0
	var drawing := 0.0
	var card := 0.0
	var _views: Array[RID] = []
	var _began := 0
	var _drew := 0
	var _from := 0
	var _sums := [0, 0, 0.0]
	var _longest := 0
	var _frames := 0


	func _init(of: Game) -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -2000 # before all others
		_views.append(of.get_viewport().get_viewport_rid())
		for view: SubViewport in of.screen.views():
			_views.append(view.get_viewport_rid())


	func _ready() -> void:
		for view in _views:
			RenderingServer.viewport_set_measure_render_time(view, true)
		RenderingServer.frame_pre_draw.connect(_draws)
		RenderingServer.frame_post_draw.connect(_has_drawn)
		_from = Time.get_ticks_usec()


	func stop() -> void:
		for view in _views:
			RenderingServer.viewport_set_measure_render_time(view, false)
		queue_free()


	func _process(_delta: float) -> void:
		_began = Time.get_ticks_usec()


	func _draws() -> void:
		_drew = Time.get_ticks_usec()
		if _began:
			_sums[0] += _drew - _began
			_longest = maxi(_longest, _drew - _began)


	func _has_drawn() -> void:
		var now := Time.get_ticks_usec()
		if _began == 0:
			return
		_sums[1] += now - _drew
		for view in _views:
			_sums[2] += RenderingServer.viewport_get_measured_render_time_gpu(view)
		_frames += 1
		if now - _from < EVERY * 1000000.0:
			return
		game = _sums[0] / 1000.0 / _frames
		drawing = _sums[1] / 1000.0 / _frames
		card = _sums[2] / _frames
		worst = _longest / 1000.0
		words = "   game %.0f ms, worst %.0f   drawing %.0f   graphics card %s" % [game, worst, drawing, "%.0f" % card if card > 0.0 else "?"]
		_sums = [0, 0, 0.0]
		_longest = 0
		_frames = 0
		_from = now
