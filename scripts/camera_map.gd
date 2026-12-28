class_name CameraMap
extends RefCounted
## The plan beside the picture in DeskCameras: one floor from above, like the Minimap, with a sign for every camera that this
## computer can show. It knows the cameras of its CameraPicture and whether they send something, and nothing about who is
## where. Floors are drawn from the tables of Building, so new ones show up by themselves.

const SIZE := Vector2(116, 134)
const TAB := 12.0
const PLAN := Rect2(0, 15, 116, 88)
## The boxes that can be clicked are larger than the signs.
const SIGN := 7.0
const LIVE := Color("8fc0bd")
const SILENT := Color("7d6a4c")
const BROKEN := Color("d0755a")
const CHOSEN := Color("f4e3a1")
## In places that are no floors with halls in a ring: their names on the tab, and what stands in the row.
const OUTSIDE := {"roof": ["Roof", ["roof_access", "roof"]], "site": ["Site", ["site_west", "site_north"]]}

## The floor that is shown: a number, or a key of OUTSIDE.
var shown: Variant = null
var _game: Game
## By floor, see `_lay`. Floors do not change while somebody looks.
var _plans := {}


func _init(game: Game) -> void:
	_game = game


func floor_of(camera: WallCamera) -> Variant:
	var short := Building.home_of(Building.short(camera.level().scene_file_path))
	for one: String in OUTSIDE:
		if short.begins_with(one):
			return one
	return _game.building.floor_of(Building.place(short))


## Every floor with one of these cameras, the uppermost first.
func floors(cameras: Array) -> Array:
	var all := []
	for camera: WallCamera in cameras:
		var one: Variant = floor_of(camera)
		if not all.any(func(other: Variant) -> bool: return str(other) == str(one)):
			all.append(one)
	all.sort_custom(func(a: Variant, b: Variant) -> bool: return _height(a) > _height(b))
	return all


static func _height(one: Variant) -> int:
	return one if one is int else (1001 if one == "roof" else 1000)


func show_floor_of(camera: WallCamera) -> void:
	shown = floor_of(camera)


# --- where everything is -------------------------------------------------------------------------------------------------

func _plan() -> Dictionary:
	if not _plans.has(shown):
		_plans[shown] = _lay(shown)
	return _plans[shown]


## {halls, rooms, doors, ways, ring}, as in Minimap.
func _lay(one: Variant) -> Dictionary:
	var ring := Rect2(PLAN.position + Minimap.DEEP + Vector2.ONE * Minimap.HALL_WIDE / 2.0, PLAN.size - Minimap.DEEP * 2.0 - Vector2.ONE * Minimap.HALL_WIDE)
	var all := {halls = {}, rooms = {}, doors = {}, ways = {}, ring = ring}
	if one is String:
		var row: Array = OUTSIDE[one][1].filter(func(short: String) -> bool: return Flats.exists(Building.place(short)))
		var long := 0.0
		for short: String in row:
			long += _game.building.width(Building.place(short))
		var x := PLAN.position.x + 2.0
		for short: String in row:
			var wide := roundf((PLAN.size.x - 4.0 - 2.0 * (row.size() - 1)) * _game.building.width(Building.place(short)) / long)
			all.halls[short] = Rect2(x, roundf(PLAN.get_center().y - 8.0), wide, 16)
			x += wide + 2.0
		return all
	for hall: String in Building.HALLS.get(one, []):
		var a := MapPage.spot(one, hall, 0.0, ring)
		var b := MapPage.spot(one, hall, INF, ring)
		all.halls[hall] = Rect2(a.min(b), (a - b).abs()).grow(Minimap.HALL_WIDE / 2.0)
		Minimap._lay_rooms(all, one, hall)
	return all


## Where on the plan that spot of a place is.
func spot(short: String, x: float) -> Vector2:
	var plan := _plan()
	if shown is String:
		var box: Rect2 = plan.halls.get(short, PLAN)
		return Vector2(lerpf(box.position.x + 4.0, box.end.x - 4.0, clampf(x / _game.building.width(Building.place(short)), 0.0, 1.0)), box.get_center().y)
	if short in plan.halls:
		return MapPage.spot(shown, short, x, plan.ring)
	while Building.behind(short): # what is behind a door in there, or upstairs, is where its way in is
		x = Building.behind(short)[1]
		short = Building.behind(short)[0]
	if plan.rooms.has(short):
		var cell: Rect2 = (plan.rooms[short] as Rect2).grow(-4.0)
		var way: Vector2 = plan.ways[short]
		var right := Vector2(-way.y, way.x)
		return cell.get_center() + right * (clampf(x / _game.building.width(Building.place(short)), 0.0, 1.0) - 0.5) * absf(cell.size.dot(right))
	for flight: Array in Building.STAIRS:
		if flight[2] == short and flight[0] in plan.halls: # beside the hall, on the inner side
			var core := (plan.ring as Rect2).grow(-Minimap.HALL_WIDE / 2.0 - 5.0)
			return MapPage.spot(shown, flight[0], flight[1], plan.ring).clamp(core.position, core.end)
	for hall: String in plan.halls:
		if Building.duct_by(hall) == short:
			return MapPage.spot(shown, hall, x / _game.building.width(Building.place(short)) * Building.WIDTHS[hall], plan.ring) + MapPage.OUT[MapPage.side_of(shown, hall)] * 6.0
	return Vector2(PLAN.end.x - 8.0, PLAN.get_center().y) if short.begins_with("escape") else (plan.ring as Rect2).get_center() + Vector2(0, 12)


