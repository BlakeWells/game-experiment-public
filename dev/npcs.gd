extends "res://dev/console.gd"
## Development only: the page NPCs of the test console: it opens the screen for watching, with the list of everybody
## who lives, and everybody has words for what they do and why. After `--`: a folder for pictures, then `words` for the
## words of every state there is, or nothing for all of it.

var stays := {}


func _ready() -> void:
	SaveGame.file = "user://npcs_test.save"
	Settings.developer_keys = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = load("res://scenes/main.tscn").instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	c = game.console
	TestConsole.stops = true
	await _come_all()
	await _is_complete()
	if OS.get_cmdline_user_args()[-1] != "words":
		await _page()
		await _watching()
	_every_state()
	print("WRONG in total: %d" % bad)
	get_tree().paused = false
	get_tree().quit()


## The mimic, the soldiers in their camp with the pilot on the roof, a civilian, somebody with a gun, a refugee, a convert.
func _come_all() -> void:
	game.clock.day = 5
	game.clock.hour = 9.5
	game.mimic.settle()
	game.flight._back_at = 0.0
	game.flight.stay(Flight.STAYS)
	game.flight._go(Flight.State.LANDED)
	var squad := game.squad
	squad._step_out()
	game.building.camp = true
	for i in squad.men.size():
		squad.men[i].enter(Building.place(Squad.WINDOW[0]), Squad.WINDOW[1] + 60.0 * i)
		squad.men[i].start(Soldier.Does.STANDS)
	squad._go(Squad.Task.CAMP)
	var guest := Refugee.new() # the game itself has none now
	guest.setup(game, squad, "Mabel Test", "james") # for the numbers
	guest.look = "nurse"
	game.world.add_child(guest)
	squad.guests.all.append(guest)
	squad.guests.settle(guest)
	game.alife.add({id = "test_civilian", name = "Walter Test", faction = "survivors", home = "apt_2404", does = "settles", career = "chef"})
	c._make_trial()
	game.alife.add({id = "trial_guard", name = "Red Guard", faction = "red", does = "roams", gun = "colt", career = "nurse"})
	for one in game.alife.people:
		if one.place == "":
			game.alife._comes(one)
	game.converts.make(24)
	await wait(1.5)


func _is_complete() -> void:
	var all := Behavior.everybody(game)
	var kinds := {}
	for who: Object in all:
		var told := Behavior.of(game, who)
		kinds[told.kind] = true
		print("%s (%s): %s / %s" % [told.name, told.kind, told.doing, told.why])
		for row: Array in told.rows:
			print("      %s: %s" % row)
	for kind: String in ["the Father", "soldier", "pilot", "civilian", "resident", "refugee", Behavior.ITS_SIDE]:
		check("there is a %s" % kind, kinds.has(kind))
	check("nobody twice", all.size() == all.filter(func(who: Object) -> bool: return all.count(who) == 1).size())
	var man := game.squad.called("conner")
	man.enter(Building.place(Squad.SHAFT[0]), Squad.SHAFT[1] - 40.0)
	man.start(Soldier.Does.WORKS)
	game.building.lift_work = 4.0
	var told := Behavior.of(game, man)
	check("the elevator: %s" % told.doing, told.doing == "Repairing the elevator, 80% done")
	game.squad.leads.now = {place = man.place, x = man.x - 200.0, kind = "run", side = -1.0, at = 0.0, who = "person"}
	man.start(Soldier.Does.WALKS)
	told = Behavior.of(game, game.squad.leads.follower())
	check("a trail: %s" % told.doing, told.doing == "Following your skid marks to the left")
	game.squad.leads.drop()


func in_list(row: Rect2) -> Rect2:
	return Rect2(row.position + game.spectator.list.position, row.size)


func _page() -> void:
	c.open()
	check("the last tab is inside", c.tab(TestConsole.TOPICS.size() - 1).end.x <= c.box().end.x)
	await hit(c.tab(TestConsole.TOPICS.find(TestConsole.NPCS)))
	await wait(0.4)
	var all := Behavior.everybody(game)
	var s := game.spectator
	check("NPCs closes the console and shows everybody beside the first of them", not c.is_open() and not get_tree().paused and s.watched() == all[0] and s.list.visible and s.left.visible and s.right.visible)
	await picture("npcs_mimic")
	for who: Object in [game.squad.men[0], game.alife.person("test_civilian")]:
		await hit(in_list(s.list.row(all.find(who))))
		await wait(0.3)
		check("a click watches %s, and the panels stay" % who.called, s.watched() == who and s.left.visible and s.right.visible and game.shown_place() == who.place)
	await tap(KEY_DOWN)
	check("the down key goes to the next in the list", s.watched() == all[all.find(game.alife.person("test_civilian")) + 1])
	await tap(KEY_UP)
	check("up is back", s.watched() == game.alife.person("test_civilian"))


