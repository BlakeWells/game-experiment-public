class_name Sweep
extends RefCounted
## The order in which the soldiers take the building. First the roof, from end to end. Then floor 26: the camp, its halls,
## its power, and then every door. After that one floor after the other, always the same way: both walk its halls and set up
## a checkpoint in front of the elevator, then they get the power on, and then they knock at every door. There they live from
## then on, see Squad.rests_on. What they do next, and whether James Rynn comes along or stays with people who need him,
## is weighed again and again in Objectives; here is how it is done. A floor is done once every door has been tried. Before
## they move the halls of the next two floors are scouted, and at the old checkpoint they leave a note for somebody who
## knows them. When somebody opens, they are brought up first, see Guests. Something very loud one floor away makes Conner
## Wells go and look. And once they know the survivor, he walks with them wherever they go.

const FLOORS := [26, 25, 24, 23, 22, 21, 20]
## Hours between two rounds through the halls that are theirs.
const ROUNDS_EVERY := 5.0
## Hours between two trips, longer after a fight and once every floor is done, and how often somebody opens.
const RESTS := 0.15
const RESTS_LONG := 1.6
const EVERY_DOOR := 99
const FINDS := 0.15
## Seconds that they look round in each hall, and how far apart they stack the sandbags.
const LOOKS_FOR := 3.0
const STACKS_AT := [-86.0, 86.0, 140.0, -140.0]
## Seconds that he looks at a generator without a plug, and hours that they wait for one before they move without power.
const LOOKS_AT_IT := 2.5
const WAITS_FOR_PLUG := 8.0
const WAITS_IN_HASTE := 1.5
## Hours of work on a generator, with the plug in it, before it starts. It has stood still for years.
const ENGINE_TAKES := 2.0
## Seconds between two clanks of that work.
const CLANKS_EVERY := 24.0
## From this loudness on a noise is worth a look, one floor up or down, and hours until the next one is.
const VERY_LOUD := 0.85
const LOOKS_AGAIN := 0.4
## Seconds that he works on the switch of a hall, broken or only off, and how far from the ropes he kneels.
const MENDS_FOR := 12.0
const SWITCHES_FOR := 1.5
## The same for one cabinet in the main electrical room.
const MENDS_CABINET := 18.0
const WORKS_AT := -46.0
## How close he stays to somebody they know, and seconds between two things that he says.
const BESIDE := 78.0
const STRAGGLES := 34.0
## Every so many seconds he looks round for them, for so long. Else they would be gone through a door behind his back.
const GLANCES := Vector2(3.6, 1.4)
## Where he last saw them he waits for so many seconds, then he goes back to the others.
const LOSES_YOU := 12.0
const CHATS := Vector2(32.0, 60.0)
const FLOORS_WITH_YOU := 2

const CHATTER := [
	"We rig the shaft one floor at a time. Half an hour each. After that we can pull anyone up.",
	"Stay behind me. Watch the vents.",
	"The rope system is the only way out for a group. No ropes, no flight.",
	"The stairs to the roof have collapsed. That has to be rebuilt before we can move a group.",
	"Eight seats in the helicopter, and we need some of them. When they're full, Reyes flies and comes back.",
	"Walk normally. If you sneak up on me, I might shoot.",
	"We get seventy-two hours on the ground. Then the helicopter leaves.",
	"The Army and the Guard held the bridges and tunnels. That lasted until the first night.",
	"Keep talking to me. If you go quiet, I have to check that it's still you.",
	"Don't answer a voice you can't see. They copy people.",
	"If it shows up, get behind me and stay low. Let it look at me.",
	"The Bataan watches the rooftops. Somebody lights a flare, we go. No flare, nobody goes.",
	"Fewer than a squad of us left on the ship. We get it done anyway.",
]

## He is on his own down there.
var solo := false
## Floors that they went through since they landed, and the one they are on. 0 is none.
var floors := []
var floor_now := 0
## Floors whose halls they have walked and where their sandbags stand. The roof is 27.
var secured := {}
## Halls whose switch they have repaired already. Below floor 26 they do that once.
var mended := {}
## Somebody on the way up behind him.
var brings: Refugee
## He goes along with the survivor only once they asked him to.
var stays := true
## They have looked for a repair kit, and have it at that hour.
var kit_at := 0.0
## The floor with the checkpoint where they rest, the hour at which they began with each floor, and the floors whose halls
## Conner has seen ahead of them.
var camp_floor := 26
var _since := {}
var _scouted := {}
## The hour at which they began with the next floor while time went by in stretches, see skip().
var _skips_from := {}
var _round_at := 0.0
## What he knows of the generators: "runs", "no plug" or "no way". And whether they only wait for a plug before they move.
var engines := {}
var waits_for_plug := false
## He is only scouting, and somebody comes back to work on it.
var _only_looks := false
## By floor: hours of work that went into its generator so far. They stay in it.
var engine_work := {}
var _waits_from := {}
var _was_there := false
var _at_mains := false
var _no_way_to_mains := false
## He only walks through halls, and these floors are it.
var _looks_at_floors := []
var _next_at := 0.0
var _looks_at := 0.0
var _engine := false
## He does the doors there alone and comes back: the others stay where their checkpoint is.
var _ahead := false
## They are out to take a floor, and not only on the way to somebody.
var _trip := false
## What is left to walk through, once that is known, and seconds that he has looked round where he is.
var _round := []
var _walks_round := false
var _looked := 0.0
var _fought := false
var _pulls := 0
var _with_you := false
var _chat_in := 20.0
var _chat := 0
var _rigger: Soldier
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


## They have just landed.
func start_over() -> void:
	floors.clear()
	floor_now = 0
	solo = false
	brings = null
	_at_mains = false
	_no_way_to_mains = false
	stays = true
	kit_at = 0.0
	_engine = false
	_trip = false
	_fought = false
	secured.clear()
	mended.clear()
	_next_at = 0.0
	camp_floor = 26
	_since.clear()
	_scouted.clear()
	_skips_from.clear()
	engines.clear()
	waits_for_plug = false
	_waits_from.clear()
	_round_at = 0.0
	_looks_at_floors = []


