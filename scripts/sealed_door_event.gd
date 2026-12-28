class_name SealedDoorEvent
extends WorldEvent
## While the soldiers are here they call over the intercoms, and answer at the one beside the sealed door to the roof. They
## ask who it is, because other things use that button too. The door itself they leave shut: it takes the card that the police have.

## Game hours between two calls.
const CALLS_EVERY := Vector2(0.7, 1.4)
const CALLS := [
	"%s. Time is %s. We're on floor %d, looking for survivors. Press the button and tell us who you are.",
	"%s. Time is %s. We're on floor %d. If you can hear this, press the button.",
	"%s. Time is %s. We're on floor %d. Have your ID ready when we come. No ID, no flight.",
]
## Seconds until they call again once an intercom works, and after a flare.
const CALLS_SOON := 9.0
const WARNING := "We always give name, branch and hour. If one is missing or wrong, don't answer."

## It rings so often before they speak, with so many seconds after each ring, and shows for so long that somebody calls.
const RINGS := 2
const RING_TAKES := 1.5
const SHOWS_FOR := 17.0

var _next_call := 0.0
## While it rings: the intercom, how often still, and seconds until the next ring or their words.
var _ringing: Intercom
var _rings_left := 0
var _ring_in := 0.0
var _calls := 0


func is_sealed() -> bool:
	return not _game.building.roof_open


func _can_begin() -> bool:
	return _game.squad.is_out()


func _begin() -> void:
	_next_call = _game.traces.now() + 0.2


func _run(delta: float) -> bool:
	var squad := _game.squad
	if not squad.is_out():
		_ringing = null
		return false
	if _ringing:
		_go_on(delta)
	if _game.traces.now() >= _next_call:
		_next_call = _game.traces.now() + randf_range(CALLS_EVERY.x, CALLS_EVERY.y)
		if squad.hears_intercom() and not squad.callers.is_coming() and not _game.survivor.is_acting() and Conversation.current(_game) == null:
			_call_out()
	return true


## They come back the same day.
func _end() -> void:
	_drawn_on = 0


func _speaker() -> String:
	return SoldierTalk.hails(_game.squad.on_guard().surname())


func _call_out() -> void:
	if not _game.is_between_places():
		call_now()


## False when there is nothing here that could ring.
func call_now() -> bool:
	var intercom := VoiceCall.near(_game)
	if intercom == null or intercom.call_now or not is_listening():
		return false
	_next_call = _game.traces.now() + randf_range(CALLS_EVERY.x, CALLS_EVERY.y)
	intercom.ring(VoiceCall.new(false, _answer_from_home), SHOWS_FOR)
	_ringing = intercom
	_rings_left = RINGS
	_ring_in = 0.0
	return true


## In how many game hours they call here, INF when they don't.
func calls_in() -> float:
	return maxf(0.0, _next_call - _game.traces.now()) if is_listening() else INF


## It rings first, then they say their words. Whoever presses the button before that has them on the line already.
func _go_on(delta: float) -> void:
	if not is_instance_valid(_ringing) or VoiceCall.near(_game) != _ringing or _ringing.call_now == null or Conversation.current(_game):
		_ringing = null
		return
	_ring_in -= delta
	if _ring_in > 0.0:
		return
	_ring_in = RING_TAKES
	if _rings_left > 0:
		_rings_left -= 1
		Intercom.ring_out(_game, _game.level.scene_file_path, _ringing.global_position.x, _ringing.volume)
		return
	var line: String = CALLS[_calls % CALLS.size()]
	_calls += 1
	_ringing.speak(_game, line % [_speaker(), VoiceCall.hour_words(_game.clock.hour), _game.squad.rests_on()])
	_ringing = null


## A repaired intercom, or a flare: they don't let that wait.
func call_soon() -> void:
	_next_call = minf(_next_call, _game.traces.now() + CALLS_SOON / _game.clock.seconds_per_hour)


## Whether somebody would hear it when the button is pressed.
func is_listening() -> bool:
	return is_running and _game.squad.hears_intercom()


