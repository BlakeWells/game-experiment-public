class_name Microwave
extends Appliance
## Quick, but it beeps for the whole floor when it is done. Whoever opens it in the last moment gets hot food and silence.

const TAKES := 24.0
## Opened with no more than this many seconds left, the food is hot.
const IN_TIME := 2.0
const HUM := 0.46
const BEEP := 0.75
const BEEPS := 3

var food := ""
var left := 0.0
var _to_hum := 0.0
var _beeps := 0


func _init() -> void:
	super()
	grab = Vector2(20, 14)


func prompt() -> String:
	if on:
		return "Open it (%d)" % ceili(left)
	if food:
		return "Take it out"
	var game := get_tree().get_first_node_in_group("game") as Game
	var id := Stove.cookable(game.inventory) if game else ""
	return "Heat " + Item.ALL[id].name.to_lower() if id else "Microwave"


func seen_as() -> String:
	return "Microwave"


func use(game: Game) -> void:
	if food:
		var hot := left <= IN_TIME
		if not game.inventory.take([Item.cooked(Item.ALL[food].cooks, game.traces.now()) if hot else Item.new(food)], 0):
			game.say("I can't carry any more.")
			return
		game.sounds.play("switch", game, global_position.x)
		game.say("Hot. And quiet." if on and hot else ("Something warm." if hot else "Still cold inside."))
		food = ""
		_beeps = 0
		_switch(false)
		return
	var id := Stove.cookable(game.inventory)
	if id == "":
		game.say("Nothing to heat.")
	elif not _has_power(game):
		game.say("No power.")
	else:
		game.inventory.use_up(id)
		food = id
		left = TAKES
		game.sounds.play("switch", game, global_position.x)
		_switch(true)


## By the frame while somebody is in the room, because every second counts.
func _process(delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game:
		_run(game, game.level.scene_file_path, delta)


func work(game: Game, place: String, seconds: float) -> void:
	if not is_inside_tree():
		_run(game, place, seconds)


func _run(game: Game, place: String, seconds: float) -> void:
	_to_hum -= seconds
	if _beeps > 0 and _to_hum <= 0.0:
		_beeps -= 1
		_to_hum = 0.8
		_sound(game, place, "beep", BEEP, true)
	if not on or not _has_power(game):
		return
	left -= seconds
	if _to_hum <= 0.0:
		_to_hum = 3.0
		_sound(game, place, "hum", HUM)
	if left <= 0.0:
		left = 0.0
		_beeps = BEEPS
		_to_hum = 0.0
		_switch(false)


func masks() -> float:
	return 0.06 if on else 0.0


func _draw() -> void:
	if own_look:
		draw_rect(Rect2(-14, -8, 28, 16), Color("30343b"))
		draw_rect(Rect2(-14, -8, 28, 1), Color("4a5059"))
		draw_rect(Rect2(8, -5, 4, 2), Color("15181c"))
	draw_rect(Rect2(-12, -6, 18, 12), Color("8a7440") if on else Color("15181c"))
	if food:
		draw_rect(Rect2(-6, 2, 7, 3), Color("5a4530"))
