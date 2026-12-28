class_name ItsSabotage
extends RefCounted
## The Mimic goes for the light of the whole building: it breaks the cabinets in the main electrical room (MainPower), one after
## the other. Every five to seven days, and sooner when it is starved of kills or when light has driven it off again and again.
##
## It has to have found the room: by walking in, by hearing what runs in there, or because one of its own was in there, for what
## those see it sees. Until then it only knows that the cables in every hall lead up, and follows them to the topmost floor,
## where it looks until it stands before the right door.
##
## Anything that it hears on the way can draw it off, and twice into a beam, or badly hurt, it gives up for a day.

const EVERY := Vector2(5.0 * 24.0, 7.0 * 24.0)
## Not sooner than that after the beginning of the game, nor after the last time, whatever it feels.
const NOT_BEFORE := 72.0
const NOT_AGAIN := 72.0
## So many hours without killing anybody are enough reason.
const WITHOUT_KILL := 48.0
## What each time does that light hurts it, and how fast it forgets, in an hour. At 1 it has had enough.
const SPITE := 0.22
const SPITE_FADES := 0.006
## It keeps at it for so many hours, and tries again so many hours after it gave up.
const KEEPS_AT_IT := 5.0
const AGAIN := Vector2(12.0, 30.0)
const BEAMS := 2
## Seconds between two blows. Never less than a second: the lamps sag with every one.
const BLOW := 1.5
## From so near it knows the door for what it is.
const KNOWS_DOOR := 170.0
const ARM := 34.0
## Hours after somebody repaired the cabinets that it lets them be.
const LETS_BE := 24.0
## While the survivor sleeps: how often people with guns on floor 26 stop it after the first cabinet.
const STOPPED := 0.6
const CAN_LEAVE := [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.LEAVE, Mimic.State.OFF, Mimic.State.SLEEP, Mimic.State.LURK, Mimic.State.SPY]

var knows_room := false
var is_on := false
## In hours since the first day. When it wants to go, when it last did, when it last killed, and since when it lives here.
var next_at := INF
var last_at := -INF
var last_kill := -INF
var spite := 0.0
var _until := 0.0
var _beams := 0
var _blow_in := 0.0
## Where it still looks for the room: [place, x].
var _looks_in := []
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func _now() -> float:
	return _game.traces.now()


func _mains() -> MainPower:
	return _game.mains


## All the time, whatever it does.
func mind(delta: float) -> void:
	if not MainPower.exists():
		return
	if next_at == INF:
		next_at = _now() + randf_range(EVERY.x, EVERY.y)
		last_kill = maxf(last_kill, _now())
	spite = maxf(0.0, spite - SPITE_FADES * delta / _game.clock.seconds_per_hour)
	if not knows_room and (_it.place == MainPower.path() or _game.converts.all.any(func(one: Convert) -> bool: return one.is_out() and one.place == MainPower.path())):
		knows_room = true
	if _mains().whole().is_empty(): # nothing left to break
		next_at = maxf(next_at, _now() + LETS_BE)
	if is_on:
		if _now() > _until or _it.is_hurt() or _it.calm > 0.0:
			gives_up()
	elif wants() and _it.state in CAN_LEAVE and not _it.is_hurt() and _it.calm <= 0.0 and _it.fury <= 0.0:
		begin()


## The hum of what runs in there, or somebody at work.
func hears(where: String) -> void:
	knows_room = knows_room or where == MainPower.path()


func feels_light() -> void:
	spite = minf(1.0, spite + SPITE)
	if is_on:
		_beams += 1
		if _beams >= BEAMS:
			gives_up()


func has_killed() -> void:
	last_kill = _now()


func wants() -> bool:
	if _mains().whole().is_empty():
		return false
	return _now() >= next_at or _now() >= 24.0 + NOT_BEFORE and _now() >= last_at + NOT_AGAIN and (spite >= 1.0 or _now() - last_kill >= WITHOUT_KILL)


## For the console and the card about it.
func words() -> String:
	if is_on:
		return "at it now"
	return "%s, %s" % ["knows the room" if knows_room else "has not found the room", "wants to break the main cabinets" if wants() else "goes for it in %d hours" % ceili(maxf(0.0, next_at - _now()))]


func begin() -> void:
	_it._leave_grille()
	is_on = true
	_until = _now() + KEEPS_AT_IT
	_beams = 0
	_looks_in.clear()
	if not knows_room:
		for hall: String in Building.HALLS[MainPower.FLOOR]:
			_looks_in.append([Building.place(hall), Building.WIDTHS[hall] * 0.2])
			_looks_in.append([Building.place(hall), Building.WIDTHS[hall] * 0.8])
	goes_on()


