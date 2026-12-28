class_name Important
extends RefCounted
## The one family that soldiers and police were told to find (`game.alife.important`): Garret Vance, CFO of Vanguard Security
## Inc., his daughters and his guards, everybody with `important = "vance"` in their entry. Both sides know his name and his
## apartment from the start, and nothing else.
##
## Both call that apartment over the intercom and ask whether the family is alive. It really rings there, so it can also draw the
## Mimic. Who picks up says who is there and who is missing. Then somebody comes to the door: the soldiers bring them up to the
## checkpoint, for the blood test and the flight (Rescue), and the police take them down to their base (Custody). The family can
## call by itself, see `family_calls`. With the radio of the police both sides tell each other.
##
## He goes with the soldiers, who look for his daughters on every floor they search. He does not go down to the police while one of
## them is out there. Whoever finds one of them knows her name, and calls him.

enum State {UNKNOWN, SILENT, ALIVE, CHECKED, SAFE}

const FAMILY := "vance"
const ROOM := "apt_2202"
const FATHER := "resident_garret_vance"
const DAUGHTERS := ["resident_alice_vance", "resident_kathrine_vance"]
const ARMY := "military"
const POLICE := "police"
## Hours until they call again when nobody picked up, one after the other, and until they knock again.
const CALLS_AGAIN := [0.3, 2.0, 5.0, 9.0]
const KNOCKS_AGAIN := 6.0
const AT_DOOR := 120.0
## So often they come back when he is not at home.
const WAITS_FOR_HIM := 2
## How loud he calls the others together in the hall.
const CALLS_LOUD := 1.5
## The hours of the day at which they call, and at which they set out for somebody who did not call for help.
const BY_DAY := Vector2(7.0, 21.0)
## Seconds that one of them stands at the intercom at the most, and hours in which nobody who called gets the whole answer again.
const TALK_LASTS := 90.0
const KNOWS_FOR := 0.5
## Seconds for which nobody of them mutters to themselves after they have begun to talk.
const MUTTERS_AFTER := 40.0
## Hours without a line to him until somebody goes there to tell him that they have his daughter.
const WAITS_FOR_LINE := 0.5

## What each side knows: {state, calls, next_at, goes_at, comes, urgent, met_at}. `comes`: they are to go to that door.
var sides := {}
## Ids of daughters who are missing, as somebody of the family told them. And those whom somebody has found.
var missing: Array[String] = []
var found := {}
## Who stands at which intercom for them: {side, man, place}, or {}.
var _caller := {}
## [[who, line, place where it comes out of the intercom, or ""], ...]
var _lines := []
var _pause := 0.0
var _stands := 0.0
var _think := 0.0
## They are on their way to that door right now.
var _goes := false
var _told_radio := {}
## By id: since when a daughter is with one side, and her father does not know it yet.
var _here_since := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game
	for side: String in [ARMY, POLICE]:
		sides[side] = {state = State.UNKNOWN, calls = 0, next_at = 0.0, goes_at = 0.0, comes = false, urgent = false, met_at = -1.0}


# --- what others ask --------------------------------------------------------------------------------------------------------

static func is_family(one: Object) -> bool:
	return one is Folk and one.data.get("important", "") == FAMILY


func family() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return is_family(one))


## There is such a family in this game. Whether they live, nobody out there knows.
func is_there() -> bool:
	return _game.alife.people.any(is_family)


static func path() -> String:
	return Building.place(ROOM)


static func hall() -> String:
	return Building.place(Building.ROOMS[ROOM][1])


static func door_x() -> float:
	return Building.ROOMS[ROOM][2]


## The soldiers knock there first when they come to that floor, and whoever opens comes along at once.
func expects(room: String) -> bool:
	return room == ROOM and is_there() and not sides[ARMY].state in [State.CHECKED, State.SAFE]


func takes(one: Folk) -> bool:
	return is_family(one)


## On the way there they do not stop for one of his men in the hall: they fetch him first, and he calls the others.
func leaves_for_later(one: Folk) -> bool:
	var father := _game.alife.person(FATHER)
	return _goes and is_family(one) and role(one) == "guard" and father != null and father.is_fit() and not _game.squad.rescue.has(father) and not is_at_door()


func is_at_door() -> bool:
	return _game.squad.rescue.is_opening(ROOM)


