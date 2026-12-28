extends "res://dev/alife.gd"
## Development only: people who only want to survive, see Living and Deeds. Each part puts somebody into the building and
## watches what they do. After `--`: a part to run only that, or a folder for pictures.

const CHECKS := ["roll", "everybody", "search", "water", "home", "door", "moves", "claims", "begs", "robs", "swaps", "army", "mourns", "plea", "talks", "outside", "light", "power", "mains", "keeps", "hours", "beds", "tracks", "recent", "searched", "knocked"]
const HOME := "apt_2403"


func _ready() -> void:
	SaveGame.file = "user://civilians_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in _checks():
		if what == "" or part in what.split(","):
			seed(11)
			if not part in ["roll", "everybody"]:
				game.resume(game.APARTMENT, 1200.0)
				_clear_all()
				alife.looted.clear()
				game.water_works = true
				game.clock.hour = 10.0
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## The parts of this check, for those that extend it.
func _checks() -> Array:
	return CHECKS


## Somebody who lives in one of the ways.
func one_who(how: String, place: String, x: float, more := {}, home := HOME) -> Civilian:
	var id := "test_%d" % alife.people.size()
	return put(id, "survivors" if how != "robs" else "bandits", place, x, {does = how, home = home, pack = [], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, brave = 0.5, temper = 0.3}.merged(more, true)) as Civilian


func do(one: Civilian, deed: String, seconds := 60.0) -> bool:
	var life := one.living()
	life.job = Deeds.of(deed).plan(life, one)
	if life.job.is_empty():
		return false
	life.job.deed = deed
	life.band.want(Band.Wants.DO, [life.job.place, life.job.x])
	life._there = 0.0
	if OS.has_environment("DBG"): print("  do ", life.job)
	var now := life.job
	live(seconds, func() -> bool:
		if OS.has_environment("DBG") and randf() < 0.2: print("   ", life.band.doing() if life.band.has_method("doing") else "", " ", one.place.get_file(), " ", int(one.x), " ", one.says, " ", Band.Wants.keys()[life.band.wants], now.keys())
		return life.job != now)
	return life.job != now


func food_in(place: String) -> int:
	var sum := 0
	for node in game.place_called(Building.place(place)).get_children():
		if node is Stash and not node is Corpse:
			node._fill()
			sum += node.items.filter(func(item: Item) -> bool: return item != null and item.id in Civilian.FOOD).size()
	return sum


## The designer's stress test: everybody whom the list has at home is alive, and nobody lies dead.
func _everybody() -> void:
	var before := Flats.seed_now
	var counts := []
	var ok := true
	for i in 30:
		Flats.seed_now = 1000 + i
		var all := Civilians.roll()
		var names := all.map(func(one: Dictionary) -> String: return one.name)
		counts.append(all.size())
		ok = ok and Civilians.dead(all).is_empty() and names.all(func(who: String) -> bool: return names.count(who) == 1) \
				and all.all(func(one: Dictionary) -> bool: return one.career != Careers.chosen and not Civilians.stays_empty(one.home) and Flats.exists(Building.place(one.home)))
		for one: Dictionary in Residents.all():
			var home := Civilians.home_of(one)
			if home and not Civilians.stays_empty(home) and home != Civilians.HAS_BODY and (one.career and one.career != Careers.chosen or one.get("wears", "")) and not one.name in names:
				print("  missing: ", one.name)
				ok = false
	Flats.seed_now = before
	check("everybody is alive once, nobody lies dead: %d to %d people" % [counts.min(), counts.max()], ok and counts.min() >= 25)


func _roll() -> void:
	Civilians.only_some = true
	var counts := []
	var before := Flats.seed_now
	var ways := {}
	var lie := []
	var ok := true
	var ok_dead := true
	for i in 60:
		Flats.seed_now = 1000 + i
		var all := Civilians.roll()
		counts.append(all.size())
		var floors := {}
		for one: Dictionary in all:
			ways[one.does] = ways.get(one.does, 0) + 1
			if one.get("family", ""): # all of them, in every game, see VanceFamily
				continue
			var number: int = game.building.floor_of(Building.place(one.home))
			floors[number] = floors.get(number, 0) + 1
			ok = ok and one.career != Careers.chosen and one.home != Flats.HOME and one.home != "apt_2504"
		for number: int in Building.HALLS:
			var top := Civilians._could_be(number).size()
			ok = ok and (floors.get(number, 0) == top and top >= 4 if number == Civilians.ALL_ON else floors.get(number, 0) == 1)
		var dead := Civilians.dead(all)
		lie.append(dead.size())
		var where := dead.map(func(one: Array) -> int: return game.building.floor_of(one[1]))
		ok_dead = ok_dead and where.all(func(number: int) -> bool: return where.count(number) == 1) and not dead.any(func(one: Array) -> bool: return Building.home_of(Building.short(one[1])) == Flats.HOME or all.any(func(other: Dictionary) -> bool: return other.name == one[0].name))
	Flats.seed_now = before
	Civilians.only_some = false
	check("one on every floor, everybody on 26, never somebody who is played, never in my flat or next door", ok)
	check("that makes %d to %d, %.1f on average" % [counts.min(), counts.max(), counts.reduce(func(a: int, b: int) -> int: return a + b) / 60.0], counts.min() >= 9)
	check("nobody or one lies dead on every floor, never somebody who is alive: %d to %d, %.1f on average" % [lie.min(), lie.max(), lie.reduce(func(a: int, b: int) -> int: return a + b) / 60.0], ok_dead and lie.max() <= Building.HALLS.size() and lie.max() > lie.min())
	var here := game.carrion.all().map(func(one: Carrion.Remains) -> String: return one.id).filter(func(id: String) -> bool: return id.begins_with("folk:"))
	var wanted := Civilians.dead(Civilians.roll()).map(func(one: Array) -> String: return "folk:" + one[0].id)
	here.sort()
	wanted.sort()
	check("this game has laid down its own: %s" % ", ".join(here), here == wanted)
	var home := {}
	for one: Folk in alife.people:
		if str(one.data.id).begins_with(Civilians.ID) and not one.data.get("family", ""): # the police share their checkpoint
			home[one.data.home] = home.get(one.data.home, []) + [alife.band_of(one)]
	check("whoever shares a flat lives together", home.values().all(func(bands: Array) -> bool: return bands.all(func(band: Band) -> bool: return band == bands[0])) and home.get("apt_2603", []).size() == 2)
	check("every way of living comes up: %s" % ways, ways.size() == Living.WAYS.keys().filter(func(way: String) -> bool: return not Living.WAYS[way].has("police") and (not Living.WAYS[way].has("guest") or Living.WAYS[way].has("runaway")) and way != "robs").size())
	check("this game has brought its own, at home: %s" % ", ".join(alife.people.map(func(one: Folk) -> String: return one.called)), alife.people.size() > 0 and alife.people.all(func(one: Folk) -> bool: return one is Civilian and Building.home_of(Building.short(one.place)) == one.data.home))
	check("every deed that a way of living names exists", Living.WAYS.values().all(func(way: Dictionary) -> bool: return way.deeds.all(func(id: String) -> bool: return id == "roam" or Deeds.ALL.has(id))))


