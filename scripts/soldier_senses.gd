class_name SoldierSenses
extends RefCounted
## What each of the soldiers sees and hears of the mimic and of the survivor. Everybody has their own Senses. Here is only
## what is special about soldiers: their lights and goggles, what they are busy with, and what they tell each other.
## What they do about it is decided in squad.gd, and where they go and look in leads.gd.

const IT := "mimic"
const PERSON := "player"
## How far they make out a person in good light, and anything on the roof by day.
const FAR_PERSON := 520.0
const FAR_ON_ROOF := 1150.0
## So much faster they are when they expect it, and in a fight. So much slower with a book or a meal.
const EXPECTS_IT := 1.6
const FIGHTS := 3.0
const BUSY := 0.5
## Something that does not move is harder to make out, and so is something that hangs half out of a hole in the ceiling.
const STILL := 0.6
const IN_HOLE := 0.3
## Whoever has seen it come out of one keeps an eye on them.
const KNOWS_HOLES := 0.7
## The floodlights on the roof reach this far.
const ROOF_LAMPS := 420.0
## The mimic makes a step every so many pixels, this loud: stalking, walking, running. Tin gives more away.
const STEP := 31.0
const STEPS := Vector3(0.3, 0.42, 0.55)
const IN_TIN := 0.15
## Its fists on a door, and how loud it is when it takes hold of a grille.
const BANGS := 1.2
const GRILLE := 0.8
## How wrong they are about where a sound came from, for every pixel in between.
const OFF := 0.12

## For testing: the soldiers neither see nor hear anything.
var are_off := false
var _all := {}
var _it_was := ["", 0.0]
var _it_moves := 0.0
var _to_step := STEP
var _blows := 0
var _was_in_hole := false
var _game: Game
var _squad: Squad


## Further away than this somebody in their uniform is taken for one of them, and noticed so much later.
const UNIFORM_FROM := 230.0
const UNIFORM_HIDES := 0.6


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func of(man: Soldier) -> Senses:
	if not _all.has(man):
		_all[man] = Senses.new(_game, man)
		for what: String in ["far", "far_in_dark", "takes"] + ([] if man.look == "pilot" else ["far_with_goggles"]):
			_all[man].set(what, Cast.of(man.look, what))
		_all[man].ears *= Cast.of(man.look, "hearing")
	return _all[man]


func forget() -> void:
	for man: Soldier in _all:
		_all[man].forget()


func sees_it(man: Soldier) -> bool:
	return of(man).has(IT)


func sees_person(man: Soldier) -> bool:
	return of(man).has(PERSON)


## Those who are near enough to `who` to have told him over the radio, and he himself. Without `who` it is the first of them.
func _heard_by(who: Soldier) -> Array:
	who = who if who else _squad.leader() if _squad.men else _squad.pilot
	return _squad.everybody().filter(func(man: Soldier) -> bool: return man == who or _game.handsets.reaches(man.place, who.place))


## The newest that any of them knows who can tell the others over the radio: {place, x, at}, or {}.
func last_known(id: String, who: Soldier = null) -> Dictionary:
	var best := {}
	for man: Soldier in _heard_by(who):
		var known := of(man).last_known(id)
		if known and man.is_awake() and (best.is_empty() or known.at > best.at or known.at == best.at and known.n > best.n):
			best = known
	return best


## Seconds since any of them last knew.
func since(id: String, who: Soldier = null) -> float:
	var least := INF
	for man: Soldier in _heard_by(who):
		if man.is_awake():
			least = minf(least, of(man).since(id))
	return least


## He stands where the survivor was last, and nobody is there. True when the floor says where to look next.
func track_on(man: Soldier) -> bool:
	var known := last_known(PERSON)
	var his := of(man)
	if known.is_empty() or his.has(PERSON):
		return false
	his._of(PERSON).merge({place = known.place, x = known.x, at = known.at, n = known.n, how = known.how}, true)
	return his.track(PERSON)


