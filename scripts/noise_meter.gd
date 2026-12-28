class_name NoiseMeter
extends Control
## How loud the survivor is right now: ticks that rise at once and fall slowly. Gone while it is quiet.

const TICKS := 10
const RISES := 0.07
const FALLS := 1.3
const LINGERS := 0.8
const LOUD := 0.7
const WARM := Color("d08a5a")

var level := 0.0
var _wanted := 0.0
var _quiet := INF
var _alpha := 0.0


func add(loudness: float) -> void:
	_wanted = maxf(_wanted, clampf(loudness, 0.0, 1.0))


## `corner` is its upper right corner. `always` is a sound that does not stop, such as heavy breathing.
func show_noise(always: float, shown: bool, corner: Vector2, zoom: float, delta: float) -> void:
	add(always)
	if _wanted > level:
		level = move_toward(level, _wanted, delta / RISES)
	else:
		level = move_toward(level, 0.0, delta / FALLS)
	if level >= _wanted:
		_wanted = 0.0
	_quiet = 0.0 if level > 0.03 else _quiet + delta
	_alpha = move_toward(_alpha, 1.0 if _quiet < LINGERS else 0.0, delta * 3.0)
	visible = shown and _alpha > 0.0
	scale = Vector2.ONE * zoom
	position = (corner - Vector2(TICKS * 4.0 + 10.0, 0) * zoom).round()
	queue_redraw()


func _draw() -> void:
	# A small loudspeaker, then ticks that grow.
	draw_rect(Rect2(0, 5, 2, 3), Color(BagScreen.INK, 0.7 * _alpha))
	draw_rect(Rect2(2, 4, 1, 5), Color(BagScreen.INK, 0.7 * _alpha))
	draw_rect(Rect2(3, 3, 1, 7), Color(BagScreen.INK, 0.7 * _alpha))
	for i in TICKS:
		var tall := 2.0 + floorf(i * 0.8)
		var at := Rect2(9.0 + i * 4.0, 10.0 - tall, 2, tall)
		draw_rect(Rect2(at.position + Vector2.ONE, at.size), Color(0, 0, 0, 0.4 * _alpha))
		var on := level * TICKS > i + 0.5 or i == 0 and level > 0.03
		draw_rect(at, Color((WARM if float(i) / TICKS >= LOUD else BagScreen.INK) if on else BagScreen.LINE, (0.85 if on else 0.35) * _alpha))
