class_name Stove
extends Appliance
## A hob with a pan. It says nothing about how far the food is: somebody has to look. Forgotten, it burns, and that
## smells through the whole floor. This node sits where the bottom of the pan is.

## Minutes of the game until the food is hot, and until it is burnt.
const HOT := 12.0
const BURNT := 30.0
const HISS := 0.46
const HISS_EVERY := 5.0

## What is in the pan, "" for nothing, and when it was put on.
var food := ""
var since := 0.0
var _cooked := 0.0
var _to_hiss := 0.0
var _last := -1.0


func _burns() -> float:
	return BURNT * Careers.much("burn")


func _init() -> void:
	super()
	grab = Vector2(22, 16)
	grab_at = Vector2(0, -6)


static func cookable(inventory: Inventory) -> String:
	for id: String in Item.ALL:
		if Item.ALL[id].has("cooks") and inventory.has(id):
			return id
	return ""


func prompt() -> String:
	var game := get_tree().get_first_node_in_group("game") as Game
	if food:
		return "Take it off"
	var id := cookable(game.inventory) if game else ""
	return "Cook " + Item.ALL[id].name.to_lower() if id else "Stove"


func seen_as() -> String:
	if food == "":
		return "Stove"
	if _cooked >= _burns():
		return "Burnt. It stinks."
	if _cooked >= HOT:
		return "Hot. That should do."
	return "Getting warm." if _cooked > HOT * 0.4 else "Still cold."


func second_prompt() -> String:
	return ("Turn it off" if on else "Turn it on") if food else super()


func second_use(game: Game) -> void:
	if food:
		_turn(game, not on)
	else:
		super(game)


func use(game: Game) -> void:
	if food:
		_take(game)
		return
	var id := cookable(game.inventory)
	if id == "":
		game.say("Nothing to cook.")
		return
	await game.stand_facing(global_position.x, 0.8)
	if not game.inventory.has(id):
		return
	game.inventory.use_up(id)
	food = id
	_cooked = 0.0
	_turn(game, true)


func _turn(game: Game, to: bool) -> void:
	game.sounds.play("switch", game, global_position.x)
	if to and not _has_power(game):
		game.say("No power.")
	_switch(to)


func _take(game: Game) -> void:
	var id := food
	if _cooked >= _burns():
		id = "burnt_food"
	elif _cooked >= HOT:
		id = Item.ALL[food].cooks
	if not game.inventory.take([Item.cooked(id, game.traces.now()) if id == Item.ALL[food].cooks else Item.new(id)], 0):
		game.say("I can't carry any more.")
		return
	game.say("Not hot yet." if id == food else ("Too late for that one." if id == "burnt_food" else "Something warm."))
	food = ""
	_switch(false)


## Counts in hours of the game, so it also gets hot, and burns, while somebody sleeps.
func work(game: Game, place: String, seconds: float) -> void:
	var now := game.traces.now()
	var minutes := (now - _last) * 60.0 if _last >= 0.0 else 0.0
	_last = now
	if not on or food == "" or not _has_power(game):
		return
	var before := _cooked
	_cooked += maxf(minutes, 0.0)
	game.mimic.smell_food(place, seconds * (0.02 if _cooked >= _burns() else 0.004))
	_to_hiss -= seconds
	if _to_hiss <= 0.0:
		_to_hiss = HISS_EVERY
		_sound(game, place, "sizzle", HISS)
	if before < _burns() and _cooked >= _burns():
		queue_redraw()
		if game.level.scene_file_path == place:
			game.say("Something is burning.")


func masks() -> float:
	return 0.05 if on else 0.0


func _draw() -> void:
	if on:
		draw_rect(Rect2(-8, 0, 16, 1), Color("8c3a22"))
	if food == "":
		return
	draw_rect(Rect2(-9, -5, 18, 5), Color("2a2d33"))
	draw_rect(Rect2(-9, -5, 18, 1), Color("4a4f58"))
	draw_rect(Rect2(9, -4, 9, 2), Color("1b1d21"))
	draw_rect(Rect2(-7, -6, 14, 1), Color("1c1512") if _cooked >= _burns() else Color("8a5a34"))
