class_name FalseKnockEvent
extends WorldEvent
## The mimic has watched the soldiers go from door to door. When it comes past the door of somebody who is at home, it
## knocks and says their words. It wants the door open, or a name. One can always tell: it knocks five times, evenly,
## or like somebody in a panic, where they knock once. It gets the name wrong, or the hour, or makes a sailor
## of the Marine, or leaves the hour out. Asked for it, it is wrong again.
## It only comes through a dark hall. Sent away or not answered, it goes. Whoever opens gets a head start.

enum Slip {HOUR, NAME, NOTHING_SAID, SERVICE}

const KNOCKS := 5
## How often it knocks like somebody in a panic, and how long it stands there before it speaks.
const PANICS := 0.4
const THEN := 0.85
const LOUD := 0.5
const WAITS := 24.0
const ROUNDS := 2
## Where it stands when the door opens, and for how many seconds it only stands there.
const STEPS_BACK := 230.0
const HEAD_START := 1.6
const NAMES := {"Rynn": "Ryan", "Wells": "Welles"}

var slip := Slip.HOUR
var _room := ""
var _name := "Rynn"
var _has_knocked := false
var _panicked := false
var _round := 0
var _wait := 0.0
var _voice: DoorVoice
## It has knocked and not spoken yet.
var _voice_due := false


func _can_begin() -> bool:
	var mimic := _game.mimic
	var room := Building.short(_game.level.scene_file_path)
	if mimic.state != Mimic.State.ROAM or _game.squad.task in [Squad.Task.SEARCH, Squad.Task.CHECK, Squad.Task.CONTACT, Squad.Task.DETAIN]:
		return false
	if not Building.is_apartment(room) or not Building.ROOMS.has(room) or mimic.place != Building.place(Building.ROOMS[room][1]):
		return false
	if not mimic.expects_them_in(Building.place(room)): # it goes by what it saw and heard of them
		return false
	if _game.building.is_bright(mimic.place): # light hurts it too much to stand there
		return false
	if _game.survivor.is_acting() or _game.is_between_places() or Conversation.current(_game) or _game.room_calls.rings_here():
		return false
	return not _game.building.is_barred(mimic.place, mimic.x, Building.ROOMS[room][2])


func _begin() -> void:
	_room = Building.short(_game.level.scene_file_path)
	slip = Slip.values().pick_random()
	_name = NAMES.keys().pick_random()
	_round = 0
	_has_knocked = false
	_voice_due = false
	_panicked = randf() < PANICS
	_wait = 0.0
	_game.mimic.knock_at(_room)


func _hour(wrong: bool) -> String:
	return VoiceCall.hour_words(fposmod(_game.clock.hour + (7.0 if wrong else 0.0), 24.0))


func line() -> String:
	match slip:
		Slip.HOUR: return "%s. Time is %s. Anyone inside?" % [SoldierTalk.hails(_name), _hour(true)]
		Slip.NAME: return "%s. Time is %s. Anyone inside?" % [SoldierTalk.hails(_name, "", NAMES[_name]), _hour(false)]
		Slip.SERVICE: return "%s. Time is %s. Anyone inside?" % [_mixed_up(), _hour(false)]
	return "%s. %s. Anyone inside? Anyone inside?" % [SoldierTalk.hails(_name), SoldierTalk.SERVICE[_name]]


## The Marine is in the Navy now, or the other way round.
func _mixed_up() -> String:
	return SoldierTalk.hails(_name, "Navy" if SoldierTalk.SERVICE[_name] == "Marines" else "Marines")


func _run(delta: float) -> bool:
	var mimic := _game.mimic
	if mimic.state != Mimic.State.KNOCK: # something else is on its mind now
		return false
	var here := _game.level.scene_file_path
	if here == mimic.place and not _game.is_between_places() and (mimic.is_at_door() or mimic.senses.has("player")):
		mimic.is_let_in(STEPS_BACK, HEAD_START)
		_game.sounds.play_across(mimic.place, "mimic_hunts", _game, mimic.x) # also for whoever has no light
		_game.hint_from(mimic.place, mimic.x, 1.0)
		_game.say("That's not a soldier.")
		return false
	if not mimic.is_at_door() or Conversation.current(_game):
		return true
	_wait -= delta
	if _wait > 0.0:
		return true
	if not _has_knocked:
		_has_knocked = true
		_voice_due = true
		_wait = DoorVoice.knock(_game, _room, LOUD, KNOCKS, _panicked) + THEN
		return true
	if _voice_due:
		_voice_due = false
		_wait = WAITS
		if here == Building.place(_room):
			DoorVoice.speak(_game, _room, line())
			_voice = DoorVoice.at_door(_game, VoiceCall.new(true, _answer), WAITS)
		return true
	_round += 1
	_has_knocked = false
	return _round < ROUNDS


func _end() -> void:
	if is_instance_valid(_voice):
		_voice.queue_free()
	_game.mimic.leave_door()


func _answer(at: Node2D) -> void:
	Conversation.open(_game, at.global_position, "At the door", _step, null, false)


func _step(which: int) -> Dictionary:
	var number: String = Building.ROOMS[_room][0]
	var answers := ["What is your name?", "What time is it?", CopTalk.mine("%s. %s. I'm in here.") % [number, Careers.surname()], "You are not them. Go away."]
	match which:
		-1: return {says = line(), answers = answers}
		0:
			match slip:
				Slip.HOUR: return {says = "%s. My name is %s. Open the door." % [_name, _name], answers = answers}
				Slip.SERVICE: return {says = "%s. %s. Open the door." % [_mixed_up(), _mixed_up()], answers = answers}
				Slip.NAME: return {says = "%s. It is %s. Open the door." % [NAMES[_name], NAMES[_name]], answers = answers}
			return {says = "Name. What is your name?", answers = answers}
		1:
			match slip:
				Slip.HOUR: return {says = "Time is %s. I said it. Open the door." % _hour(true), answers = answers}
				Slip.NAME, Slip.SERVICE: return {says = "Time is %s. Time is %s." % [_hour(false), _hour(false)], answers = answers}
			return {says = "It is late. Open the door.", answers = answers}
		2:
			_game.mimic.be_told(Building.place(_room), Building.ROOMS[_room][3])
			return {says = "%s. %s. Open the door, %s." % [Careers.surname(), Careers.surname(), Careers.surname()]}
	_round = ROUNDS
	_wait = 0.0
	return {says = "Go away. Go away. You are not them."}