## The one who goes alone: Conner, or whoever is left.
func scout() -> Soldier:
	var conner := _squad.called("conner")
	return conner if conner else (_squad.men[-1] if _squad.men else null)


# --- the roof ------------------------------------------------------------------------------------------------------

const TOP := 27


## Before anything else: one goes to each end of the roof and looks behind everything. True while that goes on.
func secures_roof(delta: float) -> bool:
	if secured.has(TOP):
		return false
	var there := true
	for i in _squad.men.size():
		var man := _squad.men[i]
		if man.place != Squad.ROOF or man.is_talking() or not man.is_awake():
			continue
		var level := _game.place_called(Squad.ROOF)
		var to := level.walk_from + 120.0 if i == 0 else level.walk_to - 120.0 - 70.0 * (i - 1)
		if man.does == Soldier.Does.GUARDS and absf(man.x - to) < 4.0:
			there = there and man._for > LOOKS_FOR
		else:
			there = false
			if man.walk_to(to, Soldier.WALKS, delta):
				man.start(Soldier.Does.GUARDS)
				man.facing = -1.0 if i == 0 else 1.0
	if there:
		secured[TOP] = true
		_squad._shout("\"Roof is clear. Reyes, you have the roof. We're moving down to 26.\"", _squad.men[0], "pilot")
	return not there


# --- from the camp ------------------------------------------------------------------------------------------------

## While they sit in the camp, about once a second.
func plan() -> void:
	var now := _game.traces.now()
	var man := scout()
	if man == null or man.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN] or man.place != _squad.camp().place or Conversation.current(_game) or _squad.is_wary() or _squad.callers.is_coming(): # whoever called goes before everything else
		return
	if camp_floor == 26 and (box_to_mend(26) or _sits_in_the_dark()): # that comes first: the light keeps them alive
		_leave(26)
		return
	if not is_rigged(): # and then the way out
		return
	if now < _next_at or _may_follow(man) or man.needs.levels.values().min() < 0.3:
		return
	if still_to_do().is_empty():
		floors.clear()
		_squad.knocked.clear()
		_squad.objectives.start_over()
		_next_at = now + RESTS_LONG * 2.0
		return
	var next := _squad.objectives.choose()
	if next.is_empty():
		return
	var number: int = next.floor
	if not _is_built(number):
		return
	match next.what:
		"link":
			_goes_to_police(number)
		"scout":
			var ahead := still_to_do().filter(func(one: int) -> bool: return one <= number and not secured.has(one) and not _scouted.has(one)).slice(0, Objectives.AHEAD)
			if ahead.all(_is_built):
				_walks(ahead)
		"engine":
			takes_plug(man, number)
			_walks([number], true)
		"hive":
			_storms(number)
		"round":
			_round_at = now + ROUNDS_EVERY
			_walks([number])
		"again":
			_squad.objectives.twice[number] = true
			for room: String in _squad.objectives.silent(number):
				_squad.knocked.erase(room)
			_leave(number, true)
		_:
			_leave(number)


## The police have a radio again and said where they are. Whoever is free goes down to their door, past every floor that is still
## to do.
func _goes_to_police(number: int) -> void:
	if _squad.vanguard.can_go(): # two of them are enough, and the others go on here
		_squad.vanguard.sets_out()
		return
	drops_trip()
	_with_you = false
	solo = _squad.men.size() > 1 and not _squad.objectives.go_together()
	floor_now = number
	_game.alife.police_radio.sets_out()
	_squad.visit_police()
	_squad._shout(("\"NYPD is holding on %d. I'm going down to them. Hold the checkpoint, Doc.\"" if solo else "\"NYPD is holding on %d. We go down to them.\"") % number, scout(), "all")


func has_scouted(number: int) -> bool:
	return _scouted.has(number)


func is_round_due() -> bool:
	return _game.traces.now() >= _round_at


## The generator there can be started: it has a plug, or there is one for it here.
func can_start(number: int) -> bool:
	var engine := engine_of(number)
	return engine != null and engines.get(number, "") != "no way" and (engine.has_plug or _squad.men.any(func(man: Soldier) -> bool: return man.kit.get("spark_plugs", 0) > 0 or _squad.supplies.has_one("spark_plug", man)))


## Only a plug is missing. After a while they give up on it and move without power, at once when even the helicopter has none left.
func waits_on(number: int) -> bool:
	var supplies := _squad.supplies
	if supplies.stock.spark_plugs + supplies.cargo.get("spark_plugs", 0) + supplies.baggage.get("spark_plugs", 0) + supplies.lies(_squad.rests_on(), "spark_plugs") <= 0:
		engines[number] = "no way"
		return false
	if not _waits_from.has(number):
		_waits_from[number] = _game.traces.now()
	if _game.traces.now() < _waits_from[number] + clampf(_squad.objectives.spare() * 2.0, WAITS_IN_HASTE, WAITS_FOR_PLUG):
		return true
	engines[number] = "no way"
	return false


## Floors that are still to do, the next one first. Not floor 20 while its stairs are blocked, nobody gets down there.
func still_to_do() -> Array:
	return FLOORS.filter(func(number: int) -> bool: return not number in floors and not _game.building.is_cut_off(number))


## One hall at a time: a place takes a moment to build.
func _is_built(number: int) -> bool:
	for hall: String in Building.HALLS[number]:
		if not _game.is_loaded(Building.place(hall)):
			_game.place_called(Building.place(hall))
			return false
	return true


