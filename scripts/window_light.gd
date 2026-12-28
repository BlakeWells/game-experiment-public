class_name WindowLight
extends Node2D
## A window. Sunlight, dust and fire glow come through it on their own.

## Left and right edge of each pane of glass, measured from this node.
@export var panes: PackedVector2Array = [Vector2(111, 159), Vector2(162, 209)]

## How much light the blinds let in.
@export var open := 1.0
## True while lowered blinds cut the light into stripes.
var slats := false


func _enter_tree() -> void:
	add_to_group("window_lights")


func world_panes() -> PackedVector2Array:
	var moved := PackedVector2Array()
	for pane in panes:
		moved.append(pane + Vector2.ONE * global_position.x)
	return moved


## How far a spot in the room is from the glass, sideways.
func away_from(x: float) -> float:
	var all := span()
	return maxf(maxf(all.x - x, x - all.y), 0.0)


## Left and right edge of the whole window.
func span() -> Vector2:
	var all := world_panes()
	return Vector2(all[0].x, all[-1].y)