func _search() -> void:
	var one := one_who("settles", HOME, 900.0)
	var room := "apt_2408"
	var lies := food_in(room)
	one.living()._ate = true
	one.enter(Building.place(room), 700.0)
	one.living().job = {deed = "search", place = Building.place(room), x = 700.0, worth = 1.0, there = true}
	one.living().band.want(Band.Wants.DO, [Building.place(room), 700.0])
	live(90.0, func() -> bool: return one.living().job.get("deed", "") != "search" or one.living().job.place != Building.place(room))
	check("what they find is gone from the drawers: %d of %d, %d in the bag" % [lies - food_in(room), lies, one.kit.rations], one.kit.rations > 0 and lies - food_in(room) == one.kit.rations)
	check("and never more than two or so from one round", one.kit.rations <= 4)
	check("they know where they have looked", alife.looted.has(Building.place(room)))
	var had: int = one.kit.rations
	one.needs.levels.food = 0.3
	one.eat()
	live(8.0)
	check("a meal fills them and is gone", one.needs.levels.food > 0.6 and one.kit.rations == had - 1)
	one.needs.levels.food = 1.0
	one.pass_time(10.0)
	var eaten: float = 1.0 - one.needs.levels.food
	check("they eat one meal and a half in a day (%.3f in ten hours, I %.3f)" % [eaten, 10.0 / Needs.ALL.food.lasts], absf(eaten - Person.A_DAY * Person.RATION * 10.0 / 24.0) < 0.01)


func _water() -> void:
	var one := one_who("settles", HOME, 900.0, {pack = ["bottle"]})
	one.needs.levels.water = 0.3
	check("they drink at the tap and fill the bottle", do(one, "drink") and one.needs.levels.water > 0.9 and one.kit.water == 1)
	game.water_works = false
	one.needs.levels.water = 0.2
	one.loses("water")
	one.gets("bottle")
	check("once the pipes are dry there is no tap to go to", Deeds.of("drink").plan(one.living(), one).is_empty())
	game.blackout.happened = true
	check("after the water main broke they try the tap again", do(one, "drink") and one.needs.levels.water > 0.9 and one.kit.water == 1)
	var left := game.blackout.left_in(one.place)
	check("that took of what is left in the pipes (%d)" % left, left < Blackout.HOLDS and left >= Blackout.HOLDS - 4)
	check("and it is something to write to the neighbours", one.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "water"))
	game.blackout.draws(one.place, 99)
	one.needs.levels.water = 0.2
	one.loses("water")
	one.gets("bottle")
	check("they find out that it is dry, and do not go again", do(one, "drink") and one.needs.levels.water < 0.3 and Deeds.of("drink").plan(one.living(), one).get("place", "") != one.place)
	game.blackout.happened = false
	check("so they look for bottles instead", not one.living().content() and Living.WAYS.settles.water > one.living().bottles())
	game.water_works = true


func _home() -> void:
	var one := one_who("settles", HOME, 900.0, {pack = ["noodles", "beans", "beans", "noodles", "beans", "water", "water", "water"]})
	var life := one.living()
	life._ate = true
	life.enough = 5
	check("food goes into a drawer at home, one meal stays with them", do(one, "store") and life.stored(Civilian.FOOD) == 4 and one.kit.rations == 1)
	check("enough food is no reason to board up", life.content() and Deeds.of("board_up").plan(life, one).is_empty())
	one.mind.be_scared(Building.place("hall_24_east"), 0.4)
	check("after a fright they block the door, and that is loud", do(one, "board_up", 90.0) and life.is_boarded() and life.boards(HOME).makeshift)
	check("nobody walks in any more", game.is_locked(HOME))
	live(20.0)
	check("then they stay in", one.place == life.home_path())
	one.loses(one.a_meal())
	one.needs.levels.food = 0.4
	check("when they are hungry they take it out of the drawer", do(one, "fetch") and life.stored(Civilian.FOOD) == 3 and one.kit.rations == 1)
	life.store().items.fill(null)
	live(3.0)
	life.choose()
	check("with less than they want at home they want to look for more", life.enough == 5 and not life.content() and not Deeds.of("search").plan(life, one).is_empty())
	check("an empty drawer they notice", life.counted[life.home_path()] == 0)
	check("they take boards down before they leave", life.has_to_unboard(one, Building.place("hall_24_east"), 0.1))
	life.take_down_at_once()
	var two := one_who("settles", "apt_2408", 700.0, {pack = ["slat", "slat"]}, "apt_2408")
	two.mind.met_it = game.traces.now()
	check("with two boards it becomes a real barricade", do(two, "board_up", 60.0) and two.living().is_boarded() and not two.living().boards("apt_2408").makeshift)
	two.living().take_down_at_once()
	two.mind.met_it = -INF
	two.mind.fear.clear()
	check("once they are calm again they leave it open", Deeds.of("board_up").plan(two.living(), two).is_empty())
	one.mind.fear.clear()
	life.band.want(Band.Wants.REST, [life.home_path(), 0.0])
	game.clock.hour = 1.0
	one.needs.levels.food = 1.0
	one.needs.levels.water = 1.0
	for i in 900:
		life.band._rest(one, 0.05)
		one.live(0.05)
	var bed := InBed.of(game, one.place, one.x)
	check("at night they sleep in their bed", one.does == Soldier.Does.SLEEPS and not bed.is_empty()) # which bed depends on whose flat was dealt there; not all have a blanket
	game.resume(life.home_path(), one.x + 120.0)
	one.show_himself(0.1)
	var head: Vector2 = one.position + one._body.position + Vector2(0, -54).rotated(one._body.rotation)
	check("the head on the pillow (%s)" % head, absf(head.x - (bed.at.x - 54.0 * bed.facing)) < 1.0 and head.y < 270.0)


