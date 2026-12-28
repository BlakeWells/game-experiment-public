class_name OrderScreen
extends CloseUp
## Where orders are put together (key V, or Orders in the talk box): who, what, where on a plan of the building, for how long, and
## what they do afterwards. The sentence at the bottom is what the survivor will say. The plan shows only what the survivor knows,
## and where people were sent, never where they are. OrderPlan has the parts and their words, Orders carries it out.

const WIDE := 620.0
const TALL := 338.0
const ROW := 13.0
const WHO_AT := Vector2(8, 24)
const WHAT := Rect2(8, 46, 124, 232)
const PLAN := Rect2(166, 60, 292, 218)
const FLOORS := Rect2(140, 60, 22, 218)
const RIGHT := Rect2(466, 46, 146, 232)
const SAYS := Rect2(8, 286, 604, 44)
const GIVE := Rect2(502, 296, 102, 24)
const DEEP := Vector2(48, 34)
const HALL_WIDE := 14.0
const BACK := Color("15181d")
const PANEL := Color("1c2026")
const PICKED := Color("f0d27a")
const FAINT := Color("5a5f68")
const LATE := Color("d0604f")
## Each of those who are out has one of these on the plan.
const SENT := [Color("8fc7e8"), Color("a8d58a"), Color("e8b06a"), Color("d79ad8"), Color("e88f8f"), Color("8fe0cf")]
const PARTS := ["what", "where", "hours", "after"]

## Everybody who can be told something here, and those of them it is for.
var all: Array = []
var whom: Array = []
var plan := {}
## The part that the arrows change.
var part := "what"
var _keys := {}
var _laid := {}


static func open(for_game: Game, everybody: Array, chosen: Array) -> OrderScreen:
	var was := current(for_game)
	if was:
		was.close()
	if not CloseUp.can_open(for_game):
		return null
	var it := OrderScreen.new()
	it.extent = Vector2(WIDE, TALL)
	it.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	it.all = everybody
	it.whom = chosen
	it.game = for_game
	it.plan = it._first_plan()
	it._lay()
	it.show_for(for_game, for_game.survivor.global_position)
	return it


static func current(for_game: Game) -> OrderScreen:
	for node in for_game.get_children():
		if node is OrderScreen and not node._leaving:
			return node
	return null


## In the middle, over everything else.
func _place() -> void:
	var zoom := BagScreen.zoom_for(game.size)
	scale = Vector2.ONE * zoom
	position = ((game.size - extent * zoom) / 2.0).round()
	pointer = (game._mouse - position) / zoom


# --- the parts ------------------------------------------------------------------------------------------------------------------

## This floor, for food. What was said last is kept, but for the place.
func _first_plan() -> Dictionary:
	var kept: Dictionary = game.alife.orders.last
	var it := {what = kept.get("what", "food"), floor = _my_floor(), place = "", x = NAN, hours = kept.get("hours", 3.0), after = kept.get("after", "me")}
	if not it.what in _list():
		it.what = "food"
	if not it.after in _afters():
		it.after = "me"
	return it if "floor" in OrderPlan.WHERE.get(it.what, []) else _with_place(it, _my_place(), game.survivor.world_x) # at first the whole floor


func _path() -> String:
	return Building.place(game.balcony_of) if game.level.scene_file_path == Game.BALCONY else game.level.scene_file_path


func _my_floor() -> int:
	var number := game.building.floor_of(_path())
	return number if Building.HALLS.has(number) else (Building.HALLS.keys().max() as int)


## The room or the hall where the survivor is.
func _my_place() -> String:
	var home := Building.home_of(Building.short(_path()))
	return home if Building.ROOMS.has(home) or home in Building.HALLS.get(_my_floor(), []) else ""


## The order somewhere else. For what only needs a floor or a hall that is what remains of it.
func _with_place(of: Dictionary, short: String, x := NAN) -> Dictionary:
	var to := of.duplicate()
	to.place = OrderPlan.fits(of.what, short)
	to.x = x if to.place == short and not Building.ROOMS.has(short) or to.place == _my_place() else NAN
	return to