## The boxes of the cameras on this floor, by their index in `cameras`. Two in one spot stand side by side.
func signs(cameras: Array) -> Dictionary:
	var all := {}
	for i in cameras.size():
		var camera: WallCamera = cameras[i]
		if str(floor_of(camera)) != str(shown):
			continue
		var at := spot(Building.short(camera.level().scene_file_path), camera.place_in_level().x)
		var box := Rect2((at - Vector2.ONE * SIGN / 2.0).round(), Vector2.ONE * SIGN)
		var home := box.position
		var off := (at - PLAN.get_center()) / PLAN.size
		var ways := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
		if absf(off.x) > absf(off.y): # along the hall first
			ways = [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]
		var within := PLAN
		for cell: Rect2 in _plan().rooms.values():
			if cell.has_point(at):
				within = cell.grow(1.0)
		for step in 200: # always further away: pixel by pixel in the same room, then anywhere
			var in_room := step < 80
			if (not in_room or within.encloses(box)) and not all.values().any(func(other: Rect2) -> bool: return other.intersects(box)):
				break
			var way: Vector2 = ways[step % 2] if in_room else ways[step % 4]
			var far := floorf(step / 2.0) + 1.0 if in_room else floorf((step - 80) / 4.0) + 1.0
			box.position = (home + way * far).clamp(PLAN.position, PLAN.end - box.size)
		all[i] = box
	return all


## What can be clicked: "floor:" and "camera:" with a number behind it, measured from the corner of the map.
func buttons(cameras: Array) -> Dictionary:
	var all := {}
	var row := floors(cameras)
	var wide := minf(28.0, floorf(SIZE.x / maxf(1.0, row.size())))
	for i in row.size():
		all["floor:%d" % i] = Rect2(i * wide, 0, wide - 1.0, TAB)
	var there := signs(cameras)
	for i: int in there:
		all["camera:%d" % i] = there[i]
	return all


# --- the picture -----------------------------------------------------------------------------------------------------------

## `beat` goes from 0 to 1 and back, slowly.
func draw(screen: DesktopScreen, at: Vector2, feed: CameraPicture, beat: float) -> void:
	var cameras := feed.cameras
	var all := buttons(cameras)
	var row := floors(cameras)
	for i in row.size():
		var box: Rect2 = all["floor:%d" % i]
		var words := str(row[i]) if row[i] is int else (OUTSIDE[row[i]][0] as String)
		if row[i] is int and Words.width(words + "F") + 4.0 <= box.size.x:
			words += "F"
		elif Words.width(words) > box.size.x:
			words = words.left(1)
		screen._button(Rect2(box.position + at, box.size), words, DesktopScreen.TEAL if str(row[i]) == str(shown) else DesktopScreen.LINE)
	screen.draw_rect(Rect2(PLAN.position + at, PLAN.size), DesktopScreen.INK)
	if shown == null:
		return
	_draw_floor(screen, at, all)
	_draw_reach(screen, at, feed.camera, beat)
	var under := -1
	for id: String in all:
		if not id.begins_with("camera:"):
			continue
		var i := id.to_int()
		var box := Rect2((all[id] as Rect2).position + at, (all[id] as Rect2).size)
		if box.has_point(screen.pointer):
			under = i
		_draw_sign(screen, box, cameras[i], cameras[i] == feed.camera, box.has_point(screen.pointer))
	_draw_words(screen, at + Vector2(0, PLAN.end.y + 4.0), cameras, under)


