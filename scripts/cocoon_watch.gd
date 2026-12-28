class_name CocoonWatch
extends RefCounted
## What everybody makes of cocoons (`game.parasites.watch`). To those who made them they are worth protecting: one convert that has nothing
## else to do keeps watch at each of them, and when one is hurt the Mimic and the converts feel it, wherever they are, and come. That
## is part of the one mind they share. People only know what they see: something that hangs there and moves. Whoever has
## a gun shoots at it, until they have seen what comes then. That is the lesson "cocoons" in Mind.LESSONS, and it gets around like any other.

const THINKS := 1.0
## So many converts come when one is hurt, the one on watch first, and so far around its cocoon that one walks.
const COMES := 3
const ROUNDS := Vector2(50.0, 260.0)
## Hours that somebody counts one and one together after a cocoon was hurt.
const AFTER := 0.75
## How far off people notice one, how long they look at it first, how brave they have to be, and after so many shots they give it up.
const NOTICED_FROM := 430.0
const STARES := 1.4
const NERVE := 0.3
const SHOTS := 9
const AIMS := 1.1
const LINES := ["What is that thing? It's alive! Shoot it!", "Something is growing in there. I'm putting an end to it!", "It moves! That whole thing moves! Fire!"]
const KNOWS := ["Leave that cocoon alone. Shooting it brings the Mimic here.", "Don't shoot that cocoon. The Mimic comes when somebody hurts one."]
const LEARNED := ["It came because we shot that cocoon! Never again!", "The cocoon! It comes when you shoot the cocoon!"]

## [place, x, hour, {id of whoever was there: true}].
var hurts := []
## By person: {cocoon, since, shots}.
var shooters := {}
var _warned := {}
var _think := 0.0
var _all: Parasites
var _game: Game


func _init(game: Game, all: Parasites) -> void:
	_game = game
	_all = all


func run(delta: float) -> void:
	_think -= delta
	if _think > 0.0:
		return
	_think = THINKS
	_mind_guards()
	_mind_lessons()


# --- those who made it -----------------------------------------------------------------------------------------------------

func _mind_guards() -> void:
	for cocoon in _all.cocoons:
		if cocoon.who is Survivor or cocoon.does == Cocoon.Does.WRAPS:
			continue
		if not is_instance_valid(cocoon.guard) or not cocoon.guard.is_out() or cocoon.guard.own.guards != cocoon:
			cocoon.guard = _free_for(cocoon)
		if cocoon.guard:
			cocoon.guard.own.keeps_watch(cocoon)


## The nearest one that has nothing to do and gets there.
func _free_for(cocoon: Cocoon) -> Convert:
	var best: Convert = null
	var least := INF
	var number := _game.building.floor_of(cocoon.place)
	for one: Convert in _game.converts.alive():
		if one.own.guards or not one.own.is_idle():
			continue
		var far := 4.0 * absi(_game.building.floor_of(one.place) - number) + float(one.place != cocoon.place)
		if far < least and one.own.gets_to(cocoon.place, cocoon.x):
			least = far
			best = one
	return best


## Each shot counts, but they are called once and not for every pellet.
func is_hurt(cocoon: Cocoon, _by: Object) -> void:
	var now := _game.traces.now()
	var last: Array = hurts[-1] if hurts else []
	if last and last[0] == cocoon.place and now - last[2] < 0.02:
		return
	var there := {}
	for one: Person in _game.alife.everybody():
		if one.is_out() and one.is_awake() and one.place == cocoon.place:
			there[one.id_of()] = true
	if _game.level.scene_file_path == cocoon.place:
		there.player = true
	hurts.append([cocoon.place, cocoon.x, now, there])
	var come := 0
	var all := _game.converts.alive()
	all.sort_custom(func(a: Convert, b: Convert) -> bool: return _far(a, cocoon) < _far(b, cocoon))
	for one: Convert in all:
		if come < COMES and one.own.defends(cocoon.place, cocoon.x):
			come += 1
	_game.mimic.feels_cocoon(cocoon.place, cocoon.x)


func _far(one: Convert, cocoon: Cocoon) -> float:
	return -1.0 if one == cocoon.guard else 4.0 * absi(_game.building.floor_of(one.place) - _game.building.floor_of(cocoon.place)) + float(one.place != cocoon.place)


