class_name MapCanvas
extends Control
## The place that is being changed, drawn with the things of the game itself, so that it looks as it will. The mouse picks
## things and moves them. Whatever is done to the map goes through MapEditor, which can undo it.

signal picked
signal room_picked

const HIGH := 400.0
## From the top of the walls to the lower edge.
const WALLS := 290.0
const VIEWS := [0.5, 1.0, 1.5, 2.0, 3.0, 4.0]
## A thing that is dragged keeps its height until the mouse is so far above or below it.
const STICKS := 14.0
const EDGE := 60.0
## The whole place in small, along the lower edge.
const STRIP := 9.0

var editor: MapEditor
var data := {}
var level: Level
## The things that are chosen, by their `of`.
var chosen: Array = []
## A piece from the palette under the mouse, or "".
var holds := ""
## Walls and floors are being changed, not things.
var rooms_mode := false
var room := -1
var shows_help := true
var view := 1.0

var _world := Node2D.new()
var _over := Control.new()
var _off := Vector2.ZERO
var _mouse := Vector2.ZERO
var _drags := ""
var _from := Vector2.ZERO
var _moved := Vector2.ZERO
var _lifted := {}
var _border := -1
var _band := Rect2()
var _boxes := {}
var _ghost: Texture2D
var _under: Array = []


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_world)
	add_child(_over)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("05060a"))
	if data.is_empty():
		return
	var sky := Rect2(to_screen(Vector2(starts(), 100.0)), Vector2(ends() - starts(), 200.0) * view)
	draw_rect(sky, Color("39465a")) # the city, behind the windows


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_over.size = size
		_settle()


# --- what is shown ---

func starts() -> float:
	return minf(data.level.get("start", 0.0), data.get("wall", {}).get("from", 0.0))


func ends() -> float:
	return MapLinks.width_of(data)


func to_place(at: Vector2) -> Vector2:
	return (at - _off) / view


func to_screen(at: Vector2) -> Vector2:
	return at * view + _off


func open(about: Dictionary, at := NAN) -> void:
	data = about
	chosen.clear()
	holds = ""
	room = -1
	refresh()
	fit(at)


## As large as it goes with the walls and the floor in view. The ceiling may be cut off.
func fit(at := NAN) -> void:
	if data.is_empty():
		return
	view = VIEWS[0]
	for one: float in VIEWS:
		if WALLS * one <= size.y:
			view = one
	look_at_x((starts() + ends()) / 2.0 if is_nan(at) else at)


func look_at_x(x: float) -> void:
	_off = Vector2(size.x / 2.0 - x * view, size.y - HIGH * view)
	_settle()


## Once more after anything has changed.
func refresh() -> void:
	if level:
		level.free()
		level = null
	if data.is_empty():
		return
	var painted: Texture2D = ImageTexture.create_from_image(WallPainter.paint(data)) if data.has("wall") else null
	level = MapCodec.build(data, painted)
	level.process_mode = Node.PROCESS_MODE_DISABLED
	_world.add_child(level)
	Soaked.new(null).fit_out(level)
	_boxes.clear()
	for node: Dictionary in data.nodes:
		var of: String = node.get("of", node.n)
		if node.n == "Wall" or node.has("in") or node.n == "FrontRail":
			continue
		if not _boxes.has(of):
			_boxes[of] = MapCatalogue.box_of_all(MapCatalogue.parts_of(data, of))
	chosen = chosen.filter(func(of: String) -> bool: return _boxes.has(of))
	_settle()


func _settle() -> void:
	if data.is_empty():
		return
	var wide := (ends() - starts()) * view
	if wide < size.x - EDGE:
		_off.x = (size.x - wide) / 2.0 - starts() * view
	else:
		_off.x = clampf(_off.x, size.x - EDGE - ends() * view, EDGE - starts() * view)
	if HIGH * view <= size.y:
		_off.y = (size.y - HIGH * view) / 2.0
	else:
		_off.y = clampf(_off.y, size.y - HIGH * view, 0.0)
	_off = _off.floor()
	_world.position = _off
	_world.scale = Vector2.ONE * view
	queue_redraw()
	_over.queue_redraw()


