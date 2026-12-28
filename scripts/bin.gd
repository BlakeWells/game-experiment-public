class_name Bin
extends Interactable
## A bin. All there is to get out of it is the bag that hangs in it, and the spare ones below that.

## How many of them are left.
var bags := 2
## Cans and wrappers that people who live here threw in, see Trash.
var thrown := 0


func _init() -> void:
	grab = Vector2(18, 30)


func prompt() -> String:
	return "Take the trash bags" if bags > 0 else "Look inside"


func seen_as() -> String:
	return "Bin"


func is_done() -> bool:
	return bags <= 0


func use(game: Game) -> void:
	if bags <= 0:
		game.say("Empty cans and wrappers. Somebody eats here." if thrown > 0 else "Nothing I would want back.")
	elif game.inventory.take([Item.new("trash_bag:%d" % bags)], 0):
		bags = 0
		game.sounds.play("soft", game, global_position.x, 0.3)
		game.say("Big ones. They would hold a lot more than trash.")
	else:
		game.say("My hands and pockets are full.")