## They are on the way to that apartment, as fast as this.
func pace() -> float:
	return Soldier.HURRIES if _goes and sides[ARMY].urgent else Soldier.WALKS


func is_going() -> bool:
	return _goes


## Whoever of them was told to come up walks behind a soldier as long as he is out there, and not alone to the camp.
func walks_behind(one: Folk, man: Soldier) -> bool:
	return is_family(one) and man != null and man.is_out() and man.place != _game.squad.camp().place and one.place != _game.squad.camp().place


func is_looking(side: String) -> bool:
	return is_there() and sides.get(side, {}).get("state", State.SAFE) != State.SAFE


## What they tell the survivor who asks.
func tells(side: String) -> String:
	var gone := _still_missing()
	var of_it := ImportantTalk.TO_SURVIVOR
	match sides[side].state:
		State.SAFE: return of_it.safe
		State.ALIVE: return of_it.alive
		State.CHECKED: return (of_it.misses if gone else of_it.alive).replace("{missing}", first_name(gone[0]) if gone else "")
		State.SILENT: return of_it.silent
	return of_it.looks[side]


func first_name(id: String) -> String:
	var one := _game.alife.person(id)
	return one.called.get_slice(" ", 0) if one else ("Alice" if id == DAUGHTERS[0] else "Kathrine")


func words() -> String:
	return "Vance family: soldiers %s, police %s%s" % [State.keys()[sides[ARMY].state].to_lower(), State.keys()[sides[POLICE].state].to_lower(), ", missing " + ", ".join(missing.map(first_name)) if missing else ""]


# --- the intercom --------------------------------------------------------------------------------------------------------------

func _now() -> float:
	return _game.traces.now()


func _is_day() -> bool:
	return Person.is_in([BY_DAY.x, BY_DAY.y], _game.clock.hour)


## Whether one of that side should call there now.
func may_call(side: String) -> bool:
	var about: Dictionary = sides[side]
	return is_there() and _caller.is_empty() and not about.comes and about.state in [State.UNKNOWN, State.SILENT] and about.calls < CALLS_AGAIN.size() and _now() >= about.next_at and _is_day()


## Somebody of that side stands at an intercom. False when the line there is dead.
func calls(side: String, man: Soldier) -> bool:
	var about: Dictionary = sides[side]
	about.next_at = _now() + CALLS_AGAIN[mini(about.calls, CALLS_AGAIN.size() - 1)]
	about.calls += 1
	_stands = 0.0
	_game.place_called(path())
	_caller = {side = side, man = man, place = man.place}
	if _game.room_calls.start(self, man.place, path()):
		return true
	_caller = {}
	about.state = State.SILENT
	if about.calls == 1:
		_says(man, ImportantTalk.DEAD_LINE[side].pick_random())
	return false


## He is still at it, or they are talking.
func is_on_line(man: Soldier) -> bool:
	return not _caller.is_empty() and _caller.man == man or is_speaking(man)


## For RoomCalls, as long as it rings.
func stays_on_line() -> bool:
	return not _caller.is_empty() and is_instance_valid(_caller.man) and _caller.man.is_out() and _caller.man.is_awake() and not _caller.man.is_in_fight()


func nobody_there() -> void:
	if _caller.is_empty():
		return
	var side: String = _caller.side
	if stays_on_line():
		_says(_caller.man, ImportantTalk.NOBODY[side].pick_random())
	if sides[side].state == State.UNKNOWN:
		sides[side].state = State.SILENT
	_caller = {}


func picked_up(who: Object) -> void:
	if not stays_on_line():
		_caller = {}
		return
	var side: String = _caller.side
	var man: Soldier = _caller.man
	_caller = {}
	_says(man, ImportantTalk.ASKS[side].pick_random(), path())
	if who is Mimic: # it knows now that somebody out there listens
		_lines.append([null, "\"%s\"" % CallTalk.ITS_HELLO.pick_random(), man.place])
		_is_not_them(side, man)
	elif who is Convert:
		_says(who, ImportantTalk.CONVERT.pick_random(), man.place)
		_says(man, ImportantTalk.COMES[side].pick_random(), path())
		_is_to_come(side, false)
	elif is_family(who):
		_says(who, _fill(ImportantTalk.ALIVE[role(who)], who), man.place)
		_answers(side, man, who, false)
	else:
		_says(who, ImportantTalk.STRANGER, man.place)
		_says(man, ImportantTalk.COPY_STRANGER[side], path())
		_gives_up(side)


