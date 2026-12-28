class_name PryWork
extends Handwork
## Steel straps over the edge of a door, or battens on plywood: hook the crowbar under one and pull down, until it tears off. Every one is loud.

const STRAPS := [14.0, 36.0, 58.0, 80.0]
const EDGE_X := 74.0
## How near the hand has to be to get under a strap, and how far a pull goes.
const NEAR := 9.0
const PULL := 46.0
## A strap gives this much of itself in a second at the most.
const GIVES := 0.8
const SPRINGS_BACK := 0.5
const HEARD := 0.55

## How far each has come off. Belongs to the door, so that those that are off stay off.
var off := []
## Wooden battens over plywood instead of steel over a door.
var wooden := false
var _on := -1
var _from := 0.0
var _creaks := 0.0


func _begin() -> void:
	hint = _asks()


func _asks() -> String:
	return "Hook it under a board, pull down" if wooden else "Hook it under a strap, pull down"


func _next() -> int:
	return off.find_custom(func(much: float) -> bool: return much < 1.0)


func _work(delta: float) -> void:
	if just_gripped:
		for i in STRAPS.size():
			if off[i] < 1.0 and absf(hand.y - STRAPS[i]) < NEAR and absf(hand.x - EDGE_X) < 40.0:
				_on = i
				_from = hand.y
	if not grips or _on < 0:
		_let_go(delta)
		return
	_pull(clampf((hand.y - _from) / PULL, 0.0, 1.0), delta)


func _slowly(delta: float) -> void:
	_on = _next()
	_pull(1.0, delta * 0.4)


func _pull(far: float, delta: float) -> void:
	if _on < 0 or off[_on] >= 1.0:
		return
	hint = "Further" if far < 1.0 else "It gives"
	var before: float = off[_on]
	off[_on] = move_toward(off[_on], far, GIVES * delta)
	_creaks += absf(off[_on] - before)
	if _creaks > 0.34:
		_creaks = 0.0
		sound("grate", 0.25, 0.1)
	if off[_on] >= 0.99:
		off[_on] = 1.0
		_on = -1
		sound("vent_breaks", 0.55, HEARD)
		game.noise_meter.add(HEARD)
		if _next() < 0:
			finish()
		else:
			hint = "The next one"


func _let_go(delta: float) -> void:
	_on = -1
	for i in off.size():
		if off[i] < 1.0:
			off[i] = move_toward(off[i], 0.0, SPRINGS_BACK * delta)
	hint = _asks() if _next() >= 0 else ""


func _paint() -> void:
	_paint_behind()
	_paint_straps()
	_paint_bar()


func _paint_behind() -> void:
	block(Rect2(6, 6, EDGE_X - 6, 90), Color("8e6c4a") if wooden else Color("59626b")) # the door, or the plywood
	block(Rect2(6, 6, EDGE_X - 6, 1), Color("b08a62") if wooden else Color("7b848b"))
	block(Rect2(EDGE_X, 6, 4, 90), Color("14161a"))
	block(Rect2(EDGE_X + 4, 6, 56, 90), Color("6f7476")) # the wall
	block(Rect2(EDGE_X + 4, 6, 2, 90), Color("8b9390"))


func _paint_straps() -> void:
	for i in STRAPS.size():
		var y: float = STRAPS[i]
		if off[i] >= 1.0: # torn holes
			block(Rect2(EDGE_X + 22, y - 1, 3, 3), Color("23272e"))
			block(Rect2(EDGE_X + 24, y + 2, 1, 5), Color("6d4a34"))
			continue
		var bends: float = off[i] * 9.0
		for part in 8:
			var x := 40.0 + part * 9.0
			var lift := roundf(bends * smoothstep(0.0, 5.0, part))
			block(Rect2(x, y - 4 - lift, 9, 8), Color("a3765a") if wooden else Color("7e8886"))
			block(Rect2(x, y - 4 - lift, 9, 1), Color("c49a78") if wooden else Color("a9afb1"))
			block(Rect2(x, y + 3 - lift, 9, 1), Color("6d4a36") if wooden else Color("4b5157"))
		block(Rect2(44, y - 2, 4, 4), Color("a98a5e"))
		block(Rect2(EDGE_X + 21, y - 2 - bends, 4, 4), Color("a98a5e"))


func _paint_bar() -> void:
	var tip := hand + Vector2(-14, 0)
	var end := hand + Vector2(26, 14)
	if _on >= 0:
		var y: float = STRAPS[_on]
		tip = Vector2(EDGE_X + 8, y + 4)
		end = Vector2(EDGE_X + 44, lerpf(y - 8.0, y + 26.0, off[_on]))
	stroke(tip, end, Color("6b2f28"), 5.0)
	stroke(tip + Vector2(0, -1), end + Vector2(0, -1), Color("9a4a3e"), 2.0)
	stroke(tip, tip + Vector2(-5, -3), Color("6b7577"), 3.0)
	block(Rect2(end - Vector2(4, 4), Vector2(12, 9)), Color("c69a7d")) # the fist round it
	block(Rect2(end - Vector2(4, 4), Vector2(12, 2)), Color("dcb493"))
	for k in 3:
		block(Rect2(end + Vector2(-1 + k * 3, -2), Vector2(1, 6)), Color("9c7359"))
