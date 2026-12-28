extends "res://dev/flats.gd"
## Development only: a police officer has their own words in every conversation, and people see one in front of them. After
## `--`: words | meets | folder for pictures, which needs a window.

## Nobody says these to the police or as the police: other careers, or what they only do with somebody they don't know.
const NEVER := ["briefing", "spectator", "stop_talk", "holding_talk", "service_check", "quartermaster"] # the last one only talks to the detective, so its words are an officer's already
const OTHER_CAREERS := ["I wore a uniform too. What happened to you?", "I'm a civilian pilot. I can fly helicopters.", "Can you spare anything for one of yours?", "Can you spare any gear?",
	"You're hurt. I'm a nurse. Let me dress that.", "Reyes is dead. I can fly us out.", "I can fly one of these.", "Stay safe, officer.",
	"What did you say about a reward?", "You don't owe me anything.", # Garret Vance pays civilians only
	"Twenty-five.", "Why do you want to know?", "None of your business."] # these three: see CopTalk.meeting
var one: Civilian
var _took_off := []


func _ready() -> void:
	SaveGame.file = "user://cop_talk_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	SaveGame.pending = {}
	Briefing.happens = false
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(1.0)
	var asked := OS.get_cmdline_user_args()
	var part := asked[0] if asked else ""
	if part in ["", "words"]:
		_words()
	if part in ["", "meets"]:
		await _meets()
	if part.begins_with("/") or part.begins_with("user:"):
		await _shots()
	print("%d wrong" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit(bad)


# --- every word there is ------------------------------------------------------------------------------------------------

func _all_mine() -> Dictionary:
	return CopTalk.MINE.merged(CopTalk.TO_COPS).merged(CopTalk.TO_ARMY)


func _words() -> void:
	var of := RegEx.create_from_string("\"?\\bsay\"?\\s*[:=]\\s*\"((?:[^\"\\\\]|\\\\.)*)\"([^\\n]*)")
	var opened := RegEx.create_from_string("_(?:to|bye)\\((?:one, )?\"((?:[^\"\\\\]|\\\\.)*)\"([^\\n]*)")
	var missing := []
	for file: String in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd") or file.get_basename() in NEVER:
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + file)
		for found: RegExMatch in of.search_all(text) + opened.search_all(text):
			var line := found.get_string(1)
			if line in ["words", "player"] or line.begins_with(" if of"): # no answers
				continue
			if not CopTalk.MINE.has(line) and not CopTalk.TO_COPS.has(line) and not "police" in found.get_string(2) and not line in OTHER_CAREERS and file != "cop_talk.gd":
				missing.append("%s: %s" % [file, line])
	check("every answer has the words of an officer: %s" % [missing], missing.is_empty())
	for each: Array in [["names", [Names.ASKS]], ["hearsay", [HearsayTalk.ASKS]], ["doings", [DoingsTalk.ASKS]], ["things", FavorsTalk.THINGS.values()], ["doubts", LureTalk.DOUBTS.values() + [LureTalk.DOUBT, LureTalk.BLOOD, LureTalk.LEAVES]],
			["teams", TeamworkTalk.FRESH_ANSWERS.values()], ["calls", [CallTalk.HOW, CallTalk.NEWS, CallTalk.WHO, CallTalk.WHERE, CallTalk.HANG_UP]],
			["radio", [HandsetTalk.WHERE, HandsetTalk.NEWS, HandsetTalk.HELP, HandsetTalk.SAW, HandsetTalk.NEED, HandsetTalk.WHO, HandsetTalk.COMES, HandsetTalk.HERE, HandsetTalk.ALL, HandsetTalk.ALL_NEWS, HandsetTalk.OVER, HandsetTalk.LIVES, HandsetTalk.FOUND]]]:
		var none: Array = each[1].filter(func(line: String) -> bool: return not CopTalk.MINE.has(line))
		check("%s: %s" % [each[0], none], none.is_empty())
	check("every order: %s" % [CopTalk.ORDERS.size()], OrdersTalk.SAYS.keys().all(func(what: String) -> bool: return CopTalk.ORDERS.has(what)) and FindingsTalk.SAYS.keys().all(func(key: String) -> bool: return CopTalk.FINDINGS.has(key)))
	var roof := []
	for who: String in RefugeeTalk.ALL:
		roof += RefugeeTalk.ALL[who][1].map(func(ask: Array) -> String: return ask[0]).filter(func(line: String) -> bool: return not CopTalk.MINE.has(line))
	check("the people on the roof: %s" % [roof], roof.is_empty())
	var bad := []
	for own: Dictionary in [CopTalk.MINE, CopTalk.TO_COPS, CopTalk.TO_BOSS, CopTalk.TO_ARMY]:
		var seen := {}
		for line: String in own:
			var mine: String = own[line]
			if mine == line or mine == "" or CopTalk.MINE.has(mine) or CopTalk.TO_COPS.has(mine) or CopTalk.TO_ARMY.has(mine):
				bad.append("same or again: " + mine)
			if seen.has(mine):
				bad.append("twice: " + mine)
			seen[mine] = true
			if Words.width(mine) > Conversation.WIDEST - Conversation.TOPICS - 26.0:
				bad.append("too long: " + mine)
			if Overhearing.about_of(mine) != Overhearing.about_of(line) and Overhearing.about_of(line) != "" and not line.begins_with("Could you stay off"):
				bad.append("others hear something else (%s, %s): %s" % [Overhearing.about_of(line), Overhearing.about_of(mine), mine])
			var braces := RegEx.create_from_string("\\{\\w+\\}|%s")
			var before := braces.search_all(line).map(func(it: RegExMatch) -> String: return it.get_string())
			for it: RegExMatch in braces.search_all(mine):
				if not it.get_string() in before:
					bad.append("unknown word: " + mine)
	check("all of them new, short and about the same: \n      %s" % "\n      ".join(bad), bad.is_empty())
	# what others say has to stand somewhere, or it was reworded and is never swapped
	var all := ""
	for file: String in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and file != "cop_talk.gd":
			all += FileAccess.get_file_as_string("res://scripts/" + file)
	var lost := []
	for own: Dictionary in [CopTalk.THEIRS, CopTalk.REPLIES, CopTalk.FROM_COPS, CopTalk.FROM_BOSS, CopTalk.MINE, CopTalk.TO_COPS, CopTalk.TO_BOSS, CopTalk.TO_ARMY]:
		lost += own.keys().filter(func(line: String) -> bool: return not "\"%s\"" % line in all)
	check("the troopers and the Lieutenant have the same lines, each in their words", CopTalk.FROM_BOSS.keys() == CopTalk.FROM_COPS.keys())
	check("nobody calls me captain any more", not "aptain" in FileAccess.get_file_as_string("res://scripts/cop_talk.gd"))
	check("told my rank they use it: %s" % CopTalk.by_rank("Oh, officer. Good. An officer."), CopTalk.by_rank("Oh, officer. Good. An officer.") == "Oh, Detective. Good. An officer." and CopTalk.by_rank("Officer. You all right?") == "Detective. You all right?")
	check("nothing in it that nobody says any more: %s" % [lost], lost.is_empty())


