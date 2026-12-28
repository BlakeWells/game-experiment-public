class_name Minimap
extends Control
## The small plan of the floor in the upper left corner, seen from above with north up, like the map on the phone. Rooms
## are dark until the survivor was in them, red while something in them was not looked through yet, and blue once
## everything was. A door that turned out to be locked is red. It only knows what the survivor knows and never shows
## anybody else, so it gives nothing away. It is drawn from the tables of Building and follows new floors by itself.

const WIDE := 92.0
const TALL := 70.0
const AT := Vector2(8, 8)
const HALL_WIDE := 6.0
## How far rooms reach away from their hall.
const DEEP := Vector2(14, 11)
const SEARCHED := Color("2f6f9c")
const LEFTOVERS := Color("a8332c")
const UNKNOWN := Color("1a2028")
const HALL := Color("4d5b69")
const HALL_UNKNOWN := Color("232a33")
const DOOR := Color("d9d6c6")
const LOCKED := Color("e0503f")
const SIGN := Color("b9c4cf")
const BROKEN := Color("c8544a")
const FIRE_ESCAPE := Color("e0913f")
const LADDER := Vector2(9, 5)
const YOU := Color("f4e3a1")
const YOU_EDGE := Color("14110a")
## How often the room one is in gets brighter, each second. Far below what could hurt anybody.
const PULSE := 0.7
## In seconds. Colours only change when something was searched or tried.
const LOOKS_AGAIN := 0.4
## It is faint, and clear for some seconds after arriving somewhere or when a colour changed, like the name of the place.
const FAINT := 0.4
const CLEAR := 0.9
const STAYS := 3.0

var _game: Game
var _time := 0.0
var _rests := 0.0
var _clear_for := 0.0
var ink := FAINT
## What is drawn now, see `_lay`, and for which place.
var _plan := {}
var _laid_for := ""
## Of the rooms on this floor: those that were searched, and those whose door is known to be locked.
var searched := {}
var locked := {}


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	modulate.a = ink


## Hidden or shown, by its key or in the settings. It stays that way for the next time.
func switch() -> void:
	Settings.minimap = not Settings.minimap
	_clear_for = STAYS
	if _game.saves:
		Settings.keep()


## It has its corner to itself, even while something else covers it for a moment.
static func is_on() -> bool:
	return Settings.minimap


## Where the lines below it can begin.
func bottom() -> float:
	return AT.y + TALL if visible else 0.0


func _process(delta: float) -> void:
	visible = is_on() and not (_game.computer.visible or _game.is_at_start() or _game.watching_someone() or _game._is_looking_after_things() or _game.console.is_open())
	if not visible:
		return
	_time += delta
	_rests -= delta
	var here := _here()
	if _laid_for != here:
		_laid_for = here
		_clear_for = STAYS
		_plan = _lay(_floor())
		_rests = 0.0
	if _rests <= 0.0:
		_rests = LOOKS_AGAIN
		var before := [searched, locked]
		look_again()
		if before != [searched, locked]:
			_clear_for = STAYS
	_clear_for -= delta
	ink = move_toward(ink, CLEAR if _clear_for > 0.0 else FAINT, delta * 1.2)
	modulate.a = ink
	var zoom := BagScreen.zoom_for(_game.size)
	scale = Vector2.ONE * zoom
	position = AT * zoom
	queue_redraw()


# What the survivor knows

func look_again() -> void:
	searched = {}
	locked = {}
	for short: String in _plan.rooms:
		if _been(short) and is_searched(_game, short):
			searched[short] = true
		if is_known_locked(_game, short):
			locked[short] = true


