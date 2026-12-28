class_name DeskCalendar
extends DeskApp
## The days since it began, a week in each row. A click marks one.

const BOX := Vector2(26, 22)
const DAYS := 28

var marks := {}


func _init() -> void:
	title = "Calendar"
	icon = 5
	extent = Vector2(BOX.x * 7.0 + 14.0, BOX.y * 4.0 + 30.0)


func buttons() -> Dictionary:
	var all := {}
	for i in DAYS:
		all[i + 1] = Rect2(area().position + Vector2(7 + (i % 7) * BOX.x, 24 + (i / 7) * BOX.y), BOX - Vector2.ONE)
	return all


func press(id: Variant) -> void:
	if marks.has(id):
		marks.erase(id)
	else:
		marks[id] = true


func draw() -> void:
	var today := screen.clock.day
	screen._text("Day %d since it began" % today, area().position + Vector2(8, 7), DesktopScreen.PALE)
	var all := buttons()
	for day: int in all:
		var box: Rect2 = all[day]
		var back := DesktopScreen.TEAL if day == today else DesktopScreen.SHEET
		screen.draw_rect(box, back.lightened(0.1) if desktop.is_over(self, box) else back)
		screen._text(str(day), box.position + Vector2(3, 3), DesktopScreen.PALE if day >= today else DesktopScreen.LINE.lightened(0.15))
		if marks.has(day):
			screen.draw_rect(Rect2(box.end - Vector2(9, 9), Vector2(5, 5)), DesktopScreen.ORANGE)


func to_save() -> Variant:
	return marks.keys()


func from_save(kept: Variant) -> void:
	marks.clear()
	for day: Variant in kept:
		marks[int(day)] = true