## At home: who it is, by voice. With a checkpoint on that floor they come to the door, where they want to see an ID.
## Without one they ask the survivor to wait for it. Somebody of their own does not have to, see Callers.
func _answer_from_home(at: Intercom) -> void:
	var squad := _game.squad
	var room := Building.short(_game.level.scene_file_path)
	if not Building.ROOMS.has(room):
		return
	var callers := squad.callers
	var has_own := Careers.has_military_id() and not callers.rushes()
	var number := Callers.floor_of(room)
	if callers.rushes():
		at.speak(_game, "\"We're on our way. Stay in %s. Have your military ID in your hand.\"" % RoomCalls.number_of(room))
		return
	if callers.room == room and callers.how == Callers.How.FLARE:
		at.speak(_game, "\"We saw your flare. We're coming to you. Have your ID ready.\"")
		return
	if squad.is_cleared() and not has_own:
		if not callers.covers(number):
			callers.waits_for(room)
			at.speak(_game, "\"Copy, %s. %s\"" % [squad.cleared.name, _wait_words(number)])
			return
		at.speak(_game, "\"Copy, %s. You're on the list. Come to our table at the elevator on %d.\"" % [squad.cleared.name, squad.rests_on()])
		return
	if _game.traces.now() < squad.distrusts_until:
		at.speak(_game, "\"You failed the check. We're not coming down.\"")
		return
	if squad._visits == room:
		at.speak(_game, "\"We're on our way. Have your ID ready.\"")
		return
	if callers.room == room and not has_own:
		at.speak(_game, "\"We have you down for %s. %s\"" % [RoomCalls.number_of(room), _wait_words(number)])
		return
	var covers := callers.covers(number)
	var check := squad.new_check("Copy. I have the tenant list for this building." , "You're on the list. " + ("Stay inside, we're coming to your door. We knock once. Have your ID ready." if covers else _wait_words(number)), IdentityCheck.Way.VOICE)
	check.passed.connect(func() -> void:
		if covers:
			squad.come_to(room)
		else:
			callers.waits_for(room))
	var asked := [false]
	var lines := ["I live here.", "How do I know you are real?"] + ([ServiceCheck.first_words()] if has_own else [])
	var service := ServiceCheck.new(_game, room)
	Conversation.open(_game, at.global_position, _speaker(), func(which: int) -> Dictionary:
		if service.is_on:
			return service.step(which)
		if asked[0]:
			return check.step(which)
		if which >= 0 and which == lines.size() - 1 and has_own:
			return service.step(-1)
		if which == 1:
			return {says = WARNING + " Who is this?", answers = lines}
		if which < 0:
			return {says = "%s. Time is %s. We read you. Who is this?" % [_speaker(), VoiceCall.hour_words(_game.clock.hour)], answers = lines}
		asked[0] = true
		return check.step(-1))


## Why they don't come yet, and what to do until then.
func _wait_words(number: int) -> String:
	var squad := _game.squad
	var left := squad.callers.floors_left(number)
	return "We have no checkpoint on %d yet. We're on %d and take one floor a day, so give us about %s. Stay inside and lock your door. We'll knock." % [number, squad.rests_on(), "a day" if left == 1 else "%d days" % left]


## The survivor presses the button without being called.
func press(at: Intercom) -> void:
	_answer_from_home(at)


# --- at the door ---

func answer_at(at: Intercom) -> void:
	var squad := _game.squad
	if not squad.is_out() or squad.task in [Squad.Task.CONTACT, Squad.Task.FALL_BACK, Squad.Task.HOLD, Squad.Task.BOARD]:
		_game.say("I press it. Nobody answers.")
	elif _game.traces.now() < squad.distrusts_until:
		at.speak(_game, "\"You failed the check. Get away from the intercom.\"")
	elif squad.is_cleared():
		at.speak(_game, "\"Copy, %s. The door is card locked, both sides. NYPD on floor 20 has the card.\"" % squad.cleared.name)
	else:
		var check := squad.new_check("%s. Time is %s. Who's at the door?" % [_speaker(), VoiceCall.hour_words(_game.clock.hour)], "You're on the list. The door is card locked, both sides. NYPD on floor 20 has the card. Out here, ID in your hand." if is_sealed() else "You're on the list. Come out slowly, ID in your hand.", IdentityCheck.Way.VOICE)
		Conversation.open(_game, at.global_position, _speaker(), check.step)


func to_save() -> Dictionary:
	return super().merged({calls = _calls})


func from_save(kept: Dictionary) -> void:
	super(kept)
	_calls = kept.get("calls", 0)
