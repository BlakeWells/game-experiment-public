class_name ElbowRoom
extends RefCounted
## Nobody stands inside somebody else (`game.alife.elbow_room`). Every EVERY seconds it looks at everybody who stands in a place that
## is loaded. Of two who are closer together than GAP one takes a few steps to the nearest free spot: a child before a grown-up,
## and whoever has nothing to do before whoever works or fights. Residents who talk to each other go on talking. Whoever is led, tended or held stays where they are put,
## and the others make room for them. Where they went to counts as their spot while they rest, see Band._rest.

const GAP := 34.0
const EVERY := 0.4
## Seconds for those few steps, then they give up.
const TAKES := 4.0
const STANDING := [Soldier.Does.STANDS, Soldier.Does.LISTENS, Soldier.Does.AIMS, Soldier.Does.GUARDS]

## By person: {place, x, left}: they are on the way there.
var _goes := {}
## By person: {place, instead, x}: they rest at x instead.
var _rests := {}
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	for all: Dictionary in [_goes, _rests]:
		for one: Variant in all.keys():
			if not is_instance_valid(one):
				all.erase(one)
	var by_place := {}
	for one: Folk in _game.alife.alive():
		if one.does in STANDING + [Soldier.Does.WORKS, Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS]:
			(by_place.get_or_add(one.place, []) as Array).append(one)
	for place: String in by_place:
		if by_place[place].size() > 1 and _game.is_loaded(place):
			_look_at(by_place[place])


func _look_at(all: Array) -> void:
	var rank := {}
	for i in all.size():
		rank[all[i]] = _rank(all[i]) * 100 + i
	all.sort_custom(func(a: Folk, b: Folk) -> bool: return rank[a] < rank[b])
	var taken := []
	for one: Folk in _goes: # spots that somebody walks to right now
		if one.place == all[0].place and not one in all:
			taken.append(_goes[one].x)
	for one: Folk in all:
		var x: float = _goes[one].x if _goes.has(one) else one.x
		if _is_free(taken, x, GAP - 6.0) or rank[one] < 100:
			taken.append(x)
			continue
		var to := _spot_near(one, taken)
		if not is_nan(to):
			_goes[one] = {place = one.place, x = to, left = TAKES}
			taken.append(to)


## 0 for those who stay where they are.
func _rank(one: Folk) -> int:
	var alife := _game.alife
	var band := alife.band_of(one)
	if band == null or not one.does in STANDING or one.is_busy() or one.is_talking() or one.low() > 0.0 or one.yields.is_on() \
		or _game.medics.uses(one) or _game.medics.holds(one) or _game.squad.rescue.has(one) or alife.custody.has(one) or alife.holding.has(one) or alife.partners.has(one) or alife.arrests.has(one) or alife.stops.holds(one):
		return 0
	return 3 if one.is_child() else 1 if one.is_in_fight() or band.wants == Band.Wants.DO else 2


static func _is_free(taken: Array, x: float, gap := GAP) -> bool:
	return taken.all(func(other: float) -> bool: return absf(other - x) >= gap)


## NAN when there is no room on either side.
func _spot_near(one: Folk, taken: Array) -> float:
	var level := _game.place_called(one.place)
	var best := NAN
	for other: float in taken:
		for side: float in [-1.0, 1.0]:
			var x := other + side * GAP
			if x < level.walk_from + 12.0 or x > level.walk_to - 12.0 or absf(level.to_stand(x) - x) > 1.0 or not _is_free(taken, x, GAP - 1.0):
				continue
			if (is_nan(best) or absf(x - one.x) < absf(best - one.x)) and Walking.shut_between(_game, one.place, one.x, x) == null:
				best = x
	return best


func has(one: Folk) -> bool:
	return _goes.has(one)


## True while somebody takes those steps instead of what else they would do.
func works(one: Folk, delta: float) -> bool:
	if not _goes.has(one):
		return false
	var to: Dictionary = _goes[one]
	to.left -= delta
	if to.place != one.place or to.left <= 0.0:
		_goes.erase(one)
		return false
	if not one.go(to.x, Person.WALKS, delta):
		return true
	_goes.erase(one)
	var band := _game.alife.band_of(one)
	if band and band.wants == Band.Wants.REST and band.home:
		_rests[one] = {place = one.place, instead = band.rests_at(one)[1], x = to.x}
	one.start(Soldier.Does.STANDS)
	return false


## Where they rest: `at` as Band has it, or the spot beside it for which they made room.
func instead_of(one: Folk, at: Array) -> Array:
	var aside: Dictionary = _rests.get(one, {})
	if aside.is_empty():
		return at
	if aside.place != at[0] or absf(aside.instead - at[1]) > 1.0:
		_rests.erase(one)
		return at
	return [at[0], aside.x]
