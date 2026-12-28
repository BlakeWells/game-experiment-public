extends "res://dev/police.gd"
## Development only: ORDERS over somebody (the middle mouse button), and what the officers do on it (see OrdersMenu and Arrests). After `--`: a part to
## run only that, or a folder for pictures, which needs a window.

const ORDERED := ["menu", "detain", "search", "cell", "own", "silence", "lieutenant", "base", "voice", "false_one", "breaks", "kept", "far", "lies"]
const WHERE := "hall_20_north"
var parts: Array = ORDERED


func _ready() -> void:
	SaveGame.file = "user://arrests_test.save"
	Briefing.happens = false
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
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
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	folder = what if "/" in what else ""
	if folder:
		await _films()
	else:
		for part: String in parts:
			if what == "" or part in what.split(","):
				seed(5)
				await _begin()
				await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit(bad)


## I stand in the hall of the base with Boyd behind me, and nobody else has anything to do.
func _begin() -> void:
	_set_up()
	alife.arrests.from_save({})
	alife.shouts._of.clear()
	alife.holding.inside.clear()
	alife.holding.grace = INF
	game.orders_menu.close()
	_rests(first)
	_rests(third)
	await _i_am(WHERE, 700.0)
	game.set_process(false)
	game.looks_closely = true
	game.survivor.facing = 1.0
	second.enter(Building.place(WHERE), 610.0)
	second.facing = 1.0
	second.comes_along()


## Somebody before me who lies on the ground because I said so.
func _somebody(more := {}, lies := true) -> Civilian:
	var about := {does = "settles", home = "apt_2006", pack = [], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, brave = 0.3, temper = 0.1, papers = true}.merged(more, true)
	var one := put("test_%d" % alife.people.size(), "survivors", WHERE, 830.0, about) as Civilian
	one.facing = -1.0
	if lies:
		alife.shouts.goes_down(one)
	game.aim = Vector2(one.x, game.bullets.body_of(one).get_center().y)
	return one


## What they have said since then, word for word.
func _said(since: int) -> Array:
	return game.speech.history.slice(since).map(func(one: Speech.Heard) -> String: return one.words)


## Like `goes`, with everything they say to each other.
func _listens(seconds: float) -> void:
	for i in int(seconds / 0.5):
		goes(0.5)
		if alife.stops.scenes.is_empty() and not alife.social.talking:
			for k in int(0.5 / STEP):
				game.speech._process(STEP)


func until(what: Callable, seconds := 4.0) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await get_tree().process_frame
	return false


func _key(down: bool, key := KEY_Q) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = key
	press.pressed = down
	game._unhandled_key_input(press)


func _holds() -> void:
	game.yelling._rests = 0.0
	game.orders_menu.button(true)
	game.orders_menu.update(0.3)


func _lets_go() -> void:
	game.orders_menu.button(false)


func _picks(what: String) -> void:
	_holds()
	game.orders_menu.chosen = game.orders_menu.rows.find_custom(func(row: Array) -> bool: return row[0] == what)
	_lets_go()


func _row(what: String) -> Array:
	for row: Array in game.orders_menu.rows:
		if row[0] == what:
			return row
	return []


