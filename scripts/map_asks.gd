class_name MapAsks
extends Control
## The one window that the map maker opens: a list to pick from, some words to write, or a yes. Esc or a click beside it
## closes it.

const WIDE := 300.0
const SHOWS := 400

var _box := PanelContainer.new()
var _inside := VBoxContainer.new()
var _then := Callable()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	add_child(_box)
	_box.add_child(_inside)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()
	accept_event()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	visible = false
	_then = Callable()
	get_viewport().gui_release_focus()


func _open(title: String, more: String, tall: float, wide := WIDE) -> void:
	MapLook.empty(_inside)
	_inside.add_child(MapLook.head(title))
	if more:
		_inside.add_child(MapLook.label(more, MapLook.DIM, true))
	_box.size = Vector2(minf(wide, size.x - 20.0), minf(tall, size.y - 20.0))
	_box.custom_minimum_size = _box.size
	_box.position = ((size - _box.size) / 2.0).floor()
	visible = true
	move_to_front()


func _answer(value: Variant) -> void:
	var then := _then
	close()
	if then.is_valid():
		then.call(value)


## `from`: [{label, value, note, picture}]. `then` is called with the value.
func pick(title: String, from: Array, then: Callable, more := "") -> void:
	_open(title, more, 60.0 + minf(from.size() * 21.0 + 24.0, 330.0))
	_then = then
	var rows := VBoxContainer.new()
	var fill := func(wanted: String) -> void:
		MapLook.empty(rows)
		var shown := 0
		for one: Dictionary in from:
			if wanted and not (one.label + " " + one.get("note", "")).to_lower().contains(wanted.to_lower()) or shown > SHOWS:
				continue
			shown += 1
			var line := MapLook.button(MapLook.plain(one.label) + ("   " + one.note if one.get("note", "") else ""), _answer.bind(one.value))
			if one.get("picture"):
				line.icon = one.picture
				line.expand_icon = true
				line.custom_minimum_size.y = 26.0
			rows.add_child(line)
	if from.size() > 9:
		var search := LineEdit.new()
		search.placeholder_text = "Search"
		search.text_changed.connect(fill)
		_inside.add_child(search)
		search.grab_focus.call_deferred()
	_inside.add_child(MapLook.scroll(rows))
	fill.call("")


## Several of a list. `on` has the values that are chosen already, `then` gets the new ones.
func pick_some(title: String, from: Array, on: Array, then: Callable, more := "") -> void:
	_open(title, more, 90.0 + minf(from.size() * 21.0, 300.0))
	_then = then
	var chosen := on.duplicate()
	var rows := VBoxContainer.new()
	for one: Dictionary in from:
		rows.add_child(MapLook.switch(MapLook.plain(one.label), one.value in chosen, func(yes: bool) -> void:
			chosen.erase(one.value)
			if yes:
				chosen.append(one.value)))
	_inside.add_child(MapLook.scroll(rows))
	_inside.add_child(MapLook.button("Done", func() -> void: _answer(chosen)))


func write(title: String, words: String, then: Callable, long := false, more := "") -> void:
	_open(title, more, 230.0 if long else 80.0 + (22.0 if more else 0.0), 380.0 if long else WIDE)
	_then = then
	if long:
		var field := TextEdit.new()
		field.text = words
		field.size_flags_vertical = Control.SIZE_EXPAND_FILL
		field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		_inside.add_child(field)
		_inside.add_child(MapLook.button("Done", func() -> void: _answer(field.text)))
		field.grab_focus.call_deferred()
		return
	var line := LineEdit.new()
	line.text = words
	line.select_all_on_focus = true
	line.text_submitted.connect(_answer)
	_inside.add_child(line)
	_inside.add_child(MapLook.button("Done", func() -> void: _answer(line.text)))
	line.grab_focus.call_deferred()


func confirm(title: String, more: String, yes: String, then: Callable) -> void:
	_open(title, more, 90.0)
	_then = func(_yes: bool) -> void: then.call()
	_inside.add_child(MapLook.row([MapLook.button(yes, _answer.bind(true)), MapLook.button("Leave it", close)]))


## Any number of fields at once: `build` fills the box and gets a callable that ends it with a value.
func form(title: String, more: String, tall: float, build: Callable, then: Callable) -> void:
	_open(title, more, tall)
	_then = then
	build.call(_inside, _answer)
