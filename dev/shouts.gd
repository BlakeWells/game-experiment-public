extends "res://dev/gunpoint.gd"
## Development only: what I yell at whoever I aim at, and what they do about it. See Shouts.
## After `--`: a part to run only that, or a folder for pictures.

const SHOUT_PARTS := ["keys", "aims", "stops", "odds", "down", "refuses", "home", "stranger", "pockets", "gives_up", "monster", "convert", "false_one", "police", "colleague", "soldiers", "hears", "kept", "talks", "talks_up", "talks_convert"]


func _ready() -> void:
	SaveGame.file = "user://shouts_test.save"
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
	game.set_process(false) # it would read the real mouse
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in SHOUT_PARTS:
		if what == "" or what == part:
			await _start_anew()
			await call("_" + part)
	if what and not what in SHOUT_PARTS:
		await _shout_shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _start_anew() -> void:
	game.set_process(true)
	await _fresh()
	game.set_process(false)
	_light()
	_drop_weapons()
	for it: Convert in game.converts.alive():
		it.place = ""
	for man in squad.men:
		away(man)
	alife.gunpoint._of.clear()
	alife.gunpoint._quiet = 0.0
	alife.shouts._of.clear()
	alife.greetings.from_save({})
	alife.greetings._me_next = INF
	game.yelling = Yelling.new(game)
	game.survivor.facing = 1.0
	game.looks_closely = false
	_lower()
	_end_talk()


func _light() -> void:
	var hall := Building.place(HALL)
	game.building.plugs[hall] = true
	for node in game.place_called(hall).get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = true
	game._mind_power()


## As if the mouse were on them.
func _look_at(one: Object) -> void:
	game.aim = Vector2(Alife.x_of(one), game.bullets.body_of(one).get_center().y)


func _press() -> void:
	game.yelling._rests = 0.0
	var press := InputEventKey.new()
	press.physical_keycode = KEY_Q
	press.pressed = true
	game._unhandled_key_input(press)
	var up := press.duplicate() as InputEventKey
	up.pressed = false
	game._unhandled_key_input(up)


func _with_eyes(one: Object) -> void:
	game.looks_closely = true
	_look_at(one)
	_press()


func _with_gun(one: Object) -> void:
	game.looks_closely = false
	_in_hand()
	_point()
	_look_at(one)
	_press()


func _all_of(which: Dictionary, order: String) -> bool:
	return game.speech.last in which[order]


func _obeys(one: Person, order: Callable, until: Callable) -> bool:
	for i in 12:
		order.call(one)
		live(1.5, until)
		if until.call():
			return true
	return false


func _keys() -> void:
	_press()
	check("Q alone yells for somebody as before (%s)" % game.speech.last, game.speech.last in Yelling.CALLS)
	var one := _before_me()
	_press()
	check("also with somebody there at whom I do not aim", game.speech.last in Yelling.CALLS and alife.shouts._of.is_empty())
	_with_eyes(one)
	check("aimed at with nothing in the hands: %s" % game.speech.last, _all_of(ShoutTalk.MINE, "STOP"))
	_with_gun(one)
	check("with a gun: %s" % game.speech.last, _all_of(ShoutTalk.MINE, "DOWN"))
	one.yields.set_at_once(Surrender.Pose.LIES)
	_with_gun(one)
	check("on the ground: %s" % game.speech.last, _all_of(ShoutTalk.MINE, "HOME"))
	_lower()
	_in_hand(false)
	_with_eyes(one)
	check("on the ground without a gun too: %s" % game.speech.last, _all_of(ShoutTalk.MINE, "HOME"))


func _aims() -> void:
	var near := _before_me(700.0)
	var far := _before_me(900.0)
	game.looks_closely = true
	_look_at(far)
	check("the eyes pick whoever the mouse is on", alife.shouts.target() == far)
	game.aim.x = 800.0
	check("and nobody in between", alife.shouts.target() == null)
	game.looks_closely = false
	_in_hand()
	_point()
	check("the barrel picks the first one before it", alife.shouts.target() == near)
	_look_at(far)
	check("unless the mouse is on the other", alife.shouts.target() == far)
	game.survivor.facing = -1.0
	check("nobody behind me", alife.shouts.target() == null)


