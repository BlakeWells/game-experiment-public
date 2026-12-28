extends "res://dev/sightings.gd"
## Development only: the hand radios of the police and of the soldiers: who has one, what the survivor hears and can say on it, and
## what the Mimic does with one that it finds. After `--` a folder for pictures or `-`, and any of `have hear far tune panel button reyes talk army it bait fooled_cops fooled_army`.

var pairs := 0


func part(called: String) -> bool:
	var given := OS.get_cmdline_user_args()
	return given.size() < 2 or called in given.slice(1)


func picture(called: String) -> void:
	var given := OS.get_cmdline_user_args()
	if given and given[0] != "-":
		await wait(1.0)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [given[0], called])


func parts() -> Array:
	return ["fooled_cops", "fooled_army", "have", "hear", "far", "tune", "panel", "button", "reyes", "talk", "army", "it", "bait"] # hours pass, and at night nobody would go


func _gets(id: String) -> Item:
	game.inventory.hands = [null, null]
	game.inventory.pockets.fill(null)
	var item := Item.new(id) if id else null
	game.inventory.hands[0] = item
	game.handsets.last.clear()
	return item


## Two new ones each time, because the dead don't come back.
func _cops() -> Array:
	for one: Folk in game.alife.alive():
		one.does = Soldier.Does.ABOARD
	pairs += 1
	return [_one("ann%d" % pairs, "patrols", "hall_23_north", 500.0), _one("ben%d" % pairs, "patrols", "hall_24_north", 500.0)]


## Says that, and gives what they answer.
func _says(talk: HandsetTalk, begins: String) -> Dictionary:
	for i in talk._answers.size():
		if (talk._answers[i] as String).begins_with(begins):
			return talk.step(i)
	return {says = "NOT THERE: " + begins, answers = []}


func _have() -> void:
	await go("office_apartment", 900.0)
	for career: String in ["police", "soldier"]:
		var mine := Inventory.new()
		var was := Careers.chosen
		Careers.chosen = career
		Careers.dress(mine)
		Careers.chosen = was
		var item := mine.find("police_radio" if career == "police" else "army_radio")
		check("the %s starts with one that is on" % career, item != null and item.runs)
		check("and with everything else (%s)" % career, mine.has("phone") and (career != "police" or mine.has("receiver") and mine.has("police_badge")))
	var cops := _cops()
	var ann := cops[0] as Officer
	check("each officer has one on them", ann.belongings().has("police_radio"))
	game.alife.lose(ann, null)
	var there := game.carrion.all().filter(func(one: Carrion.Remains) -> bool: return one.place == ann.place and one.body.items.any(func(item: Item) -> bool: return item != null and item.id == "police_radio"))
	check("it lies on them when they are dead", there.size() == 1)
	var wells := _man("conner", "hall_23_north", 500.0)
	var body := Fallen.leave(game, wells)
	check("so does that of a soldier", body.items.any(func(item: Item) -> bool: return item != null and item.id == "army_radio") or get_tree().get_nodes_in_group("heaps").any(func(heap: Stash) -> bool: return heap.items.any(func(item: Item) -> bool: return item != null and item.id == "army_radio")))


func _hear() -> void:
	await go("office_apartment", 900.0)
	(first(Radio) as Radio).on = false
	var cops := _cops()
	_it("hall_26_north", 300.0)
	var radio := _gets("")
	var before := _heard().length()
	game.sightings.send(cops[0], "Ben, Ann. One.", Speech.LOW, false)
	check("without one nothing is heard", _heard().length() == before)
	radio = _gets("army_radio")
	game.sightings.send(cops[0], "Ben, Ann. Two.", Speech.LOW, false)
	check("nor on the other frequency", _heard().length() == before)
	radio = _gets("police_radio")
	game.sightings.send(cops[0], "Ben, Ann. Three.", Speech.LOW, false)
	check("on theirs every word: " + _heard().right(40), _heard().ends_with("Police radio: Ben, Ann. Three."))
	game.handsets.turn(radio)
	before = _heard().length()
	game.sightings.send(cops[0], "Ben, Ann. Four.", Speech.LOW, false)
	check("not while it is off", _heard().length() == before)
	game.handsets.turn(radio)
	radio.charge = 0.0001
	game.handsets.update(10.0)
	check("the batteries run out", not radio.runs)
	_gets("police_radio")
	var talk := game.handsets.checks()
	print("      %s" % [talk.map(func(one: Array) -> String: return one[1])])
	check("two who are apart check on each other", talk.size() >= 2)
	cops[1].enter(cops[0].place, cops[0].x + 60.0)
	check("side by side they do not", game.handsets.checks().is_empty())
	cops[1].enter(Building.place("hall_24_north"), 500.0)
	game.handsets._next = 0.0
	for i in 200:
		game.handsets.update(STEP)
	check("by themselves: " + _heard().right(110), _heard().right(110).contains("Police radio: "))
	await picture("hears")


