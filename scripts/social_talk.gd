class_name SocialTalk
extends RefCounted
## The words for two people who stand and talk while nothing happens: about hunger, the dead, what they have learned, their
## work from before and each other. Which kind of talk it is comes from Social. What they say has to be true for whoever
## says it, so every topic asks first whether it fits. With somebody in uniform they talk about other things, see ServiceTalk.
##
## A topic is [when it fits, what the first one says, what the other one answers, and what the first one says to that].
## The last two may be missing. {work}, {dead}, {home}, {learned} and {name} are filled in.

const CHAT := [
	["hungry", ["I dream of bread now. Every night.", "Have you eaten today?", "I counted my tins again. It doesn't get more."], ["Don't talk about food.", "Half a tin. I made it last.", "I stopped counting."], []],
	["thirsty", ["Is your tap still running?", "I boil what comes out of the pipes. It's brown."], ["I fill everything that holds water.", "Brown is better than nothing."], []],
	["dark", ["I can't get used to it being this dark.", "Did your lights go too?"], ["Your eyes adjust. The rest of you doesn't.", "I leave the switch on. Then I'll know."], []],
	["works", ["I used to be a {work}. Feels like a year ago.", "Nobody needs a {work} any more."], ["It was last week.", "Somebody will. After this.", "What did you like about it?"], []],
	["learned", ["You know what I found out? {learned}", "Keep this in mind. {learned}"], ["Who told you that?", "I hoped that wasn't true.", "Good. That's something."], ["I saw it myself.", "Just remember it."]],
	["army", ["Did you see the soldiers?", "There's Navy in the building. I heard the helicopter."], ["They won't take everybody.", "I'll believe it when I'm on the ship."], []],
	["home", ["I put the wardrobe against my door.", "Every night I check the lock three times."], ["Does it hold?", "I do four."], ["So far."]],
	["", ["Still here, then.", "I thought I was the only one up.", "You hear the pipes at night too?"], ["Still here.", "I don't sleep either.", "I hope it's the pipes."], []],
	["", ["What day is it?", "My watch stopped."], ["Does it matter?", "Another one we got through."], []],
	["", ["It's quiet today.", "I don't like it when it's this quiet."], ["Don't say that.", "Quiet is good. Quiet is fine."], []],
]
const DEEP := [
	["dead", ["I saw somebody die. I can't get it out of my head.", "There was a body. I just walked past. What does that make me?"], ["It makes you alive.", "I know. I see mine when I close my eyes.", "You couldn't have helped."], ["Maybe.", "Thank you for saying that."]],
	["shaken", ["I hear it even when it isn't there.", "I sat in the bathtub for an hour and couldn't move."], ["Next time, knock on my wall. I'll knock back.", "Breathe. It isn't here now."], ["All right. All right."]],
	["afraid", ["I'm scared to go home. Something happened there.", "I don't sleep in the bedroom any more."], ["Then don't go back alone.", "I sleep in the kitchen. Back to the wall."], []],
	["works", ["I was a {work} for years and never knew my neighbors.", "All that time as a {work}. I should have called my sister more."], ["We know each other now.", "She knows. They always know."], []],
	["", ["Do you think anybody is coming?", "What do you do if nobody comes?"], ["I stopped waiting. I just do the next thing.", "Then we live here. People have lived in worse."], ["The next thing. All right."]],
	["", ["Who did you lose?", "Is there anybody out there for you?"], ["My brother. He was on the bridge.", "I don't know. The phone just rang.", "Ask me something else."], ["I'm sorry."]],
]
const KIND := [
	["", ["I'm glad you're still here.", "You look better than yesterday.", "You keep your head. I noticed that.", "If you need something, knock. I mean it."], ["Thank you. I needed that.", "You too.", "Don't make me cry. It's loud."], []],
]
const SLIGHT := [
	["hungry", ["You look well fed.", "Somebody on this floor eats at night. Just saying."], ["What is that supposed to mean?", "Watch it."], []],
	["", ["You again.", "You walk like an elephant.", "Could you stand somewhere else?", "I liked it better when this floor was empty."], ["Charming.", "Then don't listen.", "Go home, then."], []],
]
const INSULT := [
	["dead", ["Better you had been the one lying there.", "People like you get others killed."], ["Say that again.", "Get away from me."], []],
	["", ["You're the reason it finds us.", "You're useless. You were useless before this.", "If it comes, I'll run, and you'll be slower."], ["Go to hell.", "I'll remember that.", "Then keep away from me!"], []],
]
const ALL := {"chat": CHAT, "deep": DEEP, "kind": KIND, "slight": SLIGHT, "insult": INSULT}

