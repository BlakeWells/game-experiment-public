class_name FollowUp
extends RefCounted
## What somebody said aloud a while ago stands first when the survivor talks to them: "You said Jonah isn't human. How do you
## know?". Speech hands over every line that the survivor understood from somebody they could make out (`heard`), and here it
## is sorted by what it was about: "face" (somebody is no human), "death", "it" (they saw that thing), "sound", and what they
## need: "food", "water", "bandage". It stays in the memory of whoever said it, as `said_aloud`: {what, who, name, at}.
##
## They answer only what they know themselves: what they saw, what somebody told them, or that it is a guess. Whoever only looks
## like a person gets the same questions. All words are in FollowUpTalk.

## For so many game hours one can come back to it.
const KEEPS := 3.0
const NEEDS := ["food", "water", "bandage"]
## Words that say it, in small letters. "face" and "death" also need to be about somebody.
const SAYS := {
	"face": ["human", "a person", "one of them", "all along", "is a mimic", "doesn't sleep", "'s eyes", " any more", "who isn't", "isn't one!"],
	"death": ["dead", "died", "killed", "is gone", "lost", "too late", "body", "shot", "took", "found"],
	"it": ["i saw it", "that thing is", "that thing was", "i've seen it", "it was real", "it's on", "it moved so fast"],
	"sound": ["hear that", "that noise", "heard something", "heard movement", "about a noise"],
	"water": ["water", "to drink", "mouth is dry"],
	"food": ["to eat", "hungry", "food", "eaten", "one tin", "starving"],
	"bandage": ["bandage", "i'm hurt", "i'm bleeding", "this hurts"],
}


# --- hearing it ---------------------------------------------------------------------------------------------------------

## The survivor understood that line, and knows who said it.
static func heard(game: Game, one: Person, line: String) -> void:
	if one.mind == null:
		return
	var about := _about(game, one, line.to_lower())
	if about.is_empty():
		return
	var had: Dictionary = one.memory.get("said_aloud", {})
	if had and had.what in ["face", "death"] and not about.what in ["face", "death"] and game.traces.now() - had.at < KEEPS: # that they are hungry can wait
		return
	one.memory.said_aloud = about.merged({at = game.traces.now()})


static func _about(game: Game, one: Person, low: String) -> Dictionary:
	if _says(low, "face"):
		var whom := _whom(game, one, low)
		if whom:
			return {what = "face", who = whom[0], name = whom[1]}
	if _says(low, "death"):
		for it: Dictionary in one.mind.deaths.newest():
			if it.who != "player" and _names(DeathTalk._person(game, it.who), low):
				return {what = "death", who = it.who, name = ""}
	if _says(low, "it") and one.mind.senses.last_known(Mind.IT):
		return {what = "it", who = "", name = ""}
	if _says(low, "sound"):
		return {what = "sound", who = "", name = ""}
	if Requests.can_ask(one):
		for need: String in NEEDS:
			if _says(low, need) and (one is Convert or _needs(one as Civilian, need)):
				return {what = need, who = "", name = ""}
	return {}


static func _says(low: String, what: String) -> bool:
	return SAYS[what].any(func(part: String) -> bool: return part in low)


static func _needs(one: Civilian, what: String) -> bool:
	match what:
		"food": return one.a_meal() == ""
		"water": return one.kit.water == 0
	return one.needs.levels.health < Openers.WOUNDED and not one.kit.get("bandage", 0)


static func _names(who: Person, low: String) -> bool:
	if who == null:
		return false
	return [who.spoken_name(), who.called.get_slice(" ", who.called.get_slice_count(" ") - 1)].any(func(name: String) -> bool: return name.length() > 2 and RegEx.create_from_string("\\b%s\\b" % name.to_lower()).search(low) != null)


## Who is no human, by what they just said: [id, name], or []. Without a name it is the one they know of last.
static func _whom(game: Game, one: Person, low: String) -> Array:
	if one.mind.madness == "accuses" and one.mind.mad.get("whom", "") and one.mind.mad.name.to_lower() in low:
		return [one.mind.mad.whom, one.mind.mad.name]
	var last := ""
	for key: String in one.mind.found:
		if key.begins_with("face:"):
			var id := key.trim_prefix("face:")
			var who := DeathTalk._person(game, id)
			if _names(who, low):
				return [id, who.spoken_name()]
			if last == "" or one.mind.found[key] > one.mind.found["face:" + last]:
				last = id
	for who: Person in game.alife.people + game.converts.alive():
		if who != one and _names(who, low):
			return [who.id_of(), who.spoken_name()]
	return [last, ""] if last and ("who isn't" in low or "isn't one!" in low or "this face" in low) else []


