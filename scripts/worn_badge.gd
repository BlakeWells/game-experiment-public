class_name WornBadge
extends Node2D
## The survivor's badge where it is worn, on the chest. See Holding.is_colleague for who knows what it means.

const GOLD := Color("c4a34c")
const SHINE := Color("efdc9c")
const SHADE := Color("7d6630")


func _init() -> void:
	visibility_layer = PixelRenderer.ART


## Once in every frame.
func update(game: Game) -> void:
	var survivor := game.survivor
	visible = game.alife.holding.wears_badge() and not survivor.is_hidden()
	if visible:
		position = (survivor.shoulder() + Vector2(survivor.body_side() * 4.0, 9.0)).round()


func _draw() -> void:
	draw_rect(Rect2(-2, -2, 4, 4), GOLD)
	draw_rect(Rect2(-1, 2, 2, 1), SHADE)
	draw_rect(Rect2(1, -1, 1, 3), SHADE)
	draw_rect(Rect2(-2, -2, 2, 1), SHINE)
