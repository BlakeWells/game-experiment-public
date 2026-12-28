extends "res://dev/flats.gd"
## Development only: the four stats, level by level: reading tracks, the Mimic on a trail, traps, bags, speed and looking.
## After `--`: "parts", "trail" or "who" for one part, or a folder for pictures.
var t: Traces
var s: Survivor
var m: Mimic


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	SaveGame.file = "user://stats_test_%d.save" % OS.get_process_id()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	seed(5)
	await wait(0.4)
	t = game.traces
	s = game.survivor
	m = game.mimic
	if only and not only[0] in ["parts", "trail", "who"]:
		await _pictures()
	else:
		if only.is_empty() or "who" in only:
			await _who()
		if only.is_empty() or "parts" in only:
			_reading()
			_careers()
			_bags()
			await _body()
			await _traps()
			await _searching()
			await _growing()
			_asking()
		if only.is_empty() or "trail" in only:
			await _trail()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _all(level: int) -> void:
	for what: String in Stats.ALL:
		Stats.levels[what] = level


func _reading() -> void:
	var right := {}
	var exact := {}
	for level in range(1, 6):
		var ways := 0
		var ages := 0
		for i in 1000:
			var told := Stats.read(level, 2.0, 1.0, i * 1.37)
			ways += int(told.side == 1.0)
			ages += int(told.age == 2.0)
			if level == 2 and (told.age < 1.3 or told.age > 2.8 or told.side != 0.0):
				check("an estimate stays close", false)
		right[level] = ways / 1000.0
		exact[level] = ages / 1000.0
	for level in range(1, 6):
		var fresh := Stats.read(level, Stats.RECENT, 1.0, 3.7)
		check_quiet(fresh.age == Stats.RECENT and fresh.side == 1.0 and fresh.sure and Stats.knows_who(1, Stats.RECENT) and Stats.finds_way(level, 0.1) and Stats.notices(level, "print", 0.1), "level %d reads all of a recent one" % level)
	check("what is recent tells everybody everything, and later no longer", not Stats.knows_who(4, 0.6) and Stats.knows_who(5, 9.0) and Stats.read(1, 0.6, 1.0, 3.7).age < 0.0)
	check("only from level 3 on the age is known (%s)" % exact, exact == {1: 0.0, 2: 0.0, 3: 1.0, 4: 1.0, 5: 1.0})
	check("the way is guessed at 3 and known from 4 on (%s)" % right, right[2] == 0.0 and absf(right[3] - 0.6) < 0.06 and right[4] == 1.0 and right[5] == 1.0)
	check("level 1 only sees blood", Stats.notices(1, "blood") and not Stats.notices(1, "print") and Stats.notices(2, "print"))
	var here := Building.place("hall_24_south")
	t.marks.erase(here) # somebody may have been there already
	for i in 20:
		t.add(here, 200.0 + 30.0 * i, "print")
	check("sweeping takes them all away", t.scrub(here, 0.0, 2000.0) == 20 and t.in_place(here).is_empty())
	check("at level 4 nothing is left to find", t.next_covered(here, 400.0, 0, 4).is_empty())
	var kept: Dictionary = t.to_save()
	t.covered = {}
	t.from_save(kept)
	var found := t.next_covered(here, 400.0, 0, 5)
	check("at level 5 there is, also after loading", found.size() == 2)
	t.learn(here, t.covered[here].back())
	check("what was read is gone for good", t.next_covered(here, 400.0, 0, 5).is_empty())


func _careers() -> void:
	for id: String in Careers.PLAYED:
		var one: Dictionary = Careers.ALL[id].stats
		if not one.has_all(Stats.ALL.keys()) or one.values().any(func(level: int) -> bool: return level < 1 or level > Stats.MOST):
			check("%s has all four" % id, false)
	Careers.begin({chosen = "soldier"})
	check("a career brings its levels", Stats.mine("strength") == 4)
	Stats.levels.agility = 5
	var kept := Careers.to_save()
	Careers.begin({})
	check("the usual one has its own", Stats.mine("agility") == 2)
	Careers.begin(kept)
	check("changed levels are saved", Stats.mine("agility") == 5)
	Careers.begin({})