func _menu() -> void:
	var one := _somebody({}, false)
	game.yelling._rests = 0.0
	_key(true)
	_key(false)
	check("Q is a yell at once: %s" % game.speech.last, not game.orders_menu.is_open() and alife.shouts._of.has(one.id_of()) and alife.shouts._of[one.id_of()].order == Shouts.Order.STOP)
	alife.shouts._of.clear()
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	check("held down the middle button opens the list", game.orders_menu.is_open() and game.orders_menu.rows.size() == 7)
	check("nobody who has not surrendered is put in handcuffs", _row("detain")[2] != "" and _row("search")[2] != "" and _row("cell")[2] != "" and _row("away")[2] == "" and _row("down")[2] == "")
	var last: String = game.speech.last
	_lets_go()
	check("nothing marked, nothing yelled", not game.orders_menu.is_open() and game.speech.last == last)
	_holds()
	_key(true, KEY_3)
	check("a number does it at once: %s" % game.speech.last, not game.orders_menu.is_open() and alife.shouts._of[one.id_of()].order == Shouts.Order.DOWN)
	_lets_go()
	alife.shouts.goes_down(one)
	_holds()
	check("on the ground all of it can be done", ["away", "detain", "search", "cell"].all(func(what: String) -> bool: return _row(what)[2] == ""))
	_lets_go()
	second.goes_back()
	second.enter(post, 500.0)
	_holds()
	check("without an officer near nobody can: %s" % [_row("detain")], _row("detain")[2] == "no officer with me")
	_key(true, KEY_ESCAPE)
	_lets_go()
	check("Escape closes it", not game.orders_menu.is_open())
	Careers.chosen = "office"
	alife.shouts._of.clear()
	one.yields.go(Surrender.Pose.STANDS)
	goes(4.0)
	one.enter(Building.place(WHERE), 830.0)
	_holds()
	print("   ", game.orders_menu.rows)
	check("anybody else has the first three", game.orders_menu.rows.map(func(row: Array) -> String: return row[0]) == ["come", "away", "down"])
	game.orders_menu.close()
	Careers.chosen = "police"


func _detain() -> void:
	var one := _somebody()
	_picks("detain")
	var said: String = game.speech.last
	check("I yell it: %s" % said, "Boyd" in said)
	goes(1.0)
	check("he answers: %s" % second.says, alife.stops.holds(second) and second.says in ArrestTalk.DOES.detain)
	var took := goes(30.0, func() -> bool: return one.yields.cuffed)
	check("handcuffs on (%.0f s)" % took, one.yields.cuffed)
	goes(4.0)
	check("on their knees, and he is free again", one.yields.pose == Surrender.Pose.KNEELS and not alife.stops.holds(second) and alife.arrests.has(one))
	goes(60.0)
	check("they stay like that", one.yields.pose == Surrender.Pose.KNEELS and one.yields.cuffed and absf(one.x - 830.0) < 10.0)
	_holds()
	print("   ", game.orders_menu.rows)
	check("the list has the way out of them now", _row("uncuff")[2] == "" and _row("detain") == [] and _row("away")[2] != "")
	game.orders_menu.close()
	_picks("uncuff")
	goes(20.0, func() -> bool: return not one.yields.cuffed)
	goes(1.5)
	check("and he takes them off", not one.yields.cuffed and one.yields.pose == Surrender.Pose.STANDS and not alife.arrests.has(one))


func _search() -> void:
	for how: String in ["free", "cuffed", "none"]:
		var one := _somebody({pack = ["beans", "water", "kitchen_knife"] if how != "none" else [], papers = how != "none", name = "Test %s" % how.capitalize()})
		if how == "cuffed":
			_picks("detain")
			goes(20.0, func() -> bool: return alife.arrests.has(one))
		var since: int = game.speech.history.size()
		_picks("search")
		_listens(26.0)
		var heard := _said(since)
		var all := " ".join(heard)
		print("   ", heard)
		if how == "none":
			check("no ID, empty pockets", not one.called in all and ("empty" in all or "Nothing" in all) and not Names.knows(one))
		else:
			check("%s: he says what is in the pockets and reads the ID" % how, "beans" in all and "knife" in all and one.called in all and Names.knows(one))
			check("%s: the knife is gone, the food is still theirs" % how, not one.has_blade() and "beans" in one.pack)
		check("%s: they stay where they were" % how, one.yields.is_down() if how == "cuffed" else one.yields.is_lying())
		alife.lose(one, null)


func _to_cell(one: Civilian) -> void:
	_picks("cell")
	var took := goes(30.0, func() -> bool: return alife.custody.has(one))
	check("he puts handcuffs on and takes them along (%.0f s): %s" % [took, second.says], alife.custody.is_held(one) and one.yields.cuffed and alife.orders.is_at_work(second))
	took = goes(400.0, func() -> bool: return alife.holding.has(one))
	check("to a cell (%.0f s)" % took, alife.holding.has(one) and not one.yields.cuffed)
	goes(3.0)
	print("   ", _said(maxi(0, game.speech.history.size() - 8)))
	check("and asks what now", alife.arrests.who_asks() == second and alife.arrests.can_answer())


