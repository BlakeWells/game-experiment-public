class_name NightGoggles
extends RefCounted
## Night goggles. Everything indoors shows in green, without a light that anything could notice. They eat batteries.

## Seconds in a full set of batteries.
const LASTS := 900.0
const FADES := 3.0

## From 0, off, to 1.
var strength := 0.0


## The ones that are carried, or null.
func item(game: Game) -> Item:
	return game.inventory.find("goggles")


func is_on(game: Game) -> bool:
	var goggles := item(game)
	return goggles != null and goggles.runs


## The key for them.
func switch(game: Game) -> void:
	var goggles := item(game)
	if goggles == null or game.is_seized():
		return
	var words := turn(game, goggles)
	if goggles.charge <= 0.0:
		game.say(words)


## Gives the words for the screen they were switched on.
func turn(game: Game, goggles: Item) -> String:
	if goggles.charge <= 0.0:
		goggles.runs = false
		return "Dead. They need new batteries."
	goggles.runs = not goggles.runs
	game.sounds.play("switch", game, game.survivor.world_x, 0.4)
	return "Everything turns green." if goggles.runs else "Dark again."


func update(game: Game, delta: float) -> void:
	var on := is_on(game) and not game.computer.visible
	strength = move_toward(strength, 1.0 if on else 0.0, delta * FADES)
	if on:
		var goggles := item(game)
		goggles.charge = maxf(goggles.charge - delta / LASTS, 0.0)
		if goggles.charge == 0.0:
			goggles.runs = false
			game.say("The goggles went dark.")
