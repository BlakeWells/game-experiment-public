extends "res://dev/civilians.gd"
## Development only: where the Father sleeps, as far as people know: how they find out, tell each other and keep away, and how it
## leaves a nest in which it was beaten. After `--` one part: `beaten finds follows told airs avoids moves player keeps`. How
## soldiers go for it is in dev/objectives, part `raid`.

const HALL_23 := "hall_23_east"


func _checks() -> Array:
	return ["beaten", "finds", "follows", "told", "airs", "avoids", "moves", "player", "keeps"]


func shot(at_x: float) -> int:
	var many := 0
	while not mimic._beaten and many < 200:
		mimic.be_shot(at_x, true)
		many += 1
	return many


func back_home() -> void:
	mimic.settle()
	mimic.senses.forget()
	mimic.lives_on = 23
	mimic.nest = Mimic.NEST
	mimic._beaten = false
	mimic.wounds = 0.0
	mimic.hurt_until = 0.0
	mimic._hit_in_hive = -INF
	mimic.hunt.respects_until = -INF
	mimic.place = mimic.nest
	mimic.x = mimic._sleeps_at()
	mimic.state = Mimic.State.SLEEP
	mimic.dens = {}


func _beaten() -> void:
	var went := {}
	for i in 12:
		back_home()
		shot(600.0)
		went[mimic.lives_on] = went.get(mimic.lives_on, 0) + 1
		if mimic.nest == Mimic.NEST or game.building.floor_of(mimic.nest) != mimic.lives_on:
			check("it has a new nest on the floor where it lives", false)
	check("beaten in its nest it moves one floor up or down (%s)" % went, went.keys().all(func(number: int) -> bool: return number in [22, 24]))
	var to := mimic.nest
	var gone := 0.0
	while not (mimic.place == to and mimic.state == Mimic.State.SLEEP) and gone < 400.0:
		mimic._live(0.1)
		game.clock.advance(0.1 / game.clock.seconds_per_hour)
		gone += 0.1
	check("and runs there at once (%d s, to %s)" % [gone, Building.short(to)], mimic.place == to and mimic.is_hurt() and gone < Mimic.GETS_HOME)
	check("the old one stays, and is cold", mimic.dens.has(Mimic.NEST) and mimic.dens.has(to))
	back_home()
	mimic.place = Building.place("hall_25_south")
	mimic.state = Mimic.State.ROAM
	shot(600.0)
	check("beaten anywhere else it goes home as always", mimic.nest == Mimic.NEST and mimic.lives_on == 23)
	back_home()
	mimic.be_shot(600.0, true)
	mimic.place = Building.place(HALL_23)
	shot(600.0)
	check("a fight that began in the nest counts out in the hall, too", mimic.nest != Mimic.NEST)
	back_home()
	mimic.be_shot(600.0, true)
	check("one bullet does not drive it out", mimic.nest == Mimic.NEST)
	back_home()


func _finds() -> void:
	back_home()
	mimic.place = Building.place("hall_25_south")
	mimic.state = Mimic.State.ROAM
	var one := one_who("settles", Building.short(Mimic.NEST), mimic._sleeps_at() + 40.0)
	one.facing = -1.0
	check("nobody knows it from the start", not one.mind.hive.knows())
	alife._signs.clear()
	one.mind._find_things()
	check("who stands before what it sleeps on knows (%s)" % one.mind.hive.known, one.mind.hive.floor_of_it() == 23 and one.mind.hive.known.how == "saw")
	check("and would tell the neighbors", one.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "hive"))
	mimic._goes_to_live([22, "laundry_22"])
	alife._signs.clear()
	check("it moves, and they still believe the old one", one.mind.hive.floor_of_it() == 23)
	one.mind._find_things()
	check("until they see that it is cold", not one.mind.hive.knows() and one.mind.hive.cold.has(Mimic.NEST))
	check("and older news of it they do not believe", not one.mind.hive.is_told(Mimic.NEST, 270.0, game.traces.now() - 1.0, "x"))
	back_home()


