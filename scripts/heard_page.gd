class_name HeardPage
extends RefCounted
## The app "Heard" on the phone: everything the survivor heard somebody say, the newest first. See Speech.

const TOP := 28.0
const FOOT := 206.0
const WIDE := 122.0
const ROW := 10.0
const NEWER := Rect2(4, 208, 64, 14)
const OLDER := Rect2(74, 208, 64, 14)

## From how many on, counted from the newest, for each page that was turned.
var _turned := [0]
var _next := 0


func start_over() -> void:
	_turned = [0]


func buttons() -> Dictionary:
	var all := {}
	if _turned.size() > 1:
		all["newer"] = NEWER
	if _next > 0:
		all["older"] = OLDER
	return all


func turn(id: String) -> void:
	if id == "newer" and _turned.size() > 1:
		_turned.pop_back()
	elif id == "older" and _next > 0:
		_turned.append(_next)


func draw(page: PhonePage, on: BagScreen, game: Game) -> void:
	page._title(on, "Heard")
	var glass := page._glass().position
	var all := game.speech.history
	_next = 0
	if all.is_empty():
		page._middle(on, 100.0, "Nobody said anything yet", PhonePage.FAINT)
	var y := TOP
	var day := -1
	for i in range(_turned[-1], all.size()):
		var one := all[all.size() - 1 - i]
		var lines := Words.wrap(one.words, WIDE)
		var tall := 14.0 + lines.size() * ROW
		var head := 12.0 if one.day != day else 0.0
		if y + head + tall > FOOT and i > _turned[-1]:
			_next = i
			break
		if head > 0.0:
			day = one.day
			page._middle(on, y + 8.0, "Day %d" % day, PhonePage.FAINT)
			y += head
		on.draw_rect(Rect2(glass + Vector2(4, y), Vector2(PhonePage.GLASS.size.x - 8.0, tall)), PhonePage.CARD)
		on.draw_rect(Rect2(glass + Vector2(4, y), Vector2(2, tall)), one.color)
		var clock := WatchPage.clock_words(one.hour)
		page._right(on, y + 10.0, clock, PhonePage.FAINT, 8.0)
		var called := PhonePage._cut(one.name, WIDE - Words.width(clock) - 6.0)
		on._write(glass + Vector2(10, y + 10.0), called, one.color)
		var from := one.source if one.source else one.room
		var at := 16.0 + Words.width(called)
		on._write(glass + Vector2(at, y + 10.0), PhonePage._cut(from, WIDE - at - Words.width(clock) + 6.0), PhonePage.FAINT)
		for line in lines:
			on._write(glass + Vector2(10, y + 20.0), line, PhonePage.INK)
			y += ROW
		y += 16.0
	var them := buttons()
	for id: String in them:
		var at := Rect2(glass + them[id].position, them[id].size)
		on.draw_rect(at, PhonePage.CARD.lightened(0.12) if at.has_point(on.pointer) else PhonePage.CARD)
		on._write(at.position + Vector2(floorf((at.size.x - Words.width(id.capitalize())) / 2.0), 10), id.capitalize(), PhonePage.INK)
