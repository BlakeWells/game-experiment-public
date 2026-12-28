class_name ItsCalls
extends RefCounted
## The Mimic and the intercoms. It learns to use them from hearing them ring and speak. Then it goes to the one in its nest a few
## times a day and tries room after room. It cannot know who is where: what it gets is a room in which somebody picked up,
## and there it goes, see ItsVisit. Where the floor of its nest has no power it uses one in another room with an open door, as near as it
## gets. Where no floor around has power it cannot call anybody.

## So many rings or voices it has to hear until it knows how. From this day on it finds out by itself, at the latest on that one.
const HEARS := 6
const FINDS_OUT := Vector2i(3, 5)
## Game hours between two times that it calls, how many rooms it tries, how many floors away, and hours until it tries one again.
const EVERY := Vector2(4.0, 8.0)
const TRIES := 4
const FAR := 2
const AGAIN := 20.0
## How much likelier than any other room it calls the one where the survivor lives, once it is sure of that, and rooms on
## whose tracks it has been.
const WANTS_HOME := 4.0
const WANTS_WARM := 2.0
## How long it waits until it looks for a line again when there was none.
const NO_LINE := 1.0
const WALKS := 52.0
const CALM := [Mimic.State.ROAM, Mimic.State.LISTEN]

var heard := 0
## It has heard the soldiers speak through one.
var knows_navy := false
## How often the survivor has picked up when it called, or was given away to it.
var answered := 0
var visit: ItsVisit
var radio: ItsRadio
var next_at := 0.0
## Room: when it called there last.
var called := {}
var _asked_on := 0
## From the console: the rooms that it calls next.
var only := []
## Where it stands and calls: [place, x].
var _at := []
var _began := false
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game
	visit = ItsVisit.new(it, game)
	radio = ItsRadio.new(it, game)


func knows_how() -> bool:
	return _it.has_ability("calls")


func learn() -> void:
	if not knows_how():
		_it.abilities["calls"] = _game.clock.day
		next_at = _game.traces.now() + randf_range(0.5, EVERY.x)


## One rings somewhere, or somebody speaks through it.
func hears_line(where: String, at_x: float, navy := false) -> void:
	if _it.state in [Mimic.State.AWAY, Mimic.State.SLEEP]:
		return
	if where != _it.place and _game.building.carry(where, at_x, 0.6, _it.place, _it.x, Mimic.EARS)[0] <= 0.0:
		return
	heard += 1
	knows_navy = knows_navy or navy
	if heard >= HEARS:
		learn()


func mind(delta: float) -> void:
	visit.mind()
	radio.mind(delta)
	if not knows_how():
		if _game.clock.day != _asked_on:
			_asked_on = _game.clock.day
			if _asked_on >= FINDS_OUT.x and (_asked_on >= FINDS_OUT.y or randf() < 0.4):
				learn()
		return
	if _it.state != Mimic.State.CALL:
		_began = false
	if _game.traces.now() < next_at or not _it.state in CALM or visit.is_on or _it.sure > 0.0 or _it.roused > 0.3 or _it.is_hurt() or _it.habit() != "" or _it._after_men or _it._lured or _it._beaten:
		return
	if not begin():
		next_at = _game.traces.now() + NO_LINE


## Off to the intercom, or false when there is none that it can use.
func begin() -> bool:
	if _it._unfinished: # a body that it was dragging
		return false
	for where: String in [_it.nest, _it.place] + _open_rooms():
		if not _game.building.knows(where) or not _game.room_calls.can_ring(where):
			continue
		var intercom := RoomCalls.intercom_in(_game.place_called(where))
		if intercom == null or intercom.broken or where != _it.place and _it._route(_it.place, _it.x, where, intercom.position.x).is_empty():
			continue
		_at = [where, intercom.position.x]
		_began = false
		_it.state = Mimic.State.CALL
		return true
	return false


