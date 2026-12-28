class_name ItsVisit
extends RefCounted
## The Mimic comes to a room in which somebody picked up, or to one that it suspects (see ItsHunt), and searches it from one end to the other: under tables, behind sofas,
## in the bathroom, upstairs. The closets it leaves out, until it has been fooled like that once. Then it goes out
## through the vent. A noise elsewhere, a fight or somebody it sees comes first; afterwards it goes on where it was.

## How fast it comes and searches, and how far apart the spots are where it stops.
const COMES := 66.0
const SEARCHES := 74.0
const APART := 250.0
const BESIDE := 60.0
## Seconds that it stands at each, and where somebody could be hiding.
const STANDS := 1.1
const LOOKS := 1.9
## How near it has to be to whoever hides there.
const REACHES := 90.0
## It breaks the door in. After so many times that it had to stop it gives up, and after so many hours in any case.
const DOOR_TRIES := 9
const LASTS := 4.0
## How long it stays away from that room afterwards, in seconds.
const LEAVES_ALONE := 150.0
## Hours that it has for each spot, so that it gets through a large flat, too.
const FOR_EACH := 0.05
const GOES_ON := [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.GO, Mimic.State.SEARCH, Mimic.State.LEAVE, Mimic.State.OFF, Mimic.State.TRACK, Mimic.State.LURK, Mimic.State.CALL]

var is_on := false
## Path of the room, whether the closets are searched too, and "come", "search" or "leave".
var room := ""
var with_closets := false
var phase := ""
## What is left to look at: {place, x, kind, node}. `kind` is "", "under" or "closet".
var spots := []
var _until := 0.0
var _tries := 0
var _banged := false
var _stands := 0.0
var _clip := "listen"
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func begin(where: String, closets: bool, lasts := LASTS) -> void:
	is_on = true
	room = where
	with_closets = closets
	phase = "come"
	spots = []
	_tries = 0
	_banged = false
	_stands = 0.0
	_until = _game.traces.now() + lasts


## It is in there already, by the grille.
func is_inside() -> void:
	phase = "search"
	spots = plan()
	_until = maxf(_until, _game.traces.now() + FOR_EACH * (spots.size() + 2))


## Takes it up again whenever nothing else is going on.
func mind() -> void:
	if not is_on:
		return
	if _game.traces.now() > _until:
		end()
		return
	if _it.state == Mimic.State.BANG:
		_banged = true
		return
	if not _it.state in GOES_ON or _it._lured or _it._after_men or _it._beaten or _it.is_hurt() or _it.roused >= 1.0 and _it.sure > 0.3 or _it.habit() == "asleep":
		return
	if _banged:
		_banged = false
		_tries += 1
		if _tries > DOOR_TRIES:
			end()
			return
	_it.calm = 0.0
	_it._search = 0.0
	_it._floor = _game.building.floor_of(room)
	_it._visit = maxf(_it._visit, 60.0)
	_it.state = Mimic.State.VISIT


func do(delta: float) -> void:
	if not is_on:
		_it._next_walk()
		return
	if _it.is_here() and _it.roused >= 1.0 and _it._has_them():
		_it._hunt()
		return
	if _finds_people():
		return
	match phase:
		"come": _come(delta)
		"search": _search(delta)
		"leave": _leave(delta)


## Somebody else is in there. That is whom it came for.
func _finds_people() -> bool:
	return _game.alife.alive().any(func(one: Folk) -> bool:
		return one.place == _it.place and _it.senses.since(one.id_of()) < 1.0) and _it.attack_men()


func _come(delta: float) -> void:
	_it._play("walk")
	var there := _it._move(Building.ROOMS[Building.short(room)][3], room, COMES, delta)
	if _it.state != Mimic.State.VISIT:
		return
	if _it.place == room:
		is_inside()
	elif there: # no way there
		end()


## Every spot in there, from where it stands to the nearer end and then to the other. Upstairs comes last.
func plan() -> Array:
	var up := []
	for storey: String in Building.UPSTAIRS:
		if Building.place(Building.UPSTAIRS[storey][0]) == room:
			up.append_array(_plan_of(Building.place(storey), _it.x if _it.place == Building.place(storey) else Building.UPSTAIRS[storey][2]))
	if _it.place != room and up: # it is up there already
		return up + _plan_of(room, Building.UPSTAIRS[Building.short(_it.place)][1])
	var all := _plan_of(room, _it.x) + up
	return all