func _bags() -> void:
	for level in range(1, 6):
		_all(level)
		for bag: Array in [["bag", 4, 3], ["trek_pack", 5, 4]]: # wide, rows, and a row more at strength 2 and at 4
			game.inventory.worn[Item.SLOTS.find("bag")] = Item.new(bag[0])
			var cells: int = bag[1] * (bag[2] + level / 2)
			if game.inventory.in_bag().size() != cells:
				check("%s has %d cells at level %d" % [bag[0], cells, level], false)
			var frames := game.bag_screen.spots().filter(func(spot: Array) -> bool: return spot[2] != Inventory.WORN).map(func(spot: Array) -> Rect2: return spot[3])
			for i in frames.size():
				for k in i:
					if (frames[i] as Rect2).intersects(frames[k]):
						check("spots %d and %d lie apart with %s at level %d" % [i, k, bag[0], level], false)
	var last := game.inventory.in_bag().size() - 1
	game.inventory.in_bag()[last] = Item.new("can")
	var list := SaveGame.items_from(SaveGame.items_of(game.inventory.worn), game.inventory.worn.size())
	check("a full bag is loaded as it was (%d things)" % (last + 1), last == 29 and list[Item.SLOTS.find("bag")].inside[last].id == "can")
	_all(2)


func _body() -> void:
	var fast := {}
	for level: int in [1, 5, 2]:
		_all(level)
		game.needs.act_on(s)
		game.needs.act_on(s)
		fast[level] = [s.speed, s.sprint_speed * s.strength, s.wind, game.needs._own("rest"), Stats.heart(168.0, 68.0), Stats.leaves(), Stats.sees_far()]
	check("walking gets 5 percent faster per level (%.1f, %.1f)" % [fast[1][0], fast[5][0]], absf(fast[1][0] - 92.0 * 1.05) < 0.1 and absf(fast[5][0] - 92.0 * 1.25) < 0.1)
	check("and is never taken for a sprint", fast[5][0] < Survivor.WALKS_BELOW)
	check("sprint, breath, tiring, heart (%s)" % [fast], fast[5][1] > fast[1][1] and fast[5][2] > fast[1][2] and fast[5][3] < fast[1][3] and fast[5][4] < fast[1][4])
	check("5 percent less is left behind per level, and one sees 10 percent further", is_equal_approx(fast[5][5], 0.75) and is_equal_approx(fast[5][6], 1.5))
	await wait(0.1)


class Wire extends Hazard:
	var rang := 0
	func rattles() -> bool:
		return true
	func go_off(_g: Game) -> void:
		rang += 1


func _traps() -> void:
	for level: int in [1, 5]:
		_all(level)
		var rang := 0
		var wire := Wire.new()
		add(wire, Vector2(s.world_x, 320))
		wire.set_process(false)
		for i in 600:
			wire.noticed = false
			wire.spent = false
			wire._before = s.world_x - 20.0
			wire.position.x = s.world_x - 10.0
			wire._process(0.016)
		rang = wire.rang
		wire.queue_free()
		check("at level %d a wire rings %d of 600 times" % [level, rang], absf(rang / 600.0 - (1.0 - 0.1 * level)) < 0.06)
	_all(2)
	await wait(0.1)


## The round spot of the right mouse button: 5 percent wider per level, and what lies in it is found.
class Speck extends Interactable:
	func seen_as() -> String:
		return "A speck"


