extends "res://dev/alife.gd"
## Development only: the officers of floor 20 (see Police). After `--`: a part to run only that, or a folder for pictures.

const CHECKS := ["there", "lies", "reads", "supply", "mends", "welds", "climb", "signal", "card", "collect", "convert", "fight", "army", "joined", "flare", "warned", "hours", "saved", "follows", "stairs", "guns", "locks", "power", "partner", "colleague", "notes", "arrives", "stock", "pairs", "ids", "cells", "beds", "grille", "shares_out", "calm", "arrests", "robbed", "full", "helpers", "grounded", "nurse", "guards", "armed", "blades", "causes", "chain", "plugs", "lights"]

var folder := ""
var post := ""
## The soldiers have no plans of their own meanwhile, neither on another floor nor in the air.
var squad_waits := false
var first: Officer
var second: Officer
var third: Officer


func _ready() -> void:
	SaveGame.file = "user://police_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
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
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	folder = what if "/" in what else ""
	if folder:
		await _pictures()
	else:
		for part: String in CHECKS:
			if what == "" or part in what.split(","):
				seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
				await call("_" + part)
		if what in ["duels", "duels_taught"]:
			_duels(what == "duels_taught")
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Only the officers, in their checkpoint, with full stomachs, at noon.
func _set_up(day := 4, shut := false) -> void:
	alife.holding.knows_me = true # they have seen my ID, and my badge if I am from the police
	for one: Officer in [first, second, third]: # dev/nypd looks at their cameras and sensors
		if one and one.living():
			for deed: String in ["set_gear", "move_gear", "ask_gear"]:
				one.living().did(deed)
	for talk: Node in get_tree().get_nodes_in_group("conversations"): # one that somebody began in the part before
		talk.remove_from_group("conversations")
		talk.queue_free()
	_clear_all()
	for one: Convert in game.converts.all.duplicate():
		one.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()
	alife.custody.with.clear()
	alife.custody.said_no.clear()
	alife.custody.gave_gun = false
	alife.ascent = Ascent.new(game)
	alife.police_radio = PoliceRadio.new(game)
	alife.door_rounds = DoorRounds.new(game)
	for number: int in DoorRounds.FIRST: # dev/police_radio doors looks at that
		for room: String in DoorRounds.doors(number):
			alife.door_rounds.checked[room] = {at = 0.0, what = "empty"}
	squad.rescue.with.clear()
	alife.greetings.from_save({})
	alife.greetings._me_next = INF # see dev/company for that
	alife.gun_orders = GunOrders.new(game)
	game.factions.all.police.standing = 0.0
	game.building.chained = true
	game.building.exit_shut = true
	game.building.floor_22_shut = true
	game.building.live[21] = true
	game.building.live[22] = false
	game.building.post_shut = shut
	game.building.post_work = 0.0
	for side: String in Building.POST_AT:
		for node: Node in game.place_called(Building.place(side)).get_children():
			if node is StairHeap:
				node.is_open = not shut
				node.amount = float(not shut)
	alife.looted.clear()
	alife.partners.with.clear()
	_engine(true)
	game.building.vents_sealed.clear()
	game.clock.day = day
	for about: Dictionary in Police.roster():
		alife.add(about)
	first = alife.person("nypd_delgado")
	second = alife.person("nypd_boyd")
	third = alife.person("nypd_kowalski")
	alife.band_of(first).members.sort_custom(func(one: Folk, _other: Folk) -> bool: return one == first) # a saved game may have had the other one in front
	for one: Officer in [first, second, third]:
		alife._comes(one)
		one.start(Soldier.Does.STANDS) # some of them come in asleep
		one.needs.levels.food = 0.9
		one.needs.levels.water = 0.9
		one.mind.lessons.erase("faces")
	for room: String in [post, Police.storage()]:
		for node in game.place_called(room).get_children():
			if node is Stash:
				node._fill()
				node.items.fill(null)
	for hall: String in [game.building.section_of(post), Building.place("hall_21_south"), Building.place("hall_21_north")]: # with light, and a part that wants it dark takes one out
		if game.dangers.box_for(hall):
			game.dangers.box_for(hall).set_on(true)
	for one: Officer in [first, second, third]:
		(one.living() as Duty)._look_at_floor()
	alife.stops.kills = 0.0
	alife.stops.leaves_cuffed = 0.0
	alife.stops.scenes.clear()
	alife.stops.me_at = game.traces.now()


## The generator of their floor: it runs, or it has no plug.
func _engine(runs: bool) -> void:
	var it := game.building.generator_of(Police.FLOOR)
	if runs and not it.running:
		it.start_for(game, Building.place(Building.GENERATORS[Police.FLOOR][0]))
	elif not runs:
		it.stop()
		it.take_plug()


## They do nothing by themselves for that long but what a check asks for.
func _rests(one: Officer, seconds := 9999.0) -> void:
	var band := alife.band_of(one)
	band.living.stop()
	band.want(Band.Wants.REST, [post, 0.0])
	band._until = seconds


func _starts(one: Officer, deed: String) -> bool:
	var life := one.living()
	life.stop()
	var next := Deeds.of(deed).plan(life, one)
	if next:
		(life as Duty).begin(deed, next)
	return not next.is_empty()


## Goes on until then. A noise that they look at in between does not keep them from it for good.
func _sees_to_it(one: Officer, deed: String, until: Callable) -> void:
	for i in 60:
		if until.call():
			return
		if one.living().job.get("deed", "") != deed or alife.band_of(one).wants != Band.Wants.DO:
			_starts(one, deed)
		goes(5.0, until)


## Converts live as well.
func goes(seconds: float, until := Callable(), it_lives := false) -> float:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(STEP / 180.0)
		if it_lives:
			mimic._live(STEP)
		game.bullets.update(STEP)
		if not squad_waits:
			squad._process(STEP)
		alife._process(STEP)
		if alife.stops.scenes or alife.social.talking: # they wait for each other to finish
			game.speech._process(STEP)
		for one: Convert in game.converts.all.duplicate():
			one.live(STEP)
		gone += STEP
		if until.is_valid() and until.call():
			break
	return gone


func _hall() -> String:
	return Building.place(Building.ROOMS[Building.short(post)][1])


func _there() -> void:
	var dealt := alife.people.filter(func(one: Folk) -> bool: return one is Officer)
	check("three officers are in a dealt game, and at home in the checkpoint", dealt.size() == 3 and dealt.all(func(one: Folk) -> bool: return alife.band_of(one).home == Building.short(post)))
	_set_up()
	check("the police are a group with a story, friends of the Navy, enemies of the monster", game.factions.of("police").short == "NYPD" and game.factions.of("police").is_friend_of("military") and game.factions.of("military").is_friend_of("police") and game.factions.of("police").is_hostile_to("mimics"))
	check("two of them go out together, one stays", alife.band_of(first) == alife.band_of(second) and alife.band_of(third) != alife.band_of(first) and first.living().way == "patrols" and third.living().way == "guards")
	check("they are armed and wear a vest", [first, second, third].all(func(one: Officer) -> bool: return one.can_shoot() and one.data.vest))
	check("nobody hates anybody there", not alife.is_hostile(first, third) and not alife.is_hostile(first, game.survivor) and not alife.is_hostile(first, squad._all[0]) and not alife.is_hostile(squad._all[0], first))
	for one: Officer in [first, second, third]:
		check("%s has words for the console" % one.called, Behavior.of(game, one).doing != "" and Behavior.of(game, one).kind == "police")


func _lies() -> void:
	var locker := game.place_called(Squad.ROOF).get_node("FlareLocker") as Stash
	locker._fill()
	check("the locker on the roof has one left", locker.items.any(func(item: Item) -> bool: return item != null and item.id == "flare"))
	check("none in the lair of the monster", not game.place_called(Mimic.NEST).has_node("FlareInLair"))


## They only know that the flares from the roof are gone once one of them has read it somewhere.
func _reads() -> void:
	_set_up()
	var duty := first.living() as Duty
	check("nobody has told them about the locker", not alife.ascent.knows_locker and "don't have one" in first.words().need)
	duty.reads_in(post, first)
	check("their own checkpoint does not say it", not alife.ascent.knows_locker)
	var written := Building.ROOMS.keys().filter(func(room: String) -> bool: return Flats.file_of(room) in ["apt_2506", "flat_maintenance", "flat_guard"] and Flats.exists(Building.place(room)))
	check("some flats do: %s" % [written], not written.is_empty())
	for room: String in written:
		alife.ascent.knows_locker = false
		duty.reads_in(Building.place(room), first)
		check("   %s (%s)" % [room, Flats.file_of(room)], alife.ascent.knows_locker)
	check("they say so", "red locker" in first.words().need and "red locker" in first.words().coming)
	duty.dark.clear()
	for i in 9:
		first.gets("scrap_metal")
		first.gets("spark_plug")
	first.kit.rations = 99
	first.kit.water = 99
	check("and still look for one, as it may lie anywhere", duty.lacks())
	var again := Ascent.new(game)
	again.from_save(alife.ascent.to_save())
	check("it is kept in a saved game", again.knows_locker)
	_set_up()


func _supply() -> void:
	_set_up()
	alife.police_radio.is_gone = true # nothing on floor 23 calls them away
	_rests(third)
	check("they look for supplies", _starts(first, "supply"))
	var where: String = first.living().job.place
	var drawer: Stash
	for node in game.place_called(where).get_children():
		if node is Stash and not node is Corpse and not node.on_floor:
			node._fill()
			node.items.fill(null) # with two meals they would go home before they reach the last one
			drawer = node
	drawer.items[7] = Item.new("flare")
	var room := Building.home_of(Building.short(where))
	print("   searches %s, locked: %s" % [where, game.is_locked(room)])
	var took := goes(420.0, func() -> bool: return "flare" in first.pack + second.pack)
	check("a flare in a drawer is found and taken (%.0f s)" % took, "flare" in first.pack + second.pack)
	check("the other one came along", second.place == first.place)
	if second.loses("flare"): # they share a room out between them
		first.gets("flare")
	first.living().stop()
	first.enter(post, 300.0)
	first.gets("scrap_metal")
	first.gets("scrap_metal")
	check("the rest goes into the locker", _starts(first, "deposit"))
	goes(60.0, func() -> bool: return first.living().stored(["scrap_metal"]) > 0)
	check("the flare stays in their hands, as somebody would come for it", "flare" in first.pack and first.living().total("flare") == 1)


## The five that they came with are used up.
func _no_plugs() -> void:
	for one: Officer in [first, second, third]:
		while one.loses("spark_plug"):
			pass


func _mends() -> void:
	_set_up()
	_no_plugs()
	game.clock.hour = 17.0 # she sleeps in the morning
	_rests(first)
	var duty := third.living() as Duty
	var hall := _hall()
	var box := game.dangers.box_for(hall)
	game.building.live[game.building.floor_of(hall)] = true
	box.broken = true
	box.set_on(false)
	duty._knows_floor = false
	duty._look_at_floor()
	check("they know which halls are dark", duty.dark.has(hall))
	third.gets("electric_scrap")
	third.gets("electric_scrap")
	third.data.intelligence = 5
	check("and go there with scrap", _starts(third, "secure"))
	for i in 3: # it may bite them
		goes(90.0, func() -> bool: return box.plug)
		if not box.plug:
			duty.done_at.clear()
			_starts(third, "secure")
	check("the hall has light again", box.plug and game.building.has_power(hall) and not "electric_scrap" in third.pack and "toolbox" in third.pack and not duty.dark.has(hall))


func _welds() -> void:
	_set_up()
	_rests(first)
	third.gets("scrap_metal")
	check("every grille on their floor is welded shut already", (third.living() as Duty).open_vents(third).is_empty())
	var torn: String = (third.living() as Duty).band.home
	game.building.vents_open[torn] = true # something came through there
	var goes_there := _starts(third, "weld")
	check("what was torn off they weld again", goes_there)
	if goes_there:
		var room: String = third.living().job.room
		goes(120.0, func() -> bool: return game.building.vents_sealed.has(room))
		check("nothing comes through there any more (%s)" % room, game.building.vents_sealed.has(room) and not "scrap_metal" in third.pack)


## Hours that nobody has to live through: they rested and saw every hall.
func _rested() -> void:
	alife.ascent.route.since -= 48.0
	for band: Band in alife.bands:
		if band.living:
			band.living.kicked_at = -INF
	for hall: String in alife.ascent.route.halls_left():
		alife.ascent.route.scouts(hall, game.traces.now())


