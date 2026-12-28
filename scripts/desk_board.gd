class_name DeskBoard
extends DeskReader
## The message board of the building, see Board: what residents who are alive write. New ones only come in while the wifi has
## power, those that are here can always be read.

const MAST := 22.0
## The widest name in the list.
const NAME := 96.0

## The number of the message that is open: its place in the list changes when others write.
var _open := 0


func _init() -> void:
	super("Board", 12, func() -> Array: return board().newest() if board() else [])
	extent = Vector2(346, 206)


func board() -> Board:
	return screen.game.board if screen.game else null


func badge() -> int:
	return board().unread("player").size() if board() else 0


func is_online() -> bool:
	return screen.is_online()


func _find_open() -> void:
	if item < 0:
		return
	var all := entries()
	item = all.find_custom(func(post: Dictionary) -> bool: return post.n == _open)
	if item < 0:
		scroll = 0
	else:
		board().has_read("player", all[item])


func process(_delta: float, _in_front: bool) -> void:
	_find_open()


func press(id: Variant) -> void:
	_find_open()
	super(id)
	if id is int:
		_open = entries()[id].n
		board().player_reads(entries()[id])


func page() -> Rect2:
	var top := MAST + (32.0 if item >= 0 else 3.0)
	return Rect2(area().position + Vector2(EDGE, top), extent - Vector2(EDGE * 2.0 + 14.0, top + 5.0))


func buttons() -> Dictionary:
	var all := super()
	if all.has("back"):
		all.back.position.y = area().position.y + MAST + 5.0
	return all


func body() -> PackedStringArray:
	var post: Dictionary = entries()[item]
	var words: String = post.text
	for one: Dictionary in post.replies:
		words += "\n\n%s, %s\n%s" % [one.called, BoardTalk.stamp(one.at, screen.clock.day), one.text]
	return Words.wrap(words, page().size.x)


## What stands in the bar at the top about the wifi.
func status() -> String:
	if is_online():
		return "Wifi on"
	return "Offline since " + _hour(board().changed_at) if board() and board().changed_at >= 0.0 else "Offline"


func _hour(at: float) -> String:
	return "day %d, %s" % [int(at / 24.0), BoardTalk.clock(at)]


func draw() -> void:
	_find_open()
	screen.draw_rect(Rect2(area().position, Vector2(extent.x, MAST - 2.0)), DesktopScreen.TEAL if is_online() else DesktopScreen.LINE)
	screen._text("Message board", area().position + Vector2(EDGE, 5), DesktopScreen.PALE)
	var words := status()
	screen._text(words, area().position + Vector2(extent.x - Words.width(words) - EDGE, 5), DesktopScreen.PALE if is_online() else DesktopScreen.ORANGE)
	nothing = "Nobody has written anything yet" if is_online() else ""
	super()
	if entries().is_empty() and not is_online() and board():
		screen._middle("No connection to the building's wifi.", area().get_center().x, area().get_center().y - 8.0, DesktopScreen.PALE)
		screen._middle("The router is on floor %d and has no power." % board().router_floor(), area().get_center().x, area().get_center().y + 6.0, DesktopScreen.DIM)


func _draw_row(i: int, row: Rect2) -> void:
	var post: Dictionary = entries()[i]
	screen.draw_rect(row, DesktopScreen.SHEET.lightened(0.08) if desktop.is_over(self, row) else DesktopScreen.SHEET)
	var had: int = board().read.get("player", {}).get(post.n, 0)
	var is_new: bool = had < 1 + post.replies.size()
	if is_new:
		screen.draw_rect(Rect2(row.position + Vector2(4, 7), Vector2(3, 3)), DesktopScreen.ORANGE)
	var ink := DesktopScreen.PALE if is_new else DesktopScreen.DIM
	screen._text(PhonePage._cut(post.called, NAME), row.position + Vector2(12, 5), ink)
	var time := BoardTalk.stamp(Board.last_words(post), screen.clock.day)
	var right := row.size.x - Words.width(time) - 5.0
	screen._text(time, row.position + Vector2(right, 5), DesktopScreen.DIM)
	if post.replies:
		var count := "+%d" % post.replies.size()
		right -= Words.width(count) + 7.0
		screen._text(count, row.position + Vector2(right, 5), DesktopScreen.BRIGHT)
	screen._text(PhonePage._cut(post.title, right - NAME - 24.0), row.position + Vector2(NAME + 18.0, 5), ink)


func _draw_item() -> void:
	var post: Dictionary = entries()[item]
	var corner := area().position + Vector2(EDGE, MAST + 4.0)
	screen._text(PhonePage._cut(post.title, extent.x - 68.0), corner, DesktopScreen.PALE)
	screen._text("%s%s, %s" % [post.called, ", " + post.room if post.room else "", _hour(post.at)], corner + Vector2(0, 12), DesktopScreen.DIM)
	_draw_body()
