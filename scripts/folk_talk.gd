class_name FolkTalk
extends RefCounted
## What people of the map say in a conversation, face to face and through a door, and what two of them tell each other.
## The words that were written for one of them and what they really know come from Folk. See Dialogue for how a tree works.

## For whoever calls them at the wrong time, and for whoever they do not want to talk to.
const BUSY := ["Not now.", "Quiet. Not here.", "Go. Hide."]
const HAD_ENOUGH := ["Leave me alone.", "I have nothing to say to you."]

const ANSWERS := [
	{say = "I'm hurt. Can you help?", to = "", "if" = "can_treat_me", do = "treat_me"},
	{say = "Who are you?", to = "who", once = true},
	{say = "Have you seen that thing anywhere?", to = "news"},
	{say = "How do you stay alive in here?", to = "advice", once = true},
	{say = "Nothing. Take care."},
]

const FACE := {start = "hello", nodes = {
	"hello": {says = "{hello}", answers = ANSWERS},
	"who": {says = "{who}"},
	"news": {says = "{news}"},
	"advice": {says = "{advice}"},
	"treats": {says = "Sit down. I can close it up. The rest you have to sleep off.", ends = true},
}}

## With a closed door in between, and they do not know who is on the other side.
const DOOR := {start = [["has_met", "again"], ["", "hello"]], nodes = {
	"hello": {says = ["Who is there?", "Is that a person? Say something else.", "Quiet. Not so loud. Who is that?"], answers = [
		{say = "Somebody who lives here. Who are you?", to = "who", once = true},
		{say = "Have you seen that thing out there?", to = "news"},
		{say = "Is that thing gone?", to = "near"},
		{say = "Go away.", to = "away"},
	]},
	"again": {says = "{again}", answers = [
		{say = "Let me in.", to = "stays_shut", do = "let_in", "if" = "can_be_let_in"},
		{say = "Have you seen that thing out there?", to = "news"},
		{say = "Is that thing gone?", to = "near"},
		{say = "Go away.", to = "away"},
	]},
	"opens": {says = ["Quick. Come in, and shut it behind you.", "Hold on. All right. In, in, in."], ends = true, answers = []},
	"stays_shut": {says = ["No. I like you better out there.", "Not today. I don't open for anybody."]},
	"wary": {says = ["You sound like you. That thing would too. No.", "Voices can lie. I'm sorry. The door stays shut."]},
	"who": {says = "{who}"},
	"news": {says = "{news}"},
	"near": {says = "{near}"},
	"away": {says = ["Fine. Keep it shut, then.", "All right. All right. We were never here."], ends = true, answers = []},
}}

const HOW := {"saw": "I saw", "heard": "I heard", "found": "I found tracks of", "told": "Somebody told me about"}
const SCARED := ["Then we don't go there.", "God. Keep your voice down.", "I don't want to know. Yes. I do. Go on."]
const CALM := ["Good to know. We go round it.", "All right. Eyes open.", "Then it isn't here. That's something."]
const OF_PEOPLE := ["Friendly?", "Did they see you?", "Then we aren't the only ones."]
const SHRUGS := ["I didn't get close enough to ask.", "I don't know. I didn't wait.", "Hard to say these days."]


## In place of who: where the monster sleeps, see HiveNews.
const HIVE := "hive"
const HIVE_HOW := {"saw": "I saw the nest", "found": "I followed the blood there", "told": "Somebody told me"}
const SCARED_OF_HIVE := ["Then I stay off that floor.", "God. I was going to go there.", "So close? I won't go near it."]


static func when(hours: float) -> String:
	return "just now" if hours < 0.3 else ("a while ago" if hours < 4.0 else ("today" if hours < 12.0 else "yesterday"))


## What `one` knows and the other does not, or only from longer ago. To be asked before Mind.talk_with, which passes it on.
static func new_to(one: Soldier, other: Soldier) -> Array:
	var hive := [one.mind.hive.known.merged({who = HIVE})] if one.mind.hive.is_news_to(other.mind.hive) else []
	return hive + one.mind.news().filter(func(it: Dictionary) -> bool:
		if it.who == other.id_of() or other.mind.senses.has(it.who):
			return false
		var theirs := other.mind.senses.last_known(it.who)
		return theirs.is_empty() or it.at > theirs.at + 0.02)


static func told(game: Game, it: Dictionary, here: String) -> String:
	if it.who == HIVE:
		return "It sleeps on floor %d, %s. %s, %s." % [game.building.floor_of(it.place), HiveNews.room_words(it.place), HIVE_HOW.get(it.how, HIVE_HOW.told), when(game.traces.now() - it.at)]
	var floor_there := game.building.called_floor(it.place)
	var where := "on this floor" if floor_there == game.building.called_floor(here) else "on floor %d" % floor_there
	return "%s %s %s, %s." % [HOW.get(it.how, "I heard"), "that thing" if it.who == Mind.IT else "somebody", where, when(game.traces.now() - it.at)]


## A few lines between the two about the news, for Speech.exchange. Empty when there was none to put in words.
static func between(game: Game, one: Soldier, other: Soldier, news: Array) -> Array:
	if news.is_empty():
		return []
	var first: Dictionary = news[0]
	for it: Dictionary in news: # that one first
		if first.who == HIVE:
			break
		if it.who == Mind.IT:
			first = it
			break
	var side := ServiceTalk.side_of(other)
	var lines := [[one, ["Listen. ", "You should know this. ", "Come here a moment. "].pick_random() + told(game, first, one.place)]]
	if side:
		lines.append([other, ServiceTalk.HEARS[side]["it" if first.who in [Mind.IT, HIVE] else "people"].pick_random()])
	elif first.who == HIVE:
		lines.append([other, SCARED_OF_HIVE.pick_random()])
	elif first.who == Mind.IT:
		lines.append([other, (SCARED if other.mind.brave < 0.5 else CALM).pick_random()])
	else:
		lines.append([other, OF_PEOPLE.pick_random()])
		lines.append([one, SHRUGS.pick_random()])
	return lines
