class_name PhonePage
extends RefCounted
## The survivor's phone, held beside them while the game goes on. There is no network any more, but it still
## measures, tells the time and keeps the last messages.
## Add an app by giving it a line in APPS and a function that draws its page.

const SIZE := Vector2(154, 262)
const GLASS := Rect2(6, 10, 142, 240)
## The floors on the map.
## The highest first.
static var FLOORS: Array:
	get:
		var all := Building.HALLS.keys()
		all.sort()
		all.reverse()
		return all
const CASE := Color("17191e")
const RIM := Color("3a4049")
const BACK := Color("10151b")
const CARD := Color("1b232c")
const INK := Color("d5dde0")
const FAINT := Color("7f8d95")
const BAD := Color("d58a6e")
## Each is a name and the colour of its tile.
const APPS := {"Health": Color("a3564f"), "Clock": Color("4f6d8c"), "Messages": Color("557f63"), "Notes": Color("a08646"), "Map": Color("6a5f8e"), "Guide": Color("4b7f86"), "Heard": Color("8a5f7d"), "Info": Color("8f6a4a")}
## What only some have on it.
const OWN := {"hacker": {"NETSCAN": Color("2f4a3c")}}
## The tabs of the app Info. One more is a name here and what it lists in `_texts`.
const TABS := ["Contacts", "Factions", "Facts"]
## From before. Who, when and what.
const NOTES_ON_PAGE := 5
const LINES_ON_PAGE := 16
const MESSAGES := [
	["Mum", "Tue", "Call me when you see this. We are all right here."],
	["Front desk", "Tue", "Please take the stairs today. Both lifts are being looked at."],
	["Work", "Mon", "The office stays closed until further notice. Take your laptop home."],
]

var frame := Rect2(Vector2.ZERO, SIZE)
var phone: Item
## The app that is open, or "" for the home screen.
var app := ""
## Which of TABS is open in the app Info.
var tab: String = TABS[0]
## The message that is open, or -1 for the list.
var message := -1
## The part of the notes, or of one note, that shows.
var part := 0
## The floor that the map shows.
var map_floor := 25


var scan := NetScan.new()
var heard := HeardPage.new()
var _game: Game


func _init(item: Item) -> void:
	phone = item
	if Careers.chosen == "hacker" and phone.charge < 0.0:
		phone.charge = 1.0


static func apps() -> Dictionary:
	var all := APPS.duplicate()
	all.merge(OWN.get(Careers.chosen, {}))
	return all


## Everything that can be touched right now, and where.
func buttons() -> Dictionary:
	var glass := _glass()
	var all := {"home": Rect2(glass.position + Vector2(41, 226), Vector2(60, 13))}
	if app == "":
		var x := 0.0
		var many := apps().size() > 6
		for id: String in apps():
			all[id] = Rect2(glass.position + Vector2(10.0 + fmod(x, 132.0), (78.0 if many else 104.0) + (48.0 if many else 56.0) * floorf(x / 132.0)), Vector2(34, 34))
			x += 44.0
	elif app == "Messages" and message < 0:
		for i in MESSAGES.size():
			all[i] = Rect2(glass.position + Vector2(4, 32 + i * 34), Vector2(GLASS.size.x - 8.0, 31))
	elif app == "Map":
		for i in FLOORS.size():
			all["floor %d" % FLOORS[i]] = Rect2(glass.position + Vector2(13 + i * floorf(120.0 / maxi(FLOORS.size(), 4)), 28), Vector2(floorf(120.0 / maxi(FLOORS.size(), 4)) - 4.0, 14))
	elif app == "Heard":
		for id: String in heard.buttons():
			all[id] = Rect2(glass.position + heard.buttons()[id].position, heard.buttons()[id].size)
	elif app == "NETSCAN":
		all["scan"] = Rect2(glass.position + NetScan.BUTTON.position, NetScan.BUTTON.size)
	elif app in ["Notes", "Guide", "Info"]:
		if message < 0:
			if app == "Info":
				var words: float = TABS.reduce(func(sum: float, id: String) -> float: return sum + _wide(id), 0.0)
				var more := floorf((GLASS.size.x - 6.0 - words) / TABS.size()) # each as wide as its word, and the rest shared
				var left := 3.0
				for id: String in TABS:
					all["tab " + id] = Rect2(glass.position + Vector2(left, 15), Vector2(_wide(id) + more - 1.0, 14))
					left += _wide(id) + more
			for i in mini(NOTES_ON_PAGE, _texts().size() - part * NOTES_ON_PAGE):
				all[part * NOTES_ON_PAGE + i] = Rect2(glass.position + Vector2(4, 32 + i * 34), Vector2(GLASS.size.x - 8.0, 31))
		if _parts() > 1:
			all["more"] = Rect2(glass.position + Vector2(41, 206), Vector2(60, 14))
	return all


