class_name CardBreaker
extends RefCounted
## The hacker's keycard breaker: a small box with a ribbon that goes into a card reader and finds out what it wants to hear.
## It works on everything that takes a card: front doors, the gates of floor 23, the elevator's button for 26, and whatever
## calls `start`. It opens once and never locks. Every number it finds costs a part of its batteries. See CardWork.

const ITEM := "card_breaker"
const PROMPT := "Break the card reader"
const DEAD := "The breaker is dead. It needs batteries."


static func has(game: Game) -> bool:
	return game != null and game.inventory.has(ITEM)


## They carry it and there is something left in its batteries.
static func can(game: Game) -> bool:
	return has(game) and game.inventory.find(ITEM).charge > 0.0


## Works on the reader at `at`, in the room. `on_open` is called once it gives in.
static func start(game: Game, at: Vector2, on_open: Callable) -> bool:
	if not can(game):
		game.say(DEAD)
		return false
	var work := CardWork.new()
	work.at = at
	work.box = game.inventory.find(ITEM)
	work.on_done = on_open
	if Handwork.start(game, work, [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]):
		return true
	work.free()
	return false
