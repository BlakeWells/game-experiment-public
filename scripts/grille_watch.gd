class_name GrilleWatch
extends RefCounted
## The Mimic works on a grille that is welded shut, and the officers get ready for it (`game.alife.grille_watch`). It takes its time
## and is loud, so whoever hears it goes there, stands back, and has the gun on the grille when it comes through. They know only
## what they hear: Alife.noise with the sound SOUND. When it is quiet again for a while they go back to what they were at.

const SOUND := "weld"
## How far from the grille they stand, and how far from each other.
const STANDS_OFF := 250.0
const APART := 46.0
## Seconds without a sound until they let it be.
const QUIET := 12.0

## Where it is: {place, x}, or {} while nothing is wrong. There is one of it.
var at := {}
## The ids of those who know, in the order in which they heard it.
var _know := []
var _since := 0.0
var _said_ready := false
var _game: Game


func _init(game: Game) -> void:
	_game = game


## One of them heard it. The first one calls it out, and whoever stands in the same place knows it then as well.
func is_heard_by(one: Officer, place: String, x: float) -> void:
	if _game.building.floor_of(place) != _game.building.floor_of(one.place) or not one.is_fit():
		return
	if at.is_empty() or at.place != place or absf(at.x - x) > 60.0:
		at = {place = place, x = x}
		_know.clear()
		_said_ready = false
	_since = 0.0
	if one.id_of() in _know:
		return
	_know.append(one.id_of())
	if _know.size() > 1:
		return
	one.say(PoliceTalk.AT_THE_GRILLE.pick_random(), "", 0.0)
	for other: Folk in _game.alife.alive():
		if other is Officer and other != one and other.place == one.place and other.is_fit() and other.is_awake() and not other.id_of() in _know:
			_know.append(other.id_of())


func holds(one: Person) -> bool:
	return not at.is_empty() and one is Officer and one.id_of() in _know and one.is_fit()


## One step of getting there, or of waiting with the gun up. False when they are at something else.
func works(one: Folk, band: Band, delta: float) -> bool:
	if not holds(one) or not one.can_shoot():
		return false
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	var stand := spot_of(one)
	if one.place != at.place or absf(one.x - stand) > 8.0:
		if band.travel(one, at.place, stand, Person.RUNS, delta) and one.place != at.place: # there is no way
			_know.erase(one.id_of())
		return true
	if (one as Officer).fills_up():
		return true
	one.facing = signf(at.x - one.x)
	if not one.does in [Soldier.Does.AIMS, Soldier.Does.RELOADS]:
		one.start(Soldier.Does.AIMS)
	if not _said_ready:
		_said_ready = true
		one.say(PoliceTalk.READY_FOR_IT.pick_random(), "", 0.0)
	return true


## On the side with more room, one behind the other.
func spot_of(one: Folk) -> float:
	var wide := _game.building.width(at.place)
	var side := 1.0 if at.x < wide / 2.0 else -1.0
	return clampf(at.x + side * (STANDS_OFF + APART * _know.find(one.id_of())), 60.0, wide - 60.0)


func run(delta: float) -> void:
	if at.is_empty():
		return
	_since += delta
	if _since < QUIET:
		return
	for id: String in _know:
		var one := _game.alife.person(id)
		if one and one.is_fit() and one.place == at.place and not one.is_in_fight():
			one.say(PoliceTalk.GONE_QUIET.pick_random(), "", 0.0)
			break
	at = {}
	_know.clear()
