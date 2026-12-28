class_name HandsetTalk
extends RefCounted
## What is said when the survivor talks into a hand radio, see Handsets. Whoever is there wants to know first who it is. They only
## have a voice to go by. Everybody on that channel hears what is said, so whoever says where they are has told all of them,
## and the Mimic too if it has one. More than `Handsets.CLEAR` floors away nobody hears it.
##
## When the voice before was the Mimic's, it is the one that answers. Nothing on the screen says so.

const COPIES := ["Copy.", "10-4.", "Copy that. Stay on the radio.", "10-4. Watch the vents."]
const OVER := "(Let go of the button)"
const STATIC := "..."

const WHERE := "Where are you?"
const NEWS := "Have you seen it?"
const HELP := "I need help. I'm {here}."
const SAW := "I saw it {where}, {when}."
const NEED := "What do you need?"
const WHO := "Who is this?"
const COMES := "I'm on my way."
const HERE := "I'm {here}."
const CALL := "Is anybody there?"
const ALL := "Everybody, report in."
const ALL_NEWS := "Has anybody seen it?"
## So many answer when all of them are asked.
const MOST := 4

const ASKS := {
	"police": ["This is a police channel. Who is this?", "Unit calling, identify yourself.", "That's not one of ours. Name, and where you got that radio."],
	"army": ["This is a military channel. Identify yourself.", "Station calling, say your name and unit.", "Unknown station. Who is this?"],
}
const IS_OWN := {
	"police": ["Copy, Detective. Go ahead."],
	"army": ["Copy, {name}. Good to have you on the net. Go ahead.", "{name}, copy. We'll check that ID when we see you. Go ahead."],
}
const IS_LISTED := "Copy, {name}. You're on our list. Go ahead."
const IS_RESIDENT := {
	"police": ["A resident. All right. Keep it short, this line is for us. What is it?", "Copy. You live here. Stay calm and stay short. Go ahead."],
	"army": ["Copy, civilian. Keep this net clear unless you need us. Go ahead."],
}
const IS_FINDER := {
	"police": ["Then somebody we know is dead. Keep it. Talk only if you have to. Go ahead."],
	"army": ["Copy. That radio belonged to one of ours. Keep it dry, and keep it short. Go ahead."],
}
const BELIEVES := ["You sound rough. All right, go ahead.", "Copy. Bad line. Go ahead."]
const CATCHES := {
	"police": ["I know every voice on this channel, and that isn't one. Put the radio down.", "No. Nobody by that name up here. Get off this channel."],
	"army": ["Negative. I know that man's voice. Get off this net."],
}
const DISTRUSTS := ["You again. We don't talk to you.", "Get off this channel."]
const AGAIN := ["Go ahead.", "We hear you. Go ahead.", "Copy. What is it?"]
const WONT_SAY := "I'm not saying that to somebody I don't know. Not over the air."
const SAYS_NO_MORE := ["No. It's quiet right now.", "Nothing today. Keep listening."]
const COMING := {"police": "Stay where you are. We're coming to you.", "army": "Copy. Hold your position. We're moving to you."}
const CANNOT := {"police": "We can't get to you from here. Lock the door. Stay quiet.", "army": "Negative. We can't reach you right now. Lock your door and stay off the net."}
const ASKED_ALREADY := "We heard you the first time. Stay put."
const THANKS := ["Copy. Everybody heard that. Stay away from there.", "Copy. We'll keep away from it. Good call."]

## The Mimic. It says words twice, and gives back what it hears.
const ITS_HELLO := ["Yes. Yes, go ahead. Ahead.", "Copy. Copy. Who is there?", "I hear you. I hear you now."]
const ITS_HURT := ["You hear me. You hear me. Come. {Where}. Come quick.", "Please. {Where}. I can't. I can't walk."]
const ITS_THANKS := ["Good. Good. Come {where}. Come alone.", "Hurry. Hurry. I wait. {Where}. I wait."]
const ITS_PLACE := ["{here}. {here}. Stay there.", "Good. {here}. Stay on the radio."]

var channel := ""
## Whom the survivor asks for by name, out of those who have said it on the air. Null is whoever listens.
var wanted: Person
var _who: Person
var _is_it := false
var _answers := []
var _asked := []
## What I say about where I saw it.
var _saw := ""
var _began := false
var _game: Game


func _init(game: Game, of: String) -> void:
	_game = game
	channel = of


## Finds out who takes the call.
func call_out() -> void:
	var its: ItsRadio = _game.mimic.calls.radio
	var there := _there()
	var asks := _game.alife.arrests.who_asks() if channel == Handsets.POLICE else null
	if asks and asks in there and wanted == null: # it is him I answer
		_who = asks
		return
	if wanted:
		_who = wanted if wanted in there else null
		return
	var was: Dictionary = _game.handsets.last.get(channel, {})
	var is_fresh: bool = (_game.traces.now() - was.get("at", -INF)) * _game.clock.seconds_per_hour < Handsets.JUST_NOW
	_is_it = its.can_answer(channel) and _game.handsets.reaches(_game.level.scene_file_path, _game.mimic.place) and (is_fresh and was.by is Mimic or there.is_empty())
	if not _is_it and there:
		_who = was.by if is_fresh and was.by in there else there[0]


