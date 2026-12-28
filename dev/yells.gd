extends "res://dev/company.gd"
## Development only: yelling for attention, see Yelling. Who hears it, who calls back, who comes, and the Mimic on other floors.
## After `--`: a part to run only that, or a folder for a picture.

const YELLS := ["keys", "ways", "officer", "comes", "false_spot", "flat", "sees", "soldiers", "army_comes", "stairs", "mimic", "limits"]


func _ready() -> void:
	SaveGame.file = "user://yells_test.save"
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
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in YELLS:
		if what == "" or what == part:
			await _new_start()
			await call("_" + part)
	if what and not what in YELLS:
		await _new_start()
		await _picture(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _new_start() -> void:
	await _fresh()
	if Conversation.current(game):
		Conversation.current(game).close()
		await wait(0.1)
	alife.greetings.from_save({})
	alife.greetings._me_next = INF
	alife.holding.knows_me = true
	game.clock.day = 3
	game.clock.hour = 12.0
	game.yelling = Yelling.new(game)
	for man in squad.men:
		away(man)
	squad.task = Squad.Task.AWAY
	squad.leads.start_over()
	squad.sweep.solo = false
	squad._target = []


func cop(place: String, x: float) -> Officer:
	var one := alife.add({id = "cop_%d" % alife.people.size(), name = "Marcus Boyd", faction = "police", does = "guards", career = "police", gun = "shotgun", careful = 0.0, temper = 0.0}) as Officer
	one.enter(Building.place(place), x)
	one.start(Soldier.Does.STANDS)
	alife.band_of(one).want(Band.Wants.REST)
	return one


## The other end of the hall, where nobody sees me.
func in_the_dark() -> void:
	game.flashlight.on = false
	game.building.live[24] = false


func pass_by(seconds: float, until := Callable()) -> void:
	live(seconds, func() -> bool:
		game.yelling.update(STEP)
		return until.is_valid() and until.call())


func words_of(who: Soldier) -> String:
	for i in range(game.speech.history.size() - 1, -1, -1):
		if game.speech.history[i].person == who:
			return game.speech.history[i].words
	return ""


func called_back() -> bool:
	return game.yelling.heard.values().any(func(one: Dictionary) -> bool: return one.called)


func _keys() -> void:
	var heard := game.speech.history.size()
	var press := InputEventKey.new()
	press.physical_keycode = KEY_Q
	press.pressed = true
	game._unhandled_key_input(press)
	check("Y yells (%s)" % game.speech.last, game.speech.history.size() == heard + 1 and game.speech.last in Yelling.CALLS)
	game._unhandled_key_input(press)
	check("not twice in a row", game.speech.history.size() == heard + 1)
	check("as loud as a voice gets, but no shot", Yelling.LOUD > Threat.YELL_LOUD and Loudness.kind(Yelling.LOUD, true) == Loudness.Kind.LOUDEST)


func _ways() -> void:
	check("a yell gets through more than a door that breaks", Loudness.ways(Yelling.LOUD, true) > Loudness.ways(1.2, true) and Loudness.ways(Yelling.LOUD, true) < Loudness.ways(2.6, true))


func _officer() -> void:
	in_the_dark()
	var one := cop(HALL, 1500.0)
	var asked := 0
	var came := 0
	for i in 40:
		game.yelling = Yelling.new(game)
		one.enter(Building.place(HALL), 1500.0)
		alife.band_of(one).want(Band.Wants.REST)
		game.yelling.yell()
		pass_by(3.0, called_back)
		asked += int(called_back())
		came += int(alife.band_of(one).wants == Band.Wants.LOOK)
	check("an officer who hears it calls back every time (%d of 40)" % asked, asked == 40)
	check("and sometimes goes to look at once (%d of 40)" % came, came > 5 and came < 23)
	print("      ", words_of(one))


func _comes() -> void:
	in_the_dark()
	var one := cop(HALL, 1500.0)
	var came := 0
	for i in 40:
		game.yelling = Yelling.new(game)
		one.enter(Building.place(HALL), 1500.0)
		alife.band_of(one).want(Band.Wants.REST)
		game.yelling.yell()
		pass_by(3.0, called_back)
		game.yelling._rests = 0.0
		check("the second yell is an answer (%s)" % game.speech.last, game.yelling.is_answer()) if i == 0 else null
		game.yelling.yell()
		if i == 0:
			check("with the floor in it (%s)" % game.speech.last, "24" in game.speech.last)
		pass_by(3.0, func() -> bool: return game.yelling._answers.is_empty())
		came += int(alife.band_of(one).wants == Band.Wants.LOOK)
	check("whoever is answered comes most of the time (%d of 40)" % came, came >= 28)
	alife.band_of(one).want(Band.Wants.LOOK, [Building.place(HALL), 600.0])
	pass_by(25.0, func() -> bool: return absf(one.x - 600.0) < 100.0)
	check("and gets there (%d)" % one.x, absf(one.x - 600.0) < 100.0)


## They go to where the voice was.
func _false_spot() -> void:
	in_the_dark()
	var one := cop(HALL, 1500.0)
	var band := alife.band_of(one)
	game.yelling.heard = {band.id: {called = true, comes = true, at = 0.0, place = Building.place(HALL), x = 600.0, who = one, goal = [Building.place(HALL), 600.0]}}
	game.yelling.yell()
	game.survivor.position.x = 60.0
	game.survivor.world_x = 60.0
	pass_by(3.0, func() -> bool: return game.yelling._answers.is_empty())
	check("they come to where the voice was (%s)" % str(band.goal), band.wants == Band.Wants.LOOK and absf(band.goal[1] - 600.0) < 130.0)


func _flat() -> void:
	var one := cop(HALL, 900.0)
	var to := game.yelling._goal({place = Building.place(Flats.HOME), x = 100.0}, one.place)
	check("into no flat, only to its door (%s)" % str(to), to[0] == Building.place(Building.ROOMS[Flats.HOME][1]))


func _sees() -> void:
	var one := cop(HALL, 800.0)
	one.facing = -1.0
	one.mind.senses.be_told("player", one.place, 600.0)
	one.mind.senses._of("player").has_it = true
	game.yelling.yell()
	pass_by(2.5, func() -> bool: return game.yelling._answers.is_empty())
	check("whoever sees me says so (%s)" % words_of(one), words_of(one) in Yelling.POLICE_SEES)


func _soldier_at(x: float) -> Soldier:
	var man: Soldier = squad.called("conner")
	man.enter(Building.place(HALL), x)
	man.does = Soldier.Does.STANDS
	man.mind.senses.forget()
	squad.task = Squad.Task.CAMP
	squad._still_for = 0.0
	squad._stop_wait = 0.0
	return man


func _soldiers() -> void:
	in_the_dark()
	var man := _soldier_at(1500.0)
	var asked := 0
	var came := 0
	for i in 30:
		game.yelling = Yelling.new(game)
		squad.leads.start_over()
		_soldier_at(1500.0)
		game.yelling.yell()
		pass_by(3.0, called_back)
		asked += int(called_back())
		came += int(squad.leads.is_on())
	check("the soldiers call back every time (%d of 30)" % asked, asked == 30)
	check("and sometimes one goes to look (%d of 30)" % came, came > 3 and came < 20)
	print("      ", words_of(man))


func _army_comes() -> void:
	in_the_dark()
	var man := _soldier_at(1500.0)
	squad.cleared = {name = "Me", day = 3}
	var came := 0
	for i in 30:
		game.yelling = Yelling.new(game)
		squad.leads.start_over()
		_soldier_at(1500.0)
		game.yelling.yell()
		pass_by(3.0, called_back)
		game.yelling._rests = 0.0
		game.yelling.yell()
		pass_by(3.0, func() -> bool: return game.yelling._answers.is_empty())
		came += int(squad.leads.is_on())
	check("they come once they are answered, also to somebody they know (%d of 30)" % came, came >= 20)
	game.yelling = Yelling.new(game)
	squad.leads.start_over()
	_soldier_at(900.0)
	game.building.live[24] = true
	game.yelling.heard = {army = {called = true, comes = true, at = 0.0, place = Building.place(HALL), x = 600.0, who = man, goal = [Building.place(HALL), 600.0]}}
	man.mind.senses._of(SoldierSenses.PERSON).has_it = true
	man.x = 800.0
	pass_by(0.1)
	check("before me he asks what I need (%s)" % words_of(man), Yelling.SOLDIERS_MEET.any(func(line: String) -> bool: return words_of(man) in line) and squad._still_for > 5.0)


## From the camp on another floor.
func _stairs() -> void:
	var man := _soldier_at(1500.0)
	man.enter(Building.place("hall_23_south"), 700.0)
	check("a soldier one floor below hears it", not squad.senses.hears(man, Building.place(HALL), 600.0, Yelling.LOUD).is_empty())
	check("and sets out for it", squad.sweep.goes_to_voice(Building.place(HALL), 600.0) and squad.task == Squad.Task.SEARCH and squad._target[0] == Building.place(HALL))
	for i in 12000:
		squad._go_to_sign(STEP)
		man._for += STEP
		if man.does == Soldier.Does.LANDS and man._for > 1.0: # his own frames do not run in here
			man.start(Soldier.Does.STANDS)
		if man.place == Building.place(HALL):
			break
	check("up the stairs (%s, %d, %s, target %s)" % [Building.short(man.place), man.x, Soldier.Does.keys()[man.does], str(squad._target)], man.place == Building.place(HALL))


func _mimic() -> void:
	for each: Array in [["hall_23_south", true], ["hall_22_south", false], ["hall_21_south", false]]:
		mimic.place = Building.place(each[0])
		mimic.x = 900.0
		mimic.state = Mimic.State.ROAM
		mimic.unrest = 0.0
		mimic.calm = 0.0
		var yells := 0
		while yells < 4 and mimic.state != Mimic.State.GO:
			game.yelling._rests = 0.0
			game.yelling.yell()
			yells += 1
		print("      %s: %s after %d, unrest %.2f, looks in %s" % [each[0], Mimic.State.keys()[mimic.state], yells, mimic.unrest, Building.short(mimic.heard_in)])
		check("the Mimic comes from %s, %s" % [each[0], "at once" if each[1] else "but only after a few of them"], mimic.state == Mimic.State.GO and mimic._floor == 24 and (yells == 1) == each[1])
	mimic.state = Mimic.State.AWAY


func _limits() -> void:
	var one := cop("hall_21_south", 900.0)
	game.yelling.yell()
	pass_by(3.0)
	check("nobody answers who is too far off to hear it", game.yelling.heard.is_empty() and words_of(one) == "")
	var near := cop(HALL, 900.0)
	alife.band_of(near).want(Band.Wants.FIGHT)
	game.yelling._rests = 0.0
	game.yelling.yell()
	check("nor in a fight", game.yelling.heard.is_empty())


func _picture(folder: String) -> void:
	game.flashlight.on = true
	game.help.visible = false
	var one := cop(HALL, 860.0)
	one.set_light(true)
	one.facing = -1.0
	game.yelling.yell()
	await wait(0.2)
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(folder + "/yell.png")
	for i in 150:
		game.yelling.update(1.0 / 60.0)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(folder + "/answer.png")
