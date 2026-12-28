extends "res://dev/npcs.gd"
## Development only: the panels beside whoever is watched. Every line said anywhere is written down with whom it was meant for,
## every page of everybody fills without an error, clicks and keys work, a saved game keeps it, and nobody in the game reads
## it. After `--`: a folder for pictures. Run it with `--fixed-fps 60`: nothing is drawn except for the pictures.

const READERS := ["records.gd", "watch_pages.gd", "spectator.gd", "save_game.gd", "stocks.gd", "faction_page.gd"]
var s: Spectator
var r: Records


func _ready() -> void:
	SaveGame.file = "user://watching_test.save"
	Settings.developer_keys = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	_nobody_reads_it()
	await _begin()
	await _come_all()
	_live_a_little()
	await _panels()
	await _lines()
	await _every_page()
	await _mouse()
	_curves()
	await _is_kept()
	_counts_right()
	print("WRONG in total: %d" % bad)
	get_tree().paused = false
	get_tree().quit()


func _begin() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	c = game.console
	s = game.spectator
	r = game.records


func picture(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await super(file)
	RenderingServer.render_loop_enabled = false


## A clock that is set on is not time that somebody spent talking, and hours lived at once are counted as what was done in them.
func _counts_right() -> void:
	var one: Folk = game.alife.add({id = "to_count", name = "Ann Test", faction = "survivors", home = "apt_2404", does = "settles", career = "chef"})
	one.enter(Building.place("hall_24_north"), 500.0)
	var id := one.id_of()
	var sum := func() -> float: return r.spent[id].values().reduce(func(all: float, by: float) -> float: return all + by, 0.0)
	r._look_at(one)
	var before: float = sum.call()
	game.clock.advance(24.0)
	r._look_at(one)
	check("a day that nobody lived through is no time spent", absf(sum.call() - before) < 0.01)
	check("the diary says so", r.diary[id].any(func(page: Dictionary) -> bool: return page.doing == Records.AT_ONCE and absf(page.until - page.at - 24.0) < 0.1))
	game.clock.advance(6.0)
	game.alife.pass_hours(6.0)
	r._look_at(one)
	check("hours lived at once count", one.is_out() == false or absf(sum.call() - before - 6.0) < 0.6)
	check("and the hour has room beside the words", WatchDock.time_of({time = "d1 20:42"}) > Words.width("d1 20:42"))


func _nobody_reads_it() -> void:
	var reads := []
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not file in READERS:
			var words := FileAccess.get_file_as_string("res://scripts/" + file)
			for what: String in ["records.said", "records.diary", "records.curves", "records.spent", "records.times", "records.names"]:
				if what in words:
					reads.append(file)
	check("nobody in the game reads the records %s" % [reads], reads.is_empty())


## So that there is something to see: a day of curves, opinions, news, deaths.
func _live_a_little() -> void:
	var one := game.alife.person("test_civilian")
	var social := game.alife.social
	for what: String in ["fed", "chat", "kind"]:
		one.mind.opinions.remember(what, "player")
	for other: Person in game.alife.everybody():
		if other != one:
			one.mind.opinions.remember(["fed", "insult", "robbed", "deep", "treated", "chat"].pick_random(), other.id_of())
			other.mind.opinions.remember(["fed", "slight", "chat", "rescued"].pick_random(), one.id_of())
			other.mind.opinions.remember(["threatened", "chat", "fed"].pick_random(), "player")
	one.mind.senses.notice(Mind.IT, Building.place("hall_24_south"), 700.0, "heard")
	one.mind.senses.notice("conner", Building.place("hall_25_west"), 500.0, "saw")
	one.mind.be_scared(Building.place("hall_24_south"), 0.6)
	one.mind.learn("light", 0.8)
	one.mind.learn("holes", 0.3)
	game.hearsay.remember(one, "shots", Building.place("hall_24_south"), 600.0)
	var it := game.mimic
	it.knows["test_civilian"] = {place = Building.place("hall_23_north"), x = 400.0, side = 0.0, at = game.traces.now() - 1.0}
	it.heat[Building.place("apt_2404")] = 1.4
	var hour := game.clock.hour
	var day := game.clock.day
	game.clock.day = 4
	game.clock.hour = 0.0
	r.times.clear()
	r.curves.clear()
	for i in 330:
		game.clock.advance(0.1)
		for who in game.alife.people:
			who.needs.levels.food = clampf(who.needs.levels.food - 0.006 + (0.5 if randf() < 0.02 else 0.0), 0.1, 1.0)
			who.needs.levels.sanity = clampf(who.needs.levels.sanity + randf_range(-0.03, 0.03), 0.1, 1.0)
		r.take_point()
	game.clock.day = day
	game.clock.hour = hour
	var extra: Folk = game.alife.add({id = "to_die", name = "Paul Test", faction = "survivors", home = "apt_2404", does = "settles", career = "chef"})
	extra.enter(Building.place("hall_24_north"), 500.0)
	game.alife.lose(extra, it)


func watch(who: Object) -> void:
	s.follow(who)
	await wait(0.8)


func _panels() -> void:
	var one := game.alife.person("test_civilian")
	await watch(one)
	check("both panels are there from the beginning", s.left.visible and s.right.visible and s.left.page == "Now" and s.right.page == "Dialog")
	check("and leave whoever is watched free", s.left.position.x + s.left.size.x < s._at(one.x).x - 30.0 and s.right.position.x > s._at(one.x).x + 30.0)
	await tap(KEY_2)
	check("2 is Memory", s.left.page == "Memory")
	await tap(KEY_2)
	await wait(0.1)
	check("2 again puts the left panel away", not s.left.visible and s.right.visible)
	await tap(KEY_1)
	await wait(0.1)
	check("1 brings it back", s.left.visible and s.left.page == "Now")
	await tap(KEY_TAB)
	await wait(0.1)
	check("Tab puts both away", not s.left.visible and not s.right.visible)
	await tap(KEY_TAB)
	await wait(0.1)


## The last line that was written down.
func last() -> Dictionary:
	return r.said[-1] if r.said else {}


func _lines() -> void:
	var one := game.alife.person("test_civilian")
	var men := game.squad.men
	await watch(one)
	one.say("Is anybody there?")
	check("a line far from the player: %s" % last().get("words", ""), last().who == "test_civilian" and last().words == "Is anybody there?")
	var guard := game.alife.person("trial_guard")
	guard.enter(one.place, one.x + 90.0)
	game.alife.set_process(false) # they stay where they are and have nothing else to do
	game.speech._exchanges.clear()
	game.speech.exchange([[one, "You again."], [guard, "Me again. Is there any water left on this floor?"], [one, "Not a drop."]])
	await until(func() -> bool: return r.said.any(func(line: Dictionary) -> bool: return line.words.begins_with("Me again")), 8.0)
	game.alife.set_process(true)
	var answers := r.said.filter(func(line: Dictionary) -> bool: return line.words.begins_with("Me again"))
	check("two talk, and it says to whom", answers.size() > 0 and answers[0].who == "trial_guard" and answers[0].to == ["test_civilian"])
	await wait(0.3)
	await picture("watch_1_dialog")
	game.squad._shout("\"Contact! Contact!\"", men[0], "all")
	check("soldiers are heard while somebody is watched, by radio for the others", last().words == "Contact! Contact!" and last().to.size() >= 1)
	game.squad._shout("a noise and no words", men[0], "all")
	check("what is no speech is not in it", last().words == "Contact! Contact!")
	s.stop()
	await wait(0.2)
	var many := r.said.size()
	game.speech.say_mine("Hello?")
	check("so are my own words", r.said.size() == many + 1 and last().who == "player")
	many = r.said.size()
	game.speech.say_from("Copy.", game.level.scene_file_path, 300.0, 1.0, Speech.How.RADIO, "Radio")
	check("a headset does not say it twice", r.said.size() == many)
	var told := {says = "What do you want?", answers = ["Nothing.", "Food."]}
	var talk := Conversation.open(game, Vector2.ZERO, one.called, func(which: int) -> Dictionary: return told if which < 0 else {}, one)
	if talk:
		check("what they say to me", last().words == told.says and "player" in last().to and last().who == "test_civilian")
		talk.pick(1)
		check("and what I answer", last().words == "Food." and last().who == "player" and last().to == ["test_civilian"])
	else:
		check("a conversation opens", false)
	await wait(0.6)


## Every page for everybody, from top to bottom.
func _every_page() -> void:
	var one := game.alife.person("test_civilian")
	for who: Object in Behavior.everybody(game):
		await watch(who)
		for dock: WatchDock in [s.left, s.right]:
			for tab: Array in dock.tabs:
				dock.turn_to(tab[0])
				await get_tree().process_frame
				await get_tree().process_frame
				if dock._blocks.is_empty():
					check("%s of %s has something on it" % [tab[0], Behavior.name_of(who)], false)
				dock.scroll = INF
				await get_tree().process_frame
	check("every page of everybody", true)
	await watch(one)
	for pair: Array in [["Memory", "Ties"], ["Diary", "Graphs"], ["Now", "House"], ["Now", "Events"]]:
		s.left.turn_to(pair[0])
		s.right.turn_to(pair[1])
		if pair[1] == "Ties":
			s.pages.picked = "conner"
		if pair[1] == "Graphs":
			s.pages.hours = 0.0
		if pair[1] == "Events":
			s.pages.events_of = "all"
		await wait(0.4)
		await picture("watch_2_" + pair[1].to_lower())
	s.right.turn_to("Ties")
	s.pages.picked = ""
	s.pages.shows_all = true
	await wait(0.4)
	await picture("watch_3_everybody")
	s.pages.shows_all = false
	await watch(game.mimic)
	s.left.turn_to("Memory")
	await wait(0.4)
	await picture("watch_4_mimic")


func at(dock: WatchDock, box: Rect2) -> Rect2:
	return Rect2(box.position + dock.position, box.size)


func _mouse() -> void:
	RenderingServer.render_loop_enabled = true # what can be clicked is found while it is drawn
	var one := game.alife.person("test_civilian")
	await watch(one)
	await hit(at(s.right, s.right._tab(3)))
	check("a click on a tab opens it: %s, %s" % [s.right.page, s.right._hits.size()], s.right.page == "Graphs")
	await hit(at(s.right, s.right._tab(2)))
	await wait(0.3)
	var nodes: Array = s.right._blocks.filter(func(block: Dictionary) -> bool: return block.sort == "circle")
	check("people stand around them", nodes.size() == 1 and nodes[0].all.size() > 3)
	await hit(at(s.right, s.right._hits[-2 - s.right.tabs.size()][0])) # the last of them, the arrow and the tabs come after
	await wait(0.3)
	check("a click on one gives the reasons: %s" % s.pages.picked, s.pages.picked != "" and s.right._blocks.any(func(block: Dictionary) -> bool: return block.sort in ["line", "row", "text"]) and s.right._blocks.size() > 4)
	await hit(s._arrow(1))
	check("the arrow goes to the next one", s.watched() != one)
	await hit(s._arrow(0))
	check("and back", s.watched() == one)
	for each: Array in [["right", s.right, KEY_R], ["left", s.left, KEY_S], ["list", s.list, KEY_L]]:
		var dock: Control = each[1]
		var corner := Rect2(dock.size.x - 10.0 if each[0] == "right" else 4.0, 4.0, 4.0, 4.0)
		await hit(Rect2(corner.position + dock.position, corner.size))
		await wait(0.1)
		var others: Array = [s.right, s.left, s.list].filter(func(it: Control) -> bool: return it != dock)
		check("the arrow puts only the %s away" % each[0], not dock.visible and others[0].visible and others[1].visible)
		if each[0] == "right":
			await wait(0.6)
			await picture("watch_5_right_away")
			RenderingServer.render_loop_enabled = true
		await hit(s._handles[each[0]])
		await wait(0.1)
		check("a click at the edge brings it back", dock.visible)
		await tap(each[2])
		await wait(0.1)
		check("so does its key, away", not dock.visible)
		await tap(each[2])
		await wait(0.1)
		check("and back", dock.visible)
	var other := game.alife.person("trial_guard")
	other.enter(one.place, one.x + 40.0)
	other.stand_still()
	await get_tree().process_frame
	await hit(Rect2(s._at(other.x) - Vector2(1, 40), Vector2(2, 2)))
	check("a click on somebody in the picture watches them", s.watched() == other)
	RenderingServer.render_loop_enabled = false


func _curves() -> void:
	r.times.clear()
	r.curves.clear()
	var hour := game.clock.hour
	for i in Records.POINTS + 30:
		game.clock.advance(0.1)
		r.take_point()
	var whole := true
	for id: String in r.curves:
		for what: String in r.curves[id]:
			whole = whole and r.curves[id][what].size() == r.times.size()
	check("long games keep their first day, in fewer points: %d" % r.times.size(), r.times.size() < Records.POINTS and r.times[-1] - r.times[0] > 50.0 and whole)
	game.clock.hour = hour


func _is_kept() -> void:
	var kept := SaveGame.collect(game)
	var bytes := var_to_bytes(kept.records).size()
	check("small in a saved game: %d KB" % (bytes / 1024), bytes < 600000)
	var many := r.said.size()
	var points := r.times.size()
	game.queue_free()
	await wait(0.2)
	SaveGame.pending = bytes_to_var(var_to_bytes(kept))
	await _begin()
	check("a saved game keeps it", r.said.size() >= many and r.times.size() >= points)
	kept.erase("records")
	game.queue_free()
	await wait(0.2)
	SaveGame.pending = kept
	await _begin()
	check("a game from before begins without", r.said.size() < many)
