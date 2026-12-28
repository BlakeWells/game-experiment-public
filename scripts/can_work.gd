class_name CanWork
extends Handwork
## Opening a can: the opener sits on the rim and has to go round once, clockwise and not too fast. Then the lid comes off.

const MIDDLE := Vector2(66, 50)
const RIM := 34.0
const NEAR := 17.0
const SAFE := 0.85

var round_it := 0.0
var _holds := false
var _heard := 0.0
var _lid := Vector2.ZERO


func _begin() -> void:
	hint = "Hold it, turn right"


func _spot() -> Vector2:
	return MIDDLE + Vector2.from_angle(round_it * TAU - PI / 2.0) * RIM


func _work(delta: float) -> void:
	if not grips:
		_holds = false
		_speed = 0.0
		return
	if round_it >= 1.0:
		if hand.distance_to(MIDDLE + _lid) < RIM + 10.0:
			_lid += moved
		_lift()
		return
	if just_gripped:
		_holds = hand.distance_to(_spot() + Vector2(10, 6)) < NEAR + 8.0
	if not _holds:
		return
	var turn := went_round(MIDDLE, delta)
	if speed() > SAFE or hand.distance_to(_spot()) > 46.0:
		_holds = false
		grips = false
		round_it = maxf(round_it - 0.07, 0.0)
		sound("pin_slips", 0.7, 0.3)
		hint = "Slower"
		return
	_cut(turn)


func _slowly(delta: float) -> void:
	if round_it < 1.0:
		_cut(delta * 0.3)
	else:
		_lid += Vector2(1, -0.4) * delta * 60.0
		_lift()


func _cut(turn: float) -> void:
	_heard += maxf(turn, 0.0)
	round_it = clampf(round_it + turn, 0.0, 1.0)
	if _heard > 0.09:
		_heard = 0.0
		sound("screw", 0.25, 0.08)
	if round_it >= 1.0:
		hint = "Take the lid off"
		sound("pin_sets", 0.6, 0.1)


func _lift() -> void:
	if _lid.length() > 30.0:
		sound("lands", 0.35, 0.12)
		finish()


func _paint() -> void:
	picture("can_open" if round_it >= 1.0 else "can_top", MIDDLE - Vector2(39, 39))
	if round_it >= 1.0:
		if _finished < 0.0:
			picture("can_lid", MIDDLE - Vector2(33, 33) + _lid)
		return
	for i in int(round_it * 190.0): # where it is cut
		block(Rect2(MIDDLE + Vector2.from_angle(TAU * i / 190.0 - PI / 2.0) * RIM, Vector2(2, 2)), Color("24282c"))
	picture("opener", _spot() - Vector2(7, 7))
