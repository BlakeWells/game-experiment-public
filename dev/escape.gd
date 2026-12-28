extends "res://dev/civilians.gd"
## Development only: residents who want to get out of this building, see Escape. Each part puts somebody there and watches. After
## `--`: a part to run only that.

const ESCAPES := ["reads", "tells", "plans", "looks", "scouts", "opens", "together", "goes", "police", "roof", "flare", "stays", "seen", "unseen", "saves"]


func _checks() -> Array:
	var b := game.building # the parts change what is open
	for what: String in ["chained", "exit_shut", "barricade_shut", "post_shut"]:
		b.set(what, true)
	return ESCAPES


func hang(place: String, x: float, tells: Array, leads_to := "") -> void:
	game.left_notes.leave("test", Building.place(place), x, "Note %s" % " ".join(tells), "Words.", tells, leads_to)


func knows(one: Civilian, ways: Array, plan := "") -> void:
	for way: String in ways:
		one.mind.hears_of(way, 1.0, "read", "", "checkpoint_20" if way == "police" else "")
	one.living().escape.think(one)
	if plan:
		one.living().escape.plan = plan


func _reads() -> void:
	hang(HALL, 1000.0, ["police"], "checkpoint_20")
	var one := one_who("settles", HALL, 700.0)
	one.living()._ate = true
	check("nobody knows a way out by themselves", one.mind.ways.is_empty())
	live(3.0)
	check("a note farther down the hall says nothing to them yet", not one.mind.believes("police"))
	one.living().job = {deed = "look_around", place = one.place, x = 1200.0, worth = 1.0, left = 1, looks = 5.0}
	one.living().band.want(Band.Wants.DO, [one.place, 1200.0])
	var stood := [0.0]
	live(30.0, func() -> bool:
		stood[0] += STEP if one.living().escape._reads and one.does == Soldier.Does.STANDS else 0.0
		return one.mind.believes("police"))
	check("whoever passes it stops for a moment and reads it (%.1f s)" % stood[0], one.mind.believes("police") and stood[0] > 2.0)
	check("and knows where to go", one.living().escape.police_room() == "checkpoint_20" and one.mind.ways.police.how == "read")
	check("once is enough", one.living().escape._new_to(one, one.place).is_empty())
	check("and it is something to write on the board", one.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "way:police"))
	var other := one_who("settles", HALL, 300.0)
	game.board.posts.append({n = 900, by = one.id_of(), called = one.called, room = "", at = 1.0, what = "way:police", who = "", place = one.place, x = 0.0, was = 1.0, title = "", text = "", replies = []})
	seed(3)
	game.board._takes_in(other, game.board.posts.back())
	check("who reads it there may believe it", other.mind.ways.has("police") and other.mind.ways.police.how == "told")
	game.board.posts.clear()
	var pages := WatchPages.new(game)
	pages.who = one
	var lines: Array = pages.memory().map(func(line: Dictionary) -> String: return str(line.get("words", "")))
	check("the page about them shows it (%s)" % [lines.filter(func(words: String) -> bool: return Escape.FACTS.police in words)], "Way out" in lines and lines.any(func(words: String) -> bool: return words.begins_with(Escape.FACTS.police)))
	game.left_notes.from_save([])


func _tells() -> void:
	var one := one_who("settles", HALL, 700.0, {careful = 0.2})
	var other := one_who("settles", HALL, 760.0, {careful = 0.2})
	knows(one, ["police"])
	var lines := Escape.talk(game, one, other)
	check("they tell each other: %s" % " / ".join(lines.map(func(line: Array) -> String: return line[1])), lines.size() >= 2 and "loor 20" in lines[0][1])
	check("and the other one believes it, though less than a note", other.mind.believes("police") and other.mind.ways.police.sure < 1.0 and other.living().escape.police_room() == "checkpoint_20")
	check("nobody says it twice", Escape.talk(game, one, other).is_empty())
	var doubts := one_who("settles", HALL, 820.0, {careful = 1.0})
	Escape.talk(game, one, doubts)
	check("somebody careful does not believe the first one", doubts.mind.ways.has("police") and not doubts.mind.believes("police"))
	Escape.talk(game, other, doubts)
	check("but a second one makes them think", doubts.mind.believes("police"))
	var robber := one_who("robs", HALL, 900.0)
	knows(robber, ["police"])
	check("robbers have no plans to leave", robber.living().escape.plan == "")


