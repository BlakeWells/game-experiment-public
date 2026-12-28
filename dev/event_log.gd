extends "res://dev/console.gd"
## Development only: the page Log of the test console. Every way to die is logged with its cause, big events are there too, it
## survives saving, and nobody in the game reads it. After `--`: a folder for pictures.

const HALL := "hall_24_north"
## Who may touch what is in the log.
const READERS := ["event_log.gd", "log_page.gd", "test_console.gd", "save_game.gd", "watch_pages.gd"]
var log_of: EventLog
var _made := 0


func _ready() -> void:
	SaveGame.file = "user://event_log_test.save"
	Settings.developer_keys = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _begin()
	_nobody_reads_it()
	_people_die()
	_soldiers_and_converts_die()
	await _survivor_dies()
	await _big_events()
	await _page()
	await _is_kept()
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
	await wait(0.7)
	c = game.console
	log_of = game.event_log


func _nobody_reads_it() -> void:
	var reads := []
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not file in READERS:
			var words := FileAccess.get_file_as_string("res://scripts/" + file)
			for what: String in ["event_log.entries", "event_log.deaths", "event_log.to_save", "event_log._"]:
				if what in words:
					reads.append(file)
	check("nobody in the game reads the log %s" % [reads], reads.is_empty())


func someone(about := {}) -> Folk:
	_made += 1
	var one := game.alife.add({id = "log_%d" % _made, name = "Test %d" % _made, faction = "survivors", home = "apt_2404", does = "settles", career = "chef"}.merged(about, true))
	one.enter(Building.place(HALL), 500.0 + 20.0 * _made)
	one.start(Soldier.Does.STANDS)
	return one


func last() -> Dictionary:
	return log_of.entries.filter(func(one: Dictionary) -> bool: return one.kind == "death")[-1]


## Whatever `how` does, it has to end with this one dead for that cause.
func dies(one: Object, cause: String, by: String, how: Callable) -> void:
	var before := log_of.entries.filter(func(entry: Dictionary) -> bool: return entry.kind == "death").size()
	log_of._harm.clear() # nothing counts as this very moment any more
	how.call()
	var all := log_of.entries.filter(func(entry: Dictionary) -> bool: return entry.kind == "death")
	var entry: Dictionary = all[-1] if all else {}
	check("%s: %s" % [cause, EventLog.words_of(entry) if entry else "nothing"], all.size() == before + 1 and entry.who == EventLog.called(one) and entry.cause == cause and entry.by == by and entry.place != "")


func shoot(at: Object, by: Object) -> void:
	game.bullets._land({force = 1.0, at = Vector2(Alife.x_of(at), 200.0), place = game.alife.place_of(at), gun = "p12", from = Vector2(Alife.x_of(at) + 100.0, 200.0), way = Vector2(-1.0, 0.0), by = by}, at)


func shoot_dead(at: Object, by: Object) -> void:
	for i in 40:
		if log_of._dead.has(Alife.id_of(at)):
			return
		shoot(at, by)