## Through all the halls of these floors, without a door on the way.
func _walks(numbers: Array, only_engine := false) -> void:
	_forget_trip()
	_trip = true
	floor_now = numbers[0]
	_looks_at_floors = numbers.duplicate()
	_walks_round = true
	_looked = 0.0
	_round = []
	_was_there = false
	_only_looks = not only_engine
	for number: int in numbers:
		if not only_engine:
			_round += _halls_of(number)
		if engine_at(number) and engines.get(number, "") != "no way":
			_round.append(["generator", number])
	solo = _squad.men.size() > 1 and (only_engine or not _squad.objectives.go_together()) # nobody has to watch him for two hours
	_squad._go(Squad.Task.SEARCH)
	_squad._target = []
	_squad._lamps_left = 0
	_squad._doors_left = 0
	_squad.found_someone = false
	if only_engine:
		_squad._shout(("\"Going down to start the generator on %d. Hold here, Doc.\"" if solo else "\"Next is the generator on %d.\"") % numbers[0], scout(), "james")
	elif not numbers[0] in floors:
		_squad._shout(("\"Scouting %s for the next move. Hold here, Doc.\"" if solo else "\"We scout %s, then we come back.\"") % _in_words(numbers), scout(), "james")


## Both of them to where the monster sleeps, see HiveRaid.
func _storms(number: int) -> void:
	_forget_trip()
	_trip = true
	floor_now = number
	_was_there = true
	solo = false
	_squad._go(Squad.Task.SEARCH)
	_squad._target = []
	_squad._lamps_left = 0
	_squad._doors_left = 0
	_squad.found_someone = false
	_squad.raid.begin()


static func _in_words(numbers: Array) -> String:
	return "floors %s" % " and ".join(numbers.map(func(number: int) -> String: return str(number))) if numbers.size() > 1 else "floor %d" % numbers[0]


## The one floor whose people they take along now: where they go from door to door, else where their camp stands. Everybody
## else waits at home until it is their turn, see Rescue.takes_now.
func evacuates() -> int:
	return floor_now if floor_now and _trip and not is_scouting() else _squad.rests_on()


func is_scouting() -> bool:
	return not _looks_at_floors.is_empty()


func _forget_trip() -> void:
	_squad.raid.drop()
	_looks_at_floors = []
	_round = []
	_walks_round = false
	_engine = false
	_ahead = false
	_only_looks = false


## They leave the checkpoint where they lived, with everything in its boxes. Whoever knows them finds out where to.
func _moves_to(to: int) -> void:
	var was := _squad.rests_on()
	_squad.supplies.pack_up(was)
	_squad.test_kit.comes_along()
	_leave_note(was, to)


func _leave_note(was: int, to: int) -> void:
	var notes := _game.get("left_notes") as Object
	if notes:
		leave_word("", "We have moved to %s, by the elevator. Come to our checkpoint there. Have your ID in your hand." % notes.hall_words(Checkpoint.of(to)[0]), was)


## A dated note at their checkpoint, if one of them knows the survivor well enough.
func leave_word(_about: String, words: String, was := 0) -> void:
	if was == 0:
		was = _squad.rests_on()
	var notes := _game.get("left_notes") as Object
	if notes == null or not _squad.men.any(func(man: Soldier) -> bool: return notes.knows_player(man)):
		return
	var from: Array = Checkpoint.of(was)
	var signs := _squad.called("james") if _squad.called("james") else _squad.men[0]
	notes.leave("squad", from[0], from[1], "Note from the soldiers", notes.signed("To %s.\n%s" % [_squad.cleared.get("name", "our survivor"), words], "%s %s" % [SoldierTalk.RANK[signs.surname()], signs.surname()]))


func _leave(to: int, again := false) -> void:
	sets_out_for(to)
	if again:
		_squad._doors_left = EVERY_DOOR
	solo = _squad.men.size() > 1 and not _squad.objectives.go_together() and (secured.has(to) or _squad.objectives.protects())
	_ahead = to != 26 and not secured.has(to) and (to in floors or _squad.objectives.protects() or _squad.last_man.backs_out())
	if to != 26 and not secured.has(to) and not _ahead:
		_moves_to(to)
	elif floors.is_empty(): # from the top again
		camp_floor = to
	_squad._go(Squad.Task.SEARCH)
	_squad._target = []
	_squad._lamps_left = 0
	_squad.found_someone = false
	if to == 26:
		return
	if again:
		_squad._shout("\"Second knock on floor %d.\"" % to, scout(), "all")
	elif _ahead:
		_squad._shout("\"Going ahead to the doors on %d. Hold the checkpoint, Doc.\"" % to, scout(), "james")
	elif secured.has(to):
		_squad._shout(("\"Finishing the doors on %d. Hold the checkpoint, Doc.\"" if solo else "\"We finish the doors on %d.\"") % to, scout(), "james")
	else:
		_squad._shout("\"We're moving to floor %d. Halls first, then power, then doors.\"" % to, _squad.men[0], "all")


## From now on that floor is what they are out for.
func sets_out_for(to: int) -> void:
	_forget_trip()
	_trip = true
	if not _since.has(to):
		_since[to] = _game.traces.now()
	floor_now = to
	_engine = to != 26 and not _is_engine_done(to)
	_was_there = false
	_pulls = 0
	_fought = false
	_squad._doors_left = EVERY_DOOR if not to in floors else 0


## Only on the way to somebody: the floor waits.
func drops_trip() -> void:
	_trip = false
	_forget_trip()


## They met it. The next trip waits a while longer.
func has_fought() -> void:
	_fought = true


## Every door on this floor has been tried.
func has_no_door_left() -> void:
	if _trip and not floor_now in floors:
		floors.append(floor_now)
		_squad.objectives.finishes(floor_now, _since.get(floor_now, 0.0))
		if floor_now != 26:
			_squad._shout("\"Floor %d is clear.\"" % floor_now, _squad.leader(), "all")


# --- generators ---------------------------------------------------------------------------------------------------

## The place and the x of the generator of that floor, or [].
static func engine_at(number: int) -> Array:
	return Building.GENERATORS.get(number, []) if GameMap.has(Building.GENERATORS.get(number, [""])[0]) else []


