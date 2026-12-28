class_name RoomCalls
extends Node
## Calls from room to room over the intercoms. The survivor picks a room on a CallPanel, residents try a few rooms in the
## hope that somebody is there, and so does the Mimic once it has learned how, see ItsCalls. An intercom only rings where its
## floor has power, is whole and turned on. Whoever picks up tells whoever called that there is somebody in that room.
## A ring is a sudden sound in the room that is called, so it can also be used to draw something there.

## Seconds between two rings, and how long somebody lets it ring. How loud: see Intercom.
const EVERY := 3.0
const RINGS_FOR := 15.0
## Whom a ring has woken stays up for so many game hours. The soldiers wake the survivor only once in so many.
const UP_FOR := 0.25
const LETS_SLEEP := 8.0
const LEAST := 0.1
## How likely somebody at home picks up, calm and afraid, and after how many seconds.
const PICKS_UP := Vector2(0.8, 0.3)
const TAKES := Vector2(3.5, 10.0)
## How often a resident who is awake at home calls around, in game hours, during which hours of the day, how many rooms one
## after the other, and how much likelier it is that they try the one of somebody they like.
const CALLS_EVERY := Vector2(9.0, 26.0)
const CALLS_AT := Vector2(9.0, 22.0)
const TRIES := 3
const TRIES_FRIEND := 0.5
const THINKS_EVERY := 1.0
## The share of the rooms whose intercom is burnt through at the start.
const BROKEN := 0.25
## What somebody is afraid of afterwards who has picked up and heard that thing.
const SHAKES := 0.4


class Call extends RefCounted:
	## Who calls: the survivor, somebody of the building, or the Mimic.
	var by: Object
	## Paths of the two rooms.
	var from := ""
	var to := ""
	var left := RINGS_FOR
	var next_ring := 0.0
	var rings := 0
	## Who will pick up, and in how many seconds. Null when nobody does.
	var who: Object
	var picks_in := INF
	var is_over := false
	var at: Intercom


var going: Array[Call] = []
## Everybody who calls one room after the other: who -> rooms that are still to be called.
var _rounds := {}
## When each resident calls again, by id, in hours since the first day.
var next_at := {}
var _think := 0.0
var _army_woke_at := -INF
## After a call that did not come about, so that a night is not cut into pieces.
var _no_wake_until := -INF
var _game: Game


func setup(game: Game) -> void:
	_game = game


## The room somebody is in, also when they are upstairs or in its closet.
static func room_of(path: String) -> String:
	return Building.home_of(Building.short(path))


## Every room with an intercom, by its key in Building.ROOMS.
static func rooms(floor_number := 0) -> Array:
	return Building.ROOMS.keys().filter(func(room: String) -> bool:
		return not room in ["storage_24", "mailroom_20", "security_26"] and not room.begins_with("machine_") and (floor_number == 0 or Building.ROOMS[room][1] in Building.HALLS.get(floor_number, [])))


static func number_of(room: String) -> String:
	return Building.ROOMS[room][0] if Building.ROOMS.has(room) else ""


static func intercom_in(level: Level) -> Intercom:
	for node in level.get_children():
		if node is Intercom and node.name != "DoorIntercom" and not node.is_queued_for_deletion():
			return node
	return null


## Whether it does not work there until somebody repairs it, always the same for a room of the same building. At home it never does.
static func is_broken_in(room: String) -> bool:
	if room == VanceFamily.HOME:
		return absi(hash([Flats.seed_now, "intercom", room])) % 100 < VanceFamily.BROKEN * 100.0
	return room == Flats.HOME or absi(("intercom " + room).hash()) % 100 < BROKEN * 100.0


## Whether it would ring there. A place that nobody has loaded yet is taken to be as it was built.
func can_ring(path: String) -> bool:
	if _game.is_loaded(path) or path == _game.level.scene_file_path:
		var intercom := intercom_in(_game.place_called(path))
		return intercom != null and intercom.can_speak(_game)
	return not is_broken_in(Building.short(path)) and (_game.building.has_line(path) or Intercom.is_fed(_game))


