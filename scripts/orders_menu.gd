class_name OrdersMenu
extends Control
## The menu ORDERS (`game.orders_menu`): the middle mouse button held down over somebody, a door, a cabinet, a thing or just the floor. The
## list stands beside the mouse. The wheel, the mouse, the arrows and the numbers mark a line, and letting go gives that order; with
## nothing marked nothing happens. Pressed for only a moment it stays open, and a click gives the order. No gun is needed. Time goes on
## meanwhile, and so do the legs. OrderTargets says what is there and what can be done about it.
##
## With two or more people there is a tab ALL. X lights it up, and then the order is for the whole squad.
##
## An officer who waits for an answer gets it here as well, see Arrests.

const HEAD := "ORDERS"
## Seconds: shorter than that was only a click.
const CLICK := 0.25
const ROW := 15.0
const TOP := 15.0
const WIDE := 206.0
const SIDE := 12.0
const ALL := "ALL"
const ALL_KEY := "X"
const PICKED := Color("f2cf6b")
const BAD := Color("c8705a")

## [id, words, why not] for each row.
var rows := []
var chosen := -1
var target := {}
## The order that is chosen already, while the list asks who goes.
var asks := ""
## The order is for everybody who is with me.
var is_for_all := false
var title := ""
## Seconds since it opened, while the button that opened it is still down. Else -1.
var _held := -1.0
## The wheel or a key marked that line, so the mouse does not take it back by moving a little.
var _is_kept := false
var _targets: OrderTargets
var _at := Vector2.ZERO
var _game: Game


func _init(game: Game) -> void:
	_game = game
	_targets = OrderTargets.new(game)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func is_open() -> bool:
	return not rows.is_empty()


## The middle mouse button goes down or up. True when that was for this.
func button(down: bool) -> bool:
	if down:
		if is_open():
			return true
		if not _can_open():
			return false
		_open()
		_held = 0.0 if is_open() else -1.0
		return true
	if not is_open():
		return false
	var was_click := _held >= 0.0 and _held < CLICK
	_held = -1.0
	if chosen >= 0 or not was_click:
		_do_it()
	return true


func _can_open() -> bool:
	return _game.yelling.is_free() and not _game.is_busy_elsewhere() and not _game.survivor.is_hiding() and not _game.actions.visible and not _game.spectator.is_on() and OrderScreen.current(_game) == null and not _game._is_close_up()


func close() -> void:
	rows = []
	chosen = -1
	target = {}
	asks = ""
	is_for_all = false
	_held = -1.0
	_is_kept = false
	queue_redraw()


## Every frame.
func update(delta: float) -> void:
	if _held >= 0.0:
		_held += delta
	if is_open() and (not _can_open() or target.has("person") and not _is_there(target.person)):
		close()
	var is_asked := not is_open() and _game.alife.arrests.can_answer() and Conversation.current(_game) == null and not _game.bag_screen.visible
	visible = is_open() or is_asked
	if visible:
		scale = Vector2.ONE * BagScreen.zoom_for(_game.size)
		queue_redraw()


func _is_there(one: Variant) -> bool:
	return is_instance_valid(one) and _game.alife.place_of(one) == _game.level.scene_file_path


func _open() -> void:
	target = _targets.at_mouse()
	is_for_all = false
	_list()
	if rows.is_empty():
		_game.say(_game.alife.orders.nobody_here())
		close()
		return
	chosen = -1
	scale = Vector2.ONE * BagScreen.zoom_for(_game.size)
	var mouse := _game._mouse / scale
	var tall := TOP + rows.size() * ROW + 4.0
	_at = Vector2(mouse.x + SIDE if mouse.x + SIDE + WIDE < _game.size.x / scale.x - 4.0 else mouse.x - SIDE - WIDE, clampf(mouse.y - TOP - ROW * 0.5, 4.0, _game.size.y / scale.y - tall - 18.0)).floor()
	_game.sounds.play("cloth", _game, _game.survivor.world_x, 0.1)


