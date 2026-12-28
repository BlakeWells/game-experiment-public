class_name Callers
extends RefCounted
## How the soldiers come to the survivor's door, and what makes them. There are three ways to call them:
##
## A flare off the balcony, or behind the window of a flat, is seen from the roof and from the ship. Nothing else matters
## then: as soon as their camp stands they make their way to that apartment, at any hour, on whatever floor it is. While
## they are away it is the first thing they do once they are here. It takes a day until a team lands for it, see FlareEvent.
##
## The intercom lets them talk. They come at once when they have a checkpoint on that floor. Without one they say so, ask
## the survivor to wait, and go on floor by floor. Once their sandbags stand there that door is the first one they knock at.
##
## Somebody who says on the intercom that they are military, or fly for them, and reads the number off a military ID is
## worth all of it: both of them run. From the roof or floor 26 they rope down past the windows onto the balcony, from
## further down they take the elevator shaft. See Pickup for the way out.
##
## They know only what was seen or said: the room that the light came from, or the number of the intercom.

enum How {INTERCOM, FLARE, MILITARY}

## Seconds between two thoughts about it.
const THINKS := 1.0
## Seconds on the rope outside: for getting over the edge, and for each floor.
const OVER_THE_EDGE := 1.6
const PER_FLOOR := 0.9
## Seconds that they look round in the apartment when nobody shows up.
const LOOKS_ROUND := 24.0
## Hours until they try again when there was no way to that door, or nobody opened.
const TRIES_AGAIN := 1.0
## Times that they come for one flare or one call before they believe that nobody is there.
const TRIES := 3
## Hours that they need for a floor on the way, when the survivor sleeps through it.
const HOURS_PER_FLOOR := 0.1

## The apartment that they are asked to come to, or "".
var room := ""
var how := How.INTERCOM
## They have seen the ID, or knew the survivor: from here on it is up to Pickup.
var is_met := false
## Somebody lit a flare when nobody could come. They come for it as soon as they can.
var is_wanted := false
## They rope down outside.
var by_rope := false
var _tries := 0
var _next_at := 0.0
var _think := 0.0
var _down: Array[Soldier] = []
var _looks_for := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


# --- what others ask ----------------------------------------------------------------------------------------------

## They are on their way there for it, and it is not only one door among others.
func is_coming() -> bool:
	return room != "" and _squad._visits == room


func rushes() -> bool:
	return room != "" and how == How.MILITARY


## How fast they go there.
func pace() -> float:
	if not is_coming() or how == How.INTERCOM:
		return Soldier.WALKS
	return Soldier.RUNS if how == How.MILITARY else Soldier.HURRIES


## Whether a checkpoint of theirs stands on that floor, or has stood there.
func covers(number: int) -> bool:
	return number == 26 and _game.building.camp or _game.building.posts.has(number) or _squad.sweep.secured.has(number)


## The apartment that a light in that place belongs to, or "".
func room_of(place: String) -> String:
	var short := Building.short(place)
	if place == Game.BALCONY:
		return _game.balcony_of
	for window: Array in Building.WINDOWS:
		if window[2] == short:
			return window[0]
	var home := Building.home_of(short)
	return home if Building.is_apartment(home) and Building.ROOMS.has(home) else ""


static func floor_of(which: String) -> int:
	for number: int in Building.HALLS:
		if Building.ROOMS[which][1] in Building.HALLS[number]:
			return number
	return 0


## Floors that they still have to take before that one, from where they live now.
func floors_left(number: int) -> int:
	return maxi(1, Sweep.FLOORS.filter(func(one: int) -> bool: return one >= number and not covers(one)).size())


func words() -> String:
	return "nobody" if room == "" else "%s, %s%s%s, tried %d" % [room, How.keys()[how].to_lower(), ", by rope" if by_rope else "", ", met" if is_met else "", _tries]