func _watching() -> void:
	var man := game.alife.person("test_civilian")
	var s := game.spectator
	await tap(KEY_SPACE)
	await wait(0.2)
	var hour := game.clock.hour
	check("Space stops time", get_tree().paused and s.holds)
	await hit(in_list(s.list.row(1)))
	await wait(0.4)
	check("and others can be watched meanwhile, in their place", get_tree().paused and s.watched() == game.squad.men[0] and game.shown_place() == game.squad.men[0].place and game.clock.hour - hour < 0.02)
	await picture("npcs_stopped")
	check("the console button is not on top of the name", TestConsole.button().end.x <= 58.0)
	c.open()
	c.close()
	await wait(0.1)
	check("also after the console was open", get_tree().paused)
	await tap(KEY_ESCAPE)
	await wait(0.1)
	check("Esc goes back to me, and time goes on", not s.is_on() and not get_tree().paused and game.survivor.visible)
	c.open()
	await hit(c.tab(TestConsole.TOPICS.find(TestConsole.NPCS)))
	check("it begins with whoever was watched last", s.watched() == game.squad.men[0])
	await tap(KEY_L)
	await wait(0.1)
	check("L puts the list away", not s.list.visible and s.left.visible)
	await tap(KEY_L)
	s.follow(man)
	await tap(KEY_TAB)
	check("Tab hides the panels beside the picture", not s.shows and not game.bag_screen.visible)
	await tap(KEY_TAB)
	await wait(0.2)
	check("and shows them again", s.shows and s.left.visible and s.list.visible)
	await wait(0.3)
	await picture("npcs_beside")
	var before := game.spectator.watched()
	await tap(KEY_RIGHT)
	check("right is the next one", game.spectator.watched() != before)
	await tap(KEY_LEFT)
	check("left is back", game.spectator.watched() == before)
	var all := game.squad.men.duplicate()
	game.spectator.follow(all[1])
	await wait(0.2)
	game.squad._lose(all[0])
	await wait(0.2)
	check("when another one dies it stays with the same", game.spectator.watched() == all[1])
	await tap(KEY_ESCAPE)
	check("Esc ends it", not game.spectator.is_on())


## Every state of everybody has words, and none of them fails.
func _every_state() -> void:
	var mimic := game.mimic
	var was := mimic.state
	for key: String in Mimic.State:
		check("words for the mimic's %s" % key, key == "AWAY" or Behavior.IT_DOES.has(key))
		mimic.state = Mimic.State[key]
		if key != "AWAY":
			_is_told(mimic, key)
	mimic.state = was
	var one: Convert = game.converts.alive()[0]
	for key: String in Convert.Does:
		check("words for the convert's %s" % key, key == "DEAD" or Behavior.CONVERT_DOES.has(key))
		one.does = Convert.Does[key]
		_is_told(one, key)
	var squad := game.squad
	for task: String in Squad.Task:
		squad.task = Squad.Task[task]
		for key: String in Soldier.Does:
			for man in squad.everybody():
				var does := man.does
				man.does = Soldier.Does[key]
				_is_told(man, task + " " + key)
				man.does = does
	var band := game.alife.band_of(game.alife.person("test_civilian"))
	var first := band.leader()
	for deed: String in Deeds.ALL:
		check("words for %s" % deed, Behavior.DEEDS.has(deed))
	for wants: String in Band.Wants:
		band.wants = Band.Wants[wants]
		band.goal = [Building.place("hall_24_south"), 300.0]
		for deed: String in Deeds.ALL:
			band.living.job = {deed = deed, place = band.goal[0], x = 300.0, there = wants == "DO"}
			_is_told(first, wants + " " + deed)
		band.living.job = {}
		band.goal = []
		_is_told(first, wants)


func _is_told(who: Object, what: String) -> void:
	var told := Behavior.of(game, who)
	if told.is_empty() or told.doing == "" or told.doing.contains("%s"):
		check("%s says something" % what, false)
