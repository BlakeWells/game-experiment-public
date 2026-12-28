extends "res://dev/residents_saved.gd"
## Development only: a survivor without an ID in front of the soldiers, see Detention, and the reminder of the blood test,
## see PhoneAlert. After `--`: a part to run only that, or a folder for pictures.

const ORDER_OF := ["cuffs", "moves", "fight", "papers", "stranger", "door", "saved", "infected", "phone", "gun", "officer", "wanted", "masked"]
const HOME := "office_apartment"


func _ready() -> void:
	SaveGame.file = "user://detention_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife]:
		node.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	folder = what if "/" in what else ""
	for part: String in ORDER_OF:
		if what == "" or folder or part in what.split(","):
			seed(5)
			print("  ", part)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## In the hall of floor 26, a few steps from both of them, with no mask and no ID.
func _meet(card := "") -> void:
	if talk():
		talk().close()
	for i in 60: # shot by the last one: until they wake up at home
		if not game._dying:
			break
		await wait(0.5)
	_set_up()
	alife.remove(one)
	one = put("test_%d" % randi(), "survivors", "hall_23", 300.0, {}) as Civilian # only for the log
	squad.outlaw = ""
	squad.cleared = {}
	squad.distrusts_until = 0.0
	squad._id_until = 0.0
	squad.screening.end()
	squad.screening.infected = false
	squad.detention.step = Detention.Step.NONE
	squad.detention.knows_face = false
	squad.detention.is_banned = false
	squad.gun_law._since_fight = INF
	Careers.chosen = Careers.DEFAULT
	squad.escort.cuffs.take_off(false)
	squad.senses.forget()
	game.needs.levels.health = 1.0
	game.factions.all.military.standing = 0.0
	game.inventory.lose("id_card")
	game.inventory.lose("other_id")
	game.inventory.lose("p12")
	game.inventory.worn[Item.SLOTS.find("face")] = null
	game.flashlight.on = true
	if card:
		game.inventory.pockets[0] = Item.new(card)
	await game.get_tree().process_frame
	game.resume(Building.place(CAMP), 900.0)
	await wait(0.3)
	for i in 20:
		if not game.is_between_places():
			break
		await wait(0.2)


## They have shot enough.
func _calm() -> void:
	squad.outlaw = ""
	squad._go(Squad.Task.CAMP)
	game.bullets.flying.clear()
	game.needs.levels.health = 1.0


func talk() -> Conversation:
	return Conversation.current(game)


func asked() -> bool:
	var got := goes(40.0, func() -> bool: return talk() != null)
	if not got:
		print("      nobody asks: %s, %s, %s" % [Squad.Task.keys()[squad.task], squad.senses.words(james), squad.senses.words(conner)])
	return got


func says(words: String) -> bool:
	var at := talk()._answers.find_custom(func(one_of: String) -> bool: return words in one_of) if talk() else -1
	if at < 0:
		return false
	talk().pick(at)
	return true


func task_is(which: Squad.Task) -> bool:
	return squad.task == which


## Up to the needle, which needs frames.
func pricked() -> bool:
	if not goes(40.0, func() -> bool: return Handwork.is_going_on()):
		return false
	await picture("needle")
	Handwork.current.stop()
	squad.detention._has_blood(squad.detention._tester())
	return true


func picture(called: String) -> void:
	if folder:
		await wait(0.5)
		get_window().get_texture().get_image().save_png(folder.path_join("detention_%s.png" % called))


func _cuffs() -> void:
	await _meet()
	check("nobody shoots at a bare face", goes(3.0) and squad.outlaw == "" and not task_is(Squad.Task.HOSTILE))
	check("they ask for an ID", asked())
	check("there is none", says("I don't have one"))
	check("they hold whoever says so", task_is(Squad.Task.DETAIN) and "move" in " ".join(talk()._says))
	await picture("hold")
	check("and put handcuffs on", goes(20.0, func() -> bool: return squad.escort.cuffs.is_on) and game.survivor.bound)
	await picture("cuffs")
	check("a needle", await pricked())
	check("a strip that takes a moment", goes(4.0) and squad.detention.step == Detention.Step.RESULT)
	check("clean: the cuffs come off", goes(20.0, squad.detention.is_sent) and not game.survivor.bound)
	await picture("sent")
	check("nobody shoots on the way home", goes(30.0) and squad.outlaw == "" and not squad.detention.is_banned)
	check("and nobody asks again", talk() == null)
	squad.check_at(conner)
	check("they do not talk either", talk() == null and squad.outlaw == "")
	Senses.saw_leave(game, "player", Building.place(CAMP), 900.0, Building.place(HOME), 700.0)
	game.resume(Building.place(HOME), 700.0)
	for man: Soldier in squad.men:
		man.mind.senses.be_told("player", Building.place(HOME), 700.0)
	goes(1.0)
	check("they know that somebody is home", squad.detention.is_banned)
	game.resume(Building.place(CAMP), clampf(conner.x + 150.0 * conner.facing, 200.0, 1500.0))
	await wait(0.2)
	check("out again: they shoot", goes(20.0, func() -> bool: return task_is(Squad.Task.HOSTILE)) and squad.outlaw == "no_id")
	check("which costs no good name", game.factions.all.military.standing > -0.5)
	_calm()
	await _meet()
	asked()
	says("I don't have one")
	goes(20.0, func() -> bool: return squad.escort.cuffs.is_on)
	await pricked()
	goes(20.0, squad.detention.is_sent)
	squad.senses.are_off = true
	game.clock.advance(Detention.TO_GET_HOME + Detention.LAST_CALL + 0.05)
	squad._last = game.traces.now()
	goes(0.5)
	squad.senses.are_off = false
	check("or when there was time enough", squad.detention.is_banned)
	_calm()


