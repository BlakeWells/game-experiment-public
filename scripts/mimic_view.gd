class_name MimicView
extends Control
## For testing: what the mimic has heard and believes, the trail it is on, where it keeps coming back, and what it learned. The survivor's real place is not in it.

const FONT := preload("res://art/pixel_font.fnt")
const COLOR := Color("d9925f")
const NAMES := Color("8f8a80")
## Its box: how wide at most, how high a line is, where the words begin beside their names, and how many lines a row may have.
const WIDE := 250.0
const LINE := 11.0
const BESIDE := 62.0
const MOST_LINES := 3
## Pixels between two numbers on the floor. Where more marks lie, only the first tells how strong it smells.
const APART := 26.0
## The numbers change so fast that nobody could read them, and names have to be looked up. So the rows are new only so often.
const EVERY := 0.25

var _game: Game
var _rows := []
var _written_at := -INF


func show_view(game: Game) -> void:
	_game = game
	scale = Vector2.ONE * BagScreen.zoom_for(get_viewport_rect().size)
	queue_redraw()


func _at(spot: Vector2) -> Vector2:
	return (_game.screen.to_screen(spot) / scale).floor()


func _write(at: Vector2, words: String) -> void:
	draw_string(FONT, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.BLACK)
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COLOR)


func _whose(mimic: Mimic) -> String:
	if mimic.state != Mimic.State.TRACK or mimic._trail_of == "":
		return "nobody"
	return "you" if mimic._trail_of == "player" else _game.traces.name_of(mimic._trail_of)


func _draw() -> void:
	if _game == null:
		return
	var mimic := _game.mimic
	var here := _game.spectator.shown_place() if _game.spectator.is_on() else _game.level.scene_file_path
	var now := Time.get_ticks_msec() / 1000.0
	if now - _written_at >= EVERY:
		_written_at = now
		_rows = rows()
	var numbered := -INF
	var marks := _game.traces.in_place(here).duplicate()
	marks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	for mark: Dictionary in marks:
		var strong := _game.traces.smell(mark)
		var spot := _at(Vector2(mark.x, mark.y))
		draw_rect(Rect2(spot, Vector2(2, 2)), Color(COLOR, 1.0 if mark.n > mimic.read_to(Traces.whose(mark)) else 0.35))
		if strong >= 0.01 and spot.x - numbered >= APART:
			numbered = spot.x
			_write(spot + Vector2(-6, 12), "%d%%" % (strong * 100.0))
	for sound: Array in mimic.sounds:
		if sound[0] == here:
			draw_arc(_at(Vector2(sound[1], 300)), 3.0 + sound[2] * 14.0, 0.0, TAU, 20, Color(COLOR, 0.6 * (1.0 - sound[3] / 3.0)))
	if mimic.sure > 0.0 and mimic.heard_in == here:
		var at := _at(Vector2(mimic.heard_x, 310))
		draw_line(at, at - Vector2(0, 90), Color(COLOR, 0.3 + 0.6 * mimic.sure))
		_write(at - Vector2(16, 94), "it thinks here")
	if not _game.spectator.is_on(): # its pages say all this already
		_draw_box()


## What stands in the box: a name and its words for each row.
func rows() -> Array:
	var mimic := _game.mimic
	var place := func(where: String) -> String: return Behavior._place(_game, where)
	var warm := mimic.heat.keys().filter(func(where: String) -> bool: return mimic.heat[where] > 0.05)
	warm.sort_custom(func(a: String, b: String) -> bool: return mimic.heat[a] > mimic.heat[b])
	var habits := mimic.learned.keys()
	habits.sort_custom(func(a: String, b: String) -> bool: return mimic.learned[a] > mimic.learned[b])
	return [
		["Mimic", "%s in %s at %d" % [(Mimic.State.keys()[mimic.state] as String).to_lower().replace("_", " "), place.call(mimic.place), mimic.x]],
		["Health", "%d of %d" % [ceilf(mimic.bears_now().x), ceilf(mimic.bears_now().y)]],
		["Mood", "%s, anger %+.1f, courage %+.1f" % [mimic.mood.words(), mimic.mood.now.x, mimic.mood.now.y]],
		["Needs", "%s %d%%, dares %d%%, trouble %d%%" % [mimic.hunger.words(), mimic.hunger.level * 100.0, mimic._dare * 100.0, mimic._trouble / Mimic.HAD_ENOUGH * 100.0]],
		["Of you", "roused %d%%, sure %d%%, front door %d of %d" % [mimic.roused * 100.0, mimic.sure * 100.0, mimic.front_door, Mimic.FRONT_DOOR]],
		["Returns to", ", ".join(warm.slice(0, 3).map(place)) if warm else "nowhere"],
		["Learned", ", ".join(habits.slice(0, 3).map(func(habit: String) -> String: return "%s %.1f of %d" % [place.call(habit) if habit.begins_with("res") else Behavior._plain(habit), mimic.learned[habit], Mimic.LEARNED])) + (" and %d more" % (habits.size() - 3) if habits.size() > 3 else "") if habits else "nothing"],
		["Follows", "the trail of " + _whose(mimic) if _whose(mimic) != "nobody" else "no trail"],
		["Trails", _game.traces.trails.words() if _game.traces.trails.words() else "none"],
	]


## Words cut into lines that fit, the last one with dots when there are more.
static func fitted(words: String, wide: float) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word in words.split(" "):
		var longer := word if lines[-1] == "" else lines[-1] + " " + word
		if lines[-1] == "" or FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x <= wide:
			lines[-1] = longer
		elif lines.size() == MOST_LINES:
			lines[-1] += " ..."
			return lines
		else:
			lines.append(word)
	return lines


## Where the box lies: below the small map and the console.
func box() -> Rect2:
	var room := get_viewport_rect().size / scale
	var high := 8.0
	for row: Array in _rows:
		high += LINE * fitted(row[1], WIDE - BESIDE - 14.0).size()
	var at := Vector2(8.0, maxf(_game.console.lines_from(), _game.minimap.bottom() + 6.0))
	return Rect2(at.round(), Vector2(minf(WIDE, room.x - 16.0), high)) # high as it is, so nothing hangs out of it


func _draw_box() -> void:
	var all := box()
	draw_rect(all, Color(BagScreen.FILL, 0.88))
	draw_rect(all, BagScreen.LINE, false, 1.0)
	var y := all.position.y + LINE
	for row: Array in _rows:
		draw_string(FONT, Vector2(all.position.x + 6.0, y), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, NAMES)
		for line in fitted(row[1], all.size.x - BESIDE - 14.0):
			draw_string(FONT, Vector2(all.position.x + 6.0 + BESIDE, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COLOR)
			y += LINE
