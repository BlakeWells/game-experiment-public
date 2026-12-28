class_name Hail
extends RefCounted
## Talking to somebody begins with a word: the survivor says "Hey", not loud, and whoever hears it finishes the step they
## are in, stands, turns round and answers. The conversation opens once both are close to each other, so nobody has to be
## run after. Residents, officers and whatever looks like one come over (Person.comes_over), to others the survivor walks. It is a noise like any other: everybody else near hears it too, and so does the thing.
##
## `takes(thing)` is asked before anything is used. What single people do with it is up to them, see Person: `hears_call`,
## `is_past_calling`, `turns_away`, `reacts_alone`, `answer`.

enum Step {NOTHING, HEARD, STOPS, WAITS}

const HEYS := ["Hey.", "Hey, over here.", "Hey. Got a second?", "Hey, wait up."]
const BY_NAME := ["Hey, %s.", "%s. Hey."]
const THREATS := ["You! Stay where you are!", "Hey! You! Stop right there!"]
## A low noise, see Loudness. It carries about 200 pixels along a hall.
const LOUD := 0.3
const THREAT_LOUD := 0.6
## Seconds: a call at most every so often, from hearing it until standing at the latest, from there until they turn, and
## from that until they talk.
const EVERY := 1.6
const STANDS_BY := 0.8
const HEARS_IN := 0.12
const TURNS_IN := 0.22
const ANSWERS_IN := 0.45
## How long they stand there for somebody who does not come, and for somebody on the way.
const WAITS := 6.0
const WAITS_FOR_COMING := 14.0
## Further away than this it was not meant for them.
const TOO_FAR := 460.0
## Whoever was talked to just now is still listening.
const STILL_LISTENS := 15.0

var person: Person
var step := Step.NOTHING
var _game: Game
var _for := 0.0
var _rests := 0.0
var _to_step := 0.0
var _x := 0.0
var _answered := false
## It was no friendly word, see Person.threaten.
var _is_threat := false
var _last: Person
var _last_x := 0.0
var _since := INF


func _init(game: Game) -> void:
	_game = game


## Whether they stand and wait because of it.
func holds(one: Person) -> bool:
	return one == person and step >= Step.STOPS


## They have been called, and know by whom.
func is_for(one: Person) -> bool:
	return one == person and step != Step.NOTHING


## They stand already, but have not looked round yet.
func is_about_to_turn(one: Person) -> bool:
	return one == person and step == Step.STOPS


## Says it if this is somebody to talk to. False if the thing can be used right away.
func takes(thing: Interactable) -> bool:
	var who := thing as Person
	if who == null or who.prompt() != "Talk" or who.is_past_calling() or _game.alife.shouts.has_given_up(who) or Conversation.current(_game):
		return false
	if _game.alife.greetings.waits_for_me(who): # they asked first
		return not _game.can_reach(who)
	if is_for(who):
		if step == Step.WAITS and _for >= who.answers_in() and _game.can_reach(who):
			drop()
			return false
		return true
	if who == _last and _since < STILL_LISTENS and absf(who.x - _last_x) < 6.0 and _game.can_reach(who):
		return false
	if _rests > 0.0:
		return true
	_call(who)
	return true


## The same with a threat in it.
func threatens(who: Person) -> void:
	if _rests <= 0.0 and not is_for(who):
		_call(who, true)


func _call(who: Person, is_threat := false) -> void:
	drop()
	_is_threat = is_threat
	var loud := THREAT_LOUD if is_threat else LOUD
	_rests = EVERY
	var survivor := _game.survivor
	var here := _game.level.scene_file_path
	var first := who.first_name()
	_game.speech.say_mine((CopTalk.THREATS if CopTalk.is_on() else THREATS).pick_random() if is_threat else CopTalk.hey(who) if CopTalk.is_on() else BY_NAME.pick_random() % first if first and randf() < 0.6 else HEYS.pick_random())
	var gap := absf(who.x - survivor.world_x)
	if gap < Person.REACH or gap < TOO_FAR and who.hears_call(here, survivor.world_x, loud): # that close they notice in any case
		var no := who.turns_away() if not is_threat else ""
		if who.reacts_alone():
			_game._goal = null
		elif no:
			_game._goal = null
			_game.speech.say(no, who)
		else:
			_game.doings.notes(who)
			person = who
			step = Step.HEARD
			_for = 0.0
			_to_step = who._to_step
			_x = who.x
			_answered = false
	_game.be_heard(survivor.position, loud, true)
	_game.alife.noise(here, survivor.world_x, loud, null, false, "call")


func drop() -> void:
	person = null
	step = Step.NOTHING


func update(delta: float) -> void:
	_rests -= delta
	_since += delta
	var talk := Conversation.current(_game)
	if talk and talk.with:
		_last = talk.with
		_last_x = talk.with.x
		_since = 0.0
	if step == Step.NOTHING:
		return
	if talk or not is_instance_valid(person) or person.prompt() != "Talk" or person.is_past_calling() or not _is_threat and person.turns_away() or absf(person.x - _game.survivor.world_x) > TOO_FAR:
		drop()
		return
	_for += delta
	match step:
		Step.HEARD:
			var stood := person.x == _x
			var put_down := person._to_step > _to_step
			_x = person.x
			_to_step = person._to_step
			if _for >= HEARS_IN and (stood or put_down or person.stops_short()) or _for >= STANDS_BY:
				_go_on(Step.STOPS)
		Step.STOPS:
			person.stand_still()
			if _for >= TURNS_IN:
				_go_on(Step.WAITS)
		Step.WAITS:
			person.stand_still()
			person.look_at_survivor()
			if _for >= person.answers_in():
				_meet()


func _go_on(to: Step) -> void:
	step = to
	_for = 0.0


## Face to face. Whoever stopped a few steps on gets walked up to.
func _meet() -> void:
	var survivor := _game.survivor
	var comes := _game._goal == person
	if _game.can_reach(person):
		if survivor.is_free() and absf(survivor.velocity) < 20.0 and not _game._travelling and not _game.is_seized():
			var who := person
			var threat := _is_threat
			drop()
			if comes:
				_game._goal = null
			if threat:
				who.threaten(_game)
			else:
				who.use(_game)
			return
	elif not _answered:
		_answered = true
		var line := person.answer()
		if line:
			_game.speech.say(line, person)
		var who := person
		person = null # as long as they are held here they have no time
		if who.comes_over(): # nobody has to go after them
			_game._goal = null
			drop()
			return
		person = who
		if _game._goal == null and survivor.direction == 0.0 and survivor.is_free():
			_game._goal = person
	if _for > (WAITS_FOR_COMING if comes else WAITS):
		drop()