## Everything in a room, its upper storey and its closets that can be looked through was. Storeys nobody has seen count as
## something left. Bodies and things lying about do not.
static func is_searched(game: Game, room: String) -> bool:
	for short: String in [room] + Building.UPSTAIRS.keys() + Building.CLOSETS.keys():
		if Building.home_of(short) != room or not Flats.exists(Building.place(short)):
			continue
		if not game.is_loaded(Building.place(short)):
			return false
		for node in game.place_called(Building.place(short)).find_children("*", "Node2D", true, false):
			var stash := node as Stash
			if stash and not stash.on_floor and not stash is Corpse and not stash.has_meta("seen"):
				return false
	return true


## It was tried and has not been opened since.
static func is_known_locked(game: Game, room: String) -> bool:
	if not game.tried.has(room) or not game.is_loaded(Building.place(Building.ROOMS[room][1])):
		return false
	for node in game.place_called(Building.place(Building.ROOMS[room][1])).get_children():
		var door := node as LockedDoor
		if door and door.locked and Building.short(door.leads_to) == room:
			return true
	return false


func _been(short: String) -> bool:
	return _game.visited.has(short)


# Where everything is

func _path() -> String:
	return Building.place(_game.balcony_of) if _game.level.scene_file_path == Game.BALCONY else _game.level.scene_file_path


func _here() -> String:
	return Building.short(_path())


func _floor() -> int:
	return _game.building.floor_of(_path())


static func _is_outside(short: String) -> bool:
	return short.begins_with("roof") or Building.is_site(short)


## {name, halls, rooms, doors, ways, ring}: boxes on the plan, and for each room its door and the way out of the hall to it.
func _lay(number: int) -> Dictionary:
	var plan := Rect2(0, 0, WIDE, TALL).grow(-3.0)
	var ring := Rect2(plan.position + DEEP + Vector2.ONE * HALL_WIDE / 2.0, plan.size - DEEP * 2.0 - Vector2.ONE * HALL_WIDE)
	var all := {name = "%dF" % number, halls = {}, rooms = {}, doors = {}, ways = {}, ring = ring}
	if _is_outside(_here()):
		_lay_outside(all, plan)
		return all
	for hall: String in Building.HALLS.get(number, []):
		var a := MapPage.spot(number, hall, 0.0, ring)
		var b := MapPage.spot(number, hall, INF, ring)
		all.halls[hall] = Rect2(a.min(b), (a - b).abs()).grow(HALL_WIDE / 2.0)
		_lay_rooms(all, number, hall)
	return all


## The rooms along a hall share its length: each reaches half the way to the next door. CameraMap and OrderScreen use it too.
static func _lay_rooms(all: Dictionary, number: int, hall: String, deep := DEEP, hall_wide := HALL_WIDE) -> void:
	var ring: Rect2 = all.ring
	var way := MapPage.OUT[MapPage.side_of(number, hall)]
	var along := Vector2.AXIS_Y if way.x else Vector2.AXIS_X
	var doors := []
	for short: String in Building.ROOMS:
		if Building.ROOMS[short][1] == hall:
			doors.append([MapPage.spot(number, hall, Building.ROOMS[short][2], ring)[along], short])
	doors.sort()
	var edge: float = (ring.end if way[1 - along] > 0.0 else ring.position)[1 - along] + way[1 - along] * hall_wide / 2.0
	for i in doors.size():
		var from: float = ring.position[along] - hall_wide / 2.0 if i == 0 else (doors[i - 1][0] + doors[i][0]) / 2.0
		var to: float = ring.end[along] + hall_wide / 2.0 if i == doors.size() - 1 else (doors[i][0] + doors[i + 1][0]) / 2.0
		var cell := Rect2()
		cell.position[along] = roundf(from)
		cell.size[along] = roundf(to) - roundf(from)
		cell.position[1 - along] = minf(edge, edge + way[1 - along] * deep[1 - along])
		cell.size[1 - along] = deep[1 - along]
		var door := Vector2()
		door[along] = doors[i][0]
		door[1 - along] = edge
		var short: String = doors[i][1]
		all.rooms[short] = cell
		all.doors[short] = door
		all.ways[short] = way