## Begins to ring there. Null when the line is dead or somebody else is on it.
func start(by: Object, from: String, to: String) -> Call:
	if by == _game.survivor:
		_game.place_called(to)
	if not can_ring(to) or going.any(func(other: Call) -> bool: return other.to == to or other.from == to):
		return null
	var call := Call.new()
	call.by = by
	call.from = from
	call.to = to
	call.who = _who_picks_up(call)
	if call.who:
		call.picks_in = randf_range(TAKES.x, TAKES.y)
	going.append(call)
	return call


func stop(call: Call) -> void:
	call.is_over = true
	going.erase(call)
	if is_instance_valid(call.at):
		call.at.stop_ringing()


func rings_here() -> bool:
	return going.any(func(call: Call) -> bool: return is_instance_valid(call.at) and call.to == _game.level.scene_file_path)


## Somebody who is in there, able to, and in the mood. The Mimic too: whoever calls the room it is in gets it on the line.
func _who_picks_up(call: Call) -> Object:
	var room := room_of(call.to)
	var mimic := _game.mimic
	if call.by != mimic and mimic.state in [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.SEARCH, Mimic.State.CALL] and room_of(mimic.place) == room:
		return mimic
	for one: Convert in _game.converts.alive():
		if one.is_awake() and one.is_out() and room_of(one.place) == room and one.does in [Convert.Does.ROAMS, Convert.Does.STAYS]:
			return one if call.by != mimic else null # those two know each other
	for one: Folk in _game.alife.alive():
		if room_of(one.place) == room and one != call.by and can_talk(one) and not one.mind.knows_that("calls"):
			return one if randf() < (PICKS_UP.y if one.mind.is_afraid() else PICKS_UP.x) else null
	return null


static func can_talk(one: Folk) -> bool:
	return one.is_out() and one.is_fit() and not one.is_in_fight() and one.does != Soldier.Does.SLEEPS and not one.is_talking()


func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	for call: Call in going.duplicate():
		_mind(call, delta)
	_game.sightings.update(delta)
	_think -= delta
	if _think <= 0.0:
		_think = THINKS_EVERY
		_let_residents_call()


func _mind(call: Call, delta: float) -> void:
	call.left -= delta
	call.next_ring -= delta
	call.picks_in -= delta
	if not _is_at_it(call) or not can_ring(call.to):
		_give_up(call, false)
		return
	if call.next_ring <= 0.0:
		_ring(call)
	if call.picks_in <= 0.0:
		_pick_up(call)
	elif call.left <= 0.0:
		_give_up(call)


## Whoever calls is still there and still wants to.
func _is_at_it(call: Call) -> bool:
	if call.by == _game.survivor:
		return _game.level.scene_file_path == call.from
	if not is_instance_valid(call.by):
		return false
	if call.by is Mimic:
		return call.by.calls.is_calling()
	if call.by is Important:
		return call.by.stays_on_line()
	return call.by.place == call.from and can_talk(call.by)


func _ring(call: Call) -> void:
	# Its own rings come unevenly.
	call.next_ring = EVERY * (randf_range(0.45, 1.5) if call.by is Mimic else 1.0)
	call.rings += 1
	var x: float = _game.building.width(call.to) / 2.0
	var volume := 2
	if _game.is_loaded(call.to):
		call.at = intercom_in(_game.place_called(call.to))
		if call.at.call_now == null or call.rings > 1:
			call.at.ring(VoiceCall.new(call.by is Mimic, _answered.bind(call)), EVERY * 1.6 + 1.0)
		x = call.at.position.x
		volume = call.at.volume
	if not call.by is Mimic:
		_game.mimic.calls.hears_line(call.to, x)
	Intercom.ring_out(_game, call.to, x, volume, call.by is Mimic)


## Nobody is there, or nobody dares to.
func _give_up(call: Call, goes_on := true) -> void:
	stop(call)
	if call.by is Mimic:
		call.by.calls.nobody_there(call.to)
	elif call.by is Important:
		call.by.nobody_there()
	if goes_on:
		_go_on(call.by, call.from)
	else:
		_rounds.erase(call.by)


