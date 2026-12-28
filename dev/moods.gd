extends "res://dev/trails.gd"
## Development only: how the mimic feels and what that changes, its meals, its rest, and blood that dries.

const HALL := "res://scenes/hall_24_east.tscn"


func _ready() -> void:
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	seed(int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 3)
	await wait(0.5)
	game.set_process(false)
	m = game.mimic
	game.converts.turning.wants_from = INF # it would take the bodies that this is about
	m.set_process(false)
	s = game.survivor
	t = game.traces
	game._show(Mimic.APARTMENT)
	s.place(800.0)
	_natures()
	_feelings()
	_effects()
	_blood()
	_rest()
	_meals()
	_fresh_meal()
	print("WRONG in total: ", bad)
	get_tree().quit()


func live(seconds: float, each := Callable()) -> bool:
	while seconds > 0.0:
		m._live(0.05)
		seconds -= 0.05
		if each and each.call():
			return true
	return false


func fresh(mood := Vector2.ZERO) -> void:
	m.settle()
	m._floor = Mimic.HOME
	m.fury = 0.0
	m.mood.nature = mood
	m.mood.now = mood
	m.mood.pull = Vector2.ZERO
	m.hunger.level = 0.2
	for one in game.carrion.all():
		one.body.left = 1.0 if one.id == "apt_2408:Corpse" else 0.0
	m.heat.clear()
	m.learned.clear()
	m.met = 2
	m.blood_day = game.clock.day
	m.last_meal = -1
	m.smelled_meal = -1
	m._after = 0.0
	m._just_home = 0.0


func _natures() -> void:
	var seen := {}
	var hours := {}
	for i in 40:
		m.be_somebody()
		seen[m.mood.words()] = true
		hours[m.rests().x] = true
		if m.rests().y > m.meal(0) or m.rests().x < 5.0 or m.meal(1) + Mimic.MEAL_WAITS > 24.01:
			check("hours that fit into a day (%s, %s)" % [m.rests(), m.meals_moved], false)
	check("every game has its own mood %s" % [seen.keys()], seen.size() >= 6)
	check("and its own hours %s" % [hours.keys()], hours.size() >= 4)
	var kept := [m.mood_kept.duplicate(), m.meals_moved.duplicate()]
	var kind := SaveGame.MIMIC
	check("both are saved", "mood_kept" in kind and "meals_moved" in kind and "last_meal" in kind)
	m.be_somebody()
	m.mood_kept = kept[0]
	m.meals_moved = kept[1]
	check("and come back", m.mood_kept == kept[0])
	var note: Note = game.place_called(Mimic.LOG_IN).get_node("Note1")
	m.write_log(game.place_called(Mimic.LOG_IN))
	check("the note in 2502 has its hours: %s" % note.text.replace("\n", " / "), WatchPage.clock_words(m.rests().x) in note.text and WatchPage.clock_words(m.meal(1)) in note.text)
	m.meals_moved = [0.0, 0.0]


func _feelings() -> void:
	for what: String in Mood.MOVES:
		fresh()
		m._annoy(what)
		var by: Vector2 = Mood.MOVES[what]
		check("%s moves it by %s" % [what, by], m.mood.now.is_equal_approx(by) or m.fury > 0.0)
	fresh(Vector2(0.3, -0.4))
	m.mood.now = Vector2(-0.5, 0.8)
	m.mood.pass_time(4.0, false)
	check("it comes back to its nature, slowly (%s)" % m.mood.now, m.mood.now.is_equal_approx(Vector2(-0.26, 0.56)))
	m.mood.pass_time(40.0, false)
	check("and stops there", m.mood.now.is_equal_approx(m.mood.nature))
	fresh(Vector2(0.9, 0.0))
	m._annoy("bottle")
	check("too much of it, and it is furious", m.fury > 0.0)
	m.fury = 0.0


func _effects() -> void:
	game._show(HALL)
	s.place(500.0)
	var looks := {}
	for one: Array in [["curious", Vector2(-0.8, 0.0)], ["calm", Vector2.ZERO], ["angry", Vector2(0.8, 0.0)]]:
		looks[one[0]] = 0
		for i in 400:
			fresh(one[1])
			m.place = HALL
			m.x = 900.0
			m.heard_in = HALL
			m.heard_x = 500.0
			m.sure = 1.0
			m._watch_rests = 0.0
			m._chase = 0.0
			m.state = Mimic.State.ROAM
			looks[one[0]] += 1 if m._would_rather_watch() else 0
	check("curious it watches first, angry it does not %s" % looks, looks.curious > looks.calm * 1.2 and looks.angry == 0)
	fresh(Vector2(0.8, 0.0))
	m.place = HALL
	m.x = 900.0
	m.heard_in = HALL
	m.heard_x = 500.0
	m.sure = 1.0
	m.state = Mimic.State.ROAM
	m._hunt()
	check("angry it comes at once (%s)" % Mimic.State.keys()[m.state], m.state == Mimic.State.HUNT)
	fresh(Vector2(0.0, -0.8))
	var far := m._keeps()
	check("a timid one keeps its distance (%.0f)" % far, far > 240.0)
	game.building.live[24] = true
	game.building.plugs[HALL] = true
	for lamp in game.place_called(HALL).get_children():
		if lamp is PixelLight and lamp.kind == PixelLight.Kind.LAMP:
			lamp.switched_on = true
	var box := game.place_called(HALL).get_node_or_null("JunctionBox") as JunctionBox
	if box:
		box.plug = true
	check("the hall is lit", game.building.is_bright(HALL))
	check("it stays out of a lit hall", m._shuns(HALL))
	m.hunger.level = 0.5
	m.mood.now.y = 0.8
	check("a confident one does not, and follows closer", not m._shuns(HALL) and m._keeps() < 180.0)
	game.building.live[24] = false
	game.building.plugs[HALL] = false
	if box:
		box.plug = false
	game._show(Mimic.APARTMENT)
	s.place(800.0)