## Called whenever it has nothing better to do. True when it goes back to this.
func goes_on() -> bool:
	if not is_on or _it.calm > 0.0:
		return false
	_it._floor = MainPower.FLOOR
	_it._visit = Mimic.VISITS.y
	_it.state = Mimic.State.WRECK
	_blow_in = BLOW
	return true


## Driven off, hurt, or it finds no way there.
func gives_up() -> void:
	is_on = false
	next_at = _now() + randf_range(AGAIN.x, AGAIN.y)
	last_at = maxf(last_at, _now() - NOT_AGAIN + AGAIN.x) # a grudge does not bring it back sooner than that
	if _it.state == Mimic.State.WRECK:
		_it._next_walk()


func _is_done() -> void:
	is_on = false
	spite = 0.0
	last_at = _now()
	next_at = _now() + randf_range(EVERY.x, EVERY.y)


## What it does meanwhile, as Mimic.State.WRECK.
func do(delta: float) -> void:
	if not is_on:
		_it._next_walk()
		return
	if not knows_room:
		_look_for_it(delta)
		return
	var left := _mains().whole()
	if left.is_empty():
		_is_done()
		_it._next_walk()
		return
	var here := _it.place == MainPower.path()
	var at: float = _mains().x_of(left[0])
	for which: int in left:
		if here and absf(_mains().x_of(which) - _it.x) < absf(at - _it.x):
			at = _mains().x_of(which)
	if not here or absf(at - _it.x) > ARM + 4.0:
		_blow_in = BLOW * 0.5
		_it._play("walk")
		if _it._move(at - ARM * (signf(at - _it.x) if here and at != _it.x else 1.0), MainPower.path(), Mimic.GOES, delta) and _it.place != MainPower.path() and _it.state == Mimic.State.WRECK: # no way there
			gives_up()
		return
	_it._play("bang")
	_it._face(at)
	_blow_in -= delta
	if _blow_in > 0.0:
		return
	_blow_in = BLOW
	_game.squad.hear_steps(_it.place, _it.x, SoldierSenses.BANGS, true)
	_game.alife.noise(_it.place, _it.x, MainPower.STRUCK, null)
	for which: int in left:
		if is_equal_approx(_mains().x_of(which), at):
			_mains().strike(which)


func _look_for_it(delta: float) -> void:
	var door: Array = Building.ROOMS[MainPower.ROOM]
	if _it.place == Building.place(door[1]) and absf(_it.x - door[2]) < KNOWS_DOOR:
		knows_room = true
		return
	if _looks_in.is_empty():
		gives_up()
		return
	_it._play("walk")
	if _it._move(_looks_in[0][1], _looks_in[0][0], Mimic.GOES, delta) and _it.state == Mimic.State.WRECK:
		_looks_in.pop_front()


## The survivor slept for so long. Returns whether the light went out meanwhile.
func pass_hours(hours: float) -> bool:
	if not MainPower.exists() or next_at == INF:
		return false
	is_on = false
	spite = maxf(0.0, spite - SPITE_FADES * hours)
	if not wants() or _it.is_hurt() or _it.state == Mimic.State.AWAY:
		return false
	var door: Array = Building.ROOMS[MainPower.ROOM]
	if _it._route(_it.place, _it.x, Building.place(door[1]), door[2], false, -1, true).is_empty() and _it.place != Building.place(door[1]):
		gives_up()
		return false
	knows_room = true
	var guarded: bool = _game.alife.everybody().any(func(one: Soldier) -> bool: return one.is_awake() and not one.out_of_ammo() and _game.building.floor_of(one.place) == MainPower.FLOOR)
	var all := _mains().whole()
	var had := _game.building.has_power(_game.level.scene_file_path)
	for which: int in all.slice(0, 1) if guarded and randf() < STOPPED else all:
		_mains().break_at_once(which)
	_is_done()
	return had and not _game.building.has_power(_game.level.scene_file_path)


func to_save() -> Dictionary:
	return {knows_room = knows_room, next_at = next_at, last_at = last_at, last_kill = last_kill, spite = spite}


func from_save(kept: Dictionary) -> void:
	knows_room = kept.get("knows_room", false)
	next_at = kept.get("next_at", INF)
	last_at = kept.get("last_at", -INF)
	last_kill = kept.get("last_kill", -INF)
	spite = kept.get("spite", 0.0)
