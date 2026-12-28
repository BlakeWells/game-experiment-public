class_name KeepOut
extends RefCounted
## Where somebody was told to stay away from, by whom, and until when: a whole floor or a single place, with every room
## behind it. Every Mind has one (`mind.keep_out`). It does not matter who said it, the survivor or another resident.
##
## Whoever stands in such a place leaves (DeedsOfLeaving), and wants nothing there any more: no food, no home, no look around,
## see Band._can_reach. The floor on which the monster sleeps is such a place as well, see HiveNews. They only walk through when there is no other way. It ends with time, or when they starve.

## Hours in which they keep to it, however hungry they are.
const FIRM := 12.0
## So much longer, in pixels, seems a way through there.
const DREADS := 4000.0
## Hours after which they give a place with bad air another try.
const GAS_KEEPS := 24.0

## [{floor, place, by, until, since}]. `floor` is 0 for a single place, `place` is "" for a floor.
var all: Array = []
## Where they breathed bad air, or were told of it: {place: [level, hour]}, see Breathing.
var gas := {}
var _who: Person
var _game: Game


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


func stay_off_floor(number: int, by: String, hours: float) -> void:
	_add(number, "", by, hours)


## The flat is meant when it is one of its rooms.
func stay_out_of(place: String, by: String, hours: float) -> void:
	_add(0, _whole(place), by, hours)


func _add(number: int, place: String, by: String, hours: float) -> void:
	var now := _game.traces.now()
	all = all.filter(func(one: Dictionary) -> bool: return one.until > now and (one.floor != number or one.place != place))
	all.append({floor = number, place = place, by = by, since = now, until = now + hours})


## Somebody who has a say there lets them in.
func lets_into(place: String) -> void:
	var number := _game.building.floor_of(place)
	all = all.filter(func(one: Dictionary) -> bool: return one.place != _whole(place) if one.floor == 0 else one.floor != number)


## Whether they keep away from there now. Whoever `dares` only minds what others told them, not what sleeps on that floor.
func bars(place: String, dares := false) -> bool:
	if place == "":
		return false
	if not dares and _who.mind != null and _who.mind.hive.shuns(place):
		return true
	if chokes_in(place) or chokes_in(_whole(place)):
		return true
	if all.is_empty():
		return false
	var now := _game.traces.now()
	return all.any(func(one: Dictionary) -> bool:
		return now < one.until and (now - one.since < FIRM or not _starves()) and (one.place == _whole(place) if one.floor == 0 else one.floor == _game.building.floor_of(place) and not Building.is_outside(place)))


## For Walking.find: what is better walked round.
func avoids() -> Dictionary:
	var dear := {}
	if all or _who.mind.hive.knows():
		for ring: Array in Building.HALLS.values():
			for hall: String in ring:
				if bars(Building.place(hall)):
					dear[Building.place(hall)] = DREADS
	for place: String in gas:
		if chokes_in(place):
			dear[place] = DREADS * (gas[place][0] - takes())
	return dear


# --- bad air ---------------------------------------------------------------------------------------------------------------

## They stand in it, or notice that it is gone. True when it is worse than they knew.
func smells(place: String, level: int) -> bool:
	var knew: int = gas[place][0] if gas.has(place) and _game.traces.now() - gas[place][1] < GAS_KEEPS else 0
	if level == 0:
		gas.erase(place)
	else:
		gas[place] = [level, _game.traces.now()]
	return level > knew


## The worst level that they can stay in with what is over their mouth. A cloth for that is found everywhere.
func takes() -> int:
	var mask: String = _who.mask()
	return 3 if ToxicAir.keeps_out(mask, 3) > 0.8 else (2 if ToxicAir.keeps_out(mask, 2) > 0.8 else 1)


## Whether the air there is too bad for them, as far as they know.
func chokes_in(place: String) -> bool:
	return gas.has(place) and gas[place][0] > 1 and gas[place][0] > takes() and _game.traces.now() - gas[place][1] < GAS_KEEPS


## What somebody else knows about it, where that is newer.
func hears_of_gas(other: KeepOut) -> void:
	for place: String in other.gas:
		if not gas.has(place) or gas[place][1] < other.gas[place][1]:
			gas[place] = other.gas[place].duplicate()


static func _whole(place: String) -> String:
	return Building.place(Building.home_of(Building.short(place)))


func _starves() -> bool:
	var levels := _who.needs.levels
	return levels.food < 0.2 and _who.kit.get("rations", 0) == 0 or levels.water < 0.2 and _who.kit.get("water", 0) == 0


func to_save() -> Array:
	return all.duplicate(true)


func from_save(kept: Array) -> void:
	all = kept.duplicate(true)
