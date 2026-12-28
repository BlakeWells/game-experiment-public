class_name DeskSettings
extends DeskApp
## The picture behind the windows, how bright the screen is, and what this computer knows about itself. A dark screen
## also lights up less of the room.


func _init() -> void:
	title = "Settings"
	icon = 6
	extent = Vector2(236, 138)


func buttons() -> Dictionary:
	var all := {}
	var corner := area().position
	for i in Desktop.PAPERS.size():
		all["paper%d" % i] = Rect2(corner + Vector2(84 + i * 48, 8), Vector2(42, 24))
	all["dark"] = Rect2(corner + Vector2(84, 40), Vector2(66, 14))
	all["bright"] = Rect2(corner + Vector2(156, 40), Vector2(66, 14))
	return all


func press(id: Variant) -> void:
	if (id as String).begins_with("paper"):
		desktop.paper = int((id as String).trim_prefix("paper"))
	else:
		desktop.is_dark = id == "dark"
		screen.brightness_changed.emit()


func draw() -> void:
	var all := buttons()
	var corner := area().position
	screen._text("Background", corner + Vector2(8, 15), DesktopScreen.DIM)
	for i in Desktop.PAPERS.size():
		var box: Rect2 = all["paper%d" % i]
		if i == desktop.paper:
			screen.draw_rect(box.grow(2.0), DesktopScreen.BRIGHT)
		desktop.draw_paper(box, i)
	screen._text("Screen", corner + Vector2(8, 43), DesktopScreen.DIM)
	screen._button(all["dark"], "Dark", DesktopScreen.TEAL if desktop.is_dark else DesktopScreen.LINE)
	screen._button(all["bright"], "Normal", DesktopScreen.LINE if desktop.is_dark else DesktopScreen.TEAL)
	var y := 66.0
	for line: Array in screen.about():
		screen._text(line[0], corner + Vector2(8, y), DesktopScreen.DIM)
		screen._text(line[1], corner + Vector2(84, y), DesktopScreen.PALE)
		y += 13.0