func engine_of(number: int) -> Generator:
	return _game.building.generator_of(number)


## Nothing to do about it, or nothing that they could do.
func _is_engine_done(number: int) -> bool:
	var engine := engine_of(number)
	return engine == null or engine.running or engines.get(number, "") == "no way"


## Plugs that they know they need, for generators that he has seen without one.
func plugs_needed() -> int:
	var many := 0
	for number: int in engines:
		many += int(engines[number] == "no plug" and not number in floors)
	for man in _squad.men:
		many -= man.kit.get("spark_plugs", 0)
	return maxi(many, 0)


## One for that generator, out of the box at the camp or the helicopter, if it has none. False when there is nothing to take.
func takes_plug(man: Soldier, number: int) -> bool:
	var engine := engine_of(number)
	if engine == null or engine.has_plug or man.kit.get("spark_plugs", 0) > 0:
		return true
	if not _squad.supplies.pays("spark_plug", man):
		return false
	man.kit.spark_plugs = 1
	return true


func fits_plug(man: Soldier, engine: Generator) -> void:
	if not engine.has_plug:
		man.kit.spark_plugs = maxi(man.kit.get("spark_plugs", 0) - 1, 0)
		engine.fit(Item.new("spark_plug"))


## He goes there, looks at it, and starts it when it has a plug or he has one. True once he is done and out again.
func visits_engine(man: Soldier, number: int, delta: float) -> bool:
	var at := engine_at(number)
	var engine := engine_of(number)
	if engine == null:
		return true
	var inside := Building.place(at[0])
	var room: Array = Building.ROOMS.get(at[0], [])
	if man.place != inside:
		if _was_there:
			_was_there = false
			return true
		var door := [Building.place(room[1]), room[2]] if room else [inside, at[1] - 34.0]
		_squad.forces_shutters = true
		var there := _squad._travel(man, door[0], door[1], Soldier.WALKS, delta)
		_squad.forces_shutters = false
		if there:
			if man.place != door[0]: # no way there
				engines[number] = "no way"
				return true
			if room:
				man.enter(inside, room[3])
		return false
	if _game.work_lights.goes_on(man, delta) or _was_there and _game.work_lights.packs_up(man, delta):
		return false
	if _was_there:
		if room.is_empty():
			_was_there = false
			return true
		if man.walk_to(room[3], Soldier.WALKS, delta):
			man.enter(Building.place(room[1]), room[2])
		return false
	if not man.walk_to(at[1] - 34.0, Soldier.WALKS, delta):
		return false
	man.facing = 1.0
	if engine.running:
		engines[number] = "runs"
		_was_there = true
		return false
	if man.does != Soldier.Does.WORKS:
		man.start(Soldier.Does.WORKS)
		_pulls = 0
		return false
	if engine.wrecked and engine_work.get(number, 0.0) >= ENGINE_TAKES: # the Mimic was here since
		engine_work[number] = 0.0
	var is_short: bool = not engine.has_plug and man.kit.get("spark_plugs", 0) <= 0
	if is_short or _only_looks and engine_work.get(number, 0.0) < ENGINE_TAKES: # while scouting there is no time for it
		if man._for >= LOOKS_AT_IT:
			engines[number] = "no plug" if not engine.has_plug else "stopped"
			_was_there = true
			man.start(Soldier.Does.STANDS)
			if not engine.has_plug:
				_squad._say("\"Generator on %d. No spark plug.\"" % number, man, "james")
		return false
	if _game.work_lights.lights(man, delta):
		return false
	if engine_work.get(number, 0.0) < ENGINE_TAKES:
		if not engine.has_plug:
			fits_plug(man, engine)
			_squad._say("\"Plug's in. Two hours of work on %d.\"" % number, man, "james")
		engine_work[number] = engine_work.get(number, 0.0) + delta / _game.clock.seconds_per_hour
		if fmod(man._for, CLANKS_EVERY) < delta:
			_game.sounds.play_from(inside, "pin_sets", _game, man.x, 0.5)
			_game.hint_from(inside, man.x, 0.3)
			_game.mimic.hear_people(inside, man.x, 0.3)
		if engine_work[number] >= ENGINE_TAKES: # now the cord
			man._for = 0.0
			_pulls = 0
		return false
	if man._for > Squad.PULLS_EVERY * (_pulls + 2):
		_pulls += 1
		_game.sounds.play_from(inside, "cord", _game, man.x, 0.8)
		_game.hint_from(inside, man.x, Generator.PULL_NOISE)
		if _pulls >= Generator.PULLS:
			fits_plug(man, engine)
			engine.start_for(_game, inside)
			engines[number] = "runs"
			_was_there = true
			man.start(Soldier.Does.STANDS)
			_game.mimic.hear_people(inside, man.x, Squad.GENERATOR_LOUD)
			_squad._shout("\"Generator's running. That was loud. Move.\"", man)
	return false


## --- the main electrical room

## The generator of floor 26 runs, and still it is dark there: its cabinet is broken. That much they notice in their camp.
func _sits_in_the_dark() -> bool:
	return not _no_way_to_mains and _game.building.is_engine_on(26) and not _game.mains.carries(26)