func _stops() -> void:
	var one := _before_me(760.0, {brave = 0.3, temper = 0.1})
	one.living().band.want(Band.Wants.ROAM, [Building.place(HALL), 1500.0])
	check("somebody walks along the hall and stops for my voice", _obeys(one, _with_eyes, func() -> bool: return alife.shouts.holds(one)))
	var at := one.x
	live(3.0)
	check("they stand there and look at me: %s" % one.says, absf(one.x - at) < 1.0 and one.facing == signf(game.survivor.world_x - one.x))
	check("they do not like to be yelled at (%d), but it is no threat" % opinion(one), opinion(one) < 0.0 and opinion(one) > -13.0)
	live(Shouts.STANDS_FOR)
	check("and after a while they go on", not alife.shouts.holds(one))
	var friend := _before_me(800.0)
	friend.mind.opinions.remember("saved", "player")
	var before := opinion(friend)
	_obeys(friend, _with_eyes, func() -> bool: return alife.shouts.holds(friend))
	check("a friend stops and holds nothing against me: %s" % friend.says, alife.shouts.holds(friend) and opinion(friend) >= before - 0.1)


func _odds() -> void:
	var before := Flats.seed_now
	var stop := []
	var lie := []
	for i in 8:
		Flats.seed_now = 1000 + i
		for about: Dictionary in Civilians.roll():
			var one := alife.add(about) as Civilian
			if one == null:
				continue
			one.place = Building.place(HALL)
			one.x = 740.0
			stop.append(alife.shouts.chance_to_stop(one))
			lie.append(Shouts.chance_to_lie(alife.gunpoint.choose(one), 1))
			one.place = ""
		_clear_all()
	Flats.seed_now = before
	var mean := func(all: Array) -> float: return all.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) / all.size()
	print("      of %d dealt residents: %d%% stop for my voice, %d%% get down for my gun the first time" % [stop.size(), mean.call(stop) * 100.0, mean.call(lie) * 100.0])
	check("most stop, more get down for a gun than not, and never all", mean.call(stop) > 0.45 and mean.call(stop) < 0.85 and mean.call(lie) > 0.5 and mean.call(lie) < 0.95)
	check("saying it again helps, but not with whoever draws", Shouts.chance_to_lie(Gunpoint.Way.YELLS, 2) > Shouts.chance_to_lie(Gunpoint.Way.YELLS, 1) and Shouts.chance_to_lie(Gunpoint.Way.DRAWS, 9) == 0.0)


func _get_down(one: Person) -> bool:
	return _obeys(one, _with_gun, func() -> bool: return alife.shouts.has_down(one))


func _down() -> void:
	var one := _before_me(740.0, {brave = 0.3})
	_get_down(one)
	check("with a gun they get down: %s" % one.says, alife.shouts.has_down(one))
	live(3.0)
	check("flat on the ground", one.yields.is_lying() and one.yields.is_there())
	check("it counts as a threat with a weapon, once (%d)" % opinion(one), opinion(one) <= -20.0 and opinion(one) > -34.0)
	var at := one.x
	live(12.0)
	check("they stay there while I stand over them with it", one.yields.is_lying() and one.x == at and one.place == Building.place(HALL))
	_lower()
	_in_hand(false)
	live(Shouts.LIES_FOR + 6.0)
	check("without me they get up some time later", not one.yields.is_down())


func _refuses() -> void:
	var armed := _before_me(740.0, {gun = "p12", brave = 0.5, temper = 0.1})
	var downs := 0
	for i in 20:
		alife.shouts._of.clear()
		armed.yields.set_at_once(Surrender.Pose.STANDS)
		_with_gun(armed)
		live(0.8)
		downs += int(alife.shouts.has_down(armed))
	check("whoever has a gun too hardly ever gets down (%d of 20)" % downs, downs < 9)


