class_name PamphletEvent
extends WorldEvent
## A helicopter of the Bataan passes low over the building on the first two days and drops leaflets, see Pamphlets.

## Whoever sleeps or works through it finds them later: after so many hours it is not to be heard any more.
const LATE := 0.5


func _begin() -> void:
	_game.pamphlets.drop()
	if _game.clock.hour - _comes_at > LATE or _game.flight.state != Flight.State.GONE: # a second one would sound like theirs taking off
		_game.pamphlets.since = INF
		return
	var short := Building.short(_game.level.scene_file_path)
	if _game.level.outdoors:
		_game.say("A helicopter, right above me. It is dropping paper.")
	elif Building.is_apartment(short):
		_game.say("A helicopter, right above the roof. Paper is falling past the window.")


func _run(_delta: float) -> bool:
	return _game.pamphlets.since < Pamphlets.FALLS