## The survivor is in that apartment and presses the button.
func survivor_picks_up(at: Intercom) -> void:
	if _caller.is_empty():
		return
	var side: String = _caller.side
	var man: Soldier = _caller.man
	_caller = {}
	var answers := ["The family is alive. They're here.", "I'm not Vance. Nobody else is here.", CallTalk.HANG_UP]
	Conversation.open(_game, at.global_position, _fill("{me}", man), func(which: int) -> Dictionary:
		match which:
			-1: return {says = _fill(ImportantTalk.ASKS[side][0], man).replace("\"", ""), answers = answers}
			0:
				_is_to_come(side, false)
				return {says = _fill(_comes_words(side, false), man).replace("\"", "").replace("Mr. Vance", "resident")}
			1:
				_gives_up(side)
				return {says = ImportantTalk.COPY_STRANGER[side].replace("\"", "")}
		sides[side].state = State.SILENT
		return {})


## Somebody of the family stands at an intercom that works and has pressed the button. Whoever hears it answers, soldiers first.
## Returns "military", "police", or "" when nobody does.
func family_calls(by: Civilian) -> String:
	var side := ""
	var man := _who_answers(ARMY)
	if man:
		side = ARMY
	else:
		man = _who_answers(POLICE)
		side = POLICE if man else ""
	var at := man.place if man else ""
	_says(by, _fill(ImportantTalk.CALLS[role(by)].pick_random(), by), at)
	if side == "":
		return ""
	if sides[side].comes and _now() - sides[side].met_at < KNOWS_FOR:
		_says(man, ImportantTalk.KNOWS[side].pick_random(), by.place)
		sides[side].urgent = true
		return side
	_answers(side, man, by, true)
	_game.event_log.note("important", "%s calls for help over the intercom, and the %s answer" % [by.called, "soldiers" if side == ARMY else "police"], by.place)
	return side


## The one of that side who is awake at a place where the intercom can be heard, or null.
func _who_answers(side: String) -> Soldier:
	if side == ARMY:
		var man := _game.squad.on_guard() if _game.squad.is_out() and _game.squad.hears_intercom() else null
		return man if man and man.is_out() and man.is_awake() and not man.is_in_fight() else null
	var home := Building.place(_game.alife.ascent.home())
	if home == Building.place("") or not _game.room_calls.can_ring(home):
		return null
	for one: Officer in _game.alife.police_radio.officers():
		if one.place == home and one.is_awake() and one.is_fit() and not one.is_in_fight():
			return one
	return null


static func role(one: Object) -> String:
	return "father" if one.id_of() == FATHER else "daughter" if one.id_of() in DAUGHTERS else "guard"


## They have heard from the family itself that it is alive, and who is gone.
func _answers(side: String, man: Soldier, by: Folk, urgent: bool) -> void:
	_hears_who_is_missing(by)
	var gone := _still_missing()
	if gone:
		_says(by, _missing_words(by), man.place)
	if side == POLICE and _army_knows():
		_says(man, ImportantTalk.SOLDIERS_COME, by.place)
		sides[POLICE].state = State.ALIVE
	else:
		_says(man, _comes_words(side, true), by.place)
		_is_to_come(side, urgent)
	if gone:
		_says(man, ImportantTalk.LOOKS_FOR[side].pick_random(), by.place)


## The soldiers are coming for them, as far as the police know.
func _army_knows() -> bool:
	return _game.alife.police_radio.has_contact and _game.squad.is_out() and sides[ARMY].comes


func _comes_words(side: String, _to_family: bool) -> String:
	var later := not _game.building.camp or not _game.squad.sweep.is_rigged() if side == ARMY else _game.building.is_cut_off(Police.FLOOR)
	return (ImportantTalk.COMES_LATER if later else ImportantTalk.COMES)[side].pick_random()


func _missing_words(by: Folk) -> String:
	return ImportantTalk.MISSES_BOTH[role(by)] if _still_missing().size() > 1 else ImportantTalk.MISSES[role(by)]


