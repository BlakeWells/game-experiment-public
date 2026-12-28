class_name ComputerDesk
extends Interactable
## The computer in the room. Using it opens the screen up close.

@export var light: NodePath


func prompt() -> String:
	return "Use"


func use(game: Game) -> void:
	if not game.level.power:
		game.say("Dead. It needs power.")
		return
	var glow: PixelLight = get_node(light)
	game.computer.open(glow, game.clock)