## What the open app lists: a title and words first, whatever else after that.
func _texts() -> Array:
	if app == "Info":
		if _game == null:
			return []
		match tab:
			"Contacts": return ContactsPage.people_met(_game)
			"Factions": return ContactsPage.groups(_game)
			"Facts": return FindingsPage.all(_game)
	return Guide.TOPICS if app == "Guide" else phone.notes


## How many screens the notes, or the open one, take.
func _parts() -> int:
	if message < 0:
		return ceili(float(_texts().size()) / NOTES_ON_PAGE)
	return ceili(float(Words.wrap(_texts()[message][1], GLASS.size.x - 24.0).size()) / LINES_ON_PAGE)


## True when it is put away.
func click(at: Vector2) -> bool:
	for id: Variant in buttons():
		if not buttons()[id].has_point(at):
			continue
		if id is int:
			message = id
			part = 0
			if app == "Messages" and not id in phone.opened:
				phone.opened.append(id)
		elif id is String and id == "more":
			part = (part + 1) % _parts()
		elif id is String and id in ["newer", "older"]:
			heard.turn(id)
		elif id is String and id.begins_with("tab "):
			tab = id.trim_prefix("tab ")
			part = 0
		elif id is String and id == "scan":
			scan.start(phone, _game)
		elif id is String and id.begins_with("floor "):
			map_floor = id.to_int()
		elif id != "home":
			app = id
			heard.start_over()
		elif message >= 0:
			message = -1
			part = 0
		elif app != "":
			app = ""
			part = 0
		else:
			return true
		return false
	return false


func unread() -> int:
	return MESSAGES.size() - phone.opened.size()


func _glass() -> Rect2:
	return Rect2(frame.position + GLASS.position, GLASS.size)


func draw(on: BagScreen, game: Game) -> void:
	on.draw_rect(Rect2(frame.position + Vector2(2, 0), SIZE - Vector2(4, 0)), RIM)
	on.draw_rect(Rect2(frame.position + Vector2(0, 2), SIZE - Vector2(0, 4)), RIM)
	on.draw_rect(frame.grow(-1), CASE)
	on.draw_rect(Rect2(frame.position + Vector2(66, 4), Vector2(22, 2)), RIM)
	_game = game
	var glass := _glass()
	on.draw_rect(glass, BACK)
	# The bar at the top.
	on._write(glass.position + Vector2(4, 10), WatchPage.clock_words(game.clock.hour), FAINT)
	_right(on, 10.0, "No signal", FAINT)
	match app:
		"": _draw_home(on, game)
		"Health": _draw_health(on, game)
		"Clock": _draw_clock(on, game)
		"Messages": _draw_messages(on)
		"Notes", "Guide", "Info": _draw_notes(on)
		"NETSCAN": scan.draw(self, on, game)
		"Heard": heard.draw(self, on, game)
		"Map":
			_title(on, "Map")
			for number: int in FLOORS: # one tab for each floor
				var tab: Rect2 = buttons()["floor %d" % number]
				var shown := number == map_floor
				on.draw_rect(tab, CARD.lightened(0.3 if shown else (0.12 if tab.has_point(on.pointer) else 0.0)))
				on._write(tab.position + Vector2(ceilf((tab.size.x - _wide(str(number))) / 2.0), 10), str(number), INK if shown else FAINT)
			MapPage.draw(self, on, game)
	var home: Rect2 = buttons()["home"]
	on.draw_rect(Rect2(home.position + Vector2(10, 6), Vector2(40, 2)), INK if home.has_point(on.pointer) else FAINT)


