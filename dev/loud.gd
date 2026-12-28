extends "res://dev/points.gd"
## Development only: how loud people say things, by who they are and how much sanity they have left, who hears it, and the
## small bars that show it. After `--`: a folder for pictures.

const HALL := "hall_24_south"
const LINES := ["I have not seen anybody for two days.", "Do you hear that?", "There is water on the floor above.", "Keep away from the stairs.",
	"I do not know how long this will last.", "My sister lives on nineteen.", "Has anybody come for us yet?", "I had a dog.", "It was here last night.", "Take what you need."]


func _ready() -> void:
	seed(4)
	SaveGame.file = "user://loud_test.save"
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.help.visible = false
	game.clock.running = false
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	for node: Node in [game.alife, game.flight, game.factions, game.squad, game.mimic]:
		node.set_process(false)
	await go(HALL, 700.0)
	var quiet := _put("Quiet", 640.0, 0.1)
	var plain := _put("Plain", 770.0, 0.5)
	var noisy := _put("Noisy", 800.0, 0.95)
	print("                  calm  shaken  broken")
	var all := {}
	for one: Folk in [quiet, plain, noisy]:
		all[one] = [0.9, 0.25, 0.0].map(func(left: float) -> float: return _mean(one, left))
		print("      %-10s %.1f   %.1f   %.1f" % [one.called, all[one][0], all[one][1], all[one][2]])
	check("calm people talk, more or less", all[plain][0] == 2.0 and all[quiet][0] < 2.0 and all[noisy][0] > 2.0 and all[noisy][0] < 3.0)
	check("the less sanity, the louder", [quiet, plain, noisy].all(func(one: Folk) -> bool: return all[one][0] < all[one][2] and all[one][1] <= all[one][2]))
	check("quiet people stay more contained", all[quiet][2] < 2.6 and all[noisy][2] > 4.0)
	plain.needs.levels.sanity = 0.9
	check("a shout is a shout", Voice.kind("Run!", plain) == Loudness.Kind.LOUD and Voice.kind("Run.", plain, Speech.SHOUT) == Loudness.Kind.LOUD)
	check("and at the top of their voice, more than that", Voice.kind("Contact!", plain, Squad.FIRST_CRY) == Loudness.Kind.LOUDEST)
	check("a whisper a whisper", Voice.kind("Quiet.", plain, Speech.LOW) == Loudness.Kind.LOW)
	for i in range(1, 6):
		check("%s is that noise" % Loudness.NAMES[i], Loudness.kind(Voice.NOISE[i], true) == i)
	# Others and the mimic hear it.
	var mimic := game.mimic
	mimic.place = Building.place(HALL)
	mimic.x = 1500.0
	mimic.state = Mimic.State.ROAM
	mimic._men_at = -INF
	game.speech.say(LINES[0], plain)
	check("the mimic hears them talk", mimic._men_at > -INF and mimic._men_x == plain.x)
	check("others too", not noisy.mind.senses.last_known(Alife.SOMEBODY).is_empty())
	mimic.state = Mimic.State.AWAY
	# How it shows.
	noisy.needs.levels.sanity = 0.0
	game.speech.say(LINES[3], noisy)
	check("the box knows how loud", game.speech.history[-1].kind >= Loudness.Kind.VERY_LOUD)
	await wait(0.5)
	await picture("loud_yells")
	game.speech.say(LINES[1], quiet)
	check("and how quiet", game.speech.history[-1].kind <= Loudness.Kind.NORMAL)
	await wait(0.5)
	await picture("loud_quiet")
	game.speech.say_as("Hello?", mimic, "x")
	game.speech.say_from("Open up.", Building.place(HALL), 700.0, Speech.TALK, Speech.How.RADIO)
	check("nothing beside a radio", game.speech.history[-1].kind == 0)
	noisy.use(game)
	await wait(1.6)
	check("in a conversation as well", Conversation.current(game) and Conversation.current(game)._kind >= Loudness.Kind.LOUD)
	await picture("loud_talk")
	Conversation.current(game).close()
	# At a door every voice looks the same.
	game._enter(Mimic.APARTMENT, "StartHere")
	await wait(0.3)
	var room: Array = Building.ROOMS[Building.short(game.level.scene_file_path)]
	var kinds := {}
	for one: Folk in [quiet, noisy]:
		one.enter(Building.place(room[1]), room[2])
		game.speech.say(LINES[2], one)
		kinds[[game.speech.history[-1].kind, game.speech.history[-1].left]] = true
	mimic.place = Building.place(room[1])
	mimic.x = room[2]
	game.speech.say_as(LINES[2], mimic, "x")
	kinds[[game.speech.history[-1].kind, game.speech.history[-1].left]] = true
	check("behind the door nothing tells them apart: %s" % [kinds.keys()], kinds.size() == 1)
	for look: String in ["james", "conner", "pilot"]:
		check("%s has a voice of their own: %.2f" % [look, Cast.of(look, "loud")], Cast.of(look, "loud") > 0.0)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _put(called: String, x: float, loud: float) -> Folk:
	var one := game.alife.add({id = called, name = called, faction = "survivors", loud = loud})
	one.set_process(false)
	one.enter(Building.place(HALL), x)
	one.start(Soldier.Does.STANDS)
	one.live(0.01)
	one.show_himself(0.01)
	return one


func _mean(one: Folk, sanity: float) -> float:
	one.needs.levels.sanity = sanity
	return LINES.reduce(func(sum: float, line: String) -> float: return sum + Voice.kind(line, one), 0.0) / LINES.size()
