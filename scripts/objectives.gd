class_name Objectives
extends RefCounted
## What the soldiers want to do next (`game.squad.objectives`), as part of the A-Life system: like a resident with their deeds,
## they weigh everything there is to do again and again, by the hour, by who is with them, by what they know of the ways and
## by what they fear, and then do what is worth most. So their orders change with whatever happens. Sweep does the work.
##
## Wells always has something to do. Nobody stands guard for its own sake: only when somebody is with them who needs it, a
## resident or the survivor with their blood test. Then Rynn stays with them at the checkpoint in front of the elevator, and
## Wells finishes the floor and scouts ahead. They evacuate one floor at a time: the doors of the next one wait until everybody
## from this one is tested and gone. With nobody to look after they go together.

## What each is worth before anything speaks against it.
const WORTH := {power = 100.0, hive = 85.0, link = 95.0, doors = 62.0, ahead = 60.0, engine = 56.0, take = 52.0, again = 50.0, scout = 48.0, round = 22.0}
## With people in the camp the floors ahead matter more: they cannot move there yet. And at night, when nobody opens a door.
const SCOUTS_FOR_PEOPLE := 10.0
const SCOUTS_AT_NIGHT := 8.0
## Hours in which they knock and move, and hours after which they knock again where nobody answered, when they have the
## time for that or know of somebody there. See waits().
const BY_DAY := [7.0, 20.0]
const KNOCKS_AGAIN := 3.0
## Their pace. They want to get through the whole building before the helicopter leaves. So many hours they expect a floor to
## take, until they know better, and what they learn from each. With less time to spare for each floor than HASTY they knock
## once and move on. And hours for which somebody they noticed on a floor counts as being there.
const EXPECTS := 3.0
const LEARNS := 0.4
const TAKES := Vector2(1.0, 7.0)
const HASTY := 0.5
const STILL_THERE := 12.0
## Floors that he knows ahead of them: usually, and when he has the time, because the others cannot leave or are asleep.
const AHEAD := 2
const FAR_AHEAD := 3
## How much a floor loses where they fear it, and where they knew it to be within so many hours.
const FEAR := 30.0
const WAS_THERE := 26.0
const FORGETS_AFTER := 2.0
## They drop what they are at when something else is worth so much more, and think about that every so many seconds.
const BETTER := 14.0
const THINKS_EVERY := 1.5
const FIT := 0.35
## Hours before the helicopter leaves in which they no longer begin with a floor.
const NO_NEW_FLOOR := 3.0
const NAMES := {power = "power on floor %d", hive = "its nest on %d", link = "the police on floor %d", doors = "the doors on %d", ahead = "the doors on %d, ahead of the others", engine = "the generator on %d", take = "moving to floor %d", again = "the second knock on %d", scout = "scouting %d", round = "a walk through %d"}

## What they are at: {what, floor, worth}, or {}.
var now := {}
## The hour at which every door of a floor was done, and floors where they have knocked a second time.
var done_at := {}
var twice := {}
## Hours that a floor takes them, from what they have done so far.
var takes := EXPECTS
var _was_hasty := false
var _thinks := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func start_over() -> void:
	now = {}
	done_at.clear()
	twice.clear()


# --- how fast ------------------------------------------------------------------------------------------------------------

## Hours of daylight until the helicopter leaves, those are the ones for doors.
func day_left() -> float:
	var hours := maxf(0.0, _game.flight.hours_left() - NO_NEW_FLOOR)
	if _squad.last_man.is_on():
		return hours
	var hour := _game.clock.hour
	var all_of_it := 0.0
	while hours > 0.0:
		var part := minf(hours, 0.5)
		if Person.is_in(BY_DAY, fposmod(hour, 24.0)):
			all_of_it += part
		hour += part
		hours -= part
	return all_of_it