## The survivor slept until then. By now it stands at the intercom and calls that room first. False when it has no line.
func call_at_once(room: String) -> bool:
	if _it.state == Mimic.State.AWAY or _it.is_hurt() or visit.is_on or not begin():
		return false
	_it.place = _at[0]
	_it.x = _at[1]
	_it._floor = _game.building.floor_of(_it.place)
	only = [room]
	return true


## Rooms where it can go in, those on the floor it is on first. The survivor's is never one of them.
func _open_rooms() -> Array:
	var on := _game.building.floor_of(_it.place)
	var some := RoomCalls.rooms().map(Building.place).filter(func(path: String) -> bool:
		return path != Mimic.APARTMENT and absi(_game.building.floor_of(path) - _it.lives_on) <= FAR and _it._is_unlocked(path))
	some.shuffle()
	var here := some.filter(func(path: String) -> bool: return _game.building.floor_of(path) == on)
	return here + some.filter(func(path: String) -> bool: return not path in here)


func is_calling() -> bool:
	return _it.state == Mimic.State.CALL and _began and _it.place == _at[0]


func do(delta: float) -> void:
	if _at.is_empty():
		_it._next_walk()
		return
	if not _began:
		_it._play("walk")
		if not _it._move(_at[1], _at[0], WALKS, delta) or _it.state != Mimic.State.CALL:
			return
		if _it.place != _at[0]:
			next_at = _game.traces.now() + NO_LINE
			_it._next_walk()
			return
		_began = true
		next_at = _game.traces.now() + randf_range(EVERY.x, EVERY.y)
		_game.room_calls.call_round(_it, _at[0], only if only else pick_rooms())
		only = []
	_it._play("listen")
	if not _game.room_calls.is_going_round(_it):
		_it._next_walk()


## Whom it calls this time.
func pick_rooms() -> Array:
	var now := _game.traces.now()
	var can := RoomCalls.rooms().filter(func(room: String) -> bool:
		return Building.is_apartment(room) and Building.place(room) != _it.nest and absi(_game.building.floor_of(Building.place(room)) - _it.lives_on) <= FAR and now - called.get(room, -INF) > AGAIN)
	var some := []
	while can and some.size() < TRIES:
		var weights: Array = can.map(_wants)
		var left: float = randf() * weights.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
		var which := 0
		while which < can.size() - 1 and left > weights[which]:
			left -= weights[which]
			which += 1
		some.append(can.pop_at(which))
	return some


func _wants(room: String) -> float:
	var path := Building.place(room)
	return 1.0 + WANTS_WARM * clampf(_it.heat.get(path, 0.0), 0.0, 1.0) + (WANTS_HOME * _it.home_known if path == Mimic.APARTMENT else 0.0)


func nobody_there(where: String) -> void:
	called[RoomCalls.room_of(where)] = _game.traces.now()


## Somebody is in that room. It goes there.
func picked_up(where: String, at_x: float, who: String) -> void:
	called[RoomCalls.room_of(where)] = _game.traces.now()
	if _it.state in [Mimic.State.AWAY, Mimic.State.GRAB] or visit.is_on and who != "player":
		return
	if who == "player":
		answered += 1
		if where == Mimic.APARTMENT:
			_it._learn_home()
	_it.senses.be_told(who, where, at_x)
	visit.begin(Building.place(RoomCalls.room_of(where)), who == "player" and answered >= 2 or _it.has_learned("closets"))


func to_save() -> Dictionary:
	return {heard = heard, knows_navy = knows_navy, answered = answered, next_at = next_at, called = called.duplicate(), asked_on = _asked_on, visit = visit.to_save(), radio = radio.to_save()}


func from_save(kept: Dictionary) -> void:
	heard = kept.get("heard", 0)
	knows_navy = kept.get("knows_navy", false)
	answered = kept.get("answered", 0)
	next_at = kept.get("next_at", 0.0)
	called = kept.get("called", {}).duplicate()
	_asked_on = kept.get("asked_on", 0)
	visit.from_save(kept.get("visit", {}))
	radio.from_save(kept.get("radio", {}))