## The building swallows it: clear up to two floors away, then less and less for the survivor and nothing for the others.
func _far() -> void:
	await go("office_apartment", 900.0)
	(first(Radio) as Radio).on = false
	var cops := _cops()
	_it("hall_26_north", 300.0)
	_gets("police_radio")
	const LINE := "Kowalski, Boyd. The north stairs are blocked and I am going back up with two people right now."
	var words := []
	for number: int in [23, 22, 21, 20]:
		cops[0].enter(Building.place("hall_%d_north" % number), 500.0)
		game.sightings.send(cops[0], LINE, Speech.LOW, false)
		var got: String = game.speech.history[-1].words
		print("      %d: %s" % [number, got])
		words.append(Array(got.split(" ")).filter(func(word: String) -> bool: return word != "...").size())
	check("less and less of it: %s" % [words], words[0] == LINE.split(" ").size() and words[0] > words[1] and words[1] > words[2] and words[2] >= words[3] and words[3] < words[0] / 2)
	cops[1].enter(Building.place("hall_22_north"), 500.0)
	check("two floors apart they hear each other", cops[1] in game.sightings.listeners(cops[0]))
	cops[1].enter(Building.place("hall_23_north"), 500.0)
	check("three floors apart they do not", not cops[1] in game.sightings.listeners(cops[0]))
	cops[1].mind.senses.forget()
	var it := {by = cops[0], what = "it", who = "", place = cops[0].place, x = 700.0, at = game.traces.now()}
	check("they report it all the same", game.sightings.report(it))
	check("nobody knows it from that", cops[1].mind.senses.last_known(Mind.IT).is_empty())
	for i in 200:
		game.sightings.update(STEP)
	check("and they ask who heard it: " + game.speech.history[-1].words, game.sightings._answers.is_empty() and game.speech.history.size() > 1)
	var asks := game.handsets.checks()
	print("      %s" % [asks.map(func(one: Array) -> String: return one[1])])
	check("they ask for updates and get no answer", asks.size() == 2 and asks[0][0] == asks[1][0])
	var its := game.mimic.calls.radio
	its.has = {"police": INF}
	its.heard.clear()
	game.sightings.send(cops[0], "Ben, Ann. Five.", Speech.LOW, false)
	check("the Mimic is too far away for it as well", its.heard.is_empty())
	its.has.clear()
	var wells := _man("conner", "hall_22_north", 500.0)
	var rynn := _man("james", "hall_22_north", 700.0)
	var reyes := _man("pilot", "hall_26_north", 700.0)
	game.squad.task = Squad.Task.CAMP
	reyes.mind.senses.be_told(Mind.IT, reyes.place, 300.0)
	check("what she knows does not reach them", game.squad.senses.last_known(SoldierSenses.IT).is_empty() and game.squad.senses.last_known(SoldierSenses.IT, reyes))
	game.squad._wary = 0.0
	game.squad.radio._talk.clear()
	game.squad.radio.talk([["conner", "Valkyrie-Two, Wells. Fuel status?"], ["pilot", "No change."]])
	var before := game.speech.history.size()
	_gets("army_radio")
	for i in 400:
		game.squad.radio.update(STEP)
		if not game.squad.radio.is_on():
			break
	var said: Array = game.speech.history.slice(before).map(func(one: Speech.Heard) -> String: return one.words)
	check("and she gives no answer: %s" % [said], said.size() == 2)
	check("he asked twice", said.size() == 2 and not "change" in said[1])
	rynn.enter(Building.place("hall_24_north"), 700.0)
	for man: Soldier in [wells, rynn, reyes]:
		man.does = Soldier.Does.ABOARD


