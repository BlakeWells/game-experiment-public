class_name WatchPage
extends RefCounted
## The wristwatch or an alarm clock up close: what it counted today, its alarm, a timer, and a small light.
## Set down somewhere, it draws whatever listens.

const SIZE := Vector2(150, 147)
const CASE := Color("23262b")
const GLASS := Color("8fa3a0")
const INK := Color("161b1c")
const FAINT := Color("4a5856")

var frame := Rect2(Vector2.ZERO, SIZE)
var watch: Item
var _game: Game

## Minutes that one press adds to the timer. It rings with the alarm.
const ADDS := 5.0


func _init(item: Item) -> void:
	watch = item


## Every button: what it says and where it is.
func buttons() -> Dictionary:
	var at := frame.position + Vector2(12, 98)
	var all := {
		"timer": Rect2(at + Vector2(0, 18), Vector2(62, 12)), "light": Rect2(at + Vector2(68, 18), Vector2(40, 12)),
		"hour -": Rect2(at, Vector2(12, 12)), "hour +": Rect2(at + Vector2(33, 0), Vector2(12, 12)),
		"minute -": Rect2(at + Vector2(51, 0), Vector2(12, 12)), "minute +": Rect2(at + Vector2(84, 0), Vector2(12, 12)),
		"alarm": Rect2(at + Vector2(101, 0), Vector2(26, 12)), "x": Rect2(frame.end.x - 21.0, frame.position.y + 8.0, 12, 12),
		"down": Rect2(at + Vector2(0, -38), Vector2(127, 14)),
	}
	if watch.id == "watch":
		all.erase("down")
	else:
		all.erase("light")
	return all


## True when it was clicked shut.
func click(at: Vector2) -> bool:
	for id: String in buttons():
		if not buttons()[id].has_point(at):
			continue
		match id:
			"x": return true
			"timer": _add_time()
			"light": _game.light_watch()
			"down": return _game.set_down(watch)
			"hour -": _turn(-1.0)
			"hour +": _turn(1.0)
			"minute -": _turn(-1.0 / 12.0)
			"minute +": _turn(1.0 / 12.0)
			"alarm":
				if watch.ringing > 0.0:
					watch.ringing = 0.0
				else:
					watch.alarm_on = not watch.alarm_on
	return false


## The first press starts it from now, each further one adds to it.
func _add_time() -> void:
	if not watch.alarm_on or watch.ringing > 0.0:
		watch.alarm_at = _game.clock.hour
		watch.ringing = 0.0
	watch.alarm_on = true
	watch.alarm_at = fposmod(watch.alarm_at + ADDS / 60.0, 24.0)


## Always lands on whole minutes, so nothing creeps in.
func _turn(hours: float) -> void:
	watch.alarm_at = fposmod(roundf((watch.alarm_at + hours) * 60.0), 1440.0) / 60.0


func draw(on: BagScreen, game: Game) -> void:
	_game = game
	var body := game.needs.vitals
	var worn := game.inventory.wearing("watch") == watch
	on.draw_rect(Rect2(frame.position + Vector2(40, -6), Vector2(SIZE.x - 80, SIZE.y + 12)), CASE.darkened(0.25))
	on.draw_rect(frame, Color("5b626c"))
	on.draw_rect(frame.grow(-1), CASE)
	on.draw_rect(frame.grow(-5), GLASS)
	var at := frame.position + Vector2(12, 21)
	on._write(at, clock_words(game.clock.hour), INK)
	at.y += 16.0
	for row: Array in [] if watch.id != "watch" else [["Steps", "%d" % int(body.steps)], ["Heart", "%d" % roundi(body.heart) if worn else "--"], ["Eaten", "%d / %d" % [roundi(body.eaten), int(body.goal())]]]:
		on._write(at, row[0], FAINT)
		on._write(Vector2(frame.end.x - 12.0 - ceilf(BagScreen.FONT.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x), at.y), row[1], INK)
		at.y += 13.0
	on.draw_rect(Rect2(frame.position + Vector2(9, 79), Vector2(SIZE.x - 18, 1)), FAINT)
	var left := fposmod(watch.alarm_at - game.clock.hour, 24.0) * 60.0
	on._write(frame.position + Vector2(12, 92), "Ringing" if watch.ringing > 0.0 else ("Rings in %d min" % ceili(left - 0.01) if watch.alarm_on else "Alarm"), FAINT)
	var all := buttons()
	for id: String in all:
		var box: Rect2 = all[id]
		var pressed: bool = id == "alarm" and (watch.alarm_on or watch.ringing > 0.0)
		on.draw_rect(box, INK if pressed else Color(INK, 0.3 if box.has_point(on.pointer) else 0.14))
		var words: String = id.right(1)
		if id == "timer":
			words = "Timer +5"
		elif id == "light":
			words = "Light"
		elif id == "down":
			words = "Set it down here"
		elif id == "alarm":
			words = "Stop" if watch.ringing > 0.0 else ("On" if watch.alarm_on else "Off")
		var wide := BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		on._write(box.position + Vector2(ceilf((box.size.x - wide) / 2.0), 9), words, GLASS if pressed else INK)
	var time := clock_words(watch.alarm_at)
	on._write(all["hour -"].position + Vector2(16, 9), time.left(2), INK)
	on._write(all["minute -"].position + Vector2(16, 9), time.right(2), INK)


static func clock_words(hour: float) -> String:
	var minutes := int(hour * 60.0 + 0.001)
	return "%02d:%02d" % [minutes / 60 % 24, minutes % 60]
