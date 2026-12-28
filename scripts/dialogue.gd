class_name Dialogue
extends RefCounted
## A whole conversation out of data, for anybody. `step` is what a Conversation asks for.
##
## tree = {start = "id" or a list of [condition, "id"], nodes = {
##   "id": {says = "words" or a list of them, one of which is taken, answers = [
##     {say = "words", to = "id", if = "condition", do = "deed", once = true, keeps = true}]}}}
##
## Conditions and deeds are the names of methods of `whom`, the Person; "!name" is the opposite of a condition. A deed can
## return the id of the node to go on with, or a node. Both can also be a Callable, for what is not up to that person: see Findings. An answer without `to` ends it. A node without answers has the last one that
## had some follow it; with `hub` in a node those of another one follow. Words in {} are filled in with what `whom.words()` returns. `answers_of` is the node
## whose answers follow instead. A question with one fixed answer is asked `once` and then gone for good, which is kept in the
## memory of the person. In place of true it can name what the answer depends on, a String or a Callable that returns one: the
## question is back when that is another one. With NOW it is gone for this talk only. A question whose answer changes by itself
## has none of that, because its coming back would tell that they know something new. A police officer says and hears other words, see CopTalk: `police` beside `say`.
## `holds_up` in a node is the name on the ID that they hold up from then on, see Papers.

## More answers than this are sorted by topic, see Topic and Conversation. The box opens at what
## answers their words, else at the topic of one with `keeps`.
const FEW := 5
## For `once`: until the talk is over.
const NOW := "now"
## Who somebody is has been answered once their name is known.
const WHO := "Who are you?"

var tree := {}
var whom: Person
var _shown := []
## What was said in this talk that is said only once in it.
var _said_now := {}
var _hub := ""
## Whether what they say now answers me.
var _is_asked := false


func _init(of: Dictionary, person: Person) -> void:
	tree = of
	whom = person


func step(which: int) -> Dictionary:
	_is_asked = which >= 0
	if which < 0:
		return _show(_start())
	var answer: Dictionary = _shown[which]
	if answer.has("once"):
		if _key(answer) == NOW:
			_said_now[answer.say] = true
		else:
			_heard()[answer.say] = true
			_heard()[_key(answer)] = true
	var to: String = answer.get("to", "")
	if answer.has("do"):
		var other: Variant = answer["do"].call() if answer["do"] is Callable else whom.call(answer["do"])
		if other is Dictionary:
			return _show_node(other)
		if other is String and other:
			to = other
	return _show(to) if to else {}


func first() -> Dictionary:
	return _show("first" if tree.nodes.has("first") else _start())


func _heard() -> Dictionary:
	if not whom.memory.has("heard"):
		whom.memory.heard = {}
	return whom.memory.heard


func _key(answer: Dictionary) -> String:
	var once: Variant = answer.once
	if once is Callable:
		once = once.call()
	return once if once is String else answer.say


func _is_answered(answer: Dictionary) -> bool:
	if answer.say == WHO and Requests.can_ask(whom) and Names.knows(whom): # soldiers and officers still say what they do here
		return true
	if not answer.has("once"):
		return false
	return _said_now.has(answer.say) if _key(answer) == NOW else _heard().has(_key(answer))


func _start() -> String:
	if tree.start is String:
		return tree.start
	for one: Array in tree.start:
		if _holds(one[0]):
			return one[1]
	return tree.start[-1][1]


func _holds(condition: Variant) -> bool:
	if condition is Callable:
		return condition.call()
	if condition == "":
		return true
	return not whom.call(condition.substr(1)) if condition.begins_with("!") else whom.call(condition)


func _show(id: String) -> Dictionary:
	return _show_node(tree.nodes[id], id)


## As long as they have not told their name it can be asked: before the last answer, or first in a long list, where the end is on a second page. Whatever stood there can still be said then.
func _with_name(answers: Array) -> Array:
	if answers.is_empty() or not Names.can_ask(whom) or answers.any(func(one: Dictionary) -> bool: return one.say == Names.ASKS):
		return answers
	var all := answers.duplicate()
	var behind := 0
	while behind < all.size() and all[behind].get("topic", "") == Topic.ANSWER:
		behind += 1
	all.insert(behind if all.size() > FEW else all.size() - 1, {say = Names.ASKS, topic = "Ask", do = func() -> Dictionary: return {says = Names.answer(whom), answers = answers}})
	return all


func _show_node(node: Dictionary, id := "") -> Dictionary:
	var says: String = CopTalk.theirs(node.says.pick_random() if node.says is Array else node.says, whom, whom._game).format(whom.words())
	if _is_asked and Names.can_ask(whom):
		Names.hears(whom, says)
	var from := node
	if id and node.has("answers"):
		_hub = node.get("hub", id)
	elif _hub and not node.get("ends", false) and not node.has("answers"):
		from = tree.nodes[_hub]
	if node.has("answers_of"): # everything can be asked again
		from = tree.nodes[node.answers_of]
		_hub = node.answers_of # also after the next answer: not back to what the talk began with
	_shown = _with_name(from.get("answers", [])).filter(func(one: Dictionary) -> bool:
		return _holds(one.get("if", "")) and not _is_answered(one))
	var got := {holds_up = node.holds_up} if node.has("holds_up") else {}
	var topics := _shown.map(Topic.of)
	if _shown.size() > FEW and Topic.ALL.filter(func(one: String) -> bool: return one in topics).size() > 2: # else it is a list about one thing
		got.topics = topics
		var first := _shown.find_custom(func(one: Dictionary) -> bool: return one.get("keeps", false))
		if first >= 0 and not Topic.ANSWER in topics:
			got.opens = got.topics[first]
	return got.merged({says = says, answers = _shown.map(func(one: Dictionary) -> String: return CopTalk.words_of(one, whom).format(whom.words()))})