func _climb() -> void:
	_set_up(4)
	var up := alife.ascent
	var duty := first.living() as Duty
	Deeds.of("move_up").plan(duty, first)
	game.clock.day = Ascent.GIVES_UP
	Deeds.of("move_up").plan(duty, first)
	check("without that switch they never leave their base", not up.has_begun())
	Ascent.leaves_base = true
	game.clock.day = 4
	check("for some days they stay where they are", not up.has_begun())
	game.clock.day = Ascent.GIVES_UP
	Deeds.of("move_up").plan(duty, first)
	check("nor as long as they can hope for the radio", not up.has_begun() and alife.police_radio.keeps_them())
	alife.police_radio.is_gone = true
	Deeds.of("move_up").plan(duty, first)
	check("without one they begin to plan, and the next stop is two floors up", up.has_begun() and up.route.next_floor() == 22)
	check("first they look into the halls on the way", Deeds.of("move_up").plan(duty, first).is_empty() and _starts(first, "scout_route"))
	var left := up.route.halls_left().size()
	goes(200.0, func() -> bool: return up.route.halls_left().size() < left)
	check("and see one after the other (%d left)" % up.route.halls_left().size(), up.route.halls_left().size() < left)
	for number: int in [22, 24, 26]:
		_rested()
		for one: Officer in [first, second, third]:
			one.needs.levels.food = 0.9
			one.needs.levels.water = 0.9
			one.needs.levels.rest = 0.9
		var what: String = {22: "floor_22_shut", 24: "exit_shut", 26: "chained"}[number]
		if number == 24:
			var spells := 0
			while game.building.barricade_shut and spells < 6 and _starts(first, "clear_stairs"):
				goes(400.0, func() -> bool: return not game.building.barricade_shut or first.living().job.is_empty())
				_rested()
				spells += 1
			check("furniture is in the way, and they take it apart (%d spells)" % spells, not game.building.barricade_shut and spells > 1)
			game.clock.day += 1 # that took them into the evening
			game.clock.hour = 15.0
		var how := "pick_door" if number == 22 else "clear_stairs"
		if number == 22:
			while first.loses("lockpick") or first.loses("scrap_metal"):
				pass
			check("without a lockpick, or metal for one, they do not get into floor 22", not _starts(first, how) and not _starts(first, "move_up") and duty.lacks() and duty.needs_now(first).has("lockpick"))
			first.gets("scrap_metal")
			first.gets("scrap_metal")
		check("the stairs to floor %d are shut" % number, game.building.get(what) and _starts(first, how))
		for i in 6: # a pick may break
			goes(200.0, func() -> bool: return not game.building.get(what) or not duty.job.get("deed", "") == how)
			if not game.building.get(what):
				break
			first.gets("lockpick")
			_starts(first, how)
		check("they open them", not game.building.get(what))
		check("they pack for floor %d" % number, _starts(first, "move_up"))
		var took := goes(400.0, func() -> bool: return game.building.floor_of(Building.place(up.home())) == number)
		check("and move there (%.0f s): %s" % [took, up.home()], game.building.floor_of(first.place) == number and second.place == first.place)
		check("  and stay for two days", not up.route.has_rested(game.traces.now() + 47.0) and up.route.has_rested(game.traces.now() + 49.0))
		check("  the third follows", _starts(third, "catch_up"))
		took = goes(500.0, func() -> bool: return alife.band_of(third).home == up.home())
		check("  and arrives (%.0f s)" % took, third.place == Building.place(up.home()) and alife.band_of(third).home == up.home())
	Ascent.leaves_base = false


## The furniture between floor 20 and floor 21.
func _stairs() -> void:
	_set_up(4, true)
	while [first, second, third].any(func(one: Officer) -> bool: return not one.is_awake() or Person.is_in(one.schedule[0], fposmod(game.clock.hour + 4.0, 24.0)) or Person.is_in(one.schedule[0], game.clock.hour)) and game.clock.hour < 23.0:
		game.clock.hour += 1.0
	var building := game.building
	var duty := first.living() as Duty
	check("they know that nobody gets off their floor", duty.is_cut_off() and (third.living() as Duty).is_cut_off() and not alife.band_of(first)._can_reach(Building.place("hall_21_south"), 700.0))
	first.gets("flare")
	Deeds.of("move_up").plan(duty, first)
	game.clock.day = Ascent.GIVES_UP
	first.loses("flare")
	Deeds.of("move_up").plan(duty, first)
	check("they do not plan the way up, with a flare or without one", not alife.ascent.has_begun())
	game.clock.day = 4
	check("nothing on another floor is their business", not duty.is_in_reach(Building.place("hall_21_south")) and duty.is_in_reach(Building.place("hall_20_south")) and alife.band_of(first)._flats_around(2).all(func(path: String) -> bool: return building.floor_of(path) == 20))
	check("they say what is in the way", "hours of work" in PoliceTalk.words(first).stairs and "roof" in PoliceTalk.words(first).need + PoliceTalk.words(third).coming)
	_rests(third)
	check("two of them go and take it apart", _starts(first, "clear_post"))
	_sees_to_it(first, "clear_post", func() -> bool: return building.post_work > 0.0 and second.does == Soldier.Does.WORKS)
	check("in the stairs, side by side", first.place == Building.place("stairs_20") and second.place == first.place and building.post_work > 0.0)
	goes(6.0)
	check("   at work (%s, %s), %.0f apart" % [first.pose, second.pose, absf(first.x - second.x)], first.does == Soldier.Does.WORKS and second.does == Soldier.Does.WORKS and absf(first.x - second.x) > 20.0)
	check("   and it can be seen what they do: %s" % Behavior.of(game, first).doing, "furniture" in Behavior.of(game, first).doing)
	_rests(third)
	var before := building.post_work
	goes(90.0)
	var two := building.post_work - before
	check("half an hour of both is an hour of work (%.2f)" % two, absf(two - 1.0) < 0.05)
	check("all three", _starts(third, "clear_post"))
	_sees_to_it(third, "clear_post", func() -> bool: return third.place == first.place and third.does == Soldier.Does.WORKS)
	_starts(first, "clear_post")
	_sees_to_it(first, "clear_post", func() -> bool: return first.does == Soldier.Does.WORKS and second.does == Soldier.Does.WORKS)
	for i in 4: # a noise that they look at in between is no reason to measure less
		duty.job.busy = 0.0 # as if they had just begun
		before = building.post_work
		if goes(60.0, func() -> bool: return duty.job.get("deed", "") != "clear_post" or third.living().job.get("deed", "") != "clear_post") >= 59.9:
			break
		_starts(third, "clear_post")
		_starts(first, "clear_post")
		_sees_to_it(first, "clear_post", func() -> bool: return [first, second, third].all(func(one: Officer) -> bool: return one.does == Soldier.Does.WORKS))
	check("are faster (%.2f in twenty minutes)" % (building.post_work - before), absf(building.post_work - before - 1.0) < 0.05)
	duty.job.busy = 200.0
	var gone := goes(400.0, func() -> bool: return duty.job.get("deed", "") != "clear_post")
	check("they stop after a while (%.0f s), and go on later" % gone, gone > 100.0 and gone < 390.0 and building.post_shut and first.pose == "")
	before = building.post_work
	duty.stop()
	duty.skips = 1.0
	Deeds.of("clear_post").at_once(duty, first, {})
	check("an hour at once counts for both", absf(building.post_work - before - 2.0) < 0.01)
	building.post_work = Building.POST_TAKES - 0.05
	_starts(first, "clear_post")
	goes(300.0, func() -> bool: return not building.post_shut)
	goes(1.0)
	check("then the way is free", not building.post_shut and not duty.is_cut_off() and alife.band_of(first)._can_reach(Building.place("hall_21_south"), 700.0) and Deeds.of("clear_post").plan(duty, first).is_empty())
	game.clock.day = Ascent.GIVES_UP
	alife.police_radio.is_gone = true # there is nothing else to wait for
	Deeds.of("move_up").plan(duty, first)
	check("and they stay in their base all the same", not alife.ascent.has_begun() and alife.ascent.home() == Police.post())


func _in_hand(id: String) -> void:
	var item: Item = Item.new(id) if id else null
	if item:
		item.rounds = 7
	game.inventory.pockets[0] = item
	game.throwing.ready_up(item)
	game.pistol.does = Pistol.Does.NOTHING


func _point(yes := true) -> void:
	game.survivor.facing = 1.0
	game.pistol.does = Pistol.Does.AIMS if yes else Pistol.Does.NOTHING
	game.pistol.aims_to = 1.0
	game.pistol.angle = 0.0


func _before_me() -> void:
	_set_up()
	alife.gun_orders = GunOrders.new(game)
	game.survivor.world_x = alife.band_of(first).spot_at_home(first) - 80.0
	for one: Officer in [first, second, third]:
		one.enter(post, alife.band_of(one).spot_at_home(one)) # where they rest anyway
		one.facing = -1.0
		_rests(one)
		one.mind.opinions.from_save([])
		alife.band_of(one)._think = 60.0 # they stay at that
		one.memory.erase("saw_gun")
		alife.social._next[one.id_of()] = INF # no chat now
	alife.social.talking.clear()
	goes(0.6)


## A gun in my hands, and one that points at them.
func _guns() -> void:
	game.resume(post, 600.0)
	await wait(0.3)
	game.building.live[20] = true
	for node: Node in game.level.get_children():
		if node is PixelLight and node.name.begins_with("Lamp"):
			node.switched_on = true
	game.level.set_power(true)
	game.clock.hour = 17.0
	await wait(0.6)
	_before_me()
	var said := []
	var hears := func(one: Officer) -> void: if one.says in PoliceTalk.GUN_AWAY + PoliceTalk.GUN_STILL + PoliceTalk.GUN_KNOWN + PoliceTalk.DROP_IT + PoliceTalk.DROP_IT_NOW + PoliceTalk.LOWERED and not one.says in said: said.append(one.says)
	var listens := func() -> bool:
		alife.social.talking.clear()
		for one: Officer in [first, second, third]:
			hears.call(one)
		return false
	goes(2.0, listens)
	check("without a gun nobody orders anything", not said.any(func(line: String) -> bool: return line in PoliceTalk.GUN_AWAY))
	_in_hand("p12")
	goes(1.5, listens)
	check("a gun in my hands: they want it away: %s" % str(said), said.any(func(line: String) -> bool: return line in PoliceTalk.GUN_AWAY))
	check("   and it shows what they are at: %s" % Behavior.of(game, first).doing, "hands" in Behavior.of(game, first).doing)
	goes(8.0, listens)
	check("they say it twice (%s)" % str(said), said.filter(func(line: String) -> bool: return line in PoliceTalk.GUN_AWAY + PoliceTalk.GUN_STILL).size() == 2)
	goes(20.0, listens)
	check("and nobody shoots for that", not alife.is_hostile(first, game.survivor) and said.filter(func(line: String) -> bool: return line in PoliceTalk.GUN_AWAY + PoliceTalk.GUN_STILL).size() == 2)
	_before_me()
	said.clear()
	_in_hand("p12")
	_point()
	goes(1.0, listens)
	check("one that points at them: %s" % str(said), said.any(func(line: String) -> bool: return line in PoliceTalk.DROP_IT))
	check("   all who see it aim back", [first, second, third].filter(func(one: Officer) -> bool: return one.mind.senses.has("player")).all(func(one: Officer) -> bool: return one.does == Soldier.Does.AIMS) and "Aiming" in Behavior.of(game, first).doing)
	_point(false)
	goes(3.0, listens)
	check("lowered in time, it is over: %s" % str(said), said.any(func(line: String) -> bool: return line in PoliceTalk.LOWERED) and not alife.is_hostile(first, game.survivor) and first.does != Soldier.Does.AIMS)
	_before_me()
	said.clear()
	_in_hand("p12")
	_point()
	goes(3.5, listens)
	check("they warn a second time before they fire: %s" % str(said), said.any(func(line: String) -> bool: return line in PoliceTalk.DROP_IT_NOW) and not alife.is_hostile(first, game.survivor))
	for one: Officer in [first, second, third]:
		alife.band_of(one)._think = minf(alife.band_of(one)._think, 1.6)
	goes(2.5)
	check("who still points it at them is an enemy", alife.is_hostile(first, game.survivor) and alife.band_of(first).wants == Band.Wants.FIGHT)
	_before_me()
	for one: Officer in [first, second, third]:
		one.facing = 1.0
		one.mind.senses.knows.erase("player")
	said.clear()
	_in_hand("p12")
	_point()
	alife.gun_orders.run(STEP)
	check("who does not see me knows nothing of it", said.is_empty() and not alife.gun_orders.holds(first))
	_in_hand("")


## Others at the door of floor 22, and I.
func _locks() -> void:
	_set_up()
	var one := _person("hall_23_south", 700.0)
	one.data.curious = 0.9
	one.pack = ["lockpick"] as Array[String] if one.pack is Array[String] else ["lockpick"]
	var life := one.living()
	check("a curious resident with a lockpick may try it", not Deeds.of("pick_door").plan(life, one).is_empty())
	one.data.curious = 0.2
	check("another does not", Deeds.of("pick_door").plan(life, one).is_empty())
	var opens := 0
	for i in 60:
		game.building.floor_22_shut = true
		one.pack.append("lockpick")
		Deeds.of("pick_door").at_once(life, one, {})
		opens += int(not game.building.floor_22_shut)
		while one.loses("lockpick"):
			pass
	check("it works more often than not (%d of 60)" % opens, opens > 25 and opens < 50)
	game.building.floor_22_shut = true
	game.resume(Building.place("stairs_22"), 440.0)
	await wait(0.3)
	var door := game.level.find_children("*", "FloorDoor", true, false)[0] as FloorDoor
	Stats.levels.perception = 5
	game.inventory.pockets = [null, null, null, null]
	check("I can only try it without one: %s" % door.prompt(), door.prompt() == "Try door")
	game.inventory.pockets[0] = Item.new("lockpick")
	check("and pick it with one: %s" % door.prompt(), door.prompt() == "Pick the lock")
	door.lock.on_open.call()
	check("then it is open for all", not game.building.floor_22_shut and door.prompt() != "Pick the lock")
	game.inventory.pockets[0] = null


func _signal() -> void:
	_set_up(8)
	_rests(third)
	var up := alife.ascent
	up.begin()
	up.arrives(Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and game.building.floor_of(Building.place(room)) == 26 and Flats.exists(Building.place(room)))[0])
	_rested()
	for one: Officer in [first, second, third]:
		one.enter(Building.place("hall_26_north"), 500.0)
		alife.band_of(one).home = up.home()
	game.clock.day = 14
	game.clock.hour = 7.0 # Kowalski sleeps from nine
	game.flight.lasts = 0.0
	game.building.hook_up = false
	game.building.roof_open = false
	_sees_to_it(first, "hang_rope", func() -> bool: return game.building.hook_up)
	check("they get over the fallen stairs", game.building.hook_up)
	check("without the card the patrol leaves the door alone", Deeds.of("open_roof").plan(first.living(), first).is_empty())
	check("then she who has it goes to the door of the roof", _starts(third, "open_roof"))
	_sees_to_it(third, "open_roof", func() -> bool: return game.building.roof_open)
	check("the card opens it", game.building.roof_open)
	var lit := [""]
	game.flare_lit.connect(func(place: String, _x: float) -> void: lit[0] = place)
	check("out they go", _starts(first, "signal"))
	goes(400.0, func() -> bool: return lit[0] != "")
	check("and light the one from the red locker", lit[0] == Squad.ROOF and up.fired and game.factions.flare_by == first.id_of())
	for event in game.factions.events:
		if event.id == "flare":
			event._drawn_on = 0
	for i in 200:
		game.factions._process(0.3)
	check("a helicopter comes for it", game.flight.is_called())
	check("and they wait for it", _starts(first, "await"))
	game.flight._until = -INF
	game.flight._back_at = 0.0