func _tune() -> void:
	await go("office_apartment", 900.0)
	(first(Radio) as Radio).on = false
	var cops := _cops()
	_it("hall_26_north", 300.0)
	for one: Officer in cops:
		one.enter(Building.place("hall_24_north"), one.x)
	var army := _gets("army_radio")
	var before := _heard().length()
	game.sightings.send(cops[0], "Ben, Ann. One.", Speech.LOW, false)
	check("nothing on another frequency", _heard().length() == before)
	game.handsets.tune(army, 482.106)
	check("turned to theirs it is on that channel (%s)" % Handsets.mhz(army), Handsets.channel_on(army) == "police")
	game.sightings.send(cops[0], "Ben, Ann. Two.", Speech.LOW, false)
	check("then it plays them: " + _heard().right(40), _heard().ends_with("Military radio: Ben, Ann. Two."))
	check("a saved game keeps where it is tuned to", "tuned" in SaveGame.ITEM)
	game.handsets.tune(army, 9999.0)
	check("the knob has an end (%s)" % Handsets.mhz(army), Handsets.mhz(army) == "512.000")
	var pocket := _gets("receiver")
	pocket.runs = true
	pocket.charge = 1.0
	check("a pocket radio only hisses at first", Handsets.channel_on(pocket) == "")
	game.handsets.scan(pocket)
	game.sightings.send(cops[0], "Ben, Ann. Three.", Speech.LOW, false)
	check("a scan stops at a voice: %s, %s" % [Handsets.mhz(pocket), _heard().right(32)], Handsets.mhz(pocket) == "482.106" and game.handsets.scans == null and _heard().ends_with("Pocket radio: Ben, Ann. Three."))
	check("it cannot send", not Handsets.can_send(pocket))
	# The Mimic takes one as it is.
	var its := _takes_tuned()
	check("the Mimic gets the frequency that the radio is on", its.has_one("army") and not its.has_one("police"))
	its.has.clear()


func _takes_tuned() -> ItsRadio:
	var its := game.mimic.calls.radio
	its.has.clear()
	var ann := _cops()[0] as Officer
	ann.enter(Building.place("hall_24_north"), 700.0)
	game.alife.lose(ann, null)
	for one in game.carrion.all():
		if one.place == Building.place("hall_24_north"):
			for item: Item in one.body.items:
				if item and item.id == "police_radio" and one.body.name:
					item.tuned = Handsets.TUNED_TO.army
			_it("hall_24_north", one.x + 20.0)
	its._wait = 0.0
	its.mind(STEP)
	return its


## Says the line that begins like that on the screen, and waits until everybody has answered.
func _on_screen(panel: RadioPanel, begins: String) -> Array:
	var before: int = game.handsets.log.get(Handsets.mhz(panel.item), []).size()
	for i in panel.lines.size():
		if (panel.lines[i] as String).begins_with(begins):
			panel.say(i)
			for k in 1200:
				panel._silent_in = maxf(0.0, panel._silent_in)
				game.handsets.update(STEP)
				if game.handsets.replies.is_empty():
					break
			await wait(0.05)
			return game.handsets.log[Handsets.mhz(panel.item)].slice(before).map(func(one: Dictionary) -> String: return ("You: " if one.mine else "") + one.line)
	return ["NOT THERE: %s in %s" % [begins, panel.lines]]


