class_name ItsSleepers
extends RefCounted
## Where the Mimic takes people to sleep. Nobody tells it: it goes from flat to flat, reads what is in there, and works out the rest.
##
## - Every clue is a sign for one room: a bed that smells of somebody, somebody in there at night, hands on the door, light under it.
## - A person sleeps in one place. Once it has found the bed of somebody, what else that person does somewhere else counts for little,
##   and a newer bed makes the older one count for little.
## - A flat that it searched without finding a sign is ruled out for a while. If it knows of somebody on a floor and not where they
##   sleep, that leaves the other flats there: the fewer are left, the surer it is.
## - A bed without anybody in it is no reason to stay away. It comes back at night.
##
## This is about where people sleep. Who it just now sensed where is in ItsHunt. To mislead it: sleep somewhere else, wipe away tracks, put
## out the light, or take the sheets off a bed (Traces.airs).

## What each kind of sign is worth, from 0 to 1, in how many hours half of that is gone, and its words for the console.
const SIGNS := {
	"asleep": [0.95, 60.0, "found somebody asleep"],
	"bed": [0.85, 48.0, "a bed smells of somebody"],
	"night": [0.5, 36.0, "somebody in there at night"],
	"held": [0.45, 36.0, "the door is held shut"],
	"light": [0.3, 14.0, "light under the door"],
	"day": [0.2, 20.0, "somebody in there by day"],
	"door": [0.2, 20.0, "tracks at the door"],
	"tracks": [0.15, 14.0, "tracks inside"],
}
const BEDS := ["asleep", "bed"]
const NIGHT := [21.0, 7.0]
## What is left of the signs of somebody whose bed it knows to be elsewhere.
const ELSEWHERE := 0.25
## A bed keeps the smell of whoever slept in it for so many hours, and it smells that from so near.
const BED_SMELLS := 48.0
const NEAR := 170.0
const AT_DOOR := 60.0
## A flat without a sign is ruled out for so many hours.
const RULED_OUT := 36.0
## In how many hours it forgets half of it that somebody is about on a floor, and how sure it can be of a room at the most only because the
## others are ruled out.
const ABOUT := 20.0
const LEFT_OVER := 0.7
## Nobody in the bed: it does not look again for so many hours. By day a place to sleep is worth only so much of what it is at night.
const WAITS := 5.0
const BY_DAY := 0.5
const FORGOTTEN := 0.04
## From here on it says that people sleep there.
const SURE := 0.5

## By room, the short name: by person: by kind of sign: the hour. "" is somebody, it does not know who.
var signs := {}
## By room: the hour in which it had looked through it, and whether it found any sign.
var searched := {}
## By person: [floor, hour], where they were about, for those it met outside of flats.
var about := {}
var _news := {}
var _door := ""
## Worked out since the last look: whose bed is where, and by floor [strays, flats that are left].
var _beds := {}
var _floors := {}
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


static func is_night(hour: float) -> bool:
	return Person.is_in(NIGHT, hour)


## No hall, stairs or duct, and not its own nest. Of rooms that are no flats it only believes it once it has found a bed there, see chance().
func _is_room(room: String) -> bool:
	return Building.ROOMS.has(room) and not _game.building.is_hall(Building.place(room)) and not Building.is_duct(Building.place(room)) and not room.begins_with("stairs") and Building.place(room) != _it.nest


func add_sign(where: String, kind: String, who := "", at := INF) -> void:
	var room := Building.home_of(Building.short(where))
	if not _is_room(room) or who.begins_with("convert:") or who == Mind.IT or who != "" and _it._knows_dead(who):
		return
	var theirs: Dictionary = signs.get_or_add(room, {}).get_or_add(who, {})
	theirs[kind] = maxf(theirs.get(kind, -INF), minf(at, _game.traces.now()))
	_thinks_again()


func _thinks_again() -> void:
	_beds.clear()
	_floors.clear()


# --- what it makes of that ----------------------------------------------------------------------------------------------

func _worth(kind: String, at: float) -> float:
	return SIGNS[kind][0] * pow(0.5, maxf(0.0, _game.traces.now() - at) / SIGNS[kind][1])


## Where it takes that person to sleep: the room with the newest bed of theirs, or "".
func bed_of(who: String) -> String:
	if _beds.has(who):
		return _beds[who]
	var best := ""
	var last := -INF
	for room: String in signs:
		for kind: String in BEDS:
			var at: float = signs[room].get(who, {}).get(kind, -INF)
			if at > last and _worth(kind, at) > FORGOTTEN:
				best = room
				last = at
	_beds[who] = best
	return best