func _door() -> void:
	var one := one_who("settles", HOME, 900.0)
	var up := one.living().boards(HOME)
	up.makeshift = true
	up.built = 1.0
	up.left = Barricade.JUNK_HOLDS
	game.resume(Building.place(Building.ROOMS[HOME][1]), 600.0)
	await wait(0.2)
	var door: RoomDoor
	for node in game.level.get_children():
		if node is RoomDoor and node.leads_to == Building.place(HOME):
			door = node
	check("from the hall I notice that something is against it", door.boards_behind(game) != null)
	var here := game.shown_place()
	door.use(game)
	await wait(0.8)
	check("and it does not open", game.shown_place() == here)
	check("I can kick at it", door.second_prompt() == "Kick")
	door._land_on_boards(game)
	check("whoever lives there minds", one.mind.opinions.of("player") < 0.0 and up.is_up())
	while up.is_up():
		door._land_on_boards(game)
	check("until it gives way", not up.is_up() and door.boards_behind(game) == null)


func _moves() -> void:
	var one := one_who("moves", HOME, 900.0, {pack = ["beans", "beans", "beans", "water", "water"]})
	var life := one.living()
	life._ate = true
	do(one, "store")
	life.moves_at = 0.0
	check("nobody packs before they have seen another flat", Deeds.of("move").plan(life, one).is_empty())
	check("they go and look at one", do(one, "scout", 120.0) and one.place != Building.place(HOME))
	life.next_home = "apt_2406"
	one.memory.met = true
	one.mind.opinions.remember("fed", "player")
	var notes := game.left_notes.all.size()
	check("they pack up", do(one, "move", 120.0))
	check("and live somewhere else, with everything they had (%s)" % life.band.home, life.band.home == "apt_2406" and one.kit.rations == 3 and one.kit.water == 2 and life.moves_at > life.now())
	check("a friend leaves a note beside the old door that says where", game.left_notes.all.size() == notes + 1 and game.left_notes.all.back().place == Building.place(Building.ROOMS[HOME][1]) and "2406, floor 24" in game.left_notes.all.back().text and "Day %d," % game.clock.day in game.left_notes.all.back().text)
	print("      ", game.left_notes.all.back().text.replace("\n", " / "))
	var hung := func() -> int: return game.place_called(Building.place(Building.ROOMS[HOME][1])).get_children().filter(func(node: Node) -> bool: return node is Note and node.has_meta("left") and not node.is_queued_for_deletion()).size()
	var before: int = hung.call()
	game.left_notes.from_save(JSON.parse_string(JSON.stringify(game.left_notes.to_save())))
	check("a save keeps it", before == 1 and hung.call() == 1)
	life.band.home = "apt_2308" # they had to run, and found something else
	life.old_home = "apt_2406"
	one.mind.be_scared(Building.place("apt_2406"), 0.9)
	check("who had to run goes back to leave word", do(one, "leave_word", 120.0) and game.left_notes.all.back().place == Building.place(Building.ROOMS.apt_2406[1]) and "2308" in game.left_notes.all.back().text and life.old_home == "apt_2308")
	check("only once", Deeds.of("leave_word").plan(life, one).is_empty())
	life.band.home = "apt_2406"
	one.mind.fear.clear()
	life.next_home = ""
	one.mind.be_scared(life.home_path(), 0.95)
	life.band._leave_bad_home()
	check("whoever it came to wants to leave, but sees another flat first", life.must_go and life.band.home == "apt_2406" and life.wants_out())
	one.mind.fear.clear()
	life.must_go = false
	var nomad := one_who("wanders", HOME, 900.0)
	nomad.living().moves_at = 0.0
	nomad.living()._ate = true
	life.band.home = "apt_2308" # so that 2406 is free
	nomad.living().band._looked["home apt_2408"] = nomad.living().now() # somebody lies in there
	one.enter(one.living().home_path(), 700.0)
	live(400.0, func() -> bool: return nomad.living().band.home != HOME)
	check("whoever wanders goes to another flat by themselves (%s)" % nomad.living().band.home, nomad.living().band.home != HOME and nomad.living().moves_at - nomad.living().now() < 17.0)
	check("strangers leave no note", game.left_notes.all.size() == notes + 2)
	nomad.living().band.home = ""
	nomad.living().done_at.erase("scout")
	nomad.living().band._looked.clear()
	nomad.living().choose()
	check("without a home they go and find one", nomad.living().job.get("deed", "") == "scout")
	one.living().since = -100.0
	one.living().hungry_since = 0.01
	one.pack.clear()
	one.counts()
	if life.store():
		life.store().items.fill(null)
	life._think_over(one)
	check("a home that feeds nobody is given up", life.way in ["wanders", "robs"])


func _claims() -> void:
	var one := one_who("expands", HOME, 900.0, {pack = ["beans", "beans", "beans", "beans", "beans", "beans", "water", "water", "water"]})
	one.living()._ate = true
	check("with enough they take another flat", do(one, "claim", 120.0) and one.living().also.size() == 1)
	if one.living().also:
		check("others know whose it is", alife.holder_of(Building.place(one.living().also[0])) == one.living().band)