func _blood() -> void:
	fresh()
	game.clock.hour = 14.0
	t.marks.clear()
	t.add(HALL, 600.0, "blood")
	var new := t.smell(t.in_place(HALL)[0])
	m.place = HALL
	m.x = 640.0
	m._followed = 0
	check("fresh blood draws it (%.2f)" % new, m._take_up_trail())
	game.clock.hour = 16.0
	var old := t.smell(t.in_place(HALL)[0])
	check("older blood less (%.2f)" % old, old < new * 0.6 and old > 0.0)
	game.clock.hour = 18.0
	m.state = Mimic.State.ROAM
	m._followed = 0
	check("dry blood does not", t.smell(t.in_place(HALL)[0]) == 0.0 and not m._take_up_trail())
	check("but it is still there to see", t.left(t.in_place(HALL)[0]) > 0.5)
	t.marks.clear()
	for x in range(400, 900, 20):
		t.add_strange(HALL, x, "drag", 1.0, 1.0)
		t.add_strange(HALL, x, "smear", 1.0, 1.0)
	check("the trail of the body never does", not m._take_up_trail(2000.0) and t.next(HALL, 600.0, 0).is_empty())
	t.strange.clear()


func _rest() -> void:
	fresh()
	var asleep := 0
	game.clock.day = 3
	for i in 96:
		game.clock.hour = i / 4.0
		asleep += 1 if m.is_asleep_time() else 0
	check("it rests %.2f hours a day" % (asleep / 4.0), asleep / 4.0 >= 0.75 and asleep / 4.0 <= 1.25)
	game.clock.hour = m.rests().x + 0.2
	m.state = Mimic.State.ROAM
	m._next_walk()
	check("in its nest", live(300.0, func() -> bool: return m.habit() == "asleep") and m.place == Mimic.NEST)
	game.clock.hour = m.rests().y + 0.1
	live(2.0)
	check("then it gets up", m.habit() == "")
	game.clock.hour = 15.0
	m.calls.next_at = INF # nobody runs the intercoms here, so a call would never end
	m._next_walk()
	var been := {}
	live(400.0, func() -> bool:
		been[m.place] = true
		return false)
	check("in the afternoon it walks about (%d places)" % been.size(), been.size() >= 4)


func _meals() -> void:
	game.clock.day = 3
	for i in 2:
		fresh()
		game.clock.hour = m.meal(i) + 0.1
		m._next_walk()
		var ate := live(400.0, func() -> bool: return m.habit() == "eating")
		check("meal %d begins (%s)" % [i + 1, Building.short(m.place)], ate)
		m.hear(m.place, m.x + 60.0, 0.25)
		check("a quiet sound does not disturb it", m.habit() == "eating")
		var lasts := 0.0
		while m.habit() == "eating" and lasts < 400.0:
			m._live(0.05)
			lasts += 0.05
		check("it is done after %.0f s" % lasts, lasts > 60.0 and lasts < 200.0)
		check("and does not have the same one twice", not m.is_feeding_time())
	fresh()
	game.clock.hour = 12.1
	var food := m._food()
	food.body.covered = true
	m._next_walk()
	live(400.0, func() -> bool: return m.habit() == "eating")
	check("somebody was at its food: angrier (%.2f)" % m.anger, m.anger > 0.3 and not food.body.covered)


## Somebody lies dead in a dark hall of its own floor.
func _fresh_meal() -> void:
	var hall := game.place_called(HALL)
	var corpse := Corpse.new()
	corpse.name = "Corpse"
	corpse.fresh = true
	corpse.position = Vector2(600, 300)
	var body := Sprite2D.new()
	body.name = "Body"
	body.position = Vector2(605, 310)
	hall.add_child(body)
	hall.add_child(corpse)
	game.carrion.look_again("hall_24_east")
	for one: Array in [["confident", 0.7, "eating"], ["timid", -0.7, "drags"]]:
		fresh(Vector2(0.0, one[1]))
		game.clock.hour = 22.6
		m.knows_food = ["apt_2408:Corpse"]
		corpse.left = 1.0
		m._next_walk()
		check("%s: it smells the body (to %s)" % [one[0], Building.short(m._goal_in)], m._to_blood)
		var did := live(300.0, func() -> bool: return m.habit() == "eating" or m.state == Mimic.State.DRAG)
		var what := "eating" if m.habit() == "eating" else "drags"
		check("%s: it %s (%s in %s)" % [one[0], one[2], Mimic.State.keys()[m.state], Building.short(m.place)], did and what == one[2] and m.place == HALL)
		if what == "drags":
			check("and eats at home", live(500.0, func() -> bool: return m.habit() == "eating") and m.place == Mimic.NEST)