## A body has what its owner carried.
func _card() -> void:
	_set_up()
	check("Kowalski has the card to the roof", Ascent.CARD in third.pack)
	check("one of them has it, not more", [first, second, third].filter(func(one: Officer) -> bool: return Ascent.CARD in one.pack).size() == 1)
	third.enter(_hall(), 500.0)
	second.enter(_hall(), 700.0)
	second.facing = -1.0
	check("asked for the roof, the others name her", "Kowalski" in PoliceTalk._roof(first))
	alife.lose(third, mimic)
	var bodies: Array = game.place_called(_hall()).get_children().filter(func(node: Node) -> bool: return node is Corpse)
	check("it lies with her body", bodies.any(func(body: Corpse) -> bool: return body.items.any(func(item: Item) -> bool: return item != null and item.id == Ascent.CARD)))
	check("a colleague who saw it knows where she lies", second.mind.found.has("body folk:" + str(third.data.id)))
	check("a colleague who finds her takes it", _starts(second, "strip_body"))
	var has_it := func() -> bool: return Ascent.CARD in first.pack or Ascent.CARD in second.pack
	_sees_to_it(second, "strip_body", has_it)
	check("and one of them has it, not both", has_it.call() and not (Ascent.CARD in first.pack and Ascent.CARD in second.pack))


func _person(place: String, x: float, more := {}) -> Civilian:
	return put("test_%d" % randi(), "survivors", place, x, {name = "Dana Reed", does = "settles", home = "", pack = ["water"], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.0, brave = 0.5}.merged(more, true)) as Civilian


func _collect() -> void:
	_set_up()
	_rests(third)
	var hall := Building.short(_hall())
	var one := _person("hall_21_south", 500.0)
	first.enter(Building.place("hall_21_south"), 600.0)
	second.enter(first.place, 650.0)
	first.facing = -1.0
	alife.band_of(first).living.choose()
	alife.band_of(one).want(Band.Wants.REST) # they sit there
	one.set_light(true) # the hall is dark
	alife.band_of(one)._think = 60.0
	for who: Officer in [first, second]: # no chat now
		alife.social._next[who.id_of()] = INF
	var took := goes(60.0, func() -> bool:
		alife.social.talking.clear()
		if alife.custody.said_no: # by chance, and that is fine: asked once more
			alife.custody.said_no.clear()
			first.living().done_at.clear()
		return alife.custody.has(one))
	if not alife.custody.has(one):
		print("   ", alife.doing(), alife.custody.said_no, Deeds.of("collect").plan(first.living(), first))
	check("whoever they see they ask to come along (%.0f s)" % took, alife.custody.has(one))
	took = goes(300.0, func() -> bool: return one.living().way == "shelters")
	check("and bring to the checkpoint (%.0f s)" % took, one.living().way == "shelters" and one.place == post and alife.band_of(one).home == Building.short(post))
	first.living().drawers()[0].items[0] = Item.new("beans")
	one.needs.levels.food = 0.3
	alife.band_of(one).living.choose()
	goes(180.0, func() -> bool: return one.needs.levels.food > 0.5)
	check("there they eat what the officers brought", one.needs.levels.food > 0.5)
	check("they are guests, and it stays the officers' home", alife.holder_of(post) in [alife.band_of(first), alife.band_of(third)] and hall != "")


## In and out of a flat behind an officer who goes in there, and not on to the checkpoint.
func _follows() -> void:
	_set_up()
	_rests(third)
	var flat := "apt_2203"
	for room: String in Building.ROOMS:
		if room.begins_with("apt_22"):
			flat = room
			break
	var into: Array = Building.ROOMS[flat]
	var hall := Building.place(into[1])
	game.building.doors[Building.place(flat)] = 0
	game.building.bolted.erase(flat)
	game.place_called(Building.place(flat))
	first.enter(hall, clampf(into[2] - 200.0, 60.0, 5000.0))
	second.enter(post, 300.0)
	var one := _person(into[1], first.x - 90.0)
	one.facing = 1.0
	alife.custody.take(one, first)
	var width := game.building.width(Building.place(flat))
	for to: Array in [[Building.place(flat), width * 0.4 if into[3] > width * 0.5 else width * 0.6], [hall, first.x]]:
		var band := alife.band_of(first)
		band.living.stop()
		band.want(Band.Wants.ROAM, to)
		goes(60.0, func() -> bool:
			alife.social.talking.clear()
			band._think = 9.0
			band._there = 0.0
			return first.place == to[0] and absf(first.x - to[1]) < 30.0)
		goes(12.0, func() -> bool:
			band._think = 9.0
			band._there = 0.0
			return one.place == first.place and absf(one.x - first.x) < 200.0)
		print("      officer %s %d, they %s %d" % [Building.short(first.place), first.x, Building.short(one.place), one.x])
		check("they come along to " + Building.short(to[0]), first.place == to[0] and one.place == first.place and absf(one.x - first.x) < 200.0)


func _one_of_them(place: String, x: float) -> Convert:
	var one: Convert = game.converts._add("nurse", false)
	one.memory.above = true
	one.enter(Building.place(place), x)
	one.asks_from = 0.0
	return one


func _convert() -> void:
	var killed := 0
	var shot := 0
	var arrived := 0
	var out_there := 0
	var runs := 8
	for i in runs:
		seed(500 + i)
		_set_up()
		var one := _one_of_them("hall_21_south", 420.0)
		first.enter(Building.place("hall_21_south"), 1000.0 if i % 2 else 760.0)
		second.enter(first.place, first.x + 50.0)
		first.facing = -1.0
		second.facing = -1.0
		_rests(third)
		one._begin_calling()
		goes(60.0, func() -> bool: return alife.custody.has(one) or one.is_open())
		if i == 0:
			check("they fall for its call, and it plays along", alife.custody.has(one) and one.does == Convert.Does.GOES_ALONG)
			check("the console says so", "officer" in Behavior.of(game, one).doing)
		out_there += int(not alife.custody.has(one))
		goes(400.0, func() -> bool: return one.is_open() or one.does == Convert.Does.DEAD)
		arrived += int(one.is_open() and one.place == post)
		goes(60.0, func() -> bool: return one.does == Convert.Does.DEAD or not [first, second, third].any(func(who: Officer) -> bool: return who.is_out()))
		killed += [first, second, third].filter(func(who: Officer) -> bool: return not who.is_out()).size()
		shot += int(one.does == Convert.Does.DEAD)
	print("   %d runs: opened in the checkpoint %d, before that %d, officers killed %d, shot it %d" % [runs, arrived, out_there, killed, shot])
	check("most of the time its face opens in the checkpoint", arrived >= runs - 2)
	check("it kills some of them, and some of them shoot it", killed >= 2 and shot >= 1)


func _fight() -> void:
	var shot := 0
	for i in 3: # it may get to one of them first, then they run
		seed(300 + i)
		_set_up()
		_rests(third)
		first.enter(_hall(), 500.0)
		second.enter(_hall(), 560.0)
		first.facing = 1.0
		second.facing = 1.0
		it_at(Building.short(_hall()), 1000.0)
		alife.band_of(first).living.choose()
		var rounds := int(first.kit.rounds + second.kit.rounds)
		goes(20.0, func() -> bool: return first.kit.rounds + second.kit.rounds < rounds, true)
		shot += int(first.kit.rounds + second.kit.rounds < rounds)
	check("they shoot at the monster in most fights", shot >= 2)
	print("   %d of 3" % shot)


## How fights with the monster end, for the balance. Two of them in a hall, or all three once they know everything.
func _duels(taught: bool) -> void:
	var ends := {}
	var lost := 0
	var runs := 40
	for i in runs:
		seed(900 + i)
		_set_up()
		var all := [first, second, third] if taught else [first, second]
		if not taught:
			_rests(third)
		for one: Officer in all:
			for what: String in Mind.LESSONS:
				one.mind.lessons[what] = float(taught)
			one.needs.levels.health = 1.0
			one.enter(_hall(), (500.0 if i % 2 else 40.0) + 50.0 * all.find(one))
			one.facing = 1.0
			one.start(Soldier.Does.STANDS)
		if taught:
			alife.ascent._keeps_together()
		it_at(Building.short(_hall()), first.x + (460.0 if i % 4 < 2 else 200.0))
		mimic.senses.be_told(first.id_of(), first.place, first.x)
		mimic.attack_men()
		goes(70.0, func() -> bool: return mimic.place != _hall() or not all.any(func(one: Officer) -> bool: return one.is_out() and one.place == _hall()), true)
		var dead := all.filter(func(one: Officer) -> bool: return not one.is_out()).size()
		lost += dead
		ends[dead] = ends.get(dead, 0) + 1
	print("   %s: %d fights, dead in each %s, %.2f on average" % ["taught" if taught else "untaught", runs, str(ends), lost / float(runs)])


func _army() -> void:
	_set_up()
	_rests(third)
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 60.0
	squad._go(Squad.Task.CAMP)
	squad.sweep._next_at = INF
	squad.rescue._check = {}
	var man: Soldier = squad._all[0]
	squad.men.assign([man])
	man.does = Soldier.Does.STANDS
	man.enter(_hall(), 900.0)
	first.enter(_hall(), 500.0)
	second.enter(_hall(), 450.0)
	first.facing = 1.0
	first.mind.senses.be_told(man.id_of(), man.place, man.x)
	check("the soldiers do not stop an officer for a blood test", not squad.rescue._may_check(first))
	check("officers go to soldiers", _starts(first, "report"))
	alife.set_process(false)
	var talks := [false]
	live(30.0, func() -> bool:
		talks[0] = talks[0] or first.living().job.has("asked")
		return talks[0])
	check("and talk to them", talks[0])
	live(30.0)
	check("nobody shoots", first.needs.levels.health > 0.95 and man.needs.levels.health > 0.95)
	squad._go(Squad.Task.AWAY)
	game.flight._go(Flight.State.GONE)


## Their flare has burned and they have met the soldiers: they are one team from then on.
func _joined() -> void:
	squad_waits = true
	_set_up(14)
	var up := alife.ascent
	for one: Officer in [first, second, third]:
		for what: String in Mind.LESSONS:
			one.mind.lessons[what] = 1.0
	up.begin()
	up.arrives(Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and game.building.floor_of(Building.place(room)) == 26 and Flats.exists(Building.place(room)))[0])
	up.fired = true
	game.building.roof_open = true
	game.building.hook_up = true
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 60.0
	squad._go(Squad.Task.CAMP)
	squad.sweep._next_at = INF
	squad.rescue._check = {}
	var man: Soldier = squad._all[0]
	squad.men.assign([man])
	man.does = Soldier.Does.STANDS
	man.enter(Building.place("hall_26_north"), 900.0)
	for one: Officer in [first, second, third]:
		one.enter(Building.place("hall_26_north"), 400.0 + 40.0 * [first, second, third].find(one))
		one.facing = 1.0
		alife.band_of(one).home = up.home()
		_rests(one)
	up._keeps_together()
	check("on the way up they are one group", alife.band_of(third) == alife.band_of(first))
	first.mind.senses.be_told(man.id_of(), man.place, man.x)
	check("they go to the soldiers", _starts(first, "report"))
	goes(90.0, func() -> bool: return up.has_joined)
	check("and join them", up.has_joined)
	up._keeps_together()
	check("the patrol officer goes a way of her own", alife.band_of(third) != alife.band_of(first) and third.living().way == "guards")
	check("to the helicopter", _starts(third, "guard_flight"))
	var took := goes(200.0, func() -> bool: return third.place == Squad.ROOF and third.living().job.get("there", false))
	check("and stands guard there (%.0f s)" % took, third.place == Squad.ROOF and absf(third.x - squad.door_x()) < 260.0)
	man.enter(first.place, 900.0)
	squad._reported = {place = man.place, x = man.x}
	check("the other two go with the soldiers", _starts(first, "assist"))
	goes(60.0, func() -> bool: return first.living().job.get("there", false))
	check("and stay near where those last said they are", first.living().job.get("deed", "") == "assist" and first.living().job.get("there", false))
	up.run()
	for one: Officer in [first, second, third]:
		squad.rescue.proven[one.id_of()] = true
	squad._go(Squad.Task.BOARD)
	up.run()
	check("when it leaves they leave too, with a clean test", [first, second, third].all(func(one: Officer) -> bool: return squad.rescue.has(one)))
	squad._go(Squad.Task.AWAY)
	game.flight._go(Flight.State.GONE)
	squad_waits = false


func _flare() -> void:
	_set_up()
	game.inventory.use_up("flare")
	check("they say what they need", "flare" in first.words().need)
	var talk := Dialogue.new(first.talk(), first)
	check("nothing about a flare while I have none", not talk.step(-1).answers.any(func(line: String) -> bool: return "flare" in line))
	game.inventory.take([Item.new("flare")], 0)
	var said := talk.step(-1)
	var which: int = said.answers.find_custom(func(line: String) -> bool: return "flare" in line)
	check("with one I can give it to them", which >= 0)
	said = talk.step(which)
	check("they are glad, in words of their own: %s" % said.says, "shotgun" in said.says)
	var has: bool = game.inventory.has(Item.new(Police.THANKS[0]).id)
	check("and I get the gun", has or Stash.heap_at(game.place_called(first.place), first.x).items.any(func(item: Item) -> bool: return item != null))
	check("all of them like me now, and the police know my name", [first, second, third].all(func(one: Officer) -> bool: return one.mind.opinions.of("player") >= Opinions.LIKES))
	check("the flare is theirs", "flare" in first.pack and not game.inventory.has("flare"))
	game.inventory.take([Item.new("flare")], 0)
	check("a second one is thanks without a gun", first.take_flare() == "flare_again")


