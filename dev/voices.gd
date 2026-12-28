extends "res://dev/hunted.gd"
## Development only: what others say, what of it gets through distance, corners and doors, and how it shows. After `--`: a
## folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://voices_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.5)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	seed(3)
	await _near_and_far()
	await _at_the_door()
	await _alike()
	await _together()
	await _small_talk()
	await _on_the_phone()
	_kept()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _put(called: String, place: String, x: float, more := {}) -> Folk:
	var one := game.alife.add({id = called, name = called}.merged(more, true))
	game.alife._comes(one)
	one.enter(Building.place(place), x)
	one.start(Soldier.Does.STANDS)
	return one


func _process(delta: float) -> void:
	if game and game.level:
		for one in game.alife.people:
			one.show_himself(delta)
			one._time += delta


func _near_and_far() -> void:
	var speech := game.speech
	game._show(Building.place("hallway"))
	game.level.set_power(true)
	var s := game.survivor
	s.place(500.0)
	var line := "I heard that thing on the stairs an hour ago and I am not going back there."
	var one := _put("Mara", "hallway", 640.0)
	await wait(0.6)
	speech.say(line, one)
	check("somebody in sight is understood", speech.last == line)
	check("but not known yet: %s" % speech.history[-1].name, speech.history[-1].name == Names.describe(one))
	one.memory.met = true
	Names.learn(game, one.called)
	speech.say(line, one)
	check("later by name", speech.history[-1].name == "Mara" and speech.history[-1].color == Speech.color_of(one))
	await wait(0.6)
	await picture("voice_seen")
	s.place(1500.0)
	await wait(0.3)
	one.x = 860.0
	speech.say(line, one)
	var half := speech.last
	check("from far away with gaps: %s" % half, "..." in half and half.length() > 5 and half != line)
	check("and from the left", speech.side_of(speech.history[-1]) < 0.0)
	await wait(0.6)
	await picture("voice_far")
	one.x = 300.0
	var before := speech.history.size()
	speech.say(line, one)
	check("nothing from the other end", speech.history.size() == before)
	speech.say("\"Run! It is on the stairs!\"", one, Speech.SHOUT)
	check("but a shout is", speech.last == "Run! It is on the stairs!")
	one.enter(Building.place("hall_24_south"), 500.0)
	before = speech.history.size()
	speech.say(line, one)
	check("talking on another floor is not heard", speech.history.size() == before)
	one.enter(Building.place("hallway"), 640.0)


func _at_the_door() -> void:
	var speech := game.speech
	var room: Array = Building.ROOMS.office_apartment
	game._show(Mimic.APARTMENT)
	game.survivor.place(float(room[3]) + 60.0)
	await wait(0.4)
	var one: Folk = game.alife.person("Mara")
	one.enter(Building.place(room[1]), float(room[2]) + 20.0)
	speech.say("Hello? Please. Open the door.", one)
	var real := speech.history[-1]
	DoorVoice.speak(game, "office_apartment", "Hello? Please. Open the door.")
	var other := speech.history[-1]
	check("a friend and a liar at the door look the same (%s, %s)" % [real.name, real.source], real != other and [real.name, real.source, real.color, real.words] == [other.name, other.source, other.color, other.words])
	check("and are understood", real.words == "Hello? Please. Open the door.")
	await wait(0.6)
	await picture("voice_door")
	var door: RoomDoor
	for node in game.level.get_children():
		if node is RoomDoor and node.front_of(game) == "office_apartment" and node.is_a_door():
			door = node
	await game.actions._call_through(door)
	var talking := Conversation.current(game)
	check("who is called through the door answers", talking != null)
	if talking:
		await wait(0.8)
		await picture("talk_door")
		talking.pick(0)
		check("the answer is kept as well", speech.history.any(func(it: Speech.Heard) -> bool: return it.name == "You" and it.words == "Have you seen that thing out there?"))
		talking.close()
	one.enter(Building.place("hall_24_south"), 500.0)
	await wait(0.2)
	await game.actions._call_through(door)
	check("and otherwise nobody: %s" % game.thought.text, game.thought.text == "Nobody answers.")


