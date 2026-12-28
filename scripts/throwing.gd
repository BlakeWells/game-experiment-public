class_name Throwing
extends Control
## Choosing something to throw with 1 to 4, or 5 and 6 for what hangs from a belt, aiming it with the left mouse button and letting go.
## The thing stays where it is carried until it leaves the hand. Draws the pockets and the dotted arc.

const FARTHEST := 640.0
## Beyond the outstretched arm.
const NEAREST := 60.0
## A shorter press is an ordinary click.
const TAP := 0.16
const CELL := Vector2(28, 40)
const SHOWS := 1.6
const DASH := 3
const SPACE := 4

## What is held ready, or null.
var item: Item
var _game: Game
## Seconds the button is down, or -1 while it is not.
var _pressed := -1.0
## Let go of, but the survivor still has to stand still and face that way.
var _going := false
var _landing := Vector2.ZERO
var _shows := 0.0
var _faint := 0.0
var _waited := 0.0
## The thing itself, in the hand during the swing.
var _held := Sprite2D.new()


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.survivor.let_fly.connect(_let_fly)
	_held.visibility_layer = PixelRenderer.ART
	_held.visible = false
	game.world.add_child(_held)


## 1 to 4. The same pocket again puts it away.
func choose_pocket(i: int) -> void:
	if i >= _game.inventory.quick().size():
		return
	var picked: Item = _game.inventory.quick()[i]
	ready_up(null if picked == item else picked)


func ready_up(picked: Item) -> void:
	stop()
	item = picked
	_shows = SHOWS


func is_aiming() -> bool:
	return _pressed >= TAP or _going


func press() -> bool:
	if item == null or Guns.is_gun(item) or not _can() or _going:
		return false
	_pressed = 0.0
	return true


## The button came up. False when it was only a click, or nothing was being aimed.
func release() -> bool:
	var aimed := _pressed >= TAP
	var was_down := _pressed >= 0.0
	_pressed = -1.0
	if aimed:
		_going = true
		_waited = 0.0
	return aimed or not was_down


func stop() -> void:
	_pressed = -1.0
	_going = false


## The way the survivor still has to turn, or 0.
func turn_to() -> float:
	var side := _side()
	return side if _game.survivor.body_side() != side else 0.0


func _side() -> float:
	return 1.0 if _landing.x >= _game.survivor.world_x else -1.0


func _can() -> bool:
	return _game.can_throw()


func update(delta: float) -> void:
	if item and not _place_of(item):
		item = null
	if item == null or not _can():
		stop()
	if _pressed >= 0.0:
		_pressed += delta
		_landing = _reachable(_game.aim.x) if item.id != "grappling_hook" else _hooks_at(_game.aim)
	var survivor := _game.survivor
	if _going:
		_waited += delta
		if survivor.velocity < 5.0 and survivor.is_free() and survivor.body_side() == _side():
			_going = false
			survivor.throw_to(_side())
		elif _waited > 2.0:
			stop()
	_held.visible = item != null and survivor.is_winding_up()
	if _held.visible:
		_held.texture = item.floor_picture()
		_held.position = survivor.throwing_hand().floor()
	_shows = maxf(0.0, _shows - delta)
	_faint = move_toward(_faint, 1.0 if _shows > 0.0 else 0.0, delta * 4.0)
	scale = Vector2.ONE * BagScreen.zoom_for(_game.size)
	visible = not _game.is_busy_elsewhere() and (item != null or _faint > 0.0)
	queue_redraw()


## Where it comes down when thrown towards `x`. Walls and closed doors end it.
func _reachable(x: float) -> Vector2:
	var from := _game.survivor.world_x
	var side := 1.0 if x >= from else -1.0
	var space := _game.level.space_around(from)
	var to := clampf(from + side * clampf(absf(x - from), NEAREST, FARTHEST), space.x, space.y)
	return Vector2(to, Stash.FLOOR - _game.level.height_at(to))


## A hook is thrown at the very spot, also high up. Near a grille that can hold it, it goes there.
func _hooks_at(at: Vector2) -> Vector2:
	for node in _game.level.get_children():
		if node is HighVent and node.can_catch(at):
			return node.mark()
	var down := _reachable(at.x)
	return Vector2(down.x, clampf(at.y, _game.level.ceiling + 10.0, down.y))