func _panel() -> void:
	await go("office_apartment", 900.0)
	(first(Radio) as Radio).on = false
	game.handsets.log.clear()
	game.handsets.known.clear()
	game.handsets.distrusts_until.clear()
	Careers.chosen = "office"
	var cops := _cops()
	_it("hall_20_north", 300.0)
	var radio := _gets("police_radio")
	game.handsets._next = INF
	game.handsets.press()
	var panel := RadioPanel.current(game)
	check("the radio is on the screen", panel != null)
	cops[0].enter(Building.place("hall_21_north"), 500.0)
	cops[1].enter(Building.place("hall_22_north"), 500.0)
	panel.say(0)
	await wait(2.4)
	check("too far away nobody answers: %s" % [game.handsets.log[Handsets.mhz(radio)].map(func(one: Dictionary) -> String: return one.line)], game.handsets.log[Handsets.mhz(radio)][-1].line == RadioPanel.NOBODY)
	cops[0].enter(Building.place("hall_24_north"), 500.0)
	cops[1].enter(Building.place("hall_23_north"), 900.0)
	var got := await _on_screen(panel, HandsetTalk.CALL)
	print("      %s" % [got])
	check("near enough they ask who it is", got.size() == 2 and got[1] in HandsetTalk.ASKS.police)
	print("      %s" % [await _on_screen(panel, "I live here")])
	got = await _on_screen(panel, HandsetTalk.ALL)
	print("      %s" % [got])
	check("everybody who hears it reports in", got.size() == 3)
	await picture("panel")
	panel.turn_to()
	check("then one of them can be asked by name: " + panel.to_whom(), panel._to in cops)
	var whom := panel._to
	got = await _on_screen(panel, HandsetTalk.CALL)
	check("that one answers: %s" % [got], panel.talk._who == whom and got.size() == 2)
	whom.enter(Building.place("hall_20_north"), 500.0)
	panel.say(panel.lines.find(HandsetTalk.CALL))
	check("not from too far away", panel.talk._who == null and panel._silent_in > 0.0)
	panel._silent_in = -1.0
	var was := Handsets.mhz(radio)
	panel.turn_digit(2, 1)
	check("a click turns the frequency: %s, %s" % [was, Handsets.mhz(radio)], Handsets.mhz(radio) == "483.106")
	panel.say(0)
	check("there nobody hears it", panel._silent_in > 0.0)
	panel._silent_in = -1.0
	panel.clicked(panel._keys()["station:0"].get_center())
	check("back with a click on a known one", Handsets.mhz(radio) == "482.106")
	panel.switch()
	check("off nothing can be said", not panel.can_speak() and not game.handsets.one_for("police"))
	await wait(0.1)
	check("and the button is gone", not game.radio_button.visible)
	panel.close()
	await wait(0.2)


func _button() -> void:
	await go("office_apartment", 900.0)
	_gets("")
	await wait(0.1)
	var button := game.radio_button
	check("no button without a radio", not button.visible)
	var radio := _gets("army_radio")
	await wait(0.1)
	check("one that is on brings it", button.visible)
	var zoom := BagScreen.zoom_for(game.size)
	for with_map: bool in [true, false]:
		Settings.minimap = with_map
		var box := Rect2(button.box().position / zoom, button.box().size / zoom)
		check("beside the map and the test buttons (%s)" % box, not box.intersects(TestConsole.button()) and not box.intersects(TestConsole.speed_button()) and (not with_map or not box.intersects(Rect2(Minimap.AT, Vector2(Minimap.WIDE, Minimap.TALL)))))
	Settings.minimap = true
	await picture("button")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = button.box().get_center()
	button._input(click)
	check("a click shows the radio", RadioPanel.current(game) != null)
	button._input(click)
	await wait(0.1)
	check("another one puts it away", RadioPanel.current(game) == null)
	radio.runs = false
	await wait(0.1)
	check("switched off it is gone", not button.visible)


