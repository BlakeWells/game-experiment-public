class_name Sightings
extends RefCounted
## Whoever makes out the monster, sees it kill, or sees a face come open passes that on (`game.sightings`). Soldiers and police
## have hand radios: they say it to their own people at once, as far as those reach (`Handsets.reaches`). Whoever gets no answer asks again. Residents go home and say it into the intercom, for every room
## whose intercom works, see DeedsOfPeople.Warn. A radio in a room that is on picks up what soldiers and police say, so
## residents at home and the survivor hear it too.
##
## Nobody learns more than was said: where and when somebody saw it with their own eyes. Mind calls `noted` for that. Whoever
## dies before they have said it takes it with them, and whoever only heard of it does not report it.

## Seconds from seeing it until they speak, until somebody answers, and hours after which nobody bothers any more.
const TAKES := 1.8
const ANSWERS := 2.2
const TOO_OLD := 0.4
## Hours in which the same thing about the same floor is no news, over the radio and over the intercoms.
const AGAIN := 0.35
const AGAIN_IN_ROOMS := 1.0
## Residents only remember what happened so many floors away. Further off it does not concern them.
const NEAR := 1
## How loud somebody speaks who does not want to be heard.
const LOW := 0.45
const ARMY := Handsets.ARMY
const POLICE := Handsets.POLICE
const CALM_TASKS := [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST]
const KINDS := ["it", "death", "face", "hive"]

## {where} as on the message board, {me} who speaks, {Who} whom it is about.
const LINES := {
	ARMY: {
		"it": ["Contact {where}! Mimic confirmed!", "All stations, {me}. Mimic confirmed {where}.", "{me}. I have eyes on it, {where}. All stations, weapons up."],
		"death": ["{me}. Mimic made a kill {where}. I saw it.", "All stations, {me}. We have a casualty {where}. Mimic confirmed."],
		"hive": ["All stations, {me}. I found its nest. It sleeps on floor {number}, {nest}.", "{me}. Nest confirmed. The Prime sleeps on floor {number}, {nest}."],
		"face": ["Be advised, {who} is a Mimic. Confirmed {where}.", "{me}. {Who} is not human. I saw the face, {where}."],
	},
	POLICE: {
		"it": ["10-13 {where}! It's here!", "All units, {me}. I see it. It's {where}.", "{me} to all units. That thing is {where}. Watch yourselves."],
		"death": ["{me}. It just killed somebody {where}.", "All units, {me}. One dead {where}. It was that thing."],
		"hive": ["All units, {me}. I found its nest. It sleeps on floor {number}, {nest}. Stay off it.", "{me} to all units. That thing sleeps on floor {number}, {nest}."],
		"face": ["All units, {who} is one of them. I saw the face.", "{me}. Don't trust {who}. That's not a person."],
	},
	"rooms": {
		"it": ["It's {where}. I saw it. Stay inside.", "To everybody who hears this. It was {where}, {when}. Lock your doors.", "If somebody is there, listen. That thing is {where}. Don't go out."],
		"death": ["It killed somebody {where}. I saw it. Please stay inside.", "Somebody is dead {where}. It was that thing. Lock your doors."],
		"hive": ["It sleeps on floor {number}, {nest}. I was there. Stay away from that floor.", "Listen, all of you. That thing sleeps on floor {number}, {nest}. Don't go there."],
		"face": ["If {who} knocks, don't open. That's not a person.", "Listen, all of you. {Who} is not human any more. I saw it."],
	},
}
const COPIES := {ARMY: ["Copy. Eyes open.", "Copy that. Stay off the vents.", "Solid copy."], POLICE: ["10-4. Watch your back.", "10-4. Get out of there if you have to.", "Copy. We hear you."]}

## What they ask when nobody has answered that, and the seconds until then.
const NOBODY := {ARMY: ["Any station, did you copy my last?", "Does anybody copy? Respond."], POLICE: ["Did anybody get that?", "Any unit, come in. Somebody answer me."]}
const HOPES := 6.0

