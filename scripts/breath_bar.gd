class_name BreathBar
extends Control
## A thin line above the survivor that shows how much breath is left. Gone when rested.

const WIDTH := 34.0

var _left := 1.0
var _winded := false


## `at` is the point on screen above the survivor's head.
func show_breath(survivor: Survivor, at: Vector2, zoom: float) -> void:
	visible = survivor.breath < 1.0
	_left = survivor.breath
	_winded = survivor.winded
	position = (at - Vector2(WIDTH / 2.0, 0) * zoom).round()
	scale = Vector2.ONE * zoom
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, WIDTH, 2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(0, 0, roundf(WIDTH * _left), 2), Color("a8483c") if _winded or _left < 0.25 else Color("c9d3d6"))
