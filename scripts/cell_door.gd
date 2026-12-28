class_name CellDoor
extends Gate
## The barred door of a holding cell of the police, seen from its edge. Light, looks and voices get through, people do not.
## Officers shut it with `lock_up` and let somebody out with `open_up`. Whoever is forgotten in there can pick the lock, or
## kick at it for a long time, so a cell is never the end of a game. It does not hold the Mimic off for good, either.

## 1 or 2, as it says on the wall.
@export var number := 1


func _init() -> void:
	super()
	locked = false
	is_open = true
	pins = 4
	sturdy = 16
	doorway_top = 112.0
	add_to_group("cell_doors")


func _ready() -> void:
	super()
	lock.done = "The cell is open."


func lock_up() -> void:
	broken = false
	is_open = false
	locked = true
	_settle()


func open_up() -> void:
	locked = false
	is_open = true
	_settle()


## In a place that nobody sees, nothing moves by itself.
func _settle() -> void:
	if not is_inside_tree():
		amount = 1.0 if is_open else 0.0
	queue_redraw()


## Whether somebody at `x` stands on the side of the cell.
func holds(x: float) -> bool:
	return x < position.x if number == 1 else x > position.x + wall_width


func what() -> String:
	return "Cell %d" % number


func try_it() -> String:
	return "Try the cell door"


func stops_mimics() -> bool:
	return false
