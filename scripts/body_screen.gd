class_name BodyScreen
extends Control
## The survivor looks over their own body. A figure with six limbs, what is wrong with the chosen one and
## what helps against it with the things at hand. It hangs beside the survivor, and the game goes on.

const FIGURE := Vector2(52, 116)
const LIST := 158.0
const HEIGHT := 142.0 # with many wounds on one limb it grows, and then the wheel moves the list
const FOOT := 17.0
const ROW := 14.0
const FINE := Color("727a80")
const HEALING := Color("7fa88a")
const HURT := Color("c08a4a")
const BAD := Color("b8554a")
const FONT := preload("res://art/pixel_font.fnt")

var game: Game
var chosen := ""
var _frame := Rect2()
var _side := 1.0
var _scale := 1.0
var _shapes := {}
var _pictures := {}
var _step := ""
var _injury: Body.Injury
## How far the list is scrolled, and how far it can be.
var _scrolled := 0.0
var _hidden := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Not before it is looked at: only then it is known who this is.
func _get_figure() -> void:
	if _pictures:
		return
	for part: String in Body.PARTS:
		_pictures[part] = load("res://art/ui/%sbody_%s.png" % ["w_" if Careers.is_woman else "", part])
		_shapes[part] = (_pictures[part] as Texture2D).get_image()


func open() -> void:
	_get_figure()
	visible = true
	_stop()
	chosen = ""
	for part: String in Body.PARTS: # the worst first
		if game.body.at(part) and (chosen == "" or _urgency(part) > _urgency(chosen)):
			chosen = part
	_scrolled = 0.0
	_side = 1.0 if _body(Vector2.ZERO).x <= _size().x / 2.0 + 1.0 else -1.0
	_hang(1.0)


func close() -> void:
	visible = false
	_stop()


func is_busy() -> bool:
	return Handwork.is_going_on()


func _stop() -> void:
	_injury = null
	_step = ""


func _process(delta: float) -> void:
	if not visible:
		return
	_scale = BagScreen.zoom_for(get_viewport_rect().size)
	_hang(1.0 - exp(-delta * 12.0))
	if not is_busy():
		_stop()
	queue_redraw()


func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if not visible or click == null:
		return
	get_viewport().set_input_as_handled()
	if click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_scrolled = clampf(_scrolled + (ROW if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -ROW), 0.0, _hidden)
		return
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or is_busy():
		return
	var at := click.position / _scale
	var part := part_at(at)
	if part != "":
		chosen = part
		_scrolled = 0.0
		return
	for row: Array in _rows_shown():
		if row[0] == "step" and (row[1] as Rect2).has_point(at) and row[4]:
			_injury = row[2]
			_step = row[3]
			WoundWork.treat(game, _injury, _step, self)
		elif row[0] == "bag" and (row[1] as Rect2).has_point(at):
			TransfusionWork.begin(game, self)