## Where whoever is on watch walks to next: [place, x, seconds].
func round_of(cocoon: Cocoon) -> Array:
	var off := randf_range(ROUNDS.x, ROUNDS.y) * (1.0 if randf() < 0.5 else -1.0)
	return [cocoon.place, clampf(cocoon.x + off, 60.0, _game.building.width(cocoon.place) - 60.0), randf_range(3.0, 9.0)]


# --- those who find it ---------------------------------------------------------------------------------------------------------

## Whoever was there when a cocoon was hurt and sees the Mimic soon after that knows why it came.
func _mind_lessons() -> void:
	var now := _game.traces.now()
	hurts = hurts.filter(func(one: Array) -> bool: return now - one[2] < AFTER)
	for one: Array in hurts:
		for id: String in one[3].keys():
			if id == "player":
				if _game.mimic.is_here() and not _game.mimic.looks_human() and _game.findings._makes_out(_game.mimic.x):
					one[3].erase(id)
					_game.findings._learn("cocoons", 1.0, "saw")
				continue
			var who := _game.alife.person(id)
			if who == null or not who.is_out() or who.mind == null:
				one[3].erase(id)
			elif who.is_awake() and who.mind.senses.has(Mind.IT):
				one[3].erase(id)
				if not who.mind.knows_that("cocoons") and who is Folk:
					who.say(LEARNED.pick_random(), "parasite", 0.2)
				who.mind.learn("cocoons", 1.0)


## Whoever has a gun and sees one. True while they are busy with it.
func works(one: Soldier, delta: float) -> bool:
	if _all.cocoons.is_empty() or not one.is_awake() or one.place == "":
		return false
	var it := _seen_by(one)
	if it == null:
		shooters.erase(one)
		return false
	if one.mind.knows_that("cocoons"):
		if one is Folk and not _warned.has(one.id_of()):
			_warned[one.id_of()] = true
			one.say(KNOWS.pick_random(), "parasite", 0.2)
		return false
	if one.out_of_ammo() or one is Folk and not (one as Folk).can_shoot() or one.mind.nerve() < NERVE:
		return false
	var looks: Dictionary = shooters.get_or_add(one, {cocoon = it, since = 0.0, shots = 0})
	if looks.cocoon != it:
		looks.merge({cocoon = it, since = 0.0, shots = 0}, true)
	if looks.shots >= SHOTS:
		return false
	if looks.since == 0.0:
		_game.speech.say(LINES.pick_random(), one, Speech.SHOUT)
	looks.since += delta
	one.facing = signf(it.x - one.x) if it.x != one.x else one.facing
	if one.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES, Soldier.Does.FALLS]:
		return true
	if not one.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
		one.start(Soldier.Does.AIMS)
	elif looks.since > STARES and one.is_ready() and one.fire():
		looks.shots += 1
		_shoots(one, it)
	return true


func soldiers_work(delta: float) -> bool:
	var busy := false
	for man: Soldier in _game.squad.everybody():
		if man.is_out() and not man.does in [Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.CARRIES]:
			busy = works(man, delta) or busy
	return busy


func _seen_by(one: Soldier) -> Cocoon:
	for cocoon in _all.cocoons:
		if cocoon.place == one.place and cocoon.does == Cocoon.Does.HANGS and cocoon.can_be_hit() and absf(cocoon.x - one.x) < NOTICED_FROM:
			if shooters.get(one, {}).get("cocoon") == cocoon and one.mind.senses.is_open(cocoon.x) or _game.converts.turning._sees(one, cocoon.x):
				return cocoon
	return null


func _shoots(one: Soldier, it: Cocoon) -> void:
	var to := it.box().get_center()
	if one is Folk:
		var gun: Dictionary = Folk.GUNS[one.data.gun]
		one.sound_shot()
		_game.bullets.fire(one, one.place, one.muzzle(), to, gun.name, gun.many, AIMS, false, it)
	else:
		_game.mimic.hear_people(one.place, one.x, Squad.SHOT_LOUD, one.id_of())
		_game.squad._sound_shots(one)
		_game.bullets.fire(one, one.place, _game.squad.muzzle_of(one), to, "p12_hers" if one.look == "pilot" else "mp5", one.burst, AIMS, false, it)