func _list() -> Array:
	var rows := []
	for group: Array in OrderPlan.GROUPS:
		rows.append_array(group[1].filter(_can_ask))
	return rows


func _can_ask(what: String) -> bool:
	match what:
		"stairs": return Building.BARRICADE_AT.keys().any(func(stairs: String) -> bool: return game.visited.has(stairs))
		"follow", "home", "uv": return game.alife.orders.can_be_given(what, whom)
	return true


func _afters() -> Array:
	var with_cops := game.alife.holding.is_colleague()
	return ["me", "base" if with_cops else "flat", "there"]


func set_what(what: String) -> void:
	plan.what = what
	if plan.place or plan.floor != _my_floor() or "floor" in OrderPlan.WHERE.get(what, []):
		plan = _with_place(plan, plan.place, plan.x)
	else: # what needs a spot begins where I am
		plan = _with_place(plan, _my_place(), game.survivor.world_x)
	if what in ["guard", "patrol"] and plan.after == "there":
		plan.after = "me"


func set_floor(to: int) -> void:
	if not Building.HALLS.has(to) or to == plan.floor:
		return
	plan.floor = to
	plan.place = ""
	plan.x = NAN
	_lay()


## Everything on this floor that can be picked now, the whole floor first.
func places() -> Array:
	var rows := [""] if "floor" in OrderPlan.WHERE.get(plan.what, []) else []
	for short: String in _laid.halls.keys() + _laid.rooms.keys():
		if OrderPlan.knows(game, short) and OrderPlan.fits(plan.what, short) == short:
			rows.append(short)
	return rows


func pick(short: String, x := NAN) -> void:
	if short and not OrderPlan.knows(game, short):
		return
	plan.place = OrderPlan.fits(plan.what, short)
	plan.x = x if plan.place == short else NAN


func who_next(by := 1) -> void:
	if all.size() < 2:
		return
	var now := -1 if whom.size() > 1 else all.find(whom[0])
	now = posmod(now + 1 + by, all.size() + 1) - 1
	whom = all.duplicate() if now < 0 else [all[now]]
	if not plan.what in _list():
		set_what("food")


func trouble() -> String:
	if whom.is_empty():
		return "Nobody is with me."
	return OrderPlan.trouble(game, plan)


func give() -> void:
	if trouble():
		return
	var said := plan.duplicate()
	close()
	game.alife.orders.last = said
	game.alife.orders.give_plan(said, whom)


# --- keys and mouse ---------------------------------------------------------------------------------------------------------------

func key(code: Key) -> bool:
	match code:
		KEY_ESCAPE, KEY_E: return false
		KEY_V: close()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: give()
		KEY_TAB: who_next()
		KEY_LEFT, KEY_A: part = PARTS[posmod(PARTS.find(part) - 1, PARTS.size())]
		KEY_RIGHT, KEY_D: part = PARTS[posmod(PARTS.find(part) + 1, PARTS.size())]
		KEY_UP, KEY_W: _step(-1)
		KEY_DOWN, KEY_S: _step(1)
		KEY_PAGEUP: set_floor(plan.floor + 1)
		KEY_PAGEDOWN: set_floor(plan.floor - 1)
	return true


func _step(by: int) -> void:
	match part:
		"what": set_what(_next(_list(), plan.what, by))
		"where":
			if places():
				pick(_next(places(), plan.place, by))
		"hours":
			if OrderPlan.has_time(plan.what):
				plan.hours = float(_next(OrderPlan.HOURS, int(plan.hours), by))
		"after":
			if OrderPlan.has_place(plan.what):
				plan.after = _next(_afters(), plan.after, by)


static func _next(rows: Array, now: Variant, by: int) -> Variant:
	return rows[posmod(rows.find(now) + by, rows.size())]


