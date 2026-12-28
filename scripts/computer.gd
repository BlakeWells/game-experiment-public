class_name Computer
extends Control
## A computer screen up close, in front of the room: the one on the desk, or a laptop. Esc steps away from it.

signal closed

const BEZEL := 6
## How much an hour in front of a screen calms, on top of what is done there.
const SOOTHES := 0.05
## What a screen that is turned down still gives off.
const DARK := 0.4

var _glow: PixelLight
var _view := SubViewport.new()
var _picture := TextureRect.new()
var _desk := DesktopScreen.new()
## What shows right now: the desk computer or a laptop.
var _shown: DesktopScreen
## Where the mouse is in the window, from its own events.
var _mouse := Vector2.ZERO
## How bright the screen on the desk is when it is not turned down.
var _shines := -1.0


func _ready() -> void:
	_view.size = DesktopScreen.SIZE
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_view)
	_desk.game = get_parent() as Game
	_show(_desk)
	_picture.texture = _view.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_desk.shut_down.connect(func() -> void:
		_glow.switched_on = false
		close())
	_desk.brightness_changed.connect(_set_brightness)


func _set_brightness() -> void:
	_glow.energy = _shines * (DARK if _desk.desktop.is_dark else 1.0)


func _show(what: DesktopScreen) -> void:
	DeskDevices.add_cameras(what.desktop)
	if _shown == what:
		return
	if _shown:
		_view.remove_child(_shown)
	_shown = what
	_view.add_child(what)


func open(glow: PixelLight, clock: DayClock) -> void:
	_show(_desk)
	_glow = glow
	if _shines < 0.0:
		_shines = glow.energy
	_set_brightness()
	_desk.clock = clock
	if not glow.switched_on:
		glow.switched_on = true
		_desk.start_up()
	_mouse = get_local_mouse_position()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Another screen that lights up `glow`, such as a laptop's.
func open_other(other: DesktopScreen, glow: PixelLight, clock: DayClock) -> void:
	_show(other)
	_glow = glow
	other.clock = clock
	_mouse = get_local_mouse_position()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func close() -> void:
	visible = false
	_shown.on_left()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	closed.emit()


func _process(_delta: float) -> void:
	if not visible:
		return
	if _glow.current_energy() <= 0.0:
		if _shown == _desk:
			_glow.switched_on = false # the power went out, so it has to start again
		close()
		return
	var game := get_parent() as Game
	if game:
		game.needs.soothing = maxf(game.needs.soothing, SOOTHES)
	var window := get_viewport_rect().size
	var zoom := maxf(1.0, floorf(minf(window.x * 0.92 / DesktopScreen.SIZE.x, window.y * 0.92 / DesktopScreen.SIZE.y)))
	_picture.size = Vector2(DesktopScreen.SIZE) * zoom
	_picture.position = ((window - _picture.size) / 2.0).floor()
	_point()
	queue_redraw()


func _point() -> void:
	_shown.pointer = ((_mouse - _picture.position) / (_picture.size.x / DesktopScreen.SIZE.x)).floor()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	var zoom := _picture.size.x / DesktopScreen.SIZE.x
	draw_rect(Rect2(_picture.position, _picture.size).grow(BEZEL * zoom), Color("0b0c10"))
	draw_rect(Rect2(_picture.position, _picture.size).grow(zoom), Color("191c22"))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
	if event is InputEventKey and event.is_pressed():
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			close()
		else:
			_shown.key(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_point()
		_shown.click()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_shown.release()
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_point()
			_shown.wheel(-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		get_viewport().set_input_as_handled()