func _plans() -> void:
	var got := {}
	for knew: Array in [[], ["police"], ["evacuation"], ["evacuation", "flare"], ["evacuation", "flare", "police"]]:
		var count := {}
		for i in 80:
			var one := one_who(["settles", "moves", "wanders", "expands", "hoards", "begs"][i % 6], HALL, 500.0, {id = "p%d" % i, careful = clampf(randfn(0.3, 0.2), 0.0, 1.0), brave = clampf(randfn(0.45, 0.2), 0.0, 1.0), curious = randf()}, "apt_2508")
			knows(one, knew)
			count[one.living().escape.plan] = count.get(one.living().escape.plan, 0) + 1
			_clear_all()
		got[" ".join(knew)] = count
		print("  knows [%s]: %s" % [" ".join(knew), count])
	check("without news some look for a way and some stay in", got[""].keys().all(func(plan: String) -> bool: return plan in ["seeks", "stays"]) and got[""].size() == 2)
	check("who knows of the police goes there or stays", got["police"].get("down", 0) > 15 and got["police"].get("stays", 0) > 10)
	check("who has read a pamphlet goes up, looks for a flare or stays", got["evacuation flare"].size() == 3)
	check("and with all of that every plan comes up", got["evacuation flare police"].size() == 4)
	var let_go := 0
	for i in 20:
		var one := one_who("settles", HALL, 500.0, {id = "q%d" % i})
		knows(one, ["flare"], "flare")
		knows(one, ["flares_on_roof", "evacuation"])
		let_go += int(one.living().escape.plan != "flare")
		_clear_all()
	check("plans change with the news (%d of 20 no longer look for a flare)" % let_go, let_go >= 12)


func _looks() -> void:
	var one := one_who("settles", HALL, 700.0, {pack = ["beans", "water"]})
	one.living().escape.plan = "seeks"
	hang("hall_25_west", 1100.0, ["police"], "checkpoint_20")
	check("whoever knows of no way looks at other floors", do(one, "look_for_way", 200.0) and one.mind.been.keys().any(func(place: String) -> bool: return game.building.floor_of(place) != 24))
	check("and may find out more there", one.mind.believes("police"))
	game.left_notes.from_save([])


func _scouts() -> void:
	for what: String in ["exit_shut", "barricade_shut"]:
		game.building.set(what, false)
	var home := "apt_2508"
	var one := one_who("settles", "hall_25_south", 300.0, {pack = ["beans"]}, home)
	one.enter(Building.place(home), 500.0)
	one.living()._ate = true
	knows(one, ["police"], "down")
	check("nobody sets out without enough to eat", Deeds.of("scout_ahead").plan(one.living(), one).is_empty() and not one.living().content())
	for id: String in ["beans", "beans", "water"]:
		one.gets(id)
	game.building.doors[Building.place(home)] = 0
	for hall in ["hallway", "hall_25_south"]: # the gates of this floor are another part
		for door in game.place_called(Building.place(hall)).get_children():
			if door is SideDoor:
				door.break_open()
	check("with enough they look at the next floors first", do(one, "scout_ahead", 240.0) and not one.living().escape.seen.is_empty())
	one.living().done_at.erase("scout_ahead")
	if one.living().next_home == "": # one floor nearer
		do(one, "scout_ahead", 240.0)
	var next := one.living().next_home
	check("and find a flat there (%s)" % next, next != "" and game.building.floor_of(Building.place(next)) < 25)
	check("then they fetch their things and live there", do(one, "move", 200.0) and one.living().band.home == next and one.living().escape.stopped_at > 0.0)
	check("and rest before they go on", Deeds.of("scout_ahead").plan(one.living(), one).is_empty() and Deeds.of("get_there").plan(one.living(), one).is_empty())