# --- every frame --------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	var mimic := _game.mimic
	var moved := absf(mimic.x - _it_was[1]) if mimic.place == _it_was[0] else 0.0
	_it_moves = move_toward(_it_moves, 1.0 if moved > 0.0 else 0.0, delta * 3.0)
	_it_was = [mimic.place, mimic.x]
	for man in _squad.everybody():
		var his := of(man)
		if not man.is_awake():
			his.close_eyes()
			continue
		his.look(IT, mimic.place, mimic.x, clear_it(man), _keeps_it(man), _quick(man), delta)
		if _game.level:
			his.look(PERSON, _game.level.scene_file_path, _game.survivor.world_x, clear_person(man), 0.0, _quick(man), delta)
	_hear_it_walk(moved)
	_hear_it_break_in()


func _quick(man: Soldier) -> float:
	if _squad.task in [Squad.Task.CONTACT, Squad.Task.FALL_BACK, Squad.Task.HOLD, Squad.Task.HOSTILE]:
		return FIGHTS
	if man.does in [Soldier.Does.READS, Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.WORKS, Soldier.Does.TESTS]:
		return BUSY
	return EXPECTS_IT if _squad.is_wary() or _squad.leads.is_on() else 1.0


# --- seeing -------------------------------------------------------------------------------------------------------

func _is_it_near(man: Soldier) -> bool:
	return not are_off and _game.mimic.state != Mimic.State.AWAY and not _game.mimic.is_out_of_reach() and man.is_out() and _game.mimic.place == man.place and of(man).is_open(_game.mimic.x)


func _far(man: Soldier) -> float:
	return FAR_ON_ROOF if man.place == Squad.ROOF else of(man).far


func clear_it(man: Soldier) -> float:
	if not _is_it_near(man):
		return 0.0
	var mimic := _game.mimic
	var clear := of(man).sees_at(mimic.x, light_at(man.place, mimic.x), _far(man), Senses.BEHIND, man.sees == Soldier.Sees.NIGHT_VISION, lerpf(Senses.STILL_IN_DARK, 1.0, _it_moves))
	return clear * lerpf(STILL, 1.0, _it_moves) * ((KNOWS_HOLES if man.mind and man.mind.knows_that("holes") else IN_HOLE) if mimic.is_in_hole() else 1.0)


## Once he has it, he turns with it and keeps his light on it.
func _keeps_it(man: Soldier) -> float:
	return 1.0 if sees_it(man) and _is_it_near(man) and absf(_game.mimic.x - man.x) < _far(man) else 0.0


## Not in a closet, and hardly in the dark, behind something or down on the floor.
func clear_person(man: Soldier) -> float:
	var survivor := _game.survivor
	if are_off or not man.is_out() or man.place != _game.level.scene_file_path or survivor.is_hidden() or _game.is_between_places():
		return 0.0
	if man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.HELD] or not of(man).is_open(survivor.world_x):
		return 0.0
	var lit := _game.exposure()
	if _squad.lights(man.place, survivor.world_x): # that does not get behind a sofa
		lit = maxf(lit, Cover.SHADE * 0.5 if _game.cover and _game.cover.hides() else (0.7 if survivor.crouching else 1.0))
	var far: float = Cast.of(man.look, "far_person") * (0.6 if _squad.outlaw and _squad.is_masked() else 1.0) # another face behind a mask
	if _game.looks_like_soldier() and not _squad.knows_uniform and absf(survivor.world_x - man.x) > UNIFORM_FROM:
		far *= UNIFORM_HIDES # one of theirs, as far as one can tell from there
	var behind := Senses.BEHIND_CROUCHING if survivor.crouching else Senses.BEHIND
	return of(man).sees_at(survivor.world_x, lit, far, behind, man.sees == Soldier.Sees.NIGHT_VISION and not (_game.cover and _game.cover.hides()), Senses.shows_in_dark(survivor)) * (STILL if absf(survivor.velocity) < 6.0 else 1.0)


