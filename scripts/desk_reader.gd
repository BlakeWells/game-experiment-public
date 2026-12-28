class_name DeskReader
extends DeskApp
## A list of things to read, such as mail or files. One click opens one, the wheel or the arrows go through long ones.

const ROW := 19.0
const LINE := 10.0
const EDGE := 8.0

## Returns an Array of {title, by, date, text}. All but the title may be missing.
var source: Callable
## What the ones that were read are called in a saved game: this and their number.
var kind := ""
## Shown while there is nothing.
var nothing := "Nothing here"
## The one that is open, or -1 for the list.
var item := -1
var scroll := 0


func _init(called: String, picture: int, from: Callable) -> void:
	title = called
	kind = called
	icon = picture
	source = from


func entries() -> Array:
	return source.call()


func opened() -> void:
	item = -1
	scroll = 0


## The part that scrolls.
func page() -> Rect2:
	var top := 24.0 + _head().size() * _head_high() if item >= 0 else 4.0
	return Rect2(area().position + Vector2(EDGE, top), extent - Vector2(EDGE * 2.0 + 14.0, top + 5.0))


func _head() -> PackedStringArray:
	return PackedStringArray([entries()[item].title])


func _head_high() -> float:
	return 11.0


func body() -> PackedStringArray:
	return Words.wrap(str(entries()[item].get("text", "")).replace("\\n", "\n"), page().size.x)


func _all() -> int:
	return body().size() if item >= 0 else entries().size()


func _fits() -> int:
	return int(page().size.y / (LINE if item >= 0 else ROW))


func most() -> int:
	return maxi(0, _all() - _fits())


func buttons() -> Dictionary:
	var all := {}
	var paper := page()
	if item >= 0:
		all["back"] = Rect2(area().end.x - 44.0, area().position.y + 4.0, 38, 13)
	else:
		for i in mini(_fits(), entries().size() - scroll):
			all[scroll + i] = Rect2(area().position.x + 4.0, paper.position.y + i * ROW, extent.x - (22.0 if most() > 0 else 8.0), ROW - 1.0)
	if most() > 0:
		all["up"] = Rect2(area().end.x - 14.0, paper.position.y, 10, 10)
		all["down"] = Rect2(area().end.x - 14.0, paper.end.y - 10.0, 10, 10)
	return all


func press(id: Variant) -> void:
	if id is int:
		item = id
		scroll = 0
		desktop.read[kind + str(id)] = true
	elif id == "back":
		item = -1
		scroll = 0
	else:
		wheel(-1 if id == "up" else 1)


func wheel(step: int) -> void:
	scroll = clampi(scroll + step * (3 if item >= 0 else 1), 0, most())


func key(event: InputEventKey) -> bool:
	match event.keycode:
		KEY_BACKSPACE when item >= 0: press("back")
		KEY_UP: wheel(-1)
		KEY_DOWN: wheel(1)
		_: return false
	return true


func draw() -> void:
	var all := buttons()
	if item >= 0:
		_draw_item()
	elif entries().is_empty():
		screen._middle(nothing, area().get_center().x, area().get_center().y - 5.0, DesktopScreen.DIM)
	else:
		for id: Variant in all:
			if id is int:
				_draw_row(id, all[id])
	if all.has("back"):
		screen._button(all["back"], "Back", DesktopScreen.LINE)
	if all.has("up"):
		_draw_bar(all["up"], all["down"])


func _draw_bar(up: Rect2, down: Rect2) -> void:
	var way := Rect2(up.position.x, up.end.y + 1.0, up.size.x, down.position.y - up.end.y - 2.0)
	screen.draw_rect(way, DesktopScreen.INK)
	var tall := maxf(10.0, roundf(way.size.y * _fits() / _all()))
	screen.draw_rect(Rect2(way.position + Vector2(2, roundf((way.size.y - tall) * scroll / most())), Vector2(way.size.x - 4.0, tall)), DesktopScreen.DIM)
	for box: Rect2 in [up, down]:
		screen._button(box, "", DesktopScreen.LINE)
		for i in 3:
			screen.draw_rect(Rect2(box.position + Vector2(4 - i, 3 + i if box == up else 6 - i), Vector2(2 + i * 2, 1)), DesktopScreen.PALE)


func _draw_row(i: int, row: Rect2) -> void:
	var one: Dictionary = entries()[i]
	screen.draw_rect(row, DesktopScreen.SHEET.lightened(0.08) if desktop.is_over(self, row) else DesktopScreen.SHEET)
	var is_new := not desktop.read.has(kind + str(i))
	var ink := DesktopScreen.PALE if is_new else DesktopScreen.DIM
	if is_new:
		screen.draw_rect(Rect2(row.position + Vector2(4, 7), Vector2(3, 3)), DesktopScreen.ORANGE)
	var x := 12.0
	if one.get("by", "") != "":
		screen._text(PhonePage._cut(one.by, 100.0), row.position + Vector2(x, 5), ink)
		x += 110.0
	screen._text(PhonePage._cut(one.title, row.size.x - x - 4.0), row.position + Vector2(x, 5), ink)


func _draw_item() -> void:
	var one: Dictionary = entries()[item]
	var corner := area().position + Vector2(EDGE, 6)
	screen._text(PhonePage._cut(one.title, extent.x - 66.0), corner, DesktopScreen.PALE)
	if one.get("by", "") != "":
		screen._text("From " + one.by, corner + Vector2(0, 11), DesktopScreen.DIM)
	_draw_body()


func _draw_body() -> void:
	var lines := body().slice(scroll, scroll + _fits())
	for i in lines.size():
		screen._text(lines[i], page().position + Vector2(0, i * LINE), Color("c4c7c4"))
