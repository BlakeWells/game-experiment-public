class_name CallTalk
extends RefCounted
## What is said when the survivor and somebody else have each other on the intercom. A resident tells what they really know.
## One of its own names a flat that is not theirs. The Mimic says words twice, repeats what it hears, and answers nothing.
## Nobody shows a name there, because it could be the Mimic: see Speech.

const HELLO := ["Hello? Who is this?", "Yes? Who's there?", "Hello? Is that a person?"]
## With the number of the room they call from.
const CALLS := ["Hello? Anybody in there? This is %s.", "This is %s. I'm trying every room. Is somebody there?", "Hello? I live in %s. Please say something."]
const AGAIN := ["It's you. Good. I thought it was that thing.", "You again. I'm glad somebody still calls."]
const GONE := "..."
const HANG_UP := "(Hang up)"

const ITS_HELLO := ["Hello? Hello? Who is. Who is this?", "Yes? Yes. Is that a person? A person.", "Hello. I live here. I live here too."]
const ITS_CALLS := ["Hello? Is somebody there? Somebody there.", "I am trying every room. Every room. Is this a room?", "Hello? It is me. You know me. Hello?"]
const ITS_NAVY := ["Navy. We are here to help. To help. Who is there?", "Rynn here, here. Time is %s. Is somebody in the room?", "Survivor. It is safe now. Say something, survivor."]
const ITS_END := ["Stay. Stay there.", "Good. In there. Good.", "I hear you. I hear you now."]

const HOW := "Are you all right?"
const NEWS := "Have you seen it?"
const HEARD := HearsayTalk.ASKS
const WHO := "Who are you?"
const WHERE := "I'm in %s. Call me if something happens."

var _game: Game
var _who: Object
## Theirs, and that of the survivor.
var _room := ""
var _mine := ""
var _is_theirs := false
var _asked := []
var _answers := []
var _navy := false
var _told := false


## `incoming` when they called. `room` is the one at the other end.
func _init(game: Game, who: Object, room: String, incoming: bool) -> void:
	_game = game
	_who = who
	_room = room
	_mine = RoomCalls.room_of(game.level.scene_file_path)
	_is_theirs = incoming
	_navy = who is Mimic and incoming and who.calls.knows_navy and randf() < 0.5


func open(at: Intercom) -> Conversation:
	return Conversation.open(_game, at.global_position, "Intercom" if _is_theirs else "Room " + RoomCalls.number_of(_room), step)


func step(which: int) -> Dictionary:
	var asked: String = _answers[which] if which >= 0 and which < _answers.size() else ""
	if asked == HANG_UP:
		return {}
	_asked.append(asked)
	if _who is Mimic:
		return _it_says(asked)
	if not is_instance_valid(_who) or RoomCalls.room_of(_who.place) != _room or _who is Folk and not RoomCalls.can_talk(_who):
		return {says = GONE}
	var says := ""
	match asked:
		"": says = _greets()
		HOW: says = "I'm fine. I'm always fine." if _who is Convert else _how_they_are()
		NEWS: says = "No. It's quiet here. You should come over." if _who is Convert else _who.words().news
		HEARD: says = _game.hearsay.answer(_who)
		WHO: says = "%s. I live in %s." % [_who.called, _who.words().wrong if _who is Convert else RoomCalls.number_of(_room)]
		_: says = _is_told()
	return {says = says, answers = _shown()}


func _left() -> Array:
	_answers = [HOW, NEWS, HEARD, WHO, WHERE % RoomCalls.number_of(_mine)].filter(func(words: String) -> bool: return not words in _asked)
	_answers.append(HANG_UP)
	return _answers


## The same in the words of whoever I am. The number is in one of them already.
func _shown() -> Array:
	var number := RoomCalls.number_of(_mine)
	return _left().map(func(words: String) -> String: return CopTalk.mine(WHERE) % number if words == WHERE % number else words)


func _greets() -> String:
	if _is_theirs:
		return CALLS.pick_random() % RoomCalls.number_of(_room)
	if _who is Folk and _who.memory.get("met", false):
		return AGAIN.pick_random()
	return HELLO.pick_random()


func _how_they_are() -> String:
	var one := _who as Folk
	var levels: Dictionary = one.needs.levels
	if levels.health < 0.6:
		return "I'm hurt. I put something on it. It doesn't stop."
	if levels.food < 0.35:
		return "I'm out of food. I'll have to go out there again."
	if levels.water < 0.35:
		return "I need water. The tap only coughs."
	if one.mind.is_afraid():
		return "No. I'm behind my door and I'm not coming out."
	return "I'm alive. I have a door that locks. That's more than most."


## Now they know which room to call. If it is one of its own, so does the Mimic.
func _is_told() -> String:
	if not _told:
		_told = true
		if _who is Convert:
			_game.mimic.calls.picked_up(Building.place(_mine), _game.survivor.world_x, "player")
			return "%s. Good. Stay there." % RoomCalls.number_of(_mine)
		if not _who.memory.get("met", false):
			_who.memory.only_heard = _room
		_who.memory.met = true
		_who.memory.knows_room = _mine
		_who.mind.opinions.remember("kind", "player")
	return "%s. I'll write that down. Thank you." % RoomCalls.number_of(_mine)


func _it_says(asked: String) -> Dictionary:
	if asked == "":
		var line: String = (ITS_NAVY if _navy else (ITS_CALLS if _is_theirs else ITS_HELLO)).pick_random()
		if _navy:
			_game.factions.false_voices += 1
		return {says = line % VoiceCall.hour_words(wrong_hour()) if "%s" in line else line, answers = _shown()}
	if asked == WHERE % RoomCalls.number_of(_mine):
		if not _is_theirs: # the call was the survivor's own, so it did not know that yet
			_game.mimic.calls.picked_up(Building.place(_mine), _game.survivor.world_x, "player")
		return {says = "%s. %s." % [RoomCalls.number_of(_mine), RoomCalls.number_of(_mine)]}
	if _asked.size() > 2:
		return {says = ITS_END.pick_random()}
	return {says = echo(CopTalk.mine(asked)), answers = _shown()}


## An hour that is plainly not this one.
func wrong_hour() -> float:
	return fposmod(_game.clock.hour + 7.0, 24.0)


## What it makes of a question: the end of it, all of it, and the end once more.
static func echo(words: String) -> String:
	var plain := words.trim_suffix("?").trim_suffix(".")
	var last := " ".join(plain.split(" ").slice(-2))
	return "%s. %s? %s." % [last.left(1).to_upper() + last.substr(1), plain, last]
