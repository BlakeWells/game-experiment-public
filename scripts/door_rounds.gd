class_name DoorRounds
extends RefCounted
## Which doors of a floor the police have checked, for all of them (`game.alife.door_rounds`): they tell each other over the
## radio. Before they go for the part for their radio they secure where they live: every door on floor 20, then the furniture on
## the stairs, then every door on floor 21, and only then up. How they do it is in DeedsOfRounds. Whoever wants a floor checked
## once more, for whatever reason, calls `again`.

## The floors that they check by themselves before they go farther up, in this order.
const FIRST := [20, 21]
## After so many hours they go on without the doors that they could not get to.
const PUTS_OFF := 24.0
## They go to the same door so many times before they write it off.
const TRIES := 3

## What they know of each door: {room: {at, what}}. `what` is "empty", "lives", "locked" or "no way".
var checked := {}
var _tried := {}
## The hour at which they could have begun with each floor.
var _since := {}
## Floors to go through once more, the next one first.
var _asked := []
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Every door that opens to the halls of a floor, but for their own.
static func doors(number: int) -> Array:
	return Building.ROOMS.keys().filter(func(room: String) -> bool:
		return Building.ROOMS[room][1] in Building.HALLS.get(number, []) and room != Police.post() and Flats.exists(Building.place(room)))


func left(number: int) -> Array:
	return doors(number).filter(func(room: String) -> bool: return not checked.has(room))


func is_secure(number: int) -> bool:
	return left(number).is_empty()


## All of its doors once more.
func again(number: int) -> void:
	for room: String in doors(number):
		checked.erase(room)
		_tried.erase(room)
	_since.erase(number)
	if not number in _asked:
		_asked.append(number)


## The floor that they have to go through now, or 0.
func floor_now(duty: Duty) -> int:
	if duty.post_floor() != Police.FLOOR or duty.engine_comes_first():
		return 0
	_asked = _asked.filter(func(number: int) -> bool: return not is_secure(number))
	for number: int in _asked + FIRST:
		if not is_secure(number) and (number == duty.post_floor() or not duty.is_cut_off() and (number in _asked or _game.alife.police_radio.is_to_be_fetched())):
			return number
	return 0


## Whether everything that takes them farther than this floor waits for its doors.
func holds_up(duty: Duty, number: int) -> bool:
	if duty.post_floor() != Police.FLOOR or is_secure(number):
		return false
	return _game.traces.now() - _since.get_or_add(number, _game.traces.now()) < PUTS_OFF


## They set out for it. After too many times without getting there it counts as one that nobody gets to.
func tries(room: String) -> void:
	_tried[room] = _tried.get(room, 0) + 1
	if _tried[room] > TRIES:
		note(room, "no way")


func note(room: String, what: String) -> void:
	checked[room] = {at = _game.traces.now(), what = what}
	var number: int = _game.building.floor_of(Building.place(Building.ROOMS[room][1]))
	if is_secure(number):
		_game.event_log.note("police", "The police have checked every door on floor %d" % number, Building.place(Building.ROOMS[room][1]))


## "Checking floor 21, 5 of 9 doors"
func words(number: int) -> String:
	var all := doors(number).size()
	return "Checking floor %d, %d of %d doors" % [number, all - left(number).size(), all]


func to_save() -> Dictionary:
	return {checked = checked.duplicate(true), tried = _tried.duplicate(), since = _since.duplicate(), asked = _asked.duplicate()}


func from_save(kept: Dictionary) -> void:
	checked = kept.get("checked", {}).duplicate(true)
	_tried = kept.get("tried", {}).duplicate()
	_since = kept.get("since", {}).duplicate()
	_asked = kept.get("asked", []).duplicate()
