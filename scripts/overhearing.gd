class_name Overhearing
extends RefCounted
## What others hear of a talk between the survivor and somebody (`game.alife.overhears`). Every line of it goes by the ears of
## whoever is near: as loud as it was said, and only as far as words can still be made out. They keep what it was about
## (`mind.overheard`), may say something to it at once, and may bring it up when they stop the survivor later, see Openers.
## Where somebody saw the Mimic is news for everybody who hears it said. What it is about is found out from the words.

## So much of a voice has to be left at their ears.
const CLEAR := 0.22
const KEEPS := 5
## Game hours: how long they remember it, and how old it has to be before they bring it up.
const FORGETS := 48.0
const BRINGS_UP_AFTER := 0.5
## One of them says something to it: how likely, how near, and seconds until then. Once in a talk, and in so many game hours.
const CHIMES := 0.6
const CHIMES_WITHIN := 330.0
const CHIMES_IN := 1.6
const CHIMES_AGAIN := 0.5
const TOLD_SURE := 0.6

## The most telling first.
const ABOUT := {
	"it": ["that thing", "the mimic", "mimics", "the monster", "screamed", "in the walls", "in the vents", "in the vent"],
	"out": ["way out", "helicopter", "the roof", "get out of here", "evacuat", "flare"],
	"food": ["food", "to eat", "hungry", "ration", "a meal"],
	"water": ["water", "to drink", "thirsty"],
	"hurt": ["bandage", "bleeding", "wound", "blood"],
	"home": ["i live in", "which flat", "where do you live", "you stay"],
}
const RESIDENTS := {
	"it": ["Don't say that so loud. It hears us.", "Where was it? Did you say where?", "I knew it. I knew I heard something."],
	"out": ["Did somebody say there's a way out?", "Take me with you if you go. I mean it."],
	"food": ["If there's food, I'm hungry too.", "Not so loud about food. Not in the hall."],
	"water": ["There's water? Where?", "Mine is nearly gone too."],
	"hurt": ["Blood? Who's bleeding?", "Keep that covered. It smells it."],
	"home": ["Don't say where you live. Not out loud.", "Careful what you tell people about your door."],
}
const UNIFORM := {
	"it": ["Say again, where was that?", "Keep that down. It may be listening."],
	"out": ["Nobody goes to the roof alone. Clear?", "One thing at a time. Nobody's leaving yet."],
	"food": ["Don't talk about food in the hall. People hear that."],
	"water": ["Boil it if you're not sure."],
	"hurt": ["If anybody's bleeding, get it closed."],
	"home": ["Don't give out room numbers. Ever."],
}

var _game: Game
var _talk: Conversation
var _has_chimed := false
var _next_chime := 0.0
## Who is about to say something: {who, line, in}.
var _soon := {}


func _init(game: Game) -> void:
	_game = game


## Everybody but `whom` whose ears can make the words out. `loud` as for Alife.noise.
func who_hears(place: String, x: float, loud: float, whom: Person = null) -> Array:
	var all := []
	for one: Soldier in _game.alife.everybody():
		if one == whom or one.mind == null or not one.is_awake() or not one.is_out() or one.is_in_fight():
			continue
		var got: Array = one.mind.senses.hears(place, x, loud) if one is Folk else _game.squad.senses.hears(one, place, x, loud)
		if got and got[0] >= CLEAR:
			all.append(one)
	return all


# --- every line ---------------------------------------------------------------------------------------------------------

## The survivor says it, across from somebody.
func mine(whom: Person, line: String) -> void:
	if whom and not _game.is_between_places():
		_hear(whom, line, _game.level.scene_file_path, _game.survivor.world_x, Voice.NOISE[Loudness.Kind.NORMAL])


## They say it. `kind` is how loud, see Voice.
func theirs(whom: Person, line: String, kind: int) -> void:
	if whom == null or not whom.is_out():
		return
	for one: Soldier in _hear(whom, line, whom.place, whom.x, Voice.NOISE[kind]):
		if "that thing" in line and " floor" in line and whom.mind and whom is not Convert and not (whom is Civilian and whom.lies_to_me()):
			_learns_where(one, whom)
	if "that thing" in line and " floor" in line and whom.mind and whom.mind.senses.last_known(Mind.IT): # nobody else has to tell the survivor
		_game.alife.greetings.told["it:%d" % _game.building.floor_of(whom.mind.senses.last_known(Mind.IT).place)] = _game.traces.now() + Openers.WARNS


## They name flats that are searched already: whoever can make it out does not have to look there any more.
func places(whom: Person, line: String, kind: int) -> void:
	var named := Searched.named_in(line)
	if named.is_empty():
		return
	for one: Soldier in who_hears(whom.place, whom.x, Voice.NOISE[kind], whom):
		for path: String in named:
			one.mind.searched.hears(path, whom.id_of())


func _hear(whom: Person, line: String, place: String, x: float, loud: float) -> Array:
	var talk := Conversation.current(_game)
	if talk != _talk:
		_talk = talk
		_has_chimed = false
	var all := who_hears(place, x, loud, whom)
	var about := about_of(line)
	if about == "":
		return all
	for one: Soldier in all:
		_keep(one, whom, about)
	_chime(whom, about, all)
	return all


