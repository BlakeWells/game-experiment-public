extends "res://dev/moods.gd"
## Development only: how long bodies last, how fed and hungry ones behave, and any number of bodies in any place.

const EAST := "res://scenes/hall_24_east.tscn"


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
	_lasts()
	_fed()
	_guards()
	_hungry()
	_finds()
	_drags_home()
	_any_number()
	_long_sleep()
	_goes_and_comes()
	_runs(30)
	_runs(90)
	print("WRONG in total: ", bad)
	get_tree().quit()


func first() -> Carrion.Remains:
	return game.carrion.called("apt_2408:Corpse")


## The clock goes on with it, in steps of a second.
func live_by_clock(hours: float, each := Callable()) -> float:
	var gone := 0.0
	while gone < hours:
		for i in 10:
			m._live(0.1)
			game.room_calls._process(0.1)
		gone += 1.0 / game.clock.seconds_per_hour
		game.clock.hour += 1.0 / game.clock.seconds_per_hour
		if game.clock.hour >= 24.0:
			game.clock.hour -= 24.0
			game.clock.day += 1
		if each and each.call():
			return gone
	return -1.0


func _lasts() -> void:
	fresh()
	game.clock.day = 2
	game.clock.hour = 11.5
	m.hunger.level = 0.4
	m._next_walk()
	var gone := live_by_clock(60.0, func() -> bool: return first().body.left <= 0.0)
	check("a body lasts it about a day (%.0f hours)" % gone, gone > 10.0 and gone < 30.0)
	check("it is fed then", m.hunger.is_fed())
	gone = live_by_clock(40.0, func() -> bool: return m.hunger.is_hungry())
	check("%.0f hours later it is hungry" % gone, gone > 8.0 and gone < 24.0)
	var mood := m.mood.now
	live_by_clock(8.0)
	check("that makes it angrier and bolder (%s, then %s)" % [mood, m.mood.now], m.mood.now.x > mood.x + 0.15 and m.mood.now.y > mood.y + 0.1)
	game.clock.hour = 9.0
	check("and it does not rest", not m.is_asleep_time())
	game.clock.day = 3


func meet(level: float, at := 900.0) -> void:
	fresh()
	m.hunger.level = level
	m.place = EAST
	m.x = at
	m.heard_in = EAST
	m.heard_x = 400.0
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.state = Mimic.State.ROAM
	m._watch_rests = 0.0


func _fed() -> void:
	game._show(EAST)
	s.place(400.0)
	var came := {}
	for level: float in [0.1, 0.9]:
		came[level] = 0
		for i in 12:
			meet(level, 800.0)
			m._goal_in = EAST
			m._goal = 300.0 if i % 2 else 1000.0
			m._hunt()
			came[level] += 1 if live(40.0, func() -> bool: return m.state == Mimic.State.HUNT) else 0
	check("fed it lets somebody at a distance be, hungry it comes (%s of 12)" % came, came[0.1] <= 3 and came[0.9] >= 9)
	meet(0.1, 800.0)
	m._spared_day = 0
	m._hunt()
	live(40.0, func() -> bool: return m._spared > 0.0)
	check("the survivor says so: %s" % game.thought.text, "It let me be" in game.thought.text)
	check("and the phone gets it (%s)" % m.seen_doing(), m.seen_doing().begins_with("fed"))


func _guards() -> void:
	game._travelling = false # it may have killed them a moment ago, and nothing brings them home here
	game._dying = false
	game.carrion.put(first(), EAST, 600.0)
	var warned := 0
	meet(0.1, 800.0)
	s.place(500.0)
	m._face(s.world_x)
	live(1.0)
	check("near its food it warns first (%s, %s)" % [game.thought.text, Mimic.State.keys()[m.state]], m._guarded > 0.0 or m.state in [Mimic.State.WARN, Mimic.State.HUNT])
	print("      ", Mimic.State.keys()[m.state], " ", m._guarded, " ", m._grace, " ", m.gap())
	check("and then it comes (%s)" % Mimic.State.keys()[m.state], live(5.0, func() -> bool:
		if m._sensed_ago > 0.5: # they make a noise there
			m._sensed_ago = 0.0
			m.senses.be_told("player", EAST, 500.0, 1.0)
		return m.state in [Mimic.State.WARN, Mimic.State.HUNT]))
	meet(0.1, 1000.0)
	s.place(150.0)
	live(4.0)
	check("away from it nothing happens (%s)" % Mimic.State.keys()[m.state], m._guarded == 0.0 and m.state != Mimic.State.HUNT)
	first().body.left = 0.0
	meet(0.1, 800.0)
	first().body.left = 0.0
	s.place(500.0)
	live(1.0)
	check("bones it does not guard", m._guarded == 0.0)
	game._show(Mimic.APARTMENT)
	s.place(800.0)


