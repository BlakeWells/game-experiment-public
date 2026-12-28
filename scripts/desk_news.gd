class_name DeskNews
extends DeskReader
## The news, as far as they came through. All articles are written in texts/news.txt, which also says how.

const FILE := "res://texts/news.txt"
const MAST := 27.0

static var _articles := []
static var _is_loaded := false


func _init() -> void:
	super("News", 3, func() -> Array: return articles().filter(func(one: Dictionary) -> bool: return one.day <= screen.clock.day))
	extent = Vector2(330, 206)
	nothing = "No articles"


## All of them, in the order of the file.
static func articles() -> Array:
	if not _is_loaded:
		_is_loaded = true
		_articles = parse(FileAccess.get_file_as_string(FILE))
	return _articles


static func parse(words: String) -> Array:
	var all := []
	for raw in words.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("//"):
			continue
		if line.begins_with("#"):
			all.append({title = line.trim_prefix("#").strip_edges(), by = "", date = "", day = 0, text = ""})
		elif all:
			var one: Dictionary = all[-1]
			var name_of := line.get_slice(":", 0).to_lower()
			if one.text == "" and ":" in line and name_of in ["by", "date", "day"]:
				var value := line.substr(name_of.length() + 1).strip_edges()
				one[name_of] = int(value) if name_of == "day" else value
			elif line != "" or one.text != "":
				one.text += line + "\n"
	for one: Dictionary in all:
		one.text = (one.text as String).strip_edges()
	return all


func page() -> Rect2:
	var top := MAST + 4.0
	if item >= 0:
		top += 22.0 + Words.wrap(entries()[item].title, _headline_wide()).size() * 20.0
	return Rect2(area().position + Vector2(EDGE, top), extent - Vector2(EDGE * 2.0 + 14.0, top + 5.0))


func _headline_wide() -> float:
	return (extent.x - EDGE * 2.0 - 14.0) / 2.0


func draw() -> void:
	screen.draw_rect(Rect2(area().position, Vector2(extent.x, MAST - 2.0)), DesktopScreen.PALE)
	screen._text("NEWS", area().position + Vector2(EDGE, 5), DesktopScreen.INK, 2)
	super()


## Not the number that is shown is remembered, but the headline: more can appear above it later.
func press(id: Variant) -> void:
	super(id)
	if id is int:
		desktop.read["News:" + entries()[id].title] = true


func _draw_row(i: int, row: Rect2) -> void:
	var one: Dictionary = entries()[i]
	screen.draw_rect(row, DesktopScreen.SHEET.lightened(0.08) if desktop.is_over(self, row) else DesktopScreen.SHEET)
	var is_new := not desktop.read.has("News:" + one.title)
	if is_new:
		screen.draw_rect(Rect2(row.position + Vector2(4, 7), Vector2(3, 3)), DesktopScreen.ORANGE)
	var wide := Words.width(one.date) if one.date else 0.0
	screen._text(one.date, row.position + Vector2(row.size.x - wide - 5.0, 5), DesktopScreen.DIM)
	screen._text(PhonePage._cut(one.title, row.size.x - wide - 26.0), row.position + Vector2(12, 5), DesktopScreen.PALE if is_new else DesktopScreen.DIM)


func _draw_item() -> void:
	var one: Dictionary = entries()[item]
	var from := area().position + Vector2(EDGE, MAST + 4.0)
	for line in Words.wrap(one.title, _headline_wide()):
		screen._text(line, from, DesktopScreen.PALE, 2)
		from.y += 20.0
	screen._text("  ".join([one.by, one.date].filter(func(words: String) -> bool: return words != "")), from + Vector2(0, 3), DesktopScreen.DIM)
	_draw_body()