func _warned() -> void:
	var believed := [0, 0]
	for likes in 2:
		for i in 30:
			seed(i)
			_set_up()
			var one := _one_of_them("hall_22_south", 420.0)
			first.enter(one.place, 520.0)
			one.memory.stopped = game.traces.now() # they had that one on the ground already
			one.goes_along_with(first)
			if likes:
				first.mind.opinions.remember("brought", "player", "me", "", "", 45.0)
			believed[likes] += int(first.is_warned() == "warned_believes" and one.is_open())
	print("   believed %d of 30 strangers, %d of 30 friends" % believed)
	check("a stranger is laughed at, a friend is often believed", believed[0] <= 8 and believed[1] >= 12)


func _hours() -> void:
	_set_up()
	alife.pass_hours(8.0)
	check("they live through hours at once", [first, second, third].all(func(one: Officer) -> bool: return one.is_out() and one.needs.levels.food > 0.2))
	var one := _one_of_them("hall_22_south", 420.0)
	alife.custody.comes_in_unseen(one, alife.band_of(first))
	check("and fetch a convert where nobody sees it", alife.custody.brought_in > 0)


func _saved() -> void:
	_set_up()
	(first.living() as Duty).dark = {"x": {why = "plug", at = 3.0}}
	alife.custody.gave_gun = true
	first.gets("flare")
	alife.lose(second, null)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.to_save()))
	kept = alife.to_save()
	_set_up()
	alife.from_save(kept)
	check("dead stays dead, and what they have and know is kept", not second.is_out() and "flare" in first.pack and (first.living() as Duty).dark.has("x") and alife.custody.gave_gun)


## The three of them in the hall and in their checkpoint, and each one alone with the gun up. The survivor looks on, unseen.
func _pictures() -> void:
	_set_up()
	alife.are_still = true
	game.clock.hour = 13.0
	game.survivor.modulate.a = 0.0
	alife.set_process(true)
	game.building.live[20] = true
	for hall: String in Building.HALLS[20]:
		var box := game.dangers.box_for(Building.place(hall))
		if box:
			box.set_on(true)
	for scene: Array in [["hall", _hall(), 760.0], ["checkpoint", post, 330.0], ["lockers", post, 760.0]]:
		game.resume(scene[1], scene[2])
		for node: Node in game.level.get_children():
			if node is PixelLight and node.name.begins_with("Lamp"):
				node.switched_on = true
		game.level.set_power(true)
		await wait(0.6)
		var at: float = scene[2] - 10.0
		for one: Officer in [first, third, second]:
			one.enter(scene[1], at)
			one.facing = 1.0
			one.set_light(false)
			one.start(Soldier.Does.STANDS)
			at += 105.0
		await wait(0.5)
		await _picture(folder.path_join(scene[0] + "_stand.png"))
		for one: Officer in [first, second, third]:
			one.facing = 1.0
			one.start(Soldier.Does.AIMS)
		await wait(0.4)
		await _picture(folder.path_join(scene[0] + "_aim.png"))


func _picture(to: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to)


## Somebody with the career of a police officer walks into the checkpoint. The officers have been through a lot with other people.
func _colleague() -> void:
	var was := Careers.chosen
	for career: String in ["office", "police"]:
		for how: String in ["lit", "dark"]:
			_set_up()
			_rests(first)
			_rests(third)
			Careers.chosen = career
			var group := game.factions.of("police")
			var before: float = group.feels.survivors
			for i in 3: # residents have killed officers
				game.factions.offend("survivors", "police", Alife.DEATH)
			game.building.live[Police.FLOOR] = how == "lit"
			game.teleport(post, 500.0)
			game.survivor.world_x = 500.0
			await wait(0.1)
			for i in 3 * int(how == "dark"): # they hear steps first
				alife.noise(post, 500.0, 0.5, game.survivor)
			var spots := [first, second, third]
			for i in 3:
				spots[i].enter(post, 620.0 + 60.0 * i)
				spots[i].facing = -1.0
			var rounds := int(first.kit.rounds + second.kit.rounds + third.kit.rounds)
			var said := {}
			var aims := [false]
			goes(16.0, func() -> bool:
				for one: Officer in spots:
					said[one.says] = true
				aims[0] = spots.any(func(one: Officer) -> bool: return one.does == Soldier.Does.AIMS)
				return first.kit.rounds + second.kit.rounds + third.kit.rounds < rounds)
			var shot: bool = first.kit.rounds + second.kit.rounds + third.kit.rounds < rounds
			print("      %s, %s: shot %s, aims at the end %s, wants %s, said %s" % [career, how, shot, aims[0], Band.Wants.keys()[alife.band_of(first).wants], said.keys().filter(func(line: String) -> bool: return line != "")])
			if career == "police":
				check("%s: nobody shoots at one of their own, the guns go down" % how, not shot and not aims[0] and not alife.is_hostile(first, game.survivor))
				check("%s: they greet me" % how, said.keys().any(func(line: String) -> bool: return line in PoliceTalk.ONE_OF_US + PoliceTalk.BOSS_ONE_OF_US))
				first.enter(post, 620.0) # they may have gone on with their work by now
				check("%s: they do not shoot through me" % how, game.bullets.line.is_on_side(first, game.survivor))
			elif how == "lit":
				check("anybody else would be their enemy by then", alife.is_hostile(first, game.survivor))
			group.feels.survivors = before
	alife.was_hurt(first, game.survivor)
	check("whoever shoots at them is no friend", alife.is_hostile(first, game.survivor) and not first.trusts_colleague())
	Careers.chosen = was


## The first day: no plug and four broken switches on their floor. They have one plug and two toolboxes.
func _plugs() -> void:
	_set_up(1, true)
	_engine(false)
	(first.living() as Duty).knows_engine("no plug") # they have been here for days
	game.clock.hour = 9.0
	var halls: Array = Building.HALLS[Police.FLOOR].map(func(hall: String) -> String: return Building.place(hall))
	for hall: String in halls:
		game.dangers.box_for(hall).broken = true
		game.dangers.box_for(hall).set_on(false)
		game.building.plugs[hall] = false
	var told := {}
	var took := goes(2700.0, func() -> bool:
		if OS.has_environment("TRACE"):
			for one: Officer in [first, second, third]:
				var now := "%s %s %s" % [one.living().job.get("deed", ""), Building.short(one.living().job.get("place", "")), "" if one.is_awake() else "asleep or down"]
				if told.get(one, "") != now:
					told[one] = now
					print("      %.2f h %s in %s: %s, health %.1f, wants %s, dark %s" % [game.clock.hour, one.data.name, Building.short(one.place), now, one.needs.levels.health, Band.Wants.keys()[alife.band_of(one).wants], (one.living() as Duty).dark.keys().map(Building.short)])
		for one: Officer in [first, second, third]:
			one.needs.levels.food = 1.0
			one.needs.levels.water = 1.0
		return halls.all(func(hall: String) -> bool: return game.building.has_power(hall)))
	for hall: String in halls:
		print("      %s plug %s broken %s" % [Building.short(hall), game.dangers.box_for(hall).plug, game.dangers.box_for(hall).broken])
	print("      engine %s, %s" % [game.building.is_engine_on(20), [first, second, third].map(func(one: Officer) -> String: return "%s %s %s %s" % [one.data.name, one.is_fit(), one.living().job.get("deed", ""), one.pack])])
	check("they start the generator and light all four halls with them (%.1f hours)" % (took / game.clock.seconds_per_hour), game.building.is_engine_on(Police.FLOOR) and halls.all(func(hall: String) -> bool: return game.building.has_power(hall)))


## From a floor without a plug to the last lamp: what is dark in their base and the four halls after that.
func _lights() -> void:
	_set_up(1, true)
	_engine(false)
	(first.living() as Duty).knows_engine("no plug")
	game.clock.hour = 9.0
	var halls: Array = Building.HALLS[Police.FLOOR].map(func(hall: String) -> String: return Building.place(hall))
	for hall: String in halls:
		game.dangers.box_for(hall).broken = true
		game.dangers.box_for(hall).set_on(false)
		game.building.plugs[hall] = false
	var rooms: Array = halls + [post, Building.place("cells_20"), Building.place("cctv_20")]
	var dark := func() -> Array:
		var all := []
		for room: String in rooms:
			var place := game.place_called(room)
			if not place.power or place.get_children().any(func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.leaves_dark()):
				all.append(Building.short(room) + ("" if place.power else " without power"))
		return all
	check("in the beginning all of it is dark", dark.call().size() == rooms.size())
	var took := goes(3600.0, func() -> bool:
		for one: Officer in [first, second, third]:
			one.needs.levels.food = 1.0
			one.needs.levels.water = 1.0
			var now := "%s %s %s" % [one.id_of(), one.living().job.get("deed", Band.Wants.keys()[one.living().band.wants]), one.place.get_file()]
			if OS.has_environment("DBG") and one.get_meta("was", "") != now:
				one.set_meta("was", now)
				print("   %.1f %s" % [game.traces.now(), now])
		return dark.call().is_empty())
	check("every lamp of their floor burns after %.1f hours, dark are %s" % [took / game.clock.seconds_per_hour, dark.call()], dark.call().is_empty())


func _power() -> void:
	_set_up(4, true)
	_no_plugs()
	_engine(false)
	game.clock.hour = 17.0
	var it := game.building.generator_of(Police.FLOOR)
	var duty := first.living() as Duty
	var other := third.living() as Duty
	for each: Duty in [duty, other]:
		each._knows_floor = false
		each._look_at_floor()
		each._weigh_engine(each.band.leader())
	check("they know that the generator has no plug", duty.engine == "no plug" and other.engine == "no plug" and duty.engine_comes_first())
	check("the stairs wait for that", Deeds.of("clear_post").plan(duty, first).is_empty() and Deeds.of("clear_post").plan(other, third).is_empty())
	check("two of them look for a plug, and one alone does not", Deeds.of("supply").plan(duty, first).get("worth", 0.0) > 1.5 and Deeds.of("supply").plan(other, third).is_empty())
	check("and say so", "generator" in PoliceTalk.words(first).need)
	var mail := Building.place("mailroom_20")
	var plugs: int = game.place_called(mail).get_children().filter(func(node: Node) -> bool: return node is Stash).reduce(func(sum: int, node: Stash) -> int:
		node._fill()
		return sum + node.items.filter(func(item: Item) -> bool: return item != null and item.id == "spark_plug").size(), 0)
	_rests(third)
	duty.stop()
	duty.choose()
	print("   begins with %s, %d plugs in the mailroom" % [duty.job.get("deed", ""), plugs])
	var took := goes(1500.0, func() -> bool: return it.running)
	check("they find one and get it to run by themselves (%.0f s)" % took, it.running and it.has_plug and game.building.is_engine_on(Police.FLOOR))
	goes(2.0)
	check("everybody knows", duty.engine == "runs" and other.engine == "runs" and not duty.engine_comes_first())
	duty.stop()
	check("then the stairs", not Deeds.of("clear_post").plan(duty, first).is_empty())
	_rests(first)
	_engine(false)
	third.enter(Building.place(Building.ROOMS["machine_20"][1]), Building.ROOMS["machine_20"][2] - 60.0)
	other._look_at_floor()
	check("whoever passes hears that it stands still", other.engine == "" and duty.engine == "")
	for id: String in ["scrap_metal", "scrap_metal", "electric_scrap", "electric_scrap"]:
		third.gets(id)
	check("and goes to look", _starts(third, "start_engine"))
	_sees_to_it(third, "start_engine", func() -> bool: return it.running)
	check("without a plug she makes one (%s, %.0f h, %s)" % [it.running, it.plug_hours, third.pack], it.running and it.plug_id == "makeshift_plug")
	_engine(false)
	duty.knows_engine("no plug")
	for one: Officer in [first, second, third]: # what they came by meanwhile
		one.pack = one.pack.filter(func(id: String) -> bool: return not id in Plugs.PARTS)
	for path: String in alife.band_of(first)._flats_around(0):
		alife.band_of(first)._looked["empty " + path] = game.traces.now()
	duty._weigh_engine(first)
	check("nothing left to search: they go on with the stairs", duty.needs_part() and not duty.engine_comes_first() and not Deeds.of("clear_post").plan(duty, first).is_empty())
	duty.comes_to_new_floor()
	check("on a new floor they look first", duty.engine == "" and not Deeds.of("start_engine").plan(duty, first).is_empty())
	third.gets("spark_plug")
	Deeds.of("start_engine").at_once(other, third, {})
	check("the same while I sleep", it.running and it.plug_id == "spark_plug" and not "spark_plug" in third.pack)


## I stand there. A real frame has to pass, or nobody sees where I go.
func _i_am(place: String, x: float) -> void:
	if game.level.scene_file_path != Building.place(place):
		game.teleport(Building.place(place), x)
	game.survivor.world_x = x
	await wait(0.1)


## On foot, so that whoever watches sees me go.
func _i_walk(x: float) -> void:
	while absf(game.survivor.world_x - x) > 4.0:
		game.survivor.world_x = move_toward(game.survivor.world_x, x, 130.0 * STEP)
		goes(STEP)