## About somebody else. "%s" is the whole sentence, such as "The one from 2503 gave me food."
const TELLS := ["Did you hear? %s", "You should know. %s", "Listen. %s"]
const GOOD := ["Really? I'll remember that.", "Then there's still one decent person here.", "Good to know."]
const BAD := ["I'll keep my door shut.", "God. I would never have thought that.", "Then stay away from them."]
const FOES := ["Good.", "Had it coming."]
const DOUBTS := ["I don't believe a word you say.", "You say a lot of things."]

## To the player. "%s" is where it is.
const WARNS := ["Wait. It's %s. Don't make a sound.", "Hey. Careful. That thing is %s.", "Psst. It's %s. I'm not joking."]
## How are you? By the kind of answer.
const ASKED := {
	"chat": ["{topic}", "Still here. That's all I can say.", "Ask me tomorrow."],
	"deep": ["{deep}"],
	"kind": ["Better, now that somebody asks. And you?", "Nobody has asked me that in a week. Thank you."],
	"slight": ["How do I look?", "Do you want something, or are you just making noise?"],
	"insult": ["Worse, since you're here.", "Leave me alone with your questions."],
}


## Lines for Speech.exchange, from topics that are true for whoever begins.
static func between(game: Game, one: Soldier, other: Soldier, kind: String) -> Array:
	var in_uniform := ServiceTalk.between(game, one, other, kind)
	if in_uniform or one is not Folk or other is not Folk:
		return in_uniform
	var topic := topic_for(game, one, other, kind)
	var lines := [[one, fill(topic[1].pick_random(), one, other)]]
	if topic[2]:
		lines.append([other, fill(topic[2].pick_random(), other, one)])
	if topic[3]:
		lines.append([one, fill(topic[3].pick_random(), one, other)])
	return lines


## Something that moves them comes before small talk.
static func topic_for(game: Game, one: Soldier, other: Soldier, kind: String) -> Array:
	var fits: Array = ALL[kind].filter(func(topic: Array) -> bool: return holds(game, one, other, topic[0]))
	var moved := fits.filter(func(topic: Array) -> bool: return topic[0] != "")
	return (moved if moved and randf() < 0.7 else fits).pick_random()


static func holds(game: Game, one: Soldier, other: Soldier, what: String) -> bool:
	match what:
		"hungry": return one.needs.levels.food < 0.55
		"thirsty": return one.needs.levels.water < 0.55 or not game.water_works
		"dark": return game.squad.is_dark(one.place)
		"works": return one is Folk and one.data.work != "" and _job(one) != ""
		"learned": return _new_lesson(one, other) != ""
		"army": return _knows_soldiers(game, one) and other is Folk
		"home": return one is Civilian and one.living() != null and one.living().band.home != ""
		"dead": return one.mind.found.keys().any(func(key: String) -> bool: return key.begins_with("body ")) or one.mind.latest.get("what", "") == "death"
		"shaken": return one.needs.levels.sanity < 0.6 or one.mind.senses.last_known(Mind.IT).get("how", "") == "saw"
		"afraid": return one is Civilian and one.living() != null and one.mind.fears(one.living().home_path()) > 0.25
	return true


