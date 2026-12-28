class_name DeskResidents
extends DeskReader
## The building manager's list: room, name and what he last knew. A click opens one.

const COLUMNS := [6.0, 42.0, 172.0]


func _init() -> void:
	super("Residents", 8, func() -> Array: return Residents.all().map(func(one: Dictionary) -> Dictionary: return {title = one.name, by = "", text = _about(one)}))
	extent = Vector2(338, 204)


static func _about(one: Dictionary) -> String:
	return "Room: %s\n%sWork: %s\nStatus: %s%s" % [one.room if one.room != Residents.GONE else "none", "Age: %s\nHere since: %s\n" % [one.age, one.since] if one.age else "", one.work, one.status, "\n\n" + one.about if one.about else ""]


func press(id: Variant) -> void:
	super(id)
	if id is int:
		desktop.read.erase(kind + str(id)) # nothing here is new or old


func _draw_row(i: int, row: Rect2) -> void:
	var one: Dictionary = Residents.all()[i]
	screen.draw_rect(row, DesktopScreen.SHEET.lightened(0.08) if desktop.is_over(self, row) else DesktopScreen.SHEET)
	var mine: bool = one.career == Careers.chosen
	screen._text(one.room, row.position + Vector2(COLUMNS[0], 5), DesktopScreen.BRIGHT)
	screen._text(PhonePage._cut(one.name, COLUMNS[2] - COLUMNS[1] - 6.0), row.position + Vector2(COLUMNS[1], 5), DesktopScreen.ORANGE if mine else DesktopScreen.PALE)
	screen._text(PhonePage._cut(one.status, row.size.x - COLUMNS[2] - 4.0), row.position + Vector2(COLUMNS[2], 5), DesktopScreen.DIM)