## Only what the one who speaks knows: whoever of the daughters is not in the apartment.
func _hears_who_is_missing(by: Folk) -> void:
	var of_family: Variant = _game.alife.get("family")
	var gone: Array = of_family.missing() if of_family else DAUGHTERS.filter(func(id: String) -> bool:
		var one := _game.alife.person(id)
		return one != null and one != by and Building.home_of(Building.short(one.place)) != ROOM and one.place != hall() and one.place != by.place and not _game.squad.rescue.has(one))
	missing.assign(gone.filter(func(id: String) -> bool: return id != by.id_of()))


func _still_missing() -> Array:
	return missing.filter(func(id: String) -> bool: return not found.has(id))


func _is_to_come(side: String, urgent: bool) -> void:
	var about: Dictionary = sides[side]
	about.state = State.ALIVE
	about.comes = true
	about.urgent = about.urgent or urgent
	about.met_at = _now()
	about.goes_at = _now()


## No use in calling there again. When they get to that floor they knock like everywhere.
func _gives_up(side: String) -> void:
	sides[side].state = State.SILENT
	sides[side].calls = CALLS_AGAIN.size()


func _is_not_them(side: String, man: Soldier) -> void:
	_says(man, ImportantTalk.NOT_THEM[side], "")
	man.mind.learn("calls", 1.0)
	_gives_up(side)


# --- saying it ------------------------------------------------------------------------------------------------------------------

## `out_of` is the place in which it also comes out of the intercom.
func _says(who: Person, line: String, out_of := "") -> void:
	_lines.append([who, _fill(line, who), out_of])
	if who is Civilian:
		who._mumbles = maxf(who._mumbles, MUTTERS_AFTER)


## They are in the middle of it, so nobody else begins a talk with them.
func is_speaking(one: Object) -> bool:
	return _lines.any(func(line: Array) -> bool: return is_same(line[0], one))


func _fill(line: String, by: Person) -> String:
	var gone := _still_missing()
	var home := family().filter(func(one: Folk) -> bool: return Building.home_of(Building.short(one.place)) == ROOM and one.is_fit()).size() if is_family(by) else 0
	var count := "I'm the only one" if home <= 1 else "There are %s of us" % ["two", "three", "four", "five", "six"][clampi(home - 2, 0, 4)]
	return line.format({me = _name_of(by), Me = by.called, room = RoomCalls.number_of(ROOM), missing = first_name(gone[0]) if gone else "his daughter", Count = count})


func _name_of(by: Person) -> String:
	if by is Officer:
		return by.called
	return SoldierTalk.hails(by.surname()).get_slice(",", 0) if by is Soldier and not by is Folk else by.called


func _speaks(delta: float) -> void:
	_pause -= delta
	if _lines.is_empty() or _pause > 0.0:
		return
	var next: Array = _lines.pop_front()
	var who: Person = next[0] if next[0] != null and is_instance_valid(next[0]) else null
	if next[0] != null and (who == null or not who.is_out() or who.is_in_fight() or who is Folk and not who.is_awake()): # the line is dead, whatever comes after that
		_lines.clear()
		return
	if who:
		_game.speech.say(next[1], who)
	if next[2] and next[2] == _game.level.scene_file_path and (who == null or who.place != next[2]):
		var at := VoiceCall.near(_game)
		if at:
			_game.speech.say_from(next[1], next[2], at.global_position.x, Intercom.SPEAKS[at.volume], Speech.How.RADIO)
	_pause = Speech.how_long(next[1]) + 0.4


# --- every frame -------------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_speaks(delta)
	if not _caller.is_empty():
		_stands += delta
		if _stands > TALK_LASTS:
			_caller = {}
	_think -= delta
	if _think > 0.0:
		return
	_think = 1.0
	if not is_there():
		return
	_looks_who_is_safe()
	_over_the_radio()
	if _game.squad.is_out():
		_soldiers()
	else:
		_goes = false


## They are with them, or in the base of the police: whoever took them there knows it.
func _looks_who_is_safe() -> void:
	var rescue := _game.squad.rescue
	for one: Folk in family():
		var side := ARMY if rescue.has(one) else POLICE if one is Civilian and Custody._is_here(one) else ""
		if side == "":
			continue
		if role(one) == "daughter":
			_is_safe(one, side)
		elif role(one) == "father":
			sides[side].state = State.SAFE
			sides[side].comes = false