## What they say at that door, and once the ID is good.
func at_door() -> String:
	if not is_coming() or how == How.INTERCOM:
		return "You called us. Hold your ID up to the peephole."
	return "We saw your flare. Hold your ID up to the peephole." if how == How.FLARE else "We're here for you. Hold your military ID up to the peephole."


func at_open_door() -> String:
	if is_coming() and how == How.MILITARY and _game.inventory.has("military_id"):
		return "That ID is good. Open up. We're getting you out."
	if is_coming() and how != How.INTERCOM:
		return "You're on the list. Keep that ID on you and come out. We take you to our checkpoint on %d." % _squad.rests_on()
	return "You're on the list. Keep that ID on you. Come to our table at the elevator for a blood test. Nobody flies without one."


# --- the three ways -----------------------------------------------------------------------------------------------

func saw_flare(place: String) -> void:
	is_wanted = is_wanted or Evacuation.can_be_seen(place) and not _squad.is_out()
	var from := room_of(place)
	if from == "" or rushes():
		return
	_calls(from, How.FLARE)
	if not _squad.is_out():
		return
	var number := RoomCalls.number_of(from)
	if _squad.pilot.is_awake() and _squad.pilot.place == Squad.ROOF and _squad.men:
		_squad._shout("\"Red flare, floor %d, apartment %s. Go get them.\"" % [floor_of(from), number], _squad.pilot, "all")
	else: # then somebody on the ship sees it
		_squad._shout("\"Bataan has a red flare on floor %d, apartment %s.\"" % [floor_of(from), number], _squad.leader(), "all")
	_tell_by_intercom("We see your flare, %s. Stay inside and stay away from the door. We're coming to you." % number)


## Nobody promised to be quick.
func waits_for(which: String) -> void:
	if not rushes() and not (room == which and how == How.FLARE):
		_calls(which, How.INTERCOM)


func rushes_to(which: String) -> void:
	_calls(which, How.MILITARY)
	_squad._shout("\"One of ours in %s, floor %d. ID is good. Drop everything. We go now.\"" % [RoomCalls.number_of(which), floor_of(which)], _squad.on_guard(), "all")


func _calls(which: String, by: How) -> void:
	room = which
	how = by
	is_met = false
	by_rope = false
	_tries = 0
	_next_at = 0.0


func forget() -> void:
	if _squad._visits == room:
		_squad._visits = ""
	room = ""
	is_met = false
	by_rope = false
	_down.clear()


func _tell_by_intercom(words_: String) -> void:
	var at := VoiceCall.near(_game)
	if at and not _game.is_between_places():
		at.speak(_game, "\"%s\"" % words_)


# --- every frame --------------------------------------------------------------------------------------------------

## Nobody is in the building. A flare is not forgotten when they could not come for it at once.
func calls_flight() -> void:
	if is_wanted and _game.flight.is_called():
		is_wanted = false
	elif is_wanted and _game.flight.would_come():
		_game.flight.call_in()


func run(delta: float) -> void:
	_think -= delta
	if room == "" or _think > 0.0:
		return
	_think = THINKS
	if is_met:
		if Conversation.current(_game) == null and _squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST]:
			var hurry := rushes()
			var far := how == How.INTERCOM
			forget()
			if not far:
				_squad.pickup.begin(hurry)
		return
	if _squad.is_cleared() and how == How.INTERCOM and _is_with_them(): # they have met already
		forget()
	elif not is_coming() and _may_go():
		_go()


func _is_with_them() -> bool:
	return _squad.men.any(func(man: Soldier) -> bool: return _squad._sees_survivor(man))


