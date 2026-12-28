class_name TeleportPage
extends Control
## The page of the menu, in debug mode, that leads to any place at once: the floors on the left, and the one that is
## picked as a plan, seen from above like the map on the phone. A click on a room leads there; a click on a hall leads to
## that very spot of it. It is drawn from the tables of Building, so new floors and rooms, and maps of one's own, show up by themselves.

signal left
## A place, and where in it. NAN for its door or its middle.
signal picked(path: String, x: float)

## Rooms behind another one that are no upper storey: what is written on them, and what they are called.
const BEHIND := {"checkpoint_20_up": ["Up", "upstairs"], "barracks_20": ["Crew", "crew barracks"], "guests_20": ["Guest", "guest room"], "wash_20": ["Wash", "washroom"], "ready_20": ["Arms", "storage and armory"], "morgue_20": ["Cold", "cold room"], "cells_20": ["Cells", "holding cells"], "cctv_20": ["Cams", "control room"]}
const LEFT := 24.0
const TOP := 58.0
const ROW := 19.0
const LIST_WIDE := 74.0
const PLAN_AT := 112.0
const BOTTOM := 36.0
const LARGEST := Vector2(860, 420)
const HALL_WIDE := 16.0
const STAIRS := Vector2(44, 16)
const CLOSET := 13.0
const ESCAPE := 44.0
## Rows of the list that are no floors with halls in a ring. Their places stand in a line.
const ROOF := 1001
const SITE := 1000
const HERE := Color("f0d27a")
const HALL := Color("3b4854")
const ROOM := Color("1d242c")
const LIT := Color("5b7183")

var chosen := 0
## The row of the list whose plan is shown.
var level := 0
var told := ""
var _game: Game
var _levels := []
## Which places are on which level.
var _on := {}
## What can be clicked: {row, box, words, about}, and for a place also path, and hall for those where the spot counts.
var _things := []
var _pointer := Vector2(-1, -1)
var _built_for := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func open(game: Game, places: Array) -> void:
	_game = game
	told = ""
	_on = {}
	for number: int in Building.HALLS:
		_on[number] = []
	for path: String in places + Building.CLOSETS.keys().map(Building.place).filter(Flats.exists):
		_on.get_or_add(_level_of(path), []).append(Building.short(path))
	_levels = _on.keys()
	_levels.sort()
	_levels.reverse()
	visible = true
	show_level(_level_of(_here()))


func _level_of(path: String) -> int:
	var short := Building.short(path)
	if short.begins_with("roof"):
		return ROOF
	return SITE if short.begins_with("site") else _game.building.floor_of(path)


## Where the survivor is; on a balcony, the flat it belongs to.
func _here() -> String:
	var path := _game.level.scene_file_path
	return Building.place(_game.balcony_of) if path == Game.BALCONY else path


func show_level(to: int) -> void:
	level = to if to in _levels else _levels[0]
	_build()
	chosen = _levels.find(level)


func _step_level(by: int) -> void:
	show_level(_levels[clampi(_levels.find(level) + by, 0, _levels.size() - 1)])


func _called(one: int) -> String:
	return "Roof" if one == ROOF else ("Floor 27" if one == SITE else "Floor %d" % one)


func rows() -> Array:
	return _things.map(func(thing: Dictionary) -> String: return thing.row)


func box(i: int) -> Rect2:
	return _things[i].box


# The plan

func _build() -> void:
	_built_for = _whole()
	_things = []
	for i in _levels.size():
		_things.append({row = "level_%d" % _levels[i], box = Rect2(LEFT, TOP + i * ROW, LIST_WIDE, ROW - 2.0), words = [_called(_levels[i])], about = ""})
	var plan := Rect2(PLAN_AT, TOP, 0, 0)
	plan.size = (_whole() - plan.position - Vector2(LEFT, BOTTOM)).min(LARGEST).floor()
	if Building.HALLS.has(level):
		_lay_ring(plan)
	else:
		_lay_line(plan)
	_things.append({row = "back", box = Rect2(LEFT, _whole().y - 24.0, 60.0, 16.0), words = ["Back"], about = ""})


func _add(short: String, at: Rect2, words: Array, about := "", hall := false) -> void:
	var path := Building.place(short)
	_things.append({row = "to_" + path, path = path, box = Rect2(at.position.round(), at.size.round()), words = words, about = about if about else _game.menu._place(path), hall = hall})


## The roof and the building site: one place beside the other.
func _lay_line(plan: Rect2) -> void:
	var all: Array = _on[level].duplicate()
	all.reverse()
	all.sort_custom(func(a: String, b: String) -> bool: return Building.WIDTHS.get(a, 1000.0) < Building.WIDTHS.get(b, 1000.0))
	var long := 0.0
	for short: String in all:
		long += Building.WIDTHS.get(short, 1000.0)
	var x := plan.position.x
	for short: String in all:
		var wide: float = (plan.size.x - 4.0 * (all.size() - 1)) * Building.WIDTHS.get(short, 1000.0) / long
		_add(short, Rect2(x, plan.get_center().y - 40.0, wide, 80), [_game.menu._place(Building.place(short))], "", true)
		x += wide + 4.0


