class_name DeskNotes
extends DeskApp
## An empty page to write on. What is written stays on that computer.

const MOST := 1500
const PAPER := Color("e8e2c4")
const INK := Color("34352f")

var words := ""


func _init() -> void:
	title = "Notes"
	icon = 4
	extent = Vector2(240, 150)


func _lines() -> PackedStringArray:
	return Words.wrap(words, extent.x - 20.0)


func buttons() -> Dictionary:
	return {"clear": Rect2(area().end.x - 44.0, area().end.y - 17.0, 38, 13)} if words != "" else {}


func press(_id: Variant) -> void:
	words = ""


func key(event: InputEventKey) -> bool:
	if event.keycode == KEY_BACKSPACE:
		words = words.left(-1)
	elif words.length() >= MOST:
		return true
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		words += "\n"
	elif event.unicode >= 32 and event.unicode < 127:
		words += char(event.unicode)
	else:
		return false
	return true


func draw() -> void:
	screen.draw_rect(area(), PAPER)
	var lines := _lines()
	var fit := int((extent.y - 28.0) / 10.0)
	var from := maxi(0, lines.size() - fit) # always the end, where the writing goes on
	for i in range(from, lines.size()):
		screen._text(lines[i], area().position + Vector2(8, 7 + (i - from) * 10), INK)
	if desktop.top() == self and fmod(Time.get_ticks_msec() / 1000.0, 1.2) < 0.6:
		var last := Words.width(lines[-1] + ("_" if words.ends_with(" ") else ""))
		screen.draw_rect(Rect2(area().position + Vector2(9.0 + last, 6 + (lines.size() - 1 - from) * 10), Vector2(1, 10)), INK)
	if words == "":
		screen._text("Write something down.", area().position + Vector2(12, 7), Color(INK, 0.45))
	for id: String in buttons():
		screen._button(buttons()[id], "Clear", DesktopScreen.LINE)


func to_save() -> Variant:
	return words


func from_save(kept: Variant) -> void:
	words = str(kept)