func _hungry() -> void:
	var floors := {}
	for level: float in [0.1, 0.9]:
		fresh()
		if level > 0.5: # fed, it has something put by: with neither that nor converts it would be desperate, see ItsHunt
			first().body.left = 0.0
		m.hunger.level = level
		game.clock.hour = 15.0
		m._next_walk()
		var from := {}
		var was := m.x
		var far := 0.0
		var place := m.place
		for i in 6000:
			m._live(0.1)
			m.hunger.level = level
			if m.place == place:
				far += absf(m.x - was)
			was = m.x
			place = m.place
			from[place] = true
		floors[level] = [from.size(), far]
	check("hungry it goes further about than fed (places and pixels: %s)" % floors, floors[0.9][1] > floors[0.1][1] * 1.15)
	check("its pace and voice differ", Hunger.new().pace() < 1.0 and m.hunger.pace() > 1.0)


func _finds() -> void:
	fresh()
	first().body.left = 0.0
	m.hunger.level = 0.7
	game.clock.hour = 15.0
	var new := game.carrion.leave(Building.place("hall_24_north"), 700.0, "")
	check("somebody who dies later is a body like the others", game.carrion.all().has(new) and not new.id in m.knows_food)
	m._next_walk()
	var found := live(700.0, func() -> bool: return new.id in m.knows_food)
	check("without food it looks until it finds them", found)
	live(700.0, func() -> bool: return new.body.left < 0.76)
	check("and eats at once, whatever the hour (%.2f left, %s)" % [new.body.left, m.hunger.words()], new.body.left < 0.76 and not m.hunger.is_hungry())


func _any_number() -> void:
	var carrion := game.carrion
	var many := []
	for short: String in ["apt_2404", "hall_25_west", "apt_2504"]:
		many.append(carrion.leave(Building.place(short), 500.0, ""))
	many[1].body.left = 0.5
	carrion.put(many[2], Building.place("hall_25_south"), 333.0)
	var kept: Dictionary = bytes_to_var(var_to_bytes(carrion.to_save()))
	for one: Carrion.Remains in many:
		one.body.get_parent().remove_child(one.body)
		one.body.queue_free()
	check("three fewer", many.all(func(one: Carrion.Remains) -> bool: return not carrion.all().has(one)))
	carrion.from_save(kept)
	var back := many.map(func(one: Carrion.Remains) -> Carrion.Remains: return carrion.called(one.id))
	check("a save has them all", not null in back)
	check("with what is left and where they lie", is_equal_approx(back[1].body.left, 0.5) and back[2].place == Building.place("hall_25_south") and back[2].x == 333.0)
	var nested := []
	fresh()
	m.nest = Mimic.NEST
	m.has_moved = true # that is another check
	for one: Carrion.Remains in back:
		m.settle()
		m.place = Mimic.NEST
		m.x = 300.0
		game.carrion.put(one, Mimic.NEST, 300.0)
		m._start_dragging(one)
		live(60.0, func() -> bool: return m.state != Mimic.State.DRAG)
		nested.append(roundi(one.x))
	check("in the nest they lie apart %s" % [nested], absi(nested[0] - nested[1]) > 40 and absi(nested[1] - nested[2]) > 40 and absi(nested[0] - nested[2]) > 40)