func _begs() -> void:
	game.resume(Building.place("office_apartment") if Building.ROOMS.has("office_apartment") else game.APARTMENT, 600.0)
	await wait(0.2)
	var mine := Building.short(game.shown_place())
	var one := one_who("settles", Building.ROOMS[mine][1], Building.ROOMS[mine][2] - 60.0)
	one.living()._ate = true
	one.living().job = {deed = "beg", place = one.place, x = Building.ROOMS[mine][2], worth = 1.0, room = mine}
	one.living().band.want(Band.Wants.DO, [one.place, one.x])
	live(8.0)
	var voice: DoorVoice
	for node in game.level.get_children():
		if node is DoorVoice:
			voice = node
	check("somebody knocks at my door and waits for an answer", voice != null)
	check("the box tells no name", game.speech.log.is_empty() or not one.called in str(game.speech.log[-1].called) if "log" in game.speech else true)
	game.inventory.take([Item.new("beans")], 0)
	one.feed_through_door()
	live(2.0)
	check("fed through the door they go, and remember it", one.kit.rations == 1 and one.likes_me() and one.living().job.get("deed", "") != "beg")
	one.living().band.home = "" # or the food would be theirs
	var rich := one_who("settles", HOME, 900.0, {pack = ["beans", "beans", "beans", "beans"], temper = 0.0})
	var poor := one_who("settles", Building.ROOMS[HOME][1], Building.ROOMS[HOME][2], {}, "apt_2408")
	var gave := 0
	for i in 12:
		(Deeds.of("beg") as DeedsOfPeople.Beg)._ask_who_lives_there(poor.living(), poor, {room = HOME})
	gave = poor.kit.rations
	check("whoever has enough gives a neighbor something, but not everything (%d)" % gave, gave > 0 and rich.kit.rations >= 2)


func _robs() -> void:
	var bandit := one_who("robs", HALL, 700.0, {pack = ["kitchen_knife"], temper = 0.9})
	var one := one_who("settles", HALL, 560.0, {pack = ["beans", "noodles", "water"], brave = 0.2}, "apt_2408")
	one.set_light(true)
	bandit.facing = -1.0
	alife.are_still = true
	live(2.5)
	alife.are_still = false
	check("somebody who robs goes for whoever they see", do(bandit, "rob", 30.0) and bandit.kit.rations == 2 and one.kit.rations == 0)
	check("who hates them from then on", one.mind.opinions.of(bandit.id_of()) < -50.0 and alife.is_hostile(one, bandit))
	check("and not twice in a row", Deeds.of("rob").plan(bandit.living(), bandit).is_empty())
	_clear_all()
	for pays: bool in [true, false]:
		_clear_all()
		game.resume(Building.place(HALL), 600.0)
		await wait(0.2)
		game.survivor.position.x = 600.0
		game.building.live[24] = true
		game.needs.levels.health = 1.0
		bandit = one_who("robs", HALL, 700.0, {pack = ["kitchen_knife"], temper = 0.9})
		bandit.living().job = {deed = "rob", place = bandit.place, x = 600.0, worth = 1.0, who = "player"}
		bandit.living().band.want(Band.Wants.DO, [bandit.place, 600.0])
		bandit.mind.senses.be_told("player", bandit.place, 600.0) if bandit.mind.senses.has_method("be_told") else null
		bandit.facing = -1.0
		live(4.0, func() -> bool: return bandit.living().job.has("asked"))
		if not bandit.living().job.has("asked"):
			check("they stop me", false)
			continue
		check("they stop me, and I can answer (%s)" % CivilianTalk.THREATS.has(bandit.says), CivilianTalk.tree(bandit) == CivilianTalk.ROBBER)
		if pays:
			game.inventory.take([Item.new("beans")], 0)
			check("I pay with a tin", bandit.take_food() == "paid")
			live(3.0)
			check("and they leave me alone", not alife.is_hostile(bandit, game.survivor) and bandit.living().job.get("deed", "") != "rob")
		else:
			bandit.refuse_them()
			live(1.0)
			check("I say no, and there is a knife", alife.is_hostile(bandit, game.survivor))


func _swaps() -> void:
	var one := one_who("settles", HALL, 600.0, {pack = ["beans", "beans", "beans"]})
	var other := one_who("settles", HALL, 700.0, {pack = ["water", "water", "water"]}, "apt_2408")
	one.facing = 1.0
	other.facing = -1.0
	other.set_light(true)
	alife.are_still = true
	live(2.5)
	alife.are_still = false
	var traded := do(one, "swap", 30.0)
	check("two who miss what the other one has trade it (%s, %s and %s)" % [traded, one.pack, other.pack], traded and one.kit.water > 0 and other.kit.rations > 0 and one.kit.rations > 0 and other.kit.water > 0)


func _army() -> void:
	squad._go(Squad.Task.AWAY)
	var man: Soldier = squad.men[0]
	man.enter(Building.place(HALL), 500.0) if man.has_method("enter") else null
	man.start(Soldier.Does.STANDS)
	man.kit.rations = 3
	var one := one_who("settles", HALL, 760.0)
	one.facing = -1.0
	man.facing = 1.0
	man.gun_light_on = true
	one.needs.levels.health = 0.5
	alife.are_still = true
	live(3.0)
	alife.are_still = false
	check("they are no enemies", not alife.is_hostile(man, one) and not alife.is_hostile(one, man))
	check("somebody who sees a uniform goes there and asks", do(one, "ask_soldiers", 60.0))
	check("they have no time, so there is only a word", not squad.rescue.has(one) and one.place == Building.place(HALL))
	check("whoever robs somebody before their eyes becomes their enemy", _soldiers_mind(man, one))
	_clear_all()
	squad._go(Squad.Task.SEARCH)
	man.enter(Building.place(HALL), 500.0)
	man.start(Soldier.Does.STANDS)
	man.gun_light_on = true
	man.facing = 1.0
	one = one_who("settles", HALL, 760.0)
	one.needs.levels.health = 0.5
	one.facing = -1.0
	alife.are_still = true
	live(60.0, func() -> bool:
		game.medics.soldiers_treat(0.05)
		return one.needs.levels.health >= 0.699)
	alife.are_still = false
	check("and the medic brings them back to 70 (%.2f)" % one.needs.levels.health, is_equal_approx(one.needs.levels.health, 0.7) or one.needs.levels.health > 0.69)
	squad._go(Squad.Task.AWAY)
	man.place = ""
	man.start(Soldier.Does.ABOARD)