func part_at(at: Vector2) -> String:
	var point := Vector2i((at - _figure()).floor())
	# A little around a limb counts too: they are thin.
	for reach: Vector2i in [Vector2i.ZERO, Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		for part: String in _shapes:
			var on := point + reach
			if Rect2i(Vector2i.ZERO, Vector2i(FIGURE)).has_point(on) and (_shapes[part] as Image).get_pixelv(on).a > 0.0:
				return part
	return ""


## Everything in the list, from top to bottom: ["words", place, text, color] or
## ["step", rectangle, injury, step, whether it can be done], or ["bag", rectangle] for a blood bag.
func rows() -> Array:
	var all := []
	var left := _frame.position.x + FIGURE.x + 16.0
	var y := _frame.position.y + 10.0 - _scrolled
	if chosen == "":
		all.append(["words", Vector2(left, y), ("Nothing wrong with me." if game.needs.stage("blood") == 0 else "No open wound.") if game.body.injuries.is_empty() else "Where does it hurt?", BagScreen.INK])
		_add_felt(all, left, _add_blood(all, left, y + ROW))
		return all
	all.append(["words", Vector2(left, y), Body.PARTS[chosen].to_upper(), BagScreen.DIM])
	y += ROW + 2.0
	var injuries := game.body.at(chosen)
	injuries.sort_custom(func(a: Body.Injury, b: Body.Injury) -> bool: return _need(a) > _need(b))
	if injuries.is_empty():
		all.append(["words", Vector2(left, y), "Nothing wrong here.", BagScreen.INK])
		y += ROW
	for injury in injuries:
		all.append(["words", Vector2(left, y), injury.name(), _color(injury)])
		y += ROW - 2.0
		all.append(["words", Vector2(left, y), injury.words(), BagScreen.DIM])
		y += 5.0
		for step in injury.steps():
			all.append(["step", Rect2(left - 2.0, y, LIST - 6.0, ROW - 1.0), injury, step, Body.supply(step, game.inventory) != null])
			y += ROW
		y += ROW
	_add_felt(all, left, _add_blood(all, left, y))
	return all


## How much blood is left, once that can be felt, and a bag of it if there is one at hand.
func _add_blood(all: Array, left: float, y: float) -> float:
	var needs := game.needs
	if needs.stage("blood") > 0:
		all.append(["words", Vector2(left, y), "%s of blood left." % needs.blood_words(), BAD if needs.levels.blood < Needs.TOO_THIN else HURT])
		y += 5.0
	if TransfusionWork.is_needed(game) and game.inventory.has("blood_bag"):
		all.append(["bag", Rect2(left - 2.0, y, LIST - 6.0, ROW - 1.0)])
		y += ROW
	return y + (ROW if all[-1][0] == "bag" or needs.stage("blood") > 0 else 0.0)


## How dirty they are, if they are.
func _add_felt(all: Array, left: float, y: float) -> void:
	if game.traces.grime < 0.2 and game.traces.dirt < Traces.FILTHY:
		return
	for line in game.attention.wrapped(Mirror.felt(game), LIST - 6.0):
		all.append(["words", Vector2(left, y), line, BagScreen.DIM])
		y += ROW - 2.0


## Only what fits into the frame, above its last line.
func _rows_shown() -> Array:
	return rows().filter(func(row: Array) -> bool:
		if row[0] == "words":
			return row[1].y > _frame.position.y + 6.0 and row[1].y < _frame.end.y - FOOT - 2.0
		return (row[1] as Rect2).position.y > _frame.position.y and (row[1] as Rect2).end.y < _frame.end.y - FOOT)


func _color(injury: Body.Injury) -> Color:
	if injury.is_bad():
		return BAD
	return HEALING if injury.is_treated() else HURT


func _urgency(part: String) -> float:
	var most := 0.0
	for injury in game.body.at(part):
		most = maxf(most, _need(injury))
	return most


func _need(injury: Body.Injury) -> float:
	return 1.0 if injury.is_treated() else 2.0 + injury.bleeding() * 20.0 + (1.0 if injury.infected else 0.0)


func _size() -> Vector2:
	return (get_viewport_rect().size / _scale).floor()


## A point of the survivor's body, measured from the middle, on this screen.
func _body(from_middle: Vector2) -> Vector2:
	_scale = BagScreen.zoom_for(get_viewport_rect().size)
	return game.screen.to_screen(game.survivor.position + from_middle) / _scale


func _hang(share: float) -> void:
	var x := _body(Vector2.ZERO).x
	var wide := FIGURE.x + LIST + 16.0
	var gap := _body(Vector2(BagScreen.BODY, 0)).x - x
	if absf(x - _size().x / 2.0) > 45.0:
		_side = 1.0 if x < _size().x / 2.0 else -1.0
	var left := clampf(x + gap if _side > 0.0 else x - gap - wide, 6.0, _size().x - wide - 6.0)
	var needs := _length()
	var high := clampf(needs, HEIGHT, _size().y - 34.0)
	_hidden = maxf(needs - high, 0.0)
	_scrolled = minf(_scrolled, _hidden)
	var top := floorf(clampf(_body(Vector2(0, -30)).y - high / 2.0, 24.0, _size().y - high - 10.0))
	_frame = Rect2(lerpf(_frame.position.x, left, share), top, wide, high)


## How high the frame has to be for the whole list.
func _length() -> float:
	var end := 0.0
	for row: Array in rows():
		end = maxf(end, row[1].y + 4.0 if row[0] == "words" else (row[1] as Rect2).end.y + 2.0)
	return ceilf(end + _scrolled - _frame.position.y + FOOT)


func _figure() -> Vector2:
	return (_frame.position + Vector2(4, 4)).floor()


## Where a point of this screen is in the window, for clicking it.
func on_screen(at: Vector2) -> Vector2:
	return at * _scale


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _scale)
	var frame := Rect2(_frame.position.floor(), _frame.size)
	var pointer := get_local_mouse_position() / _scale
	draw_rect(frame, Color(BagScreen.FILL, 0.84))
	var chest := _body(Vector2(6.0 * _side, -20)).floor()
	var edge := frame.position.x if _side > 0.0 else frame.end.x
	draw_rect(Rect2(minf(chest.x, edge), chest.y, absf(edge - chest.x), 1), Color(BagScreen.INK, 0.4))
	draw_rect(Rect2(chest - Vector2.ONE, Vector2(3, 3)), Color(BagScreen.INK, 0.8))
	var over := part_at(pointer)
	for part: String in Body.PARTS:
		var color := FINE
		for injury in game.body.at(part):
			if color == FINE or _color(injury) == BAD or color == HEALING:
				color = _color(injury)
		if part == chosen or part == over:
			color = color.lightened(0.35 if part == chosen else 0.18)
		draw_texture(_pictures[part], _figure(), color)
	draw_rect(Rect2(frame.position.x + FIGURE.x + 9.0, frame.position.y + 5.0, 1, frame.size.y - 10.0), Color(BagScreen.LINE, 0.6))
	if _hidden > 0.0:
		var tall := frame.size.y - 10.0
		draw_rect(Rect2(frame.end.x - 3.0, frame.position.y + 5.0 + roundf(tall * _scrolled / (tall + _hidden)), 1, roundf(tall * tall / (tall + _hidden))), BagScreen.DIM)
	for row: Array in _rows_shown():
		if row[0] == "words":
			_write((row[1] as Vector2).floor(), row[2], row[3])
		elif row[0] == "bag":
			_draw_bag((row[1] as Rect2), pointer)
		else:
			_draw_step(row, pointer)
	_write(Vector2(frame.position.x + FIGURE.x + 16.0, frame.end.y - 6.0).floor(), game.body.effect(chosen), HURT)
	if game.body.at(chosen).is_empty():
		Stats.draw(self, Vector2(frame.position.x + FIGURE.x + 16.0, frame.position.y + 62.0).floor(), Stats.levels, BagScreen.INK, BagScreen.DIM, true)
	# Overall health and blood, along the bottom of the figure.
	StatusIcons.draw_bar(self, "blood", Vector2(_figure().x, frame.end.y - 7.0), FIGURE.x, game.needs.levels.blood)
	StatusIcons.draw_bar(self, "health", Vector2(_figure().x, frame.end.y - 12.0), FIGURE.x, game.needs.levels.health)


