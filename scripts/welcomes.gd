class_name Welcomes
extends RefCounted
## Whoever sees the survivor again after a while says so (`game.welcomes`): "Hey" with the name if they know it, and "You
## again" if they do not. How it sounds depends on what they think of the survivor. Words are in WelcomeTalk.
##
## Whoever comes across the survivor in between stops for a moment and says hi, at most once an hour, and only if they are in
## the mood (Regard): others just look up, or do nothing. When several see them at once one says it and the others look.
##
## They have to have made the survivor out with their own eyes, now and at least once before. Nobody does it in a fight, in
## hiding, on the run, or with a gun in front of them. Whoever wants to talk as well (Greetings) begins with the same words,
## see `first_words`. The survivor gives their name with one answer in the usual conversation, see `talk_of`.

## Game hours that they did not see the survivor.
const AFTER := 6.0
## Game hours between two times that the same one says hi, and how long they must have lost sight of the survivor before.
const HI_AGAIN := 1.0
const GONE := 0.08
## Seconds: how long they take to say it, how long they wait for a good moment before they let it be, and between two people.
const TAKES := 0.7
const WAITS := 12.0
const BETWEEN := 4.0
## The same for a hi on the way past, and how long they stop for it, or only to look up.
const HI_WAITS := 5.0
const HI_BETWEEN := 7.0
const STOPS_FOR := Vector2(1.6, 2.6)
const LOOKS_UP_FOR := Vector2(0.8, 1.3)
## From further away nobody calls that out.
const NEAR := 420.0
const EVERY := 0.2

## By id: seconds since they saw the survivor again and have not said anything yet.
var _owes := {}
## The same for whoever only says hi.
var _greets := {}
var _said: Array[String] = []
var _wait := 0.0
var _quiet := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- the name ----------------------------------------------------------------------------------------------------------

## What they call the survivor, or "". Soldiers have it from their check and use the last name.
func name_for(one: Person) -> String:
	var is_army := one is Soldier and one is not Folk or one is TurnedSoldier
	if is_army and one is Soldier and _game.squad.is_cleared():
		return _game.squad.cleared.name
	if CopTalk.is_on() and one is Officer:
		return "Detective"
	if not one.memory.get("knows_name", false):
		return ""
	if CopTalk.is_on():
		return CopTalk.CALLED % Careers.surname()
	return Careers.surname() if is_army or one is Officer else Careers.first_name()


## The tree of a conversation with the survivor's name in it, as long as they do not know it.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if one.mind == null or tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	return Topic.new(tree, "welcomes", WelcomeTalk.BACK.pick_random(), [
		{say = "I'm %s." % Careers.first_name(), police = CopTalk.ME % Careers.surname(), topic = "Tell", to = "", do = func() -> Dictionary: return Topic.reply("welcomes", introduce, one), "if" = func() -> bool: return name_for(one) == ""},
	]).tree


func introduce(one: Person) -> Array:
	one.memory.knows_name = true
	return [WelcomeTalk.nice_to_meet(one).format({name = name_for(one), mine = one.spoken_name()})]


# --- seeing them again -------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_quiet -= delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var talk := Conversation.current(_game)
	for one: Person in _game.alife.everybody() + _game.converts.alive():
		if one.mind == null or not one.mind.senses.has("player"):
			continue
		var id := one.id_of()
		var now := _game.traces.now()
		var never: bool = not one.memory.has("saw_me")
		var last: float = one.memory.get("saw_me", now)
		var looks: bool = _game.looks_like_soldier()
		if now - last >= AFTER and one.memory.get("saw_me_as_soldier", false) == looks: # in other clothes they have to look twice
			if one.mind.opinions.of("player") <= Opinions.DISLIKES or Regard.does(_game, one) != Regard.Does.IGNORES: # who can't stand me says so
				_owes[id] = 0.0
		elif not _owes.has(id) and not has_greeted(one) and (never or now - last >= GONE) and _says_hi(one):
			_greets[id] = 0.0
		one.memory.saw_me = now
		one.memory.saw_me_as_soldier = looks
		if not _owes.has(id):
			if _greets.has(id):
				_mind_hi(one, talk)
			continue
		_greets.erase(id)
		_owes[id] += EVERY
		if _owes[id] > WAITS or talk and talk.with == one:
			_owes.erase(id)
		elif _owes[id] >= TAKES and _quiet <= 0.0 and may_say(one):
			one.look_at_survivor()
			_game.speech.say(first_words(one), one)
			has_met(one)
			_stops(one, STOPS_FOR)


