class_name WorkLights
extends RefCounted
## How soldiers, officers and residents light what they work on (`game.work_lights`). Whoever starts on something that takes a while
## in the dark first sees to a light: they switch on one that stands there, give it new batteries, or set up one that they carry, a
## little behind them. Once the work is done they take theirs along again. Without any they do what they always did, see
## Glowsticks.lights_work. The lights are those of SetLights, so everybody else sees by them too, and the Mimic does not like them.
##
## Whatever counts as such work asks `lights` in every frame and lets its own work rest while that is true, and `packs_up` in the same
## way once it is through. Soldiers carry theirs in `kit.work_light`, as what is left in its batteries, everybody else in their pack.

const THEIRS := "work_light"
## Seconds that it takes to set one up, to switch it on, to give it new batteries, and to fold it up again.
const TAKES := {set = 4.0, on = 0.8, fill = 3.0, take = 2.6}
## How far they go for one that stands there already, and to fetch their own.
const GOES_FOR := 300.0
const FETCHES := 420.0
## So far behind them they look for a spot, and so far from it they kneel.
const BEHIND := 70.0
const ARM := 26.0
## So close to a light somebody still works by it.
const WORKS_BY := 320.0
## Seconds after which they let it be, and hours until they try again. Whoever has not gone on for so many hours was called away.
const GIVES_UP := 14.0
const AGAIN := 0.2
const STALE := 0.01
const LOUD := 0.25
const SET_UP := ["Hold on. Light first.", "Can't see a thing. Light first.", "Let's have some light on this."]

## What hands are busy with, by id: {what, row or item and spot, x, from, side, left, since, at}.
var _hands := {}
var _looked := {}
var _tried := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Call in every frame while they work somewhere. True while they see to the light instead.
func lights(one: Soldier, delta: float) -> bool:
	if goes_on(one, delta):
		return true
	var now := _game.traces.now()
	var id := one.id_of()
	if absf(now - _looked.get(id, -INF)) < Glowsticks.LOOKS_EVERY:
		return false
	_looked[id] = now
	if not _is_dark_for(one):
		return false
	var next := _finds(one) if absf(now - _tried.get(id, -INF)) > AGAIN and not is_seen_to(one) else {}
	if next.is_empty():
		_game.glowsticks.lights_work(one)
		return false
	_begins(one, next)
	return true


## Call in every frame once the work is done. True until they have theirs back.
func packs_up(one: Soldier, delta: float) -> bool:
	if goes_on(one, delta):
		return true
	if absf(_game.traces.now() - _tried.get(one.id_of(), -INF)) < AGAIN or is_seen_to(one):
		return false
	for found: Array in _game.set_lights.all(one.place):
		var row: Array = found[1]
		if row[4].get("work", false) and _is_ours(row[4].by, one) and _has_room(one) and absf(SetLights.middle_of(row) - one.x) < FETCHES \
				and DeedsOfSetLights.can_get_to(_game, one, SetLights.middle_of(row)) and not is_needed(one.place, row, one):
			_begins(one, {what = "take", row = row, x = SetLights.middle_of(row)})
			return true
	return false


## The same for whoever is at it already: what they began they finish, unless something else came up in between.
func goes_on(one: Soldier, delta: float) -> bool:
	var id := one.id_of()
	if not _hands.has(id):
		return false
	var it: Dictionary = _hands[id]
	var now := _game.traces.now()
	it.since += delta
	if absf(now - it.at) > STALE or it.place != one.place or it.since > GIVES_UP or it.has("row") and not _stands(it):
		if it.since > GIVES_UP:
			_tried[id] = now
		_hands.erase(id)
		_rests(one)
		return false
	it.at = now
	if it.left <= 0.0: # back to the work
		if not _goes(one, it.from, delta):
			return true
		one.facing = it.side
		_hands.erase(id)
		return false
	if not it.beside:
		it.beside = _goes(one, _kneels_at(one, it), delta)
		return true
	one.facing = signf(it.x - one.x) if absf(it.x - one.x) > 1.0 else one.facing
	var pose := "low" if it.what in ["set", "take"] or it.row[2] > 230.0 else "search"
	if one.does != Soldier.Does.WORKS or one is Civilian and one.pose != pose:
		one.start(Soldier.Does.WORKS)
		if one is Civilian:
			one.pose = pose
		if it.what != "on":
			_sounds(one, "screw" if it.what in ["set", "take"] else "soft")
	it.left -= delta
	if it.left <= 0.0:
		_does(one, it)
		_rests(one)
		if it.what == "take": # there is nothing to go back to
			_hands.erase(id)
			return false
	return true


