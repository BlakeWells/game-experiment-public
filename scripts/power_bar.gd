class_name PowerBar
extends Control
## Below the watch: how full the batteries of the flashlight and of night goggles are, and what the pocket radio picks up while it runs.

const WIDE := 26.0
const ROW := 11.0
const LOW := Color("c0603f")
const FULL := Color("9fb58a")
const TORCH := [Rect2(0, 3, 5, 3), Rect2(5, 2, 2, 5), Rect2(8, 4, 2, 1)]
const GOGGLES := [Rect2(0, 2, 4, 5), Rect2(5, 2, 4, 5), Rect2(4, 3, 1, 1)]
const RADIO := [Rect2(1, 3, 7, 5), Rect2(7, 0, 1, 3)]

var _charge := -1.0
var _on := false
var _goggles := -1.0
var _signal := -1.0
var _quiet := false


## How much room it takes, in its own pixels.
func tall() -> float:
	return (ROW if _charge >= 0.0 else 0.0) + (ROW if _goggles >= 0.0 else 0.0) + (ROW if _signal >= 0.0 else 0.0)


## `corner` is its upper right corner.
func show_power(game: Game, corner: Vector2, zoom: float) -> void:
	var light := game.pistol.gun() if game.pistol.hands.has_lamp() else game.light_at_hand()
	_charge = light.charge if light and (Flashlight.KINDS.has(light.id) or Guns.is_gun(light) or light.is_outfit()) else -1.0
	_on = game.flashlight.on
	_goggles = game.goggles.item(game).charge if game.goggles.is_on(game) else -1.0
	var radio := game.receiver.item(game)
	_signal = game.receiver.strength if radio and radio.runs else -1.0
	_quiet = radio != null and radio.quiet
	visible = tall() > 0.0 and not game.computer.visible
	scale = Vector2.ONE * zoom
	position = (corner - Vector2(64.0, 0) * zoom).round()
	queue_redraw()


func _draw() -> void:
	var y := 0.0
	if _charge >= 0.0:
		var color := LOW if _charge < Flashlight.LOW * 1.5 else FULL
		var ink := 0.9 if _on or _charge < Flashlight.LOW else 0.5
		_icon(TORCH, y, BagScreen.INK, ink)
		_bar(y, _charge, color, ink)
		_write("%d%%" % ceili(_charge * 100.0), y, ink)
		y += ROW
	if _goggles >= 0.0:
		_icon(GOGGLES, y, BagScreen.INK, 0.9)
		_bar(y, _goggles, LOW if _goggles < 0.15 else FULL, 0.9)
		_write("%d%%" % ceili(_goggles * 100.0), y, 0.9)
		y += ROW
	if _signal >= 0.0:
		_icon(RADIO, y, BagScreen.INK, 0.8)
		for i in 6: # like the bars of a phone, one after the other
			var tall_one := 2.0 + i
			var lit := _signal * 6.0 > i + 0.2
			draw_rect(Rect2(13.0 + i * 4.0, y + 8.0 - tall_one, 3, tall_one), Color((LOW if i >= 4 else FULL) if lit else BagScreen.LINE, 0.9 if lit else 0.4))
		_write("quiet" if _quiet else "loud", y, 0.55)


func _icon(parts: Array, y: float, color: Color, ink: float) -> void:
	for part: Rect2 in parts:
		draw_rect(Rect2(part.position + Vector2(0, y), part.size), Color(color, ink))


func _bar(y: float, part: float, color: Color, ink: float) -> void:
	draw_rect(Rect2(12, y + 1, WIDE, 7), Color(0, 0, 0, 0.45 * ink))
	draw_rect(Rect2(12, y + 1, WIDE, 7), Color(BagScreen.INK, 0.55 * ink), false, 1.0)
	draw_rect(Rect2(12 + WIDE, y + 3, 1, 3), Color(BagScreen.INK, 0.55 * ink))
	draw_rect(Rect2(14, y + 3, maxf(1.0, roundf((WIDE - 4.0) * part)), 3), Color(color, ink))


func _write(words: String, y: float, ink: float) -> void:
	for off: Vector2 in [Vector2.ONE, Vector2.ZERO]:
		draw_string(PlaceName.FONT, Vector2(41, y + 8) + off, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, ink * 0.7) if off == Vector2.ONE else Color(BagScreen.INK, ink))
