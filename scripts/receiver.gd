class_name Receiver
extends RefCounted
## The pocket radio, and how near the Mimic is for any radio on the same floor. What comes through then is in Interference.

## Seconds of static in a full set of batteries.
const LASTS := 1800.0
## A floor from one side to the other, on the map.
const FAR := 128.0
## In the same place: pixels until it is no longer at its loudest.
const NEAR := 900.0

## From 0, nothing on this floor, to 1, right here.
var strength := 0.0


## The one that is carried, or null.
func item(game: Game) -> Item:
	return game.inventory.find("receiver")


func is_on(game: Game) -> bool:
	var radio := item(game)
	return radio != null and radio.runs


## The key for it.
func switch(game: Game) -> void:
	var radio := item(game)
	if radio == null or game.is_seized():
		return
	var words := turn(game, radio)
	if radio.charge <= 0.0:
		game.say(words)


## Gives the words for the screen it was switched on.
func turn(game: Game, radio: Item) -> String:
	if radio.charge <= 0.0:
		radio.runs = false
		return "Dead. It needs new batteries."
	radio.runs = not radio.runs
	game.sounds.play("switch", game, game.survivor.world_x, 0.5)
	if radio.runs:
		game.sounds.air(1.5, game.level.scene_file_path, game, game.survivor.world_x)
	return ("It hisses quietly." if radio.quiet else "It hisses.") if radio.runs else "Silent."


func update(game: Game, delta: float) -> void:
	var radio := item(game)
	if radio == null or not radio.runs:
		strength = 0.0
		return
	strength = strength_of(game)
	radio.charge = maxf(radio.charge - delta / LASTS, 0.0)
	if radio.charge == 0.0:
		radio.runs = false
		game.say("The radio went dead.")


static func strength_of(game: Game) -> float:
	return maxf(_strength(game, game.mimic.is_here(), game.mimic.gap(), MapPage.you_are(game)), game.parasites.in_radio(game.level.scene_file_path, game.survivor.world_x))


## The same for a radio anywhere else, like that of somebody who talks into it.
static func strength_at(game: Game, place: String, x: float) -> float:
	return maxf(_strength(game, game.mimic.place == place, absf(game.mimic.x - x), MapPage.where(game, place, x)), game.parasites.in_radio(place, x))


static func _strength(game: Game, is_here: bool, gap: float, you: Array) -> float:
	var mimic := game.mimic
	if mimic.state == Mimic.State.AWAY:
		return 0.0
	if is_here:
		return lerpf(1.0, 0.75, clampf(gap / NEAR, 0.0, 1.0))
	if game.building.floor_of(mimic.place) != you[0]:
		return 0.0
	return lerpf(0.75, 0.15, clampf((MapPage.where(game, mimic.place, mimic.x)[1] as Vector2).distance_to(you[1]) / FAR, 0.0, 1.0))