func _cell() -> void:
	await _to_cell(_somebody())
	game.looks_closely = false
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	check("the middle button answers him", _row("comes") != [] and _row("own") != [])
	game.orders_menu.close()
	_picks("comes")
	check("I tell him where I am: %s" % game.speech.last, "Regroup" in game.speech.last)
	var took := goes(200.0, func() -> bool: return second.place == Building.place(WHERE) and absf(second.x - game.survivor.world_x) < 220.0)
	goes(2.0)
	check("he is with me again (%.0f s, %s %.0f)" % [took, Building.short(second.place), second.x], second.place == Building.place(WHERE) and second.comes_with_me() and not alife.orders.is_at_work(second) and alife.arrests.asks.is_empty())


func _own() -> void:
	await _to_cell(_somebody())
	var talk := HandsetTalk.new(game, Handsets.POLICE)
	talk.call_out()
	var got := talk.step(-1)
	print("   ", got)
	check("the radio has the answers as well", ArrestTalk.OWN in got.answers)
	got = talk.step(got.answers.find(ArrestTalk.OWN))
	check("he goes back to his work: %s" % got.says, not second.comes_with_me() and alife.arrests.asks.is_empty())


func _silence() -> void:
	await _to_cell(_somebody())
	var since: int = game.speech.history.size()
	goes(Arrests.NO_ANSWER + 3.0, func() -> bool: return alife.arrests.asks.is_empty())
	var says := _said(since)
	print("   ", says)
	check("he asks once more", says.any(func(line: String) -> bool: return ArrestTalk.ASKS_AGAIN.any(func(words: String) -> bool: return line.left(12) == words.left(12))))
	goes(200.0, func() -> bool: return second.place == Building.place(WHERE) and not alife.orders.is_at_work(second))
	check("and comes back without an answer", second.place == Building.place(WHERE) and second.comes_with_me())


func _lieutenant() -> void:
	second.goes_back()
	second.enter(post, 500.0)
	third.enter(Building.place(WHERE), 780.0)
	third.facing = -1.0
	var one := _somebody()
	check("the Lieutenant takes no orders", not third.may_come() and not alife.orders.takes_orders(third) and alife.arrests.helper_for(one) == null)
	check("the others do", first.may_come() and alife.orders.takes_orders(first))
	alife.shouts._of.clear()
	one.enter(Building.place("hall_21_south"), 300.0)
	game.aim = Vector2(third.x, game.bullets.body_of(third).get_center().y)
	_picks("away")
	goes(1.0)
	check("and says so: %s" % third.says, third.says in ArrestTalk.OUTRANKS and not alife.shouts.holds(third))


func _base() -> void:
	var one := _somebody({}, false)
	one.mind.opinions.remember("saved", "player")
	one.memory.met = true
	var got := Dialogue.new(game.requests.talk_of(one, one.talk()), one).step(-1)
	print("   ", got)
	check("the talk box has it", ArrestTalk.REST in got.answers)
	for i in 12:
		if alife.custody.lives_here(one):
			break
		one.memory.erase("no_to")
		_picks("base")
	check("they say yes: %s" % one.says, alife.custody.lives_here(one) and one.says in ArrestTalk.GOES_THERE)
	var took := goes(200.0, func() -> bool: return one.place == post)
	check("and live there now (%.0f s, %s)" % [took, Building.short(one.place)], Custody._is_here(one) and one.place == post)


