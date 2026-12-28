class_name SleepPage
extends RefCounted
## Before lying down: until the body wakes up by itself, or until an alarm. Nobody knows how long the first takes,
## it depends on how tired the survivor is, and it is silent. The alarm is set to the minute and makes a small sound.

const SIZE := Vector2(172, 140)
const CASE := Color("17191e")
const RIM := Color("3a4049")
const CARD := Color("20252c")

## Hours of sleep that a wholly exhausted survivor needs, and how far off that a night can be.
const NEEDED := 9.0
const OFF := Vector2(0.7, 1.35)
## How far the small sound of the alarm carries: about through one door.
const LOUD := 0.4

var frame := Rect2(Vector2.ZERO, SIZE)
var wakes_at: float
## Of the bed.
var quality: float
var _safe: float
var _game: Game


func _init(game: Game, how_good := 0.7) -> void:
	_game = game
	quality = how_good
	_safe = Camp.safety(game)
	wakes_at = fposmod(ceilf(game.clock.hour * 12.0) / 12.0 + roundf(needed(game.needs.levels.rest)), 24.0)


static func needed(rest: float) -> float:
	return maxf(1.0, (1.0 - rest) * NEEDED)


## How long it will be without an alarm.
static func by_itself(rest: float) -> float:
	return needed(rest) * randf_range(OFF.x, OFF.y)


func hours() -> float:
	return fposmod(wakes_at - _game.clock.hour, 24.0)


## The alarm needs something that can ring: the phone, a watch or an alarm clock.
func has_alarm() -> bool:
	return _game.inventory.has("phone") or not _game._watches().is_empty()


func buttons() -> Dictionary:
	var at := frame.position + Vector2(10, 90)
	return {
		"x": Rect2(frame.position + Vector2(SIZE.x - 17.0, 4), Vector2(12, 12)),
		"rest": Rect2(frame.position + Vector2(8, 24), Vector2(SIZE.x - 16.0, 30)),
		"hour -": Rect2(at, Vector2(12, 12)), "hour +": Rect2(at + Vector2(33, 0), Vector2(12, 12)),
		"minute -": Rect2(at + Vector2(51, 0), Vector2(12, 12)), "minute +": Rect2(at + Vector2(84, 0), Vector2(12, 12)),
		"alarm": Rect2(at + Vector2(102, 0), Vector2(50, 12)),
	}


## True when it is put away.
func click(at: Vector2) -> bool:
	for id: String in buttons():
		if not buttons()[id].has_point(at):
			continue
		match id:
			"x": return true
			"hour -": _turn(-1.0)
			"hour +": _turn(1.0)
			"minute -": _turn(-1.0 / 12.0)
			"minute +": _turn(1.0 / 12.0)
			"rest": _lie_down(by_itself(_game.needs.levels.rest), false)
			"alarm":
				if has_alarm():
					_lie_down(hours(), true)
	return false


func _turn(by: float) -> void:
	wakes_at = fposmod(roundf((wakes_at + by) * 60.0), 1440.0) / 60.0


func _lie_down(how_long: float, alarm: bool) -> void:
	_game.bag_screen.close()
	_game.sleep(how_long, alarm, quality)


func draw(on: BagScreen, game: Game) -> void:
	on.draw_rect(frame, RIM)
	on.draw_rect(frame.grow(-1), CASE)
	on._write(frame.position + Vector2(8, 14), "Sleep", BagScreen.INK)
	var time := "It is " + WatchPage.clock_words(game.clock.hour)
	on._write(frame.position + Vector2(SIZE.x - 24.0 - PhonePage._wide(time), 14), time, BagScreen.DIM)
	var all := buttons()
	on._write(all["x"].position + Vector2(3, 10), "x", BagScreen.INK if all["x"].has_point(on.pointer) else BagScreen.DIM)
	var rest: Rect2 = all["rest"]
	on.draw_rect(rest, CARD.lightened(0.1) if rest.has_point(on.pointer) else CARD)
	var about := needed(game.needs.levels.rest)
	on._write(rest.position + Vector2(6, 12), "Until I wake up", BagScreen.INK)
	on._write(rest.position + Vector2(6, 25), "%d to %d hours. No sound." % [floori(about * OFF.x), ceili(about * OFF.y)], BagScreen.DIM)
	var card := Rect2(frame.position + Vector2(8, 58), Vector2(SIZE.x - 16.0, 60))
	on.draw_rect(card, CARD)
	on._write(card.position + Vector2(6, 12), "With an alarm", BagScreen.INK if has_alarm() else BagScreen.DIM)
	var left := roundi(hours() * 60.0)
	on._write(card.position + Vector2(6, 25), "%d h %02d min. A small sound." % [left / 60, left % 60] if has_alarm() else "I have nothing that rings.", BagScreen.DIM)
	for id: String in ["hour -", "hour +", "minute -", "minute +", "alarm"]:
		var box: Rect2 = all[id]
		var words := "Sleep" if id == "alarm" else id.right(1)
		on.draw_rect(box, BagScreen.LINE if box.has_point(on.pointer) and has_alarm() else CASE)
		on._write(box.position + Vector2(ceilf((box.size.x - PhonePage._wide(words)) / 2.0), 9), words, BagScreen.INK if has_alarm() else BagScreen.DIM)
	var bath := Camp.is_bathroom(game.level, game.survivor.world_x)
	on._write(frame.position + Vector2(8, 131), "%s, %s." % [("Cold tiles" if bath else Camp.words_for_bed(quality).trim_prefix("a ")).left(1).to_upper() + ("Cold tiles" if bath else Camp.words_for_bed(quality).trim_prefix("a ")).substr(1), Camp.words_for_safety(_safe)], BagScreen.DIM)
	var clock := WatchPage.clock_words(wakes_at)
	on._write(all["hour -"].position + Vector2(17, 9), clock.left(2), BagScreen.INK)
	on._write(all["minute -"].position + Vector2(17, 9), clock.right(2), BagScreen.INK)