## A body was dragged through the hall and in at a door.
func _follows() -> void:
	back_home()
	var hall := Building.place(HALL_23)
	var door: float = Building.ROOMS["laundry_23"][2]
	game.traces.strange.erase(hall)
	for i in 8:
		game.traces.add_strange(hall, door - 500.0 + i * 60.0, "smear", 0.9, -1.0, 0.0, "somebody")
	var one := one_who("settles", HALL_23, door - 480.0)
	one.facing = 1.0
	check("the middle of the trail tells nothing", not one.mind.hive.follows(hall, door - 260.0))
	one.x = door - 100.0
	alife._signs.clear()
	one.mind._find_things()
	check("its end at a door does (%s)" % one.mind.hive.known, one.mind.hive.knows() and one.mind.hive.known.place == Mimic.NEST and one.mind.hive.known.how == "found")
	game.traces.strange.erase(hall)
	var south := Building.place("hall_24_south") # a vent at 272, a little before that no door
	var vent: float = game.building.ways(south).filter(func(way: Array) -> bool: return way[3] == Building.Way.VENT)[0][1]
	var near: float = Building.ROOMS["storage_24"][2]
	one.mind.hive.from_save({})
	check("a trail that ends under a vent tells nothing", one.mind.hive._goes_on(south, vent - 60.0, 1.0, 100.0) and not one.mind.hive._goes_on(south, near - 30.0, 1.0, 30.0))
	one.enter(Building.place("laundry_22"), 270.0)
	one.mind.hive.is_told(one.place, 270.0, game.traces.now(), "x")
	alife._signs.clear()
	one.mind._find_things()
	check("where they see no nest they do not believe in it", not one.mind.hive.knows())


func _told() -> void:
	back_home()
	var one := one_who("settles", HALL, 500.0)
	var other := one_who("settles", HALL, 540.0)
	one.mind.hive.sees(Mimic.NEST, 270.0, true)
	var news := FolkTalk.new_to(one, other)
	check("it is the first thing they tell", news.size() > 0 and news[0].who == FolkTalk.HIVE)
	print("      ", FolkTalk.between(game, one, other, news).map(func(line: Array) -> String: return line[1]))
	check("and the other one knows it from them", one.mind.talk_with(other.mind) > 0 and other.mind.hive.floor_of_it() == 23 and other.mind.hive.known.how == "told" and other.mind.hive.known.by == one.id_of())
	check("only once", FolkTalk.new_to(one, other).is_empty() and one.mind.talk_with(other.mind) == 0)
	var third := one_who("settles", HALL, 580.0)
	game.clock.advance(0.1)
	one.mind.hive.sees(Mimic.NEST, 270.0, false)
	third.mind.hive.hears_from(one.mind.hive)
	check("nobody is told of one that is known to be cold", not third.mind.hive.knows())
	other.mind.hive.hears_from(one.mind.hive)
	check("and who believed in it hears that it is cold", not other.mind.hive.knows())
	var convert := game.converts.make(25)
	check("a convert has nothing to say about it", convert.mind.hive.hears_from(one.mind.hive) == 0 and not convert.mind.hive.knows())
	convert.die()


func _airs() -> void:
	var one := one_who("settles", HOME, 500.0)
	var other := one_who("settles", HALL, 540.0, {}, "")
	one.mind.hive.sees(Mimic.NEST, 270.0, true)
	var it: Dictionary = one.mind.untold.filter(func(news: Dictionary) -> bool: return news.what == "hive")[0]
	game.board._write(one, it)
	print("      ", game.board.posts.back().title, ": ", game.board.posts.back().text)
	game.board.reads(other)
	check("who reads the message board knows", other.mind.hive.floor_of_it() == 23 and other.mind.hive.known.by == one.id_of())
	check("it goes over the intercom", game.sightings.to_warn(one).get("what", "") == "hive")
	var third := one_who("settles", HALL, 580.0, {}, "")
	game.sightings.learns(third, it)
	check("and who hears that knows", third.mind.hive.knows())
	var man: Soldier = squad.men[0]
	man.mind.hive.from_save({})
	game.sightings.learns(man, {what = "hive", place = Mimic.NEST, x = 270.0, at = game.traces.now(), who = "", by = one})
	check("so does a soldier", man.mind.hive.floor_of_it() == 23)
	for side: String in Sightings.LINES:
		for line: String in Sightings.LINES[side].hive:
			game.findings.hive = {}
			var about := BoardTalk._about(game.board, it)
			about.me = "Wells"
			game.findings.hears(line.format(about), "Radio")
			if not game.findings.knows_hive() or game.findings.hive.place != Mimic.NEST:
				check("the survivor understands: " + line.format(about), false)
	check("the survivor understands it from every radio", game.findings.knows_hive())
	man.mind.hive.from_save({})


