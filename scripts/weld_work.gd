class_name WeldWork
extends Handwork
## A plate welded over a vent: hold the flame on the edge and follow it round. Too fast and the metal stays cold.
## The light is steady on purpose, nothing in here flashes.

const PLATE := Rect2(20, 12, 100, 72)
const EVERY := 4.0
const NEAR := 7.0
## Seconds that the flame has to rest on each bit of the edge.
const MELTS := 0.12
const HEARD := 0.3
const HEARD_EVERY := 1.2

## Each is a place on the edge and how far it has melted, from 0 to 1.
var _seam: Array = []
var _heard := 0.0
var _burns := 0.0
var _tip := Vector2.ZERO
var _sparks: Array = []
var _glow := PixelLight.new()


func _begin() -> void:
	hint = "Follow the edge slowly"
	var round_it := 2.0 * (PLATE.size.x + PLATE.size.y)
	for i in int(round_it / EVERY):
		_seam.append([_along(i * EVERY), 0.0])
	_glow.kind = PixelLight.Kind.GLOW
	_glow.color = Color(0.7, 0.85, 1.0)
	_glow.energy = 0.0
	_glow.reach = 90.0
	_glow.needs_power = false
	_glow.position = at
	game.level.add_child(_glow)


func _along(far: float) -> Vector2:
	if far < PLATE.size.x:
		return PLATE.position + Vector2(far, 0)
	far -= PLATE.size.x
	if far < PLATE.size.y:
		return PLATE.position + Vector2(PLATE.size.x, far)
	far -= PLATE.size.y
	if far < PLATE.size.x:
		return PLATE.end - Vector2(far, 0)
	return PLATE.position + Vector2(0, PLATE.size.y - (far - PLATE.size.x))


func _exit_tree() -> void:
	if is_instance_valid(_glow):
		_glow.queue_free()
	super()


func _work(delta: float) -> void:
	_tip = hand
	_flame(delta, grips)


## The hand goes round by itself, with rests.
func _slowly(delta: float) -> void:
	for bit: Array in _seam:
		if bit[1] < 1.0:
			_tip = bit[0]
			break
	_flame(delta * 0.6, true)


func _flame(delta: float, on: bool) -> void:
	_burns = move_toward(_burns, 1.0 if on else 0.0, delta * 2.5)
	_glow.energy = _burns * 0.5
	if not on:
		return
	_heard -= delta
	if _heard <= 0.0:
		_heard = HEARD_EVERY
		sound("weld", 0.5, HEARD)
	var left := false
	for bit: Array in _seam:
		if (bit[0] as Vector2).distance_to(_tip) < NEAR:
			bit[1] = minf(1.0, bit[1] + delta / MELTS)
		left = left or bit[1] < 1.0
	if randf() < delta * 14.0:
		_sparks.append([_tip, Vector2(randf_range(-22, 22), randf_range(-18, 4)), 0.0])
	if not left:
		finish()


func _paint() -> void:
	picture("grille", Vector2(16, 10))
	block(PLATE, Color("59636b"))
	block(Rect2(PLATE.position, Vector2(PLATE.size.x, 2)), Color("78838b"))
	block(Rect2(PLATE.position + Vector2(0, PLATE.size.y - 2), Vector2(PLATE.size.x, 2)), Color("3d454c"))
	for y: float in [22.0, 47.0]:
		block(Rect2(PLATE.position + Vector2(8, y), Vector2(PLATE.size.x - 16.0, 1)), Color("515a62"))
	for bit: Array in _seam:
		var warm := clampf(1.0 - (bit[0] as Vector2).distance_to(_tip) / 26.0, 0.0, 1.0) * _burns
		if bit[1] > 0.0:
			block(Rect2(bit[0] - Vector2(2, 2), Vector2(4, 4) if bit[1] >= 1.0 else Vector2(3, 3)), Color("8f979c").lerp(Color("e8a052"), warm))
	# Through the dark window of the mask only the flame and what is close to it can be seen.
	if _burns > 0.0:
		var clear := 26.0
		for y in range(1, int(PANEL.y) - 1, 4):
			for x in range(1, int(PANEL.x) - 1, 4):
				var far := Vector2(x + 2, y + 2).distance_to(_tip)
				draw_rect(Rect2(x, y, minf(4.0, PANEL.x - 1.0 - x), minf(4.0, PANEL.y - 1.0 - y)), Color(0.02, 0.05, 0.05, _burns * snappedf(clampf((far - 8.0) / clear, 0.0, 0.8), 0.2)))
		draw_rect(Rect2(_tip.round() - Vector2(3, 3), Vector2(6, 6)), Color(0.62, 0.8, 0.9, 0.5 * _burns))
		draw_rect(Rect2(_tip.round() - Vector2(1, 1), Vector2(3, 3)), Color(0.93, 0.97, 1.0, _burns))
	for spark: Array in _sparks:
		spark[2] += get_process_delta_time()
		var spot: Vector2 = spark[0] + spark[1] * spark[2] + Vector2(0, 90.0 * spark[2] * spark[2])
		if spark[2] < 0.7 and Rect2(Vector2.ZERO, PANEL).has_point(spot):
			draw_rect(Rect2(spot.round(), Vector2.ONE), Color(0.95, 0.7, 0.4, 1.0 - spark[2] / 0.7))
	_sparks = _sparks.filter(func(spark: Array) -> bool: return spark[2] < 0.7)
	if _finished < 0.0 and Rect2(Vector2.ZERO, PANEL - Vector2(12, 18)).has_point(_tip):
		stroke(_tip + Vector2(3, 3), _tip + Vector2(18, 18), Color("8c6f4a"), 3.0)
		stroke(_tip + Vector2(1, 1), _tip + Vector2(5, 5), Color("b9bfc3"), 2.0)
