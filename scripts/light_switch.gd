class_name LightSwitch
extends Interactable
## Turns one or more lights on and off: a wall switch, a lamp or a screen.

@export var what := "lights"
@export var lights: Array[NodePath] = []
## Draws a small wall switch at this spot. Leave off for lamps and screens.
@export var on_wall := true
## For lamps with a cord: whether it reaches an outlet.
var plugged := true


func prompt() -> String:
	return "Turn off" if is_on() and _has_power() else "Turn on"


func seen_as() -> String:
	return "Light switch" if on_wall else what.left(1).to_upper() + what.substr(1)


func use(game: Game) -> void:
	if not plugged:
		game.say("The cord doesn't reach an outlet from here.")
		return
	var on := not (is_on() and _has_power())
	turn(on)
	game.sounds.play("switch", game, global_position.x)
	game.light_changed(on)
	if on and not _has_power():
		game.say("No power.")


func turn(on: bool) -> void:
	for path in lights:
		(get_node(path) as PixelLight).switched_on = on
	queue_redraw()


## Without it a lamp stays dark, whatever its switch says. Once switched on it comes back together with the power.
func _has_power() -> bool:
	if lights.is_empty():
		return false
	var light := get_node(lights[0]) as PixelLight
	return light.powered or not light.needs_power


## Whether a lamp on it is off that could burn. In many halls only some are on, and whoever wants light presses it for the others.
func leaves_dark() -> bool:
	return lights.any(func(path: NodePath) -> bool:
		var light := get_node(path) as PixelLight
		return not light.switched_on and not light.broken)


func is_on() -> bool:
	return not lights.is_empty() and (get_node(lights[0]) as PixelLight).switched_on


## A plate with a wide rocker: pressed in above or below. A tiny light shows where it is while it is off.
func _draw() -> void:
	if not on_wall:
		return
	var on := is_on()
	draw_rect(Rect2(-5, -7, 11, 15), Color(0.05, 0.06, 0.08, 0.35))
	draw_rect(Rect2(-6, -8, 11, 15), Color("cfcdc5"))
	draw_rect(Rect2(-6, -8, 11, 1), Color("eceae3"))
	draw_rect(Rect2(-6, 6, 11, 1), Color("949ba2"))
	draw_rect(Rect2(-4, -6, 7, 11), Color("8d9399"))
	draw_rect(Rect2(-3, -5, 5, 9), Color("dedcd5"))
	draw_rect(Rect2(-3, -5 if on else -1, 5, 5), Color("bab9b3"))
	draw_rect(Rect2(-3, 3 if on else -5, 5, 1), Color("f3f1ea"))
	draw_rect(Rect2(-1, -4, 1, 1), Color("7fd08a") if on else Color("d99a4e"))
