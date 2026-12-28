class_name ItsCuriosity
extends RefCounted
## What the Mimic makes of noises of the survivor (`mimic.nosy`). A noise alone is no reason to kill: it goes to where that
## was, walks about there for a while, looks into things, and leaves. Only whom it touches or finds in front of it meanwhile has
## to run. In its fury, or when it is after them already, it hunts by noise as ever.
##
## A shot of theirs within SHOT_FLOORS floors it goes to at a run, whatever it was at. What it was at goes on afterwards from where
## it stopped: see `done` in Turning, `_unfinished` in Mimic, and `_welds` and `_meal` here.

## Floors up and down from which a shot brings it at once. From further off it only comes by when it has the time.
const SHOT_FLOORS := 3
## So many seconds it walks about where a noise was, and where a shot was, and how far from there.
const LOOKS := Vector2(25.0, 40.0)
const LOOKS_AT_SHOT := Vector2(40.0, 60.0)
const AROUND := 420.0
## Seconds that it stands and listens before it sets out. After a shot there is hardly any wait.
const PRICKS_EARS := 0.9
const AFTER_SHOT := 0.25
## At work it only minds noises of which so much gets through to it.
const AT_WORK := 0.35
## A noise from behind a locked door brings it to that door. This much more, while it stands there, and it comes in.
const COMES_IN := 0.4
const AT_DOOR := 260.0
## Seconds at the most for which it leaves them alone afterwards.
const LEAVES_ALONE := 60.0
## Seconds after which it no longer goes to a shot, when it could not at once.
const FORGETS := 40.0
## From this near a shot in the same place is somebody right in front of it, and no noise to look into.
const IN_ITS_FACE := 420.0

## On its way it notices nobody who is further off than this. Whoever stands there and breathes it finds.
const FINDS_WITHIN := 160.0

## What it does something else for when there is a noise, and what only a shot takes it away from.
const FREE := [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.GO, Mimic.State.SEARCH, Mimic.State.TRACK, Mimic.State.LEAVE, Mimic.State.OFF, Mimic.State.LURE, Mimic.State.SPY]
const WORK := [Mimic.State.LAY, Mimic.State.DRAG, Mimic.State.FEED, Mimic.State.WRECK, Mimic.State.SLIPS]
const FOR_SHOTS := [Mimic.State.SLEEP, Mimic.State.LURK, Mimic.State.VISIT, Mimic.State.CALL, Mimic.State.WAITS_IN, Mimic.State.KNOCK, Mimic.State.STALK, Mimic.State.WATCH, Mimic.State.BANG]

## "" while it looks into nothing, else "noise" or "shot".
var after := ""
## For tests and the console: how often it went to look.
var looked := 0
## What it left for this: "" or one of "body", "convert", "meal", "wreck", "weld", and the room that it was breaking into.
var left_work := ""
var _room := ""
var _wait := 0.0
## A shot that it could not go to at once: [place, x, seconds left].
var _owes := []
## Behind which door the noise was, when it only goes up to that.
var _behind := ""
## Seconds that are left at each welded grille, by room, and of the meal it was at: [id of the body, seconds].
var _welds := {}
var _meal := []
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func is_on() -> bool:
	return after != ""


## Nothing of this while it is out for blood.
func _is_out_for_them() -> bool:
	return _it.fury > 0.0 or _it.is_angry() or _it.revenge.is_on() or _it._angry_at_men > 0.0 or _it._chase > 0.0 or _it._grace > 0.0 or _it.is_scared() or _it.is_hurt()


## A noise of theirs got through to it, so much of it. True when all it does about it is to go and look.
func hears(where: String, at_x: float, left: float) -> bool:
	if _is_out_for_them() or Building.is_duct(where) or Building.is_duct(_it.place):
		return false
	if after == "shot" and _it.state == Mimic.State.LURE: # that was louder
		return true
	if _it.state in WORK:
		if left < AT_WORK or _is_far(where) or _it.state == Mimic.State.LAY and _it._laying != "convert":
			return true
	elif not _it.state in FREE:
		return false
	var room := _locked(where)
	if room and room == _behind and left >= COMES_IN and _it.place == Building.place(Building.ROOMS[room][1]) and absf(_it.x - Building.ROOMS[room][2]) < AT_DOOR:
		room = "" # there is somebody in there after all
	if is_on() and room == _behind and _it.heard_in == where and absf(_it.heard_x - at_x) < Mimic.LURE_AWAY and _it.state != Mimic.State.LURE:
		_it._search = maxf(_it._search, LOOKS.x * 0.5) # still here somewhere
		return true
	_sets_out("noise", where, at_x, room)
	return true


## True when it goes there, now or as soon as it can.
func hears_shot(where: String, at_x: float) -> bool:
	if _is_out_for_them() or _is_far(where) or where == _it.place and absf(at_x - _it.x) < IN_ITS_FACE and _it.state != Mimic.State.SLEEP:
		return false
	if _it._hole or not (_it.state in FREE or _it.state in WORK or _it.state in FOR_SHOTS):
		_owes = [where, at_x, FORGETS]
		return true
	_sets_out("shot", where, at_x, "")
	return true


func _is_far(where: String) -> bool:
	return absi(_game.building.floor_of(where) - _game.building.floor_of(_it.place)) > SHOT_FLOORS


## The name of the room when its door is locked, or "".
func _locked(where: String) -> String:
	var room := Building.short(where)
	if where == _it.place or not Building.is_apartment(room) or not Building.ROOMS.has(room) or _it._door_between(Building.place(Building.ROOMS[room][1]), where) == "":
		return ""
	return room