## One of the daughters is with them. Her father hears of it once he can: he stands beside her, or over the intercom.
func _is_safe(her: Folk, side: String) -> void:
	var id := her.id_of()
	if found.has(id):
		return
	var father := _game.alife.person(FATHER)
	if father == null or not father.is_fit() or not id in missing:
		found[id] = side
		return
	var is_beside := father.place == her.place
	var man := _who_answers(side)
	if is_beside:
		_says(father, ImportantTalk.IS_TOLD[1 if randf() < 0.5 else 0].replace("{name}", first_name(id)))
	elif man and Building.home_of(Building.short(father.place)) == ROOM and father.is_awake() and _game.room_calls.can_ring(path()) and _lines.is_empty():
		_game.place_called(path())
		_says(man, ImportantTalk.TELLS[side].replace("{name}", first_name(id)), father.place)
		_says(father, ImportantTalk.IS_TOLD.pick_random().replace("{name}", first_name(id)), man.place)
	else:
		if not _here_since.has(id):
			_here_since[id] = _now()
		if _now() - _here_since[id] > WAITS_FOR_LINE and not sides[side].comes and sides[side].state != State.SAFE: # no line up there: somebody goes and says so
			_here_since[id] = _now() + KNOCKS_AGAIN
			_is_to_come(side, false)
		return
	_has_found(id, side)
	if not is_beside and _still_missing().is_empty() and not sides[side].state == State.SAFE:
		_says(father, ImportantTalk.FETCHES_THEM, man.place)
		_is_to_come(side, true)


## Her father knows it now.
func _has_found(id: String, side: String) -> void:
	found[id] = side
	var of_family: Variant = _game.alife.get("family")
	if of_family and of_family.has_method("is_found"):
		of_family.is_found(id)


## What one side knows the other one hears, as soon as they can talk to each other.
func _over_the_radio() -> void:
	var radio := _game.alife.police_radio
	if not radio.has_contact or not _game.squad.is_out() or not radio._air.is_empty():
		return
	var army: Dictionary = sides[ARMY]
	var police: Dictionary = sides[POLICE]
	var what := "here" if police.state == State.SAFE and army.state != State.SAFE else "theirs" if army.comes or army.state == State.SAFE else "alive" if police.state in [State.ALIVE, State.CHECKED] else "asks"
	if _told_radio.has(what):
		return
	_told_radio[what] = true
	var man: Soldier = radio._man()
	var one: Officer = radio._who_listens()
	if man == null or one == null:
		_told_radio.erase(what)
		return
	var lines: Array = ImportantTalk.OVER_RADIO[what]
	if what == "asks":
		lines = lines[mini(1, int(police.calls > 0))]
	radio._air = [[man if what in ["asks", "theirs"] else one, lines[0]], [one if what in ["asks", "theirs"] else man, lines[1]]]
	match what:
		"here":
			army.state = State.CHECKED # they come up with the police, see Withdrawal
			army.comes = false
		"alive":
			_is_to_come(ARMY, army.urgent)
			police.comes = false
		"theirs":
			police.comes = false


# --- the soldiers --------------------------------------------------------------------------------------------------------------------

func _soldiers() -> void:
	var squad := _game.squad
	var about: Dictionary = sides[ARMY]
	if _goes and (squad.task != Squad.Task.SEARCH or squad._door != ROOM and squad._door != ""):
		_goes = false
	if about.comes and not _goes and _may_set_out():
		_sets_out()
	elif may_call(ARMY) and squad.hears_intercom():
		var man := _who_answers(ARMY)
		if man and man.place == squad.camp().place and Conversation.current(_game) == null and not squad.is_wary() and _lines.is_empty():
			calls(ARMY, man)


## As for whoever called with a flare, see Callers. That one goes first.
func _may_set_out() -> bool:
	var squad := _game.squad
	var about: Dictionary = sides[ARMY]
	if not squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] or squad._visits or squad.men.is_empty() or squad.for_police or squad._inside:
		return false
	if not _game.building.camp or squad._lamps_left > 0 or not squad.sweep.is_rigged() or squad.callers.is_coming() or _game.building.is_cut_off(22):
		return false
	if _now() < about.goes_at or not about.urgent and not _is_day() or squad.is_wary() or squad.casualty.wounded() or Conversation.current(_game) or squad._packs or squad.men.any(squad.rescue.walks_up):
		return false
	if squad.rescue.with.values().any(func(one: Dictionary) -> bool: return one.get("escorted", false)): # they lead the police up
		return false
	return squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and not man.out_of_ammo())