func zoom(by: int, at := Vector2(NAN, NAN)) -> void:
	var i := clampi(VIEWS.find(view) + by, 0, VIEWS.size() - 1)
	var middle := size / 2.0 if is_nan(at.x) else at
	var spot := to_place(middle)
	view = VIEWS[i]
	_off = middle - spot * view
	_settle()


## Looks further left or right.
func pan(by: float) -> void:
	_off.x += by
	_settle()


func choose_all() -> void:
	chosen = _boxes.keys()
	picked.emit()
	_over.queue_redraw()


func hold(piece: String) -> void:
	holds = piece
	_ghost = MapCatalogue.picture(piece) if piece else null
	chosen.clear()
	picked.emit()
	_over.queue_redraw()


# --- the mouse ---

func _gui_input(event: InputEvent) -> void:
	if data.is_empty():
		return
	if event is InputEventMouseMotion:
		_mouse = event.position
		_move(event)
		_over.queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_mouse = event.position
		_click(event)
		accept_event()


func _click(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if not event.pressed:
				return
			var up := event.button_index == MOUSE_BUTTON_WHEEL_UP
			if event.shift_pressed or event.ctrl_pressed:
				_off.x += 120.0 if up else -120.0
				_settle()
			else:
				zoom(1 if up else -1, event.position)
		MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
			_off.x += 80.0 if event.button_index == MOUSE_BUTTON_WHEEL_LEFT else -80.0
			_settle()
		MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_drags = "view"
				_from = event.position
				_moved = Vector2.ZERO
			else:
				_drags = ""
				if event.button_index == MOUSE_BUTTON_RIGHT and _moved.length() < 4.0:
					if holds:
						hold("")
					else:
						chosen.clear()
						picked.emit()
		MOUSE_BUTTON_LEFT:
			grab_focus()
			if event.pressed:
				_press(event)
			else:
				_release(event)


## Along the lower edge: click or pull to look somewhere else.
func _look_along() -> void:
	var x := lerpf(starts(), ends(), clampf(_mouse.x / size.x, 0.0, 1.0))
	_off.x = size.x / 2.0 - x * view
	_settle()


func _press(event: InputEventMouseButton) -> void:
	if event.position.y > size.y - STRIP:
		_drags = "strip"
		_look_along()
		return
	var at := to_place(event.position)
	_from = event.position
	_moved = Vector2.ZERO
	if rooms_mode:
		_border = _border_at(at.x)
		if _border >= 0:
			_drags = "border"
		else:
			room = WallPainter.room_at(data.wall, at.x) if data.has("wall") else -1
			room_picked.emit()
		return
	if holds:
		editor.put_piece(holds, _hold_spot(), event.shift_pressed)
		return
	var hit := things_at(at)
	if hit.is_empty():
		if not event.shift_pressed:
			chosen.clear()
			picked.emit()
		_drags = "band"
		return
	var one: String = hit[0]
	if event.shift_pressed:
		if one in chosen:
			chosen.erase(one)
		else:
			chosen.append(one)
	elif hit.any(func(of: String) -> bool: return of in chosen): # what is chosen already is moved, or gives way to what is below it when nothing moves
		_under = hit
	else:
		chosen = [one]
	picked.emit()
	_drags = "things"
	_lift()


func _lift() -> void:
	_lifted.clear()
	for of: String in chosen:
		for node: Dictionary in MapCatalogue.parts_of(data, of):
			if not node.has("in") and level.has_node(NodePath(node.n)):
				var shown: Node = level.get_node(NodePath(node.n))
				_lifted[shown] = shown.position


func _move(event: InputEventMouseMotion) -> void:
	var by := event.position - _from
	match _drags:
		"strip": _look_along()
		"view":
			_moved += event.relative
			_off += event.relative
			_settle()
		"things":
			if _moved == Vector2.ZERO and by.length() < 3.0:
				return
			_moved = _whole(by / view, event.alt_pressed)
			for node: Node in _lifted:
				node.position = _lifted[node] + _moved
		"band":
			_band = Rect2(to_place(_from), (event.position - _from) / view).abs()
		"border":
			_moved = Vector2(by.x / view, 0)


func _whole(by: Vector2, free: bool) -> Vector2:
	return Vector2(roundf(by.x), 0.0 if absf(by.y) < STICKS and not free else roundf(by.y))


func _release(_event: InputEventMouseButton) -> void:
	var was := _drags
	_drags = ""
	match was:
		"things":
			_lifted.clear()
			if _moved != Vector2.ZERO:
				editor.move_things(chosen, _moved)
			elif _under.size() > 1:
				var i := -1
				for k in _under.size():
					if _under[k] in chosen:
						i = k
				chosen = [_under[(i + 1) % _under.size()]]
				picked.emit()
			_under = []
		"band":
			if _band.size.length() > 6.0:
				for of: String in _boxes:
					if _band.encloses(_boxes[of]) and not of in chosen:
						chosen.append(of)
				picked.emit()
			_band = Rect2()
		"border":
			if _moved.x:
				editor.move_border(_border, _border_x(_border) + _moved.x)
			_border = -1
	_moved = Vector2.ZERO
	_over.queue_redraw()


## Everything under a spot, the smallest first: big things are easy to hit beside the small ones on them.
func things_at(at: Vector2) -> Array:
	var hit := _boxes.keys().filter(func(of: String) -> bool: return (_boxes[of] as Rect2).grow(1.0).has_point(at) and (shows_help or not _is_help(of)))
	hit.sort_custom(func(a: String, b: String) -> bool: return _boxes[a].get_area() < _boxes[b].get_area())
	return hit


func _is_help(of: String) -> bool:
	return MapCatalogue.parts_of(data, of).all(func(node: Dictionary) -> bool: return node.k in ["Marker2D", "pixel_light", "look_at"])


func _hold_spot() -> Vector2:
	var at := to_place(_mouse)
	var usual: float = MapCatalogue.piece(holds).get("y", 300.0)
	var size_now: Array = MapCatalogue.piece(holds).get("size", [0, 0])
	var free := Input.is_key_pressed(KEY_ALT)
	var middle: float = at.y + size_now[1] / 2.0
	return Vector2(roundf(at.x), roundf(middle) if free else usual)


# --- walls between rooms ---

func _border_x(i: int) -> float:
	return data.wall.rooms[i].to


func _border_at(x: float) -> int:
	if not data.has("wall"):
		return -1
	for i in data.wall.rooms.size() - 1:
		if absf(_border_x(i) + 6.0 - x) < 10.0 / minf(view, 1.0):
			return i
	return -1


# --- on top of it ---

func _draw_over() -> void:
	if data.is_empty():
		return
	_draw_on_top()
	_draw_strip()


func _draw_strip() -> void:
	var by := size.x / (ends() - starts())
	_over.draw_rect(Rect2(0, size.y - STRIP, size.x, STRIP), Color(MapLook.FIELD, 0.95))
	for of: String in _boxes:
		var box: Rect2 = _boxes[of]
		if box.size.x > 30.0:
			_over.draw_rect(Rect2((box.position.x - starts()) * by, size.y - STRIP + 2.0, box.size.x * by, STRIP - 4.0), Color(MapLook.PICKED if of in chosen else MapLook.LINE, 0.5))
	for room_there: Dictionary in data.get("wall", {}).get("rooms", []).slice(1):
		_over.draw_rect(Rect2((room_there.from - starts()) * by, size.y - STRIP, 1, STRIP), MapLook.INK)
	var from := maxf((to_place(Vector2.ZERO).x - starts()) * by, 0.0)
	var to := minf((to_place(size).x - starts()) * by, size.x)
	_over.draw_rect(Rect2(from + 1.0, size.y - STRIP, to - from - 1.0, STRIP), MapLook.PICKED, false, 1.0)


func _draw_on_top() -> void:
	for x: float in [data.level.get("walk_from", 24.0), data.level.get("walk_to", 1656.0)]: # nobody walks further than this
		var at := to_screen(Vector2(x, 296.0))
		_over.draw_rect(Rect2(at, Vector2(1, 46.0 * view)), Color(MapLook.BAD, 0.8))
	if rooms_mode:
		_draw_rooms()
		return
	if shows_help:
		for node: Dictionary in data.nodes:
			if node.k in ["Marker2D", "pixel_light", "look_at"] and not node.has("in"):
				_draw_help(node)
	if _drags == "" and not holds and _mouse != Vector2.ZERO:
		var hit := things_at(to_place(_mouse))
		if hit:
			_frame(_boxes[hit[0]], Color(MapLook.INK, 0.6))
			_write(to_screen(_boxes[hit[0]].position) - Vector2(0, 3), MapCatalogue.label_of(data, hit[0]), MapLook.INK)
	for of: String in chosen:
		if _boxes.has(of):
			var box: Rect2 = _boxes[of]
			box.position += _moved if _drags == "things" else Vector2.ZERO
			_frame(box, MapLook.PICKED)
	if _drags == "band":
		_over.draw_rect(Rect2(to_screen(_band.position), _band.size * view), Color(MapLook.INK, 0.5), false, 1.0)
	if holds and _ghost and Rect2(Vector2.ZERO, size).has_point(_mouse):
		var at := _hold_spot()
		var nodes := MapCatalogue.make(holds, at, {})
		var box := MapCatalogue.box_of_all(nodes)
		_over.draw_texture_rect(_ghost, Rect2(to_screen(box.position), _ghost.get_size() * view), false, Color(1, 1, 1, 0.7))
		_frame(box, MapLook.PICKED)


func _draw_help(node: Dictionary) -> void:
	var at := to_screen(MapCodec.place_of(node))
	match node.k:
		"Marker2D":
			_over.draw_rect(Rect2(at - Vector2(0, 20), Vector2(1, 20)), Color(MapLook.GOOD, 0.8))
			_over.draw_rect(Rect2(at - Vector2(0, 20), Vector2(7, 5)), Color(MapLook.GOOD, 0.8))
		"pixel_light":
			var color: Color = MapCodec.to_value(node.p.get("color", {"rgba": [1.0, 1.0, 0.95, 1.0]}))
			_over.draw_circle(at, 4.0, Color(color, 0.9), false, 1.0)
			_over.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), color)
		"look_at":
			_over.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(MapLook.INK, 0.6), false, 1.0)


