class_name Placing
extends Node2D
## A see-through picture of a thing where it would stand, before it does: green where it fits, red where it does not.
## Furniture in both hands always shows it. What comes out of the bag waits here for a click: every table, counter and
## shelf in the room that it fits on gets a line where it can stand, and the floor takes it anywhere.

const FITS := Color(0.56, 0.95, 0.72)
const FITS_NOT := Color(0.95, 0.42, 0.36)
## Rows of the picture that shine a little more, one after the other, slowly.
const SCANS := 34.0
## How far from the feet something can be laid down.
const ARM := 84.0
## This far beside a free spot the mouse still means it.
const NEAR := 16.0
## How often the lines breathe, in seconds.
const BREATHES := 2.4

## What waits to be laid down, or "".
var id := ""
## Something carried that goes on a table or the floor, or null.
var item: Item
## Where it could stand, see Hauling.spots_for, and for which room and walls that is true.
var _spots := []
var _spots_in := []
## The spot under the mouse: its middle, and the top or INF for the floor.
var _x := 0.0
var _top := INF
## For what Gadgets sets up: where its picture goes, and which way it looks.
var _side := 1.0
var _game: Game
var _at := Vector2.INF
var _trouble := ""
var _shown := {}
var _time := 0.0


func setup(game: Game) -> void:
	_game = game
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	z_index = 2


func is_going_on() -> bool:
	return id != "" or item != null


func begin(what: String) -> void:
	stop()
	id = what


func begin_with(what: Item) -> void:
	stop()
	item = what
	_spots_in = []


func stop() -> void:
	id = ""
	item = null
	_spots = []


## Shows `picture` at `at` for this one frame.
func show_at(picture: Texture2D, at: Vector2, fits: bool) -> void:
	_shown = {picture = picture, at = at, fits = fits}


## True when the click was for this.
func press(button: int) -> bool:
	if not is_going_on():
		return false
	if button == MOUSE_BUTTON_LEFT:
		_lay()
	elif button == MOUSE_BUTTON_RIGHT:
		stop()
	return button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]


func press_key(key: int) -> bool:
	if not is_going_on():
		return false
	if key in [KEY_E, KEY_ENTER]:
		_lay()
	elif key in [KEY_ESCAPE, KEY_R]:
		stop()
	return key in [KEY_E, KEY_ENTER, KEY_ESCAPE, KEY_R]


func words() -> Array:
	return [["E", ("Set it up here" if Gadgets.is_one(item) else "Put it here") if item else "Lay it here"], ["R", "Keep it"]] if _trouble == "" else [["", _trouble], ["R", "Keep it"]]


func _lay() -> void:
	if _trouble:
		_game.say(_trouble)
		return
	if item:
		var put := _game.gadgets.set_up.bind(item, _at, _side) if Gadgets.is_one(item) else _put.bind(item, _x, _top)
		var there := _x
		stop()
		if absf(there - _game.survivor.world_x) < ARM:
			put.call()
		else: # over there first
			_game.actions.go_and_do(put, there)
		return
	Camp.lay(_game, _at)
	stop()


func _put(what: Item, x: float, top: float) -> void:
	if top != INF and not _game.hauling.spots_for(what).any(func(one: Array) -> bool: return one[2] == top and x >= one[0] - 1.0 and x <= one[1] + 1.0):
		_game.say("Something is in the way now.")
		return
	if absf(x - _game.survivor.world_x) > 6.0:
		_game.survivor.facing = signf(x - _game.survivor.world_x)
	_game.hauling.stand(what, x, top)


## The free spot next to the mouse: on something, or on the floor when that is closer.
func _find_spot() -> void:
	var room := _game.level.space_around(_game.survivor.world_x)
	var now := [_game.level, room]
	if now != _spots_in:
		_spots_in = now
		_spots = [] if Gadgets.is_one(item) and (Gadgets.needs_floor(item) or Gadgets.needs_wall(item)) else _game.hauling.spots_for(item)
	var wide := _picture().get_size()
	var aim := _game.aim
	_x = roundf(clampf(aim.x, room.x + wide.x / 2.0 - 8.0, maxf(room.x + wide.x / 2.0 - 8.0, room.y - wide.x / 2.0 + 8.0)))
	_top = INF
	var ground := Stash.FLOOR - _game.level.height_at(_x)
	var best := absf(aim.y - (ground - wide.y / 2.0))
	for one: Array in _spots:
		var x := clampf(aim.x, one[0], one[1])
		var off := absf(aim.y - (one[2] - wide.y / 2.0)) + absf(aim.x - x)
		if absf(aim.x - x) < NEAR and off < best:
			best = off
			_x = roundf(x)
			_top = one[2]
	_trouble = ""
	_at = Vector2(_x - floorf(wide.x / 2.0), (ground if _top == INF else _top) - wide.y)
	if Gadgets.is_one(item):
		_fit_gadget(wide, absf(aim.y - _at.y - wide.y / 2.0))


