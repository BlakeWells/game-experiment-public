class_name ItsSight
extends RefCounted
## Seeing the Mimic as what it is takes sanity: 1 of 100 for every second that it is in view. That goes for the survivor
## and for everybody else with eyes, by what each of them really sees. Its own kind does not mind, and while it passes for
## a person nobody knows what they are looking at. How much it takes is `horror` on the page People of the map maker.

const TAKES := 0.01

## The survivor has it before their eyes.
var is_in_view := false
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Every frame.
func take(delta: float) -> void:
	is_in_view = _survivor_sees()
	var by: float = Cast.of("father", "horror") * delta
	if is_in_view:
		_game.needs.take({"sanity": -by})
	for one in _game.alife.everybody():
		if sees(one):
			one.needs.take({"sanity": -by})


func sees(one: Person) -> bool:
	var mimic := _game.mimic
	return _is_horror() and one.is_out() and one.is_awake() and one.place == mimic.place and Factions.side_of(one) != Factions.side_of(mimic) and one.mind.senses.has(Mind.IT)


func _survivor_sees() -> bool:
	if not _is_horror() or _game.watching_someone():
		return false
	var mimic := _game.mimic
	return mimic.is_looked_at() or _game.goggles.strength > 0.5 and mimic.is_here() and not _game.survivor.is_hidden() and not _game.is_between_places() and _game.sight.visible_at(mimic.x) > 0.5


func _is_horror() -> bool:
	return _game.mimic.state != Mimic.State.AWAY and not _game.mimic.looks_human()