## The roof, or the building site below it: one place beside the other instead of a ring.
func _lay_outside(all: Dictionary, plan: Rect2) -> void:
	var on_site := Building.is_site(_here())
	all.name = "Site" if on_site else "Roof"
	var row: Array = ["site_west", "site_north"] if on_site else ["roof_access", "roof"]
	row = row.filter(func(short: String) -> bool: return short in [_here()] or Flats.exists(Building.place(short)))
	if not _here() in row:
		row = [_here()]
	var long := 0.0
	for short: String in row:
		long += _game.building.width(Building.place(short))
	var x := plan.position.x + 2.0
	for short: String in row:
		var wide := roundf((plan.size.x - 4.0 - 2.0 * (row.size() - 1)) * _game.building.width(Building.place(short)) / long)
		all.halls[short] = Rect2(x, 38, wide, 14)
		x += wide + 2.0


## The survivor on it. In a room it moves along with every step, the way the hall in front of it runs.
func spot() -> Vector2:
	var here := _here()
	var home := Building.home_of(here)
	var number := _floor()
	var part := clampf(_game.survivor.world_x / maxf(_game.building.width(_path()), 1.0), 0.0, 1.0)
	if _plan.rooms.has(home):
		var cell: Rect2 = (_plan.rooms[home] as Rect2).grow(-4.0)
		var way: Vector2 = _plan.ways[home]
		var right := Vector2(-way.y, way.x)
		return cell.get_center() + right * (part - 0.5) * absf(cell.size.dot(right))
	if _is_outside(here):
		var box: Rect2 = _plan.halls[here]
		return Vector2(lerpf(box.position.x + 4.0, box.end.x - 4.0, part), box.get_center().y)
	if here in _plan.halls:
		return MapPage.spot(number, here, _game.survivor.world_x, _plan.ring)
	for hall: String in _plan.halls:
		if Building.duct_by(hall) == here: # behind the rooms of that hall
			return MapPage.spot(number, hall, Building.WIDTHS[hall] * part, _plan.ring) + MapPage.OUT[MapPage.side_of(number, hall)] * (HALL_WIDE / 2.0 + 3.0)
	for window: Array in Building.WINDOWS: # the fire escape, outside of one flat
		if window[2] == here and _plan.rooms.has(window[0]):
			return (_plan.rooms[window[0]] as Rect2).get_center() + _plan.ways[window[0]] * (DEEP / 2.0 - Vector2(1, 1))
	if here.begins_with("escape"): # it runs down the east side, also where no window leads to it
		return Vector2(WIDE - 7.0, TALL / 2.0)
	for flight: Array in Building.STAIRS:
		if flight[2] == here and flight[0] in _plan.halls:
			return _inner([flight[0], flight[1]])
	return (_plan.ring as Rect2).get_center() + Vector2(0, 11)


## Beside a hall, on the inner side.
func _inner(at: Array) -> Vector2:
	var core := (_plan.ring as Rect2).grow(-HALL_WIDE / 2.0 - 5.0)
	return MapPage.spot(_floor(), at[0], at[1], _plan.ring).clamp(core.position, core.end)


## Which way the survivor looks on it.
func facing() -> Vector2:
	var side := signf(_game.survivor.facing) if _game.survivor.facing else 1.0
	var home := Building.home_of(_here())
	var way := Vector2.UP
	if _plan.ways.has(home):
		way = _plan.ways[home]
	else:
		for hall: String in _plan.halls:
			if not _is_outside(hall) and (hall == _here() or Building.duct_by(hall) == _here()):
				way = MapPage.OUT[MapPage.side_of(_floor(), hall)]
	return Vector2(-way.y, way.x) * side


# Drawing

