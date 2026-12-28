class_name MirrorFace
extends CloseUp
## The survivor's face in a mirror, as they are now: their own head, what they wear, and how tired they are.

const PART := Rect2(27, 2, 46, 54)
const ZOOM := 2.0
const GLASS := Color(0.62, 0.74, 0.8)
const LASTS := 2.8

var _left := LASTS
var _picture: Texture2D


func _init() -> void:
	extent = PART.size * ZOOM + Vector2(8, 8)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func show_in(game: Game, at: Vector2) -> void:
	var face := MirrorFace.new()
	face._picture = Wardrobe.dress(game.inventory)
	face.show_for(game, at)


func _process(delta: float) -> void:
	if _leaving:
		return
	if game.is_seized() or game.level != _where: # not for being busy: standing there is what this is about
		close()
		return
	_place()
	queue_redraw()
	_left -= delta
	modulate.a = clampf(_left / 0.4, 0.0, 1.0) * clampf((LASTS - _left) / 0.3, 0.0, 1.0)
	if _left <= 0.0:
		close()


func _draw() -> void:
	draw_rect(Rect2(Vector2(3, 3), extent), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(Vector2.ZERO, extent), Color("4b3d2f"))
	var glass := Rect2(Vector2(4, 4), PART.size * ZOOM)
	draw_rect(glass, Color("2c363c"))
	for i in 3: # what light there is falls across it
		draw_rect(Rect2(glass.position + Vector2(8 + i * 26, 0), Vector2(12, glass.size.y)), Color(1, 1, 1, 0.03))
	var from := Vector2(Wardrobe.SIDE % Wardrobe.COLUMNS, Wardrobe.SIDE / Wardrobe.COLUMNS) * Vector2(Wardrobe.FRAME)
	var tired := clampf(1.0 - game.needs.levels.rest * 1.6, 0.0, 0.35)
	# Mirrored, and drawn from the right for it.
	draw_set_transform(Vector2(glass.end.x, glass.position.y), 0.0, Vector2(-1, 1))
	draw_texture_rect_region(_picture, Rect2(Vector2.ZERO, glass.size), Rect2(from + PART.position, PART.size), GLASS.darkened(tired))
	draw_set_transform(Vector2.ZERO)