## A neighbour, and something that only looks like one.
func _alike() -> void:
	var speech := game.speech
	var m := game.mimic
	var one := _put("Ines", "hallway", 640.0)
	game._show(Mimic.HALLWAY)
	game.level.set_power(true)
	game.survivor.place(500.0)
	await wait(0.4)
	speech.say("Wait. Please.", one)
	var real := speech.history[-1]
	m.state = Mimic.State.LISTEN
	m.place = Mimic.HALLWAY
	m.x = 640.0
	speech.say_as("Wait. Please.", m, "Ines")
	var other := speech.history[-1]
	check("it is a stranger like any other (%s)" % other.name, real != other and [real.name, real.source, real.color] == [other.name, other.source, other.color])
	m.state = Mimic.State.AWAY
	one.enter(Building.place("hall_24_south"), 100.0)


func _together() -> void:
	var speech := game.speech
	game._show(Building.place("hallway"))
	game.level.set_power(true)
	game.survivor.place(700.0)
	var one: Folk = game.alife.person("Mara")
	one.enter(Building.place("hallway"), 820.0)
	Names.learn(game, one.called)
	one.facing = 1.0
	var two := _put("Teo", "hallway", 890.0)
	Names.learn(game, two.called)
	two.facing = -1.0
	one.mind.senses.notice(Mind.IT, Building.place("hall_24_south"), 300.0, "saw")
	game.alife._let_them_talk()
	check("two people talk", speech.is_in_exchange(one) and speech.is_in_exchange(two))
	await wait(0.1)
	check("about what one of them saw: %s" % speech.last, "that thing on floor 24" in speech.last)
	var first := speech.last
	check("and the other answers", await until(func() -> bool: return speech.last != first, 8.0) and speech.history[-1].name == "Teo")
	await wait(0.7)
	await picture("voice_two")
	speech.exchange([[one, "What was that?"], [two, "Nothing. I hope."], [one, "Go and look."]])
	two.does = Soldier.Does.DOWN
	await wait(0.3)
	var many := speech.history.size()
	await wait(4.0)
	check("who falls down does not go on", speech.history.size() <= many + 1 and not speech.is_in_exchange(one))
	two.does = Soldier.Does.STANDS
	two.use(game)
	await wait(0.9)
	check("talking to somebody opens a conversation", Conversation.current(game) != null)
	await picture("talk_face")
	if Conversation.current(game):
		Conversation.current(game).pick(1)
		Conversation.current(game).close()


## The soldiers pass the time, and the survivor stands two doors on.
func _small_talk() -> void:
	var speech := game.speech
	var squad := game.squad
	squad.task = Squad.Task.CAMP
	for i in squad.men.size():
		squad.men[i].enter(Mimic.HALLWAY, 780.0 + i * 90.0)
		squad.men[i].start(Soldier.Does.STANDS)
		squad.men[i].facing = 1.0 - i * 2.0
	speech._small_talk._wait = 0.0
	check("the soldiers talk with each other", await until(func() -> bool: return squad.men.all(speech.is_in_exchange), 2.0))
	var said := speech.history.size()
	check("and take turns", await until(func() -> bool: return speech.history.size() >= said + 2, 12.0) and speech.history[-1].color != speech.history[-2].color)
	for man in squad.men:
		man.show_himself(0.1)
	await wait(0.6)
	await picture("voice_soldiers")
	squad.task = Squad.Task.AWAY
	for man in squad.men:
		man.does = Soldier.Does.ABOARD


func _on_the_phone() -> void:
	var phone := game.inventory.find("phone")
	if phone == null:
		phone = Item.new("phone")
		game.inventory.take([phone], 0)
	game.bag_screen.open()
	await wait(0.3)
	game.bag_screen._open_phone(phone)
	var page: PhonePage = game.bag_screen.page
	await wait(0.4)
	await picture("phone_home")
	page.app = "Heard"
	await wait(0.4)
	await picture("phone_heard")
	check("the older ones are one page further", page.buttons().has("older"))
	page.click(page.buttons().older.get_center())
	await wait(0.2)
	check("and one can go back", page.buttons().has("newer"))
	game.bag_screen.close()


func _kept() -> void:
	var speech := game.speech
	var many := speech.history.size()
	var kept: Array = JSON.parse_string(JSON.stringify(speech.to_save()))
	var last := speech.history[-1].words
	speech.from_save(kept)
	check("all %d lines are saved" % many, speech.history.size() == many and speech.history[-1].words == last)
