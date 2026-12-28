class_name SheetRope
extends Node2D
## A rope of knotted sheets on the outside of a balcony: one that is tied to this railing, one that hangs down
## from the balcony above, or both. It sways in the wind, and more so with somebody on it.

## Where it hangs, clear of the railing.
const X := 363.0
const RAIL := Vector2(355, 243)
const KNOTS := 27
const TOP := -12
const FLOOR := 304
const CLOTH: Array[Color] = [Color("e9e3cd"), Color("c4c8c2"), Color("d2b8a4")]
const DARK := Color("6b7577")

var tied := false
var from_above := false
## How hard it swings, in pixels at the lowest point that shows.
var swing := 1.6
## How high somebody's hands are on it. Below them it hangs in front of the body.
var held := INF

var _time := 0.0
var _front := Node2D.new()


func _ready() -> void:
	visibility_layer = PixelRenderer.ART
	_front.visibility_layer = PixelRenderer.ART
	_front.z_index = 3
	_front.visible = false
	_front.draw.connect(func() -> void:
		if held < 400.0:
			_hang(int(held) + 5, FLOOR if from_above else 400, _front))
	add_child(_front)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	_front.visible = held < 400.0
	_front.queue_redraw()


## How far it is to one side at this height.
func sways(y: float) -> float:
	var from := RAIL.y if tied and y > RAIL.y else float(TOP) - 80.0
	return swing * sin(_time * 1.1) * clampf((y - from) / 240.0, 0.0, 1.0)


func _draw() -> void:
	if from_above:
		_hang(TOP, FLOOR)
	if tied:
		for i in 9: # over the rail and down
			_bit(RAIL.x + i, RAIL.y + (0.0 if i < 5 else i - 4.0), i, 3)
		draw_rect(Rect2(RAIL.x - 2, RAIL.y - 2, 5, 7), CLOTH[0])
		draw_rect(Rect2(RAIL.x - 2, RAIL.y + 1, 5, 1), DARK)
		_hang(int(RAIL.y) + 5, 400)


func _hang(top: int, bottom: int, on: Node2D = self) -> void:
	for y in range(top, bottom):
		var x := roundf(X + sways(y))
		var part := posmod(y, KNOTS)
		_bit(x - 1.0, y, y, 3, on)
		if part < 4:
			on.draw_rect(Rect2(x - 2, y, 5, 1), CLOTH[posmod(y / KNOTS, 3)] if part != 3 else DARK)


func _bit(x: float, y: float, along: int, wide: int, on: Node2D = self) -> void:
	var cloth := CLOTH[posmod(along / KNOTS, 3)]
	on.draw_rect(Rect2(x, y, wide, 1), cloth)
	on.draw_rect(Rect2(x + wide - 1, y, 1, 1), cloth.darkened(0.35))
	if posmod(along, 7) == 0:
		on.draw_rect(Rect2(x, y, 1, 1), DARK)