func _there() -> Array:
	return _game.handsets.who_answers(channel, _game.level.scene_file_path)


## Whose voice that is.
func speaker() -> Node2D:
	return _game.mimic if _is_it else _who


## Gives {says, answers}, and `all` with [[person, line], ...] when several answer.


func step(which: int) -> Dictionary:
	var asked: String = _answers[which] if which >= 0 and which < _answers.size() else ""
	if asked == OVER:
		return {}
	_game.be_heard(_game.survivor.position, Handsets.TALKS)
	if asked:
		_asked.append(asked)
		_game.mimic.calls.radio.overhears_survivor(channel, asked == _in_words(HELP) or asked == _in_words(HERE) or asked.begins_with(ArrestTalk.WITH_ME))
	if _is_it:
		return _it_says(asked)
	if _who == null or not _who in _there():
		return {says = STATIC + " Nobody answers." if asked == "" else STATIC, answers = []}
	if channel == Handsets.ARMY:
		_who.use_radio("radio", 3.0)
	var trust := _game.handsets.trusts(channel)
	if not _began:
		_began = true
		if _game.traces.now() < _game.handsets.distrusts_until.get(channel, -INF):
			return {says = DISTRUSTS.pick_random(), answers = []}
		if trust == "":
			_answers = _names() + [OVER]
			return {says = ASKS[channel].pick_random(), answers = _answers}
		return {says = (IS_OWN.police if trust == "own" and _own_name() != "" and channel == Handsets.POLICE else AGAIN).pick_random(), answers = _left(trust)}
	if trust == "":
		return _hears_name(asked)
	if asked in [ALL, ALL_NEWS]:
		return {says = "", all = _all_say(asked), answers = _left(trust)}
	return {says = _reply(asked, trust), answers = _left(trust)}


# --- who the survivor is -----------------------------------------------------------------------------------------------------------

func _own_name() -> String:
	if channel == Handsets.POLICE:
		return "Detective %s." % Careers.surname() if Careers.chosen == "police" else ""
	return ("%s, on leave. I have my military ID." if Careers.chosen == "soldier" else "%s, pilot. I have my military ID.") % Careers.surname() if Careers.has_military_id() else ""


func _listed_name() -> String:
	return "%s. I'm on your list." % _game.squad.cleared.name if channel == Handsets.ARMY and _game.squad.is_cleared() and _game.squad.cleared.get("name", "") else ""


## How likely the police notice a false name.
const CAUGHT := 0.7
const LIVES := "I live here. I'm only a resident."
const FOUND := "I found this radio on a body."
const LIES := {"police": "Officer Miller. My radio got wet.", "army": "This is Wells."}


func _names() -> Array:
	return [_own_name(), _listed_name(), LIVES, FOUND, LIES[channel] if _own_name() == "" else ""].filter(func(line: String) -> bool: return line != "")


func _hears_name(asked: String) -> Dictionary:
	var says := ""
	var as_who := ""
	match asked:
		LIVES:
			as_who = "resident"
			says = CopTalk.OVER_THE_AIR if CopTalk.is_on() else IS_RESIDENT[channel].pick_random()
		FOUND:
			as_who = "finder"
			says = IS_FINDER[channel].pick_random()
		"":
			return {}
		_ when asked == LIES[channel]:
			if channel == Handsets.ARMY or randf() < CAUGHT: # three soldiers know each other's voices
				_game.handsets.distrusts_until[channel] = _game.traces.now() + Handsets.DISTRUSTS
				if _who.mind:
					_who.mind.opinions.remember("slight", "player")
				return {says = CATCHES[channel].pick_random(), answers = []}
			as_who = "own"
			says = BELIEVES.pick_random()
		_ when asked == _listed_name():
			as_who = "own"
			says = IS_LISTED.format({name = _game.squad.cleared.name})
		_:
			as_who = "own"
			says = (IS_OWN[channel].pick_random() as String).format({name = Careers.surname()})
	_game.handsets.known[channel] = as_who
	return {says = says, answers = _left(as_who)}


# --- what follows -----------------------------------------------------------------------------------------------------------------

func _here() -> String:
	return BoardTalk.where(_game, _game.level.scene_file_path)


func _in_words(line: String) -> String:
	var it: Dictionary = _game.findings.it
	return CopTalk.mine(line).format({here = _here(), where = BoardTalk.where(_game, it.place) if it else "", when = BoardTalk.when(_game.board, it.at) if it else ""})


func _has_news() -> bool:
	return not _game.findings.it.is_empty() and _game.traces.now() - _game.findings.it.at < 6.0