func _infected() -> void:
	await _meet()
	asked()
	says("I don't have one")
	squad.screening.infected = true
	goes(20.0, func() -> bool: return squad.escort.cuffs.is_on)
	check("the needle", await pricked())
	var shoot := goes(20.0, func() -> bool: return task_is(Squad.Task.HOSTILE))
	check("they shoot", shoot and squad.outlaw == "infected")
	var health: float = game.needs.levels.health
	check("and hit", goes(12.0, func() -> bool: return game.needs.levels.health < health or game._dying))


func _moves() -> void:
	await _meet()
	asked()
	says("I don't have one")
	goes(5.0)
	for i in 2:
		game.survivor.place(game.survivor.world_x + 60.0)
		goes(2.5)
		check("told to stand still, %d" % (i + 1), task_is(Squad.Task.DETAIN) and squad.detention._told == i + 1)
	game.survivor.place(game.survivor.world_x + 60.0)
	goes(1.0, func() -> bool: return squad.outlaw != "")
	check("the third time they shoot", squad.outlaw == "runaway")
	_calm()


## It comes in between: nobody is blamed for running from that.
func _fight() -> void:
	await _meet()
	asked()
	says("I don't have one")
	goes(5.0)
	squad._go(Squad.Task.CONTACT)
	goes(0.2)
	squad._go(Squad.Task.CAMP)
	goes(0.2)
	check("they let go of whoever they held", not squad.detention.is_holding() and squad.outlaw == "")


func _papers() -> void:
	await _meet("id_card")
	asked()
	check("whoever has one shows it", says("Here is my ID"))
	var check_now := squad.last_check
	check_now.questions_left = 1
	var good := check_now._options.find_custom(func(one_of: Array) -> bool: return one_of[1] is int and one_of[1] >= 2)
	talk().pick(good)
	check("known", squad.is_cleared() and squad.detention.knows_face)
	talk().close()
	game.inventory.lose("id_card")
	squad.cleared = {}
	check("later they only wait for it", not squad.detention.can_hold())


func _stranger() -> void:
	await _meet("other_id:Vera Lindqvist")
	asked()
	check("somebody else's ID can be shown", says("Vera"))
	check("and is no use", task_is(Squad.Task.DETAIN) and "not your face" in " ".join(talk()._says))


## Banned, and then the ID turns up: held up to the peephole it ends that.
func _door() -> void:
	await _meet()
	squad.detention.step = Detention.Step.SENT
	squad.detention.is_banned = true
	squad.outlaw = "no_id"
	squad._door = HOME
	squad._answered_through_door(conner)
	check("without one the door stays shut", talk() == null)
	game.inventory.pockets[0] = Item.new("id_card")
	squad._answered_through_door(conner)
	check("with one they talk", talk() != null and says("peephole"))
	squad.last_check.passed.emit()
	check("and all is well again", squad.outlaw == "" and squad.is_cleared() and not squad.detention.is_sent())
	talk().close()


func _saved() -> void:
	await _meet()
	squad.detention.step = Detention.Step.SENT
	squad.detention.is_banned = true
	var kept: Dictionary = JSON.parse_string(JSON.stringify(squad.detention.to_save()))
	squad.detention.step = Detention.Step.NONE
	squad.detention.is_banned = false
	squad.detention.from_save(kept)
	check("a saved game keeps the order", squad.detention.is_sent() and squad.detention.is_banned)
	squad.detention.step = Detention.Step.TEST
	kept = squad.detention.to_save()
	squad.escort.cuffs.put_on(false)
	squad.detention.from_save(kept)
	check("but nobody wakes up in handcuffs", not squad.escort.cuffs.is_on and not squad.detention.is_holding())