## Whether somebody works by that light right now, besides `but` and those who are through with it together with them.
func is_needed(place: String, row: Array, but: Soldier = null) -> bool:
	var x := SetLights.middle_of(row)
	return _everybody().any(func(one: Soldier) -> bool: return one != but and one.place == place and not (but is Civilian and _is_ours(one.id_of(), but)) and one.does == Soldier.Does.WORKS and absf(one.x - x) < WORKS_BY and not _hands.has(one.id_of()))


## For the console and Behavior: what they do with it, or "".
func words(one: Soldier) -> String:
	if not _hands.has(one.id_of()) or absf(_game.traces.now() - _hands[one.id_of()].at) > STALE:
		return ""
	return {set = "Setting up a work light", on = "Switching a light on", fill = "Putting batteries into a light", take = "Folding up the work light"}[_hands[one.id_of()].what]


## What one of the soldiers takes along when he has been where there is more of everything.
static func issue(man: Soldier) -> void:
	if man.look in ["james", "conner"]:
		man.kit[THEIRS] = 1.0


# --- what they look at ----------------------------------------------------------------------------------------------------

func _is_dark_for(one: Soldier) -> bool:
	return _game.squad.is_dark(one.place) and Senses.lamps_at(_game, one.place, one.x) < Glowsticks.TOO_DARK


func _finds(one: Soldier) -> Dictionary:
	var near := func(wanted: Callable) -> Array:
		var best := []
		for found: Array in _game.set_lights.all(one.place):
			var x := SetLights.middle_of(found[1])
			if found[1][4].id != SetLights.WARNER and absf(x - one.x) < GOES_FOR and wanted.call(found[1][4]) and DeedsOfSetLights.can_get_to(_game, one, x) and (best.is_empty() or absf(x - one.x) < absf(SetLights.middle_of(best) - one.x)):
				best = found[1]
		return best
	var ready: Array = near.call(func(about: Dictionary) -> bool: return not about.on and about.charge > 0.0)
	if ready:
		return {what = "on", row = ready, x = SetLights.middle_of(ready)}
	if _batteries(one):
		var empty: Array = near.call(func(about: Dictionary) -> bool: return SetLights.charge_of(about) <= 0.0)
		if empty:
			return {what = "fill", row = empty, x = SetLights.middle_of(empty)}
	var item := _carried(one)
	if item == null:
		return {}
	var spot := DeedsOfSetLights.spot_for(_game, one, item.id, one.x - one.facing * BEHIND)
	return {what = "set", item = item, spot = spot, x = spot[0]} if spot else {}


## The best one that they have with them and that burns, or could.
func _carried(one: Soldier) -> Item:
	if one is not Civilian:
		if one.kit.get(THEIRS, 0.0) <= 0.0:
			return null
		var theirs := Item.new(THEIRS)
		theirs.charge = one.kit[THEIRS]
		return theirs
	var best: Item = null
	for code: String in one.pack:
		if not SetLights.ALL.has(code.get_slice(":", 0)) or code.begins_with(SetLights.WARNER):
			continue
		var item := Item.new(code)
		if (item.charge > 0.0 or _batteries(one)) and (best == null or SetLights.ALL[item.id].sees.y > SetLights.ALL[best.id].sees.y):
			best = item
	return best


## Whoever of them stands here and has batteries, or null.
func _batteries(one: Soldier) -> Civilian:
	if one is not Civilian:
		return null
	for other: Folk in (one.living().band.members if one.living() else [one]):
		if other is Civilian and other.place == one.place and "batteries" in other.pack:
			return other
	return null


