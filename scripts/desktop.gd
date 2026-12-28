class_name Desktop
extends RefCounted
## What a computer shows once somebody is signed in: icons, windows that can be moved, and a bar with a menu, the open
## programs and the time. Programs are DeskApps; `add` one more and it has an icon, a line in the menu and a window.

const BAR := 16.0
const ICON := Vector2(56, 40)
const ICONS := preload("res://art/desk_icons.png")
const WIDE_PAPER := preload("res://art/wallpaper_wide.png")
## The picture's tint. The last one has no picture at all.
const PAPERS := [Color(0.72, 0.74, 0.78), Color(0.62, 0.42, 0.40), Color("20262d")]
const MENU := 116.0
const NOTICE := Vector2(212, 44)

var screen: DesktopScreen
var apps: Array[DeskApp] = []
## Those with a window, the one in front last.
var open: Array[DeskApp] = []
var is_menu_open := false
var read := {}
var paper := 0
var is_dark := false
## A few lines at the lower right for a while, or until they are clicked.
var notice: PackedStringArray = []
var _notice_for := 0.0
var _dragged: DeskApp
var _held_at := Vector2.ZERO


func _init(for_screen: DesktopScreen) -> void:
	screen = for_screen


func add(app: DeskApp) -> void:
	apps.append(app.setup(self))


func called(title: String) -> DeskApp:
	for app in apps:
		if app.title == title:
			return app
	return null


## The window in front.
func top() -> DeskApp:
	for i in range(open.size() - 1, -1, -1):
		if not open[i].is_small:
			return open[i]
	return null


func start(app: DeskApp) -> void:
	if not app in open:
		var step := open.size() % 5
		app.at = Vector2(96 + step * 14, 14 + step * 9)
		app.at = _kept_inside(app, app.at)
		app.opened()
	app.is_small = false
	open.erase(app)
	open.append(app)


func close(app: DeskApp) -> void:
	open.erase(app)
	app.closed()


func close_all() -> void:
	for app: DeskApp in open.duplicate():
		close(app)
	is_menu_open = false


func tell(lines: PackedStringArray, seconds := 9.0) -> void:
	notice = lines
	_notice_for = seconds


## Nobody looks at the screen any more.
func on_left() -> void:
	_dragged = null
	for app in open:
		app.process(0.0, false)


func process(delta: float) -> void:
	_notice_for -= delta
	if _notice_for <= 0.0:
		notice.clear()
	if _dragged:
		_dragged.at = _kept_inside(_dragged, screen.pointer - _held_at)
	for app in open:
		app.process(delta, app == top())


## The title bar always stays within reach.
func _kept_inside(app: DeskApp, at: Vector2) -> Vector2:
	var room := Vector2(DesktopScreen.SIZE) - Vector2(0, BAR)
	return Vector2(clampf(at.x, 40.0 - app.extent.x, room.x - 40.0), clampf(at.y, 0.0, room.y - DeskApp.TITLE)).round()


# --- clicks -------------------------------------------------------------------------------------------------------

func _bar() -> Rect2:
	return Rect2(0, DesktopScreen.SIZE.y - BAR, DesktopScreen.SIZE.x, BAR)


## Rows of the menu move closer together when there are many programs.
func _menu_row() -> float:
	return minf(16.0, floorf((_bar().position.y - 24.0 - screen.ways_out().size() * 16.0) / maxf(1.0, apps.size())))


func _menu_box() -> Rect2:
	var tall := apps.size() * _menu_row() + screen.ways_out().size() * 16.0 + 24.0
	return Rect2(0, _bar().position.y - tall, MENU, tall)


func _notice_box() -> Rect2:
	return Rect2(Vector2(DesktopScreen.SIZE.x - NOTICE.x - 6.0, _bar().position.y - NOTICE.y - 6.0), NOTICE)