## Only what it found there, from 0 to 1.
func _found(room: String) -> float:
	var none := 1.0
	for who: String in signs.get(room, {}):
		if who != "" and _it._knows_dead(who):
			continue
		var bed := bed_of(who) if who != "" else ""
		for kind: String in signs[room][who]:
			none *= 1.0 - _worth(kind, signs[room][who][kind]) * (ELSEWHERE if bed != "" and bed != room else 1.0)
	return 1.0 - none


func _has_bed(room: String) -> bool:
	return signs.get(room, {}).values().any(func(theirs: Dictionary) -> bool: return BEDS.any(func(kind: String) -> bool: return theirs.has(kind)))


func is_ruled_out(room: String) -> bool:
	return searched.has(room) and not searched[room].signs and _game.traces.now() - searched[room].at < RULED_OUT and _found(room) < SIGNS.night[0] * 0.8


## Those about on that floor whose bed it has not found, as many as it takes them to be.
func strays_on(level: int) -> float:
	var sum := 0.0
	var beds := 0
	for who: String in about:
		if about[who][0] == level and not _it._knows_dead(who) and bed_of(who) == "":
			sum += pow(0.5, (_game.traces.now() - about[who][1]) / ABOUT)
	for room: String in signs:
		if _game.building.floor_of(Building.place(room)) == level:
			beds += signs[room].keys().filter(func(who: String) -> bool: return bed_of(who) == room).size()
	return maxf(sum, float(_it.hunt.crowd_on(level) - beds))


## Flats on that floor that could still be it.
func left_on(level: int) -> Array:
	return Building.ROOMS.keys().filter(func(room: String) -> bool:
		var path := Building.place(room)
		return _game.building.floor_of(path) == level and _game.building.is_apartment(room) and path != _it.nest and Flats.exists(path) and not _game.building.is_shut_in(path) and not is_ruled_out(room))


## So sure it is, from 0 to 1, that somebody sleeps in there.
func chance(room: String) -> float:
	if not _is_room(room) or not _game.building.is_apartment(room) and not _has_bed(room):
		return 0.0
	return maxf(_found(room), _left_over(room, _game.building.floor_of(Building.place(room))))


func _left_over(room: String, level: int) -> float:
	if is_ruled_out(room):
		return 0.0
	if not _floors.has(level):
		_floors[level] = [strays_on(level), left_on(level)]
	var left: Array = _floors[level][1]
	return minf(LEFT_OVER, _floors[level][0] / left.size()) if room in left else 0.0


## How much it wants to go there now. At night people are in their beds.
func worth(room: String) -> float:
	if searched.has(room) and _game.traces.now() - searched[room].at < WAITS:
		return 0.0
	return chance(room) * (1.0 if is_night(_game.clock.hour) or _it.hunt.is_desperate() else BY_DAY)


## The surest first: [chance, room].
func places() -> Array:
	var all := []
	for room: String in Building.ROOMS:
		if signs.has(room) or _game.building.is_apartment(room) and absi(_game.building.floor_of(Building.place(room)) - _it.lives_on) <= Mimic.JUMPS + 1:
			var how_sure := chance(room)
			if how_sure >= FORGOTTEN:
				all.append([how_sure, room])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return all


func ruled_out() -> Array:
	return searched.keys().filter(is_ruled_out)


## What speaks most for that room, in words, for the console. "" when nothing was found there and only the others are ruled out.
func why(room: String) -> String:
	var all := []
	for who: String in signs.get(room, {}):
		if who != "" and _it._knows_dead(who):
			continue
		for kind: String in signs[room][who]:
			all.append([_worth(kind, signs[room][who][kind]) * (ELSEWHERE if who != "" and not bed_of(who) in ["", room] else 1.0), SIGNS[kind][2]])
	all = all.filter(func(one: Array) -> bool: return one[0] >= FORGOTTEN)
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var words := []
	for one: Array in all:
		if not one[1] in words and words.size() < 2:
			words.append(one[1])
	return ", ".join(words)