static func about_of(line: String) -> String:
	var words := line.to_lower().replace("blood test", "test").replace("blood sample", "test")
	for about: String in ABOUT:
		if ABOUT[about].any(func(part: String) -> bool: return part in words):
			return about
	return ""


func _keep(one: Soldier, whom: Person, about: String) -> void:
	var all: Array = one.mind.overheard
	var now := _game.traces.now()
	for old: Dictionary in all:
		if old.id == whom.id_of() and old.about == about:
			old.at = now
			return
	all.append({id = whom.id_of(), name = _called_by(one, whom), about = about, at = now, asked = false})
	if all.size() > KEEPS:
		all.pop_front()


## Who that was, as far as they know it.
func _called_by(one: Person, whom: Person) -> String:
	if whom is Officer:
		return "that cop" if one is not Officer else whom.spoken_name()
	if whom is not Folk and whom is not Convert:
		return "that soldier" if one is Folk else whom.surname()
	return whom.spoken_name() if whom is Folk and one.mind.opinions.has_any(whom.id_of()) else "somebody"


func _learns_where(one: Soldier, whom: Person) -> void:
	var it := whom.mind.senses.last_known(Mind.IT)
	var knew := one.mind.senses.last_known(Mind.IT)
	if it.is_empty() or one.mind.senses.has(Mind.IT) or knew and knew.at >= it.at:
		return
	one.mind.senses.be_told(Mind.IT, it.place, it.x, TOLD_SURE)
	one.mind.senses.knows[Mind.IT].at = it.at # it is as old as it was


# --- saying something to it ---------------------------------------------------------------------------------------------

func _chime(whom: Person, about: String, all: Array) -> void:
	if _has_chimed or _soon or _game.traces.now() < _next_chime:
		return
	var near := (all + _game.converts.alive().filter(func(one: Convert) -> bool: return not one.is_open() and one != whom)).filter(func(one: Person) -> bool: # they would be the only ones who never say anything
		return one.is_shown() and absf(one.x - _game.survivor.world_x) < CHIMES_WITHIN and not one.is_talking() and not one.is_chatting() and (one is not Folk or one is Convert or one.mind.senses.has("player") and one.mind.opinions.of("player") > Opinions.DISLIKES and not _game.speech.is_in_exchange(one)))
	if near.is_empty():
		return
	_has_chimed = true
	if randf() > CHIMES:
		return
	var who: Person = near.pick_random()
	_next_chime = _game.traces.now() + CHIMES_AGAIN
	_soon = {who = who, line = (UNIFORM if who is Officer or who is Soldier and who is not Folk else RESIDENTS)[about].pick_random(), "in" = CHIMES_IN}


func run(delta: float) -> void:
	if _soon.is_empty():
		return
	_soon["in"] -= delta
	if _soon["in"] > 0.0:
		return
	var who: Variant = _soon.who
	var line: String = _soon.line
	_soon = {}
	if is_instance_valid(who) and who.is_shown() and not who.is_talking() and (who is Convert or who.is_awake() and not who.is_in_fight()):
		_game.speech.say(line, who)


# --- bringing it up -----------------------------------------------------------------------------------------------------

## What they would ask the survivor about, or {}.
func to_bring_up(one: Person) -> Dictionary:
	if one.mind == null:
		return {}
	var now := _game.traces.now()
	one.mind.overheard = one.mind.overheard.filter(func(it: Dictionary) -> bool: return now - it.at < FORGETS)
	for it: Dictionary in one.mind.overheard:
		if not it.asked and now - it.at >= BRINGS_UP_AFTER and it.id != one.id_of():
			return it
	return {}


func opener(one: Person, it: Dictionary) -> Dictionary:
	it.asked = true
	var good := Openers._likes(one, "chat")
	var secret := Openers._to("That talk was private.", "Then don't say it where everybody hears it." if one is not Civilian or one is Officer else "Fine. Then talk lower next time.")
	match it.about:
		"it":
			return {says = "I heard you talk to %s about that thing. Is it close?" % it.name, answers = [
				Openers._to("Not that I know.", "Good. Tell me if that changes.", good), Openers._to("Closer than I like.", "Then we both keep quiet from now on.", good), secret]}
		"out":
			return {says = "You and %s talked about getting out of here. Do you know a way?" % it.name, answers = [
				Openers._to("There may be a helicopter on the roof.", "The roof. All right. I'll keep that in mind.", func() -> void:
					good.call()
					one.mind.hears_of("evacuation", 0.4, "told", "player")),
				Openers._to("Not yet.", "Not yet. I like the yet."), secret]}
		"food", "water":
			return {says = "You talked to %s about %s. Is there any left somewhere?" % [it.name, it.about], answers = [
				Openers._to("I'm still looking.", "Everybody is. Good luck.", good), Openers._to("Not for everybody.", "No. There never is."), secret]}
		"hurt":
			return {says = "I heard something about blood, from you and %s. Is somebody hurt?" % it.name, answers = [
				Openers._to("It's taken care of.", "Good. That thing smells it through doors.", good), Openers._to("I need bandages.", "Look in the bathrooms. That's where people keep them.", good), secret]}
	return {says = "I heard you and %s talk about where people live. Be careful with that." % it.name, answers = [
		Openers._to("You're right.", "I am. I wish I wasn't.", good), secret]}