func _people_die() -> void:
	var alife := game.alife
	var mimic := game.mimic
	mimic.settle()
	var one := someone()
	dies(one, "mimic", "the Mimic", func() -> void: alife.lose(one, mimic))
	var beast := game.converts.make(24)
	beast.enter(Building.place(HALL), 900.0)
	var two := someone()
	dies(two, "convert", beast.called + " (convert)", func() -> void: alife.lose(two, beast))
	var guard := someone({name = "Guard", does = "roams", gun = "p12", faction = "robbers"})
	var three := someone()
	dies(three, "shot", "Guard", func() -> void: shoot_dead(three, guard))
	var four := someone()
	dies(four, "shot", "you", func() -> void: shoot_dead(four, game.survivor))
	var knife := someone({name = "Knife"})
	var five := someone()
	dies(five, "stabbed", "Knife", func() -> void:
		five.needs.levels.health = 0.05
		alife.was_hurt(five, knife)
		alife.lose(five, knife))
	var six := someone()
	dies(six, "bled", "Guard", func() -> void:
		log_of.hurt(six, "shot", guard)
		log_of._harm[six.id_of()].frame = -1
		six.needs.levels.blood = 0.3
		six.needs.levels.health = 0.0
		six.pass_time(0.1))
	var seven := someone()
	dies(seven, "hunger", "", func() -> void:
		seven.pack.clear()
		seven.needs.levels.food = 0.0
		seven.needs.levels.water = 0.8
		for i in 60:
			if seven.does != Soldier.Does.DEAD:
				seven.needs.levels.water = 0.8
				seven.pass_time(1.0))
	var eight := someone()
	dies(eight, "thirst", "", func() -> void:
		eight.pack.clear()
		eight.needs.levels.food = 0.8
		eight.needs.levels.water = 0.0
		for i in 60:
			if eight.does != Soldier.Does.DEAD:
				eight.pass_time(1.0))
	var nine := someone()
	dies(nine, "shock", "", func() -> void:
		var ground := DangerousGround.new()
		ground.position.x = nine.x
		game.place_called(nine.place).add_child(ground)
		nine.needs.levels.health = 0.01
		game.dangers._hurt(nine, nine.id_of(), ground, nine.x - 50.0)
		ground.queue_free())
	var ten := someone()
	dies(ten, "executed", "HM1 James Rynn", func() -> void:
		game.squad.rescue.infected[ten.id_of()] = true
		shoot_dead(ten, game.squad.called("james")))
	var eleven := someone()
	dies(eleven, "unknown", "", func() -> void: alife.lose(eleven, null))
	var twelve := someone()
	dies(twelve, "console", "", func() -> void: c._call({run = func() -> void: alife.lose(twelve, null)}))
	var thirteen := someone()
	dies(thirteen, "unknown", "", func() -> void: # somebody forgot to say so
		thirteen.die()
		log_of._look_for_dead())
	var fourteen := someone()
	dies(fourteen, "bled", "Knife", func() -> void: # somewhere out of sight
		knife.gets("kitchen_knife")
		alife.band_of(fourteen)._leaves_bleeding(fourteen, knife, fourteen.place)
		log_of._harm[fourteen.id_of()].frame = -1
		for i in 14:
			fourteen.pass_time(0.5))
	check("the count is right: %s" % log_of.deaths, log_of.deaths.get("shot") == 2 and log_of.deaths.get("unknown") == 2 and log_of.deaths.values().reduce(func(sum: int, many: int) -> int: return sum + many) == 14)
	game.board.behind = 5.0
	var asleep := someone()
	alife.lose(asleep, mimic)
	check("in a night that goes by at once it has its own hour and place", absf(log_of.entries[0].at - (game.traces.now() - 5.0)) < 0.01 and log_of.entries[0].who == asleep.called)
	game.board.behind = 0.0
	log_of._harm.clear()
	var down := someone()
	alife.run_over(down)
	log_of._harm[down.id_of()].frame = -1
	down.start(Soldier.Does.DOWN)
	alife.lose(down, null)
	check("the Mimic ran into them, and nobody helped: %s" % EventLog.words_of(last()), last().cause == "bled" and last().after == "mimic")


func _soldiers_and_converts_die() -> void:
	var squad := game.squad
	var beast: Convert = game.converts.alive()[0]
	dies(beast, "shot", "HM1 James Rynn", func() -> void: shoot_dead(beast, squad.called("james")))
	game.flight.state = Flight.State.LANDED
	squad._step_out()
	for man in squad.men:
		man.enter(Building.place(HALL), 700.0)
		man.start(Soldier.Does.STANDS)
	var rynn := squad.called("james")
	dies(rynn, "mimic", "the Mimic", func() -> void: squad._lose(rynn, game.mimic))
	var wells := squad.called("conner")
	dies(wells, "shot", "you", func() -> void:
		wells.needs.levels.health = 0.3
		shoot_dead(wells, game.survivor))
	squad.pilot.enter(Squad.ROOF, 1800.0)
	dies(squad.pilot, "axe", "you", func() -> void:
		log_of.hurt(squad.pilot, "axe", game.survivor)
		squad.craft_guard._kill())
	log_of._look_for_dead()
	check("nobody is in there twice", log_of.entries.filter(func(one: Dictionary) -> bool: return one.kind == "death" and one.who == "HM1 James Rynn").size() == 1)


func _survivor_dies() -> void:
	log_of._harm.clear()
	game.be_shot(3.0, game.survivor.world_x + 90.0)
	check("the survivor, by a hand: %s" % EventLog.words_of(last()), last().who == "you" and last().cause == "stabbed")
	await until(func() -> bool: return not game._dying and not game._travelling, 12.0)
	log_of._harm.clear()
	game.needs.levels.health = 0.1
	shoot(game.survivor, null)
	check("the survivor, by a bullet: %s" % EventLog.words_of(last()), last().cause == "shot" and last().by == "")
	await until(func() -> bool: return not game._dying and not game._travelling, 12.0)
	log_of._harm.clear()
	game.mimic.state = Mimic.State.GRAB
	game._die()
	check("the survivor, by the Mimic: %s" % EventLog.words_of(last()), last().cause == "mimic")
	game.mimic.state = Mimic.State.ROAM
	await until(func() -> bool: return not game._dying and not game._travelling, 12.0)