func _bar_buttons() -> Dictionary:
	var all := {"start": Rect2(0, _bar().position.y, 24, BAR)}
	var wide := minf(66.0, (DesktopScreen.SIZE.x - 120.0) / maxf(1.0, open.size()))
	var row := apps.filter(func(app: DeskApp) -> bool: return app in open) # always in the same order
	for i in row.size():
		all["bar:" + row[i].title] = Rect2(28 + i * wide, _bar().position.y + 1.0, wide - 2.0, BAR - 2.0)
	return all


func _menu_buttons() -> Dictionary:
	var all := {}
	var y := _menu_box().position.y + 18.0
	for app in apps:
		all["menu:" + app.title] = Rect2(3, y, MENU - 6.0, _menu_row() - 1.0)
		y += _menu_row()
	y += 3.0
	for id: String in screen.ways_out():
		all[id] = Rect2(3, y, MENU - 6.0, 15)
		y += 16.0
	return all


func _icon_buttons() -> Dictionary:
	var all := {}
	for i in apps.size():
		all[apps[i].title] = Rect2(Vector2(6, 5) + Vector2(ICON.x * (i / 6), ICON.y * (i % 6)), ICON - Vector2(2, 2))
	return all


func _window_buttons(app: DeskApp) -> Dictionary:
	var right := app.window().end.x
	return {"close:" + app.title: Rect2(right - 14.0, app.at.y + 2.0, 12, 11), "small:" + app.title: Rect2(right - 27.0, app.at.y + 2.0, 12, 11)}


## Everything that can be clicked right now, and where. For whatever has the same name, the one in front counts.
func buttons() -> Dictionary:
	var all := _icon_buttons()
	for app in open:
		if not app.is_small:
			all.merge(_window_buttons(app), true)
	all.merge(_bar_buttons(), true)
	if is_menu_open:
		all.merge(_menu_buttons(), true)
	if top():
		all.merge(top().buttons(), true)
	return all


func _under(all: Dictionary) -> Variant:
	for id: Variant in all:
		if (all[id] as Rect2).has_point(screen.pointer):
			return id
	return null


## Whether the mouse is on this spot of a window, with no other window over it.
func is_over(app: DeskApp, box: Rect2) -> bool:
	return box.has_point(screen.pointer) and window_at(screen.pointer) == app


func window_at(where: Vector2) -> DeskApp:
	if is_menu_open and _menu_box().has_point(where) or _bar().has_point(where) or notice and _notice_box().has_point(where):
		return null
	for i in range(open.size() - 1, -1, -1):
		if not open[i].is_small and open[i].window().has_point(where):
			return open[i]
	return null


func click() -> void:
	var where := screen.pointer
	if is_menu_open:
		var chosen: Variant = _under(_menu_buttons())
		if not _menu_box().has_point(where) or chosen != null:
			is_menu_open = false
		if chosen is String and (chosen as String).begins_with("menu:"):
			start(called((chosen as String).trim_prefix("menu:")))
		elif chosen != null:
			screen.leave(chosen)
		if chosen != null or _menu_box().has_point(where) or _bar_buttons().start.has_point(where):
			return
	if _bar().has_point(where):
		var on: Variant = _under(_bar_buttons())
		if on == "start":
			is_menu_open = true
		elif on != null:
			var app := called((on as String).trim_prefix("bar:"))
			if app == top():
				app.is_small = true
			else:
				start(app)
		return
	if notice and _notice_box().has_point(where):
		notice.clear()
		return
	var over := window_at(where)
	if over:
		start(over)
		var control: Variant = _under(_window_buttons(over))
		if control == "close:" + over.title:
			close(over)
		elif control != null:
			over.is_small = true
		elif where.y < over.at.y + DeskApp.TITLE:
			_dragged = over
			_held_at = where - over.at
		else:
			var id: Variant = _under(over.buttons())
			if id != null:
				over.press(id)
		return
	var icon: Variant = _under(_icon_buttons())
	if icon != null:
		start(called(icon))


func release() -> void:
	_dragged = null


func wheel(step: int) -> void:
	var over := window_at(screen.pointer)
	if over:
		over.wheel(step)


func key(event: InputEventKey) -> void:
	if top():
		top().key(event)