# --- one room after the other ----------------------------------------------------------------------------------------------

func call_round(by: Object, from: String, some_rooms: Array) -> void:
	_rounds[by] = some_rooms.duplicate()
	_go_on(by, from)


func is_going_round(by: Object) -> bool:
	return _rounds.has(by)


func _go_on(by: Object, from: String) -> void:
	while _rounds.has(by) and _rounds[by]:
		if start(by, from, Building.place(_rounds[by].pop_front())):
			return
	_rounds.erase(by)


## At home, able to and not afraid of it.
func _can_call(one: Civilian) -> bool:
	var living := one.living()
	return living != null and living.home_path() == one.place and can_talk(one) and not one.mind.is_afraid() and not one.mind.knows_that("calls") and can_ring(one.place)


func _let_residents_call() -> void:
	var now := _game.traces.now()
	for one: Folk in _game.alife.alive():
		if not one is Civilian:
			continue
		var id := one.id_of()
		if not next_at.has(id):
			next_at[id] = now + randf_range(1.0, CALLS_EVERY.y)
		if now < next_at[id] or not Person.is_in([CALLS_AT.x, CALLS_AT.y], _game.clock.hour) or is_going_round(one):
			continue
		if one.is_shown() and one.is_chatting() or not _can_call(one):
			continue
		next_at[id] = now + randf_range(CALLS_EVERY.x, CALLS_EVERY.y)
		var some := rooms().filter(func(room: String) -> bool: return Building.is_apartment(room) and room != room_of(one.place))
		some.shuffle()
		some = some.slice(0, TRIES)
		if one.memory.get("met", false) and one.memory.get("knows_room", "") in rooms() and one.mind.opinions.of("player") > 0.0 and randf() < TRIES_FRIEND:
			some.push_front(one.memory.knows_room) # because they were told
		call_round(one, one.place, some)


# --- it wakes whoever sleeps ------------------------------------------------------------------------------------------------

## Everybody asleep who hears that gets up, and stays up for a while.
func wake_people(where: String, at_x: float, loud: float) -> void:
	for one: Folk in _game.alife.alive():
		if one.does == Soldier.Does.SLEEPS and one.mind.senses.hears(where, at_x, loud, true):
			one.wake(UP_FOR)
	if _game.squad.is_out():
		for man: Soldier in _game.squad.men + [_game.squad.pilot]:
			if man.is_out() and man.does == Soldier.Does.SLEEPS and _game.squad.senses.hears(man, where, at_x, loud):
				man.wake(UP_FOR)


## The next call that would wake the survivor here within so many hours: {after: in how many, by: who calls}, or {}. Whom somebody
## tries is up to chance, as when the survivor is awake.
func next_that_wakes(hours: float) -> Dictionary:
	var now := _game.traces.now()
	var intercom := VoiceCall.near(_game)
	if intercom == null or now < _no_wake_until:
		return {}
	if Intercom.RINGS[intercom.volume] - absf(intercom.global_position.x - _game.survivor.world_x) / Building.CARRIES < _game.mimic.senses.wakes:
		return {}
	var first := {}
	var after := hours
	var army := _game.factions.event("sealed_door") as SealedDoorEvent
	if army.calls_in() < after and now - _army_woke_at > LETS_SLEEP:
		after = maxf(army.calls_in(), LEAST)
		first = {after = after, by = army}
	var room := Building.short(_game.level.scene_file_path)
	if not Building.is_apartment(room):
		return first
	var its := _game.mimic.calls
	var its_after := maxf(its.next_at - now, LEAST)
	if its_after < after and its.knows_how() and _game.mimic.state != Mimic.State.AWAY and room in its.pick_rooms():
		after = its_after
		first = {after = after, by = _game.mimic}
	var flats := rooms().filter(Building.is_apartment).size()
	for one: Folk in _game.alife.alive():
		if not one is Civilian or not next_at.has(one.id_of()):
			continue
		var its_turn := maxf(next_at[one.id_of()] - now, LEAST)
		var is_friend: bool = one.memory.get("met", false) and one.memory.get("knows_room", "") == room and one.mind.opinions.of("player") > 0.0
		if its_turn < after and Person.is_in([CALLS_AT.x, CALLS_AT.y], fposmod(_game.clock.hour + its_turn, 24.0)) and _can_be_home(one) and randf() < (TRIES_FRIEND if is_friend else float(TRIES) / flats):
			after = its_turn
			first = {after = after, by = one}
	return first


