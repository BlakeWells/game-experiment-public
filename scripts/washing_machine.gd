class_name WashingMachine
extends Appliance
## Runs for an hour of the game and covers most small noises in the room. It needs power and water.

const RUNS_FOR := 1.0
const LOUD := 0.3
const EVERY := 2.5

var until := 0.0
var _wait := 0.0


func _init() -> void:
	super()
	grab = Vector2(22, 24)


func prompt() -> String:
	return "Stop it" if on else "Start the washing machine"


func seen_as() -> String:
	return "Washing machine"


func use(game: Game) -> void:
	game.sounds.play("switch", game, global_position.x)
	if not on and not _has_power(game):
		game.say("No power.")
	elif not on and not game.has_water():
		game.say("No water.")
	else:
		until = game.traces.now() + RUNS_FOR
		_switch(not on)


func work(game: Game, place: String, seconds: float) -> void:
	_wait -= seconds
	if not on or not _has_power(game):
		return
	if game.traces.now() >= until:
		_switch(false)
		_sound(game, place, "beep", 0.4, true)
	elif _wait <= 0.0:
		_wait = EVERY
		_sound(game, place, "washing", LOUD)


func masks() -> float:
	return 0.25 if on else 0.0


func _draw() -> void:
	if own_look:
		draw_rect(Rect2(-20, -22, 40, 44), Color("6d737a"))
		draw_rect(Rect2(-20, -22, 40, 1), Color("8d949c"))
		draw_rect(Rect2(-17, -19, 34, 5), Color("555b62"))
	draw_rect(Rect2(-10, -9, 20, 20), Color("2c3138"))
	draw_rect(Rect2(-8, -7, 16, 16), Color("45606b") if on else Color("1a1d21"))
	draw_rect(Rect2(13, -18, 2, 2), Color("86ab8c") if on else Color("2c3138"))