# --- with people --------------------------------------------------------------------------------------------------------

func _somebody() -> void:
	game.teleport(Building.place("hall_23_west"), 500.0)
	await wait(0.6)
	var all: Array = game.alife.alive().filter(func(who: Folk) -> bool: return who is Civilian and who is not Officer and not who.is_robber())
	one = all[0]
	one.enter(game.level.scene_file_path, game.survivor.world_x + 80.0)
	one.x = game.survivor.world_x + 80.0
	one.memory.met = false
	one.mind.madness = ""
	await wait(0.2)


## The first line that the talk begins with, and its answers.
func _talk(tree: Dictionary) -> Dictionary:
	return Dialogue.new(tree, one).step(-1)


func _dress(on: bool) -> void:
	var worn: Array = game.inventory.worn
	if not on:
		_took_off = worn.duplicate()
	for i in worn.size():
		if worn[i] and (worn[i].id.begins_with("police_") or worn[i].id == "detective_shirt") and not on:
			worn[i] = null
		elif on:
			worn[i] = _took_off[i]


func _meets() -> void:
	await _somebody()
	check("I am in uniform", CopTalk.shows(game))
	var node := Openers._node(game, one, {what = "meet", about = {}})
	var got := _talk({start = "a", nodes = {a = node}})
	print("   ", got)
	check("a stranger sees the police", "police" in got.says and not got.answers.any(func(line: String) -> bool: return "Twenty-five" in line or "None of your business" in line))
	for i in 4:
		var talk := Dialogue.new({start = "a", nodes = {a = Openers._node(game, one, {what = "meet", about = {}})}}, one)
		var first := talk.step(-1)
		print("      ", first.answers[i], "  ->  ", talk.step(i).get("says", ""))
	for i in 3:
		print("      calls: ", CivilianTalk.asks_to_talk(one, "player", {what = "meet", about = {}, kind = "meet"}))
	one.memory.met = false
	game.known_names.erase(one.called) # or nobody asks who they are
	one.use(game)
	await wait(0.2)
	var box := Conversation.current(game)
	got = {says = box._said, answers = box._answers, topics = box._topics}
	print("   ", got.says)
	for line: String in got.answers:
		print("      ", line)
	var olds: Array = got.answers.filter(func(line: String) -> bool: return CopTalk.MINE.has(line))
	check("nothing of a resident is left in the whole list: %s" % [olds], olds.is_empty() and got.answers.size() > 12)
	check("it still sorts by topic", not got.topics.is_empty() and got.topics.has("Suggest") and got.topics.has("Trade"))
	var at: int = got.answers.find(CopTalk.MINE["Who are you?"])
	box.pick(at)
	check("and an answer still does what it did: %s" % box._said, at >= 0 and one.called in box._said)
	at = box._answers.find(CopTalk.ME % Careers.surname())
	box.pick(at)
	check("I introduce myself as detective: %s" % box._said, at >= 0 and one.memory.get("knows_name", false))
	box.close()
	await wait(0.3)
	game.welcomes.introduce(one)
	print("   ", game.welcomes.first_words(one), " | ", CopTalk.bye(one), " | ", CopTalk.hey(one))
	check("and am called that", game.welcomes.name_for(one) == "Detective " + Careers.surname())
	one.memory.erase("knows_name")
	_dress(false)
	check("in other clothes nobody knows", not CopTalk.shows(game) and not "Police" in str(Openers.calls(one, {what = "meet", about = {}})))
	var talk := Dialogue.new({start = "a", nodes = {a = Openers._node(game, one, {what = "meet", about = {}})}}, one)
	got = talk.step(-1)
	print("   ", got.says, "  ", got.answers[0], "  ->  ", talk.step(0).says)
	check("then they may ask which floor", not "police" in got.says and "NYPD" in got.answers[0])
	_dress(true)
	check("the uniform is on again", CopTalk.shows(game))
	var cop: Officer = game.alife.alive().filter(func(who: Folk) -> bool: return who is Officer)[0]
	cop.enter(game.level.scene_file_path, game.survivor.world_x - 60.0)
	cop.x = game.survivor.world_x - 60.0
	await wait(0.2)
	cop.use(game)
	await wait(0.2)
	box = Conversation.current(game)
	got = {says = box._said, answers = box._answers}
	box.close()
	print("   ", got.says)
	for line: String in got.answers:
		print("      ", line)
	olds = got.answers.filter(func(line: String) -> bool: return CopTalk.MINE.has(line) or CopTalk.TO_COPS.has(line))
	check("the same with my officers: %s" % [olds], olds.is_empty())
	check("who call me detective", game.welcomes.name_for(cop) == "Detective")
	var man: Soldier = game.squad.men[0] if game.squad.men else null
	if man:
		for tree: Dictionary in [SoldierTalk.JAMES, SoldierTalk.CONNER, SoldierTalk.PILOT]:
			got = Dialogue.new(tree, man).step(-1)
			print("   ", got.says)
			olds = got.answers.filter(func(line: String) -> bool: return CopTalk.MINE.has(line) or CopTalk.TO_ARMY.has(line))
			check("and with soldiers: %s" % [olds], olds.is_empty())
	Careers.chosen = "office"
	got = Dialogue.new(one.talk(), one).step(-1)
	check("everybody else talks as before", "Be careful." in got.answers and not CopTalk.shows(game))
	Careers.chosen = "police"


# --- pictures ----------------------------------------------------------------------------------------------------------

func _shots() -> void:
	await _somebody()
	one.look_at_survivor()
	var node := Openers._node(game, one, {what = "meet", about = {}})
	game.speech.say(CopTalk.THEIRS[CivilianTalk.MEETS[2]], one)
	Conversation.open(game, one.global_position, one.called, Dialogue.new({start = "a", nodes = {a = node}}, one).step, one)
	await wait(1.6)
	await picture("cop_meets")
	Conversation.current(game).close()
	await wait(0.4)
	one.memory.met = true
	Conversation.open(game, one.global_position, one.called, Dialogue.new(one.talk(), one).step, one)
	await wait(1.6)
	await picture("cop_talks")