func _draw_rooms() -> void:
	if not data.has("wall"):
		return
	var top := 80.0
	for i in data.wall.rooms.size():
		var one: Dictionary = data.wall.rooms[i]
		var box := Rect2(one.from, top, one.to - one.from, 262.0)
		if i == room:
			_frame(box, MapLook.PICKED)
		_write(to_screen(box.position) + Vector2(4, 12), "Room %d" % (i + 1), MapLook.PICKED if i == room else MapLook.INK)
		if i < data.wall.rooms.size() - 1:
			var x := _border_x(i) + 6.0 + (_moved.x if _drags == "border" and i == _border else 0.0)
			var hot: bool = _border_at(to_place(_mouse).x) == i or i == _border
			_over.draw_rect(Rect2(to_screen(Vector2(x - 1.0, top)), Vector2(2.0, 262.0) * view), MapLook.PICKED if hot else MapLook.INK)
			_over.draw_rect(Rect2(to_screen(Vector2(x, 200.0)) - Vector2(5, 9), Vector2(10, 18)), MapLook.PICKED if hot else MapLook.INK)


func _frame(box: Rect2, color: Color) -> void:
	_over.draw_rect(Rect2(to_screen(box.position) - Vector2.ONE, box.size * view + Vector2.ONE * 2.0), color, false, 1.0)


func _write(at: Vector2, words: String, color: Color) -> void:
	at.y = maxf(at.y, 10.0)
	at.x = clampf(at.x, 2.0, maxf(size.x - 80.0, 2.0))
	words = MapLook.plain(words)
	_over.draw_string(BagScreen.FONT, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.8))
	_over.draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