func _soldiers_mind(man: Soldier, one: Civilian) -> bool:
	var bandit := one_who("robs", HALL, 700.0, {pack = ["kitchen_knife"]})
	(Deeds.of("rob") as DeedsOfPeople.Rob)._from(bandit.living(), bandit, one)
	return alife.is_hostile(man, bandit)


func _mourns() -> void:
	var one := one_who("settles", HALL, 760.0)
	var other := one_who("settles", HALL, 600.0, {pack = ["beans", "water"]}, "apt_2408")
	alife.lose(other, null)
	one.facing = -1.0
	one.set_light(true)
	live(4.0)
	var body := game.carrion.all().filter(func(it: Carrion.Remains) -> bool: return it.place == Building.place(HALL))
	check("whoever dies lies there with what they had", body.size() == 1 and body[0].body.items.any(func(item: Item) -> bool: return item != null and item.id == "beans"))
	if body.is_empty():
		return
	one.mind.found["body " + body[0].id] = one._game.traces.now()
	check("somebody who finds them mourns", do(one, "mourn", 40.0))
	check("and then goes through their pockets", do(one, "strip_body", 40.0) and one.kit.rations >= 1)


func _plea() -> void:
	var got := {}
	for i in 60:
		_clear_all()
		var one := one_who("settles", HALL, 760.0, {careful = 0.2, curious = 0.6})
		var said := one.living().band.hears_plea(Building.place(HALL), 300.0, null)
		got[said] = got.get(said, 0) + 1
	check("most fall for a voice that calls for help: %s" % got, got.get("falls", 0) > 30 and got.get("falls", 0) < 60)
	got.clear()
	for i in 60:
		_clear_all()
		var one := one_who("settles", HALL, 760.0, {careful = 0.7, curious = 0.3})
		one.mind.lessons["faces"] = 1.0
		var said := one.living().band.hears_plea(Building.place(HALL), 300.0, null)
		got[said] = got.get(said, 0) + 1
	check("careful people who know about faces mostly do not: %s" % got, got.get("falls", 0) < 25)


func _talks() -> void:
	var one := one_who("settles", HALL, 700.0, {pack = ["beans", "beans", "beans", "lockpick"], name = "Test Person", room = "2403", work = "Cook"})
	for tree: Dictionary in [CivilianTalk.FACE, CivilianTalk.ROBBER, CivilianTalk.BEGGAR]:
		var fine := true
		var words := one.words()
		for id: String in tree.nodes:
			for says: String in ([tree.nodes[id].says] if tree.nodes[id].says is String else tree.nodes[id].says):
				fine = fine and not "{" in says.format(words)
			for answer: Dictionary in tree.nodes[id].get("answers", []):
				fine = fine and (answer.get("to", "") == "" or tree.nodes.has(answer.to)) and (not answer.has("do") or one.has_method(answer.do)) and (not answer.has("if") or one.has_method(str(answer.if).trim_prefix("!")))
		check("every answer leads somewhere and every word is filled in", fine)
	for id: String in ["beans", "water"]:
		game.inventory.take([Item.new(id)], 0)
	check("I give a meal and get something for it", one.take_food() == "thanks_with" and one.kit.rations == 4 and not "lockpick" in one.pack)
	check("and water", one.take_water() == "thanks" and one.kit.water == 1)
	check("once they like me they share, once", one.share_food() == "shares" and one.share_food() == "no_food")


func _outside() -> void:
	var bold := one_who("settles", HOME, 900.0, {careful = 0.1, brave = 0.9})
	var timid := one_who("settles", "apt_2408", 700.0, {careful = 0.8, brave = 0.2}, "apt_2408")
	check("bold people want less at home than timid ones (%d and %d meals)" % [bold.living().enough, timid.living().enough], bold.living().enough == 1 and timid.living().enough == 4)
	bold.living()._ate = true
	var halls := bold.mind.been.size()
	check("they go out to look around, in more than one hall", do(bold, "look_around", 400.0) and bold.mind.been.size() >= halls + 2)
	check("and then not again at once", Deeds.of("look_around").plan(bold.living(), bold).is_empty())
	for one: Civilian in [bold, timid]:
		one.mind.fear.clear()
		one.mind.met_it = game.traces.now() - 10.0
	check("a fright lasts longer for the timid", timid.mind.is_afraid() and not bold.mind.is_afraid())


func _light() -> void:
	var one := one_who("settles", HOME, 900.0)
	var path := Building.place(HOME)
	var blinds := game.place_called(path).get_children().filter(func(node: Node) -> bool: return node is WindowBlinds)
	for i in blinds.size():
		do(one, "light", 40.0)
	check("by day they want all %d blinds open" % blinds.size(), blinds.size() > 0 and blinds.all(func(node: WindowBlinds) -> bool: return node.raised) and Deeds.of("light").plan(one.living(), one).is_empty())
	one.mind.met_it = game.traces.now()
	do(one, "light", 40.0)
	check("afraid of being seen they close them", blinds.any(func(node: WindowBlinds) -> bool: return not node.raised))
	one.mind.met_it = -INF
	game.clock.hour = 22.0
	check("in the dark they close them too", not DeedsOfLight.SeeToLight.wants_open(one.living()))
	game.clock.hour = 10.0


