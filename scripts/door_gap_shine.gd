extends Node2D
## The bright strip under a door, with two dark gaps when somebody stands behind it.

@export var door_gap: NodePath

@onready var _light: PixelLight = get_node(door_gap)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var color := Color(1.0, 0.84, 0.55)
	var pieces := [Rect2(0, 0, 14, 3), Rect2(24, 0, 8, 3), Rect2(42, 0, 14, 3)]
	if not _light.someone_outside:
		pieces = [Rect2(0, 0, 56, 3)]
	for piece: Rect2 in pieces:
		draw_rect(piece, color)
