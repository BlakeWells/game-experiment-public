class_name DeathTalk
extends RefCounted
## All words for how somebody died, face to face, over radio and intercom, and on the message board. What they know of it comes
## from KnownDeaths: whoever saw it says who did it, whoever did it says so, and whoever only found a body says that they guess.
## Nothing in here may blame the Mimic for what a person did.
##
## {who} died, {he}, {him} and {his} are that person, {killer} did it, {did} is how, {where} and {when} it happened, {me} is who speaks.

const DID := {"shot": "shot", "police": "shot", "executed": "shot", "stabbed": "stabbed", "axe": "killed", "mimic": "killed", "convert": "killed"}
## Their own deed, in uniform. Residents do not talk about theirs.
const MINE := ["I {did} {who} {where}, {when}."]
const MINE_HIDDEN := ["I don't want to talk about that.", "Don't ask me about that. Please."]
const SAW := {
	"people": ["{Killer} {did} {who} {where}, {when}. I saw it."],
	"it": ["That thing killed {who} {where}, {when}. I saw it.", "I saw that thing kill {who} {where}, {when}."],
	"convert": ["{Who} was killed {where}, {when}, by something that looked like a person. I saw it."],
}
const PLAIN := {
	"bled": "{Who} bled to death {where}, {when}.", "hunger": "{Who} starved {where}, {when}.", "thirst": "{Who} died of thirst {where}, {when}.",
	"shock": "{Who} died {where}, {when}. There's a live wire in the water.", "gas": "{Who} choked on the bad air {where}, {when}.", "fell": "{Who} fell to {his} death {where}, {when}.",
}
const AFTER := {"torn": " {He} had claw wounds.", "wounds": " {He} had been shot.", "cut": " {He} had been stabbed.", "burned": " {He} got into live water."}
const NEAR := {"shot": "Somebody shot {who} {where}, {when}. I didn't see who.", "": "{Who} died {where}, {when}. I was close by, but I didn't see what did it."}
const FOUND := "{Who} is dead, {where}. I only found the body."
const SIGNS := {
	"torn": "Torn open. I think it was that thing, but I wasn't there.", "wounds": "Bullet wounds. I don't know who fired.", "cut": "Stab wounds. I don't know who did it.",
	"burned": "Burns. I think it was the live wire.", "broken": "It looked like a fall.", "whole": "No wounds. I don't know what it was.", "": "I couldn't tell what it was.",
}
## Somebody else told them.
const TOLD := {
	"people": "They say {killer} {did} {who} {where}. I wasn't there.", "it": "They say that thing killed {who} {where}. I wasn't there.", "convert": "They say something that looked like a person killed {who} {where}. I wasn't there.",
	"bled": "They say {who} bled to death {where}.", "hunger": "They say {who} starved {where}.", "thirst": "They say {who} died of thirst {where}.", "shock": "They say {who} died in live water {where}.",
	"gas": "They say {who} choked on bad air {where}.", "fell": "They say {who} fell {where}.", "": "They say {who} is dead, {where}. Nobody could tell me what did it.",
}

## Why: from who did it, and from who saw it.
const WHY := {
	"gun": ["{He} had a gun in {his} hand.", "{He} had a gun in {his} hand."],
	"hid_gun": ["I searched {him}, and {he} had a gun on {him}.", "{He} was searched and had a gun on {him}."],
	"knife": ["I told {him} to drop the knife. {He} kept coming.", "{He} had a knife out and wouldn't drop it."],
	"nerves": ["I thought {he} was reaching for something. {He} wasn't.", "{He} had {his} hands up. There was no reason."],
	"blood": ["{He} failed the blood test.", "They said {he} failed the blood test."],
	"ran": ["{He} ran from the ID check.", "{He} ran from the ID check."],
	"outside": ["I had told {him} to stay inside.", "{He} had been told to stay inside."],
	"robbery": ["", "It was a robbery."],
	"": ["There was no time to think.", "I don't know what it was about."],
}

## To "Did that thing do it?".
const WAS_IT := {
	"it": "Yes. I saw it.", "convert": "Something that belongs to it. It looked like one of us.", "told": "That's what they say. I wasn't there.",
	"torn": "I think so. But I only saw the body.", "": "I don't know. I didn't see it happen.",
}

## Over the radio, whoever fired, and whoever saw one of its own kill. The lines for the Mimic itself are in Sightings.
const ON_AIR := {
	"military": {"mine": ["All stations, {me}. Shots fired {where}, that was me. One down. {why}"], "convert": ["All stations, {me}. We have a casualty {where}. It was a convert."]},
	"police": {"mine": ["All units, {me}. Shots fired {where}, that was me. One down. {why}", "{me} to all units. That was me shooting {where}. One dead. {why}"], "convert": ["All units, {me}. One dead {where}. It was one of those that look like us."]},
}
const STAYS_IN := [" Stay inside.", " Lock your doors."]