func _phone() -> void:
	await _meet()
	game.inventory.lose("phone")
	game.inventory.pockets[1] = Item.new("phone")
	var alert := game.phone_alert
	await wait(0.2)
	alert.told.clear()
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
	squad.screening.begin()
	squad.screening._took_blood(james)
	await wait(0.6)
	check("three hours", absf(squad.screening.left() - 3.0) < 0.05 and PhoneAlert.test_words(game) == "Blood test: 3 h left")
	check("the phone says so", alert.told.size() == 1 and alert.visible)
	await picture("alert")
	game.open_phone()
	await picture("home_screen")
	game.bag_screen.close()
	game.clock.advance(2.1)
	await wait(0.3)
	check("an hour before", alert.told.size() == 2 and " min" in alert.told[1])
	game.clock.advance(1.0)
	await wait(0.3)
	check("and when it is time", alert.told.size() == 3 and "Rynn" in alert.told[2])
	game.clock.advance(1.05)
	await wait(0.3)
	check("and every hour after that", alert.told.size() == 4)
	check("one sample is enough", squad.screening.is_ready() and squad.screening.read_by(james) == "clean" and squad.screening.is_clean())
	await wait(0.3)
	check("then it is quiet", PhoneAlert.test_words(game) == "" and alert.told.size() == 4)


## A gun in the hand is enough, with an ID too. In the pocket nobody sees it.
func _gun() -> void:
	await _meet("id_card")
	game.inventory.pockets[1] = Item.new("p12")
	check("nobody minds a gun in the pocket", goes(4.0) and squad.outlaw == "")
	if talk():
		talk().close()
	_draw_gun()
	check("in the hand they shoot", goes(6.0, func() -> bool: return task_is(Squad.Task.HOSTILE)) and squad.outlaw == "armed")
	await picture("gun")
	check("and hit", goes(15.0, func() -> bool: return game.needs.levels.health < 1.0))
	game.needs.levels.health = 1.0
	_put_gun_away()
	check("put away, they hold their fire", goes(6.0, func() -> bool: return squad.outlaw == "") and not task_is(Squad.Task.HOSTILE))
	game.needs.levels.health = 1.0
	check("and ask", asked())
	await _meet()
	_draw_gun()
	goes(6.0, func() -> bool: return task_is(Squad.Task.HOSTILE))
	squad.was_shot(conner)
	_put_gun_away()
	check("whoever shoots back gets no such chance", goes(3.0) and squad.outlaw == "pilot")
	_calm()


func _draw_gun() -> void:
	game.inventory.lose("p12")
	game.inventory.hands[0] = Item.new("p12")
	game.throwing.item = game.inventory.hands[0]


func _put_gun_away() -> void:
	game.throwing.item = null
	game.inventory.lose("p12")
	game.inventory.pockets[1] = Item.new("p12")


func _officer() -> void:
	await _meet("id_card")
	Careers.chosen = "police"
	var jacket := Item.SLOTS.find("jacket")
	var wore: Item = game.inventory.worn[jacket]
	game.inventory.worn[jacket] = Item.new("police_vest")
	_draw_gun()
	check("a police officer may hold one", goes(5.0) and squad.outlaw == "")
	game.inventory.worn[jacket] = Item.new("jacket")
	check("but not in plain clothes", goes(6.0, func() -> bool: return squad.outlaw == "armed"))
	game.inventory.worn[jacket] = wore
	_put_gun_away()
	_calm()


func _wanted() -> void:
	await _meet()
	Careers.chosen = "hacker"
	check("they know the face", goes(20.0, squad.detention.is_holding) and task_is(Squad.Task.DETAIN))
	await picture("wanted")
	await _to_the_end()


func _masked() -> void:
	await _meet()
	Careers.chosen = "criminal"
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("balaclava")
	check("with a mask on they ask", asked() and says("I don't have one"))
	check("then it comes off", goes(20.0, func() -> bool: return game.inventory.wearing("face") == null) and squad.escort.cuffs.is_on)
	await _to_the_end()


func _to_the_end() -> void:
	check("the needle", await pricked())
	check("clean means arrest", goes(20.0, func() -> bool: return squad.detention.step == Detention.Step.ARREST))
	check("and that is the end", goes(8.0, func() -> bool: return game.get_children().any(func(node: Node) -> bool: return node is Ending)))
	for node in game.get_children():
		if node is Ending:
			node.free()
	get_tree().paused = false
	Careers.chosen = Careers.DEFAULT
