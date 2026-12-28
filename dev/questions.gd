extends "res://dev/flats.gd"
## Development only: a question with one fixed answer is gone once that person has answered it, and one that can have another
## answer stays.

var one: Civilian


func _ready() -> void:
	SaveGame.file = "user://questions_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	SaveGame.pending = {}
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(1.0)
	game.teleport(Building.place("hall_23_west"), 500.0)
	await wait(0.6)
	var all: Array = game.alife.alive().filter(func(who: Folk) -> bool: return who is Civilian and who is not Officer and who.living() and not who.is_robber() and who.mind.madness == "")
	one = all[0]
	one.enter(game.level.scene_file_path, game.survivor.world_x + 80.0)
	one.x = game.survivor.world_x + 80.0
	one.memory.met = true
	one.memory.erase("said_aloud")
	one.mind.opinions.all.clear()
	await wait(0.2)
	_deaths(all[1], all[2])
	_fixed()
	_changing()
	_names()
	_said_aloud(all[1])
	print("%d wrong" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit(bad)


func _box() -> Conversation:
	if Conversation.current(game):
		Conversation.current(game).close()
	one.use(game)
	return Conversation.current(game)


func _offers(box: Conversation, words: String) -> bool:
	return box._answers.any(func(line: String) -> bool: return line == words)


## Asks it, and says whether it is still there afterwards, now and in the next talk.
func _asks(words: String) -> Array:
	var box := _box()
	if not _offers(box, words):
		print("      not offered: %s in %s" % [words, box._answers])
		return []
	box.pick(box._answers.find(words))
	print("      %s  ->  %s" % [words, box._said])
	return [_offers(box, words), _offers(_box(), words)]


func _deaths(dead: Civilian, other: Civilian) -> void:
	var at := [game.traces.now()]
	var knows := func(who: Civilian, how: String) -> void:
		at[0] += 0.001
		one.mind.deaths.all[who.id_of()] = {who = who.id_of(), she = KnownDeaths.is_woman(who), how = how, cause = "", by = "", called = "", side = "", why = "", after = "", place = one.place, at = at[0]}
	knows.call(dead, "found")
	var asks := DeathTalk.question(game, DeathTalk.to_ask(game, one))
	check("what happened to them is asked once", _asks(asks) == [false, false])
	Names.learn(game, dead.called)
	asks = DeathTalk.question(game, DeathTalk.to_ask(game, one))
	check("and not again by name: %s" % asks, not _offers(_box(), asks))
	knows.call(dead, "near")
	check("until they know more of it", _offers(_box(), asks))
	Names.learn(game, other.called)
	knows.call(other, "found")
	check("somebody else is another question", _offers(_box(), DeathTalk.question(game, DeathTalk.to_ask(game, one))))


func _fixed() -> void:
	const HOME := "Which apartment do you stay in?"
	check("where they stay is asked once", _asks(HOME) == [false, false])
	one.mind.opinions.remember("rescued", "player")
	check("a friend tells more, so it is back (%.0f)" % one.mind.opinions.of("player"), _asks(HOME) == [false, false])
	check("their story is told once", _asks("Who were you, before all this?") == [false, false])
	check("and so is whom they lost", _asks("Did you lose somebody?") == [false, false])


func _changing() -> void:
	for words: String in ["What are you doing?", "Have you seen that thing anywhere?", "Did you hear anything nearby?"]:
		check("this stays: %s" % words, _asks(words) == [true, true])


func _names() -> void:
	game.known_names.erase(one.called)
	check("who they are can be asked", _offers(_box(), Dialogue.WHO))
	Names.learn(game, one.called)
	check("not when I know the name", not _offers(_box(), Dialogue.WHO))


func _said_aloud(dead: Civilian) -> void:
	one.memory.said_aloud = {what = "death", who = dead.id_of(), name = "", at = game.traces.now()}
	var box := _box()
	var first: Array = range(box._answers.size()).filter(func(i: int) -> bool: return box._topics[i] == Topic.ANSWER).map(func(i: int) -> String: return box._answers[i])
	print("      ", first)
	check("what they said aloud can be asked about", first.size() > 2)
	check("each of it once", first.all(func(words: String) -> bool: return _asks(words) == [false, false]))
	one.memory.said_aloud.at += 0.1
	box = _box()
	check("and again when they say it again", first.slice(1).all(func(words: String) -> bool: return _offers(box, words)) and not _offers(box, first[0]))