## Nothing left to eat: it hunts, goes down, and comes up with a body.
func _goes_and_comes() -> void:
	fresh()
	for one in game.carrion.all():
		one.body.left = 0.0
	m.hunger.level = 0.7
	m.hungry_for = 40.0
	m.goes_after = 40.1
	game.clock.day = 6
	game.clock.hour = 15.0
	var bodies := game.carrion.all().size()
	m._next_walk()
	check("after a day or two of hunger it goes below", live_by_clock(4.0, func() -> bool: return m.state == Mimic.State.AWAY) >= 0.0)
	var gone := live_by_clock(14.0, func() -> bool: return m.state != Mimic.State.AWAY)
	check("for %.1f hours" % gone, gone >= 5.9 and gone <= 12.1)
	var new := game.carrion.all().back() as Carrion.Remains
	check("it comes up dragging a new body (%s in %s)" % [Mimic.State.keys()[m.state], Building.short(m.place)], game.carrion.all().size() == bodies + 1 and m.state == Mimic.State.DRAG and new.is_fresh())
	var got := live_by_clock(3.0, func() -> bool: return new.place == Mimic.NEST and m.state != Mimic.State.DRAG)
	var smears := 0
	for place: String in game.traces.strange: # whichever way it took, also through a flat or a vent it has torn open
		var here := game.traces.strange_in(place).filter(func(mark: Dictionary) -> bool: return mark.kind == "smear" and mark.who == new.id).size()
		smears += here
		if here > 0:
			print("      ", here, " in ", Building.short(place))
	check("up to its nest (%.1f hours), with fresh blood on the way (%d marks)" % [got, smears], got >= 0.0 and smears > 5)
	live_by_clock(3.0, func() -> bool: return m.hunger.is_fed())
	check("then it eats and is calm", m.hunger.is_fed())
	m.gone_until = 500.0
	var kept := SaveGame._take(m, SaveGame.MIMIC)
	m.gone_until = 0.0
	SaveGame._give(m, kept)
	check("a save has the rhythm", m.gone_until == 500.0)
	m.gone_until = 0.0


## So many days of a game, an hour at a time: how many hours it is fed, hungry and gone.
func _runs(days: int) -> void:
	fresh()
	for one in game.carrion.all():
		one.body.left = 0.0
	first().body.left = 1.0
	var hours := {fed = 0.0, peckish = 0.0, hungry = 0.0, gone = 0.0}
	var went := 0
	var was := false
	game.clock.day = 1
	game.clock.hour = 7.0
	for i in days * 24:
		game.clock.hour += 1.0
		if game.clock.hour >= 24.0:
			game.clock.hour -= 24.0
			game.clock.day += 1
		m.pass_hours(1.0)
		var away := m.gone_until > 0.0
		went += 1 if away and not was else 0
		was = away
		hours["gone" if away else m.hunger.words()] += 1.0
	var months := days / 30.0
	check("in %d days it goes %d times (hours: %s)" % [days, went, hours], went >= 5 * months and went <= 13 * months and hours.hungry > 100.0 * months and hours.fed > 150.0 * months)
	var bodies := game.carrion.all()
	print("      %d bodies, %d of them eaten up, %d in its nest" % [bodies.size(), bodies.filter(func(one: Carrion.Remains) -> bool: return one.body.left <= 0.0).size(), bodies.filter(func(one: Carrion.Remains) -> bool: return game.building.short(one.body.get_parent().scene_file_path) == Building.short(Mimic.NEST)).size()])


func _long_sleep() -> void:
	fresh()
	for one in game.carrion.all():
		one.body.left = 0.0
	first().body.left = 1.0
	m.hunger.level = 0.2
	game.clock.day = 5
	game.clock.hour = 9.0
	m.last_meal = -1
	m.pass_hours(24.0)
	check("a day that was slept through had its two meals (%.2f left, %s)" % [first().body.left, m.hunger.words()], first().body.left < 0.05)
	first().body.left = 0.0
	m.pass_hours(24.0)
	check("without food it is hungry after one", m.hunger.is_hungry())


## A noise on the way, or the time it has for that floor: it comes back for the body, and gets it home.
func _drags_home() -> void:
	for spot: Array in [["hall_26_north", 500.0], ["hall_25_west", 700.0]]:
		fresh()
		game.clock.day = 6
		game.clock.hour = 15.5
		m.hunger.level = 0.7
		m._visit = 5.0
		var where := Building.place(spot[0])
		var one := game.carrion.leave(where, spot[1], "res://art/dead_conner.png", "left_" + spot[0])
		m.place = where
		m.x = spot[1] + 10.0
		m._floor = game.building.floor_of(where)
		m._knows_food(one)
		m._start_dragging(one)
		live_by_clock(0.05)
		m._listen(1.0) # something came in between
		var gone := live_by_clock(4.0, func() -> bool: return one.place == m.nest and m.state != Mimic.State.DRAG)
		if gone <= 0.0 or m._unfinished != "":
			print("      ", Mimic.State.keys()[m.state], " in ", Building.short(m.place), " ", m.x, ", it lies in ", Building.short(one.place), ", ", m._unfinished, ", way on ", m._way_on, " ", game.converts.turning.words())
		check("what it began to drag in %s gets to its nest (%.1f hours)" % [spot[0], gone], gone > 0.0 and m._unfinished == "")
		one.body.left = 0.0