func _sets_out() -> void:
	var squad := _game.squad
	squad.sweep.drops_trip()
	squad._target = []
	squad.knocked.erase(ROOM)
	for man in squad.men:
		if man.does in [Soldier.Does.SLEEPS, Soldier.Does.READS, Soldier.Does.WORKS, Soldier.Does.EATS]:
			man.start(Soldier.Does.STANDS)
	squad._go_to_door(ROOM)
	squad.sweep.solo = squad.men.size() > 1 and squad.men.any(squad.test_line.needs)
	_goes = true
	squad._shout("\"The Vance family is alive in 2202. They're a priority. We bring them up now.\"", squad.leader(), "all")
	_game.event_log.note("important", "The soldiers set out for Garret Vance and his family", squad.leader().place)


## They have knocked, and nobody has opened.
func nobody_opened() -> void:
	var about: Dictionary = sides[ARMY]
	about.urgent = false
	about.goes_at = _now() + KNOCKS_AGAIN
	if about.met_at < 0.0 or _now() - about.met_at > KNOCKS_AGAIN: # they have tried it once more
		about.comes = false
		about.state = State.SILENT
	_goes = false


func has_opened() -> void:
	var about: Dictionary = sides[ARMY]
	about.comes = _is_out_there([]) and about.get("waits", 0) < WAITS_FOR_HIM # the others came out without him
	if about.comes:
		about.waits = about.get("waits", 0) + 1
		about.goes_at = _now() + 1.0
	about.urgent = false
	about.state = State.ALIVE if about.comes else State.CHECKED
	_goes = false


## One of them stands before somebody of the family. What he says, and who that is.
func greets(one: Folk, man: Soldier) -> String:
	if role(one) == "daughter" and Building.home_of(Building.short(one.place)) != ROOM and one.id_of() in missing:
		one.say(ImportantTalk.IS_FOUND.pick_random(), "", 0.0)
		return ImportantTalk.FOUND[ARMY].pick_random().replace("{name}", first_name(one.id_of()))
	if role(one) == "father":
		_hears_who_is_missing(one)
		_says(one, _missing_words(one) if _still_missing() else ImportantTalk.GOES.pick_random())
		if _still_missing():
			_says(man, ImportantTalk.LOOKS_FOR[ARMY].pick_random())
		_brings_the_others(one, man)
		return ImportantTalk.TAKEN[ARMY].pick_random()
	if _game.alife.person(FATHER) and not family().any(func(other: Folk) -> bool: return other != one and _game.squad.rescue.has(other)): # the first one of them, and he may be on his way through the halls
		_hears_who_is_missing(one)
		_brings_the_others(one, man)
	if role(one) == "daughter":
		return ImportantTalk.TAKES_HER.pick_random().replace("{name}", first_name(one.id_of()))
	return "\"You belong to Mr. Vance? You come with us too. Stay close.\""


func _brings_the_others(one: Folk, man: Soldier) -> void:
	for other: Civilian in _calls_the_others(one):
		_game.squad.rescue.goes_too(other, man)


## Some of them are on their round, or at the other end of the apartment. Whoever hears the shout comes along, and so does whatever hunts by ear.
func _calls_the_others(caller: Folk) -> Array:
	var others := family().filter(func(one: Folk) -> bool:
		return one != caller and one.is_out() and one.is_fit() and not one.is_in_fight() and _is_near(one) and not _game.squad.rescue.is_on_way_out(one) and not _game.squad.rescue.has(one) and not _game.alife.custody.has(one))
	if others.is_empty():
		return []
	var all := []
	var from := [[hall(), door_x()], [caller.place, caller.x]]
	if caller.place == hall() and absf(caller.x - door_x()) < AT_DOOR: # still in the open door
		from.append([path(), Building.ROOMS[ROOM][3]])
	while from: # whoever hears it passes it on, it is a large apartment
		var at: Array = from.pop_front()
		for one: Folk in others:
			if not one in all and not one.mind.senses.hears(at[0], at[1], CALLS_LOUD, one.does == Soldier.Does.SLEEPS).is_empty():
				all.append(one)
				from.append([one.place, one.x])
	_game.speech.say(ImportantTalk.CALLS_OWN.pick_random(), caller, CALLS_LOUD)
	for one: Folk in all:
		if role(one) == "father":
			_says(one, ImportantTalk.CALLS_OWN.pick_random())
	return all