func _look(at: Vector2, seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		var e := InputEventMouseMotion.new()
		e.position = game.screen.to_screen(at)
		Input.parse_input_event(e)


func _right(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = down
	Input.parse_input_event(e)


func _searching() -> void:
	var wide := []
	for level in range(1, 6):
		_all(level)
		wide.append(snappedf(Attention.radius_now() / Attention.RADIUS, 0.001))
	check("the spot is 5 percent wider per level, 25 at 5 (%s)" % [wide], range(5).all(func(i: int) -> bool: return absf(wide[i] - 1.05 - 0.05 * i) < 0.002))
	var speck := Speck.new()
	add(speck, Vector2.ZERO)
	for level: int in [1, 5]:
		_all(level)
		game.attention._made_out.clear()
		_right(true)
		var at := Attention.eyes_of(s) + Vector2(s.look_side() * 60.0, 20.0)
		var left := 2.0
		while left > 0.0: # it stays 143 px beside the eyes' aim: outside the spot at 1 (131), inside at 5 (156)
			speck.global_position = game.attention.gaze + Vector2(0.0, 143.0) - speck.mark_at
			await _look(at, 0.02)
			left -= 0.05
		check("at level %d a thing 143 px from the middle is %s" % [level, "found" if level == 5 else "not found"], game.attention.has_made_out(speck) == (level == 5))
		_right(false)
		await wait(0.3)
	speck.queue_free()
	_all(2)


func _growing() -> void:
	Careers.begin({})
	for i in 1000:
		Stats.practise(game, "blow")
	check("a day of blows is worth 60 points, and no level yet", Stats.points.strength == 60.0 and Stats.mine("strength") == 2)
	Stats.day = -5
	for i in 1000:
		Stats.practise(game, "blow")
	Stats.day = -5
	for i in 1000:
		Stats.practise(game, "blow")
	check("on the third day it is a new level (%s)" % Stats.points, Stats.mine("strength") == 3 and is_equal_approx(Stats.points.strength, 30.0))
	check("and it is said", await until(func() -> bool: return "Strength 3" in game.thought.text, 5.0))
	Stats.study(game, "Locks and Latches")
	Stats.practise(game, "pin")
	check("a handbook gives 60 points, and practice counts double afterwards", Stats.points.perception == 68.0)
	Stats.study(game, "The Last Tram")
	check("a novel trains the head a little", Stats.points.intelligence == 15.0)
	Stats.practise(game, "notice", 1.0, "a thing")
	Stats.practise(game, "notice", 1.0, "a thing")
	check("the same thing teaches once", Stats.points.perception == 70.0)
	var kept := Careers.to_save()
	Careers.begin({})
	check("a new game starts from nothing", Stats.points.is_empty())
	Careers.begin(kept)
	check("what was learned is saved", Stats.mine("strength") == 3 and Stats.points.perception == 70.0 and Stats.known.has("a thing"))
	Stats.levels.agility = 5
	Stats.practise(game, "wire")
	check("5 is the most", Stats.mine("agility") == 5)
	for title: String in Loose.TITLES:
		if title.length() > 24:
			check("%s fits" % title, false)
	Careers.begin({})


func _asking() -> void:
	for id: String in Hauling.HEAVY:
		if not Hauling.WOOD.has(id) and not "scrap" in Things.does(id):
			check("%s can be taken apart at all" % id, false)
	_all(2)
	game.inventory.hands.fill(null)
	check("strength 2 moves a dresser, not a bookcase", Stats.can_lift(game, Hauling.strength_for("dresser")) and not Stats.can_lift(game, Hauling.strength_for("bookcase")))
	check("it says what is missing: " + Stats.lacks_strength(game, 3), "crowbar" in Stats.lacks_strength(game, 3) and not "crowbar" in Stats.lacks_strength(game, 4))
	game.inventory.hands[0] = Item.new("crowbar")
	check("with a crowbar it goes", Stats.can_lift(game, 3) and not Stats.can_lift(game, 4))
	game.inventory.hands[0] = Item.new("lockpick")
	var front := Lock.new(4, Vector2.ZERO, func() -> void: pass, true)
	var gate := Lock.new(5, Vector2.ZERO, func() -> void: pass)
	check("a front door asks for perception 3, a gate that cannot be kicked in never more than 2", front.needs == 3 and gate.needs == 2)
	check("so 2 can only pick the gate", not front.can_pick(game) and front.is_too_fine(game) and gate.can_pick(game))
	_all(3)
	check("and 3 both", front.can_pick(game) and gate.can_pick(game))
	check("everybody can pick a gate", Careers.PLAYED.all(func(id: String) -> bool: return Careers.ALL[id].stats.perception >= Stats.USUAL))
	game.inventory.hands[0] = null
	_all(2)


## How long the Mimic takes for the same trail, by its level.
func _trail() -> void:
	var here := Building.place("hall_24_south")
	game._show(here)
	await wait(0.2)
	game._show(Building.place("office_apartment"))
	await wait(0.2)
	m.abilities.clear()
	check("it starts at 2", m.intelligence() == 2)
	for what: String in ["speed", "strong", "keen"]:
		m.abilities[what] = 1
	check("three abilities make it cleverer", m.intelligence() == 3)
	m.abilities.clear()
	Engine.time_scale = 6.0
	var took := {}
	for level: int in [2, 4]:
		GameMap.now["cast"] = {father = {intelligence = level}}
		took[level] = 0
		for run in 6:
			t.marks.clear()
			t.covered.clear()
			for i in 4:
				t.add(here, 700.0 + 150.0 * i, "dirt", 1.0, 1.0)
				t.marks[here][-1].at -= 0.7 # not recent any more
			m.settle()
			m.place = here
			m.x = 660.0
			m._followed = 0
			m.sure = 0.0
			m._to_sniff = 1000.0
			m._take_up_trail(120.0)
			var turned := false
			var ends := Time.get_ticks_msec() + 9000
			while m.state == Mimic.State.TRACK and Time.get_ticks_msec() < ends:
				turned = turned or not m._turns_back.is_empty()
				await get_tree().process_frame
			took[level] += int(turned)
			if m.read_to("player") < t.count:
				check("level %d gets to the end of the trail (%d of %d)" % [level, m.read_to("player"), t.count], false)
	check("at 2 it sometimes sets off the wrong way, at 4 never (%s of 6)" % took, took[2] > 0 and took[4] == 0)
	for level: int in [4, 5]:
		GameMap.now["cast"] = {father = {intelligence = level}}
		var found := 0
		for run in 4:
			t.marks.clear()
			t.covered.clear()
			for i in 8:
				t.add(here, 700.0 + 110.0 * i, "sweat", 1.0, 1.0)
			t.scrub(here, 780.0, 2000.0)
			m.settle()
			m.place = here
			m.x = 660.0
			m._followed = 0
			m.sure = 0.0
			m._to_sniff = 1000.0
			m._take_up_trail(60.0)
			await until(func() -> bool: return m.state != Mimic.State.TRACK, 9.0)
			found += int(m.read_to("player") > t.count - 7)
		check("after wiping, level %d goes on %d of 4 times" % [level, found], found == 0 if level == 4 else found > 1)
	GameMap.now.erase("cast")
	Engine.time_scale = 1.0


## Whose a mark is: the Mimic always knows, and stays with one of them. The survivor knows it with the best eyes.
func _who() -> void:
	var here := Building.place("hall_24_south")
	var other := "resident_kit_marlow"
	game._show(Building.place("office_apartment"))
	await wait(0.2)
	GameMap.now["cast"] = {father = {intelligence = 4}}
	Engine.time_scale = 6.0
	for whom: String in ["player", other]:
		t.marks.clear()
		t.trails.of.clear()
		t.covered.clear()
		for i in 4: # they came from the same door, one after the other, and went to different sides
			t.add(here, 700.0 + 130.0 * i, "sweat", 1.0, 1.0)
			t.add(here, 640.0 - 130.0 * i, "print", 1.0, -1.0, other)
		m.settle()
		m._followed = 0
		m._read_to.clear()
		m.knows.clear()
		m.senses.forget()
		m._trail_of = whom # it was after them a moment ago
		m.place = here
		m.x = 670.0
		m.sure = 0.0
		m._to_sniff = 1000.0
		check("it takes up a trail", m._take_up_trail(200.0) and m._trail_of == whom)
		var strayed := false
		var ends := Time.get_ticks_msec() + 9000
		while m.state == Mimic.State.TRACK and Time.get_ticks_msec() < ends:
			strayed = strayed or m._trail_of != whom or (m._trail_to.x > 670.0) != (whom == "player") and m._trail_to.place == here
			await get_tree().process_frame
		var left: Array = t.in_place(here).map(func(mark: Dictionary) -> String: return Traces.whose(mark))
		check("and stays with %s to the end, %s left" % [whom, left], not strayed and not whom in left and left.size() == 4)
		check("it knows where they went, and nothing of the other", m.knows.has(whom) and m.knows.size() == 1)
		check("but not where they are now", not m.senses.has(whom) and m.senses.last_known(whom).get("how", "track") == "track")
	t.marks.clear()
	t.trails.of.clear()
	t.add(here, 640.0, "print", 1.0, 1.0, other)
	t.trails.of[other][here].at -= 0.2
	t.add(here, 700.0, "print")
	m.settle()
	m._followed = 0
	m._read_to.clear()
	m.place = here
	m.x = 670.0
	check("otherwise it takes the freshest", Traces.whose(m._picks_trail(200.0)) == "player")
	t.add(here, 600.0, "blood", 1.0, 1.0, other)
	t.trails.of[other][here].at -= 0.1
	check("unless somebody bleeds", Traces.whose(m._picks_trail(200.0)) == other)
	m.knows_food.append("folk:" + other)
	check("or is dead, and it knows that", Traces.whose(m._picks_trail(200.0)) == "player")
	m.knows_food.erase("folk:" + other)
	GameMap.now.erase("cast")
	Engine.time_scale = 1.0
	t.marks.clear()
	m._trail_of = ""
	m.set_process(false)
	t.strange.clear()
	_all(5)
	t.add(here, 500.0, "print")
	t.add(here, 600.0, "bloody", 1.0, 1.0, "james")
	t.add(here, 700.0, "bloody", 1.0, 1.0, "convert:kit_marlow")
	t.add_strange(here, 800.0, "foot", 1.0, 1.0, 0.0, Mind.IT)
	t.add_strange(here, 900.0, "smear", 1.0, 1.0, 0.0, "fallen:james")
	t.add_strange(here, 1000.0, "drag", 1.0, 1.0, 0.0, "hallway:Corpse")
	t.add_strange(here, 1100.0, "ooze", 1.0, 1.0)
	var says: Array = [". My own", ". From HM1 James Rynn", ". From whatever looks like Kit Marlow", ". It left this", ". This was HM1 James Rynn", ". This was my neighbour from 2504" if game.carrion.called("hallway:Corpse") else "", ""]
	var w := game.wiping
	var all: Array = t.in_place(here) + t.strange_in(here)
	for one: Dictionary in all:
		one.at -= Stats.RECENT + 0.2 # before that everybody can tell
	for i in all.size():
		w.target = all[i]
		w.target_is = "" if i < 3 else "strange"
		w.has_read = 1.0
		_all(5)
		var with := w.words()
		_all(4)
		var without := w.words()
		check("at 5 it says: %s" % with, with == without + says[i] or says[i] and with == without.replace(". Too far away.", says[i] + ". Too far away."))
		_all(5)
		w.has_read = 0.5
		check_quiet(says[i] == "" or not says[i] in w.words(), "only when it has been read")
	_all(1)
	all[1].at = t.now() - 0.2
	w.target = all[1]
	w.target_is = ""
	w.has_read = 1.0
	check("a recent one says it at 1 as well: %s" % w.words(), "12 min old, going right. From HM1 James Rynn" in w.words())
	w.target = {}
	m.set_process(true)
	var kept: Dictionary = SaveGame._take(m, SaveGame.MIMIC)
	check("a save knows whom it follows", kept.has("_trail_of") and kept.has("_read_to"))


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(what, false)


func _pictures() -> void:
	for level: int in [1, 2, 5]:
		_all(level)
		_right(true)
		await _look(Attention.eyes_of(s) + Vector2(s.look_side() * 90.0, 15.0), 1.2)
		await picture("search_%d" % level)
		_right(false)
		await wait(0.3)
	_all(5)
	game.inventory.worn[Item.SLOTS.find("bag")] = Item.new("trek_pack")
	game.inventory.clothes_changed.emit()
	for i in 11:
		game.inventory.in_bag()[i] = Item.new(["water", "beans", "bandage"][i % 3])
	await press(KEY_TAB)
	await wait(0.8)
	await picture("bag_strong")
	await press(KEY_TAB)
	await wait(0.4)
	Careers.begin({})
	Stats.points = {intelligence = 100.0, agility = 40.0, strength = 140.0, perception = 75.0}
	await press(KEY_B)
	await wait(0.6)
	await picture("body")
	await press(KEY_B)
	var here := Building.place("hall_24_south")
	game._show(here)
	s.place(700.0)
	s.space = game.level.space_around(700.0)
	Stats.levels.intelligence = 3
	t.add_strange(here, 790.0, "foot", 1.0, 1.0)
	await wait(0.3)
	var at := game.screen.to_screen(Vector2(790, 316))
	for i in 25:
		at = game.screen.to_screen(Vector2(790, 316))
		var event := InputEventMouseMotion.new()
		event.position = at
		Input.parse_input_event(event)
		if i == 0:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_RIGHT
			click.pressed = true
			click.position = at
			Input.parse_input_event(click)
		await wait(0.05)
	print("      ", game.wiping.words() if game.wiping.target else "nothing in sight")
	check("the Mimic's track can be read", game.wiping.target_is == "strange" and "maybe going" in game.wiping.words())
	await picture("reads_track")
