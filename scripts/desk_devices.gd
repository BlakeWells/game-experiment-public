class_name DeskDevices
extends DeskApp
## Motion sensors and tripod cameras of the survivor: which there are, connecting them to this computer, and what the
## sensors felt.

const ROW := 24.0
const ROWS := 4
const LINES := 5
const TOP := 20.0

var _first := 0
## The number of the one whose entries are shown.
var _chosen := 0


func _init() -> void:
	title = "Devices"
	icon = 11
	extent = Vector2(312, 194)


func _all() -> Array:
	return screen.game.gadgets.all() if screen.game else []


## Those in the list right now.
func _shown() -> Array:
	var all := _all()
	_first = clampi(_first, 0, maxi(0, all.size() - ROWS))
	return all.slice(_first, _first + ROWS)


func _is_linked(one: Array) -> bool:
	return one[4].tag in screen.links.tags


func _row(i: int) -> Rect2:
	return Rect2(area().position + Vector2(4, TOP + i * ROW), Vector2(extent.x - 8.0, ROW - 2.0))


func buttons() -> Dictionary:
	var all := {"sound": Rect2(area().end.x - 74.0, area().position.y + 3.0, 70, 14)}
	var shown := _shown()
	for i in shown.size():
		var one: Array = shown[i][1]
		var row := _row(i)
		if not _is_linked(one):
			all["link:%d" % one[4].tag] = Rect2(row.end.x - 62.0, row.position.y + 4.0, 58, 14)
		elif one[4].id == "tripod_camera":
			all["watch:%d" % one[4].tag] = Rect2(row.end.x - 62.0, row.position.y + 4.0, 58, 14)
		all["row:%d" % one[4].tag] = row # after what lies on it, so that a click finds that first
	return all


func press(id: Variant) -> void:
	if id == "sound":
		screen.links.quiet = not screen.links.quiet
		return
	var tag := (id as String).get_slice(":", 1).to_int()
	_chosen = tag
	if (id as String).begins_with("link"):
		screen.links.tags.append(tag)
		add_cameras(desktop)
	elif (id as String).begins_with("watch"):
		add_cameras(desktop)
		var cameras := desktop.called("Cameras") as DeskCameras
		desktop.start(cameras)
		cameras.show_tag(tag)


func wheel(step: int) -> void:
	_first += step


## A computer without the cameras of the building gets their program with the first of one's own.
static func add_cameras(to: Desktop) -> void:
	if to.called("Cameras") == null and to.screen.game and to.screen.game.gadgets.all().any(func(found: Array) -> bool: return found[1][4].id == "tripod_camera" and found[1][4].tag in to.screen.links.tags):
		to.add(DeskCameras.new(null, to.screen.game))


func _ago(at: float) -> String:
	var minutes := int((screen.game.traces.now() - at) * 60.0)
	return "just now" if minutes < 1 else ("%d min ago" % minutes if minutes < 60 else "%d h ago" % (minutes / 60))


func _state_of(one: Array) -> String:
	if not _is_linked(one):
		return "Found, not connected"
	if one[4].broken:
		return "No signal"
	if one[4].id == "tripod_camera":
		return "Looks to the %s" % ("right" if one[3] > 0.0 else "left")
	if not screen.game.gadgets.is_running(one):
		return "Battery empty"
	return "Last movement %s" % _ago(one[4].log[-1][1]) if one[4].log else "Nothing moved yet"


func draw() -> void:
	var corner := area().position
	var all := buttons()
	screen._button(all.sound, "Sound off" if screen.links.quiet else "Sound on", DesktopScreen.LINE if screen.links.quiet else DesktopScreen.TEAL)
	var shown := _shown()
	var many := _all().size()
	screen._text("%d of %d connected" % [_all().filter(func(found: Array) -> bool: return _is_linked(found[1])).size(), many] if many else "Your own devices", corner + Vector2(6, 6), DesktopScreen.DIM)
	if shown.is_empty():
		screen._middle("Nothing in range.", area().get_center().x, corner.y + 80.0, DesktopScreen.PALE)
		screen._middle("Set up a motion sensor or a tripod camera.", area().get_center().x, corner.y + 94.0, DesktopScreen.DIM)
		return
	if not shown.any(func(found: Array) -> bool: return found[1][4].tag == _chosen):
		_chosen = shown[0][1][4].tag
	for i in shown.size():
		_draw_row(shown[i], _row(i), all)
	if many > ROWS: # how far down the list is
		var tall := ROWS * ROW
		screen.draw_rect(Rect2(area().end.x - 3.0, corner.y + TOP + tall * _first / many, 2, tall * ROWS / many), DesktopScreen.LINE)
	for found: Array in shown:
		if found[1][4].tag == _chosen:
			_draw_log(found[1])


func _draw_row(found: Array, row: Rect2, all: Dictionary) -> void:
	var one: Array = found[1]
	screen.draw_rect(row, DesktopScreen.SHEET.lightened(0.08) if one[4].tag == _chosen or desktop.is_over(self, row) else DesktopScreen.SHEET)
	var lamp := DesktopScreen.RED if one[4].broken else (DesktopScreen.TEAL if _is_linked(one) else DesktopScreen.LINE)
	screen.draw_rect(Rect2(row.position + Vector2(5, 8), Vector2(5, 5)), lamp)
	screen._text(PhonePage._cut("%s  %s" % [Gadgets.name_of(one), screen.game.gadgets.where(found[0])], row.size.x - 84.0), row.position + Vector2(16, 2), DesktopScreen.PALE)
	screen._text(_state_of(one), row.position + Vector2(16, 12), DesktopScreen.DIM)
	for what: String in ["link", "watch"]:
		var id := "%s:%d" % [what, one[4].tag]
		if all.has(id):
			screen._button(all[id], "Connect" if what == "link" else "Watch", DesktopScreen.TEAL)


func _draw_log(one: Array) -> void:
	var at := area().position + Vector2(6, TOP + ROWS * ROW + 6.0)
	screen.draw_rect(Rect2(at - Vector2(2, 4), Vector2(extent.x - 8.0, 1)), DesktopScreen.LINE)
	if one[4].id == "tripod_camera" or not _is_linked(one):
		screen._text("Press Watch to look through it." if _is_linked(one) else "Connect it to see what it has to say.", at + Vector2(0, 4), DesktopScreen.DIM)
		return
	var log: Array = one[4].log
	for i in mini(LINES, log.size()):
		var entry: Array = log[-1 - i]
		var y := at.y + 2.0 + i * 13.0
		var day := int(entry[0] / 24.0)
		screen._text("Day %d, %s" % [day, WatchPage.clock_words(entry[0] - day * 24.0)], Vector2(at.x, y), DesktopScreen.DIM)
		screen._text("You, by your phone" if entry[3] else "Movement, to the %s" % ("right" if entry[2] > 0.0 else "left"), Vector2(at.x + 96.0, y), DesktopScreen.DIM if entry[3] else DesktopScreen.PALE)