## What only looks like a person. It is asked the same, and its words come twice, as ever.
const CONVERTS := ["Dead. Is dead. I did not look. Did not look.", "It was loud. Then it was quiet. It was quiet."]

const ASKS := {"mine": "Why did you do that?", "": "Why?"}
const ASKS_POLICE := {"mine": "Talk me through it. Why did you shoot?", "": "Do you know why?"}


# --- what is known -------------------------------------------------------------------------------------------------------------

## All that goes into the brackets. `to_me`: they speak to the survivor.
static func _about(game: Game, one: Person, it: Dictionary, to_me := true) -> Dictionary:
	var she: bool = it.get("she", false)
	var who := name_of(game, one, it.who)
	if who == BoardTalk.SOMEBODY and it.how != "told":
		who = "a woman" if she else "a man"
	var killer := killer_of(game, one, it, to_me)
	var about := TeamworkTalk.person(who, she)
	about.merge({who = who, Who = _big(who), killer = killer, Killer = _big(killer), did = DID.get(it.cause, "killed"), where = BoardTalk.where(game, it.place), when = BoardTalk.when(game.board, it.at), me = ""})
	return about


static func _big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## In uniform they know all of their own by name.
static func name_of(game: Game, one: Person, id: String) -> String:
	var who := _person(game, id)
	if who and one.faction == who.faction and not KnownDeaths.is_resident(one):
		return who.spoken_name() if who is Folk else who.surname()
	if who == null:
		return BoardTalk.SOMEBODY
	if one is Civilian:
		var called := BoardTalk.name_of(game, id, one)
		return called if called == BoardTalk.SOMEBODY else who.spoken_name()
	return who.spoken_name() if one.mind.opinions.has_any(id) else BoardTalk.SOMEBODY


static func _person(game: Game, id: String) -> Person:
	var who := game.alife.who_is(id) as Person if id else null
	return who if who else (game.alife.person(id) if id else null)


static func killer_of(game: Game, one: Person, it: Dictionary, to_me := true) -> String:
	if it.by == one.id_of():
		return "I"
	match it.side:
		"me": return "you" if to_me else BoardTalk.name_of(game, "player")
		"it": return "that thing"
		"convert": return "something that looked like a person"
	if it.called and (_is_of(one, it.side) or one.mind.opinions.has_any(it.by) or name_of(game, one, it.by) != BoardTalk.SOMEBODY):
		return it.called
	return {"police": "a cop", "army": "a soldier", "robber": "a robber"}.get(it.side, "somebody who lives here")


static func _is_of(one: Person, side: String) -> bool:
	return side == "police" and one is Officer or side == "army" and one is Soldier and not one is Folk


static func _kind(it: Dictionary) -> String:
	return it.side if KnownDeaths.is_its(it) else ("people" if KnownDeaths.is_by_people(it) and it.side else "")


# --- in words ------------------------------------------------------------------------------------------------------------------

## The whole of it, as they know it. `with_why`: and the reason, if a person did it.
static func tells(game: Game, one: Person, it: Dictionary, with_why := true, to_me := true) -> String:
	var kind := _kind(it)
	var line := ""
	match it.how:
		"did":
			if KnownDeaths.is_resident(one):
				return MINE_HIDDEN.pick_random()
			line = MINE.pick_random()
		"saw": line = SAW[kind].pick_random() if kind else PLAIN[it.cause] + AFTER.get(it.after, "")
		"near": line = NEAR.get(it.cause, NEAR[""])
		"found": line = FOUND + " " + SIGNS.get(it.cause, SIGNS[""])
		_: line = TOLD[kind if kind else it.cause if TOLD.has(it.cause) else ""]
	if with_why and kind == "people":
		line += " " + why(it, to_me and not it.side == "me")
	return line.format(_about(game, one, it, to_me)).strip_edges()


## In the words of who did it, or of somebody else. Whoever was only told does not make up a reason.
static func why(it: Dictionary, to_me := true) -> String:
	if it.side == "me":
		return "You tell me." if to_me else ""
	if it.how == "told" and it.why == "":
		return ""
	return WHY.get(it.why, WHY[""])[0 if it.how == "did" else 1]


## To "Did that thing do it?".
static func was_it(game: Game, one: Person, it: Dictionary) -> String:
	if KnownDeaths.is_its(it):
		return WAS_IT.told if it.how == "told" else WAS_IT[it.side]
	if it.cause == "torn":
		return WAS_IT.torn
	if it.cause == "" or it.cause == "whole":
		return WAS_IT[""]
	return ("No. %s %s" % [MINE_HIDDEN[0] if it.how == "did" and KnownDeaths.is_resident(one) else short(game, one, it), why(it).format(_about(game, one, it)) if _kind(it) == "people" and it.why else ""]).strip_edges()