func _left(trust: String) -> Array:
	var all := [_in_words(HELP)] if trust != "finder" else []
	if _has_news():
		_saw = _in_words(SAW)
		all.append(_saw)
	if channel == Handsets.POLICE and trust == "own" and _who == _game.alife.arrests.who_asks(): # he waits for that, see Arrests
		all = [_game.alife.arrests.words_for(true), ArrestTalk.OWN] + all
	all += [NEWS, WHERE] + ([NEED] if channel == Handsets.POLICE else [])
	if trust != "finder" and wanted == null and _there().size() > 1:
		all += [ALL, ALL_NEWS]
	_answers = all.filter(func(line: String) -> bool: return not line in _asked) + [OVER]
	return _answers


func _reply(asked: String, trust: String) -> String:
	if _who == _game.alife.arrests.who_asks() and asked in [_game.alife.arrests.words_for(true), ArrestTalk.OWN]:
		return _game.alife.arrests.answer(asked != ArrestTalk.OWN, false)
	match asked:
		WHERE: return WONT_SAY if trust == "finder" else "%s. %s" % [BoardTalk._big(_game.handsets.where(_who)), doing(_game, _who)]
		NEWS:
			var known := _who.mind.senses.last_known(Mind.IT)
			return FolkTalk.told(_game, known, _who.place) if known else SAYS_NO_MORE.pick_random()
		NEED: return (_who as Folk).words().need
		_ when asked == _in_words(HELP): return _comes()
		_ when asked == _saw:
			var it: Dictionary = {what = "it", who = ""}.merged(_game.findings.it)
			for one: Person in _game.sightings.listeners(_who) + [_who]:
				_game.sightings.learns(one, it)
			return THANKS.pick_random()
	return AGAIN.pick_random()


## One after the other, each with a name.
func _all_say(asked: String) -> Array:
	var all := []
	for one: Person in _there():
		var known := one.mind.senses.last_known(Mind.IT) if one.mind else {}
		if asked == ALL:
			all.append([one, "%s. %s. %s" % [_game.handsets.name_on_air(one), BoardTalk._big(_game.handsets.where(one)), doing(_game, one)]])
		elif known:
			all.append([one, "%s. %s" % [_game.handsets.name_on_air(one), FolkTalk.told(_game, known, one.place)]])
	return all.slice(0, MOST) if all else [[_who, SAYS_NO_MORE.pick_random()]]


## Whether they set out to where the survivor says they are. They go by those words alone.
func _comes() -> String:
	var now := _game.traces.now()
	if now - _game.handsets.asked_help.get(channel, -INF) < 1.0:
		return ASKED_ALREADY
	var place := _game.level.scene_file_path
	var x := _game.survivor.world_x
	var goes := false
	if channel == Handsets.POLICE:
		for one: Officer in _there():
			var band := _game.alife.band_of(one)
			if band.leader() == one and band.hears_plea(place, x) in ["falls", "wary"]:
				goes = true
				break
	elif _game.squad.task in Sightings.CALM_TASKS:
		goes = _game.squad.leads.go_to(place, x, "noise", "person")
	if goes:
		_game.handsets.asked_help[channel] = now
	return COMING[channel] if goes else CANNOT[channel]


## What somebody is at, short enough for the radio.
static func doing(game: Game, one: Person) -> String:
	if one.mind and one.mind.sure_of(Mind.IT) > 0.4:
		return "It's close. Keep off the air."
	if one is Officer and one.is_with_somebody():
		return "I have people with me."
	var job: Dictionary = one.living().job if one is Civilian and one.living() else {}
	return {"clear_post": "Still pulling furniture off the stairs.", "start_engine": "Working on the generator.", "collect": "Bringing somebody in.", "weld": "Closing a vent.", "search": "Going through a flat.",
		"supply": "Looking for food.", "knock": "Knocking on doors.", "breach": "Breaching a door. Expect shots.", "hang_note": "Putting up a note.", "guard_flight": "Watching the stairs."}.get(job.get("deed", ""), "All quiet." if one.place != "" else "")


# --- the Mimic ----------------------------------------------------------------------------------------------------------------------

func _it_says(asked: String) -> Dictionary:
	var its: ItsRadio = _game.mimic.calls.radio
	var where := {where = its.bait_words(), Where = BoardTalk._big(its.bait_words()), here = BoardTalk._big(_here())}
	var says := ""
	if asked == "":
		its.is_answered()
		says = (ITS_HURT if its.bait else ITS_HELLO).pick_random()
	elif asked == COMES:
		says = (ITS_THANKS if its.bait else ITS_HELLO).pick_random()
	elif asked == _in_words(HERE):
		says = ITS_PLACE.pick_random()
	else:
		says = CallTalk.echo(CopTalk.mine(asked)) if its.bait.is_empty() or randf() < 0.5 else ITS_HURT.pick_random()
	_answers = [WHO, WHERE, COMES, _in_words(HERE)].filter(func(line: String) -> bool: return not line in _asked) + [OVER]
	return {says = says.format(where), answers = _answers if _asked.size() < 3 else [OVER]}
