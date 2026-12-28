class_name IdCard
extends RefCounted
## An identity card up close, with a picture: the survivor's, which they can show to the soldiers, or that of a resident,
## which is no use to anybody else. The military one has a number on it instead of the apartment.

const SIZE := Vector2(104, 62)
const PAPER := Color("dedcd2")
const HEAD := Color("2f5b60")
const MILITARY := Color("34496b")
const INK := Color("2a2e35")
const FAINT := Color("7c7f7d")


## `whose` is one of Residents.all, or {} for the survivor.
static func draw_on(canvas: CanvasItem, at: Vector2, zoom := 1.0, there := 1.0, whose := {}, military := false) -> void:
	canvas.draw_set_transform(at.round(), 0.0, Vector2.ONE * zoom)
	canvas.draw_rect(Rect2(Vector2(2, 2), SIZE), Color(0, 0, 0, 0.4 * there))
	canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(PAPER, there))
	canvas.draw_rect(Rect2(0, 0, SIZE.x, 13), Color(MILITARY if military else HEAD, there))
	canvas.draw_rect(Rect2(0, SIZE.y - 1.0, SIZE.x, 1), Color(PAPER.darkened(0.3), there))
	_write(canvas, Vector2(4, 10), "MILITARY ID" if military else "IDENTITY CARD", Color(PAPER, there))
	canvas.draw_rect(Rect2(4, 17, 34, 42), Color(FAINT, there))
	canvas.draw_texture(photo() if whose.is_empty() else Wardrobe.photo_of(Residents.looks_like(whose)), Vector2(5, 18), Color(1, 1, 1, there))
	_write(canvas, Vector2(43, 25), "Name", Color(FAINT, there))
	_write(canvas, Vector2(43, 35), Careers.short_name() if whose.is_empty() else _short(whose.name), Color(INK, there))
	_write(canvas, Vector2(43, 47), "Number" if military else "Apartment", Color(FAINT, there))
	_write(canvas, Vector2(43, 57), Careers.service_number() if military else Manifest.HOME if whose.is_empty() else "(worn off)" if whose.room == Residents.GONE else str(whose.room), Color(INK, there))
	canvas.draw_set_transform(Vector2.ZERO)


## As much of a name as fits on it.
static func _short(name_of: String) -> String:
	var last := name_of.get_slice(" ", name_of.get_slice_count(" ") - 1)
	for words: String in [name_of, name_of.left(1) + ". " + last]:
		if Words.width(words) <= SIZE.x - 46.0:
			return words
	return last


static func photo() -> Texture2D:
	return Wardrobe.photo(Careers.chosen, Careers.is_woman, Careers.look)


static func _write(canvas: CanvasItem, at: Vector2, words: String, color: Color) -> void:
	canvas.draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
