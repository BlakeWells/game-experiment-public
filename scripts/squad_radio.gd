class_name SquadRadio
extends RefCounted
## The radios of Rynn, Wells and Reyes. A line meant for somebody too far away to hear it goes over the air: whoever speaks
## lifts the radio to the mask, whoever is meant puts a hand on the headset and listens (see `Soldier.use_radio`). The
## survivor only hears it out of a radio of their own, see Handsets. More than `Handsets.CLEAR` floors apart they don't hear
## each other: whoever asked gets no answer. `calls` sends one line, `talk` several in turn. While
## nothing happens and they are apart, they check on each other by themselves.
##
## It is only for show: nobody waits for it, and nobody has a hand free for it in a fight.

## Further apart than this they use the radio, also in the same place.
const FAR := 420.0
## Real seconds between two checks, and how long whoever got no answer goes on listening.
const EVERY := Vector2(55.0, 130.0)
const HOPES := 5.0
const NO_WORD := ["{other}, say again?", "{other}, do you copy?", "{other}, come in. ... Nothing."]
const LINES := [
	[["james", "Wells, Rynn. Radio check."], ["conner", "Loud and clear, Doc."]],
	[["conner", "Doc, Wells. Hall is clear."], ["james", "Copy. Watch the vents."]],
	[["conner", "Rynn, Wells. No contact. Continuing."], ["james", "Copy. Take your time."]],
	[["james", "Wells, what's your position?"], ["conner", "Right where I should be, Doc. All quiet."], ["james", "Copy. Check in every ten minutes."]],
	[["pilot", "Valkyrie-Two to ground team. Status?"], ["james", "All good. No casualties."], ["pilot", "Copy. Roof is quiet."]],
	[["james", "Valkyrie-Two, Rynn. How's the roof?"], ["pilot", "Clear. Light's good."], ["james", "Copy."]],
	[["pilot", "Wells, Valkyrie-Two. Watch your time down there."], ["conner", "Yes, ma'am."]],
	[["conner", "Valkyrie-Two, Wells. Fuel status?"], ["pilot", "No change. Enough to get us home."]],
]
const QUIET_TASKS := [Squad.Task.POST, Squad.Task.CAMP, Squad.Task.SEARCH, Squad.Task.CHECKPOINT]

var _squad: Squad
var _game: Game
var _wait := 25.0
var _told := []
var _talk := []
var _next := 0.0
## Its own dice, so that what the squad does stays the same with and without it.
var _dice := RandomNumberGenerator.new()


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func is_apart(one: Soldier, other: Soldier) -> bool:
	return one.place != other.place or absf(one.x - other.x) > FAR


## The ids of those whom `to` means, for Records.
func meant(man: Soldier, to: String) -> Array:
	return _squad.everybody().filter(func(one: Soldier) -> bool: return to != "" and one != man and one.is_out() and (to == "all" or one.look == to)).map(func(one: Soldier) -> String: return one.id_of())


## `man` says something that is meant for `to`, a look, or for all of them with "all". True when it went over the air.
## `hopes` is for a call that nobody answers.
func calls(line: String, man: Soldier, to: String, hopes := false) -> bool:
	if not man.is_out():
		return false
	var far := _squad.everybody().filter(func(one: Soldier) -> bool: return one != man and (to == "all" or one.look == to) and one.is_out() and is_apart(one, man))
	if far.is_empty() and not hopes:
		return false
	var lasts := Speech.how_long(line)
	man.use_radio("radio", lasts)
	_game.sounds.play_from(man.place, "radio_click", _game, man.x, 0.3)
	_game.sounds.air(lasts, man.place, _game, man.x, 0.35)
	if hopes:
		man.listen_after(HOPES)
	var is_heard: bool = _game.speech.reaches(man.place, man.x, Speech.loud_of(line))[0] >= Speech.UNDERSTOOD
	if is_heard:
		_game.mimic.calls.radio.overhears(Handsets.ARMY, line, man.place)
	else:
		_game.handsets.comes_out(Handsets.ARMY, line, man)
	for one: Soldier in far:
		if one.is_awake() and hears(one, man):
			one.use_radio("ear", lasts + 0.4)
	return true


func hears(one: Soldier, other: Soldier) -> bool:
	return _game.handsets.reaches(one.place, other.place)


## Several of them in turn: [[look, line], ...]. It breaks off when one of them has something else to do.
func talk(lines: Array) -> void:
	if _talk.is_empty():
		_talk = lines.duplicate()
		_next = 0.0


func is_on() -> bool:
	return not _talk.is_empty()


func update(delta: float) -> void:
	if is_on():
		_next -= delta
		if _next <= 0.0:
			_go_on()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 4.0
	if not _squad.task in QUIET_TASKS or _squad.outlaw or _squad.is_wary() or _squad._says_wait > 0.0 or Conversation.current(_game):
		return
	var grief := LossTalk.exchanges(_squad).filter(func(lines: Array) -> bool: return lines.size() > 1 and not lines[0][1] in SmallTalk._grieved and _can(lines))
	if grief and _dice.randf() < SmallTalk.ABOUT_IT:
		var words: Array = grief[_dice.randi_range(0, grief.size() - 1)]
		SmallTalk._grieved.append(words[0][1])
		talk(words)
		_wait = _dice.randf_range(EVERY.x, EVERY.y) * SmallTalk.SOONER
		return
	var all := range(LINES.size()).filter(func(i: int) -> bool: return not i in _told and _can(LINES[i]))
	if all.is_empty():
		if _told.size() == LINES.size():
			_told.clear()
		return
	var which: int = all[_dice.randi_range(0, all.size() - 1)]
	_told.append(which)
	talk(LINES[which])
	_wait = _dice.randf_range(EVERY.x, EVERY.y)


func _go_on() -> void:
	if not _can(_talk) or _squad.is_wary():
		_talk.clear()
		return
	var now: Array = _talk.pop_front()
	if now[1] == "": # near enough again, but nothing was said
		_talk.clear()
		return
	var to: String = _talk[0][0] if _talk else _last_with
	_last_with = now[0]
	var man := _who(now[0])
	_game.records.meant_for = meant(man, to)
	_game.speech.say(now[1], man)
	_game.records.meant_for = []
	calls(now[1], man, to)
	var other := _who(to)
	if _talk and other and not hears(other, man): # they get no answer, and don't know why
		_talk = [] if now.size() > 2 else [[now[0], NO_WORD.pick_random().format({other = other.surname() if other != _squad.pilot else "Valkyrie-Two"}), true], [to, ""]]
	_next = Speech.BREATH + (now[1] as String).length() * Speech.LETTER + 0.5


var _last_with := ""


func _who(look: String) -> Soldier:
	for man in _squad.everybody():
		if man.look == look:
			return man
	return null


## All of them have a hand and an ear free, and nobody would simply turn round and say it.
func _can(lines: Array) -> bool:
	var people := lines.map(func(one: Array) -> Soldier: return _who(one[0]))
	return people.all(func(man: Soldier) -> bool: return man != null and man.has_hand_free() and (man == people[0] or is_apart(man, people[0])))
