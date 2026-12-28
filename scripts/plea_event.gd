class_name PleaEvent
extends WorldEvent
## The Father knows where the survivor lives. It comes to that door as somebody from this building, knocks softly or in a
## panic, and asks for help. It wants the door open. One can always tell: it gives a flat that is not that person's, or the
## survivor's own, or it says the same whatever it is asked, or it only says one's own words back. Through the peephole
## it stands too close and does not blink.
## Not answered it goes, and every time makes it try this less often. Whoever sends it away has told it that they are in
## there: sometimes it stops asking. Whoever opens looks at a person for a
## moment. Then the face opens.

enum Slip {FLAT, YOURS, SAME, ECHO}

const KNOCKS := 3
## How often it knocks like somebody in a panic. Either way it is no clue.
const PANICS := 0.5
const THEN := 0.55
const LOUD := 0.3
const WAITS := 26.0
const ROUNDS := 2
const STEPS_BACK := 170.0
## It looks at them for so long as a person, then it turns, and then it still screams for so long.
const SMILES := 1.4
const HEAD_START := 0.8
const ROOM := "office_apartment"
## How often it breaks in once it has heard them, and how much less when it has eaten.
const BREAKS_IN := 0.5
const NOT_HUNGRY := 0.3
const MOCKS := ["You are in there. I can hear you breathe.", "Go away. Go away. Go away.", "Then I'll let myself in."]
const QUESTIONS := ["Who are you?", "Where do you live?", "What happened?", "Go away."]

var slip := Slip.FLAT
var _has_knocked := false
var _panicked := false
## It has knocked and not spoken yet.
var _voice_due := false
var _round := 0
var _wait := 0.0
var _voice: DoorVoice
var _of := {}
## Where it heard them inside, or NAN.
var _heard_at := NAN


func _likely() -> float:
	return Cast.of("father", "tricks") * pow(Mimic.GETS_USED, _game.mimic.learned.get("plea", 0.0))


func _can_begin() -> bool:
	var mimic := _game.mimic
	var hall := Building.place(Building.ROOMS[ROOM][1])
	if not mimic.knows_home() or not (mimic.expects_them_in(Building.place(ROOM)) or _thinks_it_is_time()) or mimic.state != Mimic.State.ROAM or mimic.is_shown():
		return false
	if _game.squad.task in [Squad.Task.SEARCH, Squad.Task.CHECK, Squad.Task.CONTACT, Squad.Task.DETAIN] or not _game.building.is_hall(mimic.place):
		return false
	if _game.building.floor_of(mimic.place) != _game.building.floor_of(hall) or mimic._shuns(hall):
		return false
	if _game.survivor.is_acting() or _game.is_between_places() or Conversation.current(_game) or _game.factions.events.any(func(other: WorldEvent) -> bool: return other.is_running):
		return false
	if mimic.place == hall:
		return not _game.building.is_barred(hall, mimic.x, Building.ROOMS[ROOM][2])
	return mimic._is_free(mimic._route(mimic.place, mimic.x, hall, Building.ROOMS[ROOM][2]))


## It has seen or heard nothing of them for hours, and it is an hour at which people are at home. It may be wrong.
func _thinks_it_is_time() -> bool:
	return _game.mimic._thinks_in() == "" and _game.clock.night() > 0.5


func _begin() -> void:
	if not _game.mimic.begin_ruse("door"):
		return
	slip = Slip.values().pick_random()
	_round = 0
	_has_knocked = false
	_voice_due = false
	_panicked = randf() < PANICS
	_wait = 0.0
	_heard_at = NAN
	var career := _game.mimic.looks_like
	_of = Convert.says_of_itself(career, "%s %s" % [Careers.first_name(career, Residents.is_woman(career)), Careers.surname(career)])
	if slip == Slip.YOURS:
		_of.wrong = Building.ROOMS[ROOM][0]
	_game.mimic.knock_at(ROOM)


func line() -> String:
	return "Please. It's %s, from %s. Something is out here with me. Let me in." % [_of.name, _of.wrong]


func _run(delta: float) -> bool:
	var mimic := _game.mimic
	if mimic.ruse != "door" or mimic.state != Mimic.State.KNOCK: # something else is on its mind now
		return false
	if _game.level.scene_file_path == mimic.place and not _game.is_between_places() and (mimic.is_at_door() or mimic.senses.has("player")):
		if mimic.is_at_door():
			mimic.is_let_in(STEPS_BACK, HEAD_START, SMILES)
			_game.speech.say_as("Thank you. Thank you.", mimic, _of.whole)
		else: # they met on the way
			mimic.ruse = "stroll"
			mimic.be_told(mimic.place, _game.survivor.world_x)
		return false
	if not mimic.is_at_door() or Conversation.current(_game):
		return true
	_wait -= delta
	if _wait > 0.0:
		return true
	if not _has_knocked:
		_has_knocked = true
		_voice_due = true
		_wait = DoorVoice.knock(_game, ROOM, LOUD, KNOCKS, _panicked) + THEN
		return true
	if _voice_due:
		_voice_due = false
		_wait = WAITS
		if _game.level.scene_file_path == Building.place(ROOM):
			DoorVoice.speak(_game, ROOM, line())
			_voice = DoorVoice.at_door(_game, VoiceCall.new(false, _answer), WAITS)
		return true
	_round += 1
	_has_knocked = false
	return _round < ROUNDS


func _end() -> void:
	if is_instance_valid(_voice):
		_voice.queue_free()
	if _game.mimic.state == Mimic.State.KNOCK: # nobody opened
		_game.mimic._learn("plea")
		if not is_nan(_heard_at) and randf() < BREAKS_IN * (NOT_HUNGRY if _game.mimic.hunger.is_fed() else 1.0):
			DoorVoice.speak(_game, ROOM, MOCKS.pick_random())
			_game.mimic.break_in(Building.place(ROOM), _heard_at)
		else:
			_game.mimic.leave_door()


func _answer(at: Node2D) -> void:
	Conversation.open(_game, at.global_position, "At the door", _step, null, false)


func _step(which: int) -> Dictionary:
	if which >= 0: # they said something
		_heard_at = _game.survivor.world_x
	if which < 0:
		return {says = line(), answers = QUESTIONS}
	if which == 3:
		_round = ROUNDS
		_wait = 0.0
		_has_knocked = true
		_voice_due = false
		return {says = "Please. Please. Please."}
	match slip:
		Slip.SAME: return {says = line(), answers = QUESTIONS}
		Slip.ECHO: return {says = "%s %s Let me in." % [CopTalk.mine(QUESTIONS[which]), CopTalk.mine(QUESTIONS[which])], answers = QUESTIONS}
	return {says = [
		"%s. You know me. Let me in." % _of.whole,
		"%s. I live in %s. Let me in." % [_of.wrong, _of.wrong],
		"It followed me up the stairs. I can hear it. Please, before it comes back."][which], answers = QUESTIONS}
