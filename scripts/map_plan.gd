class_name MapPlan
extends Control
## The whole building of a map: a row for each floor with its halls one after the other, and above them the flats, where
## their doors are. Click something to see what can be done with it, click it again to go in.

signal picked(short: String)
signal entered(short: String)

const ROW := 62.0
const LEFT := 52.0
const HALL_AT := 40.0
const HALL_TALL := 13.0
const DOOR := Vector2(30, 24)
const OTHERS := 76.0

var tables := {}
var map := {}
var chosen := ""
var _hits := []
var _mouse := Vector2(-1, -1)


static func name_of(short: String, data := {}) -> String:
	if short == "office_apartment":
		return "Home"
	if short == GameMap.HALL:
		return "Floor 25, north hall"
	if short.begins_with("hall_"):
		return "Floor %s, %s hall" % [short.get_slice("_", 1), short.get_slice("_", 2)]
	if short.begins_with("flat_"):
		var career := short.trim_prefix("flat_").trim_suffix("_closet")
		if Flats.NEIGHBOURS.has("flat_" + career):
			return "Flat, " + (Flats.NEIGHBOURS["flat_" + career] as String).to_lower() + (", closet" if short.ends_with("_closet") else "")
		return "Flat of the " + (Careers.ALL[career].name as String).to_lower() if Careers.ALL.has(career) else short.capitalize()
	if short.ends_with("_closet"):
		return name_of(short.trim_suffix("_closet")) + ", closet"
	if short.ends_with("_up"):
		return name_of(short.trim_suffix("_up")) + ", upstairs"
	if short.begins_with("stairs_"):
		return "Stairs, floor " + short.get_slice("_", 1) if short != "stairs_low" else "Stairs down to floor 23"
	if short.begins_with("escape_"):
		return "Fire escape, floor " + short.get_slice("_", 1)
	if short.begins_with("apt_"):
		return "Flat " + str(data.get("number", short.trim_prefix("apt_")))
	return MapCatalogue.sentence(short.replace("_", " "))


static func home_of(all: Dictionary, short: String) -> String:
	while all.closets.has(short) or all.upstairs.has(short):
		short = all.closets[short][0] if all.closets.has(short) else all.upstairs[short][0]
	return short


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_map(what: Dictionary) -> void:
	map = what
	tables = GameMap.tables_of(map)
	_lay_out()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and tables:
		_lay_out()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-1, -1)
		queue_redraw()


## Rectangles for everything: [box, name, words].
func _lay_out() -> void:
	_hits.clear()
	var floors: Array = tables.halls.keys()
	floors.sort()
	floors.reverse()
	var y := 4.0
	var wide := maxf(size.x - LEFT - OTHERS - 8.0, 120.0)
	var most := 1.0
	for number: int in floors:
		most = maxf(most, tables.halls[number].size())
	if GameMap.is_in(map, "roof"):
		_hits.append([Rect2(LEFT, y, wide, 16.0), "roof", "Roof"])
		if GameMap.is_in(map, "roof_access"):
			_hits.append([Rect2(LEFT + wide + 6.0, y, OTHERS - 4.0, 16.0), "roof_access", "Way up"])
		y += 22.0
	if GameMap.is_in(map, "site_west"):
		_hits.append([Rect2(LEFT, y, wide / 2.0 - 2.0, 16.0), "site_west", "Construction site, west"])
		_hits.append([Rect2(LEFT + wide / 2.0 + 2.0, y, wide / 2.0 - 2.0, 16.0), "site_north", "Construction site, north"])
		y += 22.0
	for number: int in floors:
		_hits.append([Rect2(2, y + HALL_AT - 2.0, LEFT - 6.0, 17.0), "floor %d" % number, "Floor %d" % number])
		var each := wide / most
		var ring: Array = tables.halls[number]
		for i in ring.size():
			var hall: String = ring[i]
			var from := LEFT + i * each
			_hits.append([Rect2(from, y + HALL_AT, each - 3.0, HALL_TALL), hall, MapBuilder.side_of(hall).capitalize()])
			var rooms: Array = tables.rooms.keys().filter(func(room: String) -> bool: return tables.rooms[room][1] == hall and GameMap.is_in(map, _file(room)))
			rooms.sort_custom(func(a: String, b: String) -> bool: return tables.rooms[a][2] < tables.rooms[b][2])
			var tight := minf(DOOR.x, (each - 4.0) / maxf(rooms.size(), 1.0) - 2.0)
			var last := from - 2.0
			for k in rooms.size():
				var room: String = rooms[k]
				var x := from + each * clampf(tables.rooms[room][2] / maxf(tables.widths.get(hall, 1500.0), 1.0), 0.0, 1.0) - tight / 2.0
				x = clampf(x, last + 2.0, from + each - 3.0 - (rooms.size() - k) * (tight + 2.0) + 2.0)
				last = x + tight
				_hits.append([Rect2(x, y + HALL_AT - DOOR.y - 3.0, tight, DOOR.y), room, "Home" if room == "office_apartment" else str(tables.rooms[room][0])])
				var up := 0
				for behind: String in tables.upstairs.keys() + tables.closets.keys():
					if home_of(tables, behind) == room and GameMap.is_in(map, behind):
						_hits.append([Rect2(x + up * 11.0, y + HALL_AT - DOOR.y - 13.0, 10.0, 9.0), behind, "U" if behind.ends_with("_up") else "C"])
						up += 1
		var line := 0
		for short: String in ["stairs_%d" % number, "stairs_low" if number == 24 else "", "escape_%d" % number]:
			if short and GameMap.is_in(map, short):
				_hits.append([Rect2(LEFT + wide + 6.0, y + 4.0 + line * 17.0, OTHERS - 4.0, 15.0), short, "To floor 23" if short == "stairs_low" else name_of(short).get_slice(",", 0)])
				line += 1
		y += ROW
	if map.get("base", "") == "original":
		y += 16.0
		var x := LEFT
		for flat: String in Careers.ORDER.map(Flats.flat_of) + Flats.NEIGHBOURS.keys():
			if flat == Flats.HOME:
				continue
			for short: String in [flat, flat + "_closet"]:
				if GameMap.is_in(map, short):
					var tall := 96.0 if short == flat else 14.0
					if x + tall > size.x - 4.0:
						x = LEFT
						y += 20.0
					_hits.append([Rect2(x, y, tall, 16.0), short, "C" if short != flat else Flats.NEIGHBOURS[flat] if Flats.NEIGHBOURS.has(flat) else Careers.ALL[Flats.career_of(flat)].name])
					x += tall + 3.0
		y += 24.0
	custom_minimum_size.y = y + 4.0
	queue_redraw()


