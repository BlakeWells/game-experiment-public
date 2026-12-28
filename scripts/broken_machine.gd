class_name BrokenMachine
extends LookAt
## A smashed vending machine. There is still something behind the broken glass, for those who reach in.
## Whoever looked closely first sees the glass and does not get cut.

@export var holds := "water"

var _is_empty := false
var _saw_glass := false


func seen_as() -> String:
	return "Machine" if _is_empty else "Glass teeth. One bottle left."


func on_noticed() -> void:
	_saw_glass = true


func second_prompt() -> String:
	return "" if _is_empty else ("Reach past the glass" if _saw_glass else "Reach in")


func second_use(game: Game) -> void:
	if not game.inventory.take([Item.new(holds)], 0):
		game.say("I can't carry any more.")
		return
	_is_empty = true
	if _saw_glass:
		game.say("Slowly. Got it.")
		return
	game.body.hurt("right_arm", "cut")
	game.say("Got one. The glass got me too.")
