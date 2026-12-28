class_name CorpseGas
extends RefCounted
## The gas that bodies give off, all over the building, seen or not. A day after somebody died it comes out of them, and with
## every further day it reaches one place more: the next room, hall or landing, through shut doors as well. Bodies that lie in the
## same place add up, from level 1 to level 3. What the levels do to somebody is up to ToxicAir.
##
## Under the open sky it blows away. A body that is moved starts anew where it is put down, and one that was eaten to the bones
## gives off nothing.

## Hours after the death until the first of it comes out, and until it reaches one place more.
const STARTS_AFTER := 24.0
const SPREADS_EVERY := 24.0
## Hours after that until the body has dried out.
const LASTS := 168.0
const MOST := 3
## So many places away from the pile it is one level thinner, and as many again one more. Never less than level 1.
const THINS_EVERY := 2
## In a bag it stays, and the body does not change in there either: once something tears it open it goes on as it was. Under a sheet all of that takes longer.
const COVERED := 0.5
## Levels in an hour that it rises, and goes down again once nothing feeds it.
const RISES := 0.5
const CLEARS := 0.25
## Hours between two looks at all bodies, and how many of them are worked out at once at the most.
const LOOKS := 0.25
const STEP := 1.0

## How thick it is, by place: from 0 to 3, in between while it comes or goes.
var thick := {}
## Of each body, by its id: {place, dead = hours since it died, here = hours for which it has given off gas in that place}.
var bodies := {}
var _last := -1.0
var _game: Game


func setup(game: Game) -> void:
	_game = game


## The level there: 0 is clean air.
func level_in(path: String) -> int:
	return int(thick.get(path, 0.0) + 0.5)


## Up to that hour, however long it is since the last time.
func run(now: float) -> void:
	if _last < 0.0 or now < _last:
		_last = now
		_look(0.0)
		return
	if now - _last < LOOKS:
		return
	while now - _last > 0.001:
		var hours := minf(now - _last, STEP)
		_last += hours
		_look(hours)


func _look(hours: float) -> void:
	_age(hours)
	var goes_to := reach()
	for path: String in goes_to:
		if not thick.has(path):
			thick[path] = 0.0
	for path: String in thick.keys():
		var to: float = goes_to.get(path, 0)
		thick[path] = move_toward(thick[path], to, hours * (RISES if to > thick[path] else CLEARS))
		if thick[path] <= 0.0 and to == 0.0:
			thick.erase(path)


func _age(hours: float) -> void:
	var lying := {}
	for one in _game.carrion.all():
		lying[one.id] = true
		var body: Dictionary = bodies.get_or_add(one.id, {place = one.place, dead = 0.0, here = 0.0})
		if body.place != one.place:
			body.place = one.place
			body.here = 0.0
		if one.body.bagged:
			body.here = 0.0
			body.dry = true
			continue
		var goes_by := hours * (COVERED if one.body.covered else 1.0)
		var had: float = body.dead
		body.dead += goes_by
		if body.dead >= STARTS_AFTER:
			body.here += minf(goes_by, body.dead - maxf(had, STARTS_AFTER))
		body.dry = not one.is_food() or body.dead > STARTS_AFTER + LASTS
	for id: String in bodies.keys():
		if not lying.has(id): # it got up
			bodies.erase(id)


func gives_off(body: Dictionary) -> bool:
	return body.dead >= STARTS_AFTER and not body.get("dry", false) and not _blows_away(body.place)


## How bad it gets everywhere as the bodies lie now, by place.
func reach() -> Dictionary:
	var piles := {}
	for body: Dictionary in bodies.values():
		if gives_off(body):
			var pile: Array = piles.get_or_add(body.place, [0, 0.0])
			pile[0] += 1
			pile[1] = maxf(pile[1], body.here)
	var all := {}
	for from: String in piles:
		var level := mini(MOST, piles[from][0])
		var edge := [from]
		var seen := {from: true}
		for far in int(piles[from][1] / SPREADS_EVERY) + 1:
			var next := []
			for path: String in edge:
				all[path] = maxi(all.get(path, 0), maxi(1, level - far / THINS_EVERY))
				for way: Array in _game.building.ways(path):
					if not seen.has(way[0]) and _gets_through(path, way):
						seen[way[0]] = true
						next.append(way[0])
			edge = next
	return all


## Through doors, round corners and up and down stairs, and through a grille only when it is off.
func _gets_through(path: String, way: Array) -> bool:
	if _blows_away(way[0]):
		return false
	match way[3]:
		Building.Way.RISER: return false
		Building.Way.STAIRS: return not Building.is_shaft(path, way[0])
		Building.Way.VENT: return _game.building.vents_from(path).any(func(vent: Array) -> bool: return vent[2] == way[0] and vent[3] == way[1] and vent[1] == "open")
	return true


static func _blows_away(path: String) -> bool:
	return Building.is_outside(path) or Building.is_site(Building.short(path))


func to_save() -> Dictionary:
	return {bodies = bodies.duplicate(true), thick = thick.duplicate(), last = _last}


## Older games only kept [place, since which hour] for each body.
func from_save(kept: Dictionary) -> void:
	bodies.clear()
	thick.clear()
	_last = -1.0
	if kept.has("bodies"):
		bodies = kept.bodies.duplicate(true)
		thick = kept.thick.duplicate()
		_last = kept.last
		return
	for id: String in kept:
		var hours := maxf(0.0, _game.traces.now() - kept[id][1])
		bodies[id] = {place = kept[id][0], dead = hours, here = maxf(0.0, hours - STARTS_AFTER)}