## In the apartment or in one of the halls up there.
func _is_near(one: Folk) -> bool:
	return Building.short(one.place) in Building.HALLS[22] or Building.home_of(Building.short(one.place)) == ROOM


# --- the police -----------------------------------------------------------------------------------------------------------------------

## An officer has knocked there. Whoever lives there and is awake answers. True when all of them come along.
func answers_police(by: Officer) -> bool:
	var home := family().filter(func(one: Folk) -> bool: return Building.home_of(Building.short(one.place)) == ROOM and one.is_out() and one.is_fit() and not one.is_in_fight() and not _game.squad.rescue.has(one))
	var about: Dictionary = sides[POLICE]
	about.comes = false
	about.urgent = false
	if home.is_empty():
		_says(by, ImportantTalk.OPENS_LATE[POLICE])
		_gives_up(POLICE)
		return false
	for one: Folk in home:
		if one.does == Soldier.Does.SLEEPS:
			one.start(Soldier.Does.STANDS)
	about.state = State.CHECKED
	var speaks: Folk = home[0]
	for one: Folk in home:
		if role(one) == "father":
			speaks = one
	_hears_who_is_missing(speaks)
	for id: String in _still_missing():
		var her := _game.alife.person(id)
		if her is Civilian and Custody._is_here(her):
			_says(by, ImportantTalk.TELLS[POLICE].replace("{name}", first_name(id)))
			_says(speaks, ImportantTalk.IS_TOLD[0].replace("{name}", first_name(id)))
			_has_found(id, POLICE)
	var gone := _still_missing()
	if gone and role(speaks) == "father":
		_says(speaks, ImportantTalk.STAYS_BOTH if gone.size() > 1 else ImportantTalk.STAYS.pick_random())
		_says(by, ImportantTalk.PROMISES.pick_random())
		_game.event_log.note("important", "The police have checked on Garret Vance. He stays until his daughter is found", by.place)
		return false
	home.append_array(_calls_the_others(speaks).filter(func(one: Folk) -> bool: return not one in home))
	if _is_out_there(home) and about.get("waits", 0) < WAITS_FOR_HIM:
		about.waits = about.get("waits", 0) + 1
		about.comes = true
		about.goes_at = _now() + 1.0
		_says(speaks, ImportantTalk.IS_OUT[role(speaks)])
		_says(by, ImportantTalk.COMES_BACK.pick_random())
		return false
	_says(by, ImportantTalk.TAKEN[POLICE].pick_random())
	_says(speaks, ImportantTalk.GOES.pick_random())
	for one: Folk in home:
		_game.alife.custody._comes_along(one as Civilian, by)
		if not one.is_shown():
			one.enter(hall(), door_x() + 30.0 * home.find(one))
	_game.event_log.note("important", "The police take Garret Vance and his family to their base", by.place)
	return true


## Garret himself is not there, and nobody knows of anything that has happened to him.
func _is_out_there(home: Array) -> bool:
	var father := _game.alife.person(FATHER)
	return father != null and father.is_fit() and not father in home and not _game.squad.rescue.has(father) and not Custody._is_here(father)


## An officer has a daughter in front of him whose father is looking for her: no cell, and nobody asks for papers.
func is_known_to_police(one: Object) -> bool:
	return is_family(one)


func police_meet(one: Folk, by: Officer) -> Array:
	return [[by, ImportantTalk.FOUND[POLICE].pick_random().replace("{name}", first_name(one.id_of()))], [one, ImportantTalk.IS_FOUND.pick_random()]]


# --- keeping it -----------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {sides = sides.duplicate(true), missing = missing.duplicate(), found = found.duplicate(), told = _told_radio.duplicate()}


func from_save(kept: Dictionary) -> void:
	for side: String in kept.get("sides", {}):
		sides[side] = kept.sides[side].duplicate()
	missing.assign(kept.get("missing", []))
	found = kept.get("found", {}).duplicate()
	_told_radio = kept.get("told", {}).duplicate()
	_caller = {}
	_lines.clear()
	_goes = false