func _power() -> void:
	var path := Building.place(HOME)
	var box := game.dangers.box_for(path)
	var number := game.building.floor_of(path)
	var was: bool = game.building.live[number]
	game.building.live[number] = true
	box.broken = true
	box.set_on(false)
	game.building.plugs[box.get_parent().scene_file_path] = false
	var one := one_who("settles", HOME, 900.0, {brave = 0.1, intelligence = 5})
	check("shy people do not try", Deeds.of("power").plan(one.living(), one).is_empty())
	one.mind.brave = 0.9
	check("brave ones go to the switch and see that it is broken", do(one, "power", 90.0) and one.living().needs_scrap and not box.plug)
	check("then they look out for scrap, and do not go again without", not one.wants_thing("spark_plug") and one.wants_thing("electric_scrap") and Deeds.of("power").plan(one.living(), one).is_empty())
	one.gets("electric_scrap")
	one.gets("electric_scrap")
	one.living().done_at.erase("power")
	check("with two pieces they repair it", do(one, "power", 90.0) and box.plug and game.building.has_power(path) and not "electric_scrap" in one.pack)
	box.knock_out(game)
	game.building.plugs[box.get_parent().scene_file_path] = false
	one.gets("toolbox")
	one.living().done_at.erase("power")
	var water := LiveWater.new()
	water.half = 40.0
	water.position = Vector2(box.position.x + 200.0, 292.0)
	box.get_parent().add_child(water)
	game.dangers._grounds.clear()
	check("not with a cable in the water, whoever turned it off had a reason", do(one, "power", 90.0) and not box.plug and Deeds.of("power").plan(one.living(), one).is_empty())
	water.free()
	game.dangers._grounds.clear()
	one.living().done_at.erase("power")
	check("a toolbox does it as well", do(one, "power", 120.0) and box.plug and "toolbox:2" in one.pack)
	box.set_on(false)
	one.living().done_at.erase("power")
	check("one that is only off takes nothing", do(one, "power", 120.0) and box.plug and "toolbox:2" in one.pack)
	box.set_on(true)
	game.building.live[number] = was


## The main electrical room was wrecked.
func _mains() -> void:
	squad._cut_chain()
	var one := one_who("settles", HOME, 900.0, {brave = 0.1, intelligence = 5})
	for which in 2:
		game.mains.break_at_once(which)
	check("shy people do not go to the main electrical room", Deeds.of("mains").plan(one.living(), one).is_empty())
	one.mind.brave = 0.9
	check("brave ones go up and repair what is broken", do(one, "mains", 400.0) and game.mains.broken().is_empty())
	one.living().done_at.erase("mains")
	check("with everything whole nobody goes", Deeds.of("mains").plan(one.living(), one).is_empty())


func _keeps() -> void:
	var one := one_who("expands", HOME, 900.0, {pack = ["beans", "beans", "beans", "beans", "water", "water"]})
	var life := one.living()
	life._ate = true
	do(one, "store")
	life.also.append("apt_2408")
	life.done_at.beg = 3.0
	var kept: Dictionary = str_to_var(var_to_str(alife.to_save()))
	life.stores.clear()
	life.also.clear()
	one.pack.clear()
	life.way = "robs"
	alife.from_save(kept)
	check("a saved game knows how they live, what they carry and where their food is", life.way == "expands" and one.pack.size() == 2 and life.stored(Civilian.FOOD) == 3 and life.also == ["apt_2408"] and life.done_at.beg == 3.0)

	alife.add(Civilians._entry(Residents.all().filter(func(who: Dictionary) -> bool: return who.get("wears", "") != "")[0].merged({home = "apt_2404"}), RandomNumberGenerator.new()))
	SaveGame.pending = {alife = str_to_var(var_to_str(alife.to_save()))}
	var again := Civilians.for_this_game(game)
	SaveGame.pending = {}
	check("and who is alive in it, nobody new", again.size() == 1 and again[0].name == alife.people[-1].called and again[0].home == "apt_2404")


func _hours() -> void:
	var one := one_who("settles", HOME, 900.0)
	var nomad := one_who("wanders", "apt_2408", 700.0, {}, "apt_2408")
	var had := one.living().meals() + nomad.living().meals()
	var before := Time.get_ticks_msec()
	var fed: float = nomad.needs.levels.food # what they find may be eaten already
	alife.pass_hours(12.0)
	var took := Time.get_ticks_msec() - before
	check("while I sleep they go on with it: %d and %d meals, %s" % [one.living().meals(), nomad.living().meals(), "boarded up" if one.living().is_boarded() else "open"], had == 0 and one.living().meals() > 0 and (nomad.living().meals() > 0 or nomad.needs.levels.food > fed - 0.2))
	check("quickly (%d ms)" % took, took < 1500)
	print(alife.doing())


## Whoever starts the game in the hours they sleep lies in a bed, in every home, upstairs too, and couples share one.
func _beds() -> void:
	var homes := {}
	for who: Dictionary in Residents.all():
		var home := Civilians.home_of(who)
		if home and home != Flats.HOME and Flats.exists(Building.place(home)):
			homes[home] = true
	var floor_ones := []
	for home: String in homes:
		_clear_all()
		game.clock.day = 1
		game.clock.hour = 3.0
		var pair := [one_who("settles", home, 300.0, {band = home}, home)]
		if home == "apt_2603":
			pair.append(one_who("settles", home, 300.0, {band = home}, home))
		for one: Civilian in pair:
			alife._comes(one)
		for one: Civilian in pair:
			if one.does != Soldier.Does.SLEEPS or InBed.of(game, one.place, one.x, one).is_empty():
				floor_ones.append(home)
				print("      %s at %s %d, day %s, %s, sleeps %s, home of the band %s" % [home, one.place.get_file(), one.x, one.data.day, Soldier.Does.keys()[one.does], one.schedule[0], alife.band_of(one).home])
		if pair.size() > 1:
			var spots := pair.map(func(one: Civilian) -> Vector2: return InBed.of(game, one.place, one.x, one).get("at", Vector2.ZERO))
			check("a couple lies side by side in one bed, at %s" % [spots], pair[0].x == pair[1].x and spots[0] != spots[1])
	check("nobody starts asleep on the floor in any of %d homes %s" % [homes.size(), floor_ones], homes.size() > 10 and floor_ones.is_empty())