## Soldiers and officers share theirs, everybody else only with those they live with.
func _is_ours(by: String, one: Soldier) -> bool:
	if one is not Civilian:
		return _game.squad.men.any(func(man: Soldier) -> bool: return man.id_of() == by)
	return by == one.id_of() or one is Officer and _game.alife.person(by) is Officer or one.living() != null and one.living().band.members.any(func(other: Folk) -> bool: return other.id_of() == by)


func _has_room(one: Soldier) -> bool:
	return one is Civilian or not one.kit.has(THEIRS)


func _everybody() -> Array:
	return _game.squad.men + _game.alife.people.filter(func(one: Folk) -> bool: return one.is_out())


## Somebody else sees to a light here. One is enough, so the others wait for whoever sees to it.
func is_seen_to(one: Soldier) -> bool:
	return _hands.keys().any(func(id: String) -> bool: return id != one.id_of() and _hands[id].place == one.place and absf(_game.traces.now() - _hands[id].at) < STALE and absf(_hands[id].x - one.x) < WORKS_BY)


func _stands(it: Dictionary) -> bool:
	return it.left <= 0.0 or _game.set_lights.all(it.place).any(func(found: Array) -> bool: return is_same(found[1], it.row))


# --- what they do ---------------------------------------------------------------------------------------------------------

func _begins(one: Soldier, it: Dictionary) -> void:
	it.merge({place = one.place, from = one.x, side = one.facing, left = TAKES[it.what], since = 0.0, at = _game.traces.now(), beside = false})
	_hands[one.id_of()] = it
	_rests(one)
	if it.what == "set" and one is Civilian and one is not Officer and randf() < 0.5:
		one.say(SET_UP.pick_random(), "set_light", 6.0)


func _kneels_at(one: Soldier, it: Dictionary) -> float:
	return one.x if absf(it.x - one.x) <= ARM + 2.0 else it.x + signf(one.x - it.x) * ARM


func _goes(one: Soldier, x: float, delta: float) -> bool:
	var to := _game.place_called(one.place).to_stand(x)
	return one.go(to, Person.WALKS, delta) if one is Folk else one.walk_to(to, Person.WALKS, delta)


func _rests(one: Soldier) -> void:
	if one is Civilian:
		one.pose = ""
	if one.does == Soldier.Does.WORKS:
		one.start(Soldier.Does.STANDS)


func _does(one: Soldier, it: Dictionary) -> void:
	match it.what:
		"on":
			SetLights.turn(it.row[4], true)
			_marks(one, it.row)
		"fill":
			var whose := _batteries(one)
			if whose:
				whose.loses("batteries")
				SetLights.fill(it.row[4])
				SetLights.turn(it.row[4], true)
				_marks(one, it.row)
		"set":
			var item: Item = it.item
			if one is not Civilian:
				one.kit.erase(THEIRS)
			else:
				one.loses(one.pack.filter(func(code: String) -> bool: return Item.new(code).code() == item.code()).front())
			if item.charge <= 0.0:
				_batteries(one).loses("batteries")
				item.charge = 1.0
			_marks(one, DeedsOfSetLights.put(_game, one, item, it.spot))
		"take":
			var item := _game.set_lights.remove(it.place, it.row)
			if one is Civilian:
				one.gets(item.code())
			else:
				one.kit[THEIRS] = item.charge
	_game.sounds.play_from(one.place, "soft" if it.what == "take" else "switch", _game, one.x, 0.3)


## Only what is their own they take along afterwards, and nobody packs up what stands in a home.
func _marks(one: Soldier, row: Array) -> void:
	if _is_ours(row[4].by, one) and not (one is Civilian and one.living() and one.place == one.living().home_path()):
		row[4].work = true


func _sounds(one: Soldier, sound: String) -> void:
	_game.sounds.play_from(one.place, sound, _game, one.x, LOUD)
	_game.hint_from(one.place, one.x, LOUD)
	if one._is_heard_by_mimic():
		_game.mimic.hear_people(one.place, one.x, LOUD, one.id_of())
