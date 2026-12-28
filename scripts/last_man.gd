class_name LastMan
extends RefCounted
## What happens after the soldiers below have lost somebody (`game.squad.last_man`). As soon as half of those who landed are
## dead, whoever is left calls it off and begins an evacuation: a day to save as many people as they can. Then they take off with
## whoever is clean, and everybody else stays behind. With fewer dead they say so and go on. Nobody comes back by themselves:
## it takes a flare or a call by radio, and then somebody else is there for the dead, see Squad.PRIVATES.
##
## Until then they talk about it, see LossTalk, and tell everybody who can hear them to go home and wait there: out of every
## intercom, once the line is up, and with a shout in each hall they come through. Whoever heard it stays in (`army_told`,
## see Requests.is_told_inside), unless they starve.
##
## Wells goes on with the mission as if nothing had happened, floor after floor. Rynn on his own gives up the search: he goes
## back up, and from there only to doors on floors that they have already secured. Nobody sleeps through that day, and a door
## where nobody answered gets another knock every few hours.
##
## With the only kit for blood tests lost, a quick strip has to do for the residents, see Rescue.

const HOURS := 24.0
## So many of those who landed have to be dead.
const CALLED_OFF := 0.5
## He lies down when he is as tired as that, and gets up again at that.
const SLEEPS_BELOW := 0.3
const GETS_UP_AT := 0.6
## Rynn alone only does these, see Objectives.WORTH.
const FOR_THE_MEDIC := ["power", "doors", "again", "round"]
## They speak about it for so many hours, and so many after they are back.
const MOURNS := 72.0
## Whoever was told stays at home for so long after they have left.
const WAITS_ON := 12.0
## The third call comes so many hours before they leave.
const LAST_CALL := 2.2
## Between two shouts in the same hall.
const SHOUTS_AGAIN := 8.0

## The hour at which they take off, or -1 while all of them live or nobody does.
var until := -1.0
## When they were back after it.
var came_back := -INF
## Floors that they had secured by then. Nothing of theirs stands there any more once he was up on the roof.
var knows := []
## Who died last: {look, name, at}, or empty.
var lost := {}
var _has_said := false
var _again := false
## How many of LossTalk.CALLS everybody has heard.
var _calls := 0
var _shouted := {}
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func is_on() -> bool:
	return until >= 0.0


## One of the men below is dead. The day that begins once it is half of them is not longer for the next.
func count(man: Soldier) -> void:
	if man == _squad.pilot:
		return
	lost = {look = man.look, name = Squad.short_name(man), at = _game.traces.now()}
	SmallTalk._grieved.clear()
	_has_said = false
	_again = is_on()
	if _squad.men.is_empty():
		until = -1.0
	elif not is_on() and _squad.men.size() + _squad.vanguard.men.size() <= _squad.landed_with * (1.0 - CALLED_OFF):
		until = _game.traces.now() + HOURS
		knows = _squad.sweep.secured.keys()
		_calls = 0
		_shouted.clear()
		_squad._packs_for_more = false
		_game.flight.leaves_in(HOURS)


## They have not got over it yet.
func mourns() -> bool:
	return not lost.is_empty() and not _squad.men.is_empty() and _game.traces.now() < maxf(lost.at, came_back) + MOURNS


func ends() -> void:
	until = -1.0


## Rynn on his own gives up on the floors that they have not reached yet, and runs for the helicopter.
func backs_out() -> bool:
	return is_on() and _squad.men.size() == 1 and _squad.called("james") != null


## They fight on where they are, or fall back to the camp, and never leave because of it.
func goes_on() -> bool:
	return is_on() and not backs_out()


func may(what: String) -> bool:
	if _squad.men.size() == 1 and _squad.objectives.protects(): # he would leave them alone in the camp
		return what == "power"
	return not backs_out() or what in FOR_THE_MEDIC


func sleeps(man: Soldier) -> bool:
	return man.needs.levels.rest < (GETS_UP_AT if man.does == Soldier.Does.SLEEPS else SLEEPS_BELOW)