## He goes there and puts every broken cabinet right, with parts out of his own bag. True once he is done and out again.
func mends_mains(man: Soldier, delta: float) -> bool:
	var inside := MainPower.path()
	var room: Array = Building.ROOMS[MainPower.ROOM]
	var left := _game.mains.broken()
	if man.place != inside:
		if left.is_empty():
			return true
		var hall := Building.place(room[1])
		if _squad._travel(man, hall, room[2], Soldier.WALKS, delta):
			if man.place != hall:
				_no_way_to_mains = true
				return true
			man.enter(inside, room[3])
		return false
	if _game.work_lights.goes_on(man, delta) or left.is_empty() and _game.work_lights.packs_up(man, delta):
		return false
	if left.is_empty():
		if man.walk_to(room[3], Soldier.WALKS, delta):
			man.enter(Building.place(room[1]), room[2])
			return true
		return false
	if not man.walk_to(_game.mains.x_of(left[0]) - 34.0, Soldier.WALKS, delta):
		return false
	man.facing = 1.0
	if man.does != Soldier.Does.WORKS:
		man.start(Soldier.Does.WORKS)
	elif _game.work_lights.lights(man, delta):
		return false
	elif man._for >= MENDS_CABINET:
		_game.mains.mend(left[0])
		man.start(Soldier.Does.STANDS)
		if left.size() == 1:
			_squad._shout("\"Main power's back. It wanted this dark. Keep an eye on that room.\"", man)
	return false


## Hours went by: it runs, if there was a plug for it.
func starts_at_once(number: int) -> void:
	var engine := engine_of(number)
	if engine == null or engine.running:
		return
	if not engine.has_plug and not _squad.men.any(func(man: Soldier) -> bool: return takes_plug(man, number) and man.kit.get("spark_plugs", 0) > 0) and not _squad.supplies.takes_any("spark_plugs"):
		return
	for man in _squad.men:
		if not engine.has_plug and man.kit.get("spark_plugs", 0) > 0:
			fits_plug(man, engine)
			break
	engine.start_for(_game, Building.place(engine_at(number)[0]))
	engines[number] = "runs"
	engine_work[number] = ENGINE_TAKES


## Something to do down there before the first door. True while it goes on.
func works_below(delta: float) -> bool:
	if not _trip or floor_now == 0:
		return false
	if _squad.raid.is_on():
		if _squad.raid.run(delta):
			return true
		drops_trip()
		return false
	if _looks_at_floors:
		if not _walk_round(_squad.leader(), delta):
			return true
		if _looks_at_floors.all(func(number: int) -> bool: return _scouted.has(number)):
			pass
		elif not _looks_at_floors[0] in floors:
			for number: int in _looks_at_floors:
				_scouted[number] = true
			_squad._shout("\"%s scouted. I know the way down. Coming back.\"" % _in_words(_looks_at_floors).capitalize(), scout(), "james")
		drops_trip()
		return false
	if not secured.has(floor_now) and not _ahead:
		secures(delta)
		return true
	if floor_now == 26 and (_at_mains or _sits_in_the_dark()):
		_at_mains = not mends_mains(_squad.leader(), delta)
		return true
	if not _engine:
		if box_to_mend(floor_now):
			_mend(delta)
			return true
		return false
	var man := _squad.leader()
	if _squad.men.size() > 1 and not solo and man.place == Building.place(engine_at(floor_now)[0]):
		for other in _squad.men:
			if other != man:
				other.start(Soldier.Does.GUARDS)
	if not man.kit.get("spark_plugs", 0):
		takes_plug(man, floor_now)
	if visits_engine(man, floor_now, delta):
		_engine = false
	return true


func _halls_of(number: int) -> Array:
	var halls: Array = Building.HALLS[number].duplicate()
	var first: String = Building.SHAFT_AT[number][0]
	halls.erase(first)
	var all := [[Building.place(first), _game.building.width(Building.place(first)) * 0.3]]
	for hall: String in halls:
		all.append([Building.place(hall), _game.building.width(Building.place(hall)) * 0.5])
	return all


## From hall to hall, and a look round in each. True once he is through.
func _walk_round(man: Soldier, delta: float) -> bool:
	if _round.is_empty():
		return true
	var to: Array = _round[0]
	if to[0] is String and to[0] == "generator":
		if visits_engine(man, to[1], delta):
			_round.pop_front()
		return false
	if _looked > 0.0:
		_looked += delta
		if _looked >= LOOKS_FOR:
			_looked = 0.0
			_round.pop_front()
	elif _squad._travel(man, to[0], to[1], Soldier.WALKS, delta):
		if man.place != to[0]: # no way there
			_round.pop_front()
			return false
		_looked = delta
		man.start(Soldier.Does.GUARDS)
	return false


## Both walk through every hall of the floor and look round in each. Then the checkpoint goes up in front of the elevator:
## from there they can always get out. On floor 26 the camp stands by then.
func secures(delta: float) -> void:
	var man := _squad.leader()
	if not _walks_round:
		_walks_round = true
		_looked = 0.0
		_round = _halls_of(floor_now)
	if not _walk_round(man, delta):
		return
	if floor_now == 26:
		secured[26] = true
		return
	var at: Array = Building.SHAFT_AT[floor_now]
	var hall := Building.place(at[0])
	var ready := true
	for i in _squad.men.size():
		var one := _squad.men[i]
		if solo and one != man:
			continue
		if one.place == hall and one.does == Soldier.Does.LISTENS:
			ready = ready and one._for >= Squad.SETS_UP
			continue
		ready = false
		if one.does == Soldier.Does.LANDS:
			continue
		if _squad._travel(one, hall, at[1] + STACKS_AT[i], Soldier.WALKS, delta):
			if one.place != hall: # cut off
				secured[floor_now] = true
				_squad.supplies.set_out(_squad.rests_on())
				return
			one.start(Soldier.Does.LISTENS)
	if ready:
		secured[floor_now] = true
		_game.building.posts[floor_now] = true
		camp_floor = floor_now
		_squad.supplies.set_out(floor_now)
		for one in _squad.men:
			if one.does == Soldier.Does.LISTENS:
				one.start(Soldier.Does.STANDS)
		_squad._shout("\"Halls are clear. Checkpoint's up. If we get split up, meet here.\"", man)


## Each has his own end of the sandbags then, and nobody walks behind the other.
func stacks() -> bool:
	return _trip and _looks_at_floors.is_empty() and floor_now != 0 and floor_now != 26 and not _ahead and not secured.has(floor_now) and _walks_round and _round.is_empty()