func _draw_home(on: BagScreen, game: Game) -> void:
	_large(on, 46.0, WatchPage.clock_words(game.clock.hour), 3.0)
	_middle(on, 62.0, "Day %d" % game.clock.day, FAINT)
	_middle(on, 74.0, PhoneAlert.test_words(game), BAD)
	var all := apps()
	for id: String in all:
		var tile: Rect2 = buttons()[id]
		on.draw_rect(tile, all[id].lightened(0.15) if tile.has_point(on.pointer) else all[id])
		_draw_sign(on, id, tile.get_center())
		var wide := _wide(id)
		on._write(Vector2(tile.get_center().x - floorf(wide / 2.0), tile.end.y + 12.0), id, INK)
		if id == "Messages" and unread() > 0:
			var badge := Rect2(tile.end.x - 8.0, tile.position.y - 4.0, 12, 12)
			on.draw_rect(badge, BAD)
			on._write(badge.position + Vector2(4, 10), str(unread()), BACK)


## A few plain shapes for each app, around the middle of its tile.
func _draw_sign(on: BagScreen, id: String, at: Vector2) -> void:
	match id:
		"Health":
			on.draw_rect(Rect2(at - Vector2(3, 9), Vector2(6, 18)), INK)
			on.draw_rect(Rect2(at - Vector2(9, 3), Vector2(18, 6)), INK)
		"Clock":
			on.draw_rect(Rect2(at - Vector2(9, 7), Vector2(18, 14)), INK)
			on.draw_rect(Rect2(at - Vector2(7, 9), Vector2(14, 18)), INK)
			on.draw_rect(Rect2(at - Vector2(1, 6), Vector2(2, 7)), APPS[id])
			on.draw_rect(Rect2(at - Vector2(1, 1), Vector2(6, 2)), APPS[id])
		"Messages":
			on.draw_rect(Rect2(at - Vector2(10, 8), Vector2(20, 13)), INK)
			on.draw_rect(Rect2(at + Vector2(-6, 5), Vector2(4, 4)), INK)
			for i in 3:
				on.draw_rect(Rect2(at + Vector2(-6 + i * 5, -3), Vector2(3, 3)), APPS[id])
		"Heard": # somebody, and what comes out
			on.draw_rect(Rect2(at - Vector2(9, 7), Vector2(6, 6)), INK)
			on.draw_rect(Rect2(at - Vector2(11, -1), Vector2(10, 7)), INK)
			for i in 3:
				on.draw_rect(Rect2(at + Vector2(2 + i * 4, -2 - i * 2), Vector2(2, 5 + i * 4)), INK)
		"Map":
			for i in 3:
				on.draw_rect(Rect2(at + Vector2(-10 + i * 7, -8 + (i % 2) * 2), Vector2(6, 15)), INK)
			on.draw_rect(Rect2(at + Vector2(5, -4), Vector2(3, 3)), BAD)
		"Info": # two, and what is between them
			for i in 2:
				on.draw_rect(Rect2(at + Vector2(-10 + i * 14, -6), Vector2(6, 6)), INK)
				on.draw_rect(Rect2(at + Vector2(-11 + i * 14, 1), Vector2(8, 6)), INK)
			on.draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 2)), INK)
		"NETSCAN":
			for i in 3: # rings from a corner
				on.draw_rect(Rect2(at + Vector2(-9, 7 - i * 7), Vector2(2 + i * 7, 2)), NetScan.GREEN)
				on.draw_rect(Rect2(at + Vector2(-9 + i * 7, 7 - i * 7), Vector2(2, 2 + i * 7)), NetScan.GREEN)
		"Guide":
			on._write(at + Vector2(-2, 4), "?", INK)
			on.draw_rect(Rect2(at - Vector2(9, 9), Vector2(18, 18)), INK, false, 1.0)
		"Notes":
			on.draw_rect(Rect2(at - Vector2(7, 9), Vector2(14, 18)), INK)
			for i in 4:
				on.draw_rect(Rect2(at + Vector2(-5, -6 + i * 4), Vector2(10 if i < 3 else 6, 1)), APPS[id])