# --- the picture --------------------------------------------------------------------------------------------------

func draw_paper(box: Rect2, which := paper) -> void:
	if which == PAPERS.size() - 1:
		screen.draw_rect(box, PAPERS[which])
	else:
		screen.draw_texture_rect(WIDE_PAPER, box, false, PAPERS[which])


func draw_icon(which: int, at: Vector2) -> void:
	screen.draw_texture_rect_region(ICONS, Rect2(at, Vector2(20, 20)), Rect2(which * 20, 0, 20, 20))


func draw() -> void:
	var icons := _icon_buttons()
	for app in apps:
		var box: Rect2 = icons[app.title]
		if box.has_point(screen.pointer) and window_at(screen.pointer) == null and not is_menu_open:
			screen.draw_rect(box, Color(1, 1, 1, 0.1))
		draw_icon(app.icon, box.position + Vector2(17, 4))
		if app.badge() > 0:
			var count := str(mini(app.badge(), 99))
			var wide := Words.width(count) + 5.0
			screen.draw_rect(Rect2(box.position + Vector2(33, 1), Vector2(wide, 11)), DesktopScreen.RED)
			screen._text(count, box.position + Vector2(36, 2), DesktopScreen.PALE)
		screen._middle(app.title, box.get_center().x + 1.0, box.position.y + 27.0, Color(DesktopScreen.INK, 0.8))
		screen._middle(app.title, box.get_center().x, box.position.y + 26.0, DesktopScreen.PALE)
	for app in open:
		if not app.is_small:
			_draw_window(app)
	if notice:
		_draw_notice()
	_draw_bar()
	if is_menu_open:
		_draw_menu()


func _draw_window(app: DeskApp) -> void:
	var box := app.window()
	var in_front := app == top()
	screen.draw_rect(Rect2(box.position + Vector2(3, 3), box.size), Color(DesktopScreen.INK, 0.45))
	screen.draw_rect(box, DesktopScreen.PANEL)
	screen.draw_rect(Rect2(box.position, Vector2(box.size.x, DeskApp.TITLE)), DesktopScreen.LINE if in_front else DesktopScreen.SHEET)
	screen._text(app.title, box.position + Vector2(6, 4), DesktopScreen.PALE if in_front else DesktopScreen.DIM)
	var controls := _window_buttons(app)
	for id: String in controls:
		var spot: Rect2 = controls[id]
		var is_close := id.begins_with("close")
		if is_over(app, spot):
			screen.draw_rect(spot, DesktopScreen.RED if is_close else DesktopScreen.TEAL)
		var middle := spot.get_center().floor()
		if is_close:
			for i in range(-2, 3):
				screen.draw_rect(Rect2(middle + Vector2(i, i), Vector2.ONE), DesktopScreen.PALE)
				screen.draw_rect(Rect2(middle + Vector2(i, -i), Vector2.ONE), DesktopScreen.PALE)
		else:
			screen.draw_rect(Rect2(middle + Vector2(-2, 2), Vector2(5, 1)), DesktopScreen.PALE)
	app.draw()