## They gave all of it up and are on the roof again.
func gives_up() -> void:
	var roof: bool = secured.has(TOP)
	secured.clear()
	if roof:
		secured[TOP] = true
	_game.building.posts.clear()
	camp_floor = 26


## The first hall of a floor whose switch is broken or off, as long as there are tools for it. On floor 26 they repair it as often as
## it takes, below that once.
func box_to_mend(number: int) -> JunctionBox:
	if not _game.building.live[number]:
		return null
	var has_tools := Toolbox.uses_of(_squad.men) > 0
	for hall: String in Building.HALLS[number]:
		if _game.is_loaded(Building.place(hall)):
			var box := _game.place_called(Building.place(hall)).get_node_or_null("JunctionBox") as JunctionBox
			if box and not box.plug and (has_tools or not box.broken) and (number == 26 or not mended.has(hall)):
				return box
		else:
			_game.place_called(Building.place(hall))
	return null


func _mend(delta: float) -> void:
	var box := box_to_mend(floor_now)
	var man := _squad.leader()
	var hall: String = (box.get_parent() as Level).scene_file_path
	if man.does == Soldier.Does.WORKS:
		if man._for >= (MENDS_FOR if box.broken else SWITCHES_FOR):
			mended[Building.short(hall)] = true
			_puts_right(box)
			man.start(Soldier.Does.STANDS)
			if man.is_shown():
				_squad._say("\"Switch is fixed. Leave it on.\"", man)
	elif _squad._travel(man, hall, box.position.x - 24.0, Soldier.WALKS, delta):
		if man.place != hall: # no way there: it stays dark
			mended[Building.short(hall)] = true
			if floor_now == 26:
				_squad._go(Squad.Task.CAMP)
				_next_at = _game.traces.now() + RESTS_LONG
			return
		man.facing = 1.0
		man.start(Soldier.Does.WORKS)


func _puts_right(box: JunctionBox) -> void:
	if not box.broken:
		box.turn_on(_game)
		return
	for man in _squad.men:
		if Toolbox.spend(man):
			box.repair(_game)
			return


## Back in the camp.
func came_back() -> void:
	if floor_now:
		_next_at = _game.traces.now() + (RESTS_LONG if _fought else RESTS)
	_trip = false
	_fought = false
	floor_now = 0
	solo = false
	_forget_trip()


# --- people behind doors ------------------------------------------------------------------------------------------

## Nobody answered. Or somebody does after all, who had waited for a voice like his.
func finds_someone(hall: String, at_x: float) -> bool:
	if brings or not floor_now in FLOORS or randf() > FINDS:
		return false
	brings = _squad.guests.one_below()
	if brings == null:
		return false
	brings.enter(hall, at_x)
	brings.start(Soldier.Does.STANDS)
	_squad._shout(["\"You're safe. Come out slowly and stay with me.\"", "\"Survivor here. Stay behind me, ID ready.\""].pick_random(), _squad.leader())
	return true


## They stay behind him up to the camp, and find the last bit to the roof alone.
func lead_along(delta: float) -> void:
	if brings == null:
		return
	if not brings.is_out() or _squad.men.is_empty():
		brings = null
		return
	if _squad.task in [Squad.Task.CONTACT, Squad.Task.HOSTILE] or brings.is_talking():
		brings.start(Soldier.Does.STANDS)
		return
	var first := _squad.leader()
	if _squad.task == Squad.Task.SEARCH and floor_now:
		if first.place == brings.place:
			var to := first.x - first.facing * 70.0
			if absf(brings.x - to) > 26.0:
				brings.walk_to(to, Soldier.HURRIES if absf(brings.x - to) > 150.0 else Soldier.WALKS, delta)
			else:
				brings.start(Soldier.Does.STANDS)
		elif Building.is_apartment(Building.short(first.place)) or first.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
			brings.start(Soldier.Does.STANDS)
		else:
			_squad._travel(brings, first.place, first.x, Soldier.HURRIES, delta)
	elif _squad._travel(brings, Squad.ROOF, _squad.guests.spot_of(brings), Soldier.WALKS, delta):
		if brings.place == Squad.ROOF:
			_squad.guests.settle(brings)
			brings = null


# --- noise --------------------------------------------------------------------------------------------------------

## Whatever makes a sound: he goes and looks when it was very loud and near enough.
func hears(place: String, x: float, loud: float) -> void:
	if loud < VERY_LOUD or not _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT] or not _game.building.knows(place) or _game.traces.now() < _looks_at:
		return
	var man := scout()
	if man == null or not man.is_out() or man.does == Soldier.Does.DOWN or absi(_game.building.floor_of(place) - _game.building.floor_of(man.place)) > 1:
		return
	if _squad.is_cleared() and man.place == place or man.mind and man.mind.work.explains(place, x, _game.traces.now()): # they know who that was
		return
	_looks_at = _game.traces.now() + LOOKS_AGAIN
	_with_you = false
	drops_trip()
	_squad._shout("\"That was close. I'm checking it out. Stay on the radio, Doc.\"" if _squad.men.size() > 1 else "\"That was close. I'm checking it out.\"", man, "james")
	if man.does == Soldier.Does.SLEEPS:
		man.start(Soldier.Does.STANDS)
	solo = _squad.men.size() > 1
	floor_now = _game.building.floor_of(place)
	_squad.look_at_noise(place, x)


func _knows_way(man: Soldier, place: String, x: float) -> bool:
	while _squad._way_to(_squad._walks(man.place, man.x), place, x).is_empty():
		if _squad._unseen.is_empty():
			return false
		_game.place_called(_squad._unseen[0]) # nobody has built that part yet
	return true