func _partner() -> void:
	_set_up()
	game.clock.hour = 17.0
	var was := Careers.chosen
	var room := "apt_2006"
	var hall: String = Building.ROOMS[room][1]
	await _i_am(hall, 700.0)
	first.enter(Building.place(hall), 620.0)
	second.enter(Building.place(hall), 560.0)
	first.facing = 1.0
	second.facing = 1.0
	_rests(first)
	goes(1.0)
	check("only somebody from the police may ask", not first.may_come())
	Careers.chosen = "police"
	check("each of the troopers, and not the Lieutenant", first.may_come() and second.may_come() and not third.may_come() and not first.comes_with_me())
	check("he comes: %s" % second.comes_along(), second.comes_with_me() and alife.band_of(second) != alife.band_of(first) and alife.band_of(first).members == [first])
	check("and it can be seen: %s" % Behavior.of(game, second).doing, "Following you" in Behavior.of(game, second).doing)
	_i_walk(1100.0)
	goes(6.0)
	check("he walks behind me (%.0f), the other one stays (%.0f)" % [second.x, first.x], second.place == Building.place(hall) and absf(second.x - 1100.0) < 160.0 and (first.place != second.place or absf(first.x - 1100.0) > 200.0))
	_i_walk(Building.ROOMS[room][2])
	goes(4.0)
	Senses.saw_leave(game, "player", Building.place(hall), Building.ROOMS[room][2], Building.place(room), Building.ROOMS[room][3])
	await _i_am(room, Building.ROOMS[room][3])
	goes(20.0, func() -> bool: return second.place == Building.place(room))
	check("through a door as well (%s, %s)" % [room, Building.short(second.place)], second.place == Building.place(room))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.partners.to_save()))
	alife.partners.from_save(kept)
	check("kept in a saved game", second.comes_with_me() and alife.band_of(second).members == [second])
	it_at(room, clampf(second.x + (300.0 if second.facing >= 0.0 else -300.0), 100.0, game.building.width(Building.place(room)) - 60.0))
	goes(4.0)
	check("against the monster he does what he always does (%s)" % Band.Wants.keys()[alife.band_of(second).wants], alife.band_of(second).wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE])
	mimic.settle()
	mimic.place = Building.place("hall_24_north")
	second.mind.senses.knows.erase(Mind.IT)
	alife.band_of(second).want(Band.Wants.REST)
	second.goes_back()
	check("sent back, he is with the others again", not second.comes_with_me() and second in alife.band_of(first).members and alife.bands.all(func(band: Band) -> bool: return not band.id.begins_with("with_player")))
	third.enter(Building.place(room), 300.0)
	third.comes_along()
	await _i_am("hall_24_north", 500.0)
	third.mind.senses.knows.erase("player")
	var gone := goes(200.0, func() -> bool: return not third.comes_with_me())
	check("whoever lost me goes back after a while (%.0f s): %s" % [gone, third.says], not third.comes_with_me() and gone > 40.0)
	Careers.chosen = was


## Notes on walls far from their floor, and nothing of it as long as they are shut in.
func _notes() -> void:
	game.left_notes.from_save([])
	Police.first_notes(game)
	print("   ", game.left_notes.all.map(func(one: Dictionary) -> Array: return [Building.short(one.place), one.x]))
	check("some hang there from the start", game.left_notes.all.size() == Police.FIRST_NOTES.size() and game.left_notes.all.all(func(one: Dictionary) -> bool: return one.leads_to == Police.post() and "floor 20" in one.text))
	_set_up(3, true)
	var deed := Deeds.of("hang_note")
	var duty := first.living() as Duty
	check("behind the furniture they hang none", deed.plan(duty, first).is_empty())
	_set_up(3)
	duty = first.living() as Duty
	var job := deed.plan(duty, first)
	check("then they go and hang some (%s)" % job, not job.is_empty() and game.building.floor_of(job.place) in [21, 22])
	check("one of them goes", _starts(first, "hang_note"))
	var took := goes(300.0, func() -> bool: return Police.has_note(game, job.place))
	check("there it hangs (%.0f s)" % took, Police.has_note(game, job.place))
	var last: Dictionary = game.left_notes.all.back()
	print("   ", last)
	check("it says where they are and who wrote it", "floor 20" in last.text and "NYPD" in last.text and "stairs down" in last.text and last.tells == ["police"])
	var hung := game.place_called(job.place).get_children().filter(func(node: Node) -> bool: return node is Note and node.has_meta("left"))
	check("and I can read it there", hung.any(func(node: Note) -> bool: return node.leads_to == Police.post()))
	check("not another one at once", deed.plan(duty, first).is_empty())
	for i in 12:
		duty.done_at.clear()
		job = deed.plan(duty, first)
		if job:
			deed.at_once(duty, first, job)
	var each := {}
	for one: Dictionary in game.left_notes.all:
		if "hall" in one.place and one.leads_to == Police.post():
			each[game.building.floor_of(one.place)] = each.get(game.building.floor_of(one.place), 0) + 1
	check("two on a floor are enough (%s)" % each, each.get(21, 0) == 2 and each.get(22, 0) <= 2)
	var before := game.left_notes.all.size()
	var kept := game.left_notes.to_save()
	game.left_notes.from_save(kept)
	check("a save knows them", game.left_notes.all.size() == before and Police.has_note(game, "res://scenes/hall_21_south.tscn"))
	alife.ascent.base = "apt_2203"
	check("where they live now is news", not Police.has_note(game, "res://scenes/hall_21_south.tscn"))
	Police.hang_note(game, first, "res://scenes/hall_21_south.tscn")
	check("the old one comes down for it", game.left_notes.all.filter(func(one: Dictionary) -> bool: return one.place.ends_with("hall_21_south.tscn")).size() == 1 and "floor 22" in game.left_notes.all.back().text)


## Whoever comes to the checkpoint by themselves.
func _arrives() -> void:
	_set_up()
	third.enter(post, 700.0)
	var locker := (third.living() as Duty).store()
	locker._fill()
	for i in 2:
		locker.items[i] = Item.new(["beans", "water"][i])
	locker.changed()
	var who := _person(Building.short(post), 620.0)
	who.pack.clear()
	who.counts()
	check("they may stay", alife.custody.receives(who) and who.living().way == "shelters")
	print("   gets ", who.pack)
	check("and get a meal and a bottle", who.kit.water >= 1 and who.a_meal() != "")
	var said := []
	for i in 160:
		game.speech._go_on(0.1)
		for one: Folk in [third, who]:
			if one.says and not one.says in said:
				said.append(one.says)
	check("they talk about it: %s" % [said], said.any(func(line: String) -> bool: return line in PoliceTalk.CAME))
	check("asking again changes nothing", alife.custody.receives(who))
	var later := _person(Building.short(_hall()), 620.0)
	check("nobody is taken in from the hall", not alife.custody.receives(later))
	var robber := put("Robber", "bandits", Building.short(post), 500.0, {does = "robs"}) as Civilian
	check("a robber is sent away", robber.is_robber() and not alife.custody.receives(robber))
	first.enter(_hall(), 300.0)
	second.enter(_hall(), 340.0)
	third.enter(_hall(), 380.0)
	later.enter(post, 500.0)
	check("nobody is in: they sit down and wait", alife.custody.receives(later) and later.living().way == "shelters")


## What they have to eat, to shoot with and to dress wounds, and what they do when it runs out.
func _stock() -> void:
	var count := func(id: String) -> int: return (alife.person("nypd_kowalski").living() as Duty).stored([id])
	var has := {}
	for id: String in Police.SUPPLIES:
		has[id] = count.call(id)
	print("   ", has, alife.armory.left)
	check("food and water for three days, and ten first aid kits, those that they carry among them", has.mre + has.beans + has.noodles >= 14 and has.water >= 14 and has.medkit + 3 == 10)
	_set_up()
	alife.armory.left = Armory.STOCK.duplicate()
	for one: Officer in [first, second, third]:
		one.kit.magazines = 0
		if one.side:
			one.side.magazines = 0
	var job := Deeds.of("kit_up").plan(first.living(), first)
	check("they fill up before they do anything else", job.get("worth", 0.0) > 2.0)
	first.enter(post, 300.0)
	second.enter(post, 320.0)
	Deeds.of("kit_up").at_once(first.living(), first, job)
	check("a box for the shotgun and a magazine for the pistol each (%s %s)" % [alife.armory.left, first.side], alife.armory.left.shotgun == 44 and alife.armory.left.p12 == 76 and first.kit.magazines == 1 and first.side.magazines == 1)
	check("then there is nothing to fetch", not alife.armory.has_for(first))
	first.kit.rounds = 0
	first.kit.magazines = 0
	first.kit.loose = 0
	check("an empty shotgun is no empty hand", first.can_shoot() and not first.fire() and first.data.gun == "p12" and first.kit.rounds == 12)
	first._since_shot = 9.0
	check("the pistol fires", first.fire() and first.kit.rounds == 11)
	var body := first.belongings()
	check("a body has only what was left (%s)" % [body], "shotgun:0" in body and "p12" in body and "bullets_45:12" in body)
	alife.armory.fill(first)
	check("at home the shotgun comes back (%s)" % first.data.gun, first.data.gun == "shotgun" and first.kit.rounds == 8 and first.side.gun == "p12" and first.side.rounds == 12)
	alife.armory.left = {"shotgun": 0, "p12": 0}
	first.kit.rounds = 1
	check("an empty safe helps nobody", not alife.armory.has_for(first))
	alife.armory.left = {"shotgun": 20, "p12": 30}
	alife.armory.share_out([first, second, third])
	check("on their way up they take all of it", alife.armory.left == {"shotgun": 0, "p12": 0})
	var kept := first.to_save()
	first.draws_other()
	first.from_save(kept)
	check("a save knows both guns", first.data.gun == "shotgun" and first.side.gun == "p12")
	first.needs.levels.health = 0.3
	first.needs.bleeds = 0.2
	first.pack.append("medkit")
	first.pass_time(0.01)
	check("a wound is dressed (%.2f)" % first.needs.levels.health, first.needs.levels.health >= 0.69 and first.needs.bleeds == 0.0)


## Nobody goes out alone, and nobody at all on the first day.
func _pairs() -> void:
	_set_up(1)
	var duty := first.living() as Duty
	var far := {place = "res://scenes/hall_21_north.tscn", x = 500.0}
	var supply := Deeds.of("supply")
	check("on the first day they stay in", not duty.can_go(first, far, supply))
	game.clock.day = 2
	check("later two of them go", duty.can_go(first, far, supply))
	check("one alone does not", not (third.living() as Duty).can_go(third, far, supply))
	third.needs.levels.food = 0.02
	check("unless they starve", (third.living() as Duty).can_go(third, far, supply) or not third.living()._is_starving(third))
	third.needs.levels.food = 0.9
	alife.lose(second, null)
	duty._closes_ranks()
	check("whoever is left joins the others", alife.band_of(first) == alife.band_of(third) and alife.band_of(first).living.way == "patrols")


func _nobody_locked_up() -> void:
	alife.holding.from_save({})
	for one: CellDoor in game.place_called(Holding.cells()).get_children().filter(func(node: Node) -> bool: return node is CellDoor):
		one.open_up()


## Residents without an ID go into a cell for a day, those with one do not.
func _ids() -> void:
	_set_up()
	_nobody_locked_up()
	_rests(third)
	var holding := alife.holding
	var one := _person("checkpoint_20", 700.0)
	first.enter(post, 800.0)
	one.data.papers = true
	check("there are cells", holding.can_hold() and holding.door_of(0) != null and holding.door_of(1) != null)
	check("with an ID they may stay", alife.custody.receives(one) and one.living().way == "shelters" and not holding.has(one))
	_set_up()
	_nobody_locked_up()
	_rests(third)
	one = _person("checkpoint_20", 700.0)
	first.enter(post, 800.0)
	second.enter(post, 860.0)
	one.data.papers = false
	var was := one.living().way
	check("without one they are taken along", alife.custody.receives(one) and alife.custody.is_held(one))
	first.living().choose()
	print("   ", Behavior.of(game, one), first.living().job)
	if OS.has_environment("SHOW"):
		for i in 40:
			goes(3.0, func() -> bool: return holding.has(one))
			print("   ", i * 3, " ", first.living().job, " ", Building.short(first.place), int(first.x), " | ", Building.short(one.place), int(one.x), " ", alife.custody.with, first.living().band.wants)
	var took := goes(240.0, func() -> bool: return holding.has(one))
	check("into a cell (%.0f s)" % took, holding.has(one) and one.place == Holding.cells())
	if not holding.has(one):
		print("   ", alife.doing(), first.living().job, one.place, one.x)
		return
	var cell: int = holding.inside[one.id_of()].cell
	check("on the right side of the bars", holding.door_of(cell).holds(one.x) and Walking.is_shut(holding.door_of(cell)))
	check("the officer is outside", not holding.door_of(cell).holds(first.x) or first.place != one.place)
	print("   ", Behavior.of(game, one), " ", one.x)
	goes(60.0, func() -> bool: return false)
	check("there they stay", holding.has(one) and holding.door_of(cell).holds(one.x))
	check("nobody asks them to come along again", not alife.custody.may_take(one, first))
	var drawer: Stash = first.living().drawers()[0]
	drawer._fill()
	drawer.items[0] = Item.new("beans")
	drawer.items[1] = Item.new("water")
	first.enter(post, 900.0)
	holding.inside[one.id_of()].fed = holding._now() - Holding.MEALS
	one.pack.clear()
	holding._wait = 0.0
	holding.run(0.1)
	goes(60.0, func() -> bool: return one.pack.size() == 2)
	check("they are fed", one.pack.size() == 2)
	var kept := holding.to_save()
	holding.from_save(kept)
	check("a save knows it", holding.has(one))
	holding.inside[one.id_of()].until = holding._now()
	holding._wait = 0.0
	holding.run(0.1)
	goes(60.0, func() -> bool: return not holding.has(one))
	check("after a day they are let out and stay", not holding.has(one) and one.living().way == "shelters" and not Walking.is_shut(holding.door_of(cell)))
	took = goes(120.0, func() -> bool: return one.place == post)
	check("and come over to the others (%.0f s)" % took, one.place == post)
	# nobody left
	holding.put_in(one)
	one.living().way = was
	for who: Officer in [first, second, third]:
		alife.lose(who, null)
	holding._alone = Holding.LEFT_ALONE
	holding._wait = 0.0
	holding.run(0.1)
	check("with nobody left they get out by themselves", not holding.has(one))


