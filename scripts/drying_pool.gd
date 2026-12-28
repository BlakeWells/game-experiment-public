class_name DryingPool
extends Sprite2D
## Blood on the floor that was there when the game began. Within some hours it turns dark and dull, like every trail.

const DRIES_IN := 4.0
const DRY := Color(0.5, 0.42, 0.4)
## The hour the first day begins at.
const FROM := 7.0


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game:
		var hours := (game.clock.day - 1) * 24.0 + game.clock.hour - FROM
		modulate = Color.WHITE.lerp(DRY, clampf(hours / DRIES_IN, 0.0, 1.0))