## What they leave where they walk, and that the Mimic goes after it, into the room where it ends.
func _tracks() -> void:
	var t := game.traces
	var hall := Building.place("hall_24_south")
	var one := one_who("settles", "hall_24_south", 200.0)
	var id := one.id_of()
	var kinds := func(place: String) -> Array: return t.in_place(place).filter(func(mark: Dictionary) -> bool: return Traces.whose(mark) == id).map(func(mark: Dictionary) -> String: return mark.kind)
	var goes := func(to: float, speed: float, quietly := false) -> void:
		for i in 900:
			if one.go(to, speed, 0.1, quietly):
				return
	var count := {}
	for how: String in ["walks", "sneaks", "runs", "bleeds"]:
		count[how] = []
		one.needs.bleeds = 0.12 if how == "bleeds" else 0.0
		for i in 6:
			t.marks.clear()
			one.x = 200.0
			goes.call(1400.0, Person.RUNS if how == "runs" else 80.0, how == "sneaks")
			count[how] += kinds.call(hall)
	one.needs.bleeds = 0.0
	for how: String in count:
		var each := {}
		for kind: String in count[how]:
			each[kind] = each.get(kind, 0) + 1
		print("      %s, six times through the hall: %s" % [how, each])
	check("whoever walks leaves prints", count.walks.count("print") >= 9 and not "run" in count.walks)
	check("who sneaks hardly any", count.sneaks.size() * 3 < count.walks.size())
	check("who runs scuffs, sweat and skid marks", "scuff" in count.runs and "sweat" in count.runs and count.runs.count("run") > 20)
	check("a wound drips all the way", count.bleeds.count("blood") > 30)
	t.marks.clear()
	one.enter(hall, 700.0)
	one.be_struck(600.0)
	check("a hit leaves blood", kinds.call(hall) == ["blood"])
	t.marks.clear()
	for i in 30:
		t.add(hall, 100.0 + 40.0 * i, "print", 0.8, 1.0)
		for j in 3:
			t.add(hall, 110.0 + 13.0 * (i * 3 + j), "print", 0.8, 1.0, "somebody_%d" % j)
	var mine := t.in_place(hall).filter(func(mark: Dictionary) -> bool: return Traces.whose(mark) == "player").size()
	check("they do not push out those of the survivor (%d of %d)" % [mine, t.in_place(hall).size()], mine == Traces.MOST and t.in_place(hall).size() <= Traces.MOST + Traces.MOST_OTHERS)
	alife._signs.clear()
	for mark: Dictionary in t.in_place(hall):
		mark.at -= 0.0 if Traces.whose(mark) == "player" else 0.6
	check("nobody makes anything of a neighbour's old prints", alife.signs_in(hall).size() == alife.signs_in(hall).filter(func(sign: Dictionary) -> bool: return sign.get("by", "player") == "player").size())
	t.marks.clear()
	var home := Building.place(HOME)
	hall = game.building.section_of(home)
	var way: Array = game.building.ways(hall).filter(func(each: Array) -> bool: return each[0] == home)[0]
	for i in 5:
		t.add(hall, way[1] - 400.0 + 95.0 * i, "print", 0.8, 1.0, id)
	t.add(home, way[2] + 20.0, "print", 0.8, 1.0, id)
	one.place = "" # nowhere near any more
	mimic.settle()
	mimic._followed = 0
	mimic._read_to.clear()
	mimic.senses.forget()
	mimic.place = hall
	mimic.x = way[1] - 440.0
	mimic.met = 1
	mimic._to_sniff = 1000.0
	GameMap.now["cast"] = {father = {intelligence = 4}}
	for level: int in game.building.live:
		game.building.live[level] = false # in the light it would see to the lamps first
	check("the Mimic takes up their trail", mimic._take_up_trail(200.0) and mimic._trail_of == id)
	var took := live(40.0, func() -> bool: return mimic.state != Mimic.State.TRACK, true)
	print("      after %.1f s it is at %d in %s, state %s" % [took, mimic.x, Building.short(mimic.place), Mimic.State.keys()[mimic.state]])
	var known: Dictionary = mimic.senses.last_known(id)
	check("and knows where it leads (%s, %s)" % [Building.short(known.get("place", "nowhere")), known.get("how", "")], known.get("how", "") == "track" and known.place == home)
	check("as of when they were there", known.at <= t.now() and not mimic.senses.has(id))
	GameMap.now.erase("cast")


