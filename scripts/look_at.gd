class_name LookAt
extends Interactable
## Something to look at. The survivor says one line at a time, in order.

@export var verb := "Look"
@export var lines: PackedStringArray = []

var _next := 0
## All of it was said once.
var _is_heard := false


func prompt() -> String:
	return verb


func use(game: Game) -> void:
	game.say(lines[_next])
	_next = (_next + 1) % lines.size()
	_is_heard = _is_heard or _next == 0


func is_done() -> bool:
	return _is_heard
