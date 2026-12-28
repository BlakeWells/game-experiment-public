class_name CeilingDrip
extends Node2D
## Drops that come through a ceiling: each one swells below it, lets go, falls faster and faster, and splashes. This is only the
## picture of it, without a sound. How often one falls, and what it does where it lands, is up to whoever makes one. It is for any
## liquid: give it other `colors`.

## Seconds in which a drop swells, how hard it is pulled down, and how long the splash lasts.
const SWELLS := 0.9
const PULL := 640.0
## About how long it falls in a room, which counts for the time from one to the next.
const FALLS := 0.7
const SPLASH := 0.32

## A drop hit something there.
signal landed(at: Vector2)

## Dark, usual and shining.
var colors := [Color("4a1216"), Color("7a1d20"), Color("9c2f31")]
## Seconds from one drop to the next. 0 stops it.
var every := 2.0
## Gives the height at which a drop ends that falls at this x.
var ends: Callable
## Whether anybody sees it. Else nothing in here moves.
var is_seen: Callable
var _wait := 0.6
var _size := 0.0
var _y := 0.0
var _speed := 0.0
var _falls := false
var _to := 0.0
## [where, how fast, seconds left] of what jumps up when a drop lands.
var _bits: Array = []
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func _process(delta: float) -> void:
	if is_seen.is_valid() and not is_seen.call():
		return
	var moves := _falls or _size > 0.0 or not _bits.is_empty()
	for bit: Array in _bits:
		bit[1].y += PULL * 0.6 * delta
		bit[0] += bit[1] * delta
		bit[2] -= delta
	_bits = _bits.filter(func(bit: Array) -> bool: return bit[2] > 0.0)
	if _falls:
		_speed += PULL * delta
		_y += _speed * delta
		if _y >= _to:
			_lands()
	elif _size > 0.0:
		_size += delta / SWELLS
		if _size >= 1.0:
			_size = 0.0
			_y = 0.0
			_speed = 0.0
			_falls = true
			_to = ends.call(position.x) - position.y
	elif every > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_size = 0.01
			_wait = maxf(0.1, every * _dice.randf_range(0.7, 1.35) - SWELLS - FALLS)
	if moves:
		queue_redraw()


func _lands() -> void:
	_falls = false
	for i in 5:
		_bits.append([Vector2(0, _to - 1.0), Vector2(_dice.randf_range(-34, 34), _dice.randf_range(-62, -24)), SPLASH * _dice.randf_range(0.5, 1.0)])
	landed.emit(position + Vector2(0, _to))


func _draw() -> void:
	if _falls: # longer the faster it is
		var long := clampf(roundf(_speed / 60.0), 2.0, 6.0)
		draw_rect(Rect2(0, roundf(_y) - long, 1, long), colors[1])
		draw_rect(Rect2(-1, roundf(_y) - 2.0, 3, 2), colors[1])
		draw_rect(Rect2(0, roundf(_y) - 2.0, 1, 1), colors[2])
	elif _size > 0.0:
		var long := roundf(lerpf(1.0, 4.0, _size))
		draw_rect(Rect2(0, 0, 1, long), colors[1])
		if _size > 0.4:
			draw_rect(Rect2(-1, long - 2.0, 3, 2), colors[1])
			draw_rect(Rect2(0, long - 1.0, 1, 1), colors[2])
	for bit: Array in _bits:
		draw_rect(Rect2((bit[0] as Vector2).round(), Vector2.ONE), colors[2])
