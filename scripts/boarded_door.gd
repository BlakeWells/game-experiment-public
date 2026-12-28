class_name BoardedDoor
extends LookAt
## A door with boards nailed over it. One of them is loose enough to pull off, which is not quiet.

const LOUD := 0.55

## How many can be pulled off.
@export var slats := 1


func second_prompt() -> String:
	return "Pull off a board" if slats > 0 else ""


func second_use(game: Game) -> void:
	if not game.inventory.take([Item.new("slat")], 0):
		game.say("I need a free hand.")
		return
	slats -= 1
	game.noise.emit(global_position, LOUD)
	game.say("That was loud.")
