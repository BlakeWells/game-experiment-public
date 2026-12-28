class_name ScrewWork
extends Handwork
## Taking the grille off a vent. What it is like depends on the tool: bare fingers wiggle the last screw of a loose
## one, a strip of metal slips easily and bends, a screwdriver wants steady turns, and the cordless one only has to be
## held in place while it whines. In the end the grille is pulled off by hand.

## `turns` for one screw, the turns in a second before it slips, and what can be heard. The motor takes `seconds`.
const TOOLS := {
	"": {wiggles = 9, heard = 0.05},
	"scrap_metal": {turns = 3.5, safe = 1.1, heard = 0.1, slips = 0.32},
	"screwdriver": {turns = 2.5, safe = 2.3, heard = 0.08, slips = 0.2},
	"power_driver": {seconds = 0.9, heard = 0.36},
}
const GRILLE := Vector2(16, 10)
const CORNERS := [Vector2(8, 8), Vector2(100, 8), Vector2(100, 72), Vector2(8, 72)]
const NEAR := 11.0
const PULLED := 24.0
## A screw drops away like this once it is out.
const FALLS := 150.0

var tool := ""
## How far out each screw is, from 0 to 1. The vent keeps this when one stops halfway.
var out: Array = [0.0, 0.0, 0.0, 0.0]
var _angles := [0.4, 1.1, 2.0, 2.7]
var _on := -1
var _side := 0.0
var _swung := 0.0
var _heard := 0.0
var _pull := Vector2.ZERO
var _drops: Array = []


func _begin() -> void:
	_tell()


func _tell() -> void:
	if _next() < 0:
		hint = "Pull it off"
	else:
		hint = {"": "Hold it, wiggle", "power_driver": "Hold it on the screw"}.get(tool, "Hold it, turn left")


func _next() -> int:
	for i in out.size():
		if out[i] < 1.0:
			return i
	return -1


func _center(i: int) -> Vector2:
	return GRILLE + CORNERS[i]


func _work(delta: float) -> void:
	if not grips:
		_on = -1
		_speed = 0.0
		_pull = _pull.lerp(Vector2.ZERO, 1.0 - exp(-delta * 10.0))
		return
	if _next() < 0:
		_pull += moved
		_come_off()
		return
	if just_gripped:
		for i in out.size():
			if out[i] < 1.0 and hand.distance_to(_center(i)) < NEAR:
				_on = i
	if _on < 0:
		return
	match tool:
		"": _wiggle()
		"power_driver":
			if hand.distance_to(_center(_on)) > NEAR:
				_slip()
			else:
				_drive(_on, delta / TOOLS.power_driver.seconds)
		_:
			if hand.distance_to(_center(_on)) > 40.0:
				_on = -1
				return
			var turn := went_round(_center(_on), delta)
			if speed() > TOOLS[tool].safe:
				_slip()
				return
			_drive(_on, -turn / TOOLS[tool].turns)


func _wiggle() -> void:
	_swung += moved.x
	if _side == 0.0 or signf(_swung) != _side and absf(_swung) > 9.0:
		_side = signf(_swung) if _swung != 0.0 else 1.0
		_swung = 0.0
		_drive(_on, 1.0 / TOOLS[""].wiggles)
	elif signf(_swung) == _side:
		_swung = 0.0


func _slowly(delta: float) -> void:
	_on = _next()
	if _on < 0:
		_pull += Vector2(0, delta * 40.0)
		_come_off()
	elif tool == "power_driver":
		_drive(_on, delta / TOOLS.power_driver.seconds)
	elif tool == "":
		_drive(_on, delta * 0.16)
	else:
		_drive(_on, delta * TOOLS[tool].safe * 0.55 / TOOLS[tool].turns)


func _drive(i: int, much: float) -> void:
	out[i] = clampf(out[i] + much, 0.0, 1.0)
	_angles[i] -= much * TAU * TOOLS[tool].get("turns", 6.0 if tool else 0.3)
	_heard += absf(much)
	if _heard > 0.3:
		_heard = 0.0
		sound("screw", 0.6 if tool == "power_driver" else 0.3, TOOLS[tool].heard)
	if out[i] >= 1.0:
		_on = -1
		_drops.append([_center(i), 0.0])
		sound("pin_sets", 0.6, 0.05)
		_tell()


func _slip() -> void:
	out[_on] = maxf(out[_on] - 0.12, 0.0)
	_on = -1
	_speed = 0.0
	grips = false
	sound("pin_slips", 0.8, TOOLS[tool].get("slips", 0.2))
	hint = "Slower"
	if tool == "scrap_metal":
		var strip := game.inventory.find(tool)
		strip.bent += 1
		if strip.bent >= Lockpick.MISTAKES:
			game.inventory.use_up(tool)
			game.say("It snapped off.")
			stop()


func _come_off() -> void:
	if _pull.length() > PULLED:
		sound("grate", 0.5, 0.14)
		finish()


func _paint() -> void:
	picture("hole", GRILLE)
	if _finished < 0.0:
		picture("grille", GRILLE + _pull)
	for i in out.size():
		if out[i] >= 1.0:
			if _finished < 0.0:
				picture("screw_hole", _center(i) + _pull - Vector2(3, 3))
			continue
		# It stands out further and further, and its shadow with it.
		var high := roundf(out[i] * 3.0)
		var spot := _center(i) + (Vector2(sin(_time * 30.0) * 0.6, 0) if i == _on and tool in ["", "power_driver"] else Vector2.ZERO)
		block(Rect2(spot + Vector2(-5, -5 + high), Vector2(11 + high, 11)), Color(0, 0, 0, 0.35))
		picture("screw", spot - Vector2(6, 6 + high))
		for turn: float in [0.0, PI / 2.0]:
			var along := Vector2.from_angle(_angles[i] + turn) * 3.6
			stroke(spot - along - Vector2(0, high), spot + along - Vector2(0, high), Color("34383c"))
	for drop: Array in _drops:
		drop[1] += get_process_delta_time()
		var spot: Vector2 = drop[0] + Vector2(0, FALLS * drop[1] * drop[1] * 2.0)
		if spot.y < PANEL.y - 8.0:
			picture("screw", spot - Vector2(6, 6))
	if tool and _next() >= 0:
		var tip := _center(_on) if _on >= 0 else hand
		if Rect2(Vector2.ZERO, PANEL - Vector2(20, 20)).has_point(tip):
			picture(tool, tip)
