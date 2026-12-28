class_name KnownWork
extends RefCounted
## Whose work somebody knows about, so that they do not go and look every time the hammer falls (`mind.work`). They know it when
## they saw that one at it, saw them at that spot a moment before the first blow, or were told by somebody who did. It holds for that spot
## and as long as the noise goes on: after a pause, from anywhere else, or from somebody they never saw there, it is a noise like any other.
## An enemy at work is never nothing.

## Seconds between two sounds of the same work, at most, and seconds since they last saw who stands there.
const PAUSE := 40.0
const JUST_SEEN := 12.0
## So far from the spot it is still the same work.
const NEAR := 220.0
## What nobody takes for work, whoever makes it.
const NEVER := ["shots", "screech", "tears", "yells", "voice", "call"]

## By who works there: {place, x, at}, `at` is when they last heard or saw it, in hours.
var all := {}
var _who: Person
var _game: Game


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


## Whether they know who makes that noise and that it is only work. Call it for every noise that reaches their ears, also while they
## watch: that is how they learn of it. `kind` as in Hearsay.kind_of.
func hears(by: Object, kind: String, place: String, x: float) -> bool:
	if not (by is Survivor or by is Person) or by == _who or is_alarm(by, kind):
		return false
	var id := Alife.id_of(by)
	if not _is_harmless(by, id) or not (_has_seen_there(id, place, x) or _is_same(all.get(id, {}), place, x, _game.traces.now())):
		return false
	all[id] = {place = place, x = x, at = _game.traces.now()}
	return true


## A scream, a shot, somebody who is being hurt: nobody takes that for work, not even from the same spot.
static func is_alarm(by: Object, kind: String) -> bool:
	return kind in NEVER or by is Soldier and by.does in [Soldier.Does.FLINCHES, Soldier.Does.HELD, Soldier.Does.DOWN, Soldier.Does.FALLS]


## Whether a noise that they or somebody else could not place was that work.
func explains(place: String, x: float, at: float) -> bool:
	return all.values().any(func(one: Dictionary) -> bool: return _is_same(one, place, x, at))


## Somebody tells them who is at work where.
func learn_from(other: KnownWork) -> void:
	for id: String in other.all:
		var one: Dictionary = other.all[id]
		var by := _game.alife.who_is(id)
		if id != _who.id_of() and by and one.at > all.get(id, {at = -INF}).at and _is_harmless(by, id):
			all[id] = one.duplicate()


## Hours of it passed at once, and it was to be heard all the time.
func went_on(id: String, place: String, x: float, hours: float) -> void:
	if _is_same(all.get(id, {}), place, x, _game.traces.now() - hours):
		all[id].at = _game.traces.now()


func _is_harmless(by: Object, id: String) -> bool:
	if _who is not Folk and by is Survivor: # the soldiers have to have talked to somebody first
		return _game.squad.outlaw == "" and _who.memory.get("met", false)
	return not _game.alife.is_hostile(_who, by) and _who.mind.opinions.of(id) > Opinions.DISLIKES


func _has_seen_there(id: String, place: String, x: float) -> bool:
	var known := _who.mind.senses.last_known(id)
	return known and known.how in ["saw", "went"] and known.place == place and absf(known.x - x) < NEAR and _seconds(_game.traces.now() - known.at) < JUST_SEEN


func _is_same(one: Dictionary, place: String, x: float, at: float) -> bool:
	return not one.is_empty() and one.place == place and absf(one.x - x) < NEAR and _seconds(absf(at - one.at)) < PAUSE


func _seconds(hours: float) -> float:
	return hours * _game.clock.seconds_per_hour
