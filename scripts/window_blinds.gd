class_name WindowBlinds
extends Interactable
## Blinds in front of a window. They start lowered and let only thin stripes of light through,
## so a room without lamps on stays dark by day too.

## Share of the daylight that gets past lowered blinds.
const LETS_THROUGH := 0.16

@export var window: NodePath
@export var raised := false:
	set(to):
		if raised != to:
			Brightness.stir()
		raised = to
@export var glass_top := 139.0
@export var glass_bottom := 229.0

## Held aside for a moment, for the balcony door.
var held_up := false
var amount := 0.0

@onready var _window: WindowLight = get_node(window)


func _ready() -> void:
	amount = 1.0 if raised else 0.0


func _process(delta: float) -> void:
	amount = move_toward(amount, 1.0 if raised or held_up else 0.0, delta / 0.6)
	_window.open = lets_in()
	_window.slats = amount < 0.5
	queue_redraw()


## How much light they let in right now, also in a place that is not on the screen.
func lets_in() -> float:
	return lerpf(LETS_THROUGH, 1.0, amount if is_inside_tree() else float(raised))


func prompt() -> String:
	return "Lower" if raised else "Raise"


## Somebody else pulls them up or lets them down, seen or not.
func set_to(game: Game, up: bool) -> void:
	raised = up
	if not is_inside_tree():
		amount = float(up)
	game.sounds.play_from((get_parent() as Level).scene_file_path, "cloth", game, position.x, 0.3)


func use(_game: Game) -> void:
	raised = not raised


func _draw() -> void:
	var glass := _window.span()
	var left := glass.x - global_position.x
	var top := glass_top - global_position.y
	var length := lerpf(glass_bottom - glass_top, 10.0, amount)
	var step := lerpf(4.0, 1.2, amount)
	var y := 0.0
	while y < length:
		draw_rect(Rect2(left, floorf(top + y), glass.y - glass.x, 3), Color("79818a"))
		draw_rect(Rect2(left, floorf(top + y), glass.y - glass.x, 1), Color("aab0b4"))
		y += step
	draw_rect(Rect2(left, floorf(top + length), glass.y - glass.x, 2), Color("cdcfcd"))
	draw_rect(Rect2(left + 6, top, 1, length + 14), Color("cdcfcd"))