func clicked(at: Vector2) -> void:
	if not Rect2(Vector2.ZERO, extent).has_point(at):
		close()
		return
	for what: String in _keys:
		if (_keys[what] as Rect2).has_point(at):
			_press(what)
			return
	var short := _under(at)
	if short and OrderPlan.has_place(plan.what):
		part = "where"
		pick(short, _along(short, at) if not Building.ROOMS.has(short) else NAN)


func _press(id: String) -> void:
	var of := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"who": whom = all.duplicate() if of == "all" else [all[of.to_int()]]
		"what":
			set_what(of)
			part = "what"
		"floor": set_floor(of.to_int())
		"whole": pick("")
		"hours": plan.hours = of.to_float()
		"after": plan.after = of
		"give": give()
		"close": close()


func _input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel and not _leaving and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if wheel.pressed:
			set_floor(plan.floor + (1 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
		get_viewport().set_input_as_handled()
		return
	super(event)


# --- the plan -----------------------------------------------------------------------------------------------------------------------

func _lay() -> void:
	var ring := Rect2(PLAN.position + DEEP + Vector2.ONE * HALL_WIDE / 2.0, PLAN.size - DEEP * 2.0 - Vector2.ONE * HALL_WIDE)
	_laid = {halls = {}, rooms = {}, doors = {}, ways = {}, ring = ring}
	for hall: String in Building.HALLS[plan.floor]:
		var a := MapPage.spot(plan.floor, hall, 0.0, ring)
		var b := MapPage.spot(plan.floor, hall, INF, ring)
		_laid.halls[hall] = Rect2(a.min(b), (a - b).abs()).grow(HALL_WIDE / 2.0)
		Minimap._lay_rooms(_laid, plan.floor, hall, DEEP, HALL_WIDE)


## The room or hall there, if the survivor knows it.
func _under(at: Vector2) -> String:
	for short: String in _laid.rooms.keys() + _laid.halls.keys():
		var box: Rect2 = _laid.rooms[short] if _laid.rooms.has(short) else _laid.halls[short]
		if box.has_point(at) and OrderPlan.knows(game, short):
			return short
	return ""


## Where in a hall that is.
func _along(hall: String, at: Vector2) -> float:
	var from := MapPage.spot(plan.floor, hall, 0.0, _laid.ring)
	var to := MapPage.spot(plan.floor, hall, INF, _laid.ring)
	return clampf((at - from).dot(to - from) / maxf((to - from).length_squared(), 1.0), 0.03, 0.97) * Building.WIDTHS[hall]


func _spot_of(of: Dictionary) -> Vector2:
	if of.place == "" or not _laid.rooms.has(of.place) and not _laid.halls.has(of.place):
		return (_laid.ring as Rect2).get_center() + Vector2(0, 26)
	if _laid.rooms.has(of.place):
		return (_laid.rooms[of.place] as Rect2).get_center() + Vector2(0, 9)
	return MapPage.spot(plan.floor, of.place, of.x if is_finite(of.x) else Building.WIDTHS[of.place] / 2.0, _laid.ring)


# --- the picture --------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	_keys = {}
	draw_rect(Rect2(Vector2(2, 2), extent), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, extent), BagScreen.LINE)
	draw_rect(Rect2(Vector2.ONE, extent - Vector2(2, 2)), BACK)
	_write(Vector2(8, 15), "Orders", BagScreen.INK)
	_key("close", Rect2(WIDE - 19.0, 5, 13, 13), "x", false)
	_draw_who()
	_draw_what()
	_draw_plan()
	_draw_right()
	_draw_says()


func _draw_who() -> void:
	var x := WHO_AT.x
	var tabs := []
	if all.size() > 1:
		tabs.append(["who:all", "Everybody (%d)" % all.size(), whom.size() > 1])
	for i in all.size():
		tabs.append(["who:%d" % i, Names.shown(all[i]), whom.size() == 1 and whom[0] == all[i]])
	for tab: Array in tabs:
		var wide := minf(Words.width(tab[1]) + 12.0, 130.0)
		if x + wide > WIDE - 8.0:
			break
		_key(tab[0], Rect2(x, WHO_AT.y, wide, 15), tab[1], tab[2])
		x += wide + 3.0
	if tabs.is_empty():
		_write(WHO_AT + Vector2(0, 11), "Nobody is with me.", BagScreen.DIM)


func _draw_what() -> void:
	draw_rect(WHAT, PANEL)
	var y := WHAT.position.y + 3.0
	var lines := 0
	for group: Array in OrderPlan.GROUPS:
		var many: int = group[1].filter(_can_ask).size()
		lines += many + int(many > 0 and group[0] != "")
	var tall := minf(ROW, floorf((WHAT.size.y - 9.0) / maxi(lines, 1) * 4.0) / 4.0) # all of them have to fit
	for group: Array in OrderPlan.GROUPS:
		var rows: Array = group[1].filter(_can_ask)
		if rows.is_empty():
			continue
		if group[0]:
			_write(Vector2(WHAT.position.x + 5.0, floorf(y + tall - 3.0)), group[0], FAINT)
			y += tall
		else:
			y += 3.0
		for what: String in rows:
			_row("what:" + what, Rect2(WHAT.position.x + 2.0, y, WHAT.size.x - 4.0, tall), OrderPlan.NAMES[what] if what != "home" or not whom.all(func(one: Folk) -> bool: return one is Officer) else "Back to their post", plan.what == what)
			y += tall
	_focus("what", WHAT)


func _row(id: String, box: Rect2, words: String, lit: bool) -> void:
	_keys[id] = box
	if lit:
		draw_rect(box, Color(PICKED, 0.16))
		draw_rect(Rect2(box.position, Vector2(2, box.size.y)), PICKED)
	elif box.has_point(pointer):
		draw_rect(box, Color(1, 1, 1, 0.06))
	_write((box.position + Vector2(8, box.size.y - 3.0)).floor(), words, PICKED if lit else BagScreen.INK)


func _key(id: String, box: Rect2, words: String, lit: bool) -> void:
	_keys[id] = box
	draw_rect(box, Color(PICKED, 0.22) if lit else (Color("343a43") if box.has_point(pointer) else Color("262b32")))
	_edge(box, PICKED if lit else BagScreen.LINE)
	_write(box.position + Vector2(ceilf((box.size.x - Words.width(words)) / 2.0), box.size.y / 2.0 + 4.0).floor(), words, PICKED if lit else BagScreen.INK)


func _edge(box: Rect2, color: Color) -> void:
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), color)
	draw_rect(Rect2(box.position.x, box.end.y - 1.0, box.size.x, 1), color)
	draw_rect(Rect2(box.position.x, box.position.y, 1, box.size.y), color)
	draw_rect(Rect2(box.end.x - 1.0, box.position.y, 1, box.size.y), color)