## Hours to spare for each floor that is left, below 0 when they will not get through all of them.
func spare() -> float:
	var left := _squad.sweep.still_to_do()
	var engines := 0.0
	for number: int in left:
		if not _squad.sweep._is_engine_done(number):
			engines += maxf(0.0, Sweep.ENGINE_TAKES - _squad.sweep.engine_work.get(number, 0.0))
	return (day_left() - left.size() * takes - engines * (BY_DAY[1] - BY_DAY[0]) / 24.0) / (left.size() + 1.0) # they work on those at night as well


## Hours from one floor to the next, nights included, for when time goes by in stretches.
func lasts() -> float:
	return (takes + (0.0 if is_hasty() else minf(spare(), KNOCKS_AGAIN))) * 24.0 / (BY_DAY[1] - BY_DAY[0])


func is_hasty() -> bool:
	return spare() < HASTY


## Hours until they knock again on that floor, and stay there for it. 0 when they do not: nobody is known to be there, and
## there is too much left to do elsewhere.
func waits(number: int) -> float:
	if not known_on(number).is_empty():
		return KNOCKS_AGAIN
	return 0.0 if is_hasty() else minf(spare(), KNOCKS_AGAIN)


## Residents they saw or heard there a while ago, and who are not with them.
func known_on(number: int) -> Array:
	var found := {}
	for man in _squad.men:
		if man.mind == null:
			continue
		for id: String in man.mind.senses.knows:
			var at: Dictionary = man.mind.senses.last_known(id)
			if at.is_empty() or _game.traces.now() - at.at > STILL_THERE or _game.building.floor_of(at.place) != number:
				continue
			var one := _game.alife.person(id)
			if one is Civilian and not one is Officer and not _squad.rescue.has(one) and not _squad.rescue.must_stay_in(one):
				found[id] = true
	for id: String in _squad.rescue.listed_on(number):
		found[id] = true
	return found.keys()


## Every door of a floor is done.
func finishes(number: int, since: float) -> void:
	done_at[number] = _game.traces.now()
	if since > 0.0:
		takes = lerpf(takes, clampf(_game.traces.now() - since, TAKES.x, TAKES.y), LEARNS)


## One of them says so when they have to hurry, or clearly have time again.
func _tells_pace() -> void:
	if is_hasty() == _was_hasty or _was_hasty and spare() < HASTY * 1.6 or _squad.sweep.still_to_do().is_empty():
		return
	_was_hasty = not _was_hasty
	_squad._shout("\"We're behind. One knock per door, then we move on.\"" if _was_hasty else "\"Back on schedule. We knock twice again.\"", _squad.leader(), "all")


# --- who stays ---------------------------------------------------------------------------------------------------------

## Somebody is with them down there who needs them: residents they look after, or whoever gives blood or waits for it.
func protects() -> bool:
	return _squad.test_line.holds_camp() or _squad.rescue.people().any(func(one: Folk) -> bool: return one.place != Squad.ROOF)


## Who stays with them: the medic, or without him one of the others. Nobody when there is only one left: then they come along.
func keeper() -> Soldier:
	var medic := _squad.called("james")
	return medic if medic or _squad.men.size() < 2 else _squad.men[0]


## He keeps watch at the camp: the medic while there is somebody to look after, or the other one when the medic cannot.
func guards(man: Soldier) -> bool:
	if not protects():
		return false
	return man == keeper() or not _can_guard(keeper())


func _can_guard(man: Soldier) -> bool:
	return man != null and man.is_out() and man.is_awake() and man.place == _squad.camp().place


func _is_fit(man: Soldier) -> bool:
	return man.is_out() and man.is_awake() and man.needs.levels.values().min() >= FIT


## Both of them leave: nobody needs the other one there, and he is up to it.
func go_together() -> bool:
	if _squad.men.size() < 2 or protects():
		return false
	var other := _squad._partner(_squad.sweep.scout())
	return _is_fit(other) and not _squad.is_bedtime(other) and not _squad.screening.uses(other) and not _squad.rescue.uses(other)


# --- what to do ----------------------------------------------------------------------------------------------------------

func is_day() -> bool:
	return Person.is_in(BY_DAY, _game.clock.hour) or _squad.last_man.is_on() # he has no night to lose