func hours_in_words() -> String:
	var left := ceili(until - _game.traces.now() - 0.2)
	if left <= 1:
		return "one hour" if left == 1 else "a few minutes"
	var words: Array = ["two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "twenty-one", "twenty-two", "twenty-three", "twenty-four"]
	return words[mini(left, 24) - 2] + " hours"


## As soon as it is quiet they tell the pilot and everybody else, and whoever knows them finds it in writing.
func run() -> void:
	if not is_on() and (_has_said or lost.is_empty()) or _squad.men.is_empty() or not _squad.task in [Squad.Task.POST, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.SEARCH] or _squad.is_wary() or _squad._says_wait > 0.0 or _squad.radio.is_on():
		return
	var man := _speaker()
	if man == null:
		return
	if not _has_said:
		_report(man)
	elif _calls == 0 or _calls == 1 and until - _game.traces.now() < HOURS * 0.5 or _calls == 2 and until - _game.traces.now() < LAST_CALL:
		calls_everybody(_calls)
	elif man.place != Squad.ROOF and _squad.task == Squad.Task.SEARCH:
		_shout_in(man)


## Whoever leads, or somebody else while he has no hand free.
func _speaker() -> Soldier:
	for man: Soldier in [_squad.leader()] + _squad.men:
		if man.has_hand_free():
			return man
	var first := _squad.leader()
	if (not _has_said or _calls == 0) and first.is_out() and first.does == Soldier.Does.WORKS and not _game.medics.uses(first): # that comes before any elevator
		first.start(Soldier.Does.STANDS)
		return first
	return null


func _report(man: Soldier) -> void:
	_has_said = true
	var goes_on := not is_on()
	for one: Soldier in _squad.men + [_squad.pilot]: # the last of them hears of it now
		if one.is_out() and one.is_awake() and one.look != lost.look:
			one.mind.trauma.loses(lost.look, "told", _squad.fallen[-1].place)
	var line := LossTalk.fill(_squad, LossTalk.REPORTS.goes_on if goes_on else (LossTalk.REPORTS.again if _again else LossTalk.of(LossTalk.REPORTS, man.look)))
	if _squad.pilot.is_awake() and _squad.pilot.is_out():
		_squad.radio.talk([[man.look, line], ["pilot", LossTalk.fill(_squad, LossTalk.COPIES.goes_on if goes_on else LossTalk.of(LossTalk.COPIES, man.look))]])
	else:
		_squad._shout("\"%s\"" % line, man)
	if not _again and not goes_on:
		_squad.sweep.leave_word("", "We lost %s. The helicopter leaves tomorrow at about %s. Whoever has a clean blood test by then comes along. If you don't, stay in your apartment and wait. After that only a flare on the roof brings somebody back, and that takes a day." % [lost.name if lost.look != "james" else "our medic", WatchPage.clock_words(_game.clock.hour)])


## Out of every intercom that works, once their generator feeds that line. False while it does not.
func calls_everybody(which: int) -> bool:
	var man := _speaker()
	if man == null or not Intercom.is_fed(_game):
		return false
	_calls = maxi(_calls, which + 1)
	var line := LossTalk.fill(_squad, LossTalk.of(LossTalk.CALLS, man.look)[which])
	_squad._shout("\"%s\"" % line, man)
	var rooms := _game.room_calls
	var rings := {}
	for one in _game.alife.alive():
		if one.is_out() and one.is_awake():
			var room := Building.place(RoomCalls.room_of(one.place))
			if not rings.has(room):
				rings[room] = Building.ROOMS.has(Building.short(room)) and rooms.can_ring(room)
			if rings[room] or one.place == man.place:
				_tells(one, man)
	var here := Building.place(RoomCalls.room_of(_game.mimic.place))
	if Building.ROOMS.has(Building.short(here)) and rooms.can_ring(here):
		_game.mimic.calls.hears_line(_game.mimic.place, _game.mimic.x)
	var intercom := VoiceCall.near(_game)
	if intercom and intercom.can_speak(_game) and man.place != _game.level.scene_file_path:
		intercom.speak(_game, line)
	return true


## Loud enough for everybody in this hall and behind its doors.
func _shout_in(man: Soldier) -> void:
	var hall := Building.short(man.place)
	if not Building.HALLS.values().any(func(halls: Array) -> bool: return hall in halls) or _game.traces.now() < _shouted.get(hall, -INF) + SHOUTS_AGAIN:
		return
	_shouted[hall] = _game.traces.now()
	_squad._shout("\"%s\"" % LossTalk.of(LossTalk.SHOUTS, man.look).pick_random(), man)
	for one in _game.alife.alive():
		var room := RoomCalls.room_of(one.place)
		if one.is_out() and one.is_awake() and (one.place == man.place or Building.ROOMS.has(room) and Building.ROOMS[room][1] == hall):
			_tells(one, man)


## Whoever lives here goes home and waits. Robbers do as they like, and whoever is with the soldiers or the police is told by them.
func _tells(one: Folk, by: Soldier) -> void:
	if not one is Civilian or one is Officer or one.mind.is_its_own() or one.faction == Living.ROBBERS or _squad.rescue.has(one) or _squad.rescue.is_enemy(one) or _game.alife.custody.has(one):
		return
	one.memory.army_told = until + WAITS_ON
	one.mind.hears_of("evacuation", 0.8, "heard", by.id_of())
	if one.living() and one.living().home_path() != one.place:
		one.living().choose()


## They are here again, with more people. Nobody has to wait for them any longer.
func are_back() -> void:
	SmallTalk._grieved.clear()
	came_back = _game.traces.now() if not lost.is_empty() else -INF
	for one in _game.alife.alive():
		one.memory.erase("army_told")


func to_save() -> Dictionary:
	return {until = until, said = _has_said, again = _again, knows = knows.duplicate(), lost = lost.duplicate(), came_back = came_back, calls = _calls, shouted = _shouted.duplicate()}


func from_save(kept: Dictionary) -> void:
	until = kept.get("until", -1.0)
	_has_said = kept.get("said", false)
	_again = kept.get("again", false)
	knows = kept.get("knows", []).duplicate()
	lost = kept.get("lost", {}).duplicate()
	came_back = kept.get("came_back", -INF)
	_calls = kept.get("calls", 0)
	_shouted = kept.get("shouted", {}).duplicate()