func _opens() -> void:
	var b := game.building
	b.chained = true
	b.exit_shut = true
	b.barricade_shut = true
	b.post_shut = true
	var at := EscapeWay.landing(26)
	var block := EscapeWay.first_block(game, Building.place("hall_25_west"), 700.0, at[0], at[1])
	check("the chain is in the way up (%s)" % block.get("what", ""), block.get("what", "") == "chained")
	at = EscapeWay.landing(23)
	block = EscapeWay.first_block(game, Building.place(HALL), 700.0, at[0], at[1])
	check("the exit door is in the way down (%s)" % block.get("what", ""), block.get("what", "") == "exit_shut")
	at = EscapeWay.landing(22)
	b.exit_shut = false
	block = EscapeWay.first_block(game, Building.place(HALL), 700.0, at[0], at[1])
	check("then the furniture (%s in %s)" % [block.get("what", ""), Building.short(block.get("place", ""))], block.get("what", "") == "barricade_shut" and Building.short(block.place) == "stairs_23")
	b.barricade_shut = false
	block = EscapeWay.first_block(game, Building.place(HALL), 700.0, Building.place("hall_20_north"), 500.0)
	check("and more furniture (%s)" % block.get("what", ""), block.get("what", "") == "post_shut")
	b.exit_shut = true
	var one := one_who("settles", HALL, 700.0, {pack = ["beans", "beans", "water"]})
	knows(one, ["police"], "down")
	var rounds := 0
	while b.exit_shut and rounds < 8:
		rounds += 1
		one.living().done_at.clear()
		if not do(one, "open_way", 400.0):
			break
	check("they get it open in some hours, a bit at a time (%d times)" % rounds, not b.exit_shut and rounds >= 2)
	_clear_all()
	one = one_who("settles", "hall_25_east", 500.0, {pack = ["beans", "beans", "water"]}, "apt_2508")
	knows(one, ["police"], "down")
	at = EscapeWay.landing(24)
	block = EscapeWay.first_block(game, one.place, one.x, at[0], at[1])
	check("a gate or a heap in the hall counts too (%s)" % block, block.has("node") or one.living().band._can_reach(at[0], at[1]))
	if block.has("node"):
		one.living().done_at.clear()
		check("and they work on it", do(one, "open_way", 300.0) and (EscapeWay.is_open(game, block) or b.worked.size() > 0))


## Two residents at the same block: behind each other on a strap, or one at it and the other further back. Never face to face.
func _together() -> void:
	var b := game.building
	for what: String in ["exit_shut", "barricade_shut"]:
		_clear_all()
		b.exit_shut = what == "exit_shut"
		b.barricade_shut = true
		var one := one_who("settles", HALL, 700.0, {pack = ["beans", "beans", "water"]})
		var other := one_who("settles", HALL, 640.0, {pack = ["beans", "beans", "water"]}, "apt_2403")
		alife.company.join(one, other)
		knows(one, ["police"], "down")
		one.living().done_at.clear()
		var seen := [INF, 0.0, 0.0] # how close, and how much was done when it began and in the end
		do(one, "open_way", 0.0)
		live(200.0, func() -> bool:
			var job := one.living().job
			if job.has("block") and job.get("there", false) and one.place == other.place and one.does == Soldier.Does.WORKS and other.does != Soldier.Does.WALKS and absf(other.x - one.x) < 200.0:
				seen[2] = Deeds.of("open_way").done(one.living(), one, job)
				seen[1] = seen[1] if seen[1] else seen[2]
				seen[0] = minf(seen[0], absf(one.x - other.x) - (1000.0 if signf(other.x - one.x) == one.facing and signf(one.x - other.x) == other.facing else 0.0))
			return false)
		check("%s: %.0f px apart, never face to face, %.1f to %.1f percent" % [what, seen[0], seen[1] * 100.0, seen[2] * 100.0], seen[0] > 40.0 and seen[0] < INF and seen[2] > seen[1])


func _goes() -> void:
	for what: String in ["exit_shut", "barricade_shut", "post_shut"]:
		game.building.set(what, false)
	check("the way down is free from 24 to the police", Walking.find(game, Building.place(HALL), 700.0, Building.place("checkpoint_20"), 900.0).size() > 4)


