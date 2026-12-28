class_name StartWork
extends Handwork
## Getting a helicopter going that belongs to somebody else: three switches up, one after another, then hold the starter
## until the blades turn. Pilots know which one is first. Everybody else tries.

const NAMES := ["BATT", "FUEL", "IGN"]
const SWITCHES := [Vector2(26, 34), Vector2(56, 34), Vector2(86, 34)]
const STARTER := Vector2(116, 74)
const DIAL := Vector2(40, 76)
const STARTS := 4.5
const GREEN := Color("6fae72")
const AMBER := Color("c99a4a")

## They have done it a thousand times.
var knows := false
var _up := [false, false, false]
## The order that works. Somebody who does not know it finds out.
var _order := [0, 1, 2]
var _next := 0
var _turns := 0.0
var _held := false


func _begin() -> void:
	if not knows:
		_order.shuffle()
	hint = "Switches, then the starter" if knows else "Some order it has to be"


func _work(delta: float) -> void:
	_held = false
	if just_gripped:
		for i in SWITCHES.size():
			if not _up[i] and Rect2(SWITCHES[i] - Vector2(9, 14), Vector2(18, 28)).has_point(hand):
				_flip(i)
	if grips and hand.distance_to(STARTER) < 15.0:
		_spin(delta)
	elif _turns < 1.0:
		_turns = maxf(0.0, _turns - delta * 0.4)


func _slowly(delta: float) -> void:
	_held = false
	if _next < 3:
		if fmod(_time, 0.9) < delta:
			_flip(_order[_next])
	else:
		_spin(delta)


func _flip(which: int) -> void:
	sound("switch", 0.5, 0.05)
	if _order[_next] == which:
		_up[which] = true
		_next += 1
		hint = "Hold the starter" if _next == 3 else "That one was right"
	else:
		_up = [false, false, false]
		_next = 0
		hint = "Everything goes dark again"


func _spin(delta: float) -> void:
	_held = true
	if _next < 3:
		hint = "Nothing. A switch is missing"
		return
	hint = "Hold it"
	if _turns == 0.0:
		sound("cord", 0.6, 0.6)
	_turns = minf(1.0, _turns + delta / STARTS)
	if _turns >= 1.0:
		finish()


func _paint() -> void:
	block(Rect2(6, 10, 128, 88), Color("2a2f35"))
	block(Rect2(6, 10, 128, 1), Color("454c54"))
	for i in SWITCHES.size():
		var at: Vector2 = SWITCHES[i]
		block(Rect2(at - Vector2(8, 13), Vector2(16, 26)), Color("1b1f24"))
		block(Rect2(at + Vector2(-3, -11 if _up[i] else 1), Vector2(6, 11)), Color("b9bfc4"))
		block(Rect2(at + Vector2(-3, -11 if _up[i] else 11), Vector2(6, 1)), Color("dfe3e6"))
		block(Rect2(at + Vector2(-2, 17), Vector2(4, 3)), GREEN if _up[i] else Color("3b4148"))
		var wide := BagScreen.FONT.get_string_size(NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(BagScreen.FONT, at + Vector2(-roundf(wide / 2.0), 30), NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.DIM, _light))
	block(Rect2(STARTER - Vector2(12, 12), Vector2(24, 24)), Color("1b1f24"))
	block(Rect2(STARTER - Vector2(9, 9 - (2 if _held else 0)), Vector2(18, 18)), Color("8a3a34") if not _held else Color("a34a42"))
	block(Rect2(DIAL - Vector2(22, 3), Vector2(72, 7)), Color("15181c")) # how fast the blades turn
	block(Rect2(DIAL - Vector2(21, 2), Vector2(roundf(70 * _turns), 5)), AMBER if _turns < 0.9 else GREEN)
