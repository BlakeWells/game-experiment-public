class_name KnownDeaths
extends RefCounted
## What one person knows of who died, and how (`mind.deaths`). Whoever saw who did it knows that and why, and whoever did it
## themselves does, too. Somebody who only stood near knows what could be heard. A body shows its wounds and nothing else, so what
## they make of those is a guess. What they pass on is what they know, never more. All words are in DeathTalk.
##
## A record: {who, she, how, cause, by, called, side, why, after, place, at}. `how` is one of RANKS. `cause` is one of EventLog.CAUSES,
## one of SIGNS' values for a body, or "" when they have no idea. `by` is who did it ("" for unknown), `called` and `side` what
## that one is called and belongs to. `after` is the wound somebody bled to death from.

## How well they know it. Something better takes the place of something worse.
const RANKS := {"told": 0, "found": 1, "near": 2, "saw": 3, "did": 4}
## What a body shows.
const SIGNS := {
	"mimic": "torn", "convert": "torn", "shot": "wounds", "police": "wounds", "executed": "wounds", "stabbed": "cut", "axe": "cut",
	"shock": "burned", "gas": "whole", "hunger": "whole", "thirst": "whole", "fell": "broken", "console": "whole",
}
## By those a person died, or one of its own that looked like one.
const BY_PEOPLE := ["shot", "police", "executed", "stabbed", "axe"]
const SHOTS := ["shot", "police", "executed"]
## Nobody has to see who did it to understand these.
const PLAIN := ["bled", "hunger", "thirst", "shock", "gas", "fell"]
## Hours after which it is no news any more, for whoever they meet.
const NEWS := 48.0
const MOST := 16

var all := {}
var _who: Person
var _game: Game


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


func of(id: String) -> Dictionary:
	return all.get(id, {})


## The newest first.
func newest() -> Array:
	var list := all.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return list


## They were there. `entry` is what the event log made of it, `by` whoever did it, or null when they did not see that one.
func saw(dead: Person, entry: Dictionary, by: Object, why: String) -> Dictionary:
	var cause: String = entry.get("cause", "unknown")
	var it := _record(dead.id_of(), "saw" if by or cause in PLAIN else "near", dead.place)
	it.she = is_woman(dead)
	if by:
		it.merge({cause = cause, by = Alife.id_of(by), called = _name_of(by), side = side_of(by), why = why, how = "did" if by == _who else "saw"}, true)
	elif _saw_wound(dead, entry):
		it.merge(_saw_wound(dead, entry), true)
	elif cause in PLAIN:
		it.merge({cause = cause, after = SIGNS.get(entry.get("after", ""), "") if cause == "bled" else ""}, true)
	elif cause in SHOTS: # everybody hears that
		it.cause = "shot"
	return _keep(it)


## They came upon the body.
func found(dead: Person, place: String) -> void:
	var it := _record(dead.id_of(), "found", place)
	var died_of: Dictionary = dead.memory.get("died_of", {})
	var cause: String = died_of.get("cause", "")
	it.she = is_woman(dead)
	it.merge(_saw_wound(dead, died_of), true)
	if it.by == "":
		it.cause = SIGNS.get(died_of.get("after", "") if cause == "bled" else cause, "")
	_keep(it)


## They did not see the end of it, but who shot or stabbed them: {} for no, and when it was another wound that killed.
func _saw_wound(dead: Person, died_of: Dictionary) -> Dictionary:
	var hurt: Array = dead.memory.get("hurt_by", [])
	var wound: String = died_of.get("after", "") if died_of.get("cause", "") == "bled" else died_of.get("cause", "")
	if hurt.is_empty() or not hurt[3] in BY_PEOPLE or SIGNS.get(hurt[3]) != SIGNS.get(wound, ""):
		return {}
	var is_mine: bool = hurt[0] == _who.id_of()
	if not is_mine and not _who.mind.opinions.all.any(func(one: Dictionary) -> bool: return one.what == "shot" and one.who == hurt[0] and one.get("whom", "") == dead.id_of()):
		return {}
	return {how = "did" if is_mine else "saw", cause = hurt[3], by = hurt[0], called = hurt[1], side = hurt[2], why = hurt[4]}


## Somebody else says it.
func hears(it: Dictionary) -> void:
	if it.is_empty() or it.who == _who.id_of() or it.get("by", "") == _who.id_of():
		return
	_keep(it.merged({how = "told", was = it.get("was", it.how) if it.how == "told" else it.how}, true))


## What those two did not both know.
func tells(other: KnownDeaths) -> void:
	for it: Dictionary in all.values():
		if _game.traces.now() - it.at < NEWS and may_say(it):
			other.hears(it)


## Residents keep quiet about somebody whom they killed themselves.
func may_say(it: Dictionary) -> bool:
	return it.how != "did" or not is_resident(_who)


static func is_woman(one: Person) -> bool:
	return one.data.get("woman", false) if one is Folk else one is Pilot


static func is_resident(one: Person) -> bool:
	return one is Civilian and not one is Officer


func _record(id: String, how: String, place: String) -> Dictionary:
	return {who = id, she = false, how = how, cause = "", by = "", called = "", side = "", why = "", after = "", place = place, at = _game.traces.now()}


func _keep(it: Dictionary) -> Dictionary:
	var had := of(it.who)
	if had and _worth(had) >= _worth(it):
		return had
	if had: # when it happened they knew before
		it.at = minf(it.at, had.at)
	all[it.who] = it
	while all.size() > MOST:
		all.erase(newest().back().who)
	return it


## Knowing who did it, from anybody, is more than having seen a body.
static func _worth(it: Dictionary) -> int:
	return RANKS[it.how] + (10 if it.by or it.cause in PLAIN else 0)


## "it", "convert", "police", "army", "me" for the survivor, "robber", or "people" for everybody else.
static func side_of(by: Object) -> String:
	if by is Mimic:
		return "it"
	if by is Convert:
		return "convert"
	if by is Survivor:
		return "me"
	if by is Officer:
		return "police"
	if by is Outlaw or by is Civilian and by.is_robber():
		return "robber"
	return "people" if by is Folk else "army"


static func _name_of(by: Object) -> String:
	return by.spoken_name() if by is Folk and not by is Convert else (by.surname() if by is Soldier else "")


static func is_its(it: Dictionary) -> bool:
	return it.get("side", "") in ["it", "convert"]


static func is_by_people(it: Dictionary) -> bool:
	return it.get("cause", "") in BY_PEOPLE and not is_its(it)


func to_save() -> Dictionary:
	return all.duplicate(true)


func from_save(kept: Dictionary) -> void:
	all = kept.duplicate(true)
