class_name PatchNotes
extends Control
## The page of the menu that says what every update changed: versions on the left, the notes of one on the right.
## They stand in texts/patch_notes.json, the newest first. `dev/add_note.py` adds one with every version.

signal left

const FILE := "res://texts/patch_notes.json"
const LEFT := 24.0
const TOP := 58.0
const ROW := 15.0
const LIST_WIDE := 216.0
const TITLE_AT := 78.0
const NOTES_AT := 262.0
const LINE := 13.0
const BOTTOM := 34.0
## Beside the name of a version that went out before all its checks were done.
const ROUGH := "rough"
const ROUGH_INK := Color("d9a441")

## [{version, title, notes: [String]}], and rough: true for a version that is not fully checked
var all := []
var chosen := 0
## The version at the top of the list.
var first := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


static func read() -> Array:
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return found if found is Array else []


## Is this version, or the newest one, still waiting for its checks?
static func is_rough(one := {}) -> bool:
	if one.is_empty():
		var known := read()
		return not known.is_empty() and is_rough(known[0])
	return one.get("rough", false)


## How wide the title of a version may be in the list.
static func room(one: Dictionary) -> float:
	return LIST_WIDE - TITLE_AT - (wide_of(ROUGH) + 10.0 if is_rough(one) else 0.0)


func open() -> void:
	all = read()
	chosen = 0
	first = 0
	visible = true


## How many versions fit into the list.
func shown() -> int:
	return maxi(1, int((_whole().y - TOP - BOTTOM) / ROW))


func box(i: int) -> Rect2:
	return Rect2(LEFT, TOP + (i - first) * ROW, LIST_WIDE, ROW - 1.0)


func back_box() -> Rect2:
	return Rect2(LEFT, _whole().y - 24.0, 60.0, 16.0)


func choose(i: int) -> void:
	chosen = clampi(i, 0, maxi(0, all.size() - 1))
	first = clampi(first, chosen - shown() + 1, chosen)


func scroll(by: int) -> void:
	first = clampi(first + by, 0, maxi(0, all.size() - shown()))


func click(at: Vector2) -> void:
	if back_box().has_point(at):
		left.emit()
		return
	for i in range(first, mini(first + shown(), all.size())):
		if box(i).has_point(at):
			chosen = i


func mouse(event: InputEventMouseButton, at: Vector2) -> void:
	if not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT: click(at)
		MOUSE_BUTTON_WHEEL_UP: scroll(-3)
		MOUSE_BUTTON_WHEEL_DOWN: scroll(3)


func key(code: Key, echo: bool) -> void:
	match code:
		KEY_UP, KEY_W: choose(chosen - 1)
		KEY_DOWN, KEY_S: choose(chosen + 1)
		KEY_PAGEUP: choose(chosen - shown())
		KEY_PAGEDOWN: choose(chosen + shown())
		KEY_HOME: choose(0)
		KEY_END: choose(all.size() - 1)
		KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE:
			if not echo:
				left.emit()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


## The menu is as large as the window and scaled up.
func _whole() -> Vector2:
	return get_viewport_rect().size / BagScreen.zoom_for(get_viewport_rect().size)


func _draw() -> void:
	var whole := _whole()
	_write(Vector2(LEFT, 26), "Patch notes", BagScreen.INK)
	_write(Vector2(LEFT, 40), "Times are Pacific", BagScreen.DIM)
	draw_rect(Rect2(LEFT, 49, whole.x - LEFT * 2.0, 1), BagScreen.LINE)
	draw_rect(back_box(), Color(BagScreen.LINE, 0.45))
	_write(back_box().position + Vector2(8, 11), "Back", BagScreen.INK)
	if all.is_empty():
		_write(Vector2(LEFT, TOP + 11.0), "Nothing written down yet.", BagScreen.DIM)
		return
	for i in range(first, mini(first + shown(), all.size())):
		var at := box(i)
		if i == chosen:
			draw_rect(at, Color(BagScreen.LINE, 0.45))
			draw_rect(Rect2(at.position, Vector2(2, at.size.y)), BagScreen.INK)
		_write(at.position + Vector2(8, 11), all[i].version, BagScreen.DIM)
		_write(at.position + Vector2(TITLE_AT, 11), all[i].title, BagScreen.INK if i == chosen else BagScreen.DIM)
		if is_rough(all[i]):
			_write(at.position + Vector2(LIST_WIDE - wide_of(ROUGH) - 5.0, 11), ROUGH, ROUGH_INK)
	_draw_bar()
	var one: Dictionary = all[chosen]
	_write(Vector2(NOTES_AT, TOP + 11.0), one.title, BagScreen.INK)
	var named: String = "Version " + one.version
	_write(Vector2(NOTES_AT, TOP + 25.0), named, BagScreen.DIM)
	if is_rough(one):
		_write(Vector2(NOTES_AT + wide_of(named + "  "), TOP + 25.0), "Rough version, not fully checked yet", ROUGH_INK)
	var y := TOP + 46.0
	for note: String in one.notes:
		draw_rect(Rect2(NOTES_AT, y - 5.0, 3, 3), BagScreen.DIM)
		for line in wrapped(note):
			_write(Vector2(NOTES_AT + 10.0, y), line, BagScreen.INK)
			y += LINE
		y += 4.0


## Where in the list one is.
func _draw_bar() -> void:
	if all.size() <= shown():
		return
	var tall := shown() * ROW
	var x := LEFT + LIST_WIDE + 4.0
	draw_rect(Rect2(x, TOP, 2, tall), Color(BagScreen.LINE, 0.45))
	draw_rect(Rect2(x, TOP + tall * first / all.size(), 2, tall * shown() / all.size()), BagScreen.DIM)


## A note in lines that fit beside the list.
func wrapped(note: String) -> PackedStringArray:
	var wide := _whole().x - NOTES_AT - 10.0 - LEFT
	var lines := PackedStringArray()
	var line := ""
	for word in note.split(" ", false):
		var longer := word if line.is_empty() else line + " " + word
		if line and wide_of(longer) > wide:
			lines.append(line)
			longer = word
		line = longer
	lines.append(line)
	return lines


## How far down the notes of a version reach.
func depth(one: Dictionary) -> float:
	var y := TOP + 46.0
	for note: String in one.notes:
		y += wrapped(note).size() * LINE + 4.0
	return y


static func wide_of(what: String) -> float:
	return BagScreen.FONT.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


func _write(at: Vector2, what: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at + Vector2.ONE, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.6))
	draw_string(BagScreen.FONT, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