## Whatever else they are at can wait, but not a fight, a wounded man or a talk.
func _may_go() -> bool:
	if not _squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] or _squad._visits or _squad.men.is_empty():
		return false
	if _game.traces.now() < _next_at or _game.traces.now() < _squad.distrusts_until or _squad.is_wary() or _squad.casualty.wounded() or Conversation.current(_game) or _squad._packs:
		return false
	if _squad.men.all(func(man: Soldier) -> bool: return man.out_of_ammo() or man.does == Soldier.Does.DOWN) or _squad.men.any(_squad.rescue.walks_up):
		return false
	match how:
		How.INTERCOM: return covers(floor_of(room)) and _squad._lamps_left == 0
		How.FLARE: return _game.building.camp and _squad._lamps_left == 0
	return _squad.sweep.secured.has(Sweep.TOP)


## The medic only stays when somebody is in line, see TestLine.
func _go() -> void:
	if how == How.INTERCOM:
		_tell_by_intercom("Our checkpoint on %d is up. We're coming to your door. Have your ID ready." % floor_of(room))
		_squad.come_to(room)
		return
	_tries += 1
	_squad.sweep.drops_trip()
	_squad._target = []
	_squad.knocked.erase(room)
	_squad._visits = room
	for man in _squad.men:
		if man.does in [Soldier.Does.SLEEPS, Soldier.Does.READS, Soldier.Does.WORKS, Soldier.Does.EATS]:
			man.start(Soldier.Does.STANDS)
	_squad._go_to_door(room)
	_squad.sweep.solo = _squad.men.size() > 1 and _squad.men.any(_squad.test_line.needs)
	_down.clear()
	by_rope = how == How.MILITARY and _can_rope() and _is_high_up(_squad.leader())


## The rope hangs from the roof and from the window of floor 26, and it needs a balcony at the other end.
func _can_rope() -> bool:
	return not GameMap.is_own() and _game.place_called(Building.place(room)).has_node("BalconyDoor")


func _is_high_up(man: Soldier) -> bool:
	return man.place == Squad.ROOF or _game.building.floor_of(man.place) == 26


## The halls are blocked. Outside there is always a way. False when that was the last one.
func finds_way_round() -> bool:
	if not is_coming() or how == How.INTERCOM or by_rope or not _can_rope():
		return false
	by_rope = true
	_down.clear()
	_squad._go_to_door(room)
	_squad.sweep.solo = _squad.men.size() > 1 and _squad.men.any(_squad.test_line.needs)
	_squad._say("\"Halls are blocked. We rope down outside.\"", _squad.leader(), "all")
	return true


## Nobody opened, or there was no way at all.
func came_for_nothing() -> void:
	_squad._visits = ""
	by_rope = false
	_down.clear()
	_next_at = _game.traces.now() + TRIES_AGAIN
	if _tries >= TRIES or how == How.INTERCOM:
		forget()


## The survivor has shown an ID, or they knew who it is.
func meets(military := false) -> void:
	if how == How.MILITARY and not military: # any other ID is worth the checkpoint
		how = How.FLARE
	if room != "" and (is_coming() or _squad._visits == ""):
		is_met = true
		by_rope = false


## One of them is inside and the other still hangs outside. They wait for each other before anybody is asked for an ID.
func is_on_rope() -> bool:
	return by_rope and is_coming() and _down.size() < _squad._together().size() and _squad._together().any(func(man: Soldier) -> bool: return man in _down or man.does == Soldier.Does.CLIMBS)


## Down the outside, one after the other, and in through the balcony door. True while that goes on.
func ropes_down(delta: float) -> bool:
	if not by_rope or not is_coming():
		return false
	var team := _squad._together()
	var inside := Building.place(room)
	for i in team.size():
		var man := team[i]
		if man in _down or man.does in [Soldier.Does.LANDS, Soldier.Does.FALLS, Soldier.Does.FLINCHES]:
			continue
		var top: Array = [Squad.ROOF, Squad.WINDOW[2]] if man.place == Squad.ROOF else [Building.place(Squad.WINDOW[0]), Squad.WINDOW[1]]
		if man.does == Soldier.Does.CLIMBS and man.place == top[0]:
			if man._for >= OVER_THE_EDGE + PER_FLOOR * (26 - floor_of(room)):
				_lands(man, inside, i)
		elif i > 0 and not team[i - 1] in _down and man.place == top[0] and absf(man.x - top[1]) < 60.0: # one at a time
			man.start(Soldier.Does.GUARDS)
		elif _squad._travel(man, top[0], top[1], Soldier.RUNS, delta):
			if man.place != top[0]: # not even up there
				came_for_nothing()
				_squad._doors_left = 0
				_squad._door = ""
				return false
			man.start(Soldier.Does.CLIMBS)
			_game.sounds.play_from(man.place, "cloth", _game, man.x, 0.6)
	if _down.size() < team.size():
		return true
	return _looks_round(team[0], delta)