func _draw() -> void:
	var whole := Rect2(0, 0, WIDE, TALL)
	var beat := 0.5 + 0.5 * cos(_time * PULSE * TAU)
	draw_rect(whole, Color(0.02, 0.025, 0.035, 0.45))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := corner * (whole.size - Vector2.ONE)
		draw_rect(Rect2(at - corner * Vector2(4, 0), Vector2(5, 1)), BagScreen.DIM)
		draw_rect(Rect2(at - corner * Vector2(0, 4), Vector2(1, 5)), BagScreen.DIM)
	var home := Building.home_of(_here())
	for short: String in _plan.rooms:
		_draw_room(short, short == home, beat)
	for hall: String in _plan.halls:
		draw_rect(_plan.halls[hall], HALL if _been(hall) else HALL_UNKNOWN)
	if _plan.halls.has(_here()):
		draw_rect(_plan.halls[_here()], Color(0.75, 0.85, 0.95, 0.12 + 0.12 * beat))
	for short: String in _plan.doors:
		if _been(short) or _been(Building.ROOMS[short][1]):
			var out: Vector2 = _plan.ways[short]
			var across := Vector2.ONE - out.abs()
			var deep := 2.0 if locked.has(short) else 1.0 # a locked one is a thick red bar
			var wide := 3.0 if locked.has(short) else 1.0
			var from := (_plan.doors[short] as Vector2).floor() - across * wide + (out * deep if out.x + out.y < 0.0 else Vector2.ZERO)
			draw_rect(Rect2(from, out.abs() * deep + across * (wide * 2.0 + 1.0)), LOCKED if locked.has(short) else DOOR)
	var number := _floor()
	if not _is_outside(_here()):
		if Building.SHAFT_AT.has(number) and Building.SHAFT_AT[number][0] in _plan.halls:
			_lift_sign(_inner(Building.SHAFT_AT[number]), Building.has_no_shaft(number))
		for flight: Array in Building.STAIRS:
			if flight[0] in _plan.halls and flight[2].begins_with("stairs"):
				_stairs_sign(_inner([flight[0], flight[1]]))
		_ladder_sign()
	var name_at := (_plan.ring as Rect2).get_center() + Vector2(-Words.width(_plan.name) / 2.0, 4.0)
	_write(Vector2(name_at.x, 24.0) if _is_outside(_here()) else name_at, _plan.name, BagScreen.INK)
	_arrow(spot(), facing())


func _draw_room(short: String, is_here: bool, beat: float) -> void:
	var cell: Rect2 = _plan.rooms[short]
	var been := _been(short)
	var color := (SEARCHED if searched.has(short) else LEFTOVERS) if been else UNKNOWN
	if been:
		draw_rect(cell, Color(color.darkened(0.45), 0.9))
		for y in range(int(cell.position.y) + 1, int(cell.end.y), 2): # like printed on glass
			draw_rect(Rect2(cell.position.x, y, cell.size.x, 1), Color(color, 0.35))
	_draw_storeys(short, cell, is_here)
	_frame(cell, color.lightened(0.45 + 0.3 * beat if is_here else 0.25) if been else Color("3a434e"))
	if is_here:
		draw_rect(cell.grow(-1.0), Color(1, 1, 1, 0.06 + 0.12 * beat))
		return
	var words := MapPage.short_name(Building.ROOMS[short][0])
	if Words.width(words) + 1.0 <= cell.size.x and cell.size.y >= 10.0:
		_write(cell.get_center() + Vector2(-Words.width(words) / 2.0 + 0.5, 4.0), words, Color(BagScreen.INK, 0.85 if been else 0.3))


