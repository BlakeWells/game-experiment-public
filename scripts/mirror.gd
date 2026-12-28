class_name Mirror
extends Interactable
## Shows how the survivor is doing, in a glance.

const FINE := "Still me."

## What takes a beard off.
const BLADES := ["kitchen_knife", "shiv", "glass_shard"]

@export var own_look := true


func _init() -> void:
	grab = Vector2(14, 30)
	visibility_layer = PixelRenderer.ART


func prompt() -> String:
	return "Look in the mirror"


func second_prompt() -> String:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return "Shave" if game and Careers.beard > 0 and BLADES.any(func(id: String) -> bool: return game.inventory.has(id)) else ""


func second_use(game: Game) -> void:
	if second_prompt() == "":
		return
	await game.stand_facing(global_position.x, 5.0)
	if game.is_seized() or game.level != get_parent():
		return
	Careers.shaved = game.clock.day
	game.needs.take({"sanity": 0.04})
	game.say("Better. Almost a person again.")


func seen_as() -> String:
	return "Mirror"


func use(game: Game) -> void:
	MirrorFace.show_in(game, global_position)
	await game.stand_facing(global_position.x, 2.4)
	game.say(words(game))


## The state of the body, and how dirty it is.
static func words(game: Game) -> String:
	var dirty := game.traces.grime_words() if game.traces.grime >= 0.2 else ""
	return _state(game) if dirty == "" or game.needs.is_unreal() else (dirty if _state(game) == FINE else _state(game) + " " + dirty)


## Without a mirror: hands, sleeves, and what the nose says.
static func felt(game: Game) -> String:
	var shoes := " My shoes are filthy." if game.traces.dirt >= Traces.FILTHY else ""
	return game.traces.grime_words() + shoes


static func _state(game: Game) -> String:
	var needs := game.needs
	if needs.is_unreal():
		return "It moved after I did."
	if game.body.is_bleeding():
		return "I'm bleeding."
	if needs.levels.blood < Needs.TOO_THIN:
		return "I'm white as the wall. I lost too much blood."
	if needs.drink.drunk() > 0.0:
		return "I look drunk."
	if game.traces.heat > 0.4:
		return "I'm soaked in sweat. I leave drops everywhere."
	if needs.levels.rest < Needs.LOW:
		return "I look like I haven't slept in days."
	if needs.levels.food < Needs.LOW:
		return "My face got thinner."
	return FINE


func _draw() -> void:
	if own_look:
		draw_rect(Rect2(-12, -28, 24, 56), Color("4b3d2f"))
		draw_rect(Rect2(-10, -26, 20, 52), Color("55666c"))
		for i in 5:
			draw_rect(Rect2(-8 + i, -14 + i * 4, 2, 4), Color("71848a"))