## Whoever is too far away to hear her does not come up for her.
func _reyes() -> void:
	await go("office_apartment", 900.0)
	_it("hall_20_north", 300.0)
	var squad := game.squad
	var guard := squad.craft_guard
	for silent: bool in [false, true]:
		var wells := _man("conner", "hall_22_north", 500.0)
		var rynn := _man("james", "hall_22_north", 700.0)
		var reyes := _man("pilot", "roof", 500.0)
		squad.outlaw = ""
		squad.task = Squad.Task.CAMP
		guard.is_alone_against = false
		guard._alarm = -1.0
		var how := "she stays silent" if silent else "she calls"
		if silent:
			reyes.does = Soldier.Does.DOWN
			guard._wakes_at = INF
			guard._alarm = 5.0
		else:
			guard.is_attacked("\"I was attacked!\"")
			check("she alone knows it", guard.is_alone_against)
		for i in 1200:
			guard.run(STEP)
		check("%s, and four floors down nobody notices" % how, squad.outlaw == "" and squad.task == Squad.Task.CAMP)
		var kept: Dictionary = guard.to_save()
		guard.from_save(kept)
		wells.enter(Building.place("hall_24_north"), 500.0)
		guard.run(STEP)
		check("%s, and two floors down they do" % how, squad.outlaw == "pilot" and squad.task == Squad.Task.HOSTILE and not guard.is_alone_against)
		rynn.does = Soldier.Does.ABOARD
	squad.outlaw = ""
	squad.task = Squad.Task.CAMP
	guard._alarm = -1.0


func _talk() -> void:
	await go("office_apartment", 900.0)
	var cops := _cops()
	_it("hall_26_north", 300.0)
	_gets("police_radio")
	Careers.chosen = "office"
	game.handsets.known.clear()
	game.handsets.press()
	await wait(0.3)
	check("a key shows the radio", RadioPanel.current(game) != null)
	if RadioPanel.current(game):
		RadioPanel.current(game).close()
	await wait(0.4)
	var talk := HandsetTalk.new(game, "police")
	talk._who = cops[1]
	var got := talk.step(-1)
	print("      %s %s" % [got.says, got.answers])
	check("they ask who it is", got.says in HandsetTalk.ASKS.police and not got.answers.any(func(line: String) -> bool: return "NYPD" in line))
	got = _says(talk, "I live here")
	print("      %s %s" % [got.says, got.answers])
	check("a resident may go on", game.handsets.known.police == "resident" and got.answers.size() > 3)
	cops[1].mind.senses.be_told(Mind.IT, Building.place("hall_23_north"), 300.0)
	print("      %s" % _says(talk, HandsetTalk.NEWS).says)
	print("      %s" % _says(talk, HandsetTalk.WHERE).says)
	print("      %s" % _says(talk, HandsetTalk.NEED).says)
	game.findings.it = {place = Building.place("hall_21_north"), x = 700.0, at = game.traces.now()}
	cops[0].mind.senses.forget()
	talk = HandsetTalk.new(game, "police")
	talk._who = cops[1]
	got = talk.step(-1)
	check("the next time they know the voice", got.says in HandsetTalk.AGAIN)
	got = _says(talk, "I saw it")
	check("what the survivor saw reaches all of them: %s, %s" % [got.says, _where(cops[0])], _where(cops[0]) == ["hall_21_north", 700.0])
	got = _says(talk, "I need help")
	check("they say whether they can come: " + got.says, got.says in [HandsetTalk.COMING.police, HandsetTalk.CANNOT.police])
	await go("hall_22_north", 1400.0)
	game.handsets.asked_help.clear()
	cops[1].mind.senses.forget()
	cops[1].enter(Building.place("hall_22_north"), 500.0)
	cops[1].start(Soldier.Does.STANDS)
	talk = HandsetTalk.new(game, "police")
	talk._who = cops[1]
	talk.step(-1)
	got = _says(talk, "I need help")
	var goal: Array = game.alife.band_of(cops[1]).goal
	check("on the same floor one of them comes: %s, %s" % [got.says, goal], got.says == HandsetTalk.COMING.police and goal[0] == game.level.scene_file_path)
	Careers.chosen = "police"
	game.handsets.known.clear()
	talk = HandsetTalk.new(game, "police")
	talk._who = cops[1]
	got = talk.step(-1)
	check("their detective needs no name: " + got.says, got.says in HandsetTalk.IS_OWN.police and game.handsets.trusts("police") == "own")
	Careers.chosen = "office"
	var caught := 0
	for i in 30:
		game.handsets.known.clear()
		game.handsets.distrusts_until.clear()
		talk = HandsetTalk.new(game, "police")
		talk._who = cops[1]
		talk.step(-1)
		_says(talk, HandsetTalk.LIES.police)
		caught += int(game.handsets.distrusts_until.has("police"))
	check("a false name is noticed more often than not (%d of 30)" % caught, caught > 12 and caught < 29)
	game.handsets.distrusts_until.police = game.traces.now() + 1.0
	talk = HandsetTalk.new(game, "police")
	talk._who = cops[1]
	check("then they no longer talk", talk.step(-1).answers.is_empty())
	game.handsets.distrusts_until.clear()