func _draw_bag(place: Rect2, pointer: Vector2) -> void:
	var box := Rect2(place.position.floor(), place.size)
	draw_rect(box, Color(1, 1, 1, 0.14 if not is_busy() and box.has_point(pointer) else 0.07))
	var work := Handwork.current as TransfusionWork if is_busy() else null
	if work:
		draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * work.share), box.size.y)), Color(HEALING, 0.4))
	_write(box.position + Vector2(4, 9), "Give myself blood", BagScreen.INK)
	var with := (Item.ALL.blood_bag.name as String).to_lower()
	_write(box.position + Vector2(box.size.x - FONT.get_string_size(with, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x - 4.0, 9), with, BagScreen.DIM)


func _draw_step(row: Array, pointer: Vector2) -> void:
	var box := Rect2((row[1] as Rect2).position.floor(), (row[1] as Rect2).size)
	var able: bool = row[4]
	var doing: bool = row[2] == _injury and row[3] == _step
	draw_rect(box, Color(1, 1, 1, 0.14 if able and not is_busy() and box.has_point(pointer) else (0.07 if able else 0.02)))
	if doing and is_busy():
		draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * (Handwork.current as WoundWork).share), box.size.y)), Color(HEALING, 0.4))
	_write(box.position + Vector2(4, 9), Body.STEPS[row[3]].name, BagScreen.INK if able else BagScreen.LINE)
	var id: Variant = Body.supply(row[3], game.inventory)
	var with := "bare hands"
	if id == null:
		with = "no " + (Item.ALL[Body.STEPS[row[3]].with[0]].name as String).to_lower()
	elif id != "":
		with = (Item.ALL[id].name as String).to_lower()
	var wide := FONT.get_string_size(with, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_write(box.position + Vector2(box.size.x - wide - 4.0, 9), with, BagScreen.DIM if able else BagScreen.LINE)


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