## I am asked as well.
func _cells() -> void:
	_set_up()
	_nobody_locked_up()
	_rests(third)
	var holding := alife.holding
	holding.knows_me = false
	game.resume(post, 300.0)
	first.enter(post, 560.0)
	first.facing = -1.0
	second.enter(post, 1500.0)
	for id: String in ["id_card", "military_id", "other_id"]:
		while game.inventory.has(id):
			game.inventory.lose(id)
	check("they want to see an ID", holding.wants_my_papers() and first.wants_papers())
	var took := goes(30.0, func() -> bool: return Conversation.current(game) != null)
	var talk := Conversation.current(game)
	check("they come and ask for it (%.0f s)" % took, talk != null and talk.with == first)
	if talk:
		print("   ", talk._shown if "_shown" in talk else "")
		talk.queue_free()
		talk.remove_from_group("conversations")
	await wait(0.3)
	var tree := Dialogue.new(first.talk(), first)
	print("   ", tree.step(-1))
	game.inventory.take([Item.new("id_card")], 0)
	tree = Dialogue.new(first.talk(), first)
	print("   ", tree.step(-1), tree.step(0))
	check("with my ID I am a resident", holding.knows_me and not first.wants_papers())
	holding.knows_me = false
	game.inventory.lose("id_card")
	var gun := Item.new("p12")
	game.inventory.take([gun], 0)
	tree = Dialogue.new(first.talk(), first)
	var shown := tree.step(-1)
	var none: int = shown.answers.find("I don't have one. I live here.")
	tree.step(none)
	holding._mind_me(0.1)
	check("nobody handcuffs me before I agree", not holding._is_taking and first.wants_me_in() and Conversation.current(game) != null)
	first.leaves_me_out()
	Conversation.current(game).close()
	goes(20.0)
	check("a no is a no for now", not holding._is_taking and not holding.has(game.survivor) and Conversation.current(game) == null)
	holding.let_go_until = -INF
	await _says_yes_to(first)
	await wait(4.0)
	check("without one I sit in a cell", holding.has(game.survivor) and game.level.scene_file_path == Holding.cells() and holding._is_in_cell())
	check("my gun lies in the evidence locker", not game.inventory.has("p12") and holding.evidence().items.has(gun))
	var cell: int = holding.inside.player.cell
	check("the door is locked", Walking.is_shut(holding.door_of(cell)))
	holding._wait = 0.0
	holding.run(0.1)
	check("there is a bench", game.level.get_node_or_null("Bunk") != null)
	game.survivor.place(750.0)
	holding.run(0.1)
	check("they see when I get out", holding.inside.player.escaped)
	first.enter(Holding.cells(), 700.0)
	first.start(Soldier.Does.STANDS)
	first.facing = 1.0
	took = goes(30.0, func() -> bool: return first.wants_me_in())
	check("they ask me back in first", not holding._is_taking and Conversation.current(game) != null)
	first.takes_me_in()
	Conversation.current(game).close()
	check("and take me back (%.0f s)" % took, holding._is_taking)
	await wait(4.0)
	check("I sit there again", holding._is_in_cell() and not holding.inside.player.escaped)
	first.enter(post, 900.0)
	holding.inside.player.until = holding._now()
	holding._wait = 0.0
	holding.run(0.1)
	goes(60.0, func() -> bool: return not holding.has(game.survivor))
	check("after that I am free and have my gun", not holding.has(game.survivor) and holding.knows_me and game.inventory.has("p12"))
	check("the door is open", not Walking.is_shut(holding.door_of(cell)))
	holding.knows_me = false
	game.resume(post, 300.0)
	second.enter(post, 360.0)
	holding.takes_me(second)
	await wait(0.5)
	alife.lose(second, null)
	await wait(3.0)
	check("when the one who takes me dies on the way, I stay where I am", not holding._is_taking and not holding.has(game.survivor) and game.level.scene_file_path == post and not game._travelling and game.fade.color.a < 0.1)
	Careers.chosen = "police"
	check("their detective needs no badge", first.is_player_police() and not holding.wants_my_papers() and not first.wants_papers())
	alife.stops.me_at = -INF
	first.enter(post, 420.0)
	first.facing = -1.0
	goes(20.0)
	check("and is not stopped", not alife.stops.has_me() and Conversation.current(game) == null and not alife.stops.wants_me_down())
	var hello: String = Dialogue.new(first.talk(), first).step(-1).says
	check("they say Detective: %s" % hello, "Detective" in hello)
	holding.knows_me = false
	Careers.chosen = "office"


func _beds() -> void:
	_set_up()
	var x := {}
	for one: Officer in [first, second, third]:
		one.schedule[0] = [0.0, 23.9]
		var bed := alife.band_of(one).rests_at(one)
		one.enter(bed[0], bed[1])
		one.start(Soldier.Does.SLEEPS)
		x[bed[1]] = true
	print("   ", x.keys())
	check("each has a bunk of their own", x.size() == 3 and x.keys().all(func(at: float) -> bool: return at in Building.NYPD.beds.at))


## It works on the welded grille of their base for a minute.
func _grille() -> void:
	_set_up()
	_rests(third)
	var grille: float = Building.VENTS.checkpoint_20[1]
	first.enter(post, 500.0)
	second.enter(_hall(), 900.0)
	third.enter(post, 1947.0)
	alife.noise(post, grille, 1.4, first, false, "weld")
	check("their own welding is nothing", alife.grille_watch.at.is_empty())
	var knocks := func(seconds: float, until: Callable) -> float:
		var took := 0.0
		while took < seconds and not until.call():
			alife.noise(post, grille, 1.4, mimic, false, "weld")
			took += goes(1.5, func() -> bool: return false)
		return took
	alife.noise(post, grille, 1.4, mimic, false, "weld")
	check("they hear it", alife.grille_watch.holds(first) and alife.grille_watch.holds(third))
	var ready := func() -> bool: return [first, second, third].all(func(one: Officer) -> bool: return one.place == post and one.does == Soldier.Does.AIMS)
	var took: float = knocks.call(60.0, ready)
	check("all of them stand ready within the minute (%.0f s)" % took, ready.call())
	print("   ", [first, second, third].map(func(one: Officer) -> Array: return [int(one.x), one.facing, Behavior.of(game, one).doing]))
	check("back from the grille, and look at it", [first, second, third].all(func(one: Officer) -> bool: return grille - one.x > 200.0 and one.facing > 0.0))
	goes(GrilleWatch.QUIET + 2.0, func() -> bool: return false)
	check("when it stops they stand down", not alife.grille_watch.holds(first) and alife.grille_watch.at.is_empty())
	knocks.call(30.0, ready)
	it_at("checkpoint_20", grille - 40.0)
	took = goes(6.0, func() -> bool: return first.does == Soldier.Does.SHOOTS or second.does == Soldier.Does.SHOOTS)
	print("   ", [first, second, third].map(func(one: Officer) -> Array: return [Behavior.of(game, one).doing, alife.band_of(one).wants, one.mind.senses.has(Mind.IT), int(one.x)]), " it ", mimic.place, " ", mimic.x, " ", Mimic.State.keys()[mimic.state])
	check("when it comes out they fire (%.1f s)" % took, took < 3.0)
	check("nobody runs", not alife.band_of(first).wants in [Band.Wants.FLEE, Band.Wants.HIDE] and not alife.band_of(third).wants in [Band.Wants.FLEE, Band.Wants.HIDE])


## Two officers in a hall of floor 21 with somebody whom they do not know.
func _meets(more := {}) -> Civilian:
	_set_up()
	_rests(third)
	for hall: String in Building.HALLS[20]: # else they go and repair those first
		game.dangers.box_for(Building.place(hall)).repair(game)
	var one := _person("hall_21_south", 500.0, more)
	one.data.papers = true
	first.enter(Building.place("hall_21_south"), 760.0)
	second.enter(first.place, 820.0)
	first.facing = -1.0
	second.facing = -1.0
	alife.band_of(one).want(Band.Wants.REST)
	alife.band_of(one)._think = 60.0
	one.set_light(true)
	for who: Folk in [first, second, one]:
		alife.social._next[who.id_of()] = INF
	first.mind.watch(STEP)
	first.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0) # they know who stands there before they think of anything else
	for each: Officer in [first, second, third]:
		(each.living() as Duty).dark.clear()
	alife.band_of(first).living.choose()
	return one


## On the ground, handcuffs, questions, and then they are let go or come along.
func _arrests() -> void:
	var one := _meets()
	var took := goes(60.0, func() -> bool: return alife.stops.is_stopped(one))
	check("somebody they do not know is stopped (%.0f s): %s" % [took, Behavior.of(game, first).doing], alife.stops.is_stopped(one) and first.does == Soldier.Does.AIMS and one.yields.pose == Surrender.Pose.HANDS_UP)
	took = goes(30.0, func() -> bool: return one.yields.pose == Surrender.Pose.LIES)
	check("gets down on the ground (%.0f s)" % took, one.yields.pose == Surrender.Pose.LIES)
	took = goes(30.0, func() -> bool: return one.yields.cuffed)
	check("is handcuffed (%.0f s), %.0f away, %s" % [took, absf(first.x - one.x), first.pose], one.yields.cuffed and absf(first.x - one.x) < 40.0 and first.pose == "cuffs")
	check("the other one covers the hall", second.place == first.place and second.does == Soldier.Does.AIMS)
	took = goes(60.0, func() -> bool: return alife.stops._scene_of(one).get("step", -1) == Stops.Step.FREES)
	check("is questioned (%.0f s)" % took, alife.stops._scene_of(one).get("step", -1) == Stops.Step.FREES and one.yields.pose == Surrender.Pose.KNEELS)
	took = goes(30.0, func() -> bool: return not alife.stops.holds(one))
	check("and stands there without handcuffs (%.0f s)" % took, not one.yields.cuffed and one.yields.pose == Surrender.Pose.STANDS and first.pose == "")
	check("then they are asked to come along, or left alone", alife.custody.has(one) or alife.custody.said_no.has(one.id_of()))
	check("once is enough", not alife.stops.may_stop(one, first))
	one = _meets()
	one.data.papers = false
	goes(120.0, func() -> bool: return alife.custody.is_held(one))
	check("without an ID they go to a cell in handcuffs", alife.custody.is_held(one) and one.yields.cuffed)
	took = goes(400.0, func() -> bool: return alife.holding.has(one))
	check("and are rid of them behind the bars (%.0f s)" % took, alife.holding.has(one) and not one.yields.cuffed)
	var deaths := {}
	for i in 3:
		one = _meets()
		alife.stops.kills = 1.0
		if OS.has_environment("SHOW") and i == 0:
			for k in 24:
				goes(0.5)
				print("   ", k * 0.5, " ", alife.stops.scenes, " ", int(first.x), " ", int(one.x), " ", Soldier.Does.keys()[first.does], " ", Soldier.Does.keys()[one.does], " ", one.needs.levels.health, " ", first.kit)
		took = goes(90.0, func() -> bool: return not one.is_out())
		deaths = game.event_log.deaths
		goes(1.0)
		check("some they shoot with their hands up (%.0f s)" % took, not one.is_out() and alife.stops.scenes.is_empty())
	check("which counts as the police (%s)" % deaths, deaths.get("police", 0) >= 3)
	check("and nobody of them turns on the other", not alife.is_hostile(second, first) and not alife.is_hostile(third, first))
	one = _meets()
	goes(90.0, func() -> bool: return one.yields.cuffed)
	first.start(Soldier.Does.HELD)
	alife.band_of(first).want(Band.Wants.FLEE)
	alife.stops.run(0.1)
	check("something else happens: nobody stays in handcuffs for it", not one.yields.cuffed and not alife.stops.holds(one))
	var false_one := _one_of_them("hall_21_south", 420.0)
	_set_up()
	_rests(third)
	false_one = _one_of_them("hall_21_south", 420.0)
	first.enter(Building.place("hall_21_south"), 700.0)
	second.enter(first.place, 760.0)
	first.facing = -1.0
	false_one._begin_calling()
	goes(60.0, func() -> bool: return false_one.yields.cuffed)
	check("what only looks like a person is handcuffed as well", false_one.yields.cuffed and not false_one.is_open())
	goes(90.0, func() -> bool: return alife.custody.has(false_one))
	check("and comes along", alife.custody.has(false_one))


func _robbed() -> void:
	var one := _meets({pack = ["water", "beans", "beans"]})
	for who: Officer in [first, second, third]:
		for id: String in who.pack.duplicate():
			if id in Civilian.FOOD:
				who.loses(id)
		who.needs.levels.food = 0.3
	for drawer: Stash in first.living().drawers():
		for i in drawer.items.size():
			if drawer.items[i] and drawer.items[i].id in Civilian.FOOD:
				drawer.items[i] = null
	check("with nothing left to eat they are desperate", Stops.is_desperate(first))
	alife.stops.leaves_cuffed = 1.0
	goes(120.0, func() -> bool: return alife.stops.counts.left > 0)
	check("they take it from somebody (%s)" % str(one.pack), not "beans" in one.pack and "beans" in first.pack + second.pack)
	check("who does not forget it (%.0f)" % one.mind.opinions.of(first.id_of()), one.mind.opinions.of(first.id_of()) < Opinions.DISLIKES)
	check("and is left in handcuffs, on their feet", one.yields.cuffed and one.yields.pose == Surrender.Pose.STANDS and not alife.stops.holds(one))
	first.enter(post, 700.0)
	second.enter(post, 640.0)
	alife.band_of(one).living.choose()
	check("they do nothing with those hands", alife.band_of(one).living.job.is_empty())
	var other := _person("hall_21_south", one.x + 60.0)
	other.mind.senses.notice(one.id_of(), one.place, one.x)
	other.facing = -1.0
	goes(40.0, func() -> bool:
		alife.band_of(other).want(Band.Wants.REST)
		alife.band_of(other)._think = 5.0
		return not one.yields.cuffed)
	check("a neighbour gets them off, or time does", not one.yields.cuffed or not other.mind.senses.has(one.id_of()))
	one.yields.cuff()
	one.memory.was_cuffed = game.traces.now() - Stops.WORKS_OUT - 0.1
	other.enter(post, 300.0)
	goes(2.0)
	check("after some hours they work a hand out", not one.yields.cuffed)