## What was seen and not said yet: [{by, what, who, place, x, at, wait}].
var waiting: Array = []
## Who still answers: [{by, line, wait}].
var _answers: Array = []
## When something was last said, by who hears it, what it was and on which floor.
var _said := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


func now() -> float:
	return _game.traces.now()


# --- seeing it ---------------------------------------------------------------------------------------------------------------

## Somebody has seen that with their own eyes, just now. Residents tell it at home, out of what they keep for others.
func noted(by: Person, what: String, place: String, x: float, who := "", death := {}) -> void:
	if channel_of(by) == "":
		return
	waiting = waiting.filter(func(one: Dictionary) -> bool: return one.by != by or one.what != what or one.who != who)
	waiting.append({by = by, what = what, who = who, place = place, x = x, at = now(), wait = TAKES, death = death})


## Whose radio somebody has with them, or "".
func channel_of(one: Person) -> String:
	if one is Officer:
		return POLICE
	return ARMY if one is Soldier and one in _game.squad.everybody() else ""


## Once the police have repaired the radio on their desk and a soldier in the building has answered, both hear each other.
func are_linked() -> bool:
	var desk: Variant = _game.alife.get("police_radio")
	return desk != null and desk.has_contact


func update(delta: float) -> void:
	for one: Dictionary in _answers.duplicate():
		one.wait -= delta
		if one.wait <= 0.0:
			_answers.erase(one)
			if is_instance_valid(one.by) and can_speak(one.by) and one.by.has_hand_free():
				send(one.by, one.line)
	for one: Dictionary in waiting.duplicate():
		if not is_instance_valid(one.by) or not one.by.is_out() or now() - one.at > TOO_OLD:
			waiting.erase(one)
			continue
		one.wait -= delta
		if one.wait <= 0.0 and can_speak(one.by):
			waiting.erase(one)
			report(one)


## Somebody says that over the radio in a moment, if they still can.
func answers(by: Person, line: String, seconds: float) -> void:
	_answers.append({by = by, line = line, wait = seconds})


static func can_speak(one: Person) -> bool:
	return is_instance_valid(one) and one.is_out() and one.is_awake() and not one.does in [Soldier.Does.HELD, Soldier.Does.FALLS, Soldier.Does.DOWN, Soldier.Does.DEAD]


# --- over the radio ----------------------------------------------------------------------------------------------------------

## Everybody else with a radio on that channel who can hear it now.
func listeners(by: Person) -> Array:
	return _others(by).filter(func(one: Person) -> bool: return _game.handsets.reaches(one.place, by.place))


## Those as well who are too far away. Whoever speaks does not know that.
func _others(by: Person) -> Array:
	var mine := channel_of(by)
	return (_game.squad.everybody() + _game.alife.alive()).filter(func(one: Person) -> bool:
		return one != by and one.is_out() and one.is_awake() and (channel_of(one) == mine or channel_of(one) != "" and are_linked()))


func is_apart(one: Person, other: Person) -> bool:
	return one.place != other.place or absf(one.x - other.x) > SquadRadio.FAR


## One of the soldiers or officers says it over the radio. False when it is no news, or nobody is far enough away to need it.
func report(it: Dictionary) -> bool:
	var channel := channel_of(it.by)
	var others := listeners(it.by)
	if channel == "" or not _others(it.by).any(is_apart.bind(it.by)) or not _is_news(channel, it, AGAIN):
		return false
	send(it.by, _words(LINES[channel][it.what], it, it.by))
	for one: Person in others:
		learns(one, it)
	for place: String in _rooms_with_radio().filter(func(room: String) -> bool: return _game.handsets.reaches(room, it.by.place)):
		for one: Folk in _people_in(place):
			if channel_of(one) == "":
				learns(one, it)
	var can := others.filter(func(one: Person) -> bool: return is_apart(one, it.by) and one.has_hand_free())
	if can:
		var other: Person = can.pick_random()
		answers(other, COPIES[channel_of(other)].pick_random(), ANSWERS + Speech.how_long(it.get("line", "")))
	else:
		answers(it.by, NOBODY[channel].pick_random(), HOPES + Speech.how_long(it.get("line", "")))
	return true


