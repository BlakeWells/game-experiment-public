class_name Pickup
extends RefCounted
## The soldiers take the survivor along from their door, without handcuffs: one in front, one behind. It goes to their
## checkpoint, where the blood test waits like for everybody. For somebody of their own, see Callers.rushes, they run, but the test
## is the same. Only with a clean one it goes all the way up to the helicopter.
##
## One walks by oneself. They wait where they last saw the survivor, call, and give up after a while. Nobody is shot for
## walking off.

enum Step {NONE, WALKS}

## How far the one in front gets, how close the other one stays, and how near the survivor has to be to a way on until he takes it.
const AHEAD := 170.0
const BEHIND := 84.0
const TAKES_WAY := 190.0
const THERE := 130.0
## Seconds without a sight of the survivor until they call, how often, and until they go back to work.
const MISSES := 14.0
const GIVES_UP := 75.0
const DAWDLES := 24.0
## Seconds without any way on.
const STUCK := 9.0

const HURRY := ["\"Keep moving.\"", "\"Stay between us.\"", "\"Don't stop. We're exposed here.\""]
const CALLS := ["\"Where are you? We're right here.\"", "\"Come out. We can't wait long.\""]

var step := Step.NONE
## Fast, and straight to the helicopter with a clean test.
var hurries := false
var _time := 0.0
var _still := 0.0
var _missed := 0.0
var _stuck := 0.0
var _x := 0.0
var _asked := false
var _told_rope := false
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func is_on() -> bool:
	return step != Step.NONE


## Something came between. They go on with it as soon as they can.
func stop() -> void:
	if is_on():
		step = Step.NONE
		_squad.callers.goes_on(hurries)


func begin(fast: bool) -> void:
	hurries = fast
	_squad._go(Squad.Task.ESCORT)
	_enter(Step.WALKS)
	_missed = 0.0
	_stuck = 0.0
	_asked = false
	_told_rope = false
	_squad.found_someone = true
	_sets_off()


func _sets_off() -> void:
	_squad._say("\"%s\"" % ("We're leaving. Stay between us and keep up." if _goes_up() else "We take you to our checkpoint on %d. Stay between us." % _squad.rests_on()))


func _enter(next: Step) -> void:
	step = next
	_time = 0.0
	_still = 0.0


## Whoever comes along: the medic stays when somebody is in line.
func _team() -> Array:
	var team := _squad.men.filter(func(man: Soldier) -> bool: return man.does != Soldier.Does.DOWN and not _squad.test_line.needs(man))
	return team if team else _squad.men


func _pace() -> float:
	return Soldier.RUNS if hurries else Soldier.HURRIES


## Nobody gets to the helicopter without the test, whoever they are.
func _goes_up() -> bool:
	return hurries and _squad.screening.is_clean()


## Where it goes: the helicopter, or their table.
func _goal() -> Array:
	if _goes_up():
		return [Squad.ROOF, Escort.WAY[-1][1]]
	var home := _squad.camp()
	return [home.place, home.x]


## Where they think the survivor is: seen, or the last place where they were.
func _seen() -> Array:
	var known := _squad.senses.last_known(SoldierSenses.PERSON)
	if known.is_empty():
		return [_squad.leader().place, _squad.leader().x]
	var short := Building.short(known.place)
	return [Building.place(Building.behind(short)[0]), Building.behind(short)[1]] if Building.CLOSETS.has(short) else [known.place, known.x]


func run(delta: float) -> void:
	if _squad.men.is_empty() or _game._dying:
		_ends()
		return
	_time += delta
	for i in _squad.men.size():
		if not _squad.men[i] in _team():
			_squad._have_day(i, delta)
	if _game.is_between_places():
		return
	var talking := Conversation.current(_game)
	if talking and talking.with in _squad.men:
		_still = 0.0
		return
	_missed = 0.0 if _squad.men.any(_squad._sees_survivor) else _missed + delta
	if _missed > MISSES and not _asked:
		_asked = true
		_squad._shout(CALLS.pick_random(), _squad.leader())
	if _missed > GIVES_UP:
		_squad._say("\"We lost them. Back to work.\"", _squad.leader(), "all")
		_ends()
		return
	_asked = _asked and _missed > 0.0
	match step:
		Step.WALKS: _walk(delta)


## Back to what they were doing before.
func _ends() -> void:
	step = Step.NONE
	hurries = false
	if _squad.men.is_empty():
		_squad._go(Squad.Task.ALONE)
	elif _squad.leader().place == Squad.ROOF or not _game.building.camp:
		_squad._go(Squad.Task.POST)
		_squad._rest_until = maxf(_squad._rest_until, _game.traces.now() + 0.5) # they see them off
	else:
		_squad._go(Squad.Task.CHECKPOINT if _game.building.checkpoint else Squad.Task.CAMP)


# --- on the way ---------------------------------------------------------------------------------------------------