## Without a gun, and to somebody who stands there.
func _voice() -> void:
	var how := {away = 0, down = 0}
	for i in 60:
		var one := _somebody({name = "Voice %d" % i, brave = 0.5, temper = 0.3}, false)
		var what: String = ["away", "down"][i % 2]
		_picks(what)
		goes(1.0)
		if what == "away":
			how.away += int(alife.shouts._step(one) in [Shouts.Step.GETS_UP, Shouts.Step.RUNS])
		else:
			how.down += int(alife.shouts.has_down(one))
		alife.shouts._of.clear()
		one.enter(Building.place("hall_24_north"), 200.0)
		alife.lose(one, null)
	check("of 30 each: %s" % how, how.away >= 9 and how.away < 30 and how.down >= 3 and how.down < 28)


func _false_one() -> void:
	var it := _one_of_them(WHERE, 830.0)
	it.memory.talks_from = 0.0
	alife.shouts.goes_down(it)
	goes(2.0)
	game.aim = Vector2(it.x, game.bullets.body_of(it).get_center().y)
	_holds()
	print("   ", game.orders_menu.rows)
	check("nothing in the list gives it away", ["away", "detain", "search", "cell"].all(func(what: String) -> bool: return _row(what)[2] == ""))
	game.orders_menu.close()
	_picks("detain")
	goes(20.0, func() -> bool: return alife.arrests.has(it))
	check("it lets them put handcuffs on", it.yields.cuffed and not it.is_open())
	goes(10.0)
	check("and kneels there", it.yields.pose == Surrender.Pose.KNEELS and absf(it.x - 830.0) < 10.0)
	_picks("search")
	goes(20.0, func() -> bool: return it.is_open())
	check("until somebody touches it: %s" % second.says, it.is_open())


func _breaks() -> void:
	var one := _somebody()
	_picks("detain")
	goes(20.0, func() -> bool: return alife.arrests.has(one))
	_picks("search")
	goes(1.0)
	alife.stops._breaks_off(second.id_of())
	check("when something comes between, the handcuffs stay on", one.yields.cuffed and alife.arrests.has(one))
	await _i_am("hall_24_north", 500.0)
	second.enter(post, 500.0)
	alife.partners.drop(second)
	for i in 100:
		alife.arrests.run(0.5)
	goes(2.0)
	check("left alone they get up, and it goes on as with anybody in handcuffs", not alife.arrests.has(one) and one.yields.cuffed and not one.yields.is_down())


func _kept() -> void:
	var one := _somebody()
	_picks("detain")
	goes(20.0, func() -> bool: return alife.arrests.has(one))
	alife.arrests.asks = {by = second.id_of(), at = 1.0, again = false, how = "cell", back = [post, 1.0]}
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.arrests.to_save()))
	alife.arrests.from_save(kept)
	check("a save keeps both", alife.arrests.has(one) and alife.arrests.asks.by == second.id_of())


## From another floor, so through doors and down the stairs, in handcuffs. The stairs from 23 are blocked with furniture.
func _far() -> void:
	for i in 3:
		seed(100 + i)
		if i:
			await _begin()
		var hall: String = ["hall_21_south", "hall_21_north", "hall_23_south"][i % 3]
		await _i_am(hall, 800.0) # so near that it works in the dark
		game.looks_closely = true # another level lets go of it
		game.survivor.facing = 1.0
		second.enter(Building.place(hall), 610.0)
		second.facing = 1.0
		var one := _somebody()
		one.enter(Building.place(hall), 830.0)
		alife.shouts.goes_down(one)
		_picks("cell")
		if hall == "hall_23_south":
			var since := game.speech.history.size()
			_listens(20.0)
			check("no way down: he says so, and they stay there in handcuffs", _said(since).any(func(words: String) -> bool: return words in ArrestTalk.NO_WAY) and one.yields.cuffed and alife.arrests.has(one))
			return
		var places := {}
		var cuffs_on := [true]
		var took := goes(400.0, func() -> bool:
			if alife.custody.has(one):
				places[Building.short(one.place)] = true
				cuffs_on[0] = cuffs_on[0] and one.yields.cuffed
			return alife.holding.has(one))
		check("from %s to a cell in handcuffs (%.0f s): %s" % [hall, took, places.keys()], alife.holding.has(one) and cuffs_on[0] and places.keys().any(func(place: String) -> bool: return place.begins_with("stairs")))


