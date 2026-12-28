class_name Topic
extends RefCounted
## More answers for a conversation that is already there: see Requests and Favors. They come before the way out, wherever
## everything can be asked. An answer can lead to a list of its own, see `add`. `Topic.of` sorts answers for the box, see
## Conversation: each may carry `topic`, and without one its words decide.

## In this order down the left of the box. "Answer" is what belongs to what they just said, above all the yes to somebody who
## asks for help, and the box opens there. "Favor" is what only a friend can be asked, "Orders" are for who comes along.
const ANSWER := "Answer"
const ALL := [ANSWER, "Ask", "Tell", "Suggest", "Favor", "Orders", "Trade", "Demand", "Goodbye"]
const GOODBYE := "Goodbye"
## By the words alone, and never by what is behind them, or the box would tell what only pretends to be a person.
const WORDS := {
	"Let's trade.": "Trade", "Do you have anything to spare?": "Trade", "Here. Eat something.": "Trade", "Here is some water.": "Trade", "Can you spare any gear?": "Trade",
	"Can you spare anything for one of yours?": "Trade", "Do you have anything to eat?": "Trade", "Here is a repair kit.": "Trade", "I have what you asked for.": "Trade",
	"I found a signal flare. It's yours.": "Trade", "I have the part for your radio.": "Trade", "I have a part for you. For the lights.": "Trade", "I have the blood test kit.": "Trade", "I found a spotlight.": "Trade",
	"Come with me.": "Suggest", "Can't we just take the stairs?": "Suggest", "Why don't we all climb down?": "Suggest", "I'm ready. Let's go up.": "Suggest", "Take the blood test.": "Suggest",
	"Stay here for now.": "Suggest", "Can you test me before the others?": "Suggest", "Stay out of my way.": "Demand", "Go back to your post.": "Demand",
	"Be careful.": GOODBYE, "Stay safe, officer.": GOODBYE, "Take care.": GOODBYE, "Nothing. Take care.": GOODBYE, "Never mind.": GOODBYE, "That's all.": GOODBYE, "Carry on.": GOODBYE,
}

## With all of it in it, for Dialogue.
var tree := {}
var _back := ""


## `back` is what they say when one of the lists is closed again. `is_early` puts the answers behind the first one that
## is always there, instead of before the last.
func _init(of_tree: Dictionary, called: String, back: String, answers: Array, is_early := false) -> void:
	_back = called + "_back"
	var ways: Array = [of_tree.start] if of_tree.start is String else of_tree.start.map(func(way: Array) -> String: return way[1])
	var all: Dictionary = of_tree.nodes.duplicate()
	var main := []
	for each: String in ways + all.keys().filter(func(key: String) -> bool: return key.ends_with("_back")):
		var node: Dictionary = all[each]
		if node.get("ends", false) or node.get("answers", []).size() < 3:
			continue
		main = node.answers.duplicate()
		var early := 1 + maxi(0, main.find_custom(func(answer: Dictionary) -> bool: return not answer.has("if")))
		for i in answers.size():
			main.insert(early + i if is_early else main.size() - 1, answers[i])
		node = node.duplicate()
		node.answers = main
		all[each] = node
	all[_back] = {says = back, answers = main}
	tree = of_tree.merged({nodes = all}, true)


## A list that one of the answers opens.
func add(called: String, says: String, all: Array) -> void:
	tree.nodes[called] = {says = says, answers = all + [{say = "Something else.", to = _back}]}


## The same answers, all of them to what was just said.
static func to_that(answers: Array) -> Array:
	return answers.map(func(answer: Dictionary) -> Dictionary: return answer.merged({topic = ANSWER}, true))


static func of(answer: Dictionary) -> String:
	var words: String = answer.say
	return answer.get("topic", WORDS.get(words, "Ask" if words.ends_with("?") else "Tell"))


## For the deed of an answer: what they say depends on what they decide. `what` gets the person and returns [words, whether
## the talk is over]. `called` is the Topic whose answers can be given again.
static func reply(called: String, what: Callable, one: Person) -> Dictionary:
	var got: Array = what.call(one)
	return {says = got[0], ends = true, answers = []} if got.size() > 1 and got[1] else {says = got[0], answers_of = called + "_back"}