## Halls in a ring, rooms outside of it, stairs and the elevator inside.
func _lay_ring(plan: Rect2) -> void:
	var deep := Vector2(clampf(plan.size.x * 0.16, 70.0, 110.0), clampf(plan.size.y * 0.2, 46.0, 70.0))
	plan.size.x -= ESCAPE + 4.0
	var ring := Rect2(plan.position + deep + Vector2.ONE * HALL_WIDE / 2.0, plan.size - deep * 2.0 - Vector2.ONE * HALL_WIDE)
	var left_over: Array = _on[level].duplicate()
	var flats := {}
	for hall: String in Building.HALLS[level]:
		var a := MapPage.spot(level, hall, 0.0, ring)
		var b := MapPage.spot(level, hall, INF, ring)
		_add(hall, Rect2(a.min(b), (a - b).abs()).grow(HALL_WIDE / 2.0), [], "", true)
		left_over.erase(hall)
	for hall: String in Building.HALLS[level]:
		_lay_rooms(hall, ring, deep, flats)
	for short: String in flats:
		left_over.erase(short)
		for more: String in left_over.duplicate():
			if Building.home_of(more) == short:
				left_over.erase(more)
	for flight: Array in Building.STAIRS:
		if flight[0] in Building.HALLS[level] and flight[2] in left_over:
			_add(flight[2], _inside(flight[0], flight[1], ring), ["Stairs"], "Stairs at the exit" if flight[2] == "stairs_low" else "")
			left_over.erase(flight[2])
	if Building.SHAFT_AT.has(level):
		var at: Array = Building.SHAFT_AT[level]
		_things.append({row = "lift_" + at[0], path = Building.place(at[0]), x = at[1], box = _inside(at[0], at[1], ring), words = ["Lift"], about = "At the elevator", hall = false})
	for window: Array in Building.WINDOWS:
		if window[2] in left_over and flats.has(window[0]):
			var beside: Rect2 = flats[window[0]]
			_add(window[2], Rect2(plan.end.x + 4.0, beside.position.y, ESCAPE, beside.size.y), ["Fire escape"], "Fire escape")
			left_over.erase(window[2])
	for i in left_over.size(): # whatever else there is, in the middle
		var name := _game.menu._place(Building.place(left_over[i]))
		_add(left_over[i], Rect2(ring.get_center() + Vector2(-60, 24.0 + i * 18.0), Vector2(120, 16)), [name])


## Beside a hall, on the inner side of the ring.
func _inside(hall: String, x: float, ring: Rect2) -> Rect2:
	var way := MapPage.OUT[MapPage.side_of(level, hall)]
	var middle := MapPage.spot(level, hall, x, ring) - way * (HALL_WIDE / 2.0 + 1.0 + (STAIRS.x if way.x else STAIRS.y) / 2.0)
	return Rect2((middle - STAIRS / 2.0).round(), STAIRS)


## The rooms along a hall share its length: each reaches half the way to the next door.
func _lay_rooms(hall: String, ring: Rect2, deep: Vector2, flats: Dictionary) -> void:
	var way := MapPage.OUT[MapPage.side_of(level, hall)]
	var along := Vector2.AXIS_Y if way.x else Vector2.AXIS_X
	var doors := []
	for short: String in Building.ROOMS:
		if Building.ROOMS[short][1] == hall and short in _on[level]:
			doors.append([MapPage.spot(level, hall, Building.ROOMS[short][2], ring)[along], short])
	doors.sort()
	var depth := deep[1 - along]
	for i in doors.size():
		var from: float = ring.position[along] - HALL_WIDE / 2.0 if i == 0 else (doors[i - 1][0] + doors[i][0]) / 2.0
		var to: float = ring.end[along] + HALL_WIDE / 2.0 if i == doors.size() - 1 else (doors[i][0] + doors[i + 1][0]) / 2.0
		var cell := Rect2()
		cell.position[along] = from + 1.0
		cell.size[along] = to - from - 2.0
		var edge: float = (ring.end if way[1 - along] > 0.0 else ring.position)[1 - along] + way[1 - along] * (HALL_WIDE / 2.0 + 1.0)
		cell.position[1 - along] = minf(edge, edge + way[1 - along] * (depth - 1.0))
		cell.size[1 - along] = depth - 1.0
		var short: String = doors[i][1]
		flats[short] = cell
		_lay_flat(short, cell, way)