## Whoever finds a recent trace of mine knows whose it is: by name when we have met, else by the shoes. They go by it.
func _recent() -> void:
	var t := game.traces
	var hall := Building.place("hall_24_north")
	var one := one_who("settles", "hall_24_north", 500.0)
	var tracks := one.mind.tracks
	game.building.live[24] = true
	var finds := func(kind: String, hours: float, who := "player", x := 560.0) -> void:
		t.marks.clear()
		t.add(hall, x, kind, 1.0, 1.0, who)
		t.marks[hall][0].at -= hours
		alife._signs.clear()
		one.mind.found.clear()
		one.mind.senses.forget()
		one._said.clear()
		one.says = ""
		one.facing = 1.0
		one.mind._find_things()
	one.memory.met = true
	one.data.curious = 0.5
	for kind: String in ["print", "dirt"]:
		finds.call(kind, 0.1)
		check_quiet(one.says == "" and one.mind.senses.last_known("player").is_empty() and one.mind.senses.last_known(Alife.SOMEBODY).is_empty() and tracks.hello() == "", "most make nothing of my %s (%s)" % [kind, one.says])
	check("most residents make nothing of my tracks", tracks.seen.has("player") and not tracks.cares())
	one.mind.latest = {}
	finds.call("blood", 0.1)
	check("blood still scares them, but they don't go after it", one.mind.latest.get("what", "") == "blood" and one.mind.senses.last_known(Alife.SOMEBODY).is_empty() and one.mind.senses.last_known("player").is_empty())
	t.marks.clear()
	alife._signs.clear()
	t.strange.clear()
	t.add_strange(hall, 560.0, "foot", 1.0, 1.0)
	one.mind.found.clear()
	one.mind._find_things()
	check("the monster's they do notice", not one.mind.senses.last_known(Mind.IT).is_empty())
	t.strange.clear()
	tracks.seen.clear()
	var care := alife.people.filter(func(it: Folk) -> bool: return it is Civilian and it.mind.tracks.cares()).size()
	print("      %d of %d here care about tracks" % [care, alife.people.size()])
	one.data.curious = 0.9
	one.memory.met = false
	finds.call("dirt", 0.7)
	check("an old one is only somebody's", tracks.seen.is_empty() and one.mind.senses.last_known("player").is_empty() and not one.mind.senses.last_known(Alife.SOMEBODY).is_empty() and one.says == "")
	finds.call("print", 0.1)
	check("a stranger is a pair of shoes (%s)" % one.says, tracks.seen.has("player") and one.mind.senses.last_known("player").is_empty() and one.says != "" and not Manifest.HOME in one.says)
	var hello := tracks.hello()
	check("until we meet (%s)" % hello, "shoe" in hello and tracks.hello() == "")
	one.memory.met = true
	finds.call("print", 0.1)
	check("whoever has met me knows it was me (%s)" % one.says, one.mind.senses.last_known("player").get("how", "") == "found" and Manifest.HOME in one.says)
	check("as of then, not as of now", one.mind.senses.since("player") > 10.0 and not one.mind.senses.has("player"))
	one.data.curious = 0.1
	var news: Dictionary = one.mind.senses.last_known("player")
	var band := alife.band_of(one)
	check("nobody follows whoever is nothing to them", not band._wonders(news))
	one.mind.opinions.remember("fed", "player")
	check("a friend does", band._wonders(news))
	one.data.curious = 0.9
	one.mind.opinions.remember("robbed", "player")
	one.mind.opinions.remember("robbed", "player")
	check("and nobody follows whom they can't stand", not band._wonders(news))
	one.mind.opinions.all.clear()
	finds.call("print", 0.1, "convert:kit_marlow")
	check("one of its own is not found out by its shoes", one.mind.senses.last_known("convert:kit_marlow").is_empty())
	one.data.curious = 0.5 # whoever was robbed looks at tracks as well
	var life := one.living()
	var home := life.home_path()
	for node in game.place_called(home).get_children():
		if node is Stash and not node is Corpse and not node.on_floor:
			life.stores[home] = str(node.name)
	check("they have somewhere to put things", life.store() != null)
	for what: String in ["stole", "broke_in"]:
		for clean: bool in [false, true]:
			t.marks.clear()
			tracks.seen.clear()
			tracks.wary_until = -999.0
			one.mind.found.clear()
			one.mind.opinions.all.clear()
			life.wronged.clear()
			alife._signs.clear()
			game.building.doors[home] = 2
			one.enter(home, 300.0)
			t.marks.clear()
			life.count()
			life._mind_door(one)
			check_quiet(life.wronged.is_empty(), "nothing has happened yet")
			if what == "stole":
				life.counted[home] += 1
			else:
				game.building.doors[home] = 0
			if not clean:
				t.add(home, 340.0, "touch", 1.0)
			alife._signs.clear()
			one.facing = 1.0
			one.mind._find_things()
			life._mind_store(one)
			life._mind_door(one)
			life._mind_culprit(one)
			var minds := one.mind.opinions.of("player")
			if clean:
				check("%s: without a trace nobody knows who it was" % what, minds == 0.0 and life.wronged.has(what))
			else:
				check("%s: my traces give me away (%d, %s)" % [what, minds, one.says], minds < -30.0 and life.wronged.is_empty())
				var says := tracks.hello()
				check("and I get to hear it (%s)" % says, says in WhoseTracks.ACCUSES[what])
	game.building.doors[home] = 2
	check("and they look at tracks from then on", tracks.cares())
	var kept := one.mind.to_save()
	check("a save keeps it", kept.has("tracks") and life.to_save().has("wronged"))


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(what, false)


## Nobody searches the same flat twice, and whoever hears somebody name it does not go there either.
func _searched() -> void:
	var one := one_who("settles", "apt_2403", 900.0)
	var other := one_who("settles", "apt_2304", 900.0)
	var third := one_who("settles", "apt_2303", 900.0)
	var far := one_who("settles", "apt_2401", 900.0)
	var path := Building.place("apt_2408")
	one.enter(path, 700.0)
	for node: Node in game.place_called(path).get_children():
		if node is Stash:
			one.living().has_searched("apt_2408 %s" % node.name)
	DeedsOfFood.Search.new()._has_searched(one.living(), path)
	check("they know that it is empty", one.mind.searched.knows(path) and not path in one.living().band._unsearched_around(1))
	game.clock.hour += 24.0 * 5.0
	check("five days later they still don't go there", not path in one.living().band._unsearched_around(1))
	check("the others know nothing of it", not other.mind.searched.knows(path) and path in other.living().band._unsearched_around(1))
	var hall := Building.place("hall_24_north")
	one.enter(hall, 500.0)
	other.enter(hall, 560.0)
	third.enter(hall, 640.0)
	far.enter(Building.place("stairs_22"), 400.0)
	var lines: Array = one.mind.searched.lines_for(other)
	check("there is something to tell: %s" % [lines[0][1] if lines else "nothing"], lines.size() == 2 and "2408" in lines[0][1])
	check("not before it is said", not other.mind.searched.knows(path))
	game.speech.say(lines[0][1], one)
	check("whoever it was said to knows it", other.mind.searched.knows(path) and not path in other.living().band._unsearched_around(1))
	check("whoever stands by has heard it too", third.mind.searched.knows(path))
	check("whoever is far away has not", not far.mind.searched.knows(path))
	check("nobody tells them twice", one.mind.searched.lines_for(other).is_empty())
	var kept: Dictionary = other.mind.to_save()
	other.mind.searched.all.clear()
	other.mind.from_save(kept)
	check("it is kept in a saved game", other.mind.searched.knows(path))
	one.mind.searched.did(Building.place("apt_2406"))
	other.mind.searched.did(Building.place("apt_2404"))
	alife._talked.clear()
	alife._let_them_talk()
	for i in 300: # only the talking goes on
		game.speech._go_on(0.1)
	check("when they meet they tell each other", one.mind.searched.knows(Building.place("apt_2404")) and other.mind.searched.knows(Building.place("apt_2406")))


## Whoever is awake at home answers my knock, although I still turn away from the door just then.
func _knocked() -> void:
	for room: String in ["apt_2001", "apt_2201"]: # wood and metal
		var at: Array = Building.ROOMS[room]
		game.resume(Building.place(at[1]), at[2] - 10.0)
		_clear_all()
		one_who("hoards", room, 500.0, {brave = 0.3}, room)
		await wait(0.6)
		await game.actions._knock_door(game.level.get_node("To" + at[0]))
		var talk := Conversation.current(game)
		check("somebody in %s answers a knock" % room, talk != null)
		if talk:
			talk.close()
		await wait(0.3)