func _plan_of(where: String, from: float) -> Array:
	var level := _game.place_called(where)
	var found := []
	for node in level.get_children():
		if node.is_queued_for_deletion():
			continue
		if node is Sprite2D and node.visible and Cover.words_for(Hauling.picture_of(node)) != "":
			found.append({place = where, x = Hauling.box_of(node).get_center().x, kind = "under", node = node})
		elif with_closets and node is Closet and not node.bare:
			found.append({place = where, x = node.position.x - 14.0, kind = "closet", node = node})
	var x := level.walk_from + BESIDE
	while x < level.walk_to - BESIDE + APART:
		var at := minf(x, level.walk_to - BESIDE)
		if not found.any(func(spot: Dictionary) -> bool: return absf(spot.x - at) < APART * 0.4):
			found.append({place = where, x = at, kind = "", node = null})
		x += APART
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	var left := found.filter(func(spot: Dictionary) -> bool: return spot.x < from)
	var right := found.filter(func(spot: Dictionary) -> bool: return spot.x >= from)
	left.reverse()
	return left + right if from - level.walk_from < level.walk_to - from else right + left


func _search(delta: float) -> void:
	if _stands > 0.0:
		_stands -= delta
		_it._play(_clip)
		return
	if spots.is_empty():
		phase = "leave"
		return
	var spot: Dictionary = spots[0]
	_it._play("walk")
	if not _it._move(spot.x, spot.place, SEARCHES, delta) or _it.state != Mimic.State.VISIT:
		return
	spots.pop_front()
	if _it.place != spot.place or spot.node != null and not is_instance_valid(spot.node):
		return
	_clip = "listen"
	_stands = STANDS
	if spot.kind == "closet":
		_it._closet = spot.node
		_it._wait = Mimic.OPENS
		_it._face(spot.node.position.x)
		_it.state = Mimic.State.OPEN
	elif spot.kind == "under":
		_clip = "sniff"
		_stands = LOOKS
		if _it.is_here() and _game.cover and _game.cover.hides() and _game.cover.sprite == spot.node and _it.gap() < REACHES:
			_it._notice(_game.survivor.world_x, 1.6)
			_it._grab()


func _leave(delta: float) -> void:
	var name := Building.short(room)
	var building := _game.building
	var duct := Building.place(building.duct_of(name)) if Building.VENTS.has(name) and not building.is_welded(name) else ""
	if _it.place == duct:
		end()
		return
	if duct == "":
		end()
		return
	building.known_vents[name] = true
	_it._play("walk")
	if _it.place == room: # through this one, not round by the hall
		for vent: Array in building.vents_from(room):
			if vent[1] in ["open", "loose", "tight"]:
				_it._way_on = [vent[2], vent[3], vent[4], Building.Way.VENT]
				_it._way_for = [room, duct]
				_it._way_old = 0.0
	if _it._move(Building.VENTS[name][2], duct, SEARCHES, delta) and _it.state == Mimic.State.VISIT and _it.place != duct:
		end()


func end() -> void:
	is_on = false
	spots = []
	_it._looked_in[room] = LEAVES_ALONE
	if phase == "leave":
		_it.hunt.looked_through(room)
	elif phase == "search": # not everywhere, but it does not climb in again at once
		_it.hunt.looked_into(room)
	_it._visit = minf(_it._visit, 20.0)
	if _it.state != Mimic.State.VISIT:
		return
	if Building.is_duct(_it.place):
		_it._leave_duct(Building.short(room))
	else:
		_it._next_walk()


func to_save() -> Dictionary:
	return {on = is_on, room = room, with_closets = with_closets, phase = phase, until = _until, tries = _tries}


## It begins to search again from where it is.
func from_save(kept: Dictionary) -> void:
	is_on = kept.get("on", false) and Building.ROOMS.has(Building.short(kept.get("room", "")))
	room = kept.get("room", "")
	with_closets = kept.get("with_closets", false)
	phase = "leave" if kept.get("phase", "") == "leave" else "come"
	_until = kept.get("until", 0.0)
	_tries = kept.get("tries", 0)