func _list() -> void:
	title = target.title
	rows = []
	if target.kind != "person":
		if target.kind != "mate" and _game.alife.arrests.can_answer():
			title = _game.alife.arrests.who_asks().surname() + " waits for an answer"
			rows = [["comes", "REGROUP WITH ME", ""], ["own", "GO BACK TO YOUR TASKS", ""]]
		if target.whom:
			rows += _targets.rows(target)
			if is_for_all:
				title = "%s: %s" % ["Both" if target.whom.size() == 2 else "All %d" % target.whom.size(), target.get("called", title) if not target.kind in ["ground", "mate"] else "here"]
			elif not target.kind in ["ground", "mate"]: # who is going to do it
				title = "%s: %s" % [OrderScreen._short_name(Names.shown(target.whom[0])), title]
	else:
		rows = _targets.rows(target)


## The tab is there once there is more than one to give an order to. What is yelled at a stranger is not for my people.
func has_tab() -> bool:
	return is_open() and asks == "" and target.kind != "person" and _targets.squad(target).size() > 1


## The whole squad instead of whoever is nearest, and back again. The same line stays marked.
func toggle_all() -> void:
	if not has_tab():
		return
	var marked: String = rows[chosen][0] if chosen >= 0 else ""
	is_for_all = not is_for_all
	if is_for_all:
		target.few = target.whom
		target.whom = _targets.squad(target)
	else:
		target.whom = target.few
	target.erase("breaches")
	_list()
	chosen = rows.find_custom(func(row: Array) -> bool: return row[0] == marked)
	queue_redraw()


## At the right end of the head.
func _tab() -> Rect2:
	var wide := Words.width(ALL) + 8.0
	return Rect2(Vector2(WIDE - wide - 3.0, 2.0), Vector2(wide, TOP - 3.0))


static func name_of(one: Object) -> String:
	return Names.shown(one) if one is Person else Names.describe(one)


static func them(one: Object) -> String:
	return "her" if is_woman(one) else "him"


static func is_woman(one: Object) -> bool:
	if one is Convert:
		return one.looks().get("woman", false)
	return one is Folk and one.data.get("woman", false)


# --- choosing ----------------------------------------------------------------------------------------------------------------------

func _row_at(at: Vector2) -> int:
	var spot := at / scale - _at - Vector2(0, TOP)
	var row := floori(spot.y / ROW)
	return row if spot.x >= 0.0 and spot.x < WIDE and row >= 0 and row < rows.size() else -1


func points_at(mouse: Vector2) -> void:
	if not is_open():
		return
	var row := _row_at(mouse)
	if row >= 0 or not _is_kept:
		chosen = row
		_is_kept = false


func step(by: int) -> void:
	_is_kept = true
	chosen = posmod(chosen + by, rows.size()) if chosen >= 0 else (0 if by > 0 else rows.size() - 1)


## A key while it is open. True when that was for it.
func press_key(key: Key) -> bool:
	if not is_open():
		return false
	match key:
		KEY_UP: step(-1)
		KEY_DOWN: step(1)
		KEY_ENTER, KEY_KP_ENTER: _do_it()
		KEY_ESCAPE: close()
		KEY_X: toggle_all()
		_:
			if key < KEY_1 or key > KEY_9:
				return false
			if key - KEY_1 < rows.size():
				chosen = key - KEY_1
				_do_it()
	return true


func click() -> void:
	if has_tab() and _tab().grow(2.0).has_point(_game._mouse / scale - _at):
		toggle_all()
		return
	points_at(_game._mouse)
	_do_it()


## What is marked. Whatever cannot be done now is not said.
func _do_it() -> void:
	if chosen < 0:
		close()
		return
	var row: Array = rows[chosen]
	var at := target
	var what := asks
	var everybody := is_for_all
	if what == "" and not everybody and row[2] == "" and _asks_who(row[0]):
		return
	close()
	if row[2]:
		return
	if what:
		_targets.do_it(at, what, row[3])
		return
	if row[0] in ["comes", "own"]:
		_game.alife.arrests.answer(row[0] == "comes")
	else:
		_targets.do_it(at, row[0], at.whom if everybody else [])


