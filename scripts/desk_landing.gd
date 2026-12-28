class_name DeskLanding
extends DeskReader
## Landing, the network of this building, as this computer last had it: the newest posts, and a page for everybody.
## Some posts have come in since, which cannot be.

const MAST := 22.0
const NEWEST := 14
const COLOURS := ["5f8f92", "9a6a4f", "6d7f5a", "7a6a92", "a08048", "5c7396", "96606a"]


func _init() -> void:
	super("Landing", 9, _people)
	extent = Vector2(330, 206)


func _today() -> int:
	return screen.clock.day


func _people() -> Array:
	var all := [{title = "Newest", by = "", text = _newest(), room = "", last = ""}]
	for one: Dictionary in Residents.all():
		var seen := Residents.posts(one, _today())
		if seen:
			all.append({title = one.name, by = "", room = one.room, last = Residents.ago(seen[0], _today()),
				text = "%s%s\n\n%s" % [one.work, "" if one.room == Residents.GONE else ", " + one.room, "\n\n".join(seen.map(_words))]})
	return all


func _words(post: Dictionary) -> String:
	var when := Residents.ago(post, _today())
	return "%s\n%s" % [when.left(1).to_upper() + when.substr(1), post.text]


func _newest() -> String:
	var all := []
	for one: Dictionary in Residents.all():
		for post: Dictionary in Residents.posts(one, _today()):
			all.append([post.day, one.name, post])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return "\n\n".join(all.slice(0, NEWEST).map(func(one: Array) -> String: return "%s, %s\n%s" % [one[1], Residents.ago(one[2], _today()), one[2].text]))


func page() -> Rect2:
	var top := MAST + (30.0 if item >= 0 else 3.0)
	return Rect2(area().position + Vector2(EDGE, top), extent - Vector2(EDGE * 2.0 + 14.0, top + 5.0))


func buttons() -> Dictionary:
	var all := super()
	if all.has("back"):
		all.back.position.y = area().position.y + 5.0
	return all


func press(id: Variant) -> void:
	super(id)
	if id is int:
		desktop.read.erase(kind + str(id))
		desktop.read["Landing:" + entries()[id].title] = entries()[id].last


func draw() -> void:
	screen.draw_rect(Rect2(area().position, Vector2(extent.x, MAST - 2.0)), DesktopScreen.TEAL)
	screen._text("Landing", area().position + Vector2(EDGE, 4), DesktopScreen.PALE, 1)
	if item < 0:
		screen._text("Neighbours of one building", area().position + Vector2(66, 4), Color(DesktopScreen.PALE, 0.6))
	super()


func _draw_face(called: String, at: Vector2, wide: float) -> void:
	screen.draw_rect(Rect2(at, Vector2(wide, wide)), Color(COLOURS[absi(called.hash()) % COLOURS.size()]))
	screen._middle(called.left(1).to_upper(), at.x + wide / 2.0, at.y + wide / 2.0 - 4.0, DesktopScreen.PALE)


func _draw_row(i: int, row: Rect2) -> void:
	var one: Dictionary = entries()[i]
	screen.draw_rect(row, DesktopScreen.SHEET.lightened(0.08) if desktop.is_over(self, row) else DesktopScreen.SHEET)
	if i == 0:
		screen._text(one.title, row.position + Vector2(24, 5), DesktopScreen.BRIGHT)
		return
	_draw_face(one.title, row.position + Vector2(4, 2), 14.0)
	var is_new: bool = desktop.read.get("Landing:" + one.title, "") != one.last
	screen._text(one.title, row.position + Vector2(24, 5), DesktopScreen.PALE if is_new else DesktopScreen.DIM)
	screen._text(one.room, row.position + Vector2(158, 5), DesktopScreen.DIM)
	screen._text(one.last, row.position + Vector2(row.size.x - Words.width(one.last) - 5.0, 5), DesktopScreen.ORANGE if one.last in ["today", "yesterday"] else DesktopScreen.DIM)


func _draw_item() -> void:
	var one: Dictionary = entries()[item]
	var corner := area().position + Vector2(EDGE, MAST + 3.0)
	if item > 0:
		_draw_face(one.title, corner, 20.0)
	screen._text(one.title, corner + Vector2(28.0 if item > 0 else 0.0, 6), DesktopScreen.PALE)
	_draw_body()
