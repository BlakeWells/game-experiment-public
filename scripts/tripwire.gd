class_name Tripwire
extends Hazard
## A wire at ankle height with empty cans on it, put up by somebody who wanted to hear visitors.

## Heard in the next hall, and not further.
const LOUD := 0.8

@onready var _up: Sprite2D = $Up
@onready var _down: Sprite2D = $Down


func prompt() -> String:
	return "Take it down"


func use(game: Game) -> void:
	spent = true
	_up.visible = false
	game.say("Quietly. There.")


func rattles() -> bool:
	return true


## Somebody else ran into it. They stand still for a moment.
func trips(game: Game, place: String, who: Object) -> void:
	spent = true
	get_node("Up").visible = false
	get_node("Down").visible = true
	if who is Person:
		(who as Person).stays = CanWires.STUMBLES
	game.sounds.play_from(place, "cans", game, position.x, 1.0)
	game.hint_from(place, position.x, LOUD)
	if not who is Mimic:
		game.mimic.hear(place, position.x, LOUD, true, Mimic.A_THING)
	game.alife.noise(place, position.x, LOUD, null, false, "cans")


func go_off(game: Game) -> void:
	_up.visible = false
	_down.visible = true
	var running := game.survivor.velocity > game.survivor.speed + 20.0
	game.survivor.stumble()
	game.sounds.play("cans", game, global_position.x)
	game.noise_meter.add(0.9)
	game.noise.emit(global_position + Vector2(0, 20), LOUD)
	game.needs.take({"sanity": -0.03})
	if running:
		game.body.hurt("left_leg" if game.survivor.facing > 0.0 else "right_leg", "sprain")
	game.say("My ankle. And everyone heard that." if running else "Cans on a wire. Everyone heard that.")
