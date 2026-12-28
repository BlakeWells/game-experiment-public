class_name PhoneAlert
extends Control
## A card in the corner when the phone has something to say, for a few seconds: a short buzz that nobody else hears, a title
## and one line. Anything can call `tell`. By itself it reminds the survivor of the blood test: when it starts, an hour
## before the four are over, when they are over, and every hour after that until they have asked for the result. Whoever has
## to stand in line is told when it should be their turn, see TestLine. The time
## that is left also stands on the home screen of the phone and in its clock, see `test_words`.

const LASTS := 7.0
const SLIDES := 0.35
const HIGH := 34.0
const PAD := 8.0
## Below the button for the console.
const DOWN := 24.0
const BUZZ := 0.18
const NAME := "Blood test"
## Hours before the end that the phone says so, and between two reminders after it.
const BEFORE := 0.25
const EVERY := 1.0

## The newest is last. For testing.
var told: Array[String] = []
var _title := ""
var _words := ""
var _for := INF
## What it has said about this test, and the hour of the last time. -1 before it has looked for the first time.
var _said := -1
var _at := 0.0
## The turn that it has announced.
var _turn_said := -1.0
var _game: Game


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## False when there is no phone to say it.
func tell(title: String, words: String) -> bool:
	if not _game.inventory.has("phone"):
		return false
	_title = title
	_words = words
	_for = 0.0
	told.append(words)
	_game.sounds.play("beep", _game, _game.survivor.world_x, BUZZ)
	return true


## What the phone knows about the test, or "". It only counts the hours: what the result is they have to say.
static func test_words(game: Game) -> String:
	var test := game.squad.screening
	if test.stage != Screening.Stage.WAITS:
		if not game.squad.test_line.has(TestLine.PLAYER) or game.squad.test_line.told_turn < 0.0:
			return ""
		var turn_in := game.squad.test_line.calls_in()
		return "%s: %s" % [NAME, "my turn in " + span(turn_in) if turn_in > 0.0 else "my turn"]
	return "%s: %s" % [NAME, span(test.left()) + " left" if test.left() > 0.0 else "time is up"]


static func span(hours: float) -> String:
	var minutes := maxi(1, ceili(hours * 60.0))
	return "%d min" % minutes if minutes < 60 else ("%d h" % (minutes / 60) if minutes % 60 == 0 else "%d h %d min" % [minutes / 60, minutes % 60])


func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	_mind_test()
	_mind_turn()
	_for += delta
	visible = _for < LASTS and not _game.computer.visible
	if not visible:
		return
	var zoom: float = _game._text_scale
	scale = Vector2.ONE * zoom
	size = Vector2(maxf(BagScreen.FONT.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, 90.0) + PAD * 2.0 + 14.0, HIGH)
	var shown := smoothstep(0.0, SLIDES, _for) * smoothstep(LASTS, LASTS - SLIDES, _for)
	position = Vector2(8.0 * zoom, lerpf(-HIGH - 4.0, DOWN, shown) * zoom).round()
	queue_redraw()


func _mind_test() -> void:
	var test := _game.squad.screening
	var now := _game.traces.now()
	var is_first := _said < 0
	var step := 0
	if test.stage == Screening.Stage.WAITS:
		step = 3 if test.left() <= 0.0 else (2 if test.left() <= BEFORE else 1)
	if step == _said and (step < 3 or now - _at < EVERY):
		return
	_said = step
	_at = now
	if is_first and step < 3: # a game that was loaded
		return
	match step:
		1: tell(NAME, "Result at %s, in %s." % [WatchPage.clock_words(fposmod(_game.clock.hour + test.left(), 24.0)), span(test.left())])
		2: tell(NAME, "Result in %s." % span(test.left()))
		3: tell(NAME, "Time is up. Ask %s for the result." % test.tester().surname())


## Once for each time that they were given an hour for it.
func _mind_turn() -> void:
	var at := _game.squad.test_line.told_turn
	if at < 0.0 or at == _turn_said or _game.traces.now() < at or not _game.squad.test_line.has(TestLine.PLAYER):
		return
	_turn_said = at
	tell(NAME, "It should be your turn. They wait one hour.")


func _draw() -> void:
	draw_rect(Rect2(Vector2(1, 1), size), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(Vector2.ZERO, size), PhonePage.RIM)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), PhonePage.CARD)
	draw_rect(Rect2(PAD, 9, 7, 13), PhonePage.INK) # a phone
	draw_rect(Rect2(PAD + 1.0, 11, 5, 8), PhonePage.BACK)
	draw_string(BagScreen.FONT, Vector2(PAD + 14.0, 14), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PhonePage.FAINT)
	draw_string(BagScreen.FONT, Vector2(PAD + 14.0, 27), _words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PhonePage.INK)
