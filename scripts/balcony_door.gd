class_name BalconyDoor
extends Interactable
## The sliding glass door. This node sits at the middle of its foot.

const SECONDS := 0.45

@export var blinds: NodePath
## Pins in the lock that somebody outside has to pick. From inside it always opens. 0 for none.
@export var pins := 0

## 0 closed, 1 open.
var amount := 0.0
var is_open := false
## Opened once, from either side, it stays unlocked.
var opened := false
var locked: bool:
	get:
		return pins > 0 and not opened
## Its glass is gone.
var broken := false
var _lock: Lock


func _init() -> void:
	grab = Vector2(44, 80)


## What E does on the balcony.
func prompt_outside() -> String:
	if not locked:
		return "Go in"
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	game = game if game else Engine.get_main_loop().get_first_node_in_group("game") as Game
	return "Pick the lock" if game.inventory.has("lockpick") else "Break the glass"


## `at` is where the lock is on the balcony.
func lock_outside(at: Vector2) -> Lock:
	if _lock == null:
		_lock = Lock.new(pins, at, func() -> void: opened = true)
		_lock.needs = 1 # nobody should be stuck out there
	return _lock


func shatter() -> void:
	broken = true
	opened = true


## Already open when the room comes into view.
func slide_open() -> void:
	is_open = true
	amount = 1.0
	_blinds().amount = 1.0
	queue_redraw()


func is_way_through() -> bool:
	return true


func prompt() -> String:
	return "Go out"


func use(game: Game) -> void:
	opened = true
	game.go_out(self)


func second_prompt() -> String:
	return "Lower blinds" if _blinds().raised else "Raise blinds"


func second_use(_game: Game) -> void:
	_blinds().raised = not _blinds().raised


func _blinds() -> WindowBlinds:
	return get_node(blinds)


func _process(delta: float) -> void:
	_blinds().held_up = is_open
	var target := 1.0 if is_open else 0.0
	if amount != target:
		amount = move_toward(amount, target, delta / SECONDS)
		queue_redraw()


## The frame still stands, with splinters in it.
func _draw_broken(color: Color) -> void:
	for edge: Rect2 in [Rect2(0, -150, 55, 3), Rect2(0, -4, 55, 4), Rect2(0, -150, 3, 150), Rect2(52, -150, 3, 150)]:
		draw_rect(edge, color)
	for i in 12:
		var tall := 5 + posmod(i * 7, 13)
		draw_rect(Rect2(4 + i * 4, -4 - tall, 2, tall), Color("a9c4cc", 0.75))
		draw_rect(Rect2(6 + i * 4, -4 - tall / 2, 1, tall / 2), Color("79818a"))
		draw_rect(Rect2(4 + i * 4, -147, 2, tall / 2), Color("a9c4cc", 0.6))


func _draw() -> void:
	_panel(-55.0, Color("4e555f"))
	_panel(roundf(lerpf(0.0, -52.0, smoothstep(0.0, 1.0, amount))), Color("79818a"))


func _panel(x: float, color: Color) -> void:
	if broken and x == 0.0:
		_draw_broken(color)
		return
	for edge: Rect2 in [Rect2(x, -150, 55, 3), Rect2(x, -4, 55, 4), Rect2(x, -150, 3, 150), Rect2(x + 52, -150, 3, 150)]:
		draw_rect(edge, color)
	draw_rect(Rect2(x, -150, 1, 150), color.lightened(0.3))
	draw_rect(Rect2(x + 4, -78, 2, 14), Color("cdcfcd"))
	# two thin reflections on the glass
	for i in 14:
		draw_rect(Rect2(x + 34 - i, -130 + i * 3, 1, 3), color)
		if i > 4:
			draw_rect(Rect2(x + 41 - i, -130 + i * 3, 1, 3), color)