## How much light there is at a spot, whoever made it, from 0 to 1. `for_it`: as the Mimic sees it, without candles.
func light_at(place: String, x: float, for_it := false) -> float:
	if _squad.lights(place, x) or _game.flight.lights(place, x) or _is_in_light_of_survivor(place, x):
		return 1.0
	if place == Squad.ROOF:
		var lamps := 0.8 if absf(x - _squad.door_x()) < ROOF_LAMPS * _squad.roof_lamps else 0.25
		return lerpf(1.0, lamps, _game.clock.night())
	return maxf(Senses.lamps_at(_game, place, x, for_it), _game.glowsticks.at(place, x))


func _is_in_light_of_survivor(place: String, x: float) -> bool:
	var survivor := _game.survivor
	return _game.flashlight.on and _game.level != null and place == _game.level.scene_file_path and (x - survivor.world_x) * _game.flashlight.side(survivor) > 0.0 and absf(x - survivor.world_x) < Squad.LIGHT_REACHES * _game.flashlight.far()


# --- hearing ------------------------------------------------------------------------------------------------------

func hears(man: Soldier, place: String, x: float, loud: float) -> Array:
	if are_off or not man.is_out() or man.does == Soldier.Does.DOWN:
		return []
	return of(man).hears(place, x, loud, man.does == Soldier.Does.SLEEPS)


## Its steps, one after the other. While it lies in wait there is nothing to hear.
func _hear_it_walk(moved: float) -> void:
	var mimic := _game.mimic
	if mimic.state == Mimic.State.AWAY or moved <= 0.0 or moved > 60.0:
		return
	_to_step -= moved
	if _to_step > 0.0:
		return
	_to_step = STEP
	_squad.hear_steps(mimic.place, mimic.x, _loudness_of_it())


## Its fists on a door, and the grille that it climbs through.
func _hear_it_break_in() -> void:
	var mimic := _game.mimic
	var bangs := mimic.state == Mimic.State.BANG and mimic._blows != _blows
	_blows = mimic._blows
	if bangs:
		_squad.hear_steps(mimic.place, mimic.x, BANGS, true)
	if mimic.is_in_hole() and not _was_in_hole:
		_squad.hear_steps(mimic.place, mimic.x, GRILLE)
	_was_in_hole = mimic.is_in_hole()


func _loudness_of_it() -> float:
	var mimic := _game.mimic
	var loud := STEPS.y
	if mimic.state in [Mimic.State.STALK, Mimic.State.SPY, Mimic.State.LURK]:
		loud = STEPS.x
	elif mimic.state in [Mimic.State.HUNT, Mimic.State.PURSUE, Mimic.State.CHARGE, Mimic.State.FLEE, Mimic.State.LASH]:
		loud = STEPS.z
	return loud + (IN_TIN if Building.is_duct(mimic.place) and mimic.state != Mimic.State.SPY else 0.0)


## Anything that the survivor does. They cannot tell who that is.
func hear_survivor(place: String, x: float, loud: float) -> void:
	if not _squad.is_out() or _squad.men.is_empty():
		return
	var they_know := false
	for man in _squad.men: # whoever of them saw who is at work there tells the others
		they_know = man.mind != null and not hears(man, place, x, loud).is_empty() and man.mind.work.hears(_game.survivor, Hearsay.kind_of(loud, _game.survivor, false, ""), place, x) or they_know
	if they_know or _squad.is_cleared() or _squad.men.any(sees_person):
		return
	for man in _squad.men:
		var got := hears(man, place, x, loud)
		if got:
			_squad.hear_somebody(man, place, x + randf_range(-OFF, OFF) * absf(x - man.x) if place == man.place else x, got[1])


## A face tears open somewhere. Whoever hears that turns round to it.
func hear_face(place: String, x: float, who: String, loud: float) -> void:
	for man in _squad.everybody():
		if not hears(man, place, x, loud) or of(man).has(who):
			continue
		of(man).notice(who, place, x)
		if place == man.place and x != man.x and man.does in [Soldier.Does.STANDS, Soldier.Does.WALKS, Soldier.Does.AIMS]:
			man.facing = signf(x - man.x)


## For testing.
func words(man: Soldier) -> String:
	return "sees it %d%%  me %d%%" % [of(man).sure(IT) * 100.0, of(man).sure(PERSON) * 100.0]
