class_name Factions
extends Node
## Everybody in the building who is not the survivor, by groups, and what those groups are up to on which days.
## The groups and what they think of each other are data: maps/factions.json, and on top of that whatever the map that is
## played says under "factions" and "people", in the same way. A new event is one line in EVENTS and a script that extends
## WorldEvent.

const FILE := "res://maps/factions.json"
## What they call the same group elsewhere: the Father's own are mimics, whatever they look like.
const SAME := {"father": "mimics"}
## Switch one off with `on = false`, or move it to other days. `chance` is drawn for each day. With `at_hour` it begins at
## that hour, without it at any time within `hours`. Those of the soldiers need a day on which the helicopter lands.
const EVENTS := [
	{id = "sealed_door", faction = "military", script = "res://scripts/sealed_door_event.gd", on = true, first_day = 1, last_day = 28, chance = 1.0, at_hour = 8.0, hours = Vector2(8.0, 20.0)},
	{id = "flare", faction = "military", script = "res://scripts/flare_event.gd", on = true, first_day = 1, last_day = 28, chance = 1.0},
	{id = "pamphlets", faction = "military", script = "res://scripts/pamphlet_event.gd", on = true, first_day = 1, last_day = 2, chance = 1.0, at_hour = 11.0, hours = Vector2(11.0, 24.0)},
	{id = "recording", faction = "military", script = "res://scripts/recording_event.gd", on = true},
	{id = "false_knock", faction = "mimics", script = "res://scripts/false_knock_event.gd", on = true, first_day = 2, last_day = 28, chance = 0.4, hours = Vector2(9.0, 23.0)},
	{id = "plea", faction = "mimics", script = "res://scripts/plea_event.gd", on = true, first_day = 2, last_day = 28, chance = 0.5, hours = Vector2(8.0, 23.5)},
	{id = "night_raid", faction = "mimics", script = "res://scripts/night_raid_event.gd", on = true, first_day = 7, last_day = 28, chance = 0.35, hours = Vector2(0.4, 4.6)},
	{id = "flare_watch", faction = "mimics", script = "res://scripts/flare_watch_event.gd", on = true},
]
const EVERY := 0.25
## So many game hours stay a flare and a false voice on people's minds.
const FLARE_LASTS := 1.0

var all := {}
var events: Array[WorldEvent] = []
## How often the soldiers heard something on the intercom that was no person.
var false_voices := 0
## Where a flare burned last: [place, x, hour since the first day], or [].
var flare := []
## Who lit it.
var flare_by := "player"
var _flares_seen := {}
var _game: Game
var _wait := 0.0


func setup(game: Game) -> void:
	_game = game
	var about := read()
	for id: String in about.factions:
		all[id] = Faction.new(id, about.factions[id])
	for man in game.squad.everybody():
		all.military.members.append(man)
	for data: Dictionary in EVENTS:
		var one: WorldEvent = (load(data.script) as GDScript).new()
		one.setup(game, data, all[data.faction])
		events.append(one)
	if game.has_signal("flare_lit"):
		game.connect("flare_lit", _on_flare)


## {factions = {id: data}, people = [data]}: those of the game, changed and added to by the map.
static func read(map := GameMap.now) -> Dictionary:
	var text := FileAccess.get_file_as_string(FILE)
	var about: Dictionary = JSON.parse_string(text) if text else {factions = {}, people = []}
	for id: String in map.get("factions", {}):
		var changed: Dictionary = map.factions[id]
		var one: Dictionary = about.factions.get_or_add(id, {})
		var feels: Dictionary = one.get("feels", {}).merged(changed.get("feels", {}), true)
		one.merge(changed, true)
		one.feels = feels
	about.people = about.people + map.get("people", [])
	return about


## The group of anybody who can see, shoot or be shot, or "".
static func side_of(who: Object) -> String:
	if who is Survivor:
		return "survivors"
	if who is Mimic or who is Parasite:
		return "mimics"
	return SAME.get(who.faction, who.faction) if who is Person else ""


func of(id: String) -> Faction:
	return all.get(SAME.get(id, id))


## What one group thinks of another, from -1 to 1. A group that nobody has described thinks nothing.
func feels(one: String, other: String) -> float:
	var group := of(one)
	return group.feels_about(SAME.get(other, other)) if group else 0.0


## One of them did something to another group: each side remembers it.
func offend(by: String, whom: String, how_much: float) -> void:
	var hurt := of(whom)
	if hurt and SAME.get(by, by) != hurt.id:
		hurt.think(SAME.get(by, by), -how_much)


func event(id: String) -> WorldEvent:
	for one in events:
		if one.id == id:
			return one
	return null


func _on_flare(place: String, x: float) -> void:
	flare = [place, x, _game.traces.now()]
	_game.squad.callers.saw_flare(place)
	(event("flare_watch") as FlareWatchEvent).saw(place, x)


## Also those that only stand in the game's list.
func _look_for_flares() -> void:
	var seen: Variant = _game.get("signals_seen")
	if not seen is Dictionary:
		return
	for place: String in seen:
		if _flares_seen.get(place, -1.0) != seen[place]:
			_flares_seen[place] = seen[place]
			if flare.is_empty() or flare[0] != place or absf(flare[2] - seen[place]) > 0.1:
				flare = [place, _game.building.width(place) / 2.0, seen[place]]


func has_flare() -> bool:
	return not flare.is_empty() and _game.traces.now() - flare[2] < FLARE_LASTS


func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	_wait += delta
	if _wait >= EVERY:
		_look_for_flares()
		for one in events:
			one.update(_wait)
		_wait = 0.0


## At the intercom beside the sealed door to the roof.
func use_door_intercom(at: Node2D) -> void:
	(event("sealed_door") as SealedDoorEvent).answer_at(at)


func to_save() -> Dictionary:
	var kept := {false_voices = false_voices, flare = flare.duplicate(), flare_by = flare_by, seen = _flares_seen.duplicate(), standing = {}, feels = {}, events = {}}
	for id: String in all:
		kept.standing[id] = all[id].standing
		kept.feels[id] = all[id].feels.duplicate()
	for one in events:
		kept.events[one.id] = one.to_save()
	return kept


func from_save(kept: Dictionary) -> void:
	false_voices = kept.get("false_voices", 0)
	flare = kept.get("flare", []).duplicate()
	flare_by = kept.get("flare_by", "player")
	_flares_seen = kept.get("seen", {}).duplicate()
	for id: String in kept.get("standing", {}):
		if all.has(id):
			all[id].standing = kept.standing[id]
	for id: String in kept.get("feels", {}):
		if all.has(id):
			all[id].feels.merge(kept.feels[id], true)
	for one in events:
		one.from_save(kept.get("events", {}).get(one.id, {}))