func _draw_bar() -> void:
	var bar := _bar()
	screen.draw_rect(bar, DesktopScreen.INK)
	var all := _bar_buttons()
	var on: Rect2 = all.start
	screen.draw_rect(on, DesktopScreen.TEAL if is_menu_open or on.has_point(screen.pointer) else DesktopScreen.LINE)
	for i in 4:
		screen.draw_rect(Rect2(on.position + Vector2(8 + (i % 2) * 5, 4 + (i / 2) * 5), Vector2(4, 4)), DesktopScreen.PALE)
	for id: String in all:
		if id == "start":
			continue
		var box: Rect2 = all[id]
		var app := called(id.trim_prefix("bar:"))
		screen.draw_rect(box, DesktopScreen.LINE if app == top() or box.has_point(screen.pointer) else DesktopScreen.PANEL)
		if app == top():
			screen.draw_rect(Rect2(box.position + Vector2(0, box.size.y - 1.0), Vector2(box.size.x, 1)), DesktopScreen.BRIGHT)
		screen._text(PhonePage._cut(app.title, box.size.x - 10.0), box.position + Vector2(5, 3), DesktopScreen.PALE)
	var right := bar.end.x - 5.0
	var time := screen.time_words()
	right -= Words.width(time)
	screen._text(time, Vector2(right, bar.position.y + 4.0), DesktopScreen.PALE)
	right -= 24.0
	for i in 3: # the wifi
		screen.draw_rect(Rect2(right + i * 4, bar.position.y + 10.0 - i * 3, 3, 3 + i * 3), DesktopScreen.BRIGHT if screen.is_online() else DesktopScreen.LINE)
	for i in 0 if screen.is_online() else 5:
		screen.draw_rect(Rect2(right + 9 + i, bar.position.y + 3.0 + i, 1, 1), DesktopScreen.RED)
		screen.draw_rect(Rect2(right + 13 - i, bar.position.y + 3.0 + i, 1, 1), DesktopScreen.RED)
	var battery := screen.battery()
	if battery >= 0.0:
		right -= 27.0
		screen.draw_rect(Rect2(right, bar.position.y + 5.0, 18, 7), DesktopScreen.LINE)
		screen.draw_rect(Rect2(right + 18.0, bar.position.y + 7.0, 2, 3), DesktopScreen.LINE)
		screen.draw_rect(Rect2(right + 1.0, bar.position.y + 6.0, ceilf(16.0 * battery), 5), DesktopScreen.RED if battery < 0.2 else DesktopScreen.TEAL)


func _draw_menu() -> void:
	var box := _menu_box()
	screen.draw_rect(box, DesktopScreen.PANEL)
	screen.draw_rect(Rect2(box.position, Vector2(box.size.x, 15)), DesktopScreen.TEAL)
	screen._text(PhonePage._cut(screen.owner_words(), box.size.x - 12.0), box.position + Vector2(6, 4), DesktopScreen.PALE)
	var all := _menu_buttons()
	for id: String in all:
		var row: Rect2 = all[id]
		if row.has_point(screen.pointer):
			screen.draw_rect(row, DesktopScreen.LINE)
		var app := called(id.trim_prefix("menu:")) if id.begins_with("menu:") else null
		if app:
			screen.draw_texture_rect_region(ICONS, Rect2(row.position + Vector2(3, floorf((row.size.y - 10.0) / 2.0)), Vector2(10, 10)), Rect2(app.icon * 20, 0, 20, 20))
		screen._text(app.title if app else screen.ways_out()[id], row.position + Vector2(18, floorf((row.size.y - 7.0) / 2.0)), DesktopScreen.PALE)
	screen.draw_rect(Rect2(6, box.position.y + 19.0 + apps.size() * _menu_row(), MENU - 12.0, 1), DesktopScreen.LINE)


func _draw_notice() -> void:
	var box := _notice_box()
	screen.draw_rect(Rect2(box.position + Vector2(3, 3), box.size), Color(DesktopScreen.INK, 0.45))
	screen.draw_rect(box, DesktopScreen.PANEL)
	screen.draw_rect(Rect2(box.position, Vector2(2, box.size.y)), DesktopScreen.ORANGE)
	for i in notice.size():
		screen._text(notice[i], box.position + Vector2(9, 6 + i * 11), DesktopScreen.PALE if i == 0 else DesktopScreen.DIM)


# --- saved games --------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	var kept := {}
	for app in apps:
		var one: Variant = app.to_save()
		if one != null:
			kept[app.program if app.program else app.title] = one
	return {paper = paper, is_dark = is_dark, apps = kept}


func from_save(kept: Dictionary) -> void:
	paper = clampi(kept.get("paper", paper), 0, PAPERS.size() - 1)
	is_dark = kept.get("is_dark", false)
	for app in apps:
		var key := app.program if app.program else app.title
		if kept.get("apps", {}).has(key):
			app.from_save(kept.apps[key])