## Four, and not one more.
func _full() -> void:
	var one := _meets()
	var guests := []
	for i in Custody.GUESTS:
		guests.append(_person("checkpoint_20", 400.0 + 60.0 * i))
		alife.custody.settle(guests[-1])
	check("five people live there", alife.custody.guests().size() == 5 and alife.custody.is_full())
	goes(150.0, func() -> bool: return one.memory.has("stopped") and not alife.stops.holds(one))
	check("the sixth is questioned and sent home", not alife.custody.has(one) and alife.custody.said_no.has(one.id_of()) and not one.yields.cuffed)
	one.enter(post, 700.0)
	first.enter(post, 800.0)
	check("and is not let in either", not alife.custody.receives(one) and one.living().way != "shelters")
	check("but the detective may still bring people", alife.custody.has_room(true))
	check("somebody who left makes room", not alife.custody.may_take(one, first))
	alife.lose(guests[0], null)
	check("  for one more", not alife.custody.is_full() and alife.custody.receives(one))


## Those who go out for them.
func _helpers() -> void:
	_set_up()
	_rests(first)
	_rests(third)
	var one := _person("checkpoint_20", 700.0)
	first.enter(post, 900.0)
	alife.custody.settle(one)
	first.facing = -1.0
	goes(2.0)
	for i in 30: # some say no
		one.memory.erase("asked_help")
		first.living().done_at.erase("ask_help")
		if one.memory.has("helps_police"):
			break
		if _starts(first, "ask_help"):
			goes(40.0, func() -> bool: return first.living().job.get("deed", "") != "ask_help")
	check("they ask somebody to look for food, and one day somebody goes", one.memory.has("helps_police") and one.living().way == "volunteers")
	check("who still counts as a guest", alife.custody.guests().has(one))
	one.data.sleeps = [2.0, 3.0]
	one.needs.levels.rest = 1.0
	var had: int = one.living().stored(Civilian.FOOD + ["water"])
	var went := [false]
	for i in 8:
		one.living()._is_tired = false
		one.living().choose()
		goes(200.0, func() -> bool:
			went[0] = went[0] or one.place != post
			return went[0] and one.place == post and one.living().job.is_empty())
	print("   ", Behavior.of(game, one).doing, " had ", had, " has ", one.living().stored(Civilian.FOOD + ["water"]), " ", one.pack, " ", one.place)
	check("they go out for it", went[0])
	check("it goes into the lockers", one.living().stored(Civilian.FOOD + ["water"]) >= had)
	one.memory.helps_police = game.traces.now() - Stops.HELPS_MOST - 1.0
	one.enter(post, 700.0)
	one.living().stop()
	alife.band_of(one).want(Band.Wants.REST)
	alife.band_of(one)._think = 60.0
	goes(2.0)
	check("until they have had enough", one.living().way == "shelters" and not one.memory.has("helps_police"))
	one.enter(post, 700.0)
	first.enter(post, 900.0)
	mimic.place = post
	check("they stand by whoever is with them", (first.living() as Duty).stands_by(mimic))


## On their own floor nobody walks past them, on the first day and with work to do either.
func _nurse() -> void:
	_set_up(1)
	_rests(third)
	var hall := Building.place("hall_20_south")
	var one := _person("hall_20_south", 700.0, {careful = 1.0})
	one.data.papers = true
	first.enter(hall, 300.0)
	second.enter(hall, 240.0)
	first.facing = 1.0
	one.set_light(true)
	alife.band_of(one).want(Band.Wants.REST)
	alife.band_of(one)._think = 60.0
	for who: Folk in [first, second, one]:
		alife.social._next[who.id_of()] = INF
	alife.stops.kills = 0.0
	for each: Officer in [first, second]:
		each.mind.watch(STEP)
	var duty := first.living() as Duty
	duty.stop()
	duty.begin("start_engine", {place = Building.place("machine_20"), x = 320.0, worth = 2.2}) # they are on their way to something else
	var took := goes(60.0, func() -> bool: return alife.stops.is_stopped(one))
	check("they stop whoever they meet on their floor (%.0f s): %s" % [took, Behavior.of(game, first).doing], alife.stops.is_stopped(one))
	one.mind.learn("faces", 1.0) # would say no anywhere else
	took = goes(200.0, func() -> bool: return alife.custody.has(one))
	check("and take them along (%.0f s)" % took, alife.custody.has(one) and alife.custody.said_no.is_empty())
	took = goes(300.0, func() -> bool: return one.living().way == "shelters" or alife.holding.has(one))
	check("to the base (%.0f s): %s" % [took, one.place.get_file()], one.living().way == "shelters" or alife.holding.has(one))


func _says_yes_to(one: Officer) -> void:
	alife.holding.wants_me_in(one)
	one.takes_me_in()
	Conversation.current(game).close()
	await get_tree().process_frame


## The survivor.
func _grounded() -> void:
	_set_up()
	_nobody_locked_up()
	_rests(third)
	var holding := alife.holding
	holding.knows_me = false
	alife.stops.me_at = -INF
	game.resume(post, 300.0)
	first.enter(post, 560.0)
	first.facing = -1.0
	second.enter(post, 1500.0)
	print("   me ", game.survivor.world_x, " asks ", holding._asks)
	var steps := []
	for i in 900:
		goes(STEP * 3.0)
		await get_tree().process_frame
		var talk := Conversation.current(game)
		if talk:
			var node: String = "|".join(talk._answers) if "_answers" in talk else str(i)
			steps.append(node)
			if first.orders_me_down() and steps.size() == 1: # not a word
				talk.close()
				goes(3.0)
				check("without my yes I stay on my feet", not alife.stops.has_me() and not game.survivor.yields.cuffed and game.survivor.yields.pose == Surrender.Pose.STANDS)
				alife.stops.me_at = -INF
				alife.stops.tells_me(first)
				talk = Conversation.current(game)
				first.gets_me_down()
			talk.close()
		if alife.stops.has_me() and game.survivor.yields.cuffed:
			break
	print("   ", steps, " ", alife.stops.scenes)
	check("they put me on the ground, and in handcuffs", alife.stops.has_me() and game.survivor.yields.cuffed and game.squad.escort.cuffs.is_on)
	var talked := false
	for i in 900:
		goes(STEP * 3.0)
		await get_tree().process_frame
		if Conversation.current(game):
			talked = alife.stops.questions_me(first)
			holding.knows_me = true # I showed them my ID
			Conversation.current(game).close()
		if not alife.stops.has_me():
			break
	check("after a talk on my knees", talked)
	check("with an ID they come off again", not alife.stops.has_me() and not game.survivor.yields.cuffed and not game.squad.escort.cuffs.is_on and game.survivor.yields.pose == Surrender.Pose.STANDS)


## Never two of them at the same drawer, whether they go together or not.
func _shares_out() -> void:
	_set_up()
	var flat := Building.place("mailroom_20")
	game.place_called(flat)
	var spot := 200.0
	for one: Officer in [first, second, third]:
		one.enter(flat, spot)
		spot += 60.0
	var both := 0
	var worked := 0
	for one: Officer in [first, third]:
		var life := one.living() as Duty
		life.stop()
		life.begin("supply", {place = flat, x = one.x, worth = 1.0})
		life.job.there = true
	for i in 400:
		for one: Officer in [first, third]: # nothing else is on their minds
			alife.band_of(one)._think = 60.0
			alife.band_of(one).wants = Band.Wants.DO
		goes(0.1)
		var at := []
		for one: Officer in [first, third]:
			var job := one.living().job
			at.append(job.get("at"))
			for each: Dictionary in job.get("helpers", {}).values():
				at.append(each.get("at"))
		at = at.filter(is_instance_valid)
		worked = maxi(worked, at.size())
		for drawer: Stash in at:
			both += int(at.count(drawer) > 1)
	check("three search one room (%d at once), never two the same drawer (%d times)" % [worked, both], worked >= 2 and both == 0)
	check("and all know what is empty", first.living().been_through.keys().size() > 0 and first.living().been_through.keys() == third.living().been_through.keys())


## The spare one stands at the stairs and walks the floor while the others are out.
func _guards() -> void:
	_set_up()
	var duty := third.living() as Duty
	var stairs := Building.place("stairs_20")
	game.clock.day = 1
	check("not on the first day", Deeds.of("guard_stairs").plan(duty, third).is_empty() and Deeds.of("walk_floor").plan(duty, third).is_empty())
	game.clock.day = 4
	check("only the spare one does it", not first.living().deeds().has("guard_stairs") and duty.deeds().has("guard_stairs") and duty.deeds().has("walk_floor"))
	_engine(false)
	duty.knows_engine("has plug")
	check("the generator comes first", Deeds.of("guard_stairs").plan(duty, third).is_empty())
	_engine(true)
	duty.knows_engine("runs")
	check("alone is allowed for this", _starts(third, "guard_stairs") and duty.can_go(third, duty.job, Deeds.of("guard_stairs")))
	var took := goes(90.0, func() -> bool: return third.place == stairs and duty.job.get("busy", 0.0) > 2.0)
	check("he stands at the stairs (%.0f s, %.0f) and looks up: %s" % [took, third.x, Behavior.of(game, third).doing], third.place == stairs and third.facing < 0.0)
	var said := {}
	took = goes(260.0, func() -> bool:
		said[third.says] = true
		_minds_nothing_else(third)
		return duty.job.get("deed", "") != "guard_stairs")
	check("for a while (%.0f s), and says how it is" % took, took > 60.0 and said.keys().any(func(line: String) -> bool: return line in PoliceTalk.AT_STAIRS))
	check("not again right away", Deeds.of("guard_stairs").plan(duty, third).is_empty())
	third.enter(post, 1200.0)
	var seen := {}
	check("walks the floor", _starts(third, "walk_floor"))
	print("   ", duty.job)
	took = goes(420.0, func() -> bool:
		seen[third.place] = true
		_minds_nothing_else(third)
		return duty.job.get("deed", "") != "walk_floor")
	check("through all the halls and to the generator (%.0f s): %s, %s" % [took, seen.keys().map(Building.short), third.says], duty.halls().all(func(hall: String) -> bool: return seen.has(hall)) and seen.has(Building.place(duty.engine_at()[0])))
	duty.done_at.erase("walk_floor")
	third.enter(post, 1200.0)
	_engine(false)
	game.building.live[20] = false
	_starts(third, "walk_floor")
	took = goes(420.0, func() -> bool: return duty.is_engine_down())
	check("and notices when it has stopped (%.0f s)" % took, duty.is_engine_down() and (first.living() as Duty).is_engine_down())
	_engine(true)


func _minds_nothing_else(one: Officer) -> void:
	alife.band_of(one)._think = 60.0
	if one.living().job:
		alife.band_of(one).wants = Band.Wants.DO


## Weapons: one of theirs may carry one, everybody else is shot for it, and I may explain it.
func _armed() -> void:
	var one := _meets({gun = "p12"})
	var said := {}
	one.enter(post, 900.0)
	first.enter(post, 700.0)
	second.enter(post, 760.0)
	first.facing = 1.0
	second.facing = 1.0
	game.building.live[20] = true
	for officer: Officer in [first, second]: # else they go on with what they began on the other floor
		officer.living().stop()
		alife.band_of(officer).want(Band.Wants.REST)
	var took := goes(40.0, func() -> bool:
		if one.does != Soldier.Does.AIMS:
			one.start(Soldier.Does.AIMS)
		said[first.says] = true
		said[second.says] = true
		return alife.is_hostile(first, one))
	check("a gun in the hands: %s" % str(said.keys()), alife.is_hostile(first, one) and said.keys().any(func(line: String) -> bool: return line in StopTalk.SEES_GUN))
	took = goes(90.0, func() -> bool: return not one.is_out() or not one.is_fit())
	check("is shot at sight (%.0f s)" % took, not one.is_out() or not one.is_fit())
	one = _meets({gun = "p12"})
	one.living().live_so("shelters")
	one.start(Soldier.Does.AIMS)
	alife.stops._minds_guns()
	check("not somebody who lives with them", not alife.is_hostile(first, one))
	alife.stops.armed.clear()
	one = _meets()
	one.gets("kitchen_knife")
	var dead: int = game.event_log.deaths.get("police", 0)
	var heard := {}
	took = goes(120.0, func() -> bool:
		heard[first.says] = true
		heard[second.says] = true
		return not one.has_blade())
	goes(6.0)
	check("a knife in the pocket is only taken away (%.0f s)" % took, one.is_out() and not one.has_blade() and game.event_log.deaths.get("police", 0) == dead and heard.keys().any(func(line: String) -> bool: return line in StopTalk.FINDS_BLADE))
	await _armed_me()


func _armed_me() -> void:
	_set_up()
	_nobody_locked_up()
	_rests(third)
	var orders := alife.gun_orders
	var was := Careers.chosen
	Careers.chosen = "police"
	alife.stops.found_at = -INF
	alife.stops.me_at = INF
	game.resume(post, 600.0)
	await wait(0.3)
	_before_me()
	_in_hand("shotgun")
	var said := {}
	var listens := func() -> bool:
		alife.social.talking.clear()
		for officer: Officer in [first, second, third]:
			said[officer.says] = true
		return false
	goes(6.0, listens)
	check("one of their own hears something about the gun: %s" % str(said.keys()), said.keys().any(func(line: String) -> bool: return line in PoliceTalk.GUN_OF_COP.shotgun) and not first.does == Soldier.Does.AIMS)
	_before_me()
	_point()
	said.clear()
	goes(14.0, listens)
	check("aiming at them is a bad joke: %s" % str(said.keys()), said.keys().any(func(line: String) -> bool: return line in PoliceTalk.JOKES) and not said.keys().any(func(line: String) -> bool: return line in PoliceTalk.DROP_IT) and not alife.is_hostile(first, game.survivor) and first.does != Soldier.Does.AIMS)
	_point(false)
	Careers.chosen = "office"
	for how: String in ["talks", "silent"]:
		_before_me()
		orders = alife.gun_orders
		alife.stops.found_at = -INF
		_in_hand("shotgun")
		var talk: Conversation = null
		for i in 400:
			game.survivor.world_x = first.x - 80.0
			goes(STEP * 3.0)
			await get_tree().process_frame
			talk = Conversation.current(game)
			if talk:
				break
		check("anybody else has to explain it", talk != null and [first, second, third].any(orders.asks))
		if talk and how == "talks":
			first.talks_out_of_gun()
		if talk:
			talk.close()
		for i in 60:
			goes(STEP * 3.0)
			await get_tree().process_frame
			var one: Array = [first, second, third].filter(func(officer: Officer) -> bool: return officer.orders_me_down())
			if how == "silent" and one:
				check("they want me on the ground for it, and wait for my answer", not alife.stops.has_me())
				one[0].gets_me_down()
				Conversation.current(game).close()
		if how == "talks":
			check("and gets away with it", not alife.stops.has_me() and not alife.is_hostile(first, game.survivor) and first.does != Soldier.Does.AIMS)
		else:
			check("or ends up on the ground", alife.stops.has_me())
	var by_me := func() -> Officer: return alife.person(alife.stops.scenes.keys()[0]) if alife.stops.scenes else first
	var found := false
	for i in 900:
		goes(STEP * 3.0)
		await get_tree().process_frame
		var talk := Conversation.current(game)
		if talk and alife.stops.finds_weapon(by_me.call()):
			found = true
			check("where they find it: %s" % alife.stops.found_word(), alife.stops.found_word() == "shotgun")
			by_me.call().gives_up_find()
			talk.close()
			break
		elif talk:
			talk.close()
	check("I can give it up", found and not game.inventory.has("shotgun") and not alife.stops.finds_weapon(by_me.call()))
	Careers.chosen = was
	alife.stops.me_at = -INF
	alife.stops._breaks_off(first.id_of()) if alife.stops.has_me() else null
	_in_hand("")