## Names of rooms only where no sign of a camera lies on them.
func _draw_floor(screen: DesktopScreen, at: Vector2, boxes: Dictionary) -> void:
	var plan := _plan()
	for short: String in plan.rooms:
		var cell: Rect2 = plan.rooms[short]
		screen.draw_rect(Rect2(cell.position + at, cell.size), Minimap.UNKNOWN)
		screen.draw_rect(Rect2(cell.position + at + Vector2(0.5, 0.5), cell.size - Vector2.ONE), Color("3a434e"), false, 1.0)
		var words := MapPage.short_name(Building.ROOMS[short][0])
		var name_box := Rect2(cell.get_center() - Vector2(Words.width(words) / 2.0, 4.0), Vector2(Words.width(words), 8.0))
		if name_box.size.x + 1.0 <= cell.size.x and not boxes.values().any(func(box: Rect2) -> bool: return box.intersects(name_box)):
			screen._middle(words, at.x + cell.get_center().x + 0.5, at.y + cell.get_center().y - 3.0, Color(DesktopScreen.DIM, 0.4))
	for hall: String in plan.halls:
		screen.draw_rect(Rect2((plan.halls[hall] as Rect2).position + at, (plan.halls[hall] as Rect2).size), Minimap.HALL_UNKNOWN.lightened(0.12))
	if shown is int:
		screen._middle("%dF" % shown, at.x + (plan.ring as Rect2).get_center().x, at.y + (plan.ring as Rect2).get_center().y - 4.0, DesktopScreen.PALE)


## The part of a hall that is in the picture now.
func _draw_reach(screen: DesktopScreen, at: Vector2, camera: WallCamera, beat: float) -> void:
	if camera == null or str(floor_of(camera)) != str(shown) or not Cctv.is_live(_game, camera):
		return
	var short := Building.short(camera.level().scene_file_path)
	if not short in _plan().halls:
		return
	var sees := Cctv.reach_of(camera)
	var a := spot(short, sees.x)
	var b := spot(short, sees.y)
	var box := Rect2(a.min(b), (a - b).abs()).grow(2.0)
	screen.draw_rect(Rect2((box.position + at).round(), box.size.round()), Color(CHOSEN, 0.3 + 0.2 * beat))


## Filled while it sends a picture, empty without power, a cross once it is broken. Those on three legs are diamonds.
func _draw_sign(screen: DesktopScreen, box: Rect2, camera: WallCamera, is_chosen: bool, is_under: bool) -> void:
	var middle := (box.position + box.size / 2.0).floor()
	if is_chosen or is_under:
		screen.draw_rect(box.grow(1.0), Color(CHOSEN if is_chosen else DesktopScreen.PALE, 1.0 if is_chosen else 0.6))
	screen.draw_rect(box, DesktopScreen.INK)
	if camera.broken:
		draw_cross(screen, middle)
	elif not Cctv.is_live(_game, camera):
		draw_ring(screen, middle)
	elif camera is TripodCamera:
		draw_diamond(screen, middle)
	else:
		screen.draw_rect(Rect2(middle - Vector2(2, 2), Vector2(5, 5)), LIVE)


static func draw_cross(screen: DesktopScreen, middle: Vector2) -> void:
	for i in range(-2, 3):
		screen.draw_rect(Rect2(middle + Vector2(i, i), Vector2.ONE), BROKEN)
		screen.draw_rect(Rect2(middle + Vector2(i, -i), Vector2.ONE), BROKEN)


static func draw_diamond(screen: DesktopScreen, middle: Vector2) -> void:
	for i in range(-2, 3):
		screen.draw_rect(Rect2(middle + Vector2(-2 + absi(i), i), Vector2(5 - absi(i) * 2, 1)), LIVE)


static func draw_ring(screen: DesktopScreen, middle: Vector2) -> void:
	screen.draw_rect(Rect2(middle - Vector2(2, 2), Vector2(5, 5)), SILENT)
	screen.draw_rect(Rect2(middle - Vector2(1, 1), Vector2(3, 3)), DesktopScreen.INK)


## What the signs mean, or the camera under the mouse.
func _draw_words(screen: DesktopScreen, at: Vector2, cameras: Array, under: int) -> void:
	if under >= 0:
		var camera: WallCamera = cameras[under]
		screen._text(PhonePage._cut(camera.camera_name, SIZE.x), at, DesktopScreen.PALE)
		screen._text("Broken" if camera.broken else ("Sends a picture" if Cctv.is_live(_game, camera) else "No power there"), at + Vector2(0, 12), DesktopScreen.DIM)
		return
	screen.draw_rect(Rect2(at + Vector2(1, 1), Vector2(5, 5)), LIVE)
	screen._text("Live", at + Vector2(10, 0), DesktopScreen.DIM)
	draw_cross(screen, at + Vector2(53, 3))
	screen._text("Broken", at + Vector2(60, 0), DesktopScreen.DIM)
	draw_ring(screen, at + Vector2(3, 15))
	screen._text("No power", at + Vector2(10, 12), DesktopScreen.DIM)
	if cameras.any(func(one: WallCamera) -> bool: return one is TripodCamera):
		draw_diamond(screen, at + Vector2(73, 15))
		screen._text("Tripod", at + Vector2(80, 12), DesktopScreen.DIM)
