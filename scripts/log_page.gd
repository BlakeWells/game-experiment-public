class_name LogPage
extends RefCounted
## The page Log of the test console: what happened, the newest first, and how many died of what. See EventLog.

const SHOWS := 16
const ROW := 14.0
const LINE := 12.0
const TIME := 72.0
## The count of the dead takes at most so many lines.
const COUNTS := 2
const COLORS := {
	"death": Color("e08a78"), "turned": Color("c79be0"), "mimic": Color("d9925f"), "fight": Color("d9c27a"), "saved": Color("b9d69a"),
	"mad": Color("c79adb"), "robbed": Color("e24d8b"), "soldiers": Color("8fb8d9"), "escape": Color("9fd0c0"), "police": Color("8f9fd9"), "radio": Color("8fb8d9"), "power": Color("d8d4c8"), "water": Color("d8d4c8"), "barricade": Color("d8d4c8"),
}

var only_deaths := false
var scroll := 0
var _game: Game


func _init(game: Game) -> void:
	_game = game


func high() -> float:
	return 18.0 + COUNTS * LINE + SHOWS * ROW + 18.0


## What is shown, the newest first.
func shown() -> Array:
	var all: Array = _game.event_log.entries.filter(func(one: Dictionary) -> bool: return not only_deaths or one.kind == "death")
	all.reverse()
	return all


## "Everything" and "Deaths only".
func button(which: int, at: Vector2) -> Rect2:
	return Rect2(at + Vector2(5.0 + which * 73.0, 0.0), Vector2(70, 13))


func row(i: int, at: Vector2, wide: float) -> Rect2:
	return Rect2(at + Vector2(5.0, 18.0 + COUNTS * LINE + (i - scroll) * ROW), Vector2(wide - 13.0, ROW - 2.0))


func roll(by: int) -> void:
	scroll = clampi(scroll + by, 0, maxi(0, shown().size() - SHOWS))


func press(mouse: Vector2, at: Vector2) -> void:
	for i in 2:
		if button(i, at).has_point(mouse):
			only_deaths = i == 1
			scroll = 0


## "12 dead: 5 Mimic, 3 converts", the most common first.
func counts() -> String:
	var deaths := _game.event_log.deaths
	var causes := deaths.keys()
	causes.sort_custom(func(a: String, b: String) -> bool: return deaths[a] > deaths[b])
	var total := 0
	for cause: String in causes:
		total += deaths[cause]
	return "%d dead" % total + (": " + ", ".join(causes.map(func(cause: String) -> String: return "%s %d" % [EventLog.word_for(cause), deaths[cause]])) if total else ". Nobody has died yet.")


func time_of(entry: Dictionary) -> String:
	var minutes := floori(entry.at * 60.0 + 0.01)
	return "Day %d, %02d:%02d" % [minutes / 1440, minutes / 60 % 24, minutes % 60]


## Floor and room.
func where(entry: Dictionary) -> String:
	if entry.place == "":
		return ""
	var words := Behavior._place(_game, entry.place)
	var number := _game.building.floor_of(entry.place)
	return words if number <= 0 or str(number) in words or words == "Roof" else "floor %d, %s" % [number, words]


func draw(on: TestConsole, at: Vector2, wide: float) -> void:
	on._button(button(0, at), "Everything", not only_deaths)
	on._button(button(1, at), "Deaths only", only_deaths)
	var all := shown()
	scroll = clampi(scroll, 0, maxi(0, all.size() - SHOWS))
	var lines := BehaviorCard.fold(counts(), wide - 14.0)
	for i in mini(lines.size(), COUNTS):
		on._write(at + Vector2(7.0, 25.0 + i * LINE), lines[i], BagScreen.INK)
	var whole := ""
	for i in range(scroll, mini(all.size(), scroll + SHOWS)):
		var box := row(i, at, wide)
		var is_on := box.has_point(on._pointer)
		var place := where(all[i])
		var words := EventLog.words_of(all[i])
		var ends := box.end.x - 4.0 - TestConsole._width(place)
		on.draw_rect(box, Color(BagScreen.LINE, 0.6 if is_on else 0.22))
		on._write(box.position + Vector2(4, 9), time_of(all[i]), BagScreen.DIM)
		on._write(Vector2(ends, box.position.y + 9.0), place, BagScreen.DIM)
		var short := _cut(words, ends - 8.0 - box.position.x - TIME)
		on._write(box.position + Vector2(TIME, 9), short, COLORS.get(all[i].kind, BagScreen.INK))
		if is_on and short != words:
			whole = words
	var foot := at + Vector2(7.0, high() - 5.0)
	if whole: # over the list, because it may take more than one line
		var says := BehaviorCard.fold(whole, wide - 14.0)
		foot.y -= (says.size() - 1) * LINE
		on.draw_rect(Rect2(at.x + 3.0, foot.y - 11.0, wide - 6.0, says.size() * LINE + 3.0), Color(BagScreen.FILL, 1.0))
		for i in says.size():
			on._write(foot + Vector2(0, i * LINE), says[i], BagScreen.INK)
	else:
		on._write(foot, "Nothing has happened yet." if all.is_empty() else "%d entries. Wheel for more, the mouse on a line shows all of it." % all.size(), BagScreen.DIM)
	if all.size() > SHOWS:
		var tall := SHOWS * ROW
		on.draw_rect(Rect2(at.x + wide - 5.0, row(scroll, at, wide).position.y + tall * scroll / all.size(), 2, tall * SHOWS / all.size()), BagScreen.DIM)


static func _cut(words: String, room: float) -> String:
	if TestConsole._width(words) <= room:
		return words
	while words and TestConsole._width(words + "...") > room:
		words = words.left(-1)
	return words.strip_edges() + "..."