## Two short bars in the corner of a room with stairs in it, one above the other: the one I am on is bright. A storey that was
## never seen is only a shadow.
func _draw_storeys(short: String, cell: Rect2, is_here: bool) -> void:
	var up := Building.UPSTAIRS.keys().filter(func(one: String) -> bool: return one == short + "_up")
	if up.is_empty() or not _been(short):
		return
	var here := _here()
	var is_up: bool = is_here and (here == up[0] or not Building.behind(here).is_empty() and Building.behind(here)[0] == up[0])
	var at := (cell.position + Vector2(cell.size.x - 6.0, 2.0)).floor()
	draw_rect(Rect2(at, Vector2(4, 1)), YOU if is_up else Color(BagScreen.INK, 0.7 if _been(up[0]) else 0.25))
	draw_rect(Rect2(at + Vector2(0, 2), Vector2(4, 1)), YOU if is_here and not is_up else Color(BagScreen.INK, 0.7))


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at.floor() + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.7 * color.a))
	draw_string(BagScreen.FONT, at.floor(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


## A line of one pixel along the inside of a box.
func _frame(box: Rect2, color: Color) -> void:
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), color)
	draw_rect(Rect2(box.position.x, box.end.y - 1.0, box.size.x, 1), color)
	draw_rect(Rect2(box.position.x, box.position.y + 1.0, 1, box.size.y - 2.0), color)
	draw_rect(Rect2(box.end.x - 1.0, box.position.y + 1.0, 1, box.size.y - 2.0), color)


func _stairs_sign(at: Vector2) -> void:
	for i in 4:
		draw_rect(Rect2(at.floor() + Vector2(-4 + i * 2, 2 - i * 2), Vector2(2, 1 + i * 2)), SIGN)


## Where one gets out to the fire escape on this floor: [box of its sign, the flat whose window leads there], or []. It lies along the
## outer wall, so that the number of the flat stays readable.
func fire_escape() -> Array:
	for window: Array in Building.WINDOWS:
		if _plan.rooms.has(window[0]) and Flats.exists(Building.place(window[2])):
			var cell: Rect2 = _plan.rooms[window[0]]
			var way: Vector2 = _plan.ways[window[0]]
			var size := LADDER if way.y else Vector2(LADDER.y, LADDER.x)
			var outside := cell.get_center() + way * (cell.size + size) / 2.0
			return [Rect2((outside - size / 2.0).floor().clamp(Vector2.ZERO, Vector2(WIDE, TALL) - size), size), window[0]]
	return []


## A ladder on the outer wall of that flat. It is dim until somebody was in there or out on it.
func _ladder_sign() -> void:
	var there := fire_escape()
	if there.is_empty():
		return
	var box: Rect2 = there[0]
	draw_rect(box, YOU_EDGE)
	var color := Color(FIRE_ESCAPE, 1.0 if _been(there[1]) or _been("escape_%d" % _floor()) else 0.7)
	var along := Vector2.RIGHT if box.size.x > box.size.y else Vector2.DOWN
	var across := Vector2.ONE - along
	for side: float in [0.0, LADDER.y - 1.0]:
		draw_rect(Rect2(box.position + across * side, along * LADDER.x + across), color)
	for i in range(1, int(LADDER.x), 2):
		draw_rect(Rect2(box.position + along * i + across, along + across * (LADDER.y - 2.0)), color)


func _lift_sign(at: Vector2, is_broken: bool) -> void:
	if is_broken: # a red cross
		for i in range(-3, 4):
			for x: int in [i, -i]:
				draw_rect(Rect2(at.floor() + Vector2(x, i), Vector2.ONE), BROKEN)
		return
	for i in 3:
		draw_rect(Rect2(at.floor() + Vector2(-i, -3 + i), Vector2(1 + i * 2, 1)), SIGN)
		draw_rect(Rect2(at.floor() + Vector2(-i, 3 - i), Vector2(1 + i * 2, 1)), SIGN)


func _arrow(at: Vector2, to: Vector2) -> void:
	at = at.floor()
	for grow: int in [1, 0]:
		for i in 3:
			var across := Vector2(absf(to.y), absf(to.x))
			draw_rect(Rect2(at + to * (1 - i) - across * i, Vector2.ONE + across * i * 2.0).grow(grow), YOU_EDGE if grow else YOU)