## The scene of a place that is dealt anew in every game: any of the doors on floor 23 has another flat each time.
func _file(room: String) -> String:
	return room if GameMap.is_in(map, room) or map.get("base", "") != "original" or room in map.get("gone", []) else "apt_2504"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit(event.position)
		if hit and (hit == chosen or event.double_click) and not hit.begins_with("floor "):
			entered.emit(hit)
		else:
			chosen = hit
			picked.emit(hit)
			queue_redraw()
		accept_event()


func _hit(at: Vector2) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		if _hits[i][0].has_point(at):
			return _hits[i][1]
	return ""


func _draw() -> void:
	var under := _hit(_mouse)
	for hit: Array in _hits:
		var box: Rect2 = hit[0]
		var short: String = hit[1]
		var is_hall := MapLinks.is_hall(tables, short)
		var fill := Color("33404b") if is_hall else MapLook.PANEL.lightened(0.07)
		if short.begins_with("floor "):
			fill = Color.TRANSPARENT
		elif not GameMap.is_in(map, short):
			fill = MapLook.BACK # dealt anew in every game
		if short == under:
			fill = MapLook.LIT.lightened(0.1)
		draw_rect(box, fill)
		var edge := MapLook.PICKED if short == chosen else (MapLook.GOOD if map.places.has(short) and map.get("base", "") == "original" else MapLook.LINE.darkened(0.2))
		if not short.begins_with("floor ") or short == chosen:
			draw_rect(box, edge, false, 1.0)
		if is_hall:
			_draw_lift(short, box)
		var words := MapLook.plain(hit[2])
		if box.size.x < 30.0 and words.is_valid_int() and words.length() > 2: # the row says which floor it is
			words = words.right(2)
		var letters := BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		while letters > box.size.x - 3.0 and words.length() > 1:
			words = words.left(-1)
			letters = BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(BagScreen.FONT, (box.position + Vector2((box.size.x - letters) / 2.0, box.size.y / 2.0 + 4.0)).floor(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MapLook.INK if short != "" else MapLook.DIM)
	if map.get("base", "") == "original":
		for hit: Array in _hits:
			if hit[1].begins_with("flat_"):
				draw_string(BagScreen.FONT, Vector2(LEFT, hit[0].position.y - 5.0), "Homes of the other careers. They stand behind any door.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MapLook.DIM)
				break


func _draw_lift(hall: String, box: Rect2) -> void:
	for number: int in tables.shaft_at:
		var at: Array = tables.shaft_at[number]
		if at[0] == hall:
			var x: float = (box.position.x + box.size.x * at[1] / tables.widths.get(hall, 1500.0))
			draw_rect(Rect2(floorf(x) - 4.0, box.position.y + 2.0, 8.0, box.size.y - 4.0), Color(MapLook.DIM, 0.35))
			draw_rect(Rect2(floorf(x), box.position.y + 2.0, 1.0, box.size.y - 4.0), MapLook.BACK)