# --- coming back to it --------------------------------------------------------------------------------------------------

## The whole tree of a conversation: what they came for first, then what they said aloud before, then everything else.
static func begins(game: Game, one: Person, tree: Dictionary) -> Dictionary:
	var why := game.alife.greetings.why_of(one)
	if why.get("what", "") == "face": # they are saying it right now
		var name := BoardTalk.name_of(game, why.about.who, one as Civilian)
		one.memory.said_aloud = {what = "face", who = why.about.who, name = "" if name == BoardTalk.SOMEBODY else Person.say_name(name), at = game.traces.now()}
	return Openers.begins(game, one, _with(game, one, tree, why.get("what", "")))


static func about(game: Game, one: Person) -> Dictionary:
	var it: Dictionary = one.memory.get("said_aloud", {})
	return it if it and game.traces.now() - it.at < KEEPS else {}


static func _with(game: Game, one: Person, tree: Dictionary, opener: String) -> Dictionary:
	var it := about(game, one)
	if tree.is_empty() or it.is_empty() or it.what == opener and opener != "face" or opener == "wound" and it.what == "bandage" or one is Civilian and one.is_robbing_me():
		return tree
	var back := Dialogue.new(tree, one)._start()
	var node: Dictionary = tree.nodes[back]
	if node.get("ends", false) or node.get("answers", []).size() < 3 or back in Openers.FIRST:
		return tree
	var all := FollowUpTalk.answers(game, one, it)
	if all.is_empty():
		return tree
	node = node.duplicate()
	var rest: Array = node.answers
	if it.what == "death": # the same under Ask would be one too many
		var same := DeathTalk.question(game, one.mind.deaths.of(it.who))
		rest = rest.filter(func(answer: Dictionary) -> bool: return answer.say != same)
	var is_story := func(answer: Dictionary) -> bool: return answer.get("topic", "") == Topic.ANSWER # what only looks like a person came with one of its own
	node.answers = rest.filter(is_story) + all.map(func(answer: Dictionary) -> Dictionary: return _once(answer, it, back)) + rest.filter(func(answer: Dictionary) -> bool: return not is_story.call(answer))
	return tree.merged({nodes = tree.nodes.merged({back: node}, true)}, true)


## Said once, and then everything else can still be said. It is back when they say it aloud again, and what belongs to a need
## in the next talk.
static func _once(answer: Dictionary, it: Dictionary, back: String) -> Dictionary:
	var does: Callable = answer.do
	return {once = Dialogue.NOW if it.what in NEEDS else "%s %s" % [answer.say, it.at]}.merged(answer, true).merged({topic = Topic.ANSWER,
		do = func() -> Dictionary:
			var got: Variant = does.call()
			return got if got is Dictionary else {says = got, answers_of = back}}, true)


# --- what they know -----------------------------------------------------------------------------------------------------

## "saw" with their own eyes, "told" by somebody, "yelled" in the hall, "mad" for whoever has lost their mind, or "" for a guess.
static func how_known(one: Person, id: String) -> String:
	if one.mind.madness == "accuses" and one.mind.mad.get("whom", "") == id:
		return "mad"
	if one.mind.found.has("saw:" + id):
		return "saw"
	if one.mind.knows_face(id):
		return "told"
	return "yelled" if one.mind.opinions.sum_of(id, "called_it") else ""


## Those of their own people who know it as well.
static func who_else(game: Game, one: Person, id: String) -> Array:
	var band := game.alife.band_of(one as Folk) if one is Folk else null
	return band.members.filter(func(other: Folk) -> bool: return other != one and other.is_out() and other.mind.knows_face(id)) if band else []


## The survivor will tell others. How sure that is goes by what whoever said it saw.
static func warns(game: Game, one: Person, it: Dictionary) -> void:
	var who := DeathTalk._person(game, it.who)
	var place: String = one.mind.senses.last_known(it.who).get("place", one.place)
	game.findings.is_told_of(it.who, it.name, who != null and KnownDeaths.is_woman(who) if not who is Convert else (who as Convert).is_woman(), game.building.floor_of(place), how_known(one, it.who) in ["saw", "told"], Names.shown(one))