func _lands(man: Soldier, inside: String, which: int) -> void:
	var door := _game.place_called(inside).get_node("BalconyDoor") as Node2D
	_down.append(man)
	_looks_for = 0.0
	man.enter(inside, door.position.x + 26.0 * which)
	man.start(Soldier.Does.LANDS)
	_game.sounds.play_from(inside, "door", _game, man.x, 0.6)
	_game.hint_from(inside, man.x, 0.6)
	_game.mimic.hear_people(inside, man.x, Squad.ROPE_LOUD, man.id_of())
	if which == 0:
		_squad._say("\"%s! Coming in from the balcony! You called us. ID in your hand!\"" % SoldierTalk.SERVICE[man.surname()], man)


## From one end of the apartment to the other. Whoever is there is seen on the way, and that ends it.
func _looks_round(first: Soldier, delta: float) -> bool:
	_looks_for += delta
	if _squad.is_cleared() and _squad._sees_survivor(first):
		meets(true)
		return true
	var level := _game.place_called(first.place)
	if _looks_for < LOOKS_ROUND:
		var to := level.walk_to - 80.0 if fmod(_looks_for, LOOKS_ROUND) < LOOKS_ROUND * 0.5 else level.walk_from + 80.0
		for door: SideDoor in Senses.doors_between(_game, first.place, first.x, first.x + signf(to - first.x) * 40.0):
			if door.locked or door.bolted: # as far as that
				first.start(Soldier.Does.GUARDS)
				return true
			door.is_open = true
			if not door.is_inside_tree():
				door.amount = 1.0
		if first.walk_to(to, Soldier.WALKS, delta):
			first.start(Soldier.Does.GUARDS)
		return true
	_squad._say("\"Nobody here. We're moving out.\"", first, "all")
	for man in _down: # out by the front door
		man.enter(_squad._hall, _squad._door_x)
	_squad.knocked[room] = "nobody"
	came_for_nothing()
	_squad._doors_left = 0
	_squad._door = ""
	return false


## The survivor slept. They were there by then, and stand at the door.
func skip(hours: float) -> void:
	if room == "" or is_met or how == How.INTERCOM or not _game.building.camp or not _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] or _squad._visits:
		return
	if hours < HOURS_PER_FLOOR * (1 + 26 - floor_of(room)) or not _may_go():
		return
	_go()
	by_rope = false
	for man in _squad._together():
		man.enter(_squad._hall, _squad._door_x + 40.0 * _squad.men.find(man))
		man.start(Soldier.Does.STANDS)
	_squad.hangs_shaft_rope(true, floor_of(room))


## From a save in the middle of the way out.
func goes_on(fast: bool) -> void:
	_calls("office_apartment", How.MILITARY if fast else How.FLARE)
	is_met = true


func to_save() -> Dictionary:
	return {room = room, how = how, met = is_met, tries = _tries, next = _next_at, wanted = is_wanted}


## Whoever hung on the rope starts again.
func from_save(kept: Dictionary) -> void:
	room = kept.get("room", "")
	how = kept.get("how", How.INTERCOM) as How
	is_met = kept.get("met", false)
	_tries = kept.get("tries", 0)
	_next_at = kept.get("next", 0.0)
	is_wanted = kept.get("wanted", false)
	by_rope = false
	_down.clear()