func _avoids() -> void:
	back_home()
	var one := one_who("wanders", HALL, 500.0, {}, "")
	var life := one.living()
	var hall := Building.place("hall_23_south") # as far as the gate
	var deed: Deed = Deeds.of("look_around")
	var job := {place = hall, x = 800.0}
	game.building.exit_shut = false # else nobody gets down from 24
	check("who knows nothing goes there", life.can_go(one, job, deed))
	one.mind.hive.sees(Mimic.NEST, 270.0, true)
	check("who knows does not", not life.can_go(one, job, deed) and not life.band._can_reach(hall, 800.0))
	check("on the way they go round it", one.mind.keep_out.avoids().has(hall))
	check("other floors are as before", life.can_go(one, {place = Building.place(HALL), x = 800.0}, deed))
	check("on the way out of the building they go through", life.can_go(one, job, Deeds.of("get_there")))
	one.mind.brave = 0.95
	check("the bravest go", life.can_go(one, job, deed))
	one.mind.brave = 0.5
	one.needs.levels.food = 0.1
	one.kit.rations = 0
	check("the starving go", life.can_go(one, job, deed))
	one.needs.levels.food = 0.9
	one.enter(hall, 800.0)
	check("who learns of it there leaves", life._has_to_leave(one) and not Deeds.best(life, one, Living.LEAVING).is_empty())
	var dares := 0
	for i in 400:
		dares += int(clampf(randfn(0.45, 0.2), 0.1, 0.95) >= HiveNews.DARES)
	check("most people keep away (%d of 400 do not)" % dares, dares < 80 and dares > 4)
	game.clock.day += 6
	check("after five days without news nobody goes by it any more", life.can_go(one, job, deed))


## Somebody lives next door to it.
func _moves() -> void:
	back_home()
	var room: String = Building.ROOMS.keys().filter(func(name: String) -> bool: return Building.is_apartment(name) and game.building.floor_of(Building.place(name)) == 23 and Flats.exists(Building.place(name)) and not Civilians.stays_empty(name))[0]
	var one := one_who("settles", room, 300.0, {}, room)
	var life := one.living()
	check("they live there and stay", not life.wants_out())
	one.mind.hive.is_told(Mimic.NEST, 270.0, game.traces.now(), "x")
	check("they hear what sleeps next door and want to move", life.must_go and life.has_to_go())
	check("until then their own flat is still theirs", not one.mind.keep_out.bars(Building.place(room)) and not life._has_to_leave(one))
	life.choose()
	check("and they do not forget that", life.must_go)
	for other: String in Building.ROOMS:
		if game.building.floor_of(Building.place(other)) == 23 and DeedsOfHome.Scout.is_free(life, one, other):
			check("no other flat on that floor will do (%s)" % other, false)
	one.mind.hive.sees(Mimic.NEST, 270.0, false)
	one.mind.fear.clear()
	life.choose()
	check("once it is gone they stay", not life.must_go)


func _player() -> void:
	back_home()
	mimic.place = Building.place("hall_25_south")
	mimic.state = Mimic.State.ROAM
	game.findings.hive = {}
	game.resume(Mimic.NEST, 420.0)
	await wait(0.8)
	game.flashlight.on = true
	game.sight.open = Vector2.ONE
	for i in 8:
		game.findings.run(Findings.EVERY)
	check("the survivor sees it for themselves", game.findings.knows_hive() and game.findings.hive.how == "saw")
	var one := one_who("settles", HALL, 500.0)
	var key := "hive:" + Mimic.NEST
	check("and can tell others: " + FindingsTalk.says(game.findings, key), game.findings.is_news_for(one, key) and game.findings._news().has(key))
	check("who know it then", game.findings.tell(one, key) == "findings_hive" and one.mind.hive.known.by == "player" and not game.findings.is_news_for(one, key))
	check("it stands on the phone", FindingsPage.all(game).any(func(row: Array) -> bool: return row[0] == "Where it sleeps"))
	var tree: Dictionary = game.findings.talk_of(one_who("settles", HALL, 560.0), one.talk())
	check("the talk has an answer for it", tree.nodes.has("findings_hive"))
	var other := one_who("settles", HALL, 620.0)
	other.mind.hive.sees(Mimic.NEST, 270.0, true)
	game.findings.hive = {}
	print("      ", other.words().news)
	game.findings.hears(other.words().news, other.called)
	check("and others tell them", game.findings.knows_hive() and game.findings.hive.by == other.called)
	mimic._goes_to_live([22, "laundry_22"])
	for i in 8:
		game.findings.run(Findings.EVERY)
	check("cold, they know that it is gone", not game.findings.knows_hive())
	back_home()


func _keeps() -> void:
	var one := one_who("settles", HALL, 500.0)
	one.mind.hive.sees(Mimic.NEST, 270.0, true)
	one.mind.hive.sees(Building.place("laundry_22"), 270.0, false)
	var kept: Dictionary = str_to_var(var_to_str(one.mind.to_save()))
	var other := one_who("settles", HALL, 560.0)
	other.mind.from_save(kept)
	check("a save knows what they know", other.mind.hive.floor_of_it() == 23 and other.mind.hive.cold.size() == 1)
	game.findings.hears_of_hive(Mimic.NEST, "Dana", game.traces.now())
	kept = str_to_var(var_to_str(game.findings.to_save()))
	game.findings.hive = {}
	game.findings.from_save(kept)
	check("and what the survivor knows", game.findings.knows_hive())