## Where its middle is once it lies on the floor.
func _end() -> Vector2:
	if item.id == "grappling_hook" and _landing.y < Stash.FLOOR - _game.level.height_at(_landing.x) - 20.0:
		return _landing
	return _landing - Vector2(0, item.floor_picture().get_height() / 2.0)


## Where it leaves the hand.
func _hand() -> Vector2:
	var spot: Vector2 = Survivor.HANDS[Survivor.THROW][Survivor.LETS_GO[Survivor.THROW]]
	return _game.survivor.position + Vector2(_side() * spot.x, spot.y)


## How far the arc rises above the straight line, kept under the ceiling.
static func rise(from: Vector2, to: Vector2, ceiling: float) -> float:
	var high := 14.0 + from.distance_to(to) * 0.085
	while high > 0.0 and range(1, 20).any(func(i: int) -> bool: return along(from, to, high, i / 20.0).y < ceiling + 8.0):
		high -= 2.0
	return maxf(high, 0.0)


static func along(from: Vector2, to: Vector2, high: float, part: float) -> Vector2:
	return from.lerp(to, part) - Vector2(0, 4.0 * high * part * (1.0 - part))


## The list and the number in it where a carried thing is, or an empty list.
func _place_of(what: Item) -> Array:
	for place: Array in _game.inventory.places():
		var i := place.find(what)
		if i >= 0:
			return [place, i]
	return []


func _let_fly() -> void:
	var place := _place_of(item) if item else []
	if not place:
		return
	place[0][place[1]] = null
	_game.glowsticks.crack(item) # nobody throws a dark one
	var flying := Thrown.new()
	flying.setup(_game, item, _hand(), _end())
	_game.level.add_child(flying)
	item = null
	_shows = 0.0


func _draw() -> void:
	if _game == null:
		return
	_draw_pockets()
	if is_aiming():
		_draw_arc_to(_end())


## All of them while choosing. Afterwards only what is held ready stays, faintly.
func _draw_pockets() -> void:
	var whole := (_game.size / scale).floor()
	var pockets := _game.inventory.quick()
	var at := Vector2(floorf(whole.x / 2.0 - pockets.size() / 2.0 * (CELL.x + 3.0)), whole.y - CELL.y - 12.0)
	var loose := item != null and not item in pockets
	for i in pockets.size() + (1 if loose else 0):
		var there: Item = item if i == pockets.size() else pockets[i]
		var chosen := item != null and there == item
		var ink := maxf(_faint * 0.85, 0.5 if chosen else 0.0)
		if ink > 0.0:
			var box := Rect2(at, CELL)
			draw_rect(box, Color(BagScreen.FILL, ink * 0.7))
			draw_rect(box, Color(BagScreen.INK if chosen else BagScreen.LINE, ink), false, 1.0)
			if there:
				var icon := there.icon()
				var room := icon.get_size() * (1.0 if icon.get_width() <= CELL.x + 4.0 else (CELL.x - 2.0) / icon.get_width()) # a long gun
				draw_texture_rect(icon, Rect2((box.get_center() - room / 2.0).floor(), room.floor()), false, Color(1, 1, 1, ink))
			if i < pockets.size():
				draw_string(BagScreen.FONT, at + Vector2(3, 10), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.INK, ink * 0.8))
		at.x += CELL.x + 3.0


func _draw_arc_to(to: Vector2) -> void:
	var from := _hand()
	var high := rise(from, to, _game.level.ceiling)
	var seen := {}
	for i in 401:
		seen[(_game.screen.to_screen(along(from, to, high, i / 400.0)) / scale).floor()] = true
	var spots := seen.keys()
	for off: Vector2 in [Vector2.ONE, Vector2.ZERO]:
		var color := Color(0, 0, 0, 0.3) if off == Vector2.ONE else Color(BagScreen.INK, 0.5)
		for i in spots.size():
			if i % (DASH + SPACE) < DASH: # counted from the hand, so the dashes do not crawl
				draw_rect(Rect2(spots[i] + off, Vector2.ONE), color)
		var mark := (_game.screen.to_screen(_landing) / scale).floor() + off
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(mark + Vector2(side * 8.0 - 2.0, 2), Vector2(5, 1)), color)
			draw_rect(Rect2(mark + Vector2(side * 10.0, 0), Vector2(1, 2)), color)