func _home() -> void:
	var one := _before_me(740.0, {brave = 0.3}, HOME)
	var home := one.living().home_path()
	_get_down(one)
	live(3.0)
	_with_gun(one)
	live(0.8)
	check("told to run home: %s" % one.says, one.says in ShoutTalk.GOES)
	var took := live(8.0, func() -> bool: return not one.yields.is_down() and one.living().job.get("deed", "") == "go_home")
	check("they get up and set off (%.1f s), with the gun still on them" % took, one.living().job.get("runs", false))
	took = live(120.0, func() -> bool: return one.place == home)
	check("and run to their apartment %s (%d s)" % [Building.short(home), took], one.place == home)
	check("where they stay for a while", game.requests.is_told_inside(one))
	_lower()
	_in_hand(false)
	live(40.0)
	check("really", one.place == home)


func _stranger() -> void:
	var one := one_who("settles", HALL, 740.0, {brave = 0.3}, "")
	looks_at_me(one)
	_get_down(one)
	live(3.0)
	_with_gun(one)
	live(5.0)
	var took := live(90.0, func() -> bool: return one.place != Building.place(HALL))
	check("whoever has no home at least gets away from here (%d s)" % took, one.place != Building.place(HALL))


func _pockets() -> void:
	var one := _before_me(660.0, {brave = 0.3})
	_get_down(one)
	live(3.0)
	check("whoever lies there can be searched", game.frisk.can_search(one))
	alife.gunpoint.is_searched(one, false)
	live(4.0)
	check("and gets up after that", not one.yields.is_down())


func _gives_up() -> void:
	var one := _before_me(740.0, {brave = 0.3})
	one.yields.set_at_once(Surrender.Pose.LIES)
	live(Shouts.LIES_FOR + 8.0)
	check("nobody lies there for ever, such as after loading", not one.yields.is_down())


func _monster() -> void:
	var one := _before_me(740.0, {brave = 0.3})
	_get_down(one)
	live(3.0)
	alife.band_of(one).want(Band.Wants.FLEE)
	alife.shouts.run(0.1)
	check("from the Mimic they get up and run without asking me", one.yields.pose == Surrender.Pose.STANDS and not alife.shouts.holds(one))


func _fake(x := 740.0) -> Convert:
	var it: Convert = game.converts.make(24)
	it.enter(Building.place(HALL), x)
	it.start(Convert.Does.BEGS)
	it.asks_from = 0.0
	it.facing = -1.0
	return it


func _it_lives(it: Convert, seconds: float, until := Callable()) -> float:
	var at := 0.0
	while at < seconds and not (until.is_valid() and until.call()):
		it.mind.senses._of("player").has_it = true
		if not alife.shouts._of.has(it.id_of()):
			it._for = 0.0
		alife.gunpoint.run(0.05)
		alife.shouts.run(0.05)
		it.live(0.05)
		at += 0.05
	return at


func _convert() -> void:
	var it := _fake()
	check("a convert can be yelled at like anybody", it.prompt() == "Talk")
	for i in 15:
		_with_eyes(it)
		_it_lives(it, 1.0)
		if alife.shouts.holds(it):
			break
	var all := ShoutTalk.STOPS + ShoutTalk.STOPS_SCARED + ShoutTalk.WALKS_ON
	var said := game.speech.history.slice(-6).map(func(one: Object) -> String: return one.words)
	check("it stops too, in the same words: %s" % [said], alife.shouts.holds(it) and said.any(func(words: String) -> bool: return words in all))
	for i in 15:
		_with_gun(it)
		_it_lives(it, 1.0)
		if alife.shouts.has_down(it):
			break
	_it_lives(it, 3.0)
	check("it gets down like a person: %s" % game.speech.last, it.yields.is_lying() and not it.is_open() and game.speech.last in ShoutTalk.LIES)
	_with_gun(it)
	_it_lives(it, 1.0)
	check("told to go home it says yes: %s" % game.speech.last, game.speech.last in ShoutTalk.GOES)
	var from := it.x
	_it_lives(it, 6.0)
	check("and runs, no slower than a person (%d pixels in 6 s)" % absf(it.x - from), it.place != Building.place(HALL) or absf(it.x - from) > 300.0)
	check("with its face shut", not it.is_open())
	_it_lives(it, 20.0)
	check("later it goes on as before", not alife.shouts._of.has(it.id_of()))
	it.place = ""