func _draw_health(on: BagScreen, game: Game) -> void:
	var needs := game.needs
	var glass := _glass()
	var y := 26.0
	_title(on, "Health")
	for id: String in Needs.ALL:
		_card(on, y, 23.0)
		StatusIcons.draw_tinted(on, id, glass.position + Vector2(7, y + 5.0), StatusIcons.COLORS[id])
		on._write(glass.position + Vector2(23, y + 10.0), Needs.ALL[id].name, INK)
		_right(on, y + 10.0, "%d%%" % roundi(needs.levels[id] * 100.0), BAD if needs.stage(id) > 1 else INK, 8.0)
		var change := needs.rate(id) * 100.0
		if absf(change) >= 0.05:
			_right(on, y + 10.0, "%+.1f/h" % change, FAINT, 36.0)
		on._write(glass.position + Vector2(23, y + 20.0), needs.reason(id), FAINT)
		y += 25.0
	var eaten := needs.vitals.eaten
	_card(on, y, 13.0)
	on._write(glass.position + Vector2(8, y + 10.0), "Eaten", INK)
	_right(on, y + 10.0, "%d/%d kcal" % [roundi(eaten), int(needs.vitals.goal())], INK if eaten >= needs.vitals.goal() else BAD, 8.0)
	y += 24.0
	for line in needs.effects():
		var tall := BagScreen.FONT.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, GLASS.size.x - 14.0, 10).y
		if y + tall > 236.0: # the rest does not fit; the worst comes first
			break
		on.draw_multiline_string(BagScreen.FONT, glass.position + Vector2(7, y), line, HORIZONTAL_ALIGNMENT_LEFT, GLASS.size.x - 14.0, 10, -1, FAINT)
		y += tall


func _draw_clock(on: BagScreen, game: Game) -> void:
	_title(on, "Clock")
	_large(on, 100.0, WatchPage.clock_words(game.clock.hour), 4.0)
	_middle(on, 122.0, "Day %d" % game.clock.day, INK)
	_middle(on, 140.0, "Not synchronised", FAINT)
	_middle(on, 164.0, PhoneAlert.test_words(game), BAD)


func _draw_messages(on: BagScreen) -> void:
	var glass := _glass()
	if message < 0:
		_title(on, "Messages")
		for i in MESSAGES.size():
			var row: Rect2 = buttons()[i]
			on.draw_rect(row, CARD.lightened(0.08) if row.has_point(on.pointer) else CARD)
			var is_new := not i in phone.opened
			if is_new:
				on.draw_rect(Rect2(row.position + Vector2(5, 7), Vector2(4, 4)), BAD)
			on._write(row.position + Vector2(13, 12), MESSAGES[i][0], INK if is_new else FAINT)
			_right(on, row.position.y - glass.position.y + 12.0, MESSAGES[i][1], FAINT, 8.0)
			on._write(row.position + Vector2(13, 25), _cut(MESSAGES[i][2], row.size.x - 20.0), FAINT)
		return
	var one: Array = MESSAGES[message]
	_title(on, one[0])
	var wide := GLASS.size.x - 24.0
	var tall := BagScreen.FONT.get_multiline_string_size(one[2], HORIZONTAL_ALIGNMENT_LEFT, wide, 10).y
	on.draw_rect(Rect2(glass.position + Vector2(4, 32), Vector2(wide + 12.0, tall + 12.0)), CARD)
	on.draw_multiline_string(BagScreen.FONT, glass.position + Vector2(10, 46), one[2], HORIZONTAL_ALIGNMENT_LEFT, wide, 10, -1, INK)
	on._write(glass.position + Vector2(6, 32.0 + tall + 24.0), one[1], FAINT)