## A thin line under the part that the arrows change.
func _focus(of: String, box: Rect2) -> void:
	_edge(box, Color(PICKED, 0.55) if part == of else Color(BagScreen.LINE, 0.6))


func _draw_plan() -> void:
	var has := OrderPlan.has_place(plan.what)
	var numbers := Building.HALLS.keys()
	numbers.sort()
	numbers.reverse()
	_write(Vector2(FLOORS.position.x, FLOORS.position.y - 4.0), "Where", FAINT)
	for i in numbers.size():
		var box := Rect2(FLOORS.position + Vector2(0, i * 18.0), Vector2(FLOORS.size.x, 16))
		_key("floor:%d" % numbers[i], box, str(numbers[i]), numbers[i] == plan.floor)
		var out := _sent_to(numbers[i])
		for k in mini(out.size(), 4): # a dot for everybody who was sent there
			draw_rect(Rect2(box.position + Vector2(2 + k * 5, 12), Vector2(3, 3)), _color_of(out[k]))
	draw_rect(PLAN, PANEL)
	var at := _under(pointer)
	for short: String in _laid.rooms:
		_draw_room(short, short == at and has)
	for hall: String in _laid.halls:
		var known := OrderPlan.knows_hall(game, hall)
		var picked: bool = has and plan.place == hall
		draw_rect(_laid.halls[hall], (Color("4d5b69") if hall != at or not has else Color("66788a")) if known else Color("20242b"))
		if not known:
			_edge(_laid.halls[hall], Color(BagScreen.LINE, 0.35))
		if picked:
			draw_rect(_laid.halls[hall], Color(PICKED, 0.45))
			_edge(_laid.halls[hall], PICKED)
	_draw_ways()
	_draw_middle(has)
	if has and plan.place and is_finite(plan.x) and _laid.halls.has(plan.place):
		_cross(_spot_of(plan))
	var side := 0
	for one: Dictionary in _sent_to(plan.floor):
		_tag(one, _spot_of(one.plan) + Vector2(0, 13.0 * side if one.plan.place == "" else 0.0))
		side += int(one.plan.place == "")
	if _my_floor() == plan.floor:
		_me()
	if at and has:
		_say_below(_cap(OrderPlan.full_name(plan.floor, at)) + _known_of(at))
	elif _laid.rooms.keys().any(func(short: String) -> bool: return game.visited.has(short)):
		_say_below("Red: things left in there. Blue: searched.")
	_focus("where", PLAN)