func _sets_out(for_what: String, where: String, at_x: float, only_to_door: String) -> void:
	_leaves_work()
	if not is_on():
		looked += 1
	after = for_what
	_owes = []
	_behind = only_to_door
	_wait = AFTER_SHOT if for_what == "shot" else PRICKS_EARS if _it.state != Mimic.State.LURE else 0.0
	if only_to_door:
		at_x = Building.ROOMS[only_to_door][2]
		where = Building.place(Building.ROOMS[only_to_door][1])
	_it._goes_there(where, at_x)
	if _it.heard_in == where:
		_it.heard_x = clampf(at_x, 40.0, _game.building.width(where) - 40.0)
	_it.state = Mimic.State.LURE
	_it._lured = true
	_it._after_men = false
	_it._ambushes = false
	_it._besieges = false
	_it._to_blood = false
	_it._to_bed = false
	_it._door_to_check = ""
	_it._closet = null
	_it._way_for = []
	_it._search = 0.0
	_it._looks = 0
	_it._bent = 0.0
	_it._dare = 0.0
	_it.calm = 0.0
	_it.roused = minf(_it.roused, 0.6)
	_it.mood.feel("lure")


## What it is at stays as it is, and it remembers what that was.
func _leaves_work() -> void:
	match _it.state:
		Mimic.State.LAY:
			left_work = "convert" if _it._laying == "convert" else left_work
		Mimic.State.DRAG:
			left_work = "body"
			_it._dragged = null
		Mimic.State.FEED:
			left_work = "meal"
			if _it._meal:
				_meal = [_it._meal.id, _it._meal_left]
		Mimic.State.WRECK:
			left_work = "wreck"
		Mimic.State.SLIPS:
			left_work = "weld"
			_room = _it.hunt.room
		Mimic.State.VISIT:
			_it.calls.visit.end()


func forget() -> void:
	_ends()
	left_work = ""
	_owes = []


func mind(delta: float) -> void:
	if _owes:
		var owed := _owes
		_owes = []
		owed[2] -= delta
		if owed[2] > 0.0 and hears_shot(owed[0], owed[1]) and _owes:
			_owes = owed
	if is_on() and (_it.state in [Mimic.State.HUNT, Mimic.State.STALK, Mimic.State.WATCH, Mimic.State.GRAB, Mimic.State.PURSUE, Mimic.State.FLEE, Mimic.State.CHARGE, Mimic.State.WITHDRAW, Mimic.State.SLEEP, Mimic.State.AWAY] or not _it._lured):
		_ends() # it has found somebody, or was driven off
		_it._lured = false


## Before it sets out it stands and listens.
func still_listens(delta: float) -> bool:
	_wait -= delta
	return is_on() and _wait > 0.0


func pace() -> float:
	return Mimic.RUNS if after == "shot" else Mimic.STALKS


func looks_for() -> float:
	return randf_range(LOOKS_AT_SHOT.x, LOOKS_AT_SHOT.y) if after == "shot" else randf_range(LOOKS.x, LOOKS.y)


## Where it walks next while it looks around there.
func next_spot() -> float:
	var side := -signf(_it.x - _it.heard_x) if absf(_it.x - _it.heard_x) > 40.0 else (1.0 if randf() < 0.5 else -1.0)
	return clampf(_it.heard_x + side * randf_range(0.25, 1.0) * AROUND, 60.0, _game.building.width(_it.place) - 60.0)


func _ends() -> void:
	after = ""
	_behind = ""


## It has seen enough: back to what it was at, or away from here.
func leaves() -> void:
	_ends()
	_it._lured = false
	_it._search = 0.0
	_it.sure = 0.0
	var work := left_work
	left_work = ""
	if work and _goes_back_to(work):
		return
	_it._lose_interest()
	_it.calm = minf(_it.calm, LEAVES_ALONE)


func _goes_back_to(work: String) -> bool:
	_it._visit = maxf(_it._visit, Mimic.VISITS.x)
	_it.state = Mimic.State.ROAM
	match work:
		"body": return _it._takes_it_up_again()
		"convert": return _game.converts.turning.sends_father()
		"wreck": return _it.sabotage.goes_on() or _it.generators.goes_on()
		"weld": return _it.hunt.begin(_room)
		"meal":
			var one: Carrion.Remains = _game.carrion.called(_meal[0]) if _meal else null
			if one == null or not one.is_food() or _it.is_shut_out(_it.lies_at(one)[0]):
				return false
			_it._go_to_body(one)
			_it._goal = _it.beside(one)
			return true
	return false


## Seconds that are left of a meal on this one, when it takes so many from the start.
func meal_left(one: Carrion.Remains, whole: float) -> float:
	var left: float = minf(_meal[1], whole) if _meal and one and _meal[0] == one.id else whole
	_meal = []
	return left


func weld_left(room: String, whole: float) -> float:
	return _welds.get(room, whole)


func weld_is_at(room: String, left: float) -> void:
	if left > 0.0:
		_welds[room] = left
	else:
		_welds.erase(room)


func words() -> String:
	var kept := {"body": "drags a body home", "convert": "turns a body", "meal": "eats", "wreck": "breaks the power", "weld": "breaks a grille"}
	return ("nothing" if not is_on() else "a shot of yours" if after == "shot" else "a noise of yours") + (", then it %s again" % kept[left_work] if is_on() and left_work else "")