## Into the place where the survivor is, or to its door when that is shut. True while he is on his way.
func _comes_to(man: Soldier, at: Array, delta: float) -> bool:
	var home := Building.home_of(Building.short(at[0]))
	var to := at
	if Building.ROOMS.has(home) and Building.home_of(Building.short(man.place)) != home and _game.is_locked(home):
		to = [Building.place(Building.ROOMS[home][1]), Building.ROOMS[home][2]]
	if man.place == to[0] and absf(man.x - to[1]) < 70.0:
		return false
	_squad.goes_into = to[0]
	var there := _squad._travel(man, to[0], to[1], _pace(), delta)
	_squad.goes_into = ""
	return not there


func _walk(delta: float) -> void:
	var at := _seen()
	var goal := _goal()
	if at[0] == goal[0] and absf(at[1] - goal[1]) < THERE and _missed == 0.0:
		_arrives()
		return
	var way := []
	if at[0] != goal[0]:
		_squad.goes_into = at[0]
		way = _way_from(at, goal)
		_squad.goes_into = ""
		if way.is_empty():
			_stuck += delta
			if _stuck > STUCK:
				_squad._say("\"No way through from here. Clear that, or call us again.\"", _squad.leader())
				_ends()
			return
	_stuck = 0.0
	var team := _team()
	_goes_ahead(team[0], at, way if way else [goal[0], goal[1], goal[1]], delta)
	if team.size() > 1:
		_comes_behind(team[-1], at, way[1] if way else goal[1], way, delta)
	if absf(_game.survivor.world_x - _x) > 4.0:
		_x = _game.survivor.world_x
		_still = 0.0
	_still += delta
	if _still > DAWDLES and _missed == 0.0:
		_still = 0.0
		_squad._say(HURRY.pick_random())


## The next way on from there, as Building has it, or [].
func _way_from(at: Array, goal: Array) -> Array:
	var found := _squad._way_to(_squad._walks(at[0], at[1]), goal[0], goal[1])
	if found.is_empty() and _squad._unseen: # nobody has built the way there yet
		_game.place_called(_squad._unseen[0])
		_stuck = 0.0
	return found[2] if found else []


func _goes_ahead(man: Soldier, at: Array, way: Array, delta: float) -> void:
	if man.does in [Soldier.Does.LANDS, Soldier.Does.FALLS]:
		return
	if man.place == way[0] and man.place != at[0]: # there already
		man.start(Soldier.Does.GUARDS)
	elif man.place != at[0]:
		if not _comes_to(man, at, delta):
			man.start(Soldier.Does.GUARDS)
	elif man.does == Soldier.Does.CLIMBS or way[0] != at[0] and absf(at[1] - way[1]) < TAKES_WAY:
		if man.does != Soldier.Does.CLIMBS and _squad._is_rope(way[0], man.place) and absf(man.x - way[1]) < 20.0 and not _told_rope:
			_told_rope = true
			_squad._say("\"I'm going first. Hold on to the rope and we'll pull you up.\"", man)
		_squad._travel(man, way[0], way[2], _pace(), delta)
	else:
		var side := signf(way[1] - at[1])
		var to := clampf(at[1] + side * AHEAD, minf(at[1], way[1]), maxf(at[1], way[1]))
		if absf(man.x - to) > (6.0 if man.does == Soldier.Does.WALKS else 40.0):
			man.walk_to(to, _pace(), delta)
		else:
			man.start(Soldier.Does.GUARDS)
			man.facing = side


func _comes_behind(man: Soldier, at: Array, to: float, way: Array, delta: float) -> void:
	if man.does in [Soldier.Does.LANDS, Soldier.Does.FALLS]:
		return
	if man.place != at[0]:
		if way and man.place == way[0] and not Building.ROOMS.has(Building.home_of(Building.short(at[0]))) or not _comes_to(man, at, delta):
			man.start(Soldier.Does.GUARDS)
		return
	var side := signf(to - at[1])
	var spot: float = at[1] - side * BEHIND
	var level := _game.place_called(at[0])
	spot = clampf(spot, level.walk_from + 10.0, level.walk_to - 10.0)
	if absf(man.x - spot) > (8.0 if man.does == Soldier.Does.WALKS else 40.0):
		man.walk_to(spot, Soldier.RUNS if absf(man.x - spot) > 160.0 else Soldier.WALKS, delta)
	else:
		man.start(Soldier.Does.GUARDS)
		man.look_at_survivor()


func _arrives() -> void:
	if _goes_up():
		_squad._say("\"Get in. We're taking you home.\"")
	else:
		_squad._say("\"This is our checkpoint. You're safe here. Blood test first, then you fly.\"")
	_ends()


func to_save() -> Dictionary:
	return {on = is_on(), hurries = hurries}


## They begin again from where everybody is, as if they had just met.
func from_save(kept: Dictionary) -> void:
	step = Step.NONE
	hurries = false
	if kept.get("on", false):
		_squad.callers.goes_on(kept.hurries)