## A flat, its upper storey on the side away from the hall, and closets in the corners.
func _lay_flat(short: String, cell: Rect2, way: Vector2) -> void:
	var number: String = Building.ROOMS[short][0]
	var who := _who(short)
	var words := [MapPage.NAMES[number][1]] if MapPage.NAMES.has(number) else [number, who]
	var about: String = words[0] if MapPage.NAMES.has(number) else "Apartment " + number + (", " + who if who else "")
	var ups := Building.UPSTAIRS.keys().filter(func(one: String) -> bool: return Building.home_of(one) == short and one in _on[level])
	var lower := cell
	if not ups.is_empty():
		var half := cell.size / 2.0 * way.abs()
		var upper := Rect2(cell.position + (half if way.x + way.y > 0.0 else Vector2.ZERO), cell.size - half)
		lower = Rect2(cell.position + (half if way.x + way.y < 0.0 else Vector2.ZERO), cell.size - half)
		var one_of := upper.size if ups.size() == 1 else upper.size * (Vector2(1.0 / ups.size(), 1.0) if absf(way.y) > 0.0 else Vector2(1.0, 1.0 / ups.size()))
		for i in ups.size():
			var part := Rect2(upper.position + one_of * (Vector2(i, 0) if absf(way.y) > 0.0 else Vector2(0, i)), one_of)
			var says: Array = BEHIND.get(ups[i], ["Upstairs" if part.size.x > 60.0 else "Up", "upstairs"])
			_add(ups[i], part, [says[0]], about + ", " + says[1])
			_lay_closet(ups[i], part, way, about)
	_add(short, lower, words, about)
	_lay_closet(short, lower, way, about)


func _lay_closet(of: String, cell: Rect2, way: Vector2, about: String) -> void:
	var short := of + "_closet"
	if short in _on[level]:
		_add(short, Rect2(cell.end.x - CLOSET - 1.0, cell.position.y + 1.0 if way.y <= 0.0 else cell.end.y - CLOSET - 1.0, CLOSET, CLOSET), ["C"], about + ", closet")


## Whose flat stands behind a door in this game.
func _who(short: String) -> String:
	if short == Flats.HOME:
		return "Home"
	var file := Flats.file_of(short)
	var career := Flats.career_of(file)
	return Careers.ALL[career].name if career else Flats.NEIGHBOURS.get(file, "")


# Mouse and keys

func _at(where: Vector2) -> int:
	for i in range(_things.size() - 1, -1, -1): # the last ones lie on top
		if _things[i].box.has_point(where):
			return i
	return -1


func point(at: Vector2) -> void:
	_pointer = at
	if _at(at) >= 0:
		chosen = _at(at)


func mouse(event: InputEventMouseButton, at: Vector2) -> void:
	point(at)
	if not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if _at(at) >= 0:
				_press(_things[chosen], at)
		MOUSE_BUTTON_WHEEL_UP: _step_level(-1)
		MOUSE_BUTTON_WHEEL_DOWN: _step_level(1)