# --- hi ----------------------------------------------------------------------------------------------------------------

## Whether they had their hi, or a talk, within the last hour.
func has_greeted(one: Person) -> bool:
	return _game.traces.now() - one.memory.get("greeted_me", -INF) < HI_AGAIN


func has_met(one: Person) -> void:
	_greets.erase(one.id_of())
	one.memory.greeted_me = _game.traces.now()


## Soldiers and officers have their questions first, and whoever goes along with the survivor or lives there sees them all day.
func _says_hi(one: Person) -> bool:
	if one.mind.opinions.of("player") <= Opinions.DISLIKES or _game.alife.greetings.waits_for_me(one) or _game.alife.greetings.is_left_alone():
		return false
	if one is Soldier and one is not Folk and not _game.squad.is_cleared() or one is Officer and _game.alife.holding.asks(one):
		return false
	return not (one is Civilian and (_game.alife.partners.has(one) or _game.favors.is_roommate(one)))


func _mind_hi(one: Person, talk: Conversation) -> void:
	var id := one.id_of()
	_greets[id] += EVERY
	if _game.alife.greetings.waits_for_me(one) or talk and talk.with == one:
		_greets.erase(id)
		return
	if _greets[id] < TAKES or not may_say(one):
		if _greets[id] > HI_WAITS:
			_greets.erase(id)
		return
	var does := Regard.does(_game, one)
	has_met(one)
	if does == Regard.Does.IGNORES:
		return
	one.look_at_survivor()
	if does == Regard.Does.LOOKS_UP or _quiet > 0.0: # somebody has just said it for all of them
		_stops(one, LOOKS_UP_FOR)
		return
	_quiet = HI_BETWEEN
	_game.speech.say(CopTalk.theirs(_pick(WelcomeTalk.hi(one, _tone(one), name_for(one) != "")), one, _game).format({name = name_for(one)}), one)
	_stops(one, STOPS_FOR)


func _stops(one: Person, seconds: Vector2) -> void:
	if one is Civilian:
		_game.alife.greetings.stops_a_moment(one, seconds)


func owes(one: Person) -> bool:
	return _owes.has(one.id_of())


## What they say to it. From then on they have said it.
func first_words(one: Person) -> String:
	_owes.erase(one.id_of())
	_quiet = BETWEEN
	var called := name_for(one)
	var all := WelcomeTalk.lines(one, _tone(one), called != "")
	return CopTalk.theirs(_pick(all), one, _game).format({name = called})


## Not one of the last few.
func _pick(all: Array) -> String:
	var fresh := all.filter(func(line: String) -> bool: return not line in _said)
	var line: String = (fresh if fresh else all).pick_random()
	_said.append(line)
	if _said.size() > 8:
		_said.pop_front()
	return line


func _tone(one: Person) -> String:
	var likes := one.mind.opinions.of("player")
	return "bad" if likes <= Opinions.DISLIKES else ("good" if likes >= Opinions.LIKES or one.memory.get("saved", false) else "plain")


func may_say(one: Person) -> bool:
	if Conversation.current(_game) or _game.hail.step != Hail.Step.NOTHING or _game._dying or _game.is_seized() or _game.is_busy_elsewhere() or _game.survivor.is_hidden():
		return false
	var known: Dictionary = one.mind.senses.last_known("player")
	if known.is_empty() or not one.is_shown() or absf(known.x - one.x) > NEAR or Threat.in_view(_game) == Threat.Weapon.GUN:
		return false
	if one is Convert:
		return one.prompt() == "Talk" and not one.is_open()
	if one is Civilian and one.is_robbing_me():
		return false
	return _game.alife.social.has_time(one) and not _game.alife.is_hostile(one, _game.survivor) and not one.is_chatting() and not _game.speech.is_in_exchange(one) and (one is Folk or not one.is_in_danger())
