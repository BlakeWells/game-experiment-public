class_name NoiseRings
extends Control
## Shows where a sound comes from: thin rings that widen slowly and fade out.

const LASTS := 1.6
const WIDEST := 34.0
## Quieter sounds, such as a television, show themselves.
const QUIET := 0.35

## Each is where in the room it started, how loud it was and how long ago.
var _rings: Array = []


func add(at: Vector2, loudness: float) -> void:
	if loudness < QUIET:
		return
	_rings.append([at, loudness, 0.0])


func show_rings(screen: PixelRenderer, zoom: float, delta: float) -> void:
	if _rings.is_empty() and not visible:
		return
	scale = Vector2.ONE * zoom
	for ring: Array in _rings:
		ring[2] += delta / LASTS
	_rings = _rings.filter(func(ring: Array) -> bool: return ring[2] < 1.0)
	visible = not _rings.is_empty()
	set_meta("screen", screen)
	queue_redraw()


func _draw() -> void:
	for ring: Array in _rings:
		var middle: Vector2 = (((get_meta("screen") as PixelRenderer).to_screen(ring[0])) / scale).floor()
		var wide: float = 5.0 + (WIDEST * ring[1] - 5.0) * sqrt(ring[2])
		var color := Color(BagScreen.INK, 0.4 * sin(PI * ring[2]))
		var seen := {}
		for i in 96:
			seen[(Vector2.from_angle(TAU * i / 96.0) * wide).round()] = true
		for spot: Vector2 in seen:
			draw_rect(Rect2(middle + spot, Vector2.ONE), color)