## `loud` is how loud they say it. `on_sets` is false for what only their own radios carry.
func send(by: Person, line: String, loud := -1.0, on_sets := true) -> void:
	loud = loud if loud >= 0.0 else Speech.loud_of(line)
	var others := listeners(by)
	var here := _game.level.scene_file_path
	_game.records.meant_for = others.map(func(one: Person) -> String: return Alife.id_of(one))
	_game.speech.say(line, by, loud)
	_game.records.meant_for = []
	_game.sounds.play_from(by.place, "radio_click", _game, by.x, 0.3)
	_game.sounds.air(Speech.how_long(line), by.place, _game, by.x, 0.35)
	if channel_of(by) == ARMY:
		by.use_radio("radio", Speech.how_long(line))
		for one: Person in others:
			if channel_of(one) == ARMY and is_apart(one, by):
				one.use_radio("ear", Speech.how_long(line) + 0.4)
	if _game.speech.reaches(by.place, by.x, loud)[0] >= Speech.UNDERSTOOD:
		_game.mimic.calls.radio.overhears(channel_of(by), line, by.place)
		if _game.handsets.one_for(channel_of(by)):
			_game.handsets.keep(channel_of(by), line)
		return
	if _game.handsets.comes_out(channel_of(by), line, by) or are_linked() and _game.handsets.comes_out(POLICE if channel_of(by) == ARMY else ARMY, line, by):
		return
	# Without one of their own that is on, only a radio in the room that is turned on.
	var from := _set_here() if on_sets else {}
	if from:
		_game.sounds.play_from(here, "radio_click", _game, from.x, 0.25)
		_game.speech.say_from(_game.sounds.interference.over_the_air(_game, _game.handsets.through(line, by.place, here), by), here, from.x, Speech.TALK, Speech.How.RADIO, "Radio")


## The radio that can be heard where the survivor is: {x}, or {}. Carried around it goes on.
func _set_here() -> Dictionary:
	var here := _game.level.scene_file_path
	if _game.hauling.carries_sound():
		return {x = _game.survivor.world_x}
	var radio := _radio_in(here)
	return {x = radio.position.x} if radio and radio.on else {}


func _radio_in(place: String) -> Radio:
	for node in _game.place_called(place).get_children():
		if node is Radio and not node.is_queued_for_deletion():
			return node
	return null


## Somebody is awake at home in there: they keep it on low and listen, like everybody who waits for news.
func _is_kept_on(place: String) -> bool:
	return _people_in(place).any(func(one: Folk) -> bool: return one is Civilian and one.living() != null and one.living().home_path() == place)


func _people_in(place: String) -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one.place == place and one.is_out() and one.is_awake())


## Rooms with people in them where a radio picks it up.
func _rooms_with_radio() -> Array:
	var all := {}
	for one: Folk in _game.alife.alive():
		if one.is_out() and Building.ROOMS.has(Building.short(one.place)) and not all.has(one.place) and _game.is_loaded(one.place):
			var radio := _radio_in(one.place)
			all[one.place] = radio != null and not radio.haunted and (radio.on or _is_kept_on(one.place))
	return all.keys().filter(func(place: String) -> bool: return all[place])


# --- over the intercoms --------------------------------------------------------------------------------------------------------

## What a resident has seen and not told the other rooms yet, the newest first, or {}.
func to_warn(one: Civilian) -> Dictionary:
	if one is Officer or one.is_robber():
		return {}
	for i in range(one.mind.untold.size() - 1, -1, -1):
		var it: Dictionary = one.mind.untold[i]
		if it.what in KINDS and now() - it.at < Board.OLD and it.get("aired", -INF) < it.at:
			return it
	return {}