func _police() -> void:
	for what: String in ["exit_shut", "barricade_shut", "post_shut"]:
		game.building.set(what, false)
	var one := one_who("settles", "hall_21_south", 700.0, {pack = ["beans"]}, "apt_2106")
	knows(one, ["police"], "down")
	check("from the next floor they go there", do(one, "get_there", 300.0))
	check("nobody is there, so they do not believe it any more (%s)" % one.says, not one.mind.believes("police") and not one.living().is_shared())
	for about: Dictionary in Police.for_this_game():
		alife.add(about)
	one.living().done_at.clear()
	knows(one, ["police"], "down")
	for i in 4: # they may be stopped for a word
		if not one.living().is_shared():
			do(one, "get_there", 300.0)
	check("with officers there they are taken in", one.living().way == "shelters" and one.living().band.home == "checkpoint_20")
	check("and have no plans of their own any more", one.living().escape.deeds().is_empty() and not one.living().escape.travels())


func _roof() -> void:
	var b := game.building
	b.chained = false
	b.hook_up = false
	b.roof_open = false
	var one := one_who("settles", "hall_26_west", 700.0, {pack = ["beans", "beans", "water"]}, "apt_2602")
	knows(one, ["evacuation"], "up")
	check("a rope over the fallen stairs", do(one, "open_way", 300.0) and b.hook_up)
	check("at the door they find out about the card", do(one, "get_there", 300.0) and one.mind.believes("card") and one.place == Building.place("roof_access"))
	check("and do not try it again", Deeds.of("get_there").plan(one.living(), one).is_empty())
	check("without a card they can break it open", Deeds.of("open_way").plan(one.living(), one).get("block", {}).get("what", "") == "roof_open" and do(one, "open_way", 300.0) and b.worked.get("roof_open", 0.0) > 0.0)
	b.worked.roof_open = EscapeWay.TAKES.roof_open - 0.1
	one.living().done_at.clear()
	check("which takes hours, and then it is open for everybody", do(one, "open_way", 300.0) and b.roof_open)
	b.roof_open = false
	one.gets("roof_card")
	one.living().escape.plan = "up"
	one.living().done_at.clear()
	check("with the card they open it", do(one, "get_there", 300.0) and b.roof_open)
	check("and stand on the roof", do(one, "get_there", 300.0) and one.place == Squad.ROOF)


func _flare() -> void:
	var b := game.building
	b.chained = false
	b.hook_up = true
	b.roof_open = true
	squad._go(Squad.Task.AWAY)
	var one := one_who("settles", "hall_26_west", 700.0, {pack = ["beans", "beans", "water"]}, "apt_2602")
	knows(one, ["evacuation", "flare"], "up")
	one.gets("flare")
	check("with a flare they go to the roof and light it", do(one, "light_flare", 300.0) and game.signals_seen.has(Squad.ROOF) and not "flare" in one.pack)
	check("so somebody will come", game.flight.is_called() or game.factions.flare_by == one.id_of())
	_clear_all()
	one = one_who("settles", HALL, 700.0, {pack = ["beans"]})
	knows(one, ["flare"], "flare")
	check("whoever only knows that they need one searches flats for it", do(one, "seek_flare", 600.0))
	var place := ""
	for room: String in Building.ROOMS:
		if Flats.exists(Building.place(room)) and Escape.says_where_flares_are(game, Building.place(room)):
			place = Building.place(room)
			break
	(Deeds.of("seek_flare") as DeedsOfEscape.SeekFlare)._reads_up(one.living(), one, place)
	check("and may read that one is on the roof (%s)" % Building.short(place), place != "" and one.mind.believes("flares_on_roof"))
	_clear_all()
	game.flight._go(Flight.State.GONE)
	game.flight._back_at = INF
	game.flight._not_before = 0.0
	game.clock.hour = 10.0
	one = one_who("settles", "hall_26_west", 700.0, {pack = ["beans", "beans", "water"]}, "apt_2602")
	knows(one, ["evacuation"], "up")
	var hides := Building.home_of(Loot.flare()[0][0])
	_clear_all()
	one = one_who("settles", Building.ROOMS[hides][1], Building.ROOMS[hides][2], {pack = ["beans"]})
	knows(one, ["flare"], "flare")
	one.mind.hears_of("flare_left", 1.0, "read", "", hides)
	var there: bool = do(one, "seek_flare", 900.0)
	check("whoever read where one is hidden goes there and has it (%s)" % hides, there and "flare" in one.pack and not one.mind.believes("flare_left"))
	_clear_all()
	one = one_who("settles", "hall_26_west", 700.0, {pack = ["beans", "beans", "water"]}, "apt_2602")
	knows(one, ["evacuation"], "up")
	check("without one they take the one from the red locker", do(one, "light_flare", 400.0) and not _locker().has_one("flare"))
	check("and somebody comes a day later", absf(game.flight._back_at - game.traces.now() - 24.0) < 1.0 or game.factions.flare_by == one.id_of())