## How one of theirs died, in one more sentence behind the news of it, or "".
static func short(game: Game, one: Person, it: Dictionary) -> String:
	if it.is_empty():
		return ""
	var kind := _kind(it)
	var line := ""
	if it.how == "did":
		line = "I shot {him}." if it.cause in KnownDeaths.SHOTS else "I did it."
	elif kind == "people":
		line = "{Killer} {did} {him}."
	elif kind:
		line = "That thing killed {him}." if kind == "it" else "Something that looked like a person killed {him}."
	elif it.how == "found" and SIGNS.has(it.cause):
		line = SIGNS[it.cause]
	elif it.cause in KnownDeaths.PLAIN:
		line = {"bled": "{He} bled to death.", "hunger": "{He} starved.", "thirst": "{He} died of thirst.", "shock": "It was live water.", "gas": "It was the bad air.", "fell": "{He} fell."}[it.cause]
	elif it.cause == "shot":
		line = "Somebody shot {him}. I didn't see who."
	return line.format(_about(game, one, it))


## What the survivor can say to the news, for Openers and for the question in the talk box.
static func answers(game: Game, one: Person, it: Dictionary, has_tag := false) -> Array:
	var good := Openers._likes(one, "chat")
	var all := [Openers._to("I'm sorry.", "Everybody is. Just be careful. Please.", Openers._likes(one, "relief")).merged({police = "I'm sorry you had to see that."})]
	if it.get("how", "") == "did":
		all = [Openers._to(ASKS.mine, why(it).format(_about(game, one, it)), good).merged({police = ASKS_POLICE.mine}), Openers._to("That was a person.", "I know what it was. I have to live with that.").merged({police = "That goes in a report. All of it."})]
	elif _kind(it) == "people":
		var words := why(it).format(_about(game, one, it))
		all.append(Openers._to(ASKS[""], words if words else "Nobody told me why.", good).merged({police = ASKS_POLICE[""]}))
	else:
		all.append(Openers._to("Did that thing do it?", was_it(game, one, it), good).merged({police = "What killed {him}? Did you see it?".format(_about(game, one, it))}))
	all.append(Openers._to("Where is the body now?", "Where it happened. I couldn't carry anybody." if has_tag else "It was still there when I left.").merged({police = "Is the body still there?"}))
	return all


# --- over the air, and on the board ----------------------------------------------------------------------------------------------

## For Sightings: `lines` are those for the Mimic itself.
static func on_air(game: Game, one: Person, it: Dictionary, me: String, lines: Array) -> String:
	var known: Dictionary = it.death
	var with := _about(game, one, known, false).merged({me = me}, true)
	if me == "": # a resident, into the intercom
		return (lines.pick_random() as String).format(with) if _kind(known) == "it" and known.how != "told" else tells(game, one, known, true, false) + STAYS_IN.pick_random()
	if known.how == "did" or known.side == "convert":
		var words: Array = ON_AIR["military" if one is not Folk else "police"]["mine" if known.how == "did" else "convert"]
		return (words.pick_random() as String).format(with.merged({why = why(known).format(with)}))
	return (lines.pick_random() as String).format(with)


# --- the question ---------------------------------------------------------------------------------------------------------------

## Hours for which I can ask about it.
const ASKS_FOR := 24.0

## The death that is on everybody's mind there: on this floor, not long ago, and they know of it. {} for none.
static func to_ask(game: Game, one: Person) -> Dictionary:
	for it: Dictionary in one.mind.deaths.newest():
		if game.traces.now() - it.at < ASKS_FOR and game.building.floor_of(it.place) == game.building.floor_of(one.place) and it.who != "player":
			return it
	return {}


static func question(game: Game, it: Dictionary) -> String:
	var who := _person(game, it.who)
	if who and Names.knows(who):
		return "What happened to %s?" % who.spoken_name()
	return "What happened to that %s?" % ("woman" if it.get("she", false) else "man")


## What their answer goes by: they are asked again only when they know more of it.
static func key(it: Dictionary) -> String:
	return "death %s %s %s" % [it.who, it.get("how", ""), it.get("by", "")]


static func talk_of(game: Game, one: Person, tree: Dictionary) -> Dictionary:
	if one.mind == null or tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	var it := to_ask(game, one)
	if it.is_empty():
		return tree
	return Topic.new(tree, "deaths", "", [
		{say = question(game, it), topic = "Ask", once = key(it), do = func() -> Dictionary: return Topic.reply("deaths", func(who: Person) -> Array: return [CONVERTS.pick_random() if who is Convert else tells(game, who, it)], one)},
	], true).tree