func _false_one() -> void:
	mimic.place = Building.place(HALL)
	mimic.x = 760.0
	mimic.state = Mimic.State.ROAM
	mimic.ruse = "stroll"
	mimic.turned = 0.0
	mimic.neighbour.follow()
	mimic._greeted = 0
	_with_eyes(mimic.neighbour)
	check("the false neighbour turns to me: %s" % game.speech.last, mimic._greeted == 1 and _all_of(ShoutTalk.MINE, "STOP"))
	mimic.ruse = ""
	mimic.turned = 1.0
	mimic.state = Mimic.State.AWAY


func _cop() -> Officer:
	var one := alife.add({id = "cop_%d" % alife.people.size(), name = "Marcus Boyd", faction = "police", does = "guards", career = "police", gun = "shotgun", careful = 0.0, temper = 0.0}) as Officer
	one.enter(Building.place(HALL), 780.0)
	one.start(Soldier.Does.STANDS)
	alife.band_of(one).want(Band.Wants.REST)
	one.facing = -1.0
	return one


func _police() -> void:
	var one := _cop()
	one.memory.stopped = game.traces.now()
	alife.shouts.tells(one, Shouts.Order.STOP)
	for i in 20:
		alife.shouts.run(0.05)
	check("an officer takes no orders: %s" % one.says, one.says in ShoutTalk.POLICE_STOP and not alife.shouts.holds(one))
	alife.shouts.tells(one, Shouts.Order.DOWN)
	for i in 20:
		alife.shouts.run(0.05)
	check("and does not get down: %s" % one.says, one.says in ShoutTalk.POLICE_DOWN and not one.yields.is_down())
	_with_eyes(one)
	check("nobody calls back who is meant himself", game.yelling._answers.is_empty())


func _colleague() -> void:
	var one := _cop()
	var was := Careers.chosen
	Careers.chosen = "police"
	if one.is_player_police() and one.trusts_colleague():
		alife.shouts.tells(one, Shouts.Order.STOP)
		for i in 20:
			alife.shouts.run(0.05)
		check("one of my own stops for me: %s" % one.says, alife.shouts.holds(one) and one.says in ShoutTalk.COLLEAGUE)
	else:
		check("he knows a colleague", false)
	Careers.chosen = was


func _soldiers() -> void:
	var man := soldier(800.0)
	squad.task = Squad.Task.SEARCH
	_with_eyes(man)
	for i in 20:
		alife.shouts.run(0.05)
	print("      ", game.speech.history[-1].words)
	check("a soldier answers and does not obey", game.speech.history[-1].person == man and not alife.shouts.holds(man))
	away(man)
	squad.task = Squad.Task.AWAY


func _hears() -> void:
	for how: String in ["stop", "down"]:
		game.building.live[24] = true
		var one := _before_me()
		mimic.place = Building.place("hall_25_west")
		mimic.x = 900.0
		mimic.state = Mimic.State.ROAM
		mimic.unrest = 0.0
		mimic.calm = 0.0
		if how == "stop":
			_with_eyes(one)
		else:
			_with_gun(one)
		check("the Mimic hears \"%s\" from the next floor and comes" % how, mimic.state == Mimic.State.GO and mimic._floor == 24)
		_clear_all()
	mimic.state = Mimic.State.AWAY


func _kept() -> void:
	check("the console has words for all of it", Shouts.Step.size() == 6)
	var one := _before_me(740.0, {brave = 0.3})
	_get_down(one)
	check("on the page of people: %s" % alife.shouts.words_of(one), alife.shouts.words_of(one) == "Lying on the ground")


