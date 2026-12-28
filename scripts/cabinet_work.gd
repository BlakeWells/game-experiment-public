class_name CabinetWork
extends Handwork
## Putting a torn cabinet right: every cable on the left goes to the clamp of its own colour on the right, then the main breaker
## goes up. Pull a cable over with the mouse and let go on its clamp. On a wrong one it sparks, and that is heard.

const COLORS := [Color("b0563f"), Color("c9a24a"), Color("5f8fa8"), Color("9ea4a8")]
const TOP := 26.0
const APART := 17.0
const LEFT := 16.0
const RIGHT := 92.0
const BREAKER := Rect2(112, 34, 16, 34)
const NEAR := 10.0
## Seconds for one cable with the key.
const SLOW := 1.6
const HEARD := 0.15
const SPARKED := 0.55

## Which colour each clamp has, from the top.
var _clamps := [0, 1, 2, 3]
var _done := [false, false, false, false]
var _pulls := -1
var _for := 0.0
var _up := false


func _begin() -> void:
	_clamps.shuffle()
	hint = "Each cable to its colour"


func _work(_delta: float) -> void:
	if just_gripped:
		if _is_wired():
			if BREAKER.grow(4.0).has_point(hand):
				_throw()
			return
		for i in COLORS.size():
			if not _done[i] and absf(hand.y - _y(i)) < APART / 2.0 and hand.x < LEFT + 26.0:
				_pulls = i
	if _pulls >= 0 and not grips:
		for k in COLORS.size():
			if hand.distance_to(Vector2(RIGHT, _y(k))) < NEAR:
				_put(_pulls, k)
				break
		_pulls = -1


func _slowly(delta: float) -> void:
	_pulls = -1
	_for += delta
	if _for < SLOW:
		return
	_for = 0.0
	if _is_wired():
		_throw()
	else:
		var i := _done.find(false)
		_put(i, _clamps.find(i))


func _put(cable: int, clamp_at: int) -> void:
	if _clamps[clamp_at] != cable:
		hint = "Wrong one"
		sound("plug_out", 0.4, SPARKED)
		return
	_done[cable] = true
	sound("pin_sets", 0.5, HEARD)
	hint = "Now the breaker" if _is_wired() else "Each cable to its colour"


func _is_wired() -> bool:
	return not false in _done


func _throw() -> void:
	if _up:
		return
	_up = true
	sound("switch", 0.8, SPARKED)
	finish()


static func _y(i: int) -> float:
	return TOP + i * APART


func _paint() -> void:
	block(Rect2(6, 10, 128, 88), Color("2a2f35"))
	block(Rect2(6, 10, 128, 1), Color("454c54"))
	for i in COLORS.size():
		block(Rect2(LEFT - 8, _y(i) - 3, 10, 7), Color("1b1f24"))
		block(Rect2(RIGHT - 4, _y(i) - 4, 12, 9), Color("1b1f24"))
		block(Rect2(RIGHT + 4, _y(i) - 3, 3, 7), COLORS[_clamps[i]])
	for i in COLORS.size():
		var from := Vector2(LEFT, _y(i))
		var to := from + Vector2(14, 3)
		if _done[i]:
			to = Vector2(RIGHT, _y(_clamps.find(i)))
		elif i == _pulls:
			to = hand.clamp(Vector2(10, 14), Vector2(130, 94))
		stroke(from, to, COLORS[i], 2.0)
		block(Rect2(to - Vector2(1, 1), Vector2(3, 3)), Color("c08a3e"))
	block(BREAKER, Color("1b1f24"))
	block(Rect2(BREAKER.position + Vector2(3, 3 if _up else 17), Vector2(10, 14)), Color("6fae72") if _up else Color("8a3a34"))
