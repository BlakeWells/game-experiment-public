class_name MapLook
extends RefCounted
## How the map maker looks: the letters and colours of the game's own menus, on Godot's buttons and lists.

const INK := BagScreen.INK
const DIM := BagScreen.DIM
const LINE := BagScreen.LINE
const BACK := Color("0e1014")
const PANEL := Color("171a20")
const FIELD := Color("0b0d10")
const LIT := Color("2b313a")
const PICKED := Color("f0d27a")
const BAD := Color("d0674a")
const GOOD := Color("7fd08a")
const TEXT := 10

static var _theme: Theme


## Whole numbers, so that letters stay sharp. Smaller than in the game: there is more to show.
static func zoom_for(window: Vector2) -> float:
	return clampf(floorf(window.y / 460.0), 1.0, 5.0) if window.y >= 900.0 else (2.0 if window.x >= 1180.0 and window.y >= 640.0 else 1.0)


static func theme() -> Theme:
	if _theme:
		return _theme
	var all := Theme.new()
	all.default_font = BagScreen.FONT
	all.default_font_size = TEXT
	for kind: String in ["Button", "CheckBox"]:
		all.set_stylebox("normal", kind, _box(PANEL.lightened(0.05), LINE.darkened(0.35)))
		all.set_stylebox("hover", kind, _box(LIT, LINE))
		all.set_stylebox("pressed", kind, _box(LIT.lightened(0.1), PICKED))
		all.set_stylebox("hover_pressed", kind, _box(LIT.lightened(0.15), PICKED))
		all.set_stylebox("disabled", kind, _box(PANEL, PANEL))
		all.set_stylebox("focus", kind, _box(Color.TRANSPARENT, Color(INK, 0.5)))
		all.set_color("font_color", kind, INK)
		all.set_color("font_hover_color", kind, Color.WHITE)
		all.set_color("font_pressed_color", kind, PICKED)
		all.set_color("font_hover_pressed_color", kind, PICKED)
		all.set_color("font_disabled_color", kind, Color(DIM, 0.5))
	for kind: String in ["LineEdit", "TextEdit"]:
		all.set_stylebox("normal", kind, _box(FIELD, LINE.darkened(0.2)))
		all.set_stylebox("focus", kind, _box(Color.TRANSPARENT, PICKED))
		all.set_stylebox("read_only", kind, _box(PANEL, LINE.darkened(0.4)))
		all.set_color("font_color", kind, INK)
		all.set_color("font_placeholder_color", kind, Color(DIM, 0.8))
		all.set_color("caret_color", kind, PICKED)
		all.set_color("selection_color", kind, Color(LINE, 0.8))
	all.set_constant("minimum_character_width", "LineEdit", 2)
	all.set_color("font_color", "Label", INK)
	all.set_constant("line_spacing", "Label", 2)
	all.set_stylebox("panel", "PanelContainer", _box(PANEL, LINE.darkened(0.4), 5))
	all.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	for side: String in ["VScrollBar", "HScrollBar"]:
		all.set_stylebox("scroll", side, _bar(FIELD))
		for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			all.set_stylebox(state, side, _bar(LINE if state == "grabber" else DIM))
	for kind: String in ["VBoxContainer", "HBoxContainer"]:
		all.set_constant("separation", kind, 3)
	for kind: String in ["HFlowContainer", "GridContainer"]:
		all.set_constant("h_separation", kind, 3)
		all.set_constant("v_separation", kind, 3)
	var tip := _box(Color("22262d"), LINE, 4)
	all.set_stylebox("panel", "TooltipPanel", tip)
	all.set_color("font_color", "TooltipLabel", INK)
	_theme = all
	return all


static func _box(fill: Color, edge: Color, room := 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.anti_aliasing = false
	box.content_margin_left = room + 1.0
	box.content_margin_right = room + 1.0
	box.content_margin_top = room - 1.0
	box.content_margin_bottom = room - 1.0
	return box


static func _bar(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.anti_aliasing = false
	box.content_margin_left = 2.0
	box.content_margin_right = 2.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box


static func button(words: String, does: Callable, tip := "") -> Button:
	var one := Button.new()
	one.text = words
	one.tooltip_text = tip
	one.focus_mode = Control.FOCUS_NONE
	one.alignment = HORIZONTAL_ALIGNMENT_LEFT
	one.clip_text = false
	one.pressed.connect(does)
	return one


## One that stays down. `does` is called with whether it is.
static func switch(words: String, on: bool, does: Callable, tip := "") -> Button:
	var one := Button.new()
	one.toggle_mode = true
	one.button_pressed = on
	one.tooltip_text = tip
	one.focus_mode = Control.FOCUS_NONE
	one.alignment = HORIZONTAL_ALIGNMENT_LEFT
	one.text = words
	one.toggled.connect(does)
	return one


static func label(words: String, color := INK, wraps := false) -> Label:
	var one := Label.new()
	one.text = words
	one.add_theme_color_override("font_color", color)
	if wraps:
		one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		one.custom_minimum_size.x = 40.0
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return one


static func head(words: String) -> Label:
	var one := label(words, PICKED)
	return one


static func row(all: Array) -> HBoxContainer:
	var box := HBoxContainer.new()
	for one: Control in all:
		box.add_child(one)
	return box


static func flow(all: Array) -> HFlowContainer:
	var box := HFlowContainer.new()
	for one: Control in all:
		box.add_child(one)
	return box


static func wide(one: Control) -> Control:
	one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return one


static func gap(tall := 4.0) -> Control:
	var one := Control.new()
	one.custom_minimum_size.y = tall
	return one


static func scroll(inside: Control) -> ScrollContainer:
	var box := ScrollContainer.new()
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(inside)
	return box


static func empty(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Without letters that the font does not have.
static func plain(words: String) -> String:
	var out := ""
	for letter in words:
		out += letter if letter.unicode_at(0) < 127 else "?"
	return out