## Whom they have taken in sends nobody away, stays in there and is not easily upset. In their own home they would.
func _calm() -> void:
	_set_up()
	for officer: Officer in [first, second, third]:
		officer.enter(_hall(), 300.0)
	var stands_by := func(who: Civilian, place: String, seconds: float) -> Array:
		game.resume(place, who.x + 120.0)
		var said := []
		var left := [false]
		live(seconds, func() -> bool:
			who.mind.senses.notice("player", place, game.survivor.world_x)
			left[0] = left[0] or Building.home_of(Building.short(who.place)) != Building.home_of(Building.short(place))
			if who.says and not who.says in said:
				said.append(who.says)
			return false)
		return [said, left[0]]
	var angry := func(who: Civilian) -> bool: return who.mind.opinions.of("player") <= Opinions.DISLIKES or alife.band_of(who).wants in [Band.Wants.FIGHT, Band.Wants.FLEE]
	var is_out := func(said: Array) -> bool: return said.any(func(line: String) -> bool: return line.begins_with("This is our home") or line.begins_with("I said out") or line.begins_with("Last time") or "Too many" in line)
	var guest := _person(Building.short(post), 620.0, {temper = 0.9, brave = 0.8})
	alife.custody.settle(guest, false)
	var band := alife.band_of(guest)
	var there: Array = stands_by.call(guest, post, 40.0)
	check("a guest of the police tells nobody to leave, and stays: %s" % [there], not is_out.call(there[0]) and not there[1] and not angry.call(guest))
	for i in 3: # as in games from before
		guest.mind.opinions.remember("intrudes", "player")
	band._warned = 5
	there = stands_by.call(guest, post, 20.0)
	check("and one who was angry about that calms down: %s" % [there], not is_out.call(there[0]) and not there[1] and not angry.call(guest) and guest.mind.opinions.sum_of("player", "intrudes") == 0.0)
	alife.noise(_hall(), 700.0, 1.0, null)
	band.want(Band.Wants.REST)
	there = stands_by.call(guest, post, 20.0)
	check("they do not go out to see what that was", not there[1])
	var ways := {}
	for i in 60:
		guest.data.temper = randf()
		ways[Gunpoint.Way.keys()[alife.gunpoint.choose(guest)]] = true
	check("nobody of them yells at a gun: %s" % [ways.keys()], not ways.has("YELLS") and not ways.has("DRAWS"))
	guest.mind.opinions.remember("shot", "player")
	guest.mind.opinions.remember("shot", "player")
	check("but whoever shoots at them is an enemy", band._is_foe(guest, game.survivor))
	_clear_all()
	var home := Building.place("apt_2404")
	var host := _person("apt_2404", 700.0, {home = "apt_2404", temper = 0.9})
	there = stands_by.call(host, home, 40.0)
	check("at home they still do: %s" % [there[0]], is_out.call(there[0]))
	# With the soldiers it is the same without a rule of its own, because the camp is nobody's home.
	_clear_all()
	var camp := Building.place("hall_24_south")
	var saved := _person("hall_24_south", 700.0, {home = "apt_2404", temper = 0.9})
	squad.task = Squad.Task.CAMP
	squad.rescue.with[saved.id_of()] = {sampled = true, result_at = INF, clean = false}
	check("the soldiers look after them", squad.rescue.keeps(saved))
	there = stands_by.call(saved, camp, 40.0)
	check("whom the soldiers have rescued tells nobody to leave either: %s" % [there], not is_out.call(there[0]) and not angry.call(saved))
	squad.rescue.with.clear()


## A hall of theirs stays dark although the generator runs: from the box back to the main electrical room, step by step.
func _chain() -> void:
	_set_up()
	var duty := first.living() as Duty
	var number := Police.FLOOR
	_engine(true)
	duty.knows_engine("runs")
	game.mains.break_at_once(MainPower.cabinet_for(number))
	game.building.live[number] = false
	duty.dark.clear()
	var hall: String = duty.halls()[0]
	first.enter(hall, 500.0)
	duty._look_at_floor()
	check("dark, and nobody blames the generator yet (%s)" % [duty.dark.get(hall)], duty.dark[hall].why == "dark" and duty.engine == "runs")
	var secure := Deeds.of("secure") as DeedsOfPolice.Secure
	var box := game.dangers.box_for(hall)
	secure._look(duty, first, box)
	check("nothing arrives at the box (%s)" % [duty.dark.get(hall)], duty.dark[hall].why == "dead")
	duty.done_at.erase("engine")
	duty._mind_engine(hall)
	check("so they look at the generator again", duty.engine == "" and duty.is_engine_down())
	duty.knows_engine("runs")
	check("it runs, so back to the box", duty.dark[hall].why == "dark")
	secure._look(duty, first, box)
	check("then only the main room is left (%s)" % [duty.dark.get(hall)], duty.dark[hall].why == "mains")
	duty._mind_engine(hall)
	check("and the generator is left alone", duty.engine == "runs")
	var next := Deeds.of("mend_mains").plan(duty, first)
	check("up there they want to go: %s" % [next], next.get("place", "") == MainPower.path())
	Deeds.of("mend_mains").at_once(duty, first, next)
	check("repaired, and they look at the hall again", game.mains.broken().is_empty() and duty.dark[hall].why == "dark" and Deeds.of("mend_mains").plan(duty, first).is_empty())
	_engine(false)


## A knife in the hand: told to drop it, and shot only when they go for somebody with it.
func _blades() -> void:
	for drops: bool in [true, false]:
		var one := _meets()
		var stops := alife.stops
		stops.kills = 1.0 # not even then, when they did what they were told
		one.memory.stopped = game.traces.now() # so that only the knife is a reason
		one.gets("kitchen_knife")
		goes(1.0, func() -> bool: alife.social.talking.clear(); return false)
		one.in_hand = "kitchen_knife"
		one.data.temper = 0.5
		var said := {}
		stops._minds_blades()
		check("they are told to drop it (%s, %s)" % [first.says, second.says], stops.blades.has(one.id_of()) and first.says in StopTalk.DROP_BLADE or second.says in StopTalk.DROP_BLADE)
		if not stops.blades.has(one.id_of()):
			continue
		stops.blades[one.id_of()].drops = drops
		one.in_hand = "kitchen_knife"
		if drops:
			stops._minds_blades()
			said[one.says] = true
			goes(20.0, func() -> bool: said[one.says] = true; return false)
			check("dropped, and alive: %s" % [said.keys()], one.is_out() and not one.has_blade() and said.keys().any(func(line: String) -> bool: return line in StopTalk.DROPS_BLADE))
			continue
		for i in 8:
			one.in_hand = "kitchen_knife"
			stops._minds_blades()
		check("nobody is shot for only holding one", not alife.is_hostile(first, one))
		alife.band_of(one).turns_on(first)
		one.in_hand = "kitchen_knife"
		one.start(Soldier.Does.AIMS)
		var fights := one.is_in_fight()
		for i in 3:
			stops._minds_blades()
		check("but for going at somebody (%s)" % fights, alife.is_hostile(first, one))
		alife.lose(one, first)
		check("and he says why: %s" % DeathTalk.tells(game, first, first.mind.deaths.of(one.id_of())), first.mind.deaths.of(one.id_of()).why == "knife")


## Every way to die, and what each of those who were there says about it afterwards.
func _causes() -> void:
	var shooters := {"mimic": mimic, "convert": null, "shot": game.survivor, "police": second, "executed": squad._all[0], "stabbed": null, "axe": null, "bled": null, "hunger": null, "thirst": null, "shock": null, "gas": null, "fell": null, "unknown": null}
	for cause: String in shooters:
		_set_up()
		var hall := Building.place("hall_21_south")
		var other := _person("hall_21_south", 400.0)
		var knifer := _person("hall_21_south", 560.0)
		var one := _person("hall_21_south", 600.0)
		var late := _person("hall_20_south", 600.0)
		var by: Object = {"convert": game.converts.make(21), "stabbed": knifer, "axe": knifer, "police": second}.get(cause, shooters[cause])
		first.enter(hall, 700.0)
		second.enter(hall, 760.0)
		game.mimic.place = hall if by == mimic else ""
		if by == mimic:
			mimic.x = 640.0
		elif by is Convert:
			by.enter(hall, 640.0)
		elif by == squad._all[0]:
			by.enter(hall, 760.0)
		for who: Folk in [first, second, other, knifer]:
			who.mind.deaths.all.clear()
			who.mind.untold.clear()
			if by and by != who:
				who.mind.senses.notice(Alife.id_of(by), hall, Alife.x_of(by), "saw")
				who.mind.senses._of(Alife.id_of(by)).has_it = true
		if cause == "hunger":
			one.needs.levels.food = 0.0
		elif cause == "thirst":
			one.needs.levels.water = 0.0
		elif cause == "bled":
			one.needs.levels.blood = 0.0
		elif cause != "unknown":
			game.event_log.hurt(one, "shot" if cause in ["police", "executed"] else cause, by)
		if cause == "police":
			alife.shoots_for(one, "gun", second)
		game.sightings.waiting.clear()
		alife.lose(one, by)
		var id := one.id_of()
		late.mind.deaths.found(one, hall)
		print("   %s" % cause)
		var by_person: bool = by != null and not by is Mimic and not by is Convert
		var all := []
		for who: Folk in [first, second, other, late]:
			var it := who.mind.deaths.of(id)
			if it.is_empty():
				check("%s knows of it" % who.called, false)
				continue
			var lines := [DeathTalk.tells(game, who, it), DeathTalk.was_it(game, who, it), who.mind.untold.back().get("death", {}).get("how", "") if who.mind.untold else ""]
			print("      %s: %s | %s" % [who.called, lines[0], lines[1]])
			all.append_array(lines)
			if by_person and who != late:
				check("%s says who it was" % who.called, it.by == Alife.id_of(by) and lines[1].begins_with("No."))
		if cause in ["shot", "police", "executed", "stabbed", "axe", "hunger", "thirst", "shock", "fell"]:
			check("nobody blames the Mimic for that", not all.any(func(line: String) -> bool: return "that thing" in line.to_lower() or "Yes." in line))
		if cause in ["mimic", "convert"]:
			check("and they do for this", all[1].begins_with("Yes.") or by is Convert and "belongs to it" in all[1])
		for it: Dictionary in game.sightings.waiting:
			var line := game.sightings._words(Sightings.LINES.police[it.what], it, it.by)
			print("      radio, %s: %s" % [it.by.called, line])
			check("the radio, too", not by_person or not "thing" in line.to_lower() and not "it killed" in line.to_lower())
		if other.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "death"):
			var it: Dictionary = other.mind.untold.filter(func(news: Dictionary) -> bool: return news.what == "death")[0]
			print("      board: %s | intercom: %s" % [BoardTalk.message(game.board, other, it)[1], game.sightings._words(Sightings.LINES.rooms.death, it, other)])
		var far := KnownDeaths.new(game, late)
		far.hears(other.mind.deaths.of(id))
		print("      told: %s" % DeathTalk.tells(game, late, far.of(id)))
		var kept := KnownDeaths.new(game, first)
		kept.from_save(first.mind.deaths.to_save())
		check("kept in a saved game", kept.of(id) == first.mind.deaths.of(id))
	_shooter_and_wound()


## Shot first and dead of it later: whoever fired knows that. And the news is no news to a survivor who stood there.
func _shooter_and_wound() -> void:
	_set_up()
	var hall := Building.place("hall_21_south")
	var one := _person("hall_21_south", 600.0)
	first.enter(hall, 700.0)
	second.enter(hall, 760.0)
	game.event_log.hurt(one, "shot", first)
	alife.was_hurt(one, first)
	one.needs.levels.blood = 0.0
	alife.lose(one, null)
	var it := first.mind.deaths.of(one.id_of())
	check("it is his, also when they bled first: %s" % DeathTalk.tells(game, first, it), it.how == "did" and it.cause == "shot")
	var why := Openers._deaths(game, first, true).filter(func(reason: Dictionary) -> bool: return reason.about.who == one.id_of())
	check("he comes with that news", why.size() == 1)
	var says: Dictionary = Openers._node(game, first, why[0])
	print("      %s %s" % [says.says, says.answers.map(func(answer: Dictionary) -> String: return answer.say + " / " + answer.get("police", ""))])
	check("in his own words", says.says.begins_with("I shot"))
	alife.seen_dying[one.id_of()] = true
	check("but not to somebody who stood there", Openers._deaths(game, first, true).filter(func(reason: Dictionary) -> bool: return reason.about.who == one.id_of()).is_empty())
	first.enter(Building.place("hall_21_south"), 700.0)
	var asked := DeathTalk.to_ask(game, first)
	check("who can still ask: %s" % DeathTalk.question(game, asked), asked.who == one.id_of())
