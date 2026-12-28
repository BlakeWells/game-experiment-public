class_name Faction
extends RefCounted
## A group with its own aims: who belongs to it, what it wants, and what it thinks of every other group, from -1 to 1. All
## of that is data in maps/factions.json, and a map can change it or add groups: see Factions. `standing` is what it thinks
## of the survivor, and changes with what they do. What it thinks of others changes too, with every shot and every body.

const HOSTILE := -0.5
const FRIENDLY := 0.5
## Stands for everybody who is not named.
const OTHERS := "*"

var id := ""
var called := ""
var wants := ""
## The word for them where there is little room, their story, and who belongs to them by name: [{id, name, role, how}].
var short := ""
var lore := ""
var roster: Array = []
## By the id of the other group.
var feels := {}
var standing := 0.0
## What everybody in it has understood from the beginning, see Mind.LESSONS.
var knows: Array = []
## Where they stay when they have no home of their own: short names of places.
var holds: Array = []
## Its people, as far as they exist one by one.
var members: Array[Person] = []
var trusts: Array:
	get: return feels.keys().filter(func(other: String) -> bool: return feels[other] >= FRIENDLY)
var shoots: Array:
	get: return feels.keys().filter(func(other: String) -> bool: return feels[other] <= HOSTILE)


func _init(of: String, data: Dictionary) -> void:
	id = of
	called = data.get("name", of.capitalize())
	wants = data.get("wants", "")
	short = data.get("short", called)
	lore = data.get("lore", "")
	roster = data.get("roster", []).duplicate(true)
	feels = data.get("feels", {}).duplicate()
	standing = data.get("standing", 0.0)
	knows = data.get("knows", []).duplicate()
	holds = data.get("holds", []).duplicate()


func feels_about(other: String) -> float:
	return 1.0 if other == id else float(feels.get(other, feels.get(OTHERS, 0.0)))


func is_hostile_to(other: String) -> bool:
	return feels_about(other) <= HOSTILE


func is_friend_of(other: String) -> bool:
	return feels_about(other) >= FRIENDLY


## Something they did changed that, for good or bad.
func think(other: String, by: float) -> void:
	if other != id:
		feels[other] = clampf(feels_about(other) + by, -1.0, 1.0)


func feel(by: float) -> void:
	standing = clampf(standing + by, -1.0, 1.0)
	for one in members:
		one.memory.trust = clampf(one.memory.trust + by, -1.0, 1.0)