## A tripod only stands on the floor. A sensor also sticks to the wall, wherever the mouse is not close to a table or the floor.
func _fit_gadget(wide: Vector2, off: float) -> void:
	var level := _game.level
	_side = signf(_x - _game.survivor.world_x) if absf(_x - _game.survivor.world_x) > 6.0 else _game.survivor.body_side()
	if Gadgets.needs_floor(item):
		_at.y = Gadgets.foot_of(item) - level.height_at(_x) - wide.y
		if level.low:
			_trouble = "It can't stand up in here."
		elif level.is_on_stairs(_x):
			_trouble = "It would fall down the stairs."
	elif Gadgets.needs_wall(item) and (level.low or level.outdoors or level.is_on_stairs(_x)):
		_trouble = "It needs a flat wall to stick to."
	elif off > 12.0 and not level.low and not level.outdoors and not level.is_on_stairs(_x) or Gadgets.needs_wall(item):
		_top = INF
		var height := level.height_at(_x)
		_at.y = roundf(clampf(_game.aim.y, Gadgets.HIGHEST - height, Gadgets.LOWEST - height) - wide.y / 2.0)
		for part: float in ([0.0, 0.5, 1.0] if wide.x > 40.0 else [0.5]): # a long one must not reach across a door
			if _trouble == "":
				_trouble = Gadgets.trouble_on_wall(level, _at + wide * Vector2(part, 0.5))


## What it looks like where it goes.
func _picture() -> Texture2D:
	return Gadgets.picture(item.id, _side) if Gadgets.is_one(item) else item.floor_picture()


func _process(delta: float) -> void:
	_time += delta
	if is_going_on():
		if _game.is_seized() or _game.survivor.is_hiding() or _game.is_busy_elsewhere() or not _is_carried():
			stop()
		elif item:
			_find_spot()
			show_at(_picture(), _at, _trouble == "")
		else:
			var picture := load("res://art/%s.png" % id) as Texture2D
			var x := _game.survivor.world_x
			_at = Vector2(roundf(x + clampf(_game.aim.x - x, -ARM, ARM) - picture.get_size().x / 2.0), Camp.FLOOR - picture.get_size().y)
			var room := _game.level.space_around(x) # against a wall it slides back into the room
			_at.x = roundf(clampf(_at.x, room.x - Camp.BESIDE_WALL, maxf(room.x - Camp.BESIDE_WALL, room.y + Camp.BESIDE_WALL - picture.get_size().x)))
			_trouble = Camp.trouble(_game, _at.x + picture.get_size().x / 2.0, picture.get_size().x)
			show_at(picture, _at, _trouble == "")
	visible = not _shown.is_empty()
	if visible:
		queue_redraw()


func _is_carried() -> bool:
	if item:
		return _game.inventory.places().any(func(place: Array) -> bool: return item in place)
	return _game.inventory.has(id)


## Where it could stand: a line along each top, a little brighter now and then.
func _draw_spots() -> void:
	var wide := item.floor_picture().get_size().x
	var glow := 0.5 + 0.16 * sin(_time / BREATHES * TAU)
	for one: Array in _spots:
		var from := floorf(one[0] - wide / 2.0)
		var long := roundf(one[1] - one[0] + wide)
		var is_it: bool = one[2] == _top and _x >= one[0] - 1.0 and _x <= one[1] + 1.0
		draw_rect(Rect2(from, one[2] - 4.0, long, 4), Color(FITS, 0.12))
		draw_rect(Rect2(from, one[2], long, 1), Color(FITS * 1.4, 1.0 if is_it else glow))
		for x: float in [from, from + long - 1.0]:
			draw_rect(Rect2(x, one[2] - 4.0, 1, 5), Color(FITS * 1.4, 1.0 if is_it else glow))


func _draw() -> void:
	if _shown.is_empty():
		return
	if item:
		_draw_spots()
	var picture: Texture2D = _shown.picture
	var tint := FITS if _shown.fits else FITS_NOT
	var wide := picture.get_size()
	for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_texture(picture, _shown.at + off, Color(tint * 1.6, 0.16))
	draw_texture(picture, _shown.at, Color(tint, 0.5))
	var row := fposmod(_time * SCANS, wide.y + 12.0) - 6.0
	for i in 3:
		var y := row + i * 2.0
		if y >= 0.0 and y < wide.y:
			draw_texture_rect_region(picture, Rect2(_shown.at + Vector2(0, floorf(y)), Vector2(wide.x, 1)), Rect2(0, floorf(y), wide.x, 1), Color(tint * 1.5, 0.35))
	_shown = {}
