extends "res://dev/father.gd"
## Development only: from day 1 on the Father, whenever it is full, makes one of its own out of a body. It goes there by itself, is interrupted,
## comes back, and somebody gets up. Give a folder for pictures, and the name of one part to run only that.

var t: Turning


func _ready() -> void:
	seed(OS.get_environment("SEED").to_int() if OS.has_environment("SEED") else 4)
	RenderingServer.render_loop_enabled = false # drawn only for pictures
	SaveGame.file = "user://turning_test.save"
	Settings.developer_keys = true
	var args := OS.get_cmdline_user_args()
	for part in ["days", "stops", "cheap", "found", "seen", "asleep", "keeps", "week", "console", "watched"]:
		if args.size() < 2 or args[1] == part:
			await _begin()
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


## Each part gets a building in which nothing has happened yet.
func _begin() -> void:
	if game:
		game.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.mimic.set_process(false)
	t = game.converts.turning


func picture(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await super(file)
	RenderingServer.render_loop_enabled = false


func on(day: int, hour: float) -> void:
	game.clock.day = day
	game.clock.hour = hour


## The clock and everybody in the building, without waiting for it. Returns the hours that went by.
func lives(hours: float, done: Callable) -> float:
	var past := 0.0
	while past < hours and not done.call():
		game.clock.advance(0.1 / game.clock.seconds_per_hour)
		game.mimic._live(0.1)
		game.room_calls._process(0.1) # or it waits at an intercom for ever
		t.run(0.1)
		for one: Convert in game.converts.alive():
			one.live(0.1)
		past += 0.1 / game.clock.seconds_per_hour
	return past


func none() -> void:
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()


## From the morning of day 1, all by itself: fed and with a body to spare.
func _days() -> void:
	game.converts.set_process(false)
	await go("office_apartment", 1200.0)
	on(1, 8.0)
	game.mimic.settle()
	game.mimic.hunger.level = 0.7
	game.carrion.leave(Building.place("hall_24_north"), 700.0, "res://art/corpse.png", "test:first")
	game.carrion.leave(Building.place("hall_24_south"), 900.0, "res://art/corpse.png", "test:second")
	check("not before it is full (%s)" % t.holds_back(), t.wants() and t.holds_back() != "")
	game.mimic.hunger.level = 0.1
	var began := game.traces.now()
	lives(24.0, func() -> bool: return not t.changing.is_empty())
	check("full, on day 1 it goes to a body and is done with it at %.1f (%s)" % [game.clock.hour, t.words()], not t.changing.is_empty() and game.clock.day <= 2)
	if t.changing.is_empty():
		return
	var id: String = t.changing.keys()[0]
	var lies := game.carrion.called(id)
	check("nobody eats that one", lies != null and not lies.is_food() and lies.body.changes)
	var from := game.traces.now()
	lives(6.0, func() -> bool: return game.converts.alive().size() > 0)
	check("it gets up after %.1f hours" % (game.traces.now() - from), game.converts.alive().size() == 1 and absf(game.traces.now() - from - Turning.CHANGES) < 0.3)
	if game.converts.alive().is_empty():
		return
	var one: Convert = game.converts.alive()[0]
	check("out of a body, that is gone", game.carrion.called(id) == null)
	var took := lives(6.0, func() -> bool: return one.does == Convert.Does.ROAMS and game.building.floor_of(one.place) == game.converts.floor_for(one))
	check("it walks to its floor (%s after %.0f minutes)" % [Building.short(one.place), took * 60.0], took < 5.9)
	game.mimic.hunger.level = 0.1
	lives(20.0, func() -> bool: return t.changing.size() + game.converts.alive().size() >= 2)
	check("and the next one does not wait for another day (%.1f hours after the first, %s)" % [game.traces.now() - began, t.words()], t.changing.size() + game.converts.alive().size() >= 2)
	none()
	game.converts.set_process(true)


## The survivor makes sure that it stays down.
func _stops() -> void:
	none()
	on(1, 12.0)
	await go("hall_24_north", 700.0)
	var body := game.carrion.leave(Building.place("hall_24_north"), 800.0, "res://art/corpse.png", "test:stop")
	t.begins_to_change(body)
	check("one sees that it moves (%s)" % body.body.seen_as(), body.body.prompt() == "Make sure it stays down" and game.converts.alive().is_empty())
	var kept: Dictionary = JSON.parse_string(JSON.stringify(t.to_save()))
	t.changing.clear()
	t.from_save(kept)
	check("a save knows when it gets up (%.1f h)" % t.left("test:stop"), absf(t.left("test:stop") - Turning.CHANGES) < 0.1 and body.body.changes)
	await wait(2.5)
	body.body.use(game)
	await until(func() -> bool: return not body.body.changes, 30.0)
	check("a while on the knees, and it is over", not body.body.changes and t.changing.is_empty())
	on(1, 20.0)
	game.converts._process(0.1)
	await wait(0.7)
	check("it does not get up", game.converts.alive().is_empty())
	put("hall_24_north", 900.0)
	game.mimic.knows_food.append(body.id)
	check("and it is not tried again, but eaten", t.body() != body and body.is_food())


## Whoever watches it asks what it is up to many times a second. That must not search the building for every body each time.
func _cheap() -> void:
	put("hall_24_north", 900.0)
	for i in 8:
		var hall: String = ["hall_21_north", "hall_21_south", "hall_22_east", "hall_22_west"][i % 4]
		game.mimic.knows_food.append(game.carrion.leave(Building.place(hall), 500.0 + 60.0 * i, "res://art/corpse.png", "test:%d" % i).id)
	t.pushed = true
	game.mimic.state = Mimic.State.ROAM
	t.words()
	var began := Time.get_ticks_usec()
	for i in 20:
		t.words()
	var took := (Time.get_ticks_usec() - began) / 20000.0
	began = Time.get_ticks_usec()
	var found := t.body() != null
	var whole := (Time.get_ticks_usec() - began) / 1000.0
	check("asked by who watches it takes %.2f ms, by itself %.1f" % [took, whole], found and whole > 1.0 and took < whole / 3.0)
	t.pushed = false


## Police find it and shoot.
func _found() -> void:
	none()
	on(1, 12.0)
	await go("office_apartment", 1200.0)
	var by := game.alife.add({id = "tester", called = "Test Person", faction = "residents", place = Building.place("hall_24_north"), x = 1000.0, gun = "p12", rounds = 12})
	var body := game.carrion.leave(Building.place("hall_24_north"), 800.0, "res://art/corpse.png", "test:found")
	t.begins_to_change(body)
	by.enter(body.place, 1000.0)
	by.start(Soldier.Does.STANDS)
	by.facing = -1.0
	var had: int = by.kit.rounds
	for i in 200:
		if t.changing.is_empty():
			break
		by.live(0.1)
		t.works(by, 0.1)
	check("somebody with a gun shoots it (%d bullets, %s)" % [had - by.kit.rounds, Soldier.Does.keys()[by.does]], t.changing.is_empty() and body.id in t.spoiled and by.kit.rounds < had)


## With somebody in the room.
func _seen() -> void:
	none()
	on(2, 21.0)
	t.wants_from = 0.0
	_dark()
	for one in game.carrion.food():
		if one.id != "apt_2408:Corpse":
			one.body.left = 0.0
	var one := game.carrion.called("apt_2408:Corpse")
	one.body.left = 1.0
	one.body._fill()
	var kept := one.body.items.filter(func(item: Item) -> bool: return item != null).size()
	var at := one.x
	await go("hall_24_north", 300.0)
	var m := put("hall_24_south", 700.0)
	m.met = 1
	m._next_walk()
	check("it sets out for it", m._goal_in == one.place and m._to_blood)
	var past := live(120.0, func() -> bool: return t.is_working())
	check("and begins (after %.0f s)" % past, t.is_working())
	await go("apt_2408", at + 330.0)
	m._grace = 60.0
	live(3.0, func() -> bool: return not t.is_working())
	var far: float = t.done.get(one.id, 0.0)
	m._process(0.0)
	await light_floor()
	_shine(at)
	await wait(0.6)
	await picture("turning_works")
	game.flashlight.on = false
	if t.is_working():
		m.heard_in = Building.place("hall_24_south")
		m.heard_x = 700.0
		m.sure = 0.9
		m.roused = 1.2
		live(0.1)
	check("something draws it away (%s)" % Mimic.State.keys()[m.state], not t.is_working() and far > 0.0)
	await go("hall_24_north", 300.0)
	m = put("hall_24_south", 700.0)
	m._next_walk()
	live(200.0, func() -> bool: return t.is_working())
	check("it comes back, and what was done stays (%d%%)" % (t.done.get(one.id, 0.0) * 100.0), t.is_working() and t.done[one.id] >= far)
	await go("apt_2408", at + 330.0)
	t.done[one.id] = 1.0
	m.roused = 0.0
	m._grace = 60.0
	live(8.0, func() -> bool: return not t.changing.is_empty()) # first it shows what it is
	check("and leaves it to change (%s)" % t.words(), t.changing.has(one.id))
	t.changing[one.id] = 0.0
	live(1.0, func() -> bool: return game.converts.alive().size() > 0)
	await wait(0.6)
	var it: Convert = game.converts.alive()[0] if game.converts.alive() else null
	if it:
		it.memory.floor = 25
		it.asks_from = INF
	check("somebody gets up (%s, turned %s, %s)" % [Mimic.State.keys()[m.state], m.turned, t.words()], it != null and it.does == Convert.Does.RISES)
	put("hall_24_north", 300.0)._show()
	_shine(at)
	await wait(0.4)
	await picture("turning_rises_1")
	await wait(1.0)
	await picture("turning_rises_2")
	check("the body is gone, what it carried is not", not game.level.has_node("Corpse") and not game.level.has_node("Body") and _on_floor(at) >= kept)
	await until(func() -> bool: return it.does == Convert.Does.GOES, 5.0)
	await picture("turning_goes")
	var goes := it.does == Convert.Does.GOES or game.converts.floor_for(it) == 24 # there it is at home already
	var out := await until(func() -> bool: return it.place != game.shown_place(), 25.0)
	check("then it leaves (%s, %s at %.0f, %s)" % [Convert.Does.keys()[it.does], Building.short(it.place), it.x, it._way_on], goes and out)


## The survivor's light on that spot, to see it in the pictures.
func _shine(at: float) -> void:
	game.survivor.place(at + 200.0)
	game.survivor.facing = -1.0
	game.inventory.in_bag()[0] = Item.new("flashlight")
	game.flashlight.on = true


func _on_floor(at: float) -> int:
	var many := 0
	for node in game.level.get_children():
		if node is Stash and node.on_floor and absf(node.position.x - at) < 120.0:
			many += node.items.filter(func(item: Item) -> bool: return item != null).size()
	return many


## While the survivor sleeps.
func _asleep() -> void:
	none()
	await go("office_apartment", 1200.0)
	on(3, 6.0)
	t.done.clear()
	game.mimic.hunger.level = 0.1
	var body := game.carrion.leave(Building.place("hall_24_north"), 500.0, "res://art/corpse.png", "test:1")
	put("hall_24_south", 600.0)
	game.converts.pass_hours(8.0)
	game.converts._process(0.1)
	await wait(0.6)
	check("it does it while I sleep, too", game.converts.alive().size() == 1 and not is_instance_valid(body.body) or body.body.is_queued_for_deletion())


func _keeps() -> void:
	none()
	on(3, 6.0)
	var body := game.carrion.leave(Building.place("hall_24_north"), 500.0, "res://art/corpse.png", "test:2")
	t.done = {"test:2": 0.4}
	t.picked = "test:2"
	var lies := game.carrion.called("hallway:Corpse")
	lies.body.left = 1.0
	var one := game.converts.rise(lies)
	var kept: Dictionary = bytes_to_var(var_to_bytes({all = game.converts.to_save(), carrion = game.carrion.to_save()}))
	var places: Array = SaveGame.collect(game).places[Building.place("hallway")].gone
	check("a save knows who is gone", "Corpse" in places and not kept.carrion.has("hallway:Corpse"))
	t.done.clear()
	game.converts.from_save(kept.all)
	check("and how far it is", absf(t.done.get("test:2", 0.0) - 0.4) < 0.01)
	check("and who got up (%s, %s)" % [one.called, game.converts.alive().map(func(it: Convert) -> String: return it.called)], game.converts.alive().size() == 1 and game.converts.alive()[0].called == one.called)
	game.carrion.put(body, body.place, 900.0)
	body.body.left = 0.0


## Nobody disturbs it: as many as there may be, half above and half below, and it still finds enough to eat.
func _week() -> void:
	game.converts.set_process(false)
	none()
	await go("office_apartment", 1200.0)
	on(4, 12.0)
	game.mimic.settle()
	for i in 10:
		game.carrion.leave(Building.place(["hall_24_north", "hall_24_south", "hall_22_south"][i % 3]), 500.0 + 150.0 * i, "res://art/corpse.png", "test:w%d" % i)
	var hours := 0.0
	while hours < 120.0 and game.converts.alive().size() < Converts.MOST:
		hours += lives(1.0, func() -> bool: return game.converts.alive().size() >= Converts.MOST)
		if OS.has_environment("TELL"):
			print("      day %d %02d: %s in %s, %s, hunger %.2f, %d changing, %d alive" % [game.clock.day, game.clock.hour, Mimic.State.keys()[game.mimic.state], Building.short(game.mimic.place), t.words(), game.mimic.hunger.level, t.changing.size(), game.converts.alive().size()])
	check("%d of them after %.0f hours" % [game.converts.alive().size(), hours], game.converts.alive().size() == Converts.MOST)
	var floors := game.converts.alive().map(func(one: Convert) -> int: return game.converts.floor_for(one))
	check("three above the hive and three below (%s)" % [floors], floors.filter(func(number: int) -> bool: return number > game.mimic.lives_on).size() == 3 and not game.mimic.lives_on in floors)
	(game.converts.alive()[0] as Convert).die()
	game.carrion.leave(Building.place("hall_24_north"), 1200.0, "res://art/corpse.png", "test:again")
	hours = lives(48.0, func() -> bool: return game.converts.alive().size() >= Converts.MOST)
	check("a lost one is replaced after %.0f hours" % hours, game.converts.alive().size() == Converts.MOST)
	check("and it still eats (%s, day %d)" % [game.mimic.hunger.words(), game.clock.day], game.mimic.hunger.level < 0.9)
	game.converts.set_process(true)


func _console() -> void:
	none()
	await go("hall_25_south", 300.0)
	on(2, 21.0)
	put("hall_24_south", 700.0)
	game.carrion.leave(Building.place("hall_24_north"), 900.0, "res://art/corpse.png", "test:3")
	var c := game.console
	c.topic = "Converts"
	var press := func(words: String) -> String:
		for command: Dictionary in c._all.Converts:
			if command.words == words:
				var told: Variant = command.run.call()
				return told if told is String else ""
		return "MISSING"
	check("send it", press.call("Send it there now") == "It wants one now." and game.mimic._to_blood)
	c.open()
	c.size = game.get_viewport_rect().size
	check("all tabs fit (%.0f of %.0f)" % [c.tab(TestConsole.TOPICS.size() - 1).end.x, c.box().end.x], c.tab(TestConsole.TOPICS.size() - 1).end.x <= c.box().end.x)
	await wait(0.3)
	await picture("turning_console_1")
	print("      ", press.call("That body gets up now"))
	print("      ", press.call("Make one on this floor"))
	check("two of them", game.converts.alive().size() == 2)
	print("      ", press.call("First convert, go there"))
	await wait(0.4)
	check("I stand beside it", game.shown_place() == game.converts.alive()[0].place)
	await picture("turning_console_2")
	c.close()
	await wait(5.0) # until it stands
	press.call("    its true face")
	await wait(0.2)
	await picture("turning_true_face")
	for command: Dictionary in c._all.Converts:
		print("      ", command.words, ": ", command.state.call() if command.state.is_valid() else "")
	press.call("    it dies")
	check("it dies", game.converts.alive().size() == 1)


## Followed wherever they go, with and without night vision, and without them taking the watcher for the survivor.
func _watched() -> void:
	await go("office_apartment", 900.0)
	on(2, 22.0)
	_dark()
	put("hall_24_west", 700.0)
	var one := game.converts.make(25)
	var other := game.converts.make(22)
	one.enter(Building.place("hall_25_south"), 700.0)
	other.enter(Building.place("hall_22_south"), 700.0)
	for it: Convert in [one, other]:
		it.asks_from = 0.0 # it would come up to them at once
		it.start(Convert.Does.ROAMS)
		it._goal = [it.place, 900.0, 60.0]
	one.asks_from = INF # not to their door
	var s := game.spectator
	s.next()
	check("the mimic first", s.whom == 1)
	while s.whom != 0 and s.whom < s.of_convert(0):
		s.next()
	check("then the first convert", s.whom == s.of_convert(0))
	await wait(0.6)
	check("one sees it where it is", game.shown_place() == one.place and one.visible)
	game.building.live[25] = false
	game._mind_power()
	await wait(0.2)
	check("with night vision in the dark", s.has_goggles_on())
	await picture("watch_convert_on")
	await _press(KEY_N)
	check("N takes it off", not s.has_goggles_on() and s.is_on())
	await picture("watch_convert_off")
	s.next()
	await wait(0.6)
	check("then the second", game.shown_place() == other.place and other.visible and not s.has_goggles_on())
	await _press(KEY_N)
	check("N puts it on, also where there is light", s.has_goggles_on())
	game.survivor.place(other.x + 60.0)
	await wait(3.0)
	check("it does not see anybody (%s)" % Convert.Does.keys()[other.does], other.does == Convert.Does.ROAMS)
	other.open_up()
	await wait(3.0)
	check("nor kill them from another floor", not game._dying and game.survivor.is_free())
	one.die()
	await wait(0.2)
	check("it stays with the second when the first dies", s.whom == s.of_convert(0) and game.shown_place() == other.place)
	other.die()
	await wait(0.2)
	check("and ends with that one", not s.is_on() and game.shown_place() == game.level.scene_file_path and game.survivor.visible)


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