## More than one could go: the list stays and asks which of them. Everybody is marked, so one more click is enough.
func _asks_who(what: String) -> bool:
	var who := _targets.asks_who(target, what)
	if who.is_empty():
		return false
	asks = what
	rows = who
	title = "Who goes in?"
	chosen = 0
	_held = -1.0
	_is_kept = true
	_at.y = minf(_at.y, _game.size.y / scale.y - TOP - rows.size() * ROW - 22.0)
	queue_redraw()
	return true


# --- the look ---------------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if not is_open():
		if _game.alife.arrests.who_asks():
			_draw_question()
		return
	var tall := TOP + rows.size() * ROW + 4.0
	draw_rect(Rect2(_at, Vector2(WIDE, tall)), Color(0.045, 0.05, 0.062, 0.93))
	draw_rect(Rect2(_at + Vector2(0.5, 0.5), Vector2(WIDE - 1.0, tall - 1.0)), Color(BagScreen.LINE, 0.9), false, 1.0)
	_write(_at + Vector2(6, 11), HEAD, PICKED)
	var beside := Words.width(HEAD) + 12.0
	_write(_at + Vector2(beside, 11), _fitting(title, WIDE - beside - 6.0 - (_tab().size.x + 14.0 if has_tab() else 0.0)), BagScreen.DIM)
	if has_tab():
		var tab := _tab()
		tab.position += _at
		if is_for_all:
			draw_rect(tab, PICKED)
		else:
			draw_rect(Rect2(tab.position + Vector2(0.5, 0.5), tab.size - Vector2.ONE), Color(BagScreen.DIM, 0.7), false, 1.0)
		_write(tab.position + Vector2(4, 9), ALL, Color(0.045, 0.05, 0.062) if is_for_all else BagScreen.INK)
		_write(tab.position + Vector2(-10, 9), ALL_KEY, PICKED if is_for_all else BagScreen.DIM)
	for i in rows.size():
		var at := _at + Vector2(0, TOP + i * ROW)
		var off: bool = rows[i][2] != ""
		if i == chosen:
			draw_rect(Rect2(at + Vector2(2, 0), Vector2(WIDE - 4.0, ROW)), Color(PICKED, 0.08 if off else 0.2))
			draw_rect(Rect2(at + Vector2(2, 0), Vector2(2, ROW)), BAD if off else PICKED)
		_write(at + Vector2(7, 11), str(i + 1), Color(BagScreen.DIM, 0.6))
		_write(at + Vector2(18, 11), rows[i][1], Color(BagScreen.DIM, 0.6) if off else (PICKED if i == chosen else BagScreen.INK))
	if chosen >= 0 and rows[chosen][2]: # why not, below it
		var why: String = rows[chosen][2]
		var below := _at + Vector2(0, tall + 2.0)
		draw_rect(Rect2(below, Vector2(Words.width(why) + 10.0, 14)), Color(0.045, 0.05, 0.062, 0.93))
		_write(below + Vector2(5, 10), why, BAD)


## At the bottom, while he waits for a word.
func _draw_question() -> void:
	var words := "%s waits for an answer. Hold the middle mouse button" % _game.alife.arrests.who_asks().surname()
	var wide := Words.width(words) + 12.0
	var at := Vector2(floorf((_game.size.x / scale.x - wide) / 2.0), floorf(_game.size.y / scale.y * 0.67))
	draw_rect(Rect2(at, Vector2(wide, 15)), Color(0.045, 0.05, 0.062, 0.8))
	_write(at + Vector2(6, 11), words, PICKED)


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


static func _fitting(words: String, wide: float) -> String:
	while words and Words.width(words) > wide:
		words = words.left(-1)
	return words
