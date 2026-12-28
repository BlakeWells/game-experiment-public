class_name FlareEvent
extends WorldEvent
## What a lit flare does. Wherever it can be seen from outside it brings the soldiers, on any day and at any hour, a day later:
## nobody comes to this building without it, see Flight for the one exception. On a balcony or behind a window it also tells
## them where somebody is: they go to that apartment first, also when they are in the building already, see Callers.

var _answered := -1.0


func _can_begin() -> bool:
	var factions := _game.factions
	return factions.has_flare() and factions.flare[2] != _answered


func _begin() -> void:
	_answered = _game.factions.flare[2]
	var place: String = _game.factions.flare[0]
	if _game.flight.state != Flight.State.GONE or _game.squad.is_out():
		_answer_here()
	elif _game.flight.is_called():
		return
	elif not Evacuation.can_be_seen(place):
		_think("Nobody out there can see it in here. It has to be the roof, or a balcony.")
	elif not _game.flight.can_answer():
		_think("Nobody is out there any more. That was for nobody.")
	elif _game.flight.call_in():
		_game.event_log.note("radio", "A flare was seen. Two soldiers land in %d hours" % roundi(Flight.FLARE_TAKES), place)
		_think("The ship must have seen that. They say it takes a day until somebody lands. One day.")
	else:
		_think("Nothing moves out there. They must have seen it. Not today, then.")


## They are in the building already.
func _answer_here() -> void:
	var squad := _game.squad
	var place: String = _game.factions.flare[0]
	if place == Squad.ROOF:
		_think("They are here already. That was for nobody.")
		return
	if squad.callers.room_of(place):
		_think("They must have seen that. Now I wait for them.")
		return
	if not squad.task in [Squad.Task.POST, Squad.Task.SEARCH, Squad.Task.CAMP]:
		return
	if _game.building.knows(place) and _game.building.floor_of(place) == 26:
		squad.search_for(place, _game.factions.flare[1])
		return
	(_game.factions.event("sealed_door") as SealedDoorEvent).call_soon()
	_think("Nobody outside can see it here. It has to be the balcony, or a window.")


## What crosses my mind about my own. I know nothing of those that others light.
func _think(words: String) -> void:
	if _game.factions.flare_by == "player":
		_game.say(words)


func _run(_delta: float) -> bool:
	return _game.squad.task == Squad.Task.SEARCH


## It may come again on the same day.
func _end() -> void:
	_drawn_on = 0


func to_save() -> Dictionary:
	return super().merged({answered = _answered})


func from_save(kept: Dictionary) -> void:
	super(kept)
	_answered = kept.get("answered", -1.0)