func _can_be_home(one: Civilian) -> bool:
	return one.living() != null and one.living().home_path() != _game.level.scene_file_path and one.is_fit() and not one.mind.knows_that("calls")


## The hours until then have passed, and now it rings. False when nobody can call any more: then the sleep goes on.
func ring_for_sleeper(next: Dictionary) -> bool:
	var room := Building.short(_game.level.scene_file_path)
	var rings := false
	if not is_instance_valid(next.by) or VoiceCall.near(_game) == null:
		rings = false
	elif next.by is SealedDoorEvent:
		rings = next.by.call_now()
		if rings:
			_army_woke_at = _game.traces.now()
	elif next.by is Mimic:
		rings = next.by.calls.call_at_once(room)
	elif next.by is Civilian and _can_call(next.by):
		next_at[next.by.id_of()] = _game.traces.now() + randf_range(CALLS_EVERY.x, CALLS_EVERY.y)
		call_round(next.by, next.by.place, [room])
		rings = is_going_round(next.by)
	if not rings:
		_no_wake_until = _game.traces.now() + LETS_SLEEP
	return rings


# --- somebody picks up ----------------------------------------------------------------------------------------------------------

## The survivor, by the button.
func _answered(at: Intercom, call: Call) -> void:
	if call.is_over:
		return
	stop(call)
	_rounds.erase(call.by)
	if call.by is Important:
		call.by.survivor_picks_up(at)
		return
	if call.by is Mimic: # it only wanted to know that somebody is there
		call.by.calls.picked_up(call.to, at.position.x, "player")
		_game.findings.picked_up(call.to)
	CallTalk.new(_game, call.by, room_of(call.from), true).open(at)


func _pick_up(call: Call) -> void:
	var who := call.who
	if not is_instance_valid(who) or room_of(who.place) != room_of(call.to) or who is Folk and not can_talk(who):
		call.picks_in = INF
		return
	stop(call)
	_rounds.erase(call.by)
	if who is Mimic:
		who.calls.hears_line(call.to, who.x)
	if call.by is Important:
		call.by.picked_up(who)
		return
	if call.by == _game.survivor:
		CallPanel.picked_up(_game, who, room_of(call.to))
		return
	if who is Folk:
		who.say(CallTalk.HELLO.pick_random(), "", 0.0)
	if call.by is Mimic:
		call.by.calls.picked_up(call.to, who.x, who.id_of())
		who.mind.be_scared(call.to, SHAKES)
		if who.mind.nerve() > 0.5: # whoever keeps their head understands
			who.mind.learn("calls", 1.0)
	elif call.by is Folk:
		if who is Folk:
			call.by.say(CallTalk.CALLS.pick_random() % number_of(room_of(call.from)), "", 0.0)
			call.by.mind.talk_with(who.mind)
			who.mind.talk_with(call.by.mind)
		else: # a voice that repeats what they say, and now it knows where they are
			call.by.mind.be_scared(call.to, SHAKES)
			_game.mimic.calls.picked_up(call.from, call.by.x, call.by.id_of())


func to_save() -> Dictionary:
	return {next_at = next_at.duplicate(), army_woke_at = _army_woke_at}


func from_save(kept: Dictionary) -> void:
	next_at = kept.get("next_at", {}).duplicate()
	_army_woke_at = kept.get("army_woke_at", -INF)
	_no_wake_until = -INF
