extends "res://dev/service.gd"
## Whether nobody's name shows before it was asked for: `Godot dev/names.tscn -- part`, or nothing for all of them, or a folder
## for pictures. See Names.

const NAMES := ["words", "asks", "refuses", "uniforms", "false", "voices", "phone", "card", "captain", "keeps", "before"]


func _all_parts() -> Array:
	return NAMES


func someone() -> Civilian:
	game.known_names.clear()
	var one := neighbor()
	one.called = "Dana Trial"
	one.memory.met = false
	one.memory.erase("heard")
	one.mind.opinions.all.clear()
	return one


func talk_with(one: Person) -> Conversation:
	var before := Conversation.current(game)
	if before:
		before.close()
		before.free()
	one.use(game)
	return Conversation.current(game)


func ask(it: Conversation, words: String) -> void:
	it.pick(it._answers.find(words))


## Everybody whom the building can have, in words.
func _words() -> void:
	var bad := []
	var some := {}
	for one: Dictionary in Residents.all():
		var wears := Residents.wears_of(one) if one.get("wears", "") else {} # as Civilians does it
		var line := Names.of_clothes({career = one.career if one.career else "unemployed", woman = one.get("body", "") == "woman", wears = wears, body = one.get("body", "")})
		some[line] = true
		if not " in " in line or line.length() > 44:
			bad.append(line)
	print("      ", some.keys())
	check("everybody can be described: %s" % [bad], bad.is_empty())


func _asks() -> void:
	var one := someone()
	check("before that a label says what one sees: %s" % one.seen_as(), one.seen_as().contains(" in ") and not "Dana" in one.seen_as())
	game.speech.say("Did you hear that?", one)
	check("and so does a line in the hall: %s" % game.speech.history[-1].name, not "Dana" in game.speech.history[-1].name)
	var it := talk_with(one)
	check("and the talk: %s" % it._who, it._who == Names.describe(one))
	check("the name can be asked", Names.ASKS in it._answers)
	check("they do not call out a name that they do not know", one.first_name() == "")
	ask(it, "Have you seen that thing anywhere?") if "Have you seen that thing anywhere?" in it._answers else null
	check("also after something else", Names.ASKS in it._answers)
	ask(it, Names.ASKS)
	check("they tell it: %s" % " ".join(it._says), "Dana" in " ".join(it._says) and it._who == "Dana Trial" and one.seen_as() == "Dana Trial")
	check("which is not asked twice, and the talk goes on", not Names.ASKS in it._answers and it._answers.size() > 1)
	check("the phone has it with that line", game.speech.history[-1].name == "Dana Trial")


func _refuses() -> void:
	var one := someone()
	one.mind.opinions.remember("insult", "player", "me", "", "", -60.0)
	check("whoever hates me keeps it: %s" % Names.answer(one), Names.answer(one) in Names.REFUSES)
	Names.hears(one, Names.answer(one))
	check("and I know nothing", not Names.knows(one))


func _uniforms() -> void:
	game.known_names.clear()
	Careers.chosen = "office"
	var cop := officer(820.0)
	check("a cop is an officer: %s" % cop.seen_as(), Names.shown(cop) == Names.OFFICER)
	Names.hears(cop, Names.answer(cop))
	check("until asked: %s" % Names.shown(cop), Names.shown(cop) == cop.called)
	for man: Soldier in squad.men:
		check("%s is a soldier" % man.called, Names.shown(man) == Names.SOLDIER)
		for key: String in ["first", "alone"]:
			var tree := SoldierTalk.of(man.look)
			if tree:
				var says: Variant = tree.nodes[key].says
				Names.hears(man, says if says is String else " ".join(says))
		check("and does not say who he is without being asked", not Names.knows(man))
		Names.hears(man, Names.answer(man))
		check("until asked", Names.shown(man) == man.called)
	check("the pilot is one: %s" % Names.shown(squad.pilot), Names.shown(squad.pilot) == Names.PILOT)


