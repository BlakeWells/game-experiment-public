class_name Fitting
extends Interactable
## A piece of furniture that can be carried away or taken apart: see Hauling. Only the mouse finds it.

var sprite: Sprite2D
## The name of its picture.
var id := ""


func _init() -> void:
	by_mouse_only = true


func prompt() -> String:
	return "Carry the " + Hauling.CARRY[id][0] if Hauling.CARRY.has(id) else "Take it apart"


func seen_as() -> String:
	return (Hauling.CARRY[id][0] as String).capitalize() if Hauling.CARRY.has(id) else "Furniture. Wood."


func use(game: Game) -> void:
	if Hauling.CARRY.has(id):
		game.hauling.pick_up(self)
	else:
		game.hauling.take_apart(self)


func shake() -> void:
	var tween := create_tween()
	for x: float in [2.0, -1.0, 0.0]:
		tween.tween_property(sprite, "offset:x", x, 0.05)