## Everything there is to do right now, the best first.
func all() -> Array:
	var sweep := _squad.sweep
	var list := []
	if sweep.camp_floor == 26 and sweep.box_to_mend(26):
		_add(list, "power", 26)
	if _game.building.camp and sweep.secured.has(26) and not _squad._leaves_within(NO_NEW_FLOOR) and _game.alife.police_radio.wants_link(): # they called over the radio
		_add(list, "link", _game.alife.police_radio.link_floor())
	var left := sweep.still_to_do()
	var begun := left.filter(func(number: int) -> bool: return sweep.secured.has(number) or _squad.last_man.backs_out() and number in _squad.last_man.knows)
	if is_day() and _squad.raid.is_due(): # as long as it sleeps next to their camp nothing else is safe
		_add(list, "hive", sweep.camp_floor)
	if is_day():
		for number: int in begun:
			_add(list, "doors", number)
		for number: int in sweep.floors:
			if _is_worth_again(number):
				_add(list, "again", number)
	var ahead := left.filter(func(number: int) -> bool: return not number in begun)
	var held := protects() if _squad.men.size() > 1 else _squad.test_line.holds_camp()
	sweep.waits_for_plug = false
	if ahead and _squad.last_man.is_on() and not held and begun.is_empty() and not _squad.breach.is_waiting(): # no time to look first, or for power
		if not _squad._leaves_within(NO_NEW_FLOOR):
			_add(list, "take", ahead[0])
	elif ahead and not _squad._leaves_within(NO_NEW_FLOOR):
		var next: int = ahead[0]
		var unseen := ahead.slice(0, FAR_AHEAD if held or not is_day() else (1 if is_hasty() else AHEAD)).filter(func(number: int) -> bool: return not sweep.has_scouted(number))
		if unseen:
			_add(list, "scout", unseen[0], (SCOUTS_FOR_PEOPLE if held else 0.0) + (0.0 if is_day() else SCOUTS_AT_NIGHT))
		if sweep.has_scouted(next):
			var is_dark := not sweep._is_engine_done(next)
			if is_dark and sweep.can_start(next):
				_add(list, "engine", next)
			elif is_dark:
				sweep.waits_for_plug = sweep.waits_on(next)
			if is_day() and held and _squad.last_man.is_on() and begun.is_empty() and not (is_dark and sweep.can_start(next)): # else one floor at a time
				_add(list, "ahead", next)
			if is_day() and not held and begun.is_empty() and not (is_dark and (sweep.can_start(next) or sweep.waits_for_plug)) and not _squad.breach.is_waiting() and (twice.has(sweep.camp_floor) or silent(sweep.camp_floor).is_empty() or waits(sweep.camp_floor) == 0.0):
				_add(list, "take", next)
	if sweep.is_round_due() and not is_hasty():
		_add(list, "round", sweep.camp_floor)
	list = list.filter(func(one: Dictionary) -> bool: return _squad.last_man.may(one.what))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.worth > b.worth)
	return list


func _add(list: Array, what: String, number: int, more := 0.0) -> void:
	list.append({what = what, floor = number, worth = WORTH[what] + more - (danger(number) if not what in ["power", "hive"] else 0.0)})


## What speaks against a floor: what they went through there, and that they knew it to be there a short while ago.
func danger(number: int) -> float:
	var most := 0.0
	for man in _squad.men:
		if man.mind == null:
			continue
		for hall: String in Building.HALLS[number]:
			most = maxf(most, man.mind.fears(Building.place(hall)) * FEAR)
		var it: Dictionary = man.mind.senses.last_known(Mind.IT)
		if it and _game.building.floor_of(it.place) == number:
			most = maxf(most, WAS_THERE * clampf(1.0 - (_game.traces.now() - it.at) / FORGETS_AFTER, 0.0, 1.0))
	return most


## Nobody answered at some locked door there, some hours ago. They may have been out, or asleep, or too afraid.
func _is_worth_again(number: int) -> bool:
	if not number in _squad.sweep.floors or twice.has(number) and not _squad.last_man.is_on() or silent(number).is_empty():
		return false
	var after := waits(number)
	return after > 0.0 and _game.traces.now() >= done_at.get(number, INF) + after