## Nothing here may tell what only looks like a person.
func _false() -> void:
	var one := someone()
	var it := game.converts.make(24)
	it.set_process(false)
	it.place = one.place
	it.x = one.x + 60.0
	it.memory.met = false
	game.known_names.clear()
	check("a convert is described like anybody: %s" % it.seen_as(), it.seen_as() == Names.of_clothes(it.looks()) and " in " in it.seen_as())
	var talk := talk_with(it)
	check("its name can be asked", talk != null and Names.ASKS in talk._answers)
	ask(talk, Names.ASKS)
	check("and it has one: %s" % " ".join(talk._says), talk._who == it.called)
	talk.close()
	for look: String in ["james", "pilot"]:
		var false_one := game.converts.make_soldier(look, one.place, one.x + 90.0)
		game.known_names.clear()
		check("a turned %s is what the real one is" % look, Names.shown(false_one) == (Names.PILOT if look == "pilot" else Names.SOLDIER))
		Names.hears(false_one, Names.answer(false_one))
		check("and has the name", Names.shown(false_one) == false_one.called)
	game.mimic.looks_like = "chef"
	check("the Mimic as a neighbour: %s" % Names.describe(game.mimic), Names.describe(game.mimic) == Names.of_clothes({career = "chef", woman = Residents.is_woman("chef")}))
	for all: Convert in game.converts.all:
		all.queue_free()
	game.converts.all.clear()


func _voices() -> void:
	var one := someone()
	one.x = game.survivor.world_x + 60.0
	check("not a word about a name through a door", not Names.can_ask(null))
	one.memory.met = true
	check("somebody I only talked to is a voice in the dark", not game.speech.knows(one))
	Names.learn(game, one.called)
	check("and with the name I know the voice", game.speech.knows(one))


func _phone() -> void:
	var one := someone()
	one.memory.met = true
	one.mind.opinions.remember("kind", "player")
	check("contacts: %s" % [ContactsPage.people_met(game)[0][0]], not ContactsPage.people_met(game).any(func(it: Array) -> bool: return it[0] == one.called))
	one.memory.only_heard = "apt_2404"
	check("whoever called has no face: %s" % ContactsPage._title(one), ContactsPage._title(one).begins_with("Voice from"))
	Names.learn(game, one.called)
	check("with the name", ContactsPage._title(one) == one.called)


func _card() -> void:
	var one := someone()
	var item := Item.new("other_id")
	item.room = one.called
	var on := Control.new()
	add_child(on)
	on.draw.connect(func() -> void: BagScreen.draw_closer(on, item, Vector2.ZERO, game))
	await wait(0.2)
	check("reading an ID is enough", Names.knows(one))
	on.queue_free()


func _captain() -> void:
	game.known_names.clear()
	var cop := officer(820.0)
	Careers.chosen = "police"
	check("a detective knows the officers", not cop.is_player_police() or Names.shown(cop) == cop.called)
	Careers.chosen = "office"


func _keeps() -> void:
	game.known_names = {"Dana Trial": true}
	var kept: Dictionary = JSON.parse_string(JSON.stringify({known_names = game.known_names}))
	check("names are kept", kept.known_names.has("Dana Trial"))


## What was said before stays readable above the newest line.
func _before() -> void:
	var one := someone()
	one.x = game.survivor.world_x + 90.0
	var it := talk_with(one)
	check("a talk begins with nothing above it", it._before.is_empty() or it._before[0][0] != it._says[0])
	var first := " ".join(it._says)
	ask(it, Names.ASKS)
	var above := it._before.map(func(line: Array) -> String: return line[0])
	check("then their last line and my question are there: %s" % [above], above.size() in [2, 3] and above[0] in first and above[-1] == "You: " + Names.ASKS)
	it.close()
	it.free()
	game.speech.say("Hey. I found out something about that thing.", one)
	it = talk_with(one)
	check("whoever called me over has said that before: %s" % [it._before], it._before.size() > 0 and "found out" in it._before[0][0])
	it._said = "word ".repeat(80)
	it._asked = ""
	it._remember("Now.")
	check("and it never gets long", it._before.size() == Conversation.KEEPS and it._before[-1][0].ends_with("..."))


## For a look at it, only with a folder.
func _shots(folder: String) -> void:
	var one := someone()
	one.x = game.survivor.world_x + 90.0
	one.facing = -1.0
	game.speech.say("Hey. I found out something about that thing.", one)
	var it := talk_with(one)
	for name_of: String in ["a_stranger", "with_a_name", "goes_on"]:
		await wait(2.0)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_of])
		if name_of == "a_stranger":
			ask(it, Names.ASKS)
		else:
			ask(it, "Did you hear anything nearby?")
