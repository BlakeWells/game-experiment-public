class_name CloseUp
extends Control
## Something small held or looked at up close, beside the survivor, while the game goes on. Esc, E or walking
## off puts it away. Extend it, set `extent`, and override `_draw`, `clicked` and `key`.

## Its size in pixels of the drawing.
var extent := Vector2(100, 100)
var game: Game
## Where the thing is in the room.
var spot := Vector2.ZERO
var pointer := Vector2.ZERO
## Shown on a balcony, where the survivor stands and looks out all the time.
var is_outside := false
var _where: Level
var _leaving := false


## False when the survivor is busy, or something is shown already.
static func can_open(for_game: Game) -> bool:
	return for_game.survivor.is_free() and _is_alone(for_game)


static func _is_alone(for_game: Game) -> bool:
	return not for_game.get_children().any(func(node: Node) -> bool: return node is CloseUp and not node._leaving)


func show_for(new_game: Game, at: Vector2) -> void:
	game = new_game
	spot = at
	_where = game.level
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(self)
	game.move_child(self, game.fade.get_index())
	_place()


func clicked(_at: Vector2) -> void:
	pass


## The left button, let go again.
func released(_at: Vector2) -> void:
	pass


## The right button, down or up again.
func right_clicked(_at: Vector2, _down: bool) -> void:
	pass


## True when it did something with the key.
func key(_code: Key) -> bool:
	return false


func close() -> void:
	_leaving = true
	queue_free()


func _process(_delta: float) -> void:
	if _leaving:
		return
	if game.survivor.direction != 0.0 or game.is_seized() or (game._is_looking_after_things() or game._travelling if is_outside else game.is_busy_elsewhere()) or game.level != _where:
		close()
		return
	_place()
	queue_redraw()


## Beside the survivor, on the side of the thing.
func _place() -> void:
	var zoom := BagScreen.zoom_for(game.size)
	scale = Vector2.ONE * zoom
	var body := game.screen.to_screen(game.survivor.position + Vector2(0, -30))
	var side := 1.0 if body.x < game.size.x / 2.0 else -1.0
	var beside := body + Vector2(26.0 if side > 0.0 else -26.0 - extent.x, -extent.y / 2.0) * zoom
	position = beside.clamp(Vector2(8, 8) * zoom, game.size - (extent + Vector2(8, 8)) * zoom).round()
	pointer = (game._mouse - position) / zoom


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var at: Vector2 = ((event as InputEventMouseButton).position - position) / scale
			if event.pressed:
				clicked(at)
			else:
				released(at)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			right_clicked(((event as InputEventMouseButton).position - position) / scale, event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and not event.is_echo():
		var code: Key = event.physical_keycode
		if event.pressed and key(code):
			get_viewport().set_input_as_handled()
		elif code in [KEY_E, KEY_ESCAPE, KEY_R, KEY_X]:
			get_viewport().set_input_as_handled()
			if event.pressed and code in [KEY_E, KEY_ESCAPE]:
				close()


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
