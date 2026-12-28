class_name SlitWindow
extends Interactable
## The narrow window high up in a bathroom. Frosted while it is shut. Tilted open it lets in twice the daylight, and
## the cold with it.

const GLASS := Rect2(-22, -10, 44, 20)
const SHUT_LETS := 0.3
## Degrees that the air from outside takes from the room, at most.
const COOLS := -5.0

@export var window: NodePath
@export var is_open := false

var amount := 0.0

@onready var _light: WindowLight = get_node(window)


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	grab = Vector2(26, 14)
	reach = 24.0


func _ready() -> void:
	amount = 1.0 if is_open else 0.0


func prompt() -> String:
	return "Shut the window" if is_open else "Tilt the window open"


func seen_as() -> String:
	return "A narrow window"


## The toilet below it is nearer to the hands.
func distance_from(x: float) -> float:
	return super(x) + 6.0


func use(game: Game) -> void:
	is_open = not is_open
	game.sounds.play("switch", game, global_position.x, 0.4)
	game.be_heard(game.survivor.position, 0.1)


func _process(delta: float) -> void:
	amount = move_toward(amount, 1.0 if is_open else 0.0, delta / 0.5)
	_light.open = lerpf(SHUT_LETS, 1.0, amount)
	queue_redraw()


## Shut, the frosted glass fills the frame. Open, it leans into the room and is only seen from its edge.
func _draw() -> void:
	var high := roundf(lerpf(GLASS.size.y, 5.0, amount))
	var from := Vector2(GLASS.position.x, GLASS.end.y - high)
	draw_rect(Rect2(from, Vector2(GLASS.size.x, high)), Color(0.62, 0.69, 0.72, lerpf(0.55, 0.8, amount)))
	for x in range(3, int(GLASS.size.x) - 3, 6):
		for y in range(2, int(high) - 1, 4):
			draw_rect(Rect2(from + Vector2(x + (y % 8) / 2.0, y), Vector2(2, 1)), Color(0.8, 0.86, 0.88, 0.35))
	draw_rect(Rect2(from, Vector2(GLASS.size.x, 1)), Color("aab0b4"))
	draw_rect(Rect2(from + Vector2(GLASS.size.x / 2.0 - 3.0, 0), Vector2(6, 2)), Color("d6d5cf"))
