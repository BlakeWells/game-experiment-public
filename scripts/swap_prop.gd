class_name SwapProp
extends Interactable
## A prop with an open and a closed picture, such as a fridge. A light can come on while it is open.

@export var what := "fridge"
@export var closed: NodePath
@export var opened: NodePath
@export var light: NodePath
## Said when it is opened.
@export var line := ""

var is_open := false


func _ready() -> void:
	_show()


func prompt() -> String:
	return "Close" if is_open else "Open"


func use(game: Game) -> void:
	is_open = not is_open
	_show()
	if is_open and line != "":
		game.say(line)


func searchable() -> Stash:
	return super() if is_open else null


func _show() -> void:
	(get_node(closed) as CanvasItem).visible = not is_open
	(get_node(opened) as CanvasItem).visible = is_open
	if light:
		(get_node(light) as PixelLight).switched_on = is_open
