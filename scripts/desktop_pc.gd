class_name DesktopPc
extends Laptop
## A computer that stays where it is: a monitor on a desk. It has no battery, so it runs only while its floor has power. What is
## on it works as on a laptop. This node is the middle of the screen.

const BACK := Color("35505a")
const ROWS := Color("86b4b3")
const OFF := Color("0d0f13")

## Whether it draws a monitor and a small tower of its own. Otherwise the picture of the desk has them already.
@export var own_look := true
## The screen, without its frame.
@export var screen_size := Vector2(24, 15)

var _was_lit := true


func _init() -> void:
	super()
	needs_power = true


func _ready() -> void:
	needs_power = true
	grab = screen_size / 2.0 + Vector2(4, 4)
	glow.position = Vector2.ZERO
	glow.reach = 24.0 + screen_size.x / 2.0
	super()


func _show_lit() -> void:
	var box := _box()
	var dots := [[box, BACK]]
	for i in int((box.size.y - 5.0) / 4.0):
		dots.append([Rect2(box.position + Vector2(3, 3 + i * 4), Vector2(roundf((box.size.x - 6.0) * [0.6, 0.85, 0.4, 0.7][i % 4]), 1)), ROWS])
	_lit.put(dots)


func _box() -> Rect2:
	return Rect2((-screen_size / 2.0).floor(), screen_size)


func prompt() -> String:
	return "Use the computer"


func seen_as() -> String:
	return owner_name + "'s computer"


func _process(delta: float) -> void:
	super(delta)
	var is_lit := glow.current_energy() > 0.02
	if is_lit != _was_lit:
		_was_lit = is_lit
		queue_redraw()


func _draw() -> void:
	var box := _box()
	if own_look:
		var foot := box.end.y + 7.0
		draw_rect(box.grow(2), Color("23272e"))
		draw_rect(Rect2(box.position - Vector2(2, 2), Vector2(box.size.x + 4.0, 1)), Color("4e555f"))
		draw_rect(Rect2(-2, box.end.y + 2.0, 4, 4), Color("2c3038"))
		draw_rect(Rect2(-7, foot - 1.0, 14, 1), Color("3a4149"))
		var tower := Rect2(box.end.x + 6.0, foot - 20.0, 9, 20)
		draw_rect(tower, Color("23272e"))
		draw_rect(Rect2(tower.position, Vector2(tower.size.x, 1)), Color("4e555f"))
		draw_rect(Rect2(tower.position + Vector2(2, 4), Vector2(5, 1)), Color("3a4149"))
		draw_rect(Rect2(tower.position + Vector2(6, 16), Vector2(1, 1)), Color("86b4b3") if _was_lit else Color("3a4149"))
	if own_look or not _was_lit:
		draw_rect(box, OFF)