## Which flat of a floor it looks through next, when it has nothing better to do: where somebody is likely, or else the
## one it knows least about.
func to_check(rooms: Array) -> Array:
	var order := rooms.filter(func(room: String) -> bool: return not is_ruled_out(room)).map(func(room: String) -> Array:
		var since: float = _game.traces.now() - searched[room].at if searched.has(room) else INF
		return [worth(room) + (0.15 if since == INF else 0.0) + randf_range(0.0, 0.1), room])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return order.map(func(one: Array) -> String: return one[1])


# --- clues ------------------------------------------------------------------------------------------------------------------

## Twice a second: what it sensed, what lies near it, and the door that it comes by.
func mind() -> void:
	var now := _game.traces.now()
	_thinks_again()
	for who: String in _it.senses.knows:
		var known: Dictionary = _it.senses.knows[who]
		if known.place == "" or known.at <= _news.get(who, -INF):
			continue
		_news[who] = known.at
		if who.begins_with("convert:") or who == Mind.IT or not _game.building.knows(known.place):
			continue
		var room := Building.home_of(Building.short(known.place))
		if _is_room(room):
			var one := _game.alife.who_is(who) if _it.senses.has(who) else null
			var asleep: bool = one is Soldier and one.does == Soldier.Does.SLEEPS and one.place == known.place
			add_sign(room, "asleep" if asleep else ("night" if is_night(fposmod(known.at, 24.0)) else "day"), _id(who), known.at)
		else:
			_is_about(_id(who), known.place, known.at)
	if _it.state == Mimic.State.SLEEP or _it.is_stunned():
		return
	if _it.place != Mimic.APARTMENT and _is_room(Building.home_of(Building.short(_it.place))):
		_reads_room(now)
	elif _game.building.is_hall(_it.place):
		_reads_door()


## Whoever it only heard is somebody, nobody in particular.
static func _id(who: String) -> String:
	return "" if who in [Alife.SOMEBODY, Alife.SHOTS] else who


func _is_about(who: String, where: String, at: float) -> void:
	if who != "" and not Building.is_duct(where) and at > about.get(who, [0, -INF])[1]:
		about[who] = [_game.building.floor_of(where), at]


## Beds and tracks within reach of its nose.
func _reads_room(now: float) -> void:
	for who: String in _game.traces.beds.get(_it.place, {}):
		var bed: Dictionary = _game.traces.beds[_it.place][who]
		if now - bed.at < BED_SMELLS and absf(bed.x - _it.x) < NEAR and not _game.building.is_barred(_it.place, _it.x, bed.x):
			add_sign(_it.place, "bed", who, bed.at)
	_reads_marks(_it.place, _it.x, NEAR, _it.place, "tracks")


## Tracks in front of a door. Whose they are it knows, and that they are about on this floor.
func _reads_door() -> void:
	var at := []
	for way: Array in _game.building.ways(_it.place):
		if way[3] == Building.Way.DOOR and absf(way[1] - _it.x) < AT_DOOR / 2.0:
			at = way
	if at.is_empty():
		_door = ""
	elif _door != at[0]:
		_door = at[0]
		_reads_marks(_it.place, at[1], AT_DOOR, at[0], "door")


func _reads_marks(where: String, x: float, reach: float, room: String, kind: String) -> void:
	for mark: Dictionary in _game.traces.in_place(where):
		if absf(mark.x - x) < reach and _game.traces.smell(mark) > Traces.FAINT:
			add_sign(room, kind, Traces.whose(mark), mark.at)
			_is_about(Traces.whose(mark), where, mark.at)


## It has been all through a room. What it smelled in there stays, and who is not in bed now will be later.
func looked_through(room: String) -> void:
	searched[room] = {at = _game.traces.now(), signs = _found(room) >= SIGNS.day[0]}
	_thinks_again()


func looked_into(room: String) -> void:
	searched[room] = {at = _game.traces.now(), signs = true}
	_thinks_again()


# --- saving --------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	for room: String in signs.keys():
		for who: String in signs[room].keys():
			for kind: String in signs[room][who].keys():
				if _worth(kind, signs[room][who][kind]) < 0.01:
					signs[room][who].erase(kind)
			if signs[room][who].is_empty():
				signs[room].erase(who)
		if signs[room].is_empty():
			signs.erase(room)
	return {signs = signs.duplicate(true), searched = searched.duplicate(true), about = about.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	signs = kept.get("signs", {}).duplicate(true)
	searched = kept.get("searched", {}).duplicate(true)
	about = kept.get("about", {}).duplicate(true)
	_news = {}
	_thinks_again()