func noted(kind: String, words: String) -> bool:
	return log_of.entries.any(func(one: Dictionary) -> bool: return one.kind == kind and words in one.words)


func _big_events() -> void:
	var one := someone({name = "Left", does = "roams", gun = "p12", faction = "robbers"})
	var other := someone({name = "Right", does = "roams", gun = "p12", faction = "robbers"})
	log_of._fights.clear()
	game.bullets.fire_at(one, one.place, one.muzzle(), other, "p12")
	check("a fight begins", noted("fight", "Left against Right"))
	log_of._mind_fights(EventLog.FIGHT_ENDS + 1.0)
	check("and ends", noted("fight", "The fight is over") and log_of._fights.is_empty())
	log_of._look_at_building()
	game.building.live[25] = not game.building.live[25]
	game.water_works = not game.water_works
	game.building.floor_22_shut = false
	log_of._look_at_building()
	check("power, water and the door to floor 22", noted("power", "floor 25") and noted("water", "The water") and noted("barricade", "floor 22"))
	shoot(game.mimic, other)
	game.mimic._be_wounded(500.0)
	log_of._look_at_building()
	check("the Mimic is beaten, and by whom", noted("mimic", "The Mimic is beaten by Right"))
	game.flight.landed.emit()
	game.flight.left.emit()
	check("they land and leave", noted("soldiers", "landed") and noted("soldiers", "left"))
	var saved := someone({name = "Saved"})
	game.squad.rescue._flies(saved)
	check("somebody is flown out", noted("saved", "Saved is flown out"))
	var body := someone({name = "Riser"})
	game.alife.lose(body, game.mimic)
	for old: Convert in game.converts.alive():
		old.die()
	var risen := game.converts.rise(game.carrion.called("folk:" + body.data.id))
	check("a body turns into a convert", risen != null and noted("turned", "has turned into a convert"))
	await wait(0.1)


func _page() -> void:
	if get_tree().paused or not c.is_open():
		c.open()
	await hit(c.tab(TestConsole.TOPICS.find(TestConsole.LOG)))
	check("a click opens the page", c.topic == TestConsole.LOG)
	check("the last tab is inside (%d of %d)" % [c.tab(TestConsole.TOPICS.size() - 1).end.x, c.box().end.x], c.tab(TestConsole.TOPICS.size() - 1).end.x <= c.box().end.x)
	if DisplayServer.get_name() != "headless": # that has no screen
		check("all of it is on the screen (%d of %d)" % [c.box().end.y, c.size.y / c.scale.y], c.box().end.y <= c.size.y / c.scale.y)
	var page := c._log
	var all := page.shown()
	check("the newest is first", all[0] == log_of.entries[-1] and all.size() == log_of.entries.size())
	await picture("event_log")
	page.roll(3)
	check("the wheel goes on", page.scroll == 3)
	var at := TestConsole.AT + Vector2(0, TestConsole.TOP)
	await hit(page.button(1, at))
	check("deaths only", page.only_deaths and page.scroll == 0 and page.shown().size() < all.size() and page.shown().all(func(one: Dictionary) -> bool: return one.kind == "death"))
	await picture("event_log_deaths")
	print("      ", page.counts())
	for one: Dictionary in all:
		print("      %s  %s  [%s]" % [page.time_of(one), EventLog.words_of(one), page.where(one)])
	await hit(page.button(0, at))
	check("and everything again", not page.only_deaths)
	c.close()


func _is_kept() -> void:
	log_of._harm["log_x"] = {how = "shot", by = "Guard", at = 1.0, frame = 5, army = false}
	var kept := SaveGame.collect(game)
	var before := log_of.entries.duplicate(true)
	var deaths := log_of.deaths.duplicate()
	game.queue_free()
	await wait(0.2)
	SaveGame.pending = bytes_to_var(var_to_bytes(kept))
	await _begin()
	check("a saved game keeps the log", log_of.entries.slice(0, before.size()) == before and log_of._harm.has("log_x"))
	check("and nobody dies twice by loading it: %d and %d" % [before.size(), log_of.entries.size()], log_of.deaths == deaths)
	kept.erase("events")
	game.queue_free()
	await wait(0.2)
	SaveGame.pending = kept
	await _begin()
	check("a game from before the log begins with an empty one", log_of.deaths.is_empty())
