class_name RadioButton
extends Control
## The small button beside the minimap for the radio of the survivor (`game.radio_button`). It is only there while they carry
## one that is on, says where it is tuned to, and lights up when a voice comes out of it. A click shows RadioPanel.

const WIDE := 56.0
const TALL := 14.0
## Below the buttons for testing, which have the first row beside the map. Without the map it is right of those.
const BESIDE_MAP := Vector2(Minimap.AT.x + Minimap.WIDE + 6.0, 22)
const ALONE := Vector2(92, 4)
const SPEAKS := Color("9fd3b4")
## Seconds that it stays lit.
const LIT_FOR := 4.0

var _game: Game
var _lit := 0.0
var _seen := {}
var _holds := false


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func is_offered() -> bool:
	return not (_game.computer.visible or _game.menu.visible or _game.is_at_start() or _game.watching_someone() or _game._is_looking_after_things() or _game.console.is_open()) and not _game.handsets.running().is_empty()


## In the window.
func box() -> Rect2:
	var zoom := BagScreen.zoom_for(_game.size)
	return Rect2((BESIDE_MAP if Minimap.is_on() else ALONE) * zoom, Vector2(WIDE, TALL) * zoom)


func _process(delta: float) -> void:
	visible = is_offered()
	if not visible:
		return
	_lit = maxf(0.0, _lit - delta)
	var said: Array = _game.handsets.log.get(Handsets.mhz(_game.handsets.first()), [])
	var newest: Dictionary = said[-1] if said else {}
	if not is_same(newest, _seen):
		_seen = newest
		_lit = LIT_FOR if newest and not newest.mine and newest.at > _game.traces.now() - 0.1 else 0.0
	scale = Vector2.ONE * BagScreen.zoom_for(_game.size)
	position = box().position
	queue_redraw()


func press() -> void:
	var open := RadioPanel.current(_game)
	if open:
		open.close()
	else:
		_game.handsets.press()


func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _holds and not click.pressed: # the game acts on letting go too
		_holds = false
		get_viewport().set_input_as_handled()
	elif click.pressed and visible and box().has_point(click.position):
		_holds = true
		get_viewport().set_input_as_handled()
		press()


func _draw() -> void:
	var on_it := box().has_point(_game._mouse)
	var ink: Color = SPEAKS if _lit > 0.0 else BagScreen.INK if on_it else BagScreen.DIM
	var all := Rect2(0, 0, WIDE, TALL)
	draw_rect(all, Color(BagScreen.FILL, 1.0 if on_it or _lit > 0.0 else 0.6))
	draw_rect(all, ink if on_it or _lit > 0.0 else BagScreen.LINE, false, 1.0)
	draw_rect(Rect2(5, 5, 5, 7), ink) # a small radio with its antenna
	draw_rect(Rect2(5, 2, 1, 3), ink)
	draw_rect(Rect2(6, 6, 3, 2), Color("14181b"))
	var words := "Scan" if _game.handsets.scans else Handsets.mhz(_game.handsets.first())
	draw_string(BagScreen.FONT, Vector2(14, 10), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)
