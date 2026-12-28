class_name Smoking
extends Node2D
## Leaning on a railing with a cigarette: the match, the drags and the smoke.

## Each time the smoke is breathed out.
signal dragged

enum Step { AWAY, LEANING, LIGHTING, RESTING, DRAWING }

## How far the survivor stands back, so the arms lie on the rail.
const BACK := 0.0
const DRAGS := 8
## Things that light a cigarette.
const FIRE := ["matches", "lighter"]
## Where the cigarette leaves the hand in each picture, measured from the top left of the picture.
const HAND := {128: Vector2(88, 50), 129: Vector2(88, 51), 130: Vector2(79, 41), 131: Vector2(76, 39)}
const MIDDLE := Vector2(50, 70)
const AT_MOUTH := 131
const REST := {clip = "rest", time = 3.4, loop = true}
const MATCH := Color(1.0, 0.62, 0.25)
const EMBER := Color(1.0, 0.36, 0.12)

var _survivor: Survivor
var _step := Step.AWAY
var _left := 0.0
var _drags := 0
var _wisp := 0.0
## Each is a dictionary: at, speed, age, life, size.
var _puffs: Array[Dictionary] = []
var _glow := PixelLight.new()
var _shine := Node2D.new()


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN | PixelRenderer.ACTOR
	_glow.kind = PixelLight.Kind.GLOW
	_glow.needs_power = false
	_glow.switched_on = false
	_glow.visibility_layer = PixelRenderer.ART
	add_child(_glow)
	# Embers and smoke give or catch light by themselves.
	_shine.visibility_layer = PixelRenderer.SCREEN
	_shine.draw.connect(_draw_shine)
	add_child(_shine)


func is_lit() -> bool:
	return _step in [Step.LIGHTING, Step.RESTING, Step.DRAWING]


func lean() -> void:
	_step = Step.LEANING
	_survivor.act([{clip = "rail", time = 0.45, back = BACK}, REST])


## On both feet beside the railing.
func stand() -> void:
	if _step != Step.AWAY:
		step_back()


func step_back() -> void:
	if _step == Step.AWAY:
		return
	_step = Step.AWAY
	_survivor.act([{clip = "rail", time = 0.45, backwards = true, back = 0.0}], BACK)


## Call once the place is out of sight: its smoke stays there.
func leave() -> void:
	_puffs.clear()


func light_up() -> void:
	if _step == Step.AWAY:
		lean()
	_step = Step.LIGHTING
	_left = 2.1
	_drags = DRAGS
	_survivor.act([{clip = "raise", time = 0.4}, {clip = "mouth", time = 1.5}, {clip = "raise", time = 0.45, backwards = true}, REST], BACK)


func put_out() -> void:
	_step = Step.LEANING
	_survivor.act([{clip = "raise", time = 0.4, backwards = true}, REST] if _at_mouth() else [REST], BACK)


func _process(delta: float) -> void:
	_left -= delta
	match _step:
		Step.LIGHTING, Step.DRAWING:
			if _left <= 0.0:
				_breathe_out()
				dragged.emit()
				_drags -= 1
				if _drags == 0:
					put_out()
				else:
					_step = Step.RESTING
					_left = randf_range(3.5, 6.5)
		Step.RESTING:
			if _left <= 0.0:
				_step = Step.DRAWING
				_left = 2.0
				_survivor.act([{clip = "raise", time = 0.4}, {clip = "mouth", time = 1.3}, {clip = "raise", time = 0.5, backwards = true}, REST], BACK)
	_let_smoke_rise(delta)
	_glow.switched_on = is_lit()
	_glow.position = _tip()
	var match_burns := _match_burns()
	_glow.color = MATCH if match_burns else EMBER
	_glow.energy = 0.85 + 0.08 * sin(_left * 7.0) if match_burns else (0.4 if _at_mouth() else 0.05)
	_glow.reach = 26.0 if match_burns else 9.0
	queue_redraw()
	_shine.queue_redraw()


func _at_mouth() -> bool:
	return _survivor.frame == AT_MOUTH


func _match_burns() -> bool:
	return _step == Step.LIGHTING and _at_mouth() and _left > 0.75


## Before the match is struck the cigarette is only on its way to the mouth.
func _burns() -> bool:
	return is_lit() and not (_step == Step.LIGHTING and _left > 1.2)


func _place(in_picture: Vector2) -> Vector2:
	var from_middle := in_picture - MIDDLE
	return (_survivor.position + Vector2(from_middle.x * _survivor.facing, from_middle.y)).round()


func _tip() -> Vector2:
	return _place(HAND.get(_survivor.frame, HAND[129]) + Vector2(4, 0 if _at_mouth() else 1))


func _breathe_out() -> void:
	for i in 30:
		_puff(_place(Vector2(77, 40)), Vector2(randf_range(9, 26), randf_range(-7, 1)), randf_range(1.6, 3.4), i * 0.03)


func _puff(at: Vector2, speed: Vector2, life: float, wait := 0.0) -> void:
	_puffs.append({at = at, speed = speed, age = -wait, life = life})


func _let_smoke_rise(delta: float) -> void:
	_wisp -= delta
	if _burns() and _wisp <= 0.0:
		_wisp = 0.1
		_puff(_tip() + Vector2(0, -1), Vector2(randf_range(-1, 2), randf_range(-13, -9)), randf_range(1.2, 2.4))
	for puff in _puffs:
		puff.age += delta
		if puff.age > 0.0:
			puff.speed = (puff.speed as Vector2).lerp(Vector2(4.0 + 3.0 * sin(puff.age * 3.0 + puff.life * 9.0), -8.0), delta * 1.3)
			puff.at += puff.speed * delta
	_puffs = _puffs.filter(func(puff: Dictionary) -> bool: return puff.age < puff.life)


func _draw() -> void:
	if not is_lit() or not HAND.has(_survivor.frame):
		return
	var side := int(_survivor.facing)
	var hand := _place(HAND[_survivor.frame])
	var drop := 0 if _at_mouth() else 1
	for i in 4:
		draw_rect(Rect2(hand.x + i * side, hand.y + (drop if i > 0 else 0), 1, 1), Color("e6e5df"))


func _draw_shine() -> void:
	if _burns() and HAND.has(_survivor.frame):
		_shine.draw_rect(Rect2(_tip(), Vector2.ONE), EMBER * (1.6 if _at_mouth() else 0.9))
	if _match_burns():
		var flame := _tip() + Vector2(0, 1)
		_shine.draw_rect(Rect2(flame + Vector2(0, -2.0 - float(sin(_left * 7.0) > 0.0)), Vector2(1, 3)), MATCH * 1.8)
	for puff in _puffs:
		if puff.age > 0.0:
			var part: float = puff.age / puff.life
			var wide := 1.0 + floorf(part * 4.0)
			_shine.draw_rect(Rect2((puff.at as Vector2).floor(), Vector2(wide, wide)), Color(0.62, 0.66, 0.7, 0.62 * (1.0 - part)))
