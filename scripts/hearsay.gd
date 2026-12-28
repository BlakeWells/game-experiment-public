class_name Hearsay
extends RefCounted
## "Did you hear anything nearby?" The survivor can ask that of everybody they talk to (`game.hearsay`). The answer is only what
## that person's own ears picked up: what it sounded like, from where, and how long ago. It is written down in `mind.heard` when
## the noise is made, see Alife.noise, and never looked up anywhere else. All words are in HearsayTalk.
##
## Whoever dislikes the survivor keeps it to themselves, and some of them say the opposite. What only looks like a person says
## what suits it, and has the same question in its list.

## What a sound can be told apart as. How much each is worth telling, against the others.
const WORTH := {"screech": 5.0, "shots": 4.5, "tears": 4.0, "weld": 4.0, "yells": 3.0, "bang": 3.0, "cans": 3.0, "knock": 2.5, "voice": 2.0, "call": 2.0, "door": 1.2, "noise": 1.0, "steps": 1.0}
## Its steps, for whoever knows them.
const ITS := 5.0
## So much less it is worth with every hour.
const FADES := 0.5
const FORGETS := 10.0
const KEEPS := 10
## The same again within so many hours is one sound that goes on.
const GOES_ON := 0.3
## This loud a voice is yelling, and anything else a bang.
const YELLS := 0.7
const BANGS := 0.75
## The survivor who has just walked up made those noises, and whoever sees them stand there knows that. For so many hours.
const THAT_WAS_YOU := 0.12
## A lie stays the same for so many hours.
const STICKS_TO_IT := 2.0

var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- hearing -----------------------------------------------------------------------------------------------------------

## What kind of sound that was, when nobody said so.
static func kind_of(loud: float, by: Object, shot: bool, what: String) -> String:
	if shot:
		return "shots"
	if what == "voice":
		return "yells" if loud >= YELLS else "voice"
	if what:
		return what
	if by is Mimic:
		return "screech" if loud >= Alife.SCREECH else "steps"
	return "bang" if loud >= BANGS else "noise"


## Somebody has heard it. `is_it` when they could tell that it was the monster, `mine` when the survivor made it.
func remember(one: Person, what: String, place: String, x: float, is_it := false, mine := false) -> void:
	var now := _game.traces.now()
	var heard: Array = one.mind.heard
	for old: Dictionary in heard:
		if old.what == what and old.place == place and old.is_it == is_it and old.mine == mine and now - old.at < GOES_ON:
			old.x = x
			old.at = now
			old.n += 1
			return
	heard.append({what = what, place = place, x = x, at = now, is_it = is_it, mine = mine, n = 1})
	if heard.size() > KEEPS:
		heard.erase(_ranked(one)[-1])


## What they still remember, the most telling first.
func _ranked(one: Person) -> Array:
	var now := _game.traces.now()
	one.mind.heard = one.mind.heard.filter(func(it: Dictionary) -> bool: return now - it.at < FORGETS)
	var all: Array = one.mind.heard.duplicate()
	var worth := func(it: Dictionary) -> float: return (ITS if it.is_it else WORTH.get(it.what, 1.0)) - (now - it.at) * FADES
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth.call(a) > worth.call(b))
	return all


## Nobody would tell the survivor about their own steps. From longer ago they were somebody's.
func _is_the_survivor(it: Dictionary) -> bool:
	return it.mine and _game.traces.now() - it.at < THAT_WAS_YOU


# --- asking ------------------------------------------------------------------------------------------------------------

## The tree of a conversation with the question in it, behind "Have you seen that thing anywhere?" or else before the way out.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if one.mind == null or tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	var ways: Array = [tree.start] if tree.start is String else tree.start.map(func(way: Array) -> String: return way[1])
	var all: Dictionary = tree.nodes.duplicate()
	var reply := {}
	for id: String in ways:
		var node: Dictionary = all[id]
		var answers: Array = node.get("answers", []).duplicate()
		if node.get("ends", false) or answers.size() < 3:
			continue
		var at := answers.size() - 1
		for i in answers.size():
			if answers[i].get("to") == "news":
				at = i + 1
		answers.insert(at, {say = HearsayTalk.ASKS, to = "hearsay", do = func() -> void: reply.says = answer(one)})
		node = node.duplicate()
		node.answers = answers
		all[id] = node
	reply.says = "..."
	all.hearsay = reply
	return tree.merged({nodes = all}, true)


func answer(one: Person) -> String:
	var hour := int(_game.traces.now() / STICKS_TO_IT)
	var dice := absi(hash([one.id_of(), hour]))
	if one is Convert:
		return HearsayTalk.pick(HearsayTalk.TURNED if one is TurnedSoldier else HearsayTalk.CONVERTS, dice)
	var all := _ranked(one).filter(func(it: Dictionary) -> bool: return not _is_the_survivor(it))
	if one is Civilian and one.lies_to_me():
		return HearsayTalk.lie(not all.is_empty(), dice)
	if one.mind.opinions.of("player") <= Opinions.DISLIKES:
		return HearsayTalk.pick(HearsayTalk.refuses(one), dice)
	if all.is_empty():
		return HearsayTalk.pick(HearsayTalk.nothing(one), dice)
	var told := [all[0]]
	for it: Dictionary in all.slice(1):
		if it.what != all[0].what and (it.is_it or WORTH.get(it.what, 1.0) > 1.0 or it.place != all[0].place):
			told.append(it)
			break
	return " ".join(told.map(func(it: Dictionary) -> String: return HearsayTalk.told(_game, one, it)))