func _army() -> void:
	await go("office_apartment", 900.0)
	_gets("army_radio")
	_it("hall_20_north", 300.0)
	var wells := _man("conner", "hall_23_north", 500.0)
	var rynn := _man("james", "hall_26_north", 700.0)
	game.squad.task = Squad.Task.CAMP
	game.squad.radio.calls("Doc, Wells. Hall is clear.", wells, "james")
	check("what they say to each other comes out: " + _heard().right(50), _heard().ends_with("Military radio: Doc, Wells. Hall is clear."))
	Careers.chosen = "soldier"
	var talk := HandsetTalk.new(game, "army")
	talk._who = rynn
	var got := talk.step(-1)
	check("they ask first: " + got.says, got.says in HandsetTalk.ASKS.army)
	got = _says(talk, Careers.surname())
	print("      %s %s" % [got.says, got.answers])
	check("a soldier on leave is one of them", game.handsets.known.army == "own")
	check("they answer: " + _says(talk, HandsetTalk.WHERE).says, not talk._answers.has(HandsetTalk.WHERE))
	Careers.chosen = "office"
	game.handsets.known.clear()
	talk = HandsetTalk.new(game, "army")
	talk._who = rynn
	talk.step(-1)
	got = _says(talk, "This is Wells")
	check("nobody passes for one of three: " + got.says, got.answers.is_empty() and game.handsets.distrusts_until.has("army"))
	game.handsets.distrusts_until.clear()


## It stands over an officer who died with a radio.
func _takes() -> ItsRadio:
	var its := game.mimic.calls.radio
	its.has.clear()
	its.heard.clear()
	its.forget_bait()
	var cops := _cops()
	cops[1].enter(Building.place("hall_24_north"), 700.0)
	game.alife.lose(cops[1], null)
	_it("hall_24_north", 1500.0)
	its._wait = 0.0
	its.mind(STEP)
	check("from across the hall it has none", its.has.is_empty())
	for one in game.carrion.all():
		if one.place == Building.place("hall_24_north") and one.body.items.any(func(item: Item) -> bool: return item != null and item.id == "police_radio"):
			game.mimic.x = one.x + 20.0
	its._wait = 0.0
	its.mind(STEP)
	check("over the body it takes it", its.has_one("police") and not its.has_one("army"))
	return its


func _it_() -> void:
	await go("office_apartment", 900.0)
	var its := _takes()
	_gets("police_radio")
	var ann := game.alife.person("ann%d" % pairs) as Officer
	ann.does = Soldier.Does.STANDS
	game.sightings.send(ann, "Kowalski, Boyd. I'm on floor 21.", Speech.LOW, false)
	check("it hears that channel", its.heard.get("police", []) == ["Kowalski, Boyd. I'm on floor 21."])
	var m := game.mimic
	m.state = Mimic.State.ROAM
	m._goal = m.x + 400.0
	m._goal_in = m.place
	its.next_at = 0.0
	its.calls = 0
	var from := m.x
	for i in 30:
		m._live(STEP)
	check("it speaks and walks on: %.0f px, %s" % [absf(m.x - from), _heard().right(80)], its.calls == 1 and absf(m.x - from) > 20.0)
	its.has.clear()
	game.sightings.answers(ann, "Who is this?", 0.1)
	its.next_at = 0.0
	m.state = Mimic.State.ROAM
	its.calls = 0
	its.mind(STEP)
	check("without one it says nothing", its.calls == 0)