static func _knows_soldiers(game: Game, one: Soldier) -> bool:
	return game.squad.everybody().any(func(man: Soldier) -> bool: return not one.mind.senses.last_known(man.id_of()).is_empty())


## Their work from before in the middle of a sentence, or "" when what the list says about them is no job.
const NO_JOBS := ["Retired", "Out", "Something", "Streams", "Teaches", "Works", "Died", "No", "Let", "Army"]


static func _job(one: Soldier) -> String:
	var work: String = one.data.work
	work = work.get_slice(",", 0)
	if work == "" or work.get_slice(" ", 0) in NO_JOBS:
		return ""
	return work if work.left(2) == work.left(2).to_upper() else work.left(1).to_lower() + work.substr(1) # a CFO stays one


static func _new_lesson(one: Soldier, other: Soldier) -> String:
	for what: String in Mind.LESSONS:
		if one.mind.knows_that(what) and (other == null or other is Folk):
			return Mind.LESSONS[what]
	return ""


static func fill(line: String, one: Soldier, other: Soldier) -> String:
	var said := line.format({work = _job(one) if one is Folk else "", learned = _new_lesson(one, other), name = other.spoken_name() if other else ""})
	for vowel in ["a", "e", "i", "o", "u"]:
		said = said.replace(" a " + vowel, " an " + vowel)
	return said


static func gossip(social: Social, one: Soldier, other: Soldier, news: Dictionary, believed: bool) -> Array:
	var bad: bool = news.worth < 0.0
	var says: String = TELLS.pick_random() % about(social, one, news)
	if not believed:
		return [[one, says], [other, DOUBTS.pick_random() if ServiceTalk.side_of(other) == "" else ServiceTalk.HEARS[ServiceTalk.side_of(other)].bad[-1]]]
	var side := ServiceTalk.side_of(other)
	if side:
		return [[one, says], [other, ServiceTalk.HEARS[side]["bad" if bad else "good"].pick_random()]]
	var foe: bool = not bad and news.what in ["shot", "killed", "robbed"]
	return [[one, says], [other, (FOES if foe else (BAD if bad else GOOD)).pick_random()]]


## "The one from 2503 gave me food."
static func about(social: Social, one: Soldier, news: Dictionary) -> String:
	var to: String = "me" if news.how == "me" else social.name_of(news.to)
	var words: String = social.name_of(news.who) + " " + (Opinions.KINDS[news.what].third as String).format({to = to})
	return words.left(1).to_upper() + words.substr(1) + ("." if news.how != "told" else ". That's what they say.")


static func where(game: Game, known: Dictionary, here: String) -> String:
	if known.place == here:
		return "right here in this hall" if game.building.is_hall(here) else "in here"
	var number := game.building.called_floor(known.place)
	return "on this floor" if number == game.building.called_floor(here) else "on floor %d" % number


## What they answer when the player asks how they are.
static func asked(game: Game, one: Soldier, kind: String) -> String:
	var line: String = ASKED[kind].pick_random()
	if line == "{topic}":
		return fill(topic_for(game, one, null, "chat")[1].pick_random(), one, null)
	if line == "{deep}":
		return fill(topic_for(game, one, null, "deep")[1].pick_random(), one, null)
	return line


# --- the soldiers among themselves ---------------------------------------------------------------------------------------------------

## What they say to each other about the player. Rynn or Wells begins, in the form that SmallTalk uses. Empty while they
## have nothing to say about them.
static func of_soldiers(game: Game) -> Array:
	var value := game.alife.social.name_with("military")
	var room := Manifest.HOME
	if value >= Social.WARM:
		return [[["conner", "%s checks out." % room], ["james", "So far. Keep the good ones alive."]], [["james", "If %s needs a ration, hand one over." % room], ["conner", "Roger, Doc."]]]
	if value <= Social.COLD:
		return [[["conner", "I don't trust %s." % room], ["james", "Neither do I. Eyes on the hands."]], [["james", "Reports on %s. None of them good." % room], ["conner", "One wrong move and I drop them."]]]
	return []
