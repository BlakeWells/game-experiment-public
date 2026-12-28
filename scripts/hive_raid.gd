class_name HiveRaid
extends RefCounted
## The soldiers go for the place where the monster sleeps (`game.squad.raid`): only when it is on the floor of their outpost, only
## when one of them knows where that is (`mind.hive`), and only both together, with nobody to look after. Objectives
## decides when. They walk in, and whatever is there they fight like everywhere else, see Squad._contact. Beaten in there it
## gives the place up (Mimic.leaves_hive), and they go back in and see for themselves that it is cold.

## Hours until they try again where they found it out, or did not get in.
const AGAIN := 6.0
## Hours they lie in wait beside it when it is warm and nobody is in. It sleeps little, but it comes home with every body.
const WAITS := 1.0
## Seconds for a look round, and between two kicks against a locked door.
const LOOKS := 6.0
const KICKS := 1.2
const KICK_LOUD := 1.0

## {place, x}, or {}.
var at := {}
## By place: when they came for nothing.
var _tried := {}
var _looked := 0.0
## Hours they have been lying in wait.
var _waited := 0.0
var _kicks := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func is_on() -> bool:
	return not at.is_empty()


## The hive on the floor where their outpost stands, as far as one of them knows, or {}.
func known_here() -> Dictionary:
	var best := {}
	for man in _squad.men:
		if man.mind and man.mind.hive.floor_of_it() == _squad.sweep.camp_floor and (best.is_empty() or man.mind.hive.known.at > best.at):
			best = man.mind.hive.known
	return best


func is_due() -> bool:
	var hive := known_here()
	return not hive.is_empty() and _squad.sweep.secured.has(_squad.sweep.camp_floor) and _game.traces.now() - _tried.get(hive.place, -INF) > AGAIN \
		and _squad.objectives.go_together() and not _squad.men.any(func(man: Soldier) -> bool: return man.out_of_ammo() or man.needs.is_bleeding())


## Out of the camp, both of them. Sweep.plan calls it.
func begin() -> void:
	var hive := known_here()
	at = {place = hive.place, x = hive.x}
	_looked = 0.0
	_waited = 0.0
	_kicks = 0.0
	_squad._shout("\"The Prime sleeps on floor %d, %s. We go in now, lights on. Stay close.\"" % [_game.building.floor_of(at.place), HiveNews.room_words(at.place)], _squad.leader(), "all")


## Every frame. False once it is over, one way or the other.
func run(delta: float) -> bool:
	if not is_on():
		return false
	if not _squad.objectives.go_together():
		return _ends()
	_squad.goes_into = at.place
	var man := _squad.leader()
	var room := Building.home_of(Building.short(at.place))
	if man.place != at.place and Building.ROOMS.has(room) and _game.is_locked(room):
		var hall := Building.place(Building.ROOMS[room][1])
		if _squad._travel(man, hall, Building.ROOMS[room][2], Soldier.WALKS, delta):
			if man.place != hall or Building.is_metal(room):
				return _ends()
			_kick(man, room, delta)
		return true
	if not _squad._travel(man, at.place, at.x, Soldier.WALKS, delta): # also back to it, after a fight
		_looked = 0.0
		return true
	if man.place != at.place:
		return _ends()
	man.start(Soldier.Does.GUARDS)
	if absf(at.x - man.x) > 1.0 and _looked < LOOKS:
		man.facing = signf(at.x - man.x)
	_looked += delta
	if _looked < LOOKS:
		return true
	if known_here().get("place", "") != at.place:
		_squad._shout("\"Nest is cold. It's gone from here. Good work.\"", man, "all")
		return _ends()
	if _waited == 0.0:
		_squad._shout("\"Nest is still warm, but it's out. We wait for it here. Quiet.\"", man, "all")
	_waited += delta / _game.clock.seconds_per_hour
	if _waited < WAITS:
		return true
	_squad._shout("\"It's not coming. We try again later.\"", man, "all")
	return _ends()


func _kick(man: Soldier, room: String, delta: float) -> void:
	man.start(Soldier.Does.GUARDS)
	_kicks += delta
	if _kicks < KICKS:
		return
	_kicks = 0.0
	var path := Building.place(room)
	_game.sounds.play_from(man.place, "bang", _game, man.x, 0.9)
	_game.hint_from(man.place, man.x, KICK_LOUD)
	_game.alife.noise(man.place, man.x, KICK_LOUD, man, false, "bang")
	_game.mimic.hear_people(man.place, man.x, KICK_LOUD, man.id_of())
	_game.building.doors[path] = maxi(0, _game.building.doors.get(path, 0) - 1)
	if _game.building.doors[path] == 0:
		_game.building.bolted.erase(room)
		_game.unlock_broken(path)
		_game.mimic._dress_doors()
		_game.sounds.play_from(man.place, "door_breaks", _game, man.x, 1.0)


func _ends() -> bool:
	_tried[at.place] = _game.traces.now()
	drop()
	return false


func drop() -> void:
	if is_on():
		at = {}
		_squad.goes_into = ""


func to_save() -> Dictionary:
	return {at = at.duplicate(), tried = _tried.duplicate()}


func from_save(kept: Dictionary) -> void:
	at = kept.get("at", {}).duplicate()
	_tried = kept.get("tried", {}).duplicate()
	_looked = 0.0
	_squad.goes_into = at.get("place", "")