## Somebody has yelled for them, on this floor or another one, see Yelling. True when he sets out. `into` a room he goes
## for somebody who lies in there, see Fooled, else only as far as its door.
func goes_to_voice(place: String, x: float, into := false) -> bool:
	var man := scout()
	if man == null or not man.is_awake() or not man.is_out() or _squad.screening.uses(man) or brings:
		return false
	_squad.goes_into = place if into else ""
	var knows := _knows_way(man, place, x)
	_squad.goes_into = ""
	if not knows:
		return false
	if _squad.task == Squad.Task.SEARCH: # on their way round: a look there, and then on from door to door
		if solo or _squad._inside or _squad._target or _squad._lamps_left > 0 or _squad._packs:
			return false
		_squad.leads.drop()
		_squad._by_sign = false
		_squad._looks_for = 0.0
		_squad._target = [place, x]
		return true
	if not _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT]:
		return false
	_with_you = false
	drops_trip()
	solo = _squad.men.size() > 1
	floor_now = _game.building.floor_of(place)
	_squad.look_at_noise(place, x)
	if into:
		_squad._target = [place, x]
	return true


# --- with the survivor --------------------------------------------------------------------------------------------

func is_with_you() -> bool:
	return _with_you


func _may_follow(man: Soldier) -> bool:
	return not stays and man == _squad.called("conner") and _squad.men.size() > 1 and _squad.is_cleared() and _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT] and not _squad.is_wary() \
		and not man.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN] and not _game._dying and man.needs.levels.values().min() > 0.25 \
		and not Building.is_duct(_game.level.scene_file_path) and absi(_game.building.floor_of(_game.level.scene_file_path) - _game.building.floor_of(man.place)) <= FLOORS_WITH_YOU


## Conner walks with whoever they know. True while he does, then he has no day of his own.
func walks_with_you(man: Soldier, delta: float) -> bool:
	if not _may_follow(man):
		if man == _squad.called("conner"):
			_with_you = false
		return false
	_with_you = true
	if man.is_talking() or man.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
		return man.does in [Soldier.Does.EATS, Soldier.Does.DRINKS] and man.place != _squad._base().place
	var known := _squad.senses.last_known(SoldierSenses.PERSON)
	if known.is_empty() or _squad.senses.since(SoldierSenses.PERSON) > LOSES_YOU and man.place == known.place and absf(man.x - known.x) < BESIDE * 1.5: # he does not know where they went
		_with_you = false
		return false
	var place: String = known.place
	var at: float = known.x
	if Building.CLOSETS.has(Building.short(place)): # there is no room for two
		at = Building.behind(Building.short(place))[1]
		place = Building.place(Building.behind(Building.short(place))[0])
	var home := Building.home_of(Building.short(place))
	if Building.ROOMS.has(home) and Building.home_of(Building.short(man.place)) != home and _game.is_locked(home): # shut behind them: he waits at the door
		place = Building.place(Building.ROOMS[home][1])
		at = Building.ROOMS[home][2]
	if man.place != place:
		_squad.goes_into = place
		_squad._travel(man, place, at, Soldier.HURRIES, delta)
		_squad.goes_into = ""
		return true
	var side := signf(man.x - at) if absf(man.x - at) > 4.0 else -_game.survivor.facing
	var level := _game.place_called(place)
	var to := at + side * BESIDE
	if to < level.walk_from + 10.0 or to > level.walk_to - 10.0:
		to = at - side * BESIDE
	if absf(man.x - to) > (6.0 if man.does == Soldier.Does.WALKS else STRAGGLES):
		man.walk_to(to, Soldier.HURRIES if absf(man.x - to) > 110.0 else Soldier.WALKS, delta)
	else:
		if man.does != Soldier.Does.GUARDS:
			man.start(Soldier.Does.GUARDS)
		man.facing = -side if fmod(man._for, GLANCES.x) < GLANCES.y else side # he minds the hall, and looks round for them
	_talk(man, delta)
	return true


func _talk(man: Soldier, delta: float) -> void:
	_chat_in -= delta
	if _chat_in > 0.0 or not man.is_shown() or Conversation.current(_game) or _game.is_busy_elsewhere() or _squad._says_wait > 0.0 or _game.mimic.gap() < 900.0:
		return
	_chat_in = randf_range(CHATS.x, CHATS.y)
	_squad._say("\"%s\"" % CHATTER[_chat % CHATTER.size()], man)
	_chat += 1


# --- the ropes ----------------------------------------------------------------------------------------------------

## Their way out for everybody: from the roof to the window of floor 26, and from there down the elevator shaft. They build it
## floor by floor, half an hour for each, and that is the first thing they do wherever they set up their camp. Before it
## reaches that floor they go no further, and nobody is brought up from there.

## Hours of it that are missing where they live now, 0 when there is nothing to do.
func rope_left() -> float:
	var number := _squad.rests_on()
	if _game.building.is_lift_done() or Building.has_no_shaft(number):
		return 0.0
	return _game.building.rope_left(number)


## How much of it is there, from 0 to 1.
func rope_done() -> float:
	return 1.0 - rope_left() / ((Building.TOP_ROPE - _squad.rests_on() + 1) * Building.ROPE_TAKES)


## People can be pulled up from their camp.
func is_rigged() -> bool:
	return rope_left() <= 0.001


## Where one stands to do it: at the window on 26, else in front of the shaft.
func _ropes_at(number: int) -> float:
	return Squad.WINDOW[1] if number == 26 else Building.SHAFT_AT[number][1]


## One of them does it while the other minds the hall. True while he is at it.
func rigs(man: Soldier, delta: float) -> bool:
	if _game.work_lights.goes_on(man, delta) or is_rigged() and _game.work_lights.packs_up(man, delta):
		return true
	if is_rigged() or not _game.building.camp or not _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.SEARCH]:
		return false
	if man.does == Soldier.Does.WORKS:
		_game.work_lights.lights(man, delta)
		return true
	if _squad.men.any(func(other: Soldier) -> bool: return other != man and other.is_awake() and other.place == man.place and (is_at_ropes(other) or other == _rigger)):
		return false
	_rigger = man
	if man.walk_to(_squad.free_spot(man, _ropes_at(_squad.rests_on()) + WORKS_AT), Soldier.WALKS, delta):
		man.facing = 1.0
		man.start(Soldier.Does.WORKS)
	return true


