class_name Cracks
extends Node2D
## Broken glass over a picture: cracks that run out from where it was hit.

var over := Vector2(40, 40)


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func _draw() -> void:
	var hit := (over * Vector2(0.55, 0.42)).floor()
	for i in 9:
		var way := Vector2.from_angle(i * TAU / 9.0 + 0.3 * sin(i * 5.0))
		var at := hit
		var far := minf(over.x, over.y) * (0.24 + 0.2 * absf(sin(i * 3.1)))
		var step := 0.0
		while step < far:
			at = hit + way * step + Vector2(sin(step * 0.4 + i), 0)
			if Rect2(Vector2(2, 2), over - Vector2(4, 4)).has_point(at):
				draw_rect(Rect2(at.floor(), Vector2.ONE), Color("c6d0d4") if i % 2 else Color("15171c"))
			step += 1.0
	draw_rect(Rect2(hit - Vector2(2, 2), Vector2(5, 4)), Color("15171c"))
