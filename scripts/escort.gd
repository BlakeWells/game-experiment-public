class_name Escort
extends RefCounted
## Up to the helicopter with a clean test: in handcuffs, one of them in front and one behind. They take the way they came:
## the rope in the elevator shaft, and the one from the window to the roof. As long as somebody else waits for a test the medic
## stays with them, and there is only one behind. One walks by oneself, slowly. Whoever strays
## is told so twice. After that they take them for something else.

## The way: [place, where in it, what is there]. It begins wherever their checkpoint is.
## From floor 20 they take the stairs: the shaft is shut there.
const WAY := [["hall_20_north", 16.0, "corner"], ["hall_20_west", 16.0, "corner"], ["hall_20_south", 798.0, "stairs"], ["stairs_20", 74.0, "stairs"],
	["stairs_21", 440.0, "stairs"], ["hall_21_south", 1484.0, "corner"], ["hall_21_west", 1384.0, "corner"], ["hall_21_north", 665.0, "shaft"], ["hall_22_north", 645.0, "shaft"], ["hall_23_north", 665.0, "shaft"],
	["hall_24_north", 605.0, "shaft"], ["hallway", 571.0, "shaft"], ["hall_26_north", 1013.0, "rope"], ["roof", 2010.0, "craft"]]
## How far the one in front gets, and how close the other one stays.
const AHEAD := 190.0
const BEHIND := 84.0
const STARTS_UP := 170.0
## How far back is a step too many, and seconds to think about it.
const STRAYS := 150.0
const FORGIVEN := 60.0
const WAITS := 6.0
const TELLS := 2
## Seconds without a step until they say so.
const DAWDLES := 22.0
## Climbing with bound hands: with somebody who pulls, and without.
const PULLED := 0.9
const ALONE := 2.4

const STRAYED := [["\"Wrong way. Get back in line.\"", "\"Stop! Get back here, now!\""], ["\"Last warning. Turn around and walk.\"", "\"One more step and I shoot! Turn around!\""]]
const DAWDLED := ["\"Keep moving.\"", "\"Don't stop. We're exposed here.\"", "\"Let's go. Move.\""]

var cuffs := Cuffs.new()
var _game: Game
var _squad: Squad
var _here := ""
var _best := INF
var _warned := 0
var _since := 0.0
var _still := 0.0
var _thanked := false


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad
	cuffs.setup(game)


## In a talk. Returns what he says.
func begin() -> String:
	cuffs.put_on()
	_squad._go(Squad.Task.ESCORT)
	_here = ""
	_warned = 0
	_still = 0.0
	return "cuffed_alone" if _team().size() < 2 else "cuffed"


## Who comes along.
func _team() -> Array:
	var team := _squad.men.filter(func(man: Soldier) -> bool: return not _squad.test_line.needs(man))
	return team if team else _squad.men


func is_going_on() -> bool:
	return _squad.task == Squad.Task.ESCORT


func mind_cuffs(_delta: float) -> void:
	if cuffs.is_on and _game._dying: # whoever brought them home took those off
		cuffs.take_off()


## How much longer the rope takes than with free hands.
func climbs() -> float:
	if not cuffs.is_on:
		return 1.0
	return PULLED if is_going_on() and _team().size() > 1 else ALONE


func _leg() -> int:
	var here := Building.short(_game.level.scene_file_path)
	return WAY.find_custom(func(one: Array) -> bool: return one[0] == here)


func run(delta: float) -> void:
	if _squad.men.is_empty():
		_squad._go(Squad.Task.ALONE)
		return
	if _game._dying:
		_squad._go(Squad.Task.CHECKPOINT if _game.building.checkpoint else Squad.Task.POST)
		return
	var leg := _leg()
	if leg < 0:
		if not _game.is_between_places():
			run_away()
		return
	var at: float = WAY[leg][1]
	var team := _team()
	_lead(team, leg, at, delta)
	if team.size() > 1:
		_bring_up_rear(team[-1], at, delta)
	for i in _squad.men.size():
		if not _squad.men[i] in team:
			_squad._have_day(i, delta)
	if not _game.is_between_places():
		_mind_way(at, delta)


