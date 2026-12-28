class_name BrokenLift
extends Node2D
## What an elevator looks like that nobody can use (Building.has_no_shaft, floor 20): forced doors with police tape in front of
## a dark shaft, a dead display, and torn cables that swing. One of them still has current from further up, so it spits a few
## sparks now and then, with the floor dark too. The pictures come from source_art/broken_lift.py.
## And from day 4 on the Mimic may come out of it (ItsShaft): this is what one sees of that. Afterwards the doors stand wide open
## and the tape is torn.

const SHAFT := preload("res://art/broken_lift_shaft.png")
const LEFT := preload("res://art/broken_lift_left.png")
const RIGHT := preload("res://art/broken_lift_right.png")
const TAPE := preload("res://art/broken_lift_tape.png")
const TORN := preload("res://art/broken_lift_torn.png")
const SIGN := preload("res://art/broken_lift_sign.png")
const HANDS := preload("res://art/broken_lift_hands.png")
const DISPLAY := preload("res://art/broken_lift_display.png")
## The upper left corner of the opening, seen from the elevator.
const CORNER := Vector2(-45, -40)
## Where each cable hangs from, how long it is, and its color. The last one is live.
const CABLES := [[34.0, 58, "30343a"], [38.0, 84, "7a3029"], [52.0, 72, "8a7440"], [49.0, 34, "2c4a63"]]
## Seconds between two bursts of sparks, and how long one lasts. Never more than one flash a second.
const WAITS := [2.5, 7.0]
const LASTS := 0.45
const SPARKS := 6
## How far it pushes the doors apart, where its hands lie on them, and how far down the sign falls.
const PUSH := 11.0
const HAND_LEFT := Vector2(6, 68)
const HAND_RIGHT := Vector2(56, 37)
const SIGN_AT := Vector2(7, 24)
const FALLS := 62.0

var _time := 0.0
var _next := 1.5
var _spitting := 0.0
var _ways: Array[Vector2] = []
var _cables := Node2D.new()
var _dots := GlowDots.new()
var _flash := PixelLight.new()
var _body := ShaftBody.new()
var _left := _sprite(LEFT, CORNER)
var _right := _sprite(RIGHT, CORNER)
var _tape := _sprite(TAPE, CORNER - Vector2(10, 0))
var _sign := _sprite(SIGN, CORNER + SIGN_AT)
var _hands: Array[Sprite2D] = []


func _ready() -> void:
	var back := _sprite(SHAFT, CORNER)
	add_child(back)
	_cables.visibility_layer = back.visibility_layer
	_cables.draw.connect(_draw_cables)
	add_child(_cables)
	add_child(_body)
	for door: Sprite2D in [_left, _right]:
		door.region_enabled = true
		add_child(door)
	add_child(_sign)
	add_child(_tape)
	for i in 2:
		var hand := _sprite(HANDS, CORNER)
		hand.hframes = 4
		hand.flip_h = i == 1
		hand.visible = false
		_hands.append(hand)
		add_child(hand)
	add_child(_sprite(DISPLAY, CORNER + Vector2(27, -21)))
	add_child(_dots)
	_flash.kind = PixelLight.Kind.GLOW
	_flash.color = Color(0.7, 0.85, 1.0)
	_flash.energy = 0.7
	_flash.reach = 60.0
	_flash.needs_power = false
	_flash.switched_on = false
	add_child(_flash)


func _sprite(art: Texture2D, at: Vector2) -> Sprite2D:
	var one := Sprite2D.new()
	one.texture = art
	one.centered = false
	one.position = at
	return one


func _process(delta: float) -> void:
	_time += delta
	_next -= delta
	if _next <= 0.0 and _was < 0.0: # while it comes the sparks have their own beats
		spit()
	if _spitting > 0.0:
		_spitting = maxf(0.0, _spitting - delta)
		_show_sparks()
	_show_it()
	_cables.queue_redraw()


func spit() -> void:
	_next = randf_range(WAITS[0], WAITS[1])
	_spitting = LASTS
	_ways.clear()
	for i in SPARKS:
		_ways.append(Vector2(randf_range(-38, 38), randf_range(-45, 15)))
	var game := get_tree().get_first_node_in_group("game") as Game
	if game:
		game.sounds.play("sparks", game, global_position.x, 0.2)


## How far a cable has swung aside so many pixels below where it hangs.
func _swing(which: int, down: float) -> float:
	return roundf(_shakes * sin(_time * 19.0 + which * 1.7) * down * 0.04 + sin(_time * (0.9 + which * 0.17) + which * 1.9) * down * down * 0.0011 + sin(down * 0.09 + which * 2.0) * down * 0.025)


func _draw_cables() -> void:
	for i in CABLES.size():
		var cable: Array = CABLES[i]
		for y: int in cable[1]:
			_cables.draw_rect(Rect2(CORNER + Vector2(cable[0] + _swing(i, y), y), Vector2(2, 1)), Color(cable[2]))
		_cables.draw_rect(Rect2(CORNER + Vector2(cable[0] + _swing(i, cable[1]), cable[1]), Vector2(1, 3)), Color("b8794a")) # bare copper