func key(code: Key, echo: bool) -> void:
	match code:
		KEY_UP, KEY_W: _move(Vector2.UP)
		KEY_DOWN, KEY_S: _move(Vector2.DOWN)
		KEY_LEFT, KEY_A: _move(Vector2.LEFT)
		KEY_RIGHT, KEY_D: _move(Vector2.RIGHT)
		KEY_PAGEUP: _step_level(-1)
		KEY_PAGEDOWN: _step_level(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE:
			if not echo:
				_press(_things[chosen], Vector2.INF)
		KEY_ESCAPE:
			if not echo:
				left.emit()


## On to the nearest thing on that side. In the list, floors open at once.
func _move(way: Vector2) -> void:
	var from := box(chosen).get_center()
	var best := -1
	var least := INF
	for i in _things.size():
		var off := box(i).get_center() - from
		var ahead := off.dot(way)
		if i == chosen or ahead < 2.0:
			continue
		var far := ahead + 2.0 * absf(off.dot(way.orthogonal()))
		if far < least:
			least = far
			best = i
	if best < 0:
		return
	var in_list := chosen < _levels.size()
	if best < _levels.size():
		show_level(_levels[best] if in_list else level)
	else:
		chosen = best


func _press(thing: Dictionary, at: Vector2) -> void:
	if thing.row == "back":
		left.emit()
	elif thing.has("path"):
		picked.emit(thing.path, thing.get("x", _spot_in(thing, at) if thing.hall and at.is_finite() else NAN))
	else:
		show_level(thing.row.trim_prefix("level_").to_int())


## Where in a hall, or on the roof, that is.
func _spot_in(thing: Dictionary, at: Vector2) -> float:
	var short := Building.short(thing.path)
	var whole := _game.building.width(thing.path)
	var from := _on_plan(thing, 0.0)
	var to := _on_plan(thing, whole)
	return whole * clampf((at - from).dot(to - from) / maxf((to - from).length_squared(), 1.0), 0.0, 1.0) if short else NAN


## The same the other way round.
func _on_plan(thing: Dictionary, x: float) -> Vector2:
	var line: Rect2 = thing.box
	var part := clampf(x / _game.building.width(thing.path), 0.0, 1.0)
	var short := Building.short(thing.path)
	if short in Building.HALLS.get(level, []):
		return MapPage.spot(level, short, x, line.grow(-HALL_WIDE / 2.0))
	return Vector2(line.position.x + line.size.x * part, line.get_center().y)


# Looks

func _process(_delta: float) -> void:
	if visible:
		if _built_for != _whole():
			var row: String = _things[chosen].row
			_build()
			chosen = maxi(rows().find(row), 0)
		queue_redraw()


## The menu is as large as the window and scaled up.
func _whole() -> Vector2:
	return (get_viewport_rect().size / BagScreen.zoom_for(get_viewport_rect().size)).floor()


func _draw() -> void:
	var under: Dictionary = _things[chosen]
	draw_rect(Rect2(Vector2.ZERO, _whole()), Color(BagScreen.FILL, 0.6))
	_write(Vector2(LEFT, 26), "Teleport", BagScreen.INK)
	_write(Vector2(LEFT, 40), told if told else (under.about if under.about else "Click a room, or a spot in a hall. The wheel changes floors."), BagScreen.INK if told or under.about else BagScreen.DIM)
	draw_rect(Rect2(LEFT, 49, _whole().x - LEFT * 2.0, 1), BagScreen.LINE)
	var here := _here()
	for i in _things.size():
		var thing: Dictionary = _things[i]
		var at: Rect2 = thing.box
		var lit := i == chosen
		if not thing.has("path"):
			var open_now: bool = thing.row == "level_%d" % level
			if lit or open_now:
				draw_rect(at, Color(BagScreen.LINE, 0.6 if lit else 0.35))
			if open_now:
				draw_rect(Rect2(at.position, Vector2(2, at.size.y)), BagScreen.INK)
			_write(at.position + Vector2(8, 12), thing.words[0], BagScreen.INK if lit or open_now else BagScreen.DIM)
			if thing.row == "level_%d" % _level_of(here):
				_mark(Vector2(at.end.x - 8.0, at.get_center().y))
			continue
		draw_rect(at, LIT if lit else (HALL if thing.hall else ROOM))
		if not thing.hall:
			draw_rect(at.grow(-0.5), BagScreen.INK if lit else BagScreen.LINE, false, 1.0)
		_write_in(at, thing.words, lit)
	for thing: Dictionary in _things: # above everything
		if thing.has("path") and thing.path == here and not thing.has("x"):
			_mark(_on_plan(thing, _game.survivor.world_x) if thing.hall else thing.box.position + Vector2(6, 6))
	if under.get("hall", false) and under.box.has_point(_pointer): # where one would stand
		var spot := _on_plan(under, _spot_in(under, _pointer))
		draw_rect(Rect2(spot.floor() - Vector2(1, 1), Vector2(3, 3)), BagScreen.INK)
	var foot := Vector2(LEFT + 78.0, _whole().y - 13.0)
	_mark(foot + Vector2(3, -4))
	_write(foot + Vector2(11, 0), "You     C  closet", BagScreen.DIM)


func _mark(at: Vector2) -> void:
	draw_rect(Rect2(at.floor() - Vector2(3, 3), Vector2(7, 7)), ROOM)
	draw_rect(Rect2(at.floor() - Vector2(2, 2), Vector2(5, 5)), HERE)


## In the middle, the first line brighter. What does not fit is only said above the plan.
func _write_in(at: Rect2, words: Array, lit: bool) -> void:
	var lines := []
	for i in words.size():
		var line := ""
		for word: String in words[i].split(" ", false):
			var longer := word if line.is_empty() else line + " " + word
			if line and PatchNotes.wide_of(longer) > at.size.x - 6.0:
				lines.append([line, i])
				longer = word
			line = longer
		if line:
			lines.append([line, i])
	lines = lines.slice(0, maxi(1, int(at.size.y / 12.0)))
	lines = lines.filter(func(line: Array) -> bool: return PatchNotes.wide_of(line[0]) <= at.size.x - 2.0)
	var y := at.get_center().y - lines.size() * 6.0 + 9.0
	for line: Array in lines:
		_write(Vector2(at.get_center().x - PatchNotes.wide_of(line[0]) / 2.0, y).round(), line[0], BagScreen.INK if lit or line[1] == 0 else BagScreen.DIM)
		y += 12.0


func _write(at: Vector2, what: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at + Vector2.ONE, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.6))
	draw_string(BagScreen.FONT, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
