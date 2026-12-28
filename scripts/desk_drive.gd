class_name DeskDrive
extends DeskApp
## The USB stick that the survivor carries: which programs are on it, and copying them between it and this computer. It is on
## every computer, so that one finds out what a stick is good for before there is one.

const ROW := 18.0
const TOP := 34.0
const HALF := 154.0
## Seconds that a gigabyte takes. Only while somebody looks.
const TAKES := 1.2

## The number of the stick that is plugged in, for whoever carries several.
var _which := 0
## What is being copied: [id, whether it goes onto the stick, seconds so far, the stick], or empty.
var _copying := []
var _message := ""


func _init() -> void:
	title = "USB"
	icon = 13
	extent = Vector2(HALF * 2.0 + 4.0, 142)


func opened() -> void:
	_message = ""


func closed() -> void:
	_copying = []


func sticks() -> Array:
	return screen.game.inventory.carried().filter(func(item: Item) -> bool: return item.id == Item.STICK) if screen.game else []


func stick() -> Item:
	var all := sticks()
	return all[_which % all.size()] if all else null


func _on_stick() -> Array:
	return stick().programs() if stick() else []


func _row(i: int, is_stick: bool) -> Rect2:
	return Rect2(area().position + Vector2(4.0 + (HALF if is_stick else 0.0), TOP + i * ROW), Vector2(HALF - 4.0, ROW - 2.0))


func buttons() -> Dictionary:
	var all := {}
	if stick() == null or _copying:
		return all
	for id: String in screen.installed:
		if not id in _on_stick():
			all["copy:" + id] = Rect2(_row(screen.installed.find(id), false).end - Vector2(43, 15), Vector2(42, 14))
	for i in _on_stick().size():
		var id: String = _on_stick()[i]
		var end := _row(i, true).end
		all["delete:" + id] = Rect2(end - Vector2(15, 15), Vector2(14, 14))
		if not screen.has_program(id):
			all["install:" + id] = Rect2(end - Vector2(60, 15), Vector2(44, 14))
	if sticks().size() > 1:
		all["next"] = Rect2(area().end.x - 38.0, area().position.y + 3.0, 34, 14)
	return all


func press(id: Variant) -> void:
	_message = ""
	var what: String = (id as String).get_slice(":", 0)
	var which: String = (id as String).get_slice(":", 1)
	match what:
		"next":
			_which = (_which + 1) % sticks().size()
		"delete":
			stick().programs().erase(which)
		"install":
			_copying = [which, false, 0.0, stick()]
		"copy":
			if Programs.filled(_on_stick()) + Programs.size_of(which) > Programs.STICK:
				_message = "Not enough room on the stick."
			else:
				_copying = [which, true, 0.0, stick()]


func process(delta: float, in_front: bool) -> void:
	if _copying.is_empty():
		return
	if not _copying[3] in sticks():
		_copying = []
		_message = "The stick is gone."
		return
	if not in_front or not (screen.game.computer.visible and screen.game.computer._shown == screen):
		return
	_copying[2] += delta
	if _share() < 1.0:
		return
	var id: String = _copying[0]
	if _copying[1]:
		_copying[3].programs().append(id)
		_message = "%s is on the stick." % Programs.title_of(id)
	else:
		screen.install(id)
		_message = "%s is installed." % Programs.title_of(id)
	_copying = []


func _share() -> float:
	return _copying[2] / (Programs.size_of(_copying[0]) * TAKES)


func draw() -> void:
	var corner := area().position
	if stick() == null:
		screen._middle("No USB stick.", area().get_center().x, corner.y + 48.0, DesktopScreen.PALE)
		screen._middle("With one in my pocket, programs can be", area().get_center().x, corner.y + 64.0, DesktopScreen.DIM)
		screen._middle("copied from one computer to another.", area().get_center().x, corner.y + 75.0, DesktopScreen.DIM)
		return
	screen._text("USB stick, %d of %d GB full" % [Programs.filled(_on_stick()), Programs.STICK], corner + Vector2(6, 6), DesktopScreen.DIM)
	screen._text("This computer", corner + Vector2(6, 22), DesktopScreen.BRIGHT)
	screen._text("USB stick", corner + Vector2(HALF + 6.0, 22), DesktopScreen.BRIGHT)
	_draw_list(screen.installed, false, "Nothing to copy")
	_draw_list(_on_stick(), true, "Empty")
	var all := buttons()
	for id: String in all:
		var what := id.get_slice(":", 0)
		screen._button(all[id], {"copy": "Copy >", "install": "Install", "delete": "x", "next": "Next"}[what], DesktopScreen.TEAL if what in ["copy", "install"] else DesktopScreen.LINE)
	var y := area().end.y - 16.0
	if _copying:
		var bar := Rect2(corner.x + 6.0, y + 9.0, extent.x - 12.0, 3)
		screen._text(("Copying %s" if _copying[1] else "Installing %s") % Programs.title_of(_copying[0]), Vector2(corner.x + 6.0, y - 3.0), DesktopScreen.PALE)
		screen.draw_rect(bar, DesktopScreen.INK)
		screen.draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * minf(1.0, _share())), 3)), DesktopScreen.TEAL)
	elif _message:
		screen._text(_message, Vector2(corner.x + 6.0, y + 2.0), DesktopScreen.PALE)


func _draw_list(ids: Array, is_stick: bool, without: String) -> void:
	for i in ids.size():
		var row := _row(i, is_stick)
		screen.draw_rect(row, DesktopScreen.SHEET)
		screen.draw_texture_rect_region(Desktop.ICONS, Rect2(row.position + Vector2(3, 3), Vector2(10, 10)), Rect2(Programs.icon_of(ids[i]) * 20, 0, 20, 20))
		screen._text(Programs.title_of(ids[i]), row.position + Vector2(17, 4), DesktopScreen.PALE)
	if ids.is_empty():
		screen._text(without, _row(0, is_stick).position + Vector2(3, 4), DesktopScreen.DIM)