## They say it into the intercom of the room they are in. Every room with one that works hears it, and so do the soldiers once
## they are on that line. What it tells the Mimic is only that somebody is alive.
func warn(by: Civilian, it: Dictionary) -> bool:
	it.aired = now()
	var rooms := _game.room_calls
	var from := Building.place(RoomCalls.room_of(by.place))
	if not rooms.can_ring(from) or not _is_news("rooms", it, AGAIN_IN_ROOMS):
		return false
	var line := _words(LINES.rooms[it.what], it, by)
	by.say(line, "", 0.0)
	var heard := {}
	for one: Person in _game.squad.everybody() + _game.alife.alive():
		if one == by or not one.is_out() or not one.is_awake():
			continue
		var room := Building.place(RoomCalls.room_of(one.place))
		if not heard.has(room):
			heard[room] = Building.ROOMS.has(Building.short(room)) and room != from and rooms.can_ring(room)
		if heard[room] or channel_of(one) == ARMY and _game.squad.hears_intercom():
			learns(one, it)
	var its_room := Building.place(RoomCalls.room_of(_game.mimic.place))
	if Building.ROOMS.has(Building.short(its_room)) and rooms.can_ring(its_room):
		_game.mimic.calls.hears_line(_game.mimic.place, _game.mimic.x)
	var intercom := VoiceCall.near(_game)
	if intercom and from != _game.level.scene_file_path:
		intercom.speak(_game, line)
	return true


# --- what comes of it ----------------------------------------------------------------------------------------------------------

func _is_news(to: String, it: Dictionary, hours: float) -> bool:
	var key := "%s %s %s" % [to, it.what, it.who if it.what == "face" or it.what == "death" and it.who else str(_game.building.floor_of(it.place))]
	if now() - _said.get(key, -INF) < hours:
		return false
	_said[key] = now()
	return true


func _words(from: Array, it: Dictionary, by: Person) -> String:
	var about := BoardTalk._about(_game.board, it, by as Civilian)
	if it.what == "face" and about.who == BoardTalk.SOMEBODY:
		var who := _game.alife.who_is(it.who) as Person
		about.who = who.called if who and channel_of(by) != "" else "that stranger " + about.where
		about.Who = BoardTalk._big(about.who)
	about.me = Squad.short_name(by) if channel_of(by) == ARMY else by.called.get_slice(" ", by.called.get_slice_count(" ") - 1)
	if it.get("death", {}):
		it.line = DeathTalk.on_air(_game, by, it, about.me if channel_of(by) else "", from)
		return it.line
	it.line = (from.pick_random() as String).format(about)
	return it.line


## They know now what was said, and that is as old as it was.
func learns(one: Person, it: Dictionary) -> void:
	if one.mind == null or one.mind.is_its_own():
		return
	if it.what == "face":
		if it.who and not one.mind.knows_face(it.who):
			one.mind.found["face:" + it.who] = now()
		return
	if it.what == "hive":
		one.mind.hive.is_told(it.place, it.x, it.at, it.by.id_of() if it.get("by") is Person else "")
		return
	if it.get("death", {}):
		one.mind.deaths.hears(it.death)
		if not KnownDeaths.is_its(it.death): # that says nothing about where it is
			return
	var is_near := absi(_game.building.floor_of(it.place) - _game.building.floor_of(one.place)) <= NEAR
	var senses := one.mind.senses
	if senses.has(Mind.IT) or it.at <= senses.last_known(Mind.IT).get("at", -INF) + 0.02 or not is_near and channel_of(one) == "":
		return
	senses.notice(Mind.IT, it.place, it.x, "told")
	senses.knows[Mind.IT].at = it.at
	if is_near and channel_of(one) == ARMY:
		_game.squad.be_warned()