## Ahead, but never out of sight. At a rope he goes first, and pulls.
func _lead(team: Array, leg: int, at: float, delta: float) -> void:
	var man: Soldier = team[0]
	var survivor := _game.survivor
	if team.size() < 2: # nobody in front then
		_bring_up_rear(man, at, delta)
		return
	var here := Building.place(WAY[leg][0])
	if man.does == Soldier.Does.LANDS:
		return
	if man.place != here:
		if leg + 1 < WAY.size() and man.place == Building.place(WAY[leg + 1][0]):
			man.start(Soldier.Does.GUARDS) # up there already
		else:
			_squad._travel(man, here, at, Soldier.HURRIES, delta)
		return
	var last := leg + 1 == WAY.size()
	if man.does == Soldier.Does.CLIMBS or not last and absf(man.x - at) < 20.0 and absf(survivor.world_x - at) < STARTS_UP:
		if man.does != Soldier.Does.CLIMBS and WAY[leg][2] in ["shaft", "rope"]:
			_squad._say("\"I'm going first. Hold on to the rope and we'll pull you up.\"", man)
		_squad._travel(man, Building.place(WAY[leg + 1][0]), WAY[leg + 1][1], Soldier.WALKS, delta)
		return
	var side := signf(at - survivor.world_x)
	if (man.x - survivor.world_x) * side < 40.0 and absf(survivor.world_x - at) > 60.0: # past them, to the front
		man.walk_to(survivor.world_x + side * 90.0, Soldier.HURRIES, delta)
	elif absf(man.x - survivor.world_x) < AHEAD and absf(man.x - at) > 12.0:
		man.walk_to(at - side * (46.0 if last else 0.0), Soldier.WALKS, delta)
	else:
		man.start(Soldier.Does.STANDS)
		man.look_at_survivor()


func _bring_up_rear(man: Soldier, at: float, delta: float) -> void:
	var survivor := _game.survivor
	if man.does == Soldier.Does.LANDS:
		return
	if man.place != _game.level.scene_file_path:
		_squad._travel(man, _game.level.scene_file_path, survivor.world_x, Soldier.HURRIES, delta)
		return
	var side := signf(at - survivor.world_x)
	var to := survivor.world_x - side * BEHIND
	if absf(man.x - to) > (8.0 if man.does == Soldier.Does.WALKS else 36.0):
		man.walk_to(to, Soldier.HURRIES if absf(man.x - to) > 120.0 else Soldier.WALKS, delta)
	else:
		man.start(Soldier.Does.GUARDS)
		man.look_at_survivor()


func _mind_way(at: float, delta: float) -> void:
	var here := _game.level.scene_file_path
	var left := absf(_game.survivor.world_x - at)
	if here != _here:
		_here = here
		_best = left
		_since = 0.0
		_still = 0.0
	if left < _best - 2.0:
		_still = 0.0
	_best = minf(_best, left)
	if left < 60.0 and here == Squad.ROOF and not _thanked:
		_thanked = true
		_squad._say("\"Get in. Watch your head.\"")
	if left - _best < FORGIVEN:
		_since = 0.0
		_still += delta if left > 60.0 else 0.0
		if _still > DAWDLES:
			_still = 0.0
			_squad._say(DAWDLED.pick_random())
		return
	if left - _best < STRAYS and _since == 0.0:
		return
	if _since == 0.0:
		if _warned >= TELLS:
			run_away()
			return
		_squad._shout(STRAYED[_warned][1 if left - _best > STRAYS * 1.6 else 0], _team()[-1])
		_warned += 1
	_since += delta
	if _since > WAITS:
		_since = 0.0
		_best = left if _warned < TELLS else _best
		if _warned >= TELLS:
			run_away()


## That is no longer somebody who wants to fly.
func run_away() -> void:
	_squad.turn_against("runaway")


func to_save() -> Dictionary:
	return {cuffs = cuffs.is_on, shut = cuffs.shut, behind = cuffs.behind}


func from_save(kept: Dictionary) -> void:
	cuffs.shut = kept.get("shut", 1.0)
	if kept.get("cuffs", false):
		cuffs.put_on(false, kept.get("behind", false))
	else:
		cuffs.take_off(false)
	_game.survivor.yields.from_save({cuffed = cuffs.is_on and cuffs.behind}) # whoever is arrested stands again