func _bait() -> void:
	await go("office_apartment", 900.0)
	var its := _takes()
	var m := game.mimic
	_gets("police_radio")
	m.state = Mimic.State.ROAM
	game.handsets.fooled.is_off = true
	its.speak("police", true)
	game.handsets.fooled.is_off = false
	check("it calls for help out of a room: %s | %s" % [its.bait, _heard().right(90)], not its.bait.is_empty())
	if its.bait.is_empty():
		return
	for i in 50:
		its.mind(STEP)
	check("nobody answers, so it does not go there", not its.goes and m.state != Mimic.State.WAITS_IN)
	var room: String = its.bait.place
	m.senses.forget()
	var talk := HandsetTalk.new(game, "police")
	talk.call_out()
	check("whoever answers has it on the line", talk._is_it and talk.speaker() == m)
	print("      %s" % talk.step(-1).says)
	print("      %s" % _says(talk, HandsetTalk.WHO).says)
	print("      %s" % _says(talk, HandsetTalk.COMES).says)
	check("it does not know from where", m.senses.last_known("player").is_empty())
	its.next_at = INF
	for i in 4000:
		m._live(STEP)
		if its.is_waiting():
			break
	check("then it goes there and waits (%s, %s)" % [m.place, Mimic.State.keys()[m.state]], its.is_waiting() and m.place == room)
	var kept := its.to_save()
	its.from_save(kept)
	check("a saved game keeps that", its.goes and its.bait.place == room)
	for i in 100:
		m._live(STEP)
	game.clock.hour += 1.5
	for i in 20:
		m._live(STEP)
	check("after a while it gives up", not its.goes and m.state != Mimic.State.WAITS_IN)
	# Who says where they are has told it as well.
	_it("hall_24_north", 300.0)
	m.state = Mimic.State.ROAM
	m.sure = 0.0
	m.roused = 0.0
	talk = HandsetTalk.new(game, "police")
	talk._is_it = true
	talk.step(-1)
	_says(talk, "I'm in")
	check("who says where they are gets a visit", m.calls.visit.is_on and m.senses.last_known("player").get("place", "") == game.level.scene_file_path)
	m.calls.visit.end()


## Officers fall for it, less every time.
func _fooled_cops() -> void:
	await go("office_apartment", 900.0)
	var its := _takes()
	var ann := game.alife.person("ann%d" % pairs) as Officer
	ann.enter(Building.place("hall_24_north"), 1200.0)
	var fooled := game.handsets.fooled
	_gets("police_radio")
	fooled.times.clear()
	check("the first time everybody believes it", fooled.chance(ann) == 1.0)
	game.mimic.x = 300.0
	game.mimic.state = Mimic.State.ROAM
	its.heard.police = ["Boyd, Delgado. I'm on floor 24."]
	its.speak("police", true)
	print("      %s, band %s, goal %s" % [its.bait, Band.Wants.keys()[game.alife.band_of(ann).wants], game.alife.band_of(ann).goal])
	check("one of them sets out for that room", game.alife.band_of(ann).goal == [its.bait.place, its.bait.x])
	check("and the Mimic goes there too", its.goes)
	check("the next time half of them", fooled.chance(ann) == 0.5)
	for i in 200:
		game.sightings.update(STEP)
	check("the answer is on the air: " + _heard().right(60), Fooled.COMES.police.any(func(line: String) -> bool: return _heard().ends_with(line) or _heard().ends_with(Interference.break_up(line, Interference.disturbs(game, ann))))) # it stands near her
	var room: String = its.bait.place
	its.forget_bait()
	_it("hall_20_north", 100.0)
	ann.mind.senses.forget()
	for i in 6000:
		game.alife._process(STEP)
		game.handsets.update(STEP)
		game.sightings.update(STEP)
		if fooled.going.is_empty():
			break
	check("they come into the room (%s, %s) and find nobody" % [ann.place, room], ann.place == room)
	fooled.times[ann.id_of()] = 3
	check("an eighth after three times", is_equal_approx(fooled.chance(ann), 0.125))
	var went := 0
	for i in 200:
		game.alife.band_of(ann).want(Band.Wants.REST)
		fooled.times = {ann.id_of(): 1}
		went += int(fooled.hear("police", Building.place("hall_24_north"), 1500.0, 1.0) == Fooled.GOES)
	check("half of the time after once (%d of 200)" % went, went > 70 and went < 130)
	fooled.times = {ann.id_of(): 2}
	its.heard.police = ["Boyd, Delgado. I'm on floor 23, north hall. All quiet."]
	_it("hall_24_north", 300.0)
	its._picks_room("police")
	check("it calls from near the floor that they named (%s)" % its.bait.get("place", ""), its.bait and absi(game.building.floor_of(its.bait.place) - 23) <= 1)
	its.forget_bait()
	var kept := game.handsets.to_save()
	fooled.times.clear()
	game.handsets.from_save(kept)
	check("a saved game keeps that", fooled.times == {ann.id_of(): 2})