# --- talking to them, see SurrenderTalk ---------------------------------------------------------------------------------------

func _talk() -> Conversation:
	return Conversation.current(game)


## Says that, if it can be said.
func _says(words: String) -> bool:
	var which := _talk()._answers.find(words) if _talk() else -1
	if which < 0:
		return false
	_talk().pick(which)
	print("      %s  >  %s" % [words, _talk()._said if _talk() else ""])
	return true


func _talks() -> void:
	var one := _before_me(660.0, {brave = 0.3, temper = 0.1, pack = ["beans", "kitchen_knife"]}, HOME)
	_get_down(one)
	live(3.0)
	check("whoever lies there can be talked to, and E does that", one.prompt() == "Talk" and not one.leads_with_second() and one.second_prompt() == "Search them")
	check("without another Hey", not game.hail.takes(one))
	one.use(game)
	check("they have their own words for it: %s" % (_talk()._said if _talk() else "-"), _talk() != null and _talk()._said in SurrenderTalk.SCARED + SurrenderTalk.CALM)
	print("      ", _talk()._answers)
	check("Get back up is the first thing to say", _talk()._answers[_talk().rows()[0]] == SurrenderTalk.UP)
	check("and nothing of the usual talk is there", not "Have you seen that thing anywhere?" in _talk()._answers and not SurrenderTalk.HANDS_DOWN in _talk()._answers)
	for words: String in [SurrenderTalk.HANDS, Names.ASKS, SurrenderTalk.HERE, SurrenderTalk.LIVES, SurrenderTalk.ARMED]:
		check(words, _says(words))
	check("now I know the name", Names.knows(one))
	check("they throw the knife away", _says(SurrenderTalk.DROP) and not one.has_blade())
	live(30.0)
	check("they stay down as long as we talk", one.yields.is_lying())
	_says(SurrenderTalk.UP)
	live(4.0)
	check("they get up", not one.yields.is_down() and alife.shouts.holds(one) and _talk() != null)
	check("and stay to listen, and can be told to get down again", _says(SurrenderTalk.DOWN_AGAIN))
	live(4.0)
	check("which they do", one.yields.is_lying())
	_says(SurrenderTalk.STAY)
	_end_talk()
	live(Shouts.LIES_FOR + 15.0)
	check("told to stay down they do so for longer", one.yields.is_lying())
	one.use(game)
	_says(SurrenderTalk.HOME)
	_end_talk()
	live(8.0, func() -> bool: return one.living().job.get("deed", "") == "go_home")
	check("told to go home they go", one.living().job.get("deed", "") == "go_home" and not one.yields.is_down())
	var other := _before_me(660.0, {brave = 0.3})
	_get_down(other)
	live(3.0)
	other.use(game)
	_says(SurrenderTalk.FREE)
	_end_talk()
	live(5.0)
	check("told that they can go they are free", not other.yields.is_down() and not alife.shouts.holds(other))
	live(Shouts.RUNS_FOR + 2.0)
	check("for good", not alife.shouts._of.has(other.id_of()))
	var third := _before_me(660.0, {brave = 0.3, pack = ["beans"]})
	_get_down(third)
	live(3.0)
	third.use(game)
	_says(SurrenderTalk.SEARCH)
	await wait(0.3)
	check("the search opens from the talk", game.frisk.with == third)
	game.bag_screen.close()


func _talks_up() -> void:
	var one := _before_me(660.0, {brave = 0.45, temper = 0.1})
	_in_hand()
	_point()
	live(1.0)
	check("hands up for the gun", alife.gunpoint.has_hands_up(one))
	_lower()
	one.use(game)
	check("they have their own words: %s" % (_talk()._said if _talk() else "-"), _talk() != null and SurrenderTalk.HANDS_DOWN in _talk()._answers and not SurrenderTalk.UP in _talk()._answers)
	live(12.0)
	check("the hands stay up while we talk", one.yields.pose == Surrender.Pose.HANDS_UP)
	_says(SurrenderTalk.HANDS_DOWN)
	live(1.0)
	check("and come down", one.yields.pose == Surrender.Pose.STANDS and _talk() != null)
	_end_talk()
	_in_hand(false)
	live(Shouts.STANDS_FOR + 2.0)
	check("then they go on", not alife.shouts.holds(one))