func _show_sparks() -> void:
	var live: Array = CABLES[-1]
	var end := CORNER + Vector2(live[0] + _swing(CABLES.size() - 1, live[1]), live[1] + 3)
	var left := _spitting / LASTS
	var gone := LASTS - _spitting
	var dots := []
	if left > 0.0:
		dots.append([Rect2(end - Vector2.ONE, Vector2(3, 3)), Color(0.8, 0.92, 1.0, left)])
		for way in _ways:
			dots.append([Rect2((end + way * gone + Vector2(0, 160.0 * gone * gone)).round(), Vector2.ONE), Color(1.0, 0.85, 0.5, left)])
	_dots.put(dots)
	_flash.position = end
	_flash.energy = 0.7 * left # fades once, never blinks
	_flash.switched_on = left > 0.0


# --- when it comes out ----------------------------------------------------------------------------------------------------

## How much something shakes the cables: 0 to 1.
var _shakes := 0.0
var _was := 0.0


func _show_it() -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	var shaft: ItsShaft = game.mimic.hunt.shaft if game else null
	if shaft == null:
		return
	var here := shaft.is_on() and shaft.at == ItsShaft.BOTTOM
	var t := shaft.time if here and shaft.step == ItsShaft.Step.OUT else -1.0
	var climbs := here and shaft.step != ItsShaft.Step.OUT
	_shakes = move_toward(_shakes, 1.0 if climbs or t >= 0.0 and t < ItsShaft.LANDS + 0.4 else 0.0, get_process_delta_time() * 1.5)
	for beat: float in [ItsShaft.LOOKS - 0.1, ItsShaft.LANDS]: # it hangs beside the live end, and comes down on it
		if t >= beat and _was < beat and _was >= 0.0:
			spit()
	_was = t
	_open_doors(shaft, t)
	_put_hands(t)
	if t >= 0.0:
		_come(t)
	elif here and shaft.step == ItsShaft.Step.IN and shaft.time >= ItsShaft.BEHIND: # and up
		var up := smoothstep(ItsShaft.BEHIND + 0.4, ItsShaft.IN, shaft.time) * 130.0
		_body.crouch(up, 1.2, 0.5)
	else:
		_body.gone()


func _come(t: float) -> void:
	if t < ItsShaft.HANGS or t >= ItsShaft.THROUGH:
		_body.gone()
	elif t < ItsShaft.PULLS_UP: # in three pulls
		var share := clampf((t - ItsShaft.HANGS) / (ItsShaft.LOOKS - ItsShaft.HANGS), 0.0, 1.0) * 3.0
		share = (floorf(share) + smoothstep(0.0, 0.7, fmod(share, 1.0))) / 3.0
		_body.hang(78.0 * share, 1.5, 0.3 if t < ItsShaft.LOOKS else 0.15)
	elif t < ItsShaft.DROPS:
		_body.hang(78.0 * (1.0 - smoothstep(ItsShaft.PULLS_UP, ItsShaft.PULLS_UP + 0.25, t)), 1.5, 0.8)
	else:
		var falls := clampf((t - ItsShaft.DROPS) / (ItsShaft.LANDS - ItsShaft.DROPS), 0.0, 1.0)
		_body.crouch(130.0 * (1.0 - falls * falls), lerpf(0.9, 1.5, smoothstep(ItsShaft.PUSHES[0], ItsShaft.THROUGH, t)), 0.35)


## Two heaves, and what is left of them for good.
func _open_doors(shaft: ItsShaft, t: float) -> void:
	var push := 1.0 if shaft.has_come else 0.0
	var is_torn := shaft.has_come
	var fallen := push
	if t >= 0.0 and not shaft.has_come:
		push = 0.5 * smoothstep(ItsShaft.PUSHES[0], ItsShaft.PUSHES[0] + 0.35, t) + 0.5 * smoothstep(ItsShaft.PUSHES[1], ItsShaft.PUSHES[1] + 0.35, t)
		is_torn = t >= ItsShaft.SNAPS[0]
		fallen = clampf((t - ItsShaft.SNAPS[0]) / 0.35, 0.0, 1.0)
	var off := roundf(PUSH * push)
	if t >= ItsShaft.LANDS and t < ItsShaft.LANDS + 0.3: # both rattle
		off += roundf(sin(t * 60.0))
	var size := LEFT.get_size()
	_left.region_rect = Rect2(maxf(off, 0.0), 0, size.x - maxf(off, 0.0), size.y)
	_right.region_rect = Rect2(0, 0, size.x - maxf(off, 0.0), size.y)
	_right.position.x = CORNER.x + maxf(off, 0.0)
	_tape.texture = TORN if is_torn else TAPE
	_sign.position.y = CORNER.y + SIGN_AT.y + roundf(FALLS * fallen * fallen)


func _put_hands(t: float) -> void:
	for i in 2:
		var from: float = [ItsShaft.OTHER_HAND, ItsShaft.HAND][i]
		var until := ItsShaft.THROUGH - 0.15 * i
		_hands[i].visible = t >= from and t < until
		if not _hands[i].visible:
			continue
		_hands[i].frame = clampi(int(minf(t - from, until - t) / 0.09), 0, 3)
		var off := _right.position.x - CORNER.x
		_hands[i].position = CORNER + (HAND_LEFT - Vector2(off, 0) if i == 0 else HAND_RIGHT + Vector2(off, 0))