## Photos of what was read.
func _draw_notes(on: BagScreen) -> void:
	var glass := _glass()
	var all := buttons()
	if message < 0:
		if app == "Info":
			_draw_tabs(on)
		else:
			_title(on, app)
		if _texts().is_empty():
			_middle(on, 100.0, "Nothing yet", FAINT)
		for i: Variant in all:
			if i is int:
				var row: Rect2 = all[i]
				var note: Array = _texts()[i]
				on.draw_rect(row, CARD.lightened(0.08) if row.has_point(on.pointer) else CARD)
				on._write(row.position + Vector2(8, 12), _cut(note[0], row.size.x - (58.0 if note.size() > 3 and app != "Info" else 16.0)), INK)
				if app == "Info" and tab == "Facts":
					FindingsPage.draw_scale(on, row.position, note[3])
				elif app == "Info":
					ContactsPage.draw_scale(on, row.position, note[3])
				elif note.size() > 3:
					_right(on, row.position.y - glass.position.y + 12.0, "Day %d" % note[3], FAINT, 8.0)
				on._write(row.position + Vector2(8, 25), _cut(note[2] if note.size() > 2 else note[1].get_slice("\n", 0), row.size.x - 16.0), FAINT)
	else:
		var one: Array = _texts()[message]
		_title(on, _cut(one[0], GLASS.size.x - 12.0))
		var lines := Words.wrap(one[1], GLASS.size.x - 24.0).slice(part * LINES_ON_PAGE, (part + 1) * LINES_ON_PAGE)
		on.draw_rect(Rect2(glass.position + Vector2(4, 32), Vector2(GLASS.size.x - 8.0, lines.size() * 10.0 + 8.0)), CARD)
		for i in lines.size():
			on._write(glass.position + Vector2(10, 44 + i * 10), lines[i], INK)
	if all.has("more"):
		on.draw_rect(all["more"], CARD.lightened(0.12) if all["more"].has_point(on.pointer) else CARD)
		_middle(on, 216.0, "More %d/%d" % [part + 1, _parts()], INK)


func _draw_tabs(on: BagScreen) -> void:
	for id: String in TABS:
		var box: Rect2 = buttons()["tab " + id]
		on.draw_rect(box, CARD.lightened(0.12) if id == tab or box.has_point(on.pointer) else CARD)
		if id == tab:
			on.draw_rect(Rect2(box.position + Vector2(0, box.size.y - 1.0), Vector2(box.size.x, 1)), INK)
		on._write(Vector2(box.get_center().x - floorf(_wide(id) / 2.0), box.position.y + 10.0), id, INK if id == tab else FAINT)


func _title(on: BagScreen, words: String) -> void:
	_middle(on, 22.0, words, INK)


func _card(on: BagScreen, y: float, tall: float) -> void:
	on.draw_rect(Rect2(_glass().position + Vector2(4, y), Vector2(GLASS.size.x - 8.0, tall)), CARD)


func _middle(on: BagScreen, y: float, words: String, color: Color) -> void:
	on._write(_glass().position + Vector2(floorf((GLASS.size.x - _wide(words)) / 2.0), y), words, color)


func _right(on: BagScreen, y: float, words: String, color: Color, from_edge := 4.0) -> void:
	on._write(_glass().position + Vector2(GLASS.size.x - from_edge - _wide(words), y), words, color)


## The same letters, but in larger pixels.
func _large(on: BagScreen, y: float, words: String, times: float) -> void:
	var at := _glass().position + Vector2(floorf((GLASS.size.x - _wide(words) * times) / 2.0), y)
	on.draw_set_transform(on.on_screen(at), 0.0, Vector2.ONE * on._scale * times)
	on._write(Vector2.ZERO, words, INK)
	on.draw_set_transform(on._origin, 0.0, Vector2.ONE * on._scale)


static func _wide(words: String) -> float:
	return ceilf(BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)


## As much of it as fits. Nothing at all where not even the dots do.
static func _cut(words: String, wide: float) -> String:
	if _wide(words) <= wide:
		return words
	while words and _wide(words + "...") > wide:
		words = words.left(-1)
	return words.strip_edges() + "..." if words else ""