func is_at_ropes(man: Soldier) -> bool:
	return man.does == Soldier.Does.WORKS and not is_rigged() and man.place == _squad.camp().place and absf(man.x - _ropes_at(_squad.rests_on())) < 100.0


## Hours of work on it, by whoever kneels there.
func pass_time(man: Soldier, hours: float) -> void:
	if is_at_ropes(man):
		add_work(hours)


func add_work(hours: float) -> void:
	var building := _game.building
	var was := building.rigged_to()
	building.rope_work = minf(building.rope_work + hours, (FLOORS[0] - _lowest() + 1) * Building.ROPE_TAKES)
	var now := building.rigged_to()
	if now == was:
		return
	_squad.hangs_rope(true)
	if now < 26:
		_squad.hangs_shaft_rope(true, now)
	if is_rigged():
		for man in _squad.men:
			if man == _rigger and man.does == Soldier.Does.WORKS:
				man.start(Soldier.Does.STANDS)
		_squad._shout("\"%s\"" % ("Rope's up at the window. We can pull people up to the roof." if now == 26 else "Shaft's rigged down to %d. We can pull people up from here." % now), _rigger if _rigger in _squad.men else _squad.men[0], "all")
		_rigger = null


## The last floor with a shaft that they get into.
static func _lowest() -> int:
	return FLOORS.filter(func(number: int) -> bool: return not Building.has_no_shaft(number)).min()


# --- the rest -----------------------------------------------------------------------------------------------------

## The helicopter is broken: they look for tools on every floor, and find some after a while.
func look_for_kit() -> void:
	if kit_at <= 0.0:
		kit_at = _game.traces.now() + randf_range(14.0, 20.0)


func has_kit() -> bool:
	return kit_at > 0.0 and _game.traces.now() >= kit_at and not _squad.men.is_empty()


## Hours went by at once.
func skip(hours: float) -> void:
	_with_you = false
	if _squad.men.is_empty() or not _game.building.camp:
		return
	_make_theirs(26)
	add_work(minf(hours, rope_left()))
	_game.alife.police_radio.passes(hours)
	var now := _game.traces.now()
	for i in FLOORS.size():
		var ahead := still_to_do()
		if ahead.is_empty() or _squad.objectives.protects():
			break
		var starts: float = _since.get(ahead[0], maxf(now - hours, _since.get(floors[-1], -INF) + _squad.objectives.lasts() if floors else -INF))
		starts = _skips_from.get(ahead[0], starts)
		if starts + FLOOR_TAKES > now:
			if starts <= now: # so that several short stretches add up
				_skips_from[ahead[0]] = starts
			break
		_skips_from.clear()
		_since[ahead[0]] = starts
		_squad.supplies.pack_up(_squad.rests_on())
		_make_theirs(ahead[0])
		camp_floor = ahead[0]
		add_work(_game.building.rope_left(ahead[0]))
		_squad.supplies.set_out(ahead[0])
		floors.append(ahead[0])
		_squad.rescue.collects(ahead[0])
		for room: String in Building.ROOMS:
			if Building.is_apartment(room) and Building.ROOMS[room][1] in Building.HALLS[ahead[0]] and _game.alife.holder_of(Building.place(room)) == null:
				_game.glowsticks.marks_unseen(_squad.men[0], room, starts + FLOOR_TAKES)
		_squad.objectives.done_at[ahead[0]] = starts + FLOOR_TAKES
		if randf() < 0.6:
			var one := _squad.guests.one_below()
			if one:
				_squad.guests.settle(one)
	if brings:
		_squad.guests.settle(brings)
		brings = null


## Hours until every door of a floor has been tried, and until they are on the next one, nights included.
const FLOOR_TAKES := 3.2
const FLOOR_LASTS := 11.0


## Sandbags, power and switches, all at once.
func _make_theirs(number: int) -> void:
	if number == 26:
		for which: int in _game.mains.broken():
			_game.mains.mend(which)
	secured[TOP] = true
	secured[number] = true
	if number != 26:
		_game.building.posts[number] = true
		starts_at_once(number)
	for hall: String in Building.HALLS[number]:
		_game.place_called(Building.place(hall))
	_game.dangers.mend_floor(number)
	var box := box_to_mend(number)
	while box:
		mended[Building.short((box.get_parent() as Level).scene_file_path)] = true
		_puts_right(box)
		box = box_to_mend(number)


func to_save() -> Dictionary:
	return {floors = floors.duplicate(), secured = secured.duplicate(), mended = mended.duplicate(), next_at = _next_at, stays = stays, kit_at = kit_at, chat = _chat, camp = camp_floor, since = _since.duplicate(), scouted = _scouted.duplicate(), engines = engines.duplicate(), engine_work = engine_work.duplicate(), round_at = _round_at, brings = brings.look if brings else ""}


func from_save(kept: Dictionary) -> void:
	start_over()
	floors = kept.get("floors", []).duplicate()
	secured = kept.get("secured", {TOP: true}).duplicate()
	mended = kept.get("mended", {}).duplicate()
	_game.building.posts.clear()
	for number: int in secured:
		if number < 26 and _squad.is_out():
			_game.building.posts[number] = true
	_next_at = kept.get("next_at", 0.0)
	camp_floor = kept.get("camp", 26)
	_since = kept.get("since", {}).duplicate()
	_scouted = kept.get("scouted", {}).duplicate()
	engine_work = kept.get("engine_work", {}).duplicate()
	engines = kept.get("engines", {}).duplicate()
	_round_at = kept.get("round_at", 0.0)
	stays = kept.get("stays", true)
	kit_at = kept.get("kit_at", 0.0)
	_chat = kept.get("chat", 0)
	var one := _squad.guests.called(kept.get("brings", ""))
	if one: # they are up there by now
		_squad.guests.settle(one)