func _fooled_army() -> void:
	await go("office_apartment", 900.0)
	var its := game.mimic.calls.radio
	var fooled := game.handsets.fooled
	fooled.times.clear()
	_gets("army_radio")
	for one: Folk in game.alife.alive():
		one.does = Soldier.Does.ABOARD
	var wells := _man("conner", "hall_24_north", 900.0)
	var rynn := _man("james", "hall_24_north", 1100.0)
	game.squad.task = Squad.Task.CAMP
	its.has = {"army": INF}
	its.forget_bait()
	_it("hall_24_north", 300.0)
	game.mimic.state = Mimic.State.ROAM
	its.heard.army = ["Wells, Rynn. I'm on floor 24."] # so it is not behind a barricade
	its.speak("army", true)
	print("      %s, target %s, task %s, solo %s" % [its.bait, game.squad._target, Squad.Task.keys()[game.squad.task], game.squad.sweep.solo])
	check("one of the soldiers sets out for that room", game.squad._target == [its.bait.place, its.bait.x] and its.goes)
	check("only who goes knows better the next time", fooled.times.size() == 1 and fooled.chance(rynn) == 1.0 and fooled.chance(wells) == 0.5)
	var room: String = its.bait.place
	var at: float = its.bait.x
	its.forget_bait()
	_it("hall_20_north", 100.0)
	for i in 6000:
		_soldier_walks(wells)
		if fooled.going.is_empty():
			break
	check("he goes into the room (%s %.0f, %s %.0f)" % [wells.place, wells.x, room, at], wells.place == room)
	for i in 100:
		game.sightings.update(STEP)
	check("and says what he makes of it: " + _heard().right(70), Fooled.NOBODY.army.any(func(line: String) -> bool: return _heard().ends_with(line)))
	# With the Mimic in there first.
	fooled.times.clear()
	game.squad.task = Squad.Task.CAMP
	game.squad.sweep.solo = false
	wells.enter(Building.place("hall_24_north"), 900.0)
	wells.does = Soldier.Does.STANDS
	_it("hall_24_north", 300.0)
	game.mimic.state = Mimic.State.ROAM
	its.heard.army = ["Wells, Rynn. I'm on floor 24."] # so it is not behind a barricade
	its.speak("army", true)
	its.next_at = INF
	game.mimic.place = its.bait.place
	game.mimic.x = its.bait.x
	its.mind(STEP)
	its.do(STEP)
	check("it waits in the room", its.is_waiting())
	var state := game.mimic.state
	for i in 6000:
		_soldier_walks(wells)
		game.mimic._live(STEP)
		state = game.mimic.state
		if state != Mimic.State.WAITS_IN:
			break
	check("who walks in there meets it (%s, %s)" % [wells.place, Mimic.State.keys()[state]], wells.place == its.bait.get("place", wells.place) and wells.place == game.mimic.place and state == Mimic.State.PURSUE)
	game.squad.sweep.solo = false
	game.squad.task = Squad.Task.CAMP


## Only his way there. All the rest of their day stands still.
func _soldier_walks(man: Soldier) -> void:
	if game.squad._target:
		game.squad._go_to_sign(STEP)
	man._for += STEP
	game.squad.breach.run(STEP)
	game.handsets.update(STEP)
	game.sightings.update(STEP)