## Whatever goes on around them, whoever was told to lie down stays right there.
func _lies() -> void:
	game.pistol.does = Pistol.Does.NOTHING
	for i in 6:
		seed(200 + i)
		var one := _somebody({name = "Lies %d" % i, loud = 1.0})
		goes(2.0)
		var x := one.x
		var moved := [0.0]
		var watch := func() -> bool:
			moved[0] = maxf(moved[0], absf(one.x - x))
			return false
		match i:
			1: alife.noise(one.place, 1300.0, 1.2, game.survivor)
			2: one.needs.levels.water = 0.05
			3: one.needs.levels.food = 0.02
			4: alife.band_of(one).want(Band.Wants.ROAM, [Building.place("hall_21_south"), 400.0])
			5: one.living().choose()
		goes(40.0, watch)
		check("%s: still on the floor, moved %.0f" % [["quiet", "a noise", "thirst", "hunger", "a way they were on", "a plan"][i], moved[0]], one.yields.is_lying() and moved[0] < 1.0)
		alife.lose(one, null)


# --- pictures ---------------------------------------------------------------------------------------------------------------------

func _mouse_to(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	Input.flush_buffered_events()


func _aims_at(one: Object) -> void:
	var zero: Vector2 = game.screen.to_room(Vector2.ZERO)
	var unit: Vector2 = game.screen.to_room(Vector2(100.0, 100.0))
	var at := (Vector2(Alife.x_of(one), game.bullets.body_of(one).get_center().y) - zero) / ((unit - zero) / 100.0)
	_mouse_to(at)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = at
	press.global_position = at
	Input.parse_input_event(press)


func _middle(down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = down
	press.position = game._mouse
	press.global_position = game._mouse
	Input.parse_input_event(press)
	Input.flush_buffered_events()


func _shot(called: String) -> void:
	RenderingServer.render_loop_enabled = true # nothing is drawn in between, which needs --fixed-fps
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(called + ".png"))
	RenderingServer.render_loop_enabled = false


func _films() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	await _begin()
	var one := _somebody({pack = ["beans", "water", "kitchen_knife"], name = "Irene Calder"})
	game.set_process(true)
	alife.set_process(true)
	var pick := func(what: String, called: String) -> void:
		_aims_at(one)
		await wait(0.8)
		_aims_at(one)
		await wait(0.2)
		game.yelling._rests = 0.0
		_middle(true)
		await wait(0.5)
		check("%s: held down, with the real mouse" % what, game.orders_menu.is_open())
		var row: int = game.orders_menu.rows.find_custom(func(each: Array) -> bool: return each[0] == what)
		_mouse_to((game.orders_menu._at + Vector2(40.0, OrdersMenu.TOP + (row + 0.5) * OrdersMenu.ROW)) * game.orders_menu.scale)
		await wait(0.2)
		check("the mouse marks it", game.orders_menu.chosen == row)
		await _shot(called)
		_middle(false)
	await wait(2.5)
	await pick.call("detain", "1_menu")
	await until(func() -> bool: return second.pose == "cuffs", 8.0)
	await wait(1.2)
	await _shot("2_cuffs")
	await until(func() -> bool: return alife.arrests.has(one), 12.0)
	await wait(0.5)
	await pick.call("search", "3_menu_cuffed")
	await until(func() -> bool: return not alife.stops.holds(second) and Names.knows(one), 15.0)
	for i in 6:
		await wait(1.6)
		await _shot("4_search_%d" % i)
	await pick.call("cell", "5_menu_cell")
	await wait(3.0)
	await _shot("6_leads")
	check("he asks", await until(func() -> bool: return not alife.arrests.asks.is_empty(), 90.0))
	await wait(1.0)
	await _shot("7_asks")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_RIGHT
	up.position = Vector2(500, 300)
	Input.parse_input_event(up)
	_mouse_to(Vector2(500, 300))
	game.yelling._rests = 0.0
	_middle(true)
	await wait(0.5)
	await _shot("8_answer")
	_middle(false)
