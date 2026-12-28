class_name BloodySoles
extends Node
## Whoever walks through the blood of a body has it under their feet, and leaves prints for some steps, each fainter than
## the last: the survivor, the soldiers, all other people, the converts and the mimic, also where nobody sees them. The
## prints are marks like any other, kind "bloody", see Traces. The mimic's are its own long feet, in red, see `under`.

## How far to each side of its middle a body bleeds.
const POOL := 44.0
## From a body that still bleeds, from an old one or one that was eaten, and the part of that when it is under a sheet.
const STEPS := 16
const STEPS_OLD := 8
const COVERED := 0.5
const STRIDE := 36.0
## Whoever sneaks puts the feet down with care: one step in so many leaves a print.
const SNEAKS := 2
## The first print from fresh blood, and the last one.
const STRONG := Vector2(1.0, 0.25)
## Whoever is suddenly further away than this did not walk there.
const JUMP := 200.0
## Seconds until it looks again where the bodies lie.
const LOOKS := 0.5
const LIES := [Soldier.Does.HELD, Soldier.Does.FALLS, Soldier.Does.DOWN, Soldier.Does.DEAD, Soldier.Does.CLIMBS, Soldier.Does.LANDS]

## For everybody by their id: place, x, left (steps) and to_go (pixels to the next print).
var _walks := {}
## For each place the bodies in it: [x, steps].
var _bodies := {}
var _looks := 0.0
var _game: Game


func setup(game: Game) -> void:
	_game = game


func _process(delta: float) -> void:
	_looks -= delta
	if _looks <= 0.0:
		_looks = LOOKS
		look()
	var survivor := _game.survivor
	if not survivor.is_hiding():
		walk("player", _game.level.scene_file_path, survivor.world_x, survivor.crouching, Stats.leaves())
	for one: Soldier in _game.alife.everybody():
		if one.is_out() and not one.is_carried and not one.does in LIES:
			walk(one.id_of(), one.place, one.x, one is Folk and one._sneaks)
	for one: Convert in _game.converts.alive():
		walk(one.id_of(), one.place, one.x)
	if _game.mimic.state != Mimic.State.AWAY:
		walk(Mind.IT, _game.mimic.place, _game.mimic.x)


## Where the bodies lie now.
func look() -> void:
	_bodies.clear()
	for one in _game.carrion.all():
		if one.body.bagged:
			continue
		_bodies.get_or_add(one.place, []).append([one.x, roundi((STEPS if one.is_fresh() else STEPS_OLD) * (COVERED if one.body.covered else 1.0))])


## Somebody is at this spot now. `leaves` is less than 1 for those who take care.
func walk(id: String, place: String, x: float, sneaks := false, leaves := 1.0) -> void:
	var one: Dictionary = _walks.get_or_add(id, {place = place, x = x, left = 0, to_go = 0.0})
	var from: float = one.x if one.place == place else x
	one.place = place
	one.x = x
	if from == x or absf(x - from) > JUMP or Building.is_duct(place) or not _game.building.knows(place):
		return
	var clear := from # of the last body on the way
	var side := signf(x - from)
	for body: Array in _bodies.get(place, []):
		if maxf(from, x) > body[0] - POOL and minf(from, x) < body[0] + POOL:
			one.left = maxi(one.left, body[1])
			one.to_go = 0.0
			clear = maxf(clear * side, body[0] * side + POOL) * side
	if id == Mind.IT: # it says itself when it takes a step
		return
	var walked := (x - clear) * side # still in the blood when that is less than nothing
	while one.left > 0 and walked >= one.to_go:
		walked -= one.to_go
		_game.traces.add(place, x - side * walked, "bloody", _strong(one.left), side, id)
		_step(one, sneaks)
		one.to_go = STRIDE * (SNEAKS if sneaks else 1) / leaves
	one.to_go -= maxf(walked, 0.0)


## How much blood is under the feet of somebody who takes a step, from 0 to 1. The next step has less.
func under(id: String) -> float:
	var one: Dictionary = _walks.get(id, {})
	if one.is_empty() or one.left <= 0:
		return 0.0
	var strong := _strong(one.left)
	_step(one, false)
	return strong


func _step(one: Dictionary, sneaks: bool) -> void:
	one.left = maxi(0, one.left - (SNEAKS if sneaks else 1))


func _strong(left: int) -> float:
	return lerpf(STRONG.y, STRONG.x, float(left) / STEPS)


## The shoes were washed.
func clean(id: String) -> void:
	if _walks.has(id):
		_walks[id].left = 0
