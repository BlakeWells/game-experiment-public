extends "res://dev/flats.gd"
## Development only: a yes for everybody who asks for help, and coming back to what somebody said aloud. After `--`:
## pleas | said | false | folder for pictures, which needs a window. With "police" behind it the survivor is an officer.

var one: Civilian


func _ready() -> void:
	SaveGame.file = "user://follow_up_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	SaveGame.pending = {}
	var asked := OS.get_cmdline_user_args()
	Briefing.happens = false
	Careers.next = {chosen = "police" if "police" in asked else "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(1.0)
	var part := asked[0] if asked and asked[0] != "police" else ""
	if part in ["", "pleas"]:
		await _pleas()
	if part in ["", "said"]:
		await _said()
	if part in ["", "false"]:
		await _false()
	if part.begins_with("/") or part.begins_with("user:"):
		await _shots()
	print("%d wrong" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit(bad)


## Two residents who are well, one beside me and one far away.
func _people() -> Array:
	return game.alife.alive().filter(func(who: Folk) -> bool: return who is Civilian and who is not Officer and who.living() and not who.is_robber() and who.mind.madness == "")


func _beside_me(which := 0) -> void:
	game.teleport(Building.place("hall_23_west"), 500.0)
	await wait(0.6)
	one = _people()[which]
	one.enter(game.level.scene_file_path, game.survivor.world_x + 80.0)
	one.x = game.survivor.world_x + 80.0
	one.memory.met = true
	one.memory.erase("said_aloud")
	game.known_names[one.called] = true
	one.look_at_survivor()
	await wait(0.2)


func _box() -> Conversation:
	if Conversation.current(game):
		Conversation.current(game).close()
	one.use(game)
	return Conversation.current(game)


## What stands under Answer, as it is numbered in the box.
func _first(box: Conversation) -> Array:
	return range(box._answers.size()).filter(func(i: int) -> bool: return box._topics.is_empty() or box._topics[i] == Topic.ANSWER).map(func(i: int) -> String: return box._answers[i])


func _say(box: Conversation, words: String) -> String:
	for i in box._answers.size():
		if box._answers[i].begins_with(words):
			box.pick(i)
			print("      %s  ->  %s" % [words, box._said])
			return box._said
	return ""


func _note(words: String) -> bool:
	return game.inventory.find("phone").notes.any(func(note: Array) -> bool: return words in note[0])


# --- somebody asks for help -------------------------------------------------------------------------------------------------

func _pleas() -> void:
	await _beside_me()
	for need: String in ["food", "water", "bandage"]:
		var what := "wound" if need == "bandage" else need
		var node := Openers._node(game, one, {what = what, about = {}})
		var at: int = node.answers.find_custom(func(answer: Dictionary) -> bool: return answer.say.begins_with("Yes"))
		var no: int = node.answers.find_custom(func(answer: Dictionary) -> bool: return answer.say.begins_with("No."))
		check("%s: a yes among the first four, and a no (%d, %d)" % [need, at + 1, no + 1], at >= 1 and at <= 3 and no > at)
		one.memory.said_aloud = {what = need, who = "", name = "", at = game.traces.now()}
		var box := _box()
		print("   ", _first(box))
		check("the box opens there", box._topic == Topic.ANSWER and _first(box)[0].begins_with("Yes"))
		check("a yes is a promise", _say(box, "Yes") != "" and game.favors.has_promise(one, need) and _note("Promise: " + Favors.PROMISES[need]))
		check("and is not asked again: %s" % [_first(box)], not _first(box).any(func(line: String) -> bool: return line.begins_with("Yes")))
		box.close()
		game.inventory.in_bag()[1] = Item.new("beans" if need == "food" else need)
		one.memory.said_aloud.at = game.traces.now()
		box = _box()
		var gives: String = FollowUpTalk.HERE[need][int(CopTalk.is_on())]
		check("now I can give it: %s" % [_first(box)], gives in _first(box))
		_say(box, gives)
		check("the promise is kept", not game.favors.has_promise(one) and not _note("Promise: " + Favors.PROMISES[need]) and one.mind.opinions.sum_of("player", "kept_word") > 0.0)
		box.close()
	one.memory.erase("said_aloud")


# --- somebody said something ---------------------------------------------------------------------------------------------------

func _hears(line: String) -> Dictionary:
	one.memory.erase("said_aloud")
	game.speech.say(line, one)
	return one.memory.get("said_aloud", {})


func _said() -> void:
	await _beside_me()
	var other: Civilian = _people()[1]
	var id := other.id_of()
	var name := other.spoken_name()
	one.mind.madness = "accuses"
	one.mind.mad = {whom = id, name = name, until = INF, since = game.traces.now(), n = 0}
	for line: String in MadnessTalk.ACCUSES:
		var got := _hears(line.replace("{who}", name))
		check("\"%s\" is about %s" % [line.replace("{who}", name), name], got.get("what") == "face" and got.get("who") == id)
	var box := _box()
	print("   ", _first(box))
	check("I can ask about it first", box._topic == Topic.ANSWER and name in _first(box)[0])
	for words: String in _first(box):
		check("   and they answer", _say(box, words) != "")
	check("the warning is something to tell", game.findings.cases.has(id) and not game.findings.cases[id].sure)
	check("and the promise is on the phone", _note("deal with " + name))
	check("everything was asked: %s" % [_first(box)], box._topics.is_empty() or not Topic.ANSWER in box._topics)
	box.close()
	one.mind.madness = ""
	one.mind.mad = {}
	var third: Civilian = _people()[2]
	print("   ", FindingsTalk.says(game.findings, "case:" + id), " | ", FindingsTalk.says_as_police(game.findings, "case:" + id), " | ", FindingsPage.all(game)[0])
	game.findings.tell(third, "case:" + id)
	check("whoever hears it only suspects it", not third.mind.knows_face(id) and third.mind.opinions.sum_of(id, "suspected") < 0.0)
	check("to their face it is an insult", game.findings.tell(other, "case:" + id) == "findings_accused")
	# somebody who has seen it, told it, or only heard it
	for how: String in ["told", "saw"]:
		game.clock.advance(0.1) # said again later, so it can be asked again
		one.mind.remember_face(id, how == "saw")
		var got := _hears("Listen! %s isn't human any more!" % name)
		check("how they know it: " + how, got.get("who") == id and FollowUp.how_known(one, id) == how)
		one.mind.senses.be_told(id, one.place, one.x)
		box = _box()
		_say(box, _first(box)[0])
		_say(box, _first(box)[0])
		box.close()
	check("without a name it is the last one", _hears("Listen! There's somebody walking around who isn't human!").get("who") == id)
	# a death
	one.mind.found.erase("face:" + id)
	one.mind.found.erase("saw:" + id)
	one.mind.deaths.found(other, one.place)
	check("a death: %s" % [_hears("I found %s. I came too late." % name)], one.memory.get("said_aloud", {}).get("what") == "death")
	box = _box()
	print("   ", _first(box))
	for words: String in _first(box):
		check("   and they answer", _say(box, words) != "")
	box.close()
	# that thing
	one.mind.senses.be_told(Mind.IT, one.place, one.x)
	check("that thing", _hears("Don't go there! That thing is on floor 23!").get("what") == "it")
	box = _box()
	print("   ", _first(box))
	for words: String in _first(box):
		check("   and they answer", _say(box, words) != "")
	print("   ", FindingsTalk.says(game.findings, "it"))
	box.close()
	check("a noise", _hears("What was that noise earlier?").get("what") == "sound")
	for line: String in ["Hey.", "What day is it?", "Quiet. Good.", "How do I know who's still a person?", "All right. Come here.", "Keep your door shut at night."]:
		check("nothing in \"%s\": %s" % [line, _hears(line)], one.memory.get("said_aloud", {}).is_empty())
	check("a voice at the door is nobody", _door())
	_hears("Listen! %s isn't human any more!" % name)
	one.memory.said_aloud.at -= FollowUp.KEEPS + 0.1
	check("and after some hours it is over", FollowUp.about(game, one).is_empty())


func _door() -> bool:
	one.memory.erase("said_aloud")
	game.speech.say_from("Listen! Somebody isn't human any more!", game.level.scene_file_path, one.x)
	return not one.memory.has("said_aloud")


# --- what only looks like a person -------------------------------------------------------------------------------------------------

func _false() -> void:
	await _beside_me()
	var it := game.converts.make(25)
	it.enter(game.level.scene_file_path, 640.0)
	for what: String in LureTalk.subjects(it):
		var node: Dictionary = LureTalk.tree(it, what).nodes.asks
		var yes: int = node.answers.find_custom(func(answer: Dictionary) -> bool: return answer.say.begins_with("Yes"))
		check("%s: %s" % [what, node.answers.map(func(answer: Dictionary) -> String: return answer.say)], what == "alone" or yes >= 2 and yes <= 3)
		it.memory.leads = true
		print("      leads: ", LureTalk.leads(it).nodes.asks.says)
	it.memory.erase("leads")
	it.memory.said_aloud = {what = "face", who = one.id_of(), name = one.spoken_name(), at = game.traces.now()}
	var got := FollowUp._with(game, it, LureTalk.tree(it, "sister"), "")
	var first: Array = Dialogue.new(got, it).step(-1).answers
	print("   ", first)
	check("it can be asked about what it said as well", first.any(func(line: String) -> bool: return line.begins_with("You said " + one.spoken_name())) and first.any(func(line: String) -> bool: return line.begins_with("Yes")))
	it.memory.erase("said_aloud")
	it.lure.subject = "sister"
	it.use(game)
	var box := Conversation.current(game)
	print("   ", box._said, _first(box))
	check("its own story stands first", box._topic == Topic.ANSWER)
	check("a yes: %s" % _say(box, "Yes"), it.does == Convert.Does.LEADS)


# --- pictures ----------------------------------------------------------------------------------------------------------

func _shots() -> void:
	await _beside_me()
	var other: Civilian = _people()[1]
	one.mind.remember_face(other.id_of())
	game.speech.say("Listen! %s isn't human any more!" % other.spoken_name(), one)
	await wait(1.0)
	_box()
	await wait(1.6)
	await picture("follow_up")
	one.memory.said_aloud = {what = "food", who = "", name = "", at = game.traces.now()}
	_box()
	await wait(1.6)
	await picture("yes")
	Conversation.current(game).close()
	one.enter(Building.place("hall_25_west"), 300.0)
	var it := game.converts.make(25)
	it.enter(game.level.scene_file_path, game.survivor.world_x + 80.0)
	it.lure.subject = "sister"
	it.use(game)
	await wait(1.2)
	await picture("sister")
