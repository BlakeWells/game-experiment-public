class_name ActionSpot
extends Interactable
## Where the survivor walks to for something picked from the list of Actions. Gone once it is done or given up.

var doing := Callable()


func _init() -> void:
	by_mouse_only = true
	grab = Vector2.ZERO


func prompt() -> String:
	return ""


func use(_game: Game) -> void:
	remove_from_group("interactables")
	queue_free()
	doing.call()