func _talks_convert() -> void:
	var it := _fake(660.0)
	for i in 25:
		_with_gun(it)
		_it_lives(it, 1.0)
		if alife.shouts.has_down(it):
			break
	_it_lives(it, 3.0)
	it.use(game)
	var its: Array = _talk()._answers.duplicate() if _talk() else []
	print("      ", its)
	check("a convert on the ground can be asked the same", its.size() > 0 and SurrenderTalk.UP in its and SurrenderTalk.HERE in its and SurrenderTalk.ARMED in its)
	for words: String in [SurrenderTalk.LIVES, SurrenderTalk.ARMED, SurrenderTalk.DROP, SurrenderTalk.UP]:
		check(words, _says(words))
	_it_lives(it, 4.0)
	check("it gets up like a person", not it.yields.is_down() and not it.is_open())
	_says(SurrenderTalk.FREE)
	_end_talk()
	_it_lives(it, 25.0)
	check("and goes", not alife.shouts._of.has(it.id_of()))
	it.place = ""


## With the real mouse and the real key, one picture for each step. Needs a screen.
func _shout_shots(where: String) -> void:
	DirAccess.make_dir_recursive_absolute(where)
	await _start_anew()
	game.set_process(true)
	alife.set_process(true)
	_light()
	var one := _before_me(740.0, {brave = 0.3, temper = 0.1}, HOME)
	var is_there := func(until: Callable, seconds: float) -> void:
		for i in int(seconds * 60.0):
			if until.call():
				return
			await get_tree().process_frame
	for step: String in ["1_stop", "2_down", "3_home"]:
		if step == "2_down":
			_hold(false)
			_in_hand()
			await wait(0.6)
		_hold(true, one)
		await wait(0.9)
		var until: Callable = {"1_stop": func() -> bool: return alife.shouts.holds(one), "2_down": func() -> bool: return one.yields.is_lying() and one.yields.is_there(), "3_home": func() -> bool: return one.does == Soldier.Does.WALKS}[step]
		for i in 10:
			game.yelling._rests = 0.0
			_hold(true, one)
			_q()
			print("      ", step, ": ", game.speech.last)
			await is_there.call(until, 4.0)
			if until.call():
				break
		await wait(0.3)
		check("%s, with the mouse and Q" % step, until.call())
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(where.path_join(step + ".png"))
		if step == "2_down": # and E beside them
			_hold(false)
			game.survivor.position.x += one.x - 44.0 - game.survivor.world_x
			await wait(0.5)
			var press := InputEventKey.new()
			press.physical_keycode = KEY_E
			press.keycode = KEY_E
			press.pressed = true
			Input.parse_input_event(press)
			await wait(2.5)
			check("E beside them opens their own talk", _talk() != null and SurrenderTalk.UP in _talk()._answers)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(where.path_join("2_talk.png"))
			_end_talk()


func _hold(yes: bool, one: Object = null) -> void:
	var at := game._mouse
	if one:
		at = _to_screen(Vector2(Alife.x_of(one), game.bullets.body_of(one).get_center().y))
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		Input.parse_input_event(move)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = yes
	press.position = at
	press.global_position = at
	Input.parse_input_event(press)


## The opposite of `screen.to_room`.
func _to_screen(room: Vector2) -> Vector2:
	var zero: Vector2 = game.screen.to_room(Vector2.ZERO)
	var one: Vector2 = game.screen.to_room(Vector2(100.0, 100.0))
	return (room - zero) / ((one - zero) / 100.0)


func _q() -> void:
	for down: bool in [true, false]:
		var press := InputEventKey.new()
		press.physical_keycode = KEY_Q
		press.keycode = KEY_Q
		press.pressed = down
		Input.parse_input_event(press)
	Input.flush_buffered_events()