static func _cap(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## Like the minimap: what I have been through, and what I have not.
func _known_of(short: String) -> String:
	if not Building.ROOMS.has(short):
		return ""
	if not game.visited.has(short):
		return ": locked" if Minimap.is_known_locked(game, short) else ": not been there"
	return ": searched" if Minimap.is_searched(game, short) else ": not everything searched"


func _say_below(words: String) -> void:
	_write(Vector2(PLAN.position.x + 34.0, PLAN.position.y - 4.0), words, BagScreen.DIM)


func _draw_room(short: String, is_under: bool) -> void:
	var cell: Rect2 = (_laid.rooms[short] as Rect2).grow_individual(-1, -1, -1, -1)
	if not OrderPlan.knows(game, short):
		return
	var been := game.visited.has(short)
	var base := Color("262c34")
	if been:
		base = Minimap.SEARCHED.darkened(0.45) if Minimap.is_searched(game, short) else Minimap.LEFTOVERS.darkened(0.5)
	draw_rect(cell, base.lightened(0.12) if is_under else base)
	var picked: bool = OrderPlan.has_place(plan.what) and plan.place == short
	if picked:
		draw_rect(cell, Color(PICKED, 0.28))
	_edge(cell, PICKED if picked or _is_whole() else (LATE if Minimap.is_known_locked(game, short) else base.lightened(0.25)))
	var door: String = Building.ROOMS[short][0]
	var words: String = "Home" if short == Flats.HOME else ("Base" if short == OrderPlan.BASE else MapPage.NAMES[door][1] if MapPage.NAMES.has(door) else door)
	if Words.width(words) > cell.size.x - 4.0 and MapPage.NAMES.has(door): # "Machine", else what is written on the minimap
		words = words.get_slice(" ", 0)
		if Words.width(words) > cell.size.x - 4.0:
			words = MapPage.short_name(door)
	var up := 5.0 if _sent().any(func(one: Dictionary) -> bool: return one.plan.floor == plan.floor and one.plan.place == short) else 0.0 # their tag is below it
	_write((cell.get_center() + Vector2(-Words.width(words) / 2.0, 3.0 - up)).floor(), words, PICKED if picked else (BagScreen.INK if been else BagScreen.DIM))


## The order is for all of the floor.
func _is_whole() -> bool:
	return OrderPlan.has_place(plan.what) and plan.place == "" and "floor" in OrderPlan.WHERE[plan.what]


func _draw_middle(has: bool) -> void:
	var middle := (_laid.ring as Rect2).get_center()
	var words := "Floor %d" % plan.floor
	if has and "floor" in OrderPlan.WHERE[plan.what]:
		_key("whole", Rect2((middle - Vector2(36, 9)).floor(), Vector2(72, 17)), words, plan.place == "")
	else:
		_write((middle + Vector2(-Words.width(words) / 2.0, 3.0)).floor(), words, BagScreen.DIM)
	if not _laid.halls.keys().any(func(hall: String) -> bool: return OrderPlan.knows_hall(game, hall)):
		var line := "I have not been there."
		_write((middle + Vector2(-Words.width(line) / 2.0, 24.0)).floor(), line, FAINT)


## Stairs and the elevator, on the inner side of the halls.
func _draw_ways() -> void:
	var ways := []
	if Building.SHAFT_AT.has(plan.floor):
		ways.append([Building.SHAFT_AT[plan.floor][0], Building.SHAFT_AT[plan.floor][1], "Lift"])
	for flight: Array in Building.STAIRS:
		if flight[2].begins_with("stairs") and _laid.halls.has(flight[0]):
			ways.append([flight[0], flight[1], "Stairs"])
	for way: Array in ways:
		if OrderPlan.knows_hall(game, way[0]):
			var out := MapPage.OUT[MapPage.side_of(plan.floor, way[0])]
			var wide := Words.width(way[2])
			var at := MapPage.spot(plan.floor, way[0], way[1], _laid.ring) - out * (HALL_WIDE / 2.0 + 3.0 + (wide / 2.0 if out.x else 5.0))
			_write((at + Vector2(-wide / 2.0, 4.0)).floor(), way[2], FAINT)


func _cross(at: Vector2) -> void:
	at = at.floor()
	draw_rect(Rect2(at - Vector2(4, 0), Vector2(9, 1)), Color.WHITE)
	draw_rect(Rect2(at - Vector2(0, 4), Vector2(1, 9)), Color.WHITE)


func _me() -> void:
	var here := _my_place()
	if here == "":
		return
	var at := _spot_of({place = here, x = game.survivor.world_x})
	if _laid.rooms.has(here):
		at = (_laid.rooms[here] as Rect2).position + Vector2(7, 7)
	draw_rect(Rect2(at.floor() - Vector2(3, 3), Vector2(7, 7)), BACK)
	draw_rect(Rect2(at.floor() - Vector2(2, 2), Vector2(5, 5)), PICKED)


# --- those who are out ---------------------------------------------------------------------------------------------------------------

func _sent() -> Array:
	return game.alife.orders.sent.values()


func _sent_to(number: int) -> Array:
	return _sent().filter(func(one: Dictionary) -> bool: return one.plan.floor == number)


func _color_of(one: Dictionary) -> Color:
	return SENT[_sent().find(one) % SENT.size()]


## "2h 10m", or how long ago they should have been back.
func _time_of(one: Dictionary) -> String:
	if not is_finite(one.until):
		return ""
	var left: float = one.until - game.traces.now()
	if left < 0.0: # the way back takes a while
		return "due" if left > -1.0 else "late"
	return "%dh %02dm" % [int(left), int(fposmod(left, 1.0) * 60.0)] if left >= 1.0 else "%dm" % maxi(1, int(left * 60.0))


## "Boyd". Whoever has no name yet is a man in a red hoodie.
static func _short_name(called: String) -> String:
	return called.get_slice(" ", called.get_slice_count(" ") - 1) if called[0] == called[0].to_upper() and not called.begins_with("A ") and not called.begins_with("The ") else called


func _tag(one: Dictionary, at: Vector2) -> void:
	var words := _short_name(one.name).left(3)
	var time := _time_of(one)
	var wide := Words.width(words) + (Words.width(time) + 4.0 if time else 0.0) + 7.0
	var box := Rect2((at - Vector2(wide / 2.0, 6)).floor(), Vector2(wide, 12))
	box.position = box.position.clamp(PLAN.position, PLAN.end - box.size)
	draw_rect(box, BACK)
	_edge(box, _color_of(one))
	_write(box.position + Vector2(4, 9), words, _color_of(one))
	if time:
		_write(box.position + Vector2(8.0 + Words.width(words), 9), time, LATE if time == "late" else BagScreen.INK)


static func _fitting(words: String, wide: float) -> String:
	while words and Words.width(words) > wide:
		words = words.left(-1)
	return words


func _draw_right() -> void:
	draw_rect(RIGHT, PANEL)
	var x := RIGHT.position.x + 5.0
	var y := RIGHT.position.y + 13.0
	if OrderPlan.has_time(plan.what):
		_write(Vector2(x, y), "For how long", FAINT)
		for i in OrderPlan.HOURS.size():
			var hours: int = OrderPlan.HOURS[i]
			var box := Rect2(x, y + 4.0, RIGHT.size.x - 10.0, 14) if i == 0 else Rect2(x + (i - 1) * 27.2, y + 21.0, 25, 14)
			_key("hours:%d" % hours, box, ("Until I say otherwise" if plan.what in ["guard", "patrol"] else "Until it's done") if hours == 0 else "%dh" % hours, int(plan.hours) == hours)
		if part == "hours":
			_focus("hours", Rect2(x - 2.0, y + 2.0, RIGHT.size.x - 6.0, 35))
	y += 52.0
	if OrderPlan.has_place(plan.what):
		_write(Vector2(x, y), "And then", FAINT)
		var rows := _afters()
		for i in rows.size():
			_row("after:" + rows[i], Rect2(x - 3.0, y + 4.0 + i * ROW, RIGHT.size.x - 4.0, ROW), OrderPlan.AFTER[rows[i]], plan.after == rows[i])
		if part == "after":
			_focus("after", Rect2(x - 3.0, y + 3.0, RIGHT.size.x - 4.0, ROW * rows.size() + 2.0))
	y += 62.0
	draw_rect(Rect2(RIGHT.position.x, y - 9.0, RIGHT.size.x, 1), BagScreen.LINE)
	_write(Vector2(x, y + 4.0), "Sent out", FAINT)
	y += 8.0
	if _sent().is_empty():
		_write(Vector2(x, y + 10.0), "Nobody.", BagScreen.DIM)
	for one: Dictionary in _sent().slice(0, 4):
		draw_rect(Rect2(x, y + 4.0, 4, 4), _color_of(one))
		var time := _time_of(one)
		_write(Vector2(x + 8.0, y + 10.0), _fitting(_short_name(one.name), RIGHT.size.x - 20.0 - Words.width(time)), BagScreen.INK)
		_write(Vector2(RIGHT.end.x - 5.0 - Words.width(time), y + 10.0), time, LATE if time == "late" else BagScreen.INK)
		_write(Vector2(x + 8.0, y + 20.0), _fitting(OrderPlan.brief(one.plan), RIGHT.size.x - 16.0), BagScreen.DIM)
		y += 23.0
	_edge(RIGHT, Color(BagScreen.LINE, 0.6))


func _draw_says() -> void:
	draw_rect(SAYS, PANEL)
	var no := trouble()
	var lines := Words.wrap(no if no else "\"%s\"" % OrderPlan.sentence(plan), GIVE.position.x - SAYS.position.x - 20.0)
	for i in mini(lines.size(), 2):
		_write(SAYS.position + Vector2(8, 16.0 + i * 12.0), lines[i], LATE if no else BagScreen.INK)
	_write(SAYS.position + Vector2(8, 40), "Arrows choose   Page up, down: floor%s   Esc: close" % ("   Tab: who" if all.size() > 1 else ""), FAINT)
	if no == "":
		_key("give", GIVE, "Tell them  (Enter)", true)
	else:
		draw_rect(GIVE, Color("22262c"))
	_edge(SAYS, Color(BagScreen.LINE, 0.6))