## They will not knock there again: it was the second time, or there is no time for one.
func is_last_knock(room: String) -> bool:
	var number := _game.building.floor_of(Building.place(Building.ROOMS[room][1]))
	return twice.has(number) or waits(number) <= 0.0


func silent(number: int) -> Array:
	return _squad.knocked.keys().filter(func(room: String) -> bool: return _squad.knocked[room] == "nobody" and _game.is_locked(room) and _game.building.floor_of(Building.place(Building.ROOMS[room][1])) == number)


## The best thing to do, which they do from now on. {} when there is nothing, or when Wells is needed right here.
func choose() -> Dictionary:
	now = {}
	if protects() and _squad.men.size() > 1 and not _can_guard(keeper()): # nobody would be with them
		return {}
	_tells_pace()
	var list := all()
	if list and list[0].worth > 0.0:
		now = list[0]
	return now


## Every frame while they are out. Whoever turns up on the way needs Rynn from then on, and when something else has become
## more important, they turn round.
func run(delta: float) -> void:
	if _squad.task == Squad.Task.SEARCH and _squad.men.size() == 1 and not _squad._packs and _game.building.camp and protects() and _squad._target.is_empty() and not _squad.callers.is_coming() and not _squad.test_line.at_door and _is_out_for_more():
		_squad._shout("\"I'm alone with you now. No more doors. Back to the camp.\"", _squad.men[0])
		_squad.sweep.drops_trip()
		_squad._doors_left = 0
		_squad._door = ""
		now = {}
		return
	if now.is_empty() or _squad.task != Squad.Task.SEARCH or _squad.callers.is_coming():
		return
	_thinks -= delta
	if _thinks > 0.0:
		return
	_thinks = THINKS_EVERY
	var sweep := _squad.sweep
	if protects() and not sweep.solo and _squad.men.size() > 1 and not sweep.stacks():
		var stays := keeper()
		if stays and stays.is_awake():
			sweep.solo = true
			_squad._shout("\"I'll take them to the checkpoint%s. Finish the floor.\"" % (" and run the test" if stays.look == "james" else ""), stays, "conner")
	if not now.what in ["scout", "round"] or _squad.leader().does in [Soldier.Does.WORKS, Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
		return
	var list := all()
	var same := list.filter(func(one: Dictionary) -> bool: return one.what == now.what and one.floor == now.floor)
	if same.is_empty() and now.what == "scout":
		return
	var worth: float = same[0].worth if same else WORTH.round
	if list and list[0].worth > worth + BETTER:
		_squad._shout("\"Change of plan. Next is %s.\"" % in_words(list[0]), _squad.leader(), "all")
		sweep.drops_trip()
		now = {}


func _is_out_for_more() -> bool:
	return _squad._doors_left > 0 or _squad.sweep._trip or _squad._door != ""


static func in_words(one: Dictionary) -> String:
	return NAMES[one.what] % one.floor


func words() -> String:
	return "%s   next: %s%s" % ["at " + in_words(now) if now else "no order", ", ".join(all().map(func(one: Dictionary) -> String: return "%s %d" % [in_words(one), one.worth])), ("   somebody to protect" if protects() else "") + "   %.1f h of day left, %.1f h a floor, %.1f h to spare each%s, on this floor: %s" % [day_left(), takes, spare(), " (in a hurry)" if is_hasty() else "", ", ".join(known_on(_squad.sweep.camp_floor)) if known_on(_squad.sweep.camp_floor) else "nobody known"]]


func to_save() -> Dictionary:
	return {done_at = done_at.duplicate(), twice = twice.duplicate(), takes = takes}


func from_save(kept: Dictionary) -> void:
	start_over()
	done_at = kept.get("done_at", {}).duplicate()
	twice = kept.get("twice", {}).duplicate()
	takes = kept.get("takes", EXPECTS)
