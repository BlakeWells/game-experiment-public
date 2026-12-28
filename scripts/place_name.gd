class_name PlaceName
extends Control
## Where the survivor is and how warm it feels, in small lines beside the watch. Faint, and clearer after arriving somewhere.

const FONT := preload("res://art/pixel_font.fnt")
const FAINT := 0.42
const CLEAR := 0.9
const STAYS := 4.0

var lines := PackedStringArray()
var ink := FAINT
var _where: Level
var _left := 0.0


## `corner` is its upper right corner.
func show_place(level: Level, air: String, shown: bool, corner: Vector2, zoom: float, delta: float) -> void:
	if level != _where or lines[0] != level.place_name: # all balconies are one place
		_where = level
		_left = STAYS
		lines = [level.place_name, "Floor %d" % level.floor_number if level.floor_number > 0 else ""]
	if lines.size() < 3 or lines[2] != air:
		lines.resize(3)
		lines[2] = air
	_left -= delta
	ink = move_toward(ink, CLEAR if _left > 0.0 else FAINT, delta * 1.2)
	visible = shown
	scale = Vector2.ONE * zoom
	position = corner.round()
	queue_redraw()


func _draw() -> void:
	for i in lines.size():
		var wide := ceilf(FONT.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
		for off: Vector2 in [Vector2.ONE, Vector2.ZERO]:
			draw_string(FONT, Vector2(-wide, 10.0 + i * 12.0) + off, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, ink * 0.7) if off == Vector2.ONE else Color(BagScreen.INK, ink))