func _locker() -> Stash:
	return game.place_called(Squad.ROOF).get_node("FlareLocker") as Stash


func _stays() -> void:
	var one := one_who("settles", HOME, 700.0, {pack = ["beans", "beans", "beans", "water", "water", "water"], careful = 0.4})
	one.living()._ate = true
	check("without news nobody boards up without a fright", Deeds.of("board_up").plan(one.living(), one).is_empty())
	knows(one, ["police"], "stays")
	check("who knows of a way and stays boards up", one.living().escape.boards_in() and do(one, "board_up", 60.0) and one.living().is_boarded())
	one.living().take_down_at_once()


func _seen() -> void:
	var one := one_who("settles", HOME, 700.0)
	var by := one_who("settles", HALL, 700.0)
	seed(2)
	for i in 6:
		Escape.flare_burns(game, Squad.ROOF, "player")
	check("somebody at a window sees a flare", one.mind.believes("flare"))
	check("nobody in a hall does", not by.mind.ways.has("flare"))


func _unseen() -> void:
	for what: String in ["exit_shut", "barricade_shut", "post_shut", "chained"]:
		game.building.set(what, true)
	hang("hall_25_west", 1100.0, ["police"], "checkpoint_20")
	for i in 4:
		alife.add({id = "u%d" % i, name = "U%d" % i, does = "settles", home = "apt_2403" if i < 2 else "apt_2406", faction = "survivors", pack = ["beans", "beans", "beans", "water", "water"], careful = 0.2, brave = 0.7, curious = 0.9, sleeps = [23.0, 5.0]})
	seed(5)
	for i in 100:
		for band: Band in alife.bands:
			band.skip(0.5, 10.0)
		alife.social.pass_hours(0.5)
		game.clock.advance(0.5)
	var knew := alife.people.filter(func(one: Folk) -> bool: return one.mind.ways.has("police"))
	print("  ", alife.people.map(func(one: Folk) -> String: return "%s %s %s %s" % [one.called, one.living().escape.plan if one.living() else "", Building.short(one.place), one.mind.ways.keys()]), " worked ", game.building.worked, " exit ", game.building.exit_shut)
	check("hours at once bring news and plans as well", not knew.is_empty() and (not game.building.exit_shut or not game.building.worked.is_empty() or alife.people.any(func(one: Folk) -> bool: return one.living().escape.plan == "stays")))
	game.left_notes.from_save([])


func _saves() -> void:
	var one := one_who("settles", HOME, 700.0)
	knows(one, ["police"], "down")
	one.living().escape.seen[22] = 5.0
	hang(HALL, 1000.0, ["police"], "checkpoint_20")
	var kept: Dictionary = str_to_var(var_to_str(alife.to_save()))
	var notes: Array = str_to_var(var_to_str(game.left_notes.to_save()))
	one.living().escape.plan = ""
	one.living().escape.seen.clear()
	one.mind.ways.clear()
	alife.from_save(kept)
	game.left_notes.from_save(notes)
	var note: Note = game.place_called(Building.place(HALL)).get_children().filter(func(node: Node) -> bool: return node is Note and node.tells.has("police"))[0]
	check("a saved game knows what they know and what they are up to", one.mind.believes("police") and one.living().escape.plan == "down" and one.living().escape.seen.has(22) and note.leads_to == "checkpoint_20")
	game.left_notes.from_save([])
