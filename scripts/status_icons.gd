class_name StatusIcons
extends Control
## The needs in the bottom right corner. They come up softly when something changes or runs low, and
## leave again. Only what is very low stays. Nothing blinks.

const SIZE := 12.0
const BAR := 34.0
const ROW := 15.0
const STAYS := 6.0
const COLORS := {"health": Color("b8554a"), "blood": Color("8f2f38"), "food": Color("c08a4a"), "water": Color("6d9cb8"), "rest": Color("8d86b5"), "sanity": Color("86ab8c")}

static var _pictures := {}

var _seen := {}
var _left := {}
var _alpha := {}
var _place := {}
var _needs: Needs


static func picture(id: String) -> Texture2D:
	if not _pictures.has(id):
		_pictures[id] = load("res://art/ui/%s.png" % id)
	return _pictures[id]


## A picture that is filled from below as far as the level goes.
static func draw_level(on: CanvasItem, id: String, at: Vector2, zoom: float, level: float, alpha := 1.0) -> void:
	var icon := picture(id)
	var whole := icon.get_size()
	on.draw_texture_rect(icon, Rect2(at, whole * zoom), false, Color(0.2, 0.22, 0.25, alpha))
	var full := roundf(whole.y * level)
	var color: Color = COLORS.get(id, Color.WHITE)
	color.a = alpha
	on.draw_texture_rect_region(icon, Rect2(at + Vector2(0, whole.y - full) * zoom, Vector2(whole.x, full) * zoom), Rect2(0, whole.y - full, whole.x, full), color)


static func draw_tinted(on: CanvasItem, id: String, at: Vector2, color: Color) -> void:
	on.draw_texture(picture(id), at, color)


static func draw_bar(on: CanvasItem, id: String, at: Vector2, wide: float, level: float, alpha := 1.0) -> void:
	on.draw_rect(Rect2(at, Vector2(wide, 3)), Color(1, 1, 1, 0.14 * alpha))
	on.draw_rect(Rect2(at, Vector2(roundf(wide * level), 3)), Color(COLORS[id], alpha))


func show_status(needs: Needs, hidden: bool, corner: Vector2, zoom: float, delta: float) -> void:
	_needs = needs
	scale = Vector2.ONE * zoom
	position = (corner - Vector2(12 + SIZE + 5 + BAR, 12 + SIZE) * zoom).round()
	var slot := 0.0
	for id: String in Needs.ALL:
		var level: float = needs.levels[id]
		var before: float = _seen.get(id, level)
		# Any jump counts as news, and so does every further tenth lost once it is low.
		if absf(level - before) > 0.03 and (level > before or absf(level - before) > 0.1 or needs.stage(id) > 0):
			_left[id] = STAYS
			_seen[id] = level
		elif not _seen.has(id):
			_seen[id] = level
			_left[id] = STAYS
		_left[id] -= delta
		var wanted := 0.0 if hidden else (1.0 if _left[id] > 0.0 or needs.stage(id) == 3 else 0.0)
		_alpha[id] = move_toward(_alpha.get(id, 0.0), wanted, delta / 0.9)
		if _alpha[id] > 0.0:
			_place[id] = lerpf(_place.get(id, slot), slot, 1.0 - exp(-delta * 6.0))
			slot += 1.0
		else:
			_place.erase(id)
	queue_redraw()


func _draw() -> void:
	for id: String in _place:
		var at := Vector2(0, roundf(-_place[id] * ROW))
		draw_rect(Rect2(at - Vector2(2, 1), Vector2(SIZE + 5 + BAR + 4, SIZE + 2)), Color(0.03, 0.035, 0.045, 0.6 * _alpha[id]))
		draw_level(self, id, at, 1.0, 1.0, _alpha[id])
		draw_bar(self, id, at + Vector2(SIZE + 5, 5), BAR, _needs.levels[id], _alpha[id])
