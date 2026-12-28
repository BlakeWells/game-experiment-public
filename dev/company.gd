extends "res://dev/social.gd"
## Development only: people who are lonely, become friends and live together, pick locks, beg, stay in, and argue over a place
## with food. See Company, Quarrels, Living and DeedsOfPeople. After `--`: a part to run only that, or a folder for pictures.

const COMPANY := ["dealt", "lonely", "visits", "knocks", "asks", "together", "helps", "brings", "parts", "target", "locks", "pleads", "stockpile", "despair", "quarrel", "shares", "boils", "words", "kept", "night", "stops", "asks_me", "no_answer", "passes", "called", "crowd", "at_post", "calls_over", "reasons", "overhears", "regards", "says_hi", "warns", "told_once", "officer", "face", "floor", "cornered"]

const WITH_ME := ["asks_me", "no_answer", "passes", "called", "crowd", "at_post", "calls_over", "reasons", "overhears", "regards", "says_hi", "warns", "told_once", "officer"]


func _ready() -> void:
	SaveGame.file = "user://company_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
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
	for part: String in COMPANY:
		if what == "" or what == part:
			await _fresh()
			alife.looted.clear()
			alife.company.asked.clear()
			alife.quarrels.from_save({})
			alife.greetings.from_save({})
			game.water_works = true
			game.clock.day = 1
			game.clock.hour = 10.0
			if Conversation.current(game):
				Conversation.current(game).close()
				await wait(0.1)
			if not part in WITH_ME: # in the others nobody has anything to say to me
				alife.greetings._me_next = INF
			await call("_" + part)
	if what and not what in COMPANY:
		await _fresh()
		await _shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## The words go on as well.
func live(seconds: float, until := Callable(), it_lives := false) -> float:
	return super(seconds, func() -> bool:
		game.speech._go_on(STEP)
		return until.is_valid() and until.call(), it_lives)


func friends(one: Civilian, other: Civilian) -> void:
	for pair: Array in [[one, other], [other, one]]:
		pair[0].mind.opinions.remember("deep", pair[1].id_of())
		pair[0].mind.opinions.remember("kind", pair[1].id_of())


func see_each_other(all: Array) -> void:
	for one: Civilian in all:
		one.set_light(true)
		for other: Civilian in all:
			if one != other:
				one.mind.senses.be_told(other.id_of(), other.place, other.x)
				one.mind.senses._of(other.id_of()).has_it = true


func _dealt() -> void:
	var ways := {}
	var picks := 0
	var all := 0
	var right := true
	var before := Flats.seed_now
	for i in 80:
		Flats.seed_now = 5000 + i
		for one: Dictionary in Civilians.roll():
			ways[one.does] = ways.get(one.does, 0) + 1
			all += 1
			picks += int(one.get("picks", false))
			right = right and (not one.get("picks", false) or one.pack.has("lockpick") and not one.does in ["begs", "hoards"]) and (one.career != "gamer" or one.does == "hoards")
	Flats.seed_now = before
	check("some beg, some stay in: %s" % ways, ways.get("begs", 0) > all * 0.04 and ways.get("hoards", 0) > all * 0.04)
	check("some pick locks and have what it takes (%d of %d), and the gamer never goes out" % [picks, all], picks > all * 0.15 and picks < all * 0.5 and right)


func _lonely() -> void:
	var one := one_who("settles", HOME, 900.0)
	check("everybody begins half way", one.anxiety == 0.5)
	one.does = Soldier.Does.STANDS
	one.pass_time(18.0)
	check("a day without a word makes it worse (%.2f)" % one.anxiety, one.anxiety > 0.7)
	var other := one_who("settles", HOME, 960.0, {}, "apt_2408")
	alife.company.talked(one, other, "deep")
	check("a talk helps both (%.2f, %.2f)" % [one.anxiety, other.anxiety], one.anxiety < 0.5 and other.anxiety < 0.3)
	one.anxiety = 1.0
	one.needs.levels.sanity = 0.8 # the dark took of it as well
	var sane: float = one.needs.levels.sanity
	alife.company.pass_time(one, 5.0)
	check("at the worst it wears down the mind", one.needs.levels.sanity < sane - 0.05)
	alife.tells_survivor(one)
	check("I count as somebody too", one.anxiety < 1.0)


func _visits() -> void:
	var one := one_who("settles", HALL, 500.0)
	var other := one_who("settles", "apt_2408", 700.0, {temper = 0.0}, "apt_2408")
	one.memory.homes = {other.id_of(): "apt_2408"}
	one.mind.opinions.remember("deep", other.id_of())
	one.anxiety = 0.9
	other.start(Soldier.Does.STANDS)
	alife.band_of(other).want(Band.Wants.REST)
	alife.band_of(other)._until = 900.0
	var job := Deeds.of("visit").plan(one.living(), one)
	check("whoever is lonely goes to the door of somebody they know", job.get("room", "") == "apt_2408" and job.get("whom", "") == other.id_of())
	check("and they talk through it (%.2f)" % one.anxiety, do(one, "visit", 90.0) and one.anxiety < 0.85 and other.talked_at > 0.0)
	one.anxiety = 0.1
	check("nobody does that who is fine", Deeds.of("visit").plan(one.living(), one).is_empty())
	one.anxiety = 0.9
	other.place = ""
	one.living().done_at.clear()
	do(one, "visit", 90.0)
	check("nobody tells them when there is nobody any more (%s)" % one.says, one.anxiety > 0.85)


func _knocks() -> void:
	var mine := game.APARTMENT
	game.resume(mine, 600.0)
	await wait(0.2)
	var room := Building.short(game.shown_place())
	var one := one_who("settles", Building.ROOMS[room][1], Building.ROOMS[room][2] - 60.0)
	one.anxiety = 0.9
	one.living().job = {deed = "visit", place = one.place, x = Building.ROOMS[room][2] - 40.0, worth = 1.0, room = room, there = true}
	one.living().band.want(Band.Wants.DO, [one.place, one.x])
	live(5.0)
	check("a lonely neighbor knocks at my door too", game.level.get_children().any(func(node: Node) -> bool: return node is DoorVoice))
	var words := Dialogue.new(CivilianTalk.LONELY, one)
	check("and there is something to say", words != null)
	one.hear_out()
	live(1.0)
	check("a few words from me are enough", one.living().job.get("deed", "") != "visit" and one.anxiety < 0.7 and one.mind.opinions.of("player") > 5.0)
	await _fresh()


func _asks() -> void:
	var one := one_who("settles", HALL, 600.0, {temper = 0.0})
	var other := one_who("wanders", HALL, 680.0, {temper = 0.0}, "apt_2408")
	one.anxiety = 1.0
	other.anxiety = 1.0
	check("strangers do not move in together", not alife.company.could_join(one, other))
	friends(one, other)
	var lines := []
	for i in 20:
		if alife.band_of(one) == alife.band_of(other):
			break
		alife.company.asked.clear()
		lines = alife.company.bring_up(one, other)
	print("      ", lines.map(func(it: Array) -> String: return it[1]))
	check("friends may", alife.band_of(one) == alife.band_of(other) and alife.bands.size() == 1)
	var robber := one_who("robs", HALL, 760.0, {}, "")
	friends(one, robber)
	check("not with a robber", not alife.company.could_join(one, robber))
	var third := one_who("settles", HALL, 700.0, {}, "apt_2404")
	var fourth := one_who("settles", HALL, 740.0, {}, "apt_2406")
	friends(one, third)
	friends(one, fourth)
	check("a third one may come", alife.company.could_join(one, third))
	alife.company.join(one, third)
	check("three are enough", not alife.company.could_join(one, fourth) and Company.size_of(alife.band_of(one)) == 3)


func _together() -> void:
	var one := one_who("settles", HALL, 600.0, {pack = ["beans", "water"]})
	var other := one_who("settles", HALL, 680.0, {pack = [], careful = 0.1}, "apt_2408")
	friends(one, other)
	see_each_other([one, other])
	var band := alife.company.join(one, other)
	check("one home, for both", band.home in [HOME, "apt_2408"] and band.members.size() == 2)
	check("they want food for two", band.living.enough >= 2)
	one.needs.levels.food = 0.9
	other.needs.levels.food = 0.4
	band.living.share_out()
	check("who is hungry gets some from who has it", other.kit.rations == 1 and one.kit.rations == 0)
	band.home = HOME
	band.living.to_bring.clear()
	band.want(Band.Wants.REST, [Building.place(HOME), 0.0])
	band._until = 900.0
	var count := {steps = 0, apart = 0} # a function of its own only gets a copy of a number
	live(90.0, func() -> bool:
		count.steps += 1
		count.apart += int(one.place != other.place)
		return one.place == Building.place(HOME) and other.place == Building.place(HOME))
	check("they go home together", one.place == Building.place(HOME) and other.place == one.place and count.apart < count.steps * 0.4)
	band.living.job = {deed = "look_around", place = Building.place("hall_24_east"), x = 500.0, worth = 1.0, left = 3, looks = 6.0}
	band.want(Band.Wants.DO, [band.living.job.place, 500.0])
	count = {steps = 0, apart = 0}
	live(100.0, func() -> bool:
		count.steps += 1
		count.apart += int(one.place != other.place or absf(one.x - other.x) > 420.0)
		return band.living.job.get("deed", "") != "look_around")
	check("and go out together (apart %d%% of the time)" % (100 * count.apart / maxi(1, count.steps)), count.steps > 100 and count.apart < count.steps * 0.35)


func _helps() -> void:
	var one := one_who("settles", "apt_2408", 700.0)
	var other := one_who("settles", "apt_2408", 760.0, {}, "apt_2404")
	friends(one, other)
	see_each_other([one, other])
	var band := alife.company.join(one, other)
	band.home = HOME
	band.living._ate = true
	band.living.to_bring.clear()
	band.living.enough = 12
	alife.social._next[one.id_of() + " " + other.id_of()] = INF # no talk now
	alife._talked[one.id_of() + " " + other.id_of()] = INF
	band.living.job = {deed = "search", place = one.place, x = 700.0, worth = 1.0, there = true}
	band.want(Band.Wants.DO, [one.place, 700.0])
	var both := [false]
	live(25.0, func() -> bool:
		both[0] = both[0] or one.pose in ["search", "low"] and other.pose in ["search", "low"] and absf(one.x - other.x) > 20.0
		return band.living.job.get("deed", "") != "search")
	check("two go through a flat at once, each at another drawer", both[0])


func _brings() -> void:
	var one := one_who("settles", HOME, 700.0, {brave = 0.9})
	var other := one_who("settles", "apt_2408", 760.0, {pack = ["beans", "beans", "beans", "water", "water"], brave = 0.2}, "apt_2408")
	other.living()._ate = true
	one.living()._ate = true
	do(other, "store")
	var put_by: int = other.living().stored(Civilian.FOOD)
	other.memory.met = true
	other.mind.opinions.remember("fed", "player")
	friends(one, other)
	other.enter(one.place, 760.0)
	one.living().band.home = ""
	other.living().must_go = true
	one.living().band.home = HOME
	one.pack = ["noodles", "noodles", "noodles", "noodles"]
	one.counts()
	see_each_other([one, other])
	var notes := game.left_notes.all.size()
	var band := alife.company.join(one, other)
	check("they live where there is more (%s), and know what is still in the other flat" % band.home, band.home == HOME and band.living.to_bring.size() == 1 and put_by == 2)
	check("they fetch it", do(band.leader(), "bring", 120.0) and band.living.to_bring.is_empty() and band.living.meals() == 7)
	check("and leave me a note where they live now", game.left_notes.all.size() == notes + 1)


func _parts() -> void:
	var one := one_who("settles", HOME, 700.0)
	var other := one_who("settles", HOME, 760.0, {}, "apt_2408")
	friends(one, other)
	var band := alife.company.join(one, other)
	other = band.members[1]
	one = band.members[0]
	for i in 4:
		one.mind.opinions.remember("insult", other.id_of())
		other.mind.opinions.remember("insult", one.id_of())
	alife.company.mind_groups()
	check("whoever has had enough goes", alife.band_of(one) != alife.band_of(other) and alife.bands.size() == 2 and band.living.enough >= 1)
	_clear_all()
	one = one_who("settles", HOME, 700.0)
	other = one_who("settles", HOME, 760.0, {}, "apt_2408")
	friends(one, other)
	band = alife.company.join(one, other)
	alife.lose(band.members[0], null)
	live(3.0)
	check("when one dies the other one lives on", band.is_alive() and band.leader() != null and Company.size_of(band) == 1)


func _target() -> void:
	var one := one_who("settles", HALL, 700.0, {careful = 0.0})
	var other := one_who("settles", HALL, 760.0, {careful = 0.0}, "apt_2408")
	var walked := func() -> int:
		var steps := 0.0
		for who: Civilian in alife.band_of(one).members:
			var before := who._way
			for k in 100:
				who.go(who.x + 50.0, Person.WALKS, STEP)
			steps += who._way - before
		return int(steps / 40.0)
	var alone: int = walked.call()
	friends(one, other)
	alife.company.join(one, other)
	var both: int = walked.call()
	check("two make twice the noise on the way (%d steps, %d)" % [alone, both], both > alone * 1.7)


func _locks() -> void:
	var one := one_who("settles", Building.ROOMS["apt_2404"][1], Building.ROOMS["apt_2404"][2] - 200.0, {picks = true, pack = ["lockpick"]})
	var life := one.living()
	life._ate = true
	life.enough = 3
	var room := ""
	for other: String in Building.ROOMS:
		if life.lock_of(other) and Building.place(Building.ROOMS[other][1]) == one.place:
			room = other
			break
	if room == "":
		for other: String in Building.ROOMS:
			if life.lock_of(other) and absi(game.building.floor_of(Building.place(other)) - 24) <= 1:
				room = other
				one.enter(Building.place(Building.ROOMS[other][1]), Building.ROOMS[other][2] - 150.0)
				break
	check("there is a locked flat (%s)" % room, room != "")
	if room == "":
		return
	life.job = {deed = "search", place = Building.place(room), x = 500.0, worth = 1.0}
	life.band.want(Band.Wants.DO, [life.job.place, 500.0])
	live(60.0, func() -> bool: return one.place == Building.place(room))
	check("they pick the lock and walk in, without a kick", one.place == Building.place(room) and life.kicked_at == -INF)
	check("which costs a pick and leaves the door open, not broken", not "lockpick" in one.pack and not game.is_locked(room) and game.building.doors[Building.place(room)] > 0)
	var poor := one_who("begs", HALL, 700.0, {}, "apt_2408")
	check("whoever begs gets through none", not poor.living().may_kick("apt_2404") and not poor.living().may_pick("apt_2404"))
	one.pack = ["lockpick", "matches"]
	check("and nobody gives away their last pick", one.thing_to_give() == "matches")


func _pleads() -> void:
	var gave := 0
	var refused := 0
	for i in 14:
		_clear_all()
		game.clock.day = 1
		var poor := one_who("begs", HALL, 700.0, {}, "apt_2408")
		var rich := one_who("settles", HALL, 560.0, {pack = ["beans", "beans", "beans"], temper = 0.3})
		see_each_other([poor, rich])
		alife.band_of(rich).want(Band.Wants.REST)
		alife.band_of(rich)._until = 900.0
		if i == 0:
			check("they go up to whoever they see", Deeds.of("plead").plan(poor.living(), poor).get("who", "") == rich.id_of())
		(Deeds.of("plead") as DeedsOfPeople.Plead)._answers(poor.living(), poor, rich, "food")
		gave += int(poor.kit.rations > 0)
		refused += int(poor.mind.opinions.of(rich.id_of()) < 0.0)
	check("some give (%d), some do not (%d), and that is remembered" % [gave, refused], gave > 2 and refused > 1)
	_clear_all()
	var one := one_who("begs", HALL, 740.0, {}, "apt_2408")
	one.facing = -1.0
	check("they see me", looks_at_me(one))
	one.living().job = Deeds.of("plead").plan(one.living(), one)
	check("and ask me as well", one.living().job.get("who", "") == "player")
	one.living().job.deed = "plead"
	one.living().band.want(Band.Wants.DO, [one.living().job.place, one.living().job.x])
	live(8.0, func() -> bool: return one.living().job.has("asked"))
	game.inventory.take([Item.new("beans")], 0)
	one.take_food()
	live(1.0)
	check("a tin from me ends it", one.kit.rations == 1 and one.living().job.get("deed", "") != "plead")


func _stockpile() -> void:
	var about := Civilians._entry(Residents.all().filter(func(who: Dictionary) -> bool: return who.get("wears", "") != "")[0].merged({home = HOME}), RandomNumberGenerator.new())
	about.does = "hoards"
	about.picks = false
	about.faction = "survivors"
	var one := alife.add(about) as Civilian
	alife._comes(one)
	var life := one.living()
	life.choose()
	check("the stockpile is really there: %d meals, %d bottles" % [life.stored(Civilian.FOOD), life.stored(["water"])], life.stored(Civilian.FOOD) >= 4)
	one.pack.clear()
	one.counts()
	var out := [false]
	live(240.0, func() -> bool:
		out[0] = out[0] or one.place != Building.place(HOME)
		return out[0])
	check("they do not go out for more", not out[0])


func _despair() -> void:
	var one := one_who("settles", HOME, 900.0, {temper = 0.5, brave = 0.5})
	var life := one.living()
	game.clock.day = 1
	game.clock.hour = 7.0
	var first := life.desperation()
	var calm := Quarrels.anger_of(one, one_who("settles", HOME, 960.0, {}, "apt_2408"))
	game.clock.day = 4
	check("the longer it goes on the more desperate they are (%.2f, %.2f)" % [first, life.desperation()], first < 0.05 and life.desperation() > 0.5)
	check("and the sooner they shout", Quarrels.anger_of(one, alife.people[1]) > calm + 0.1)


func _argue(home: bool, temper: float) -> Array:
	_clear_all()
	game.clock.day = 1
	var room := HOME if home else "apt_2408"
	var one := one_who("settles", room, 700.0, {temper = temper, brave = 0.8})
	var other := one_who("settles", room, 800.0, {temper = 0.0, brave = 0.2}, "apt_2404")
	for who: Civilian in [one, other]:
		who.living()._ate = true
		if who == other or not home:
			who.living().job = {deed = "search", place = who.place, x = who.x, worth = 1.0, there = true}
			who.living().band.want(Band.Wants.DO, [who.place, who.x])
	see_each_other([one, other])
	return [one, other]


func _quarrel() -> void:
	seed(3)
	var two := _argue(false, 1.0)
	two[0].needs.levels.food = 0.2
	var before: int = game.speech.log.size() if "log" in game.speech else 0
	alife.quarrels.looks(two[0])
	check("two at the same cupboards", alife.quarrels.going.size() == 1)
	live(40.0, func() -> bool: return alife.quarrels.going.is_empty())
	check("it ends (%s / %s)" % [two[0].says, two[1].says], alife.quarrels.going.is_empty())
	check("the weaker one is driven off and minds it (%d)" % two[1].mind.opinions.of(two[0].id_of()), two[1].mind.opinions.of(two[0].id_of()) < 0.0 and two[1].mind.keep_out.bars(Building.place("apt_2408")))
	live(30.0, func() -> bool: return two[1].place != Building.place("apt_2408"))
	check("and leaves", two[1].place != Building.place("apt_2408"))
	check("the other one goes on searching", two[0].place == Building.place("apt_2408") or two[0].kit.rations > 0)
	check("not twice in a row", alife.quarrels._last.size() == 1 and before >= 0)
	two = _argue(true, 0.0)
	alife.quarrels.from_save({})
	alife.quarrels.looks(two[0])
	check("nobody lets a stranger search their home", alife.quarrels.going.size() == 1 and alife.quarrels.going[0].home)
	two = _argue(false, 1.0)
	alife.quarrels.from_save({})
	friends(two[0], two[1])
	alife.quarrels.looks(two[0])
	check("friends do not argue about it", alife.quarrels.going.is_empty())


func _shares() -> void:
	var calm := 0
	for i in 20:
		var two := _argue(false, 0.0)
		alife.quarrels.from_save({})
		alife.quarrels.looks(two[0])
		calm += int(alife.quarrels.going.is_empty() and two[1].mind.opinions.of(two[0].id_of()) > 0.0)
	check("the calm ones often share it (%d of 20)" % calm, calm > 8 and calm < 20)


func _boils() -> void:
	var angry := 0
	for i in 40:
		var two := _argue(false, 1.0)
		two[1].data.temper = 1.0
		two[1].data.brave = 0.8
		two[1].mind.brave = 0.8
		alife.quarrels._ends({one = two[0], other = two[1], home = false, anger = 1.0})
		angry += int(two.any(func(who: Civilian) -> bool: return who.mind.opinions.all.any(func(it: Dictionary) -> bool: return it.what == "insult")))
	check("two who are just as strong do not always give way (%d of 40)" % angry, angry > 5 and angry < 35)


func _words() -> void:
	var one := one_who("begs", HOME, 700.0)
	var other := one_who("settles", HOME, 760.0, {}, "apt_2408")
	check("alone they say so (%s)" % one.words().company, one.words().company.begins_with("Alone"))
	friends(one, other)
	alife.company.join(one, other)
	check("together too (%s)" % one.words().company, one.words().company.begins_with("No."))
	var told := Behavior.of(game, one)
	print("      ", told.rows)
	check("the console says who they live with and how lonely they are", told.rows.any(func(row: Array) -> bool: return row[0] == "Lives with" and row[1] == other.called) and told.rows.any(func(row: Array) -> bool: return row[0] == "Anxiety"))
	check("beggars follow whoever can get food", alife.band_of(one).living.way == "settles" and alife.band_of(one).leader() == other)


func _kept() -> void:
	var entries := []
	for i in 2:
		var about := Civilians._entry(Residents.all().filter(func(who: Dictionary) -> bool: return who.get("wears", "") != "")[i].merged({home = ["apt_2404", HOME][i]}), RandomNumberGenerator.new())
		about.does = "settles"
		about.faction = "survivors"
		entries.append(alife.add(about))
		alife._comes(entries[i])
	friends(entries[0], entries[1])
	var band := alife.company.join(entries[0], entries[1])
	band.home = HOME
	entries[0].anxiety = 0.21
	var first := band.members[0].id_of()
	var kept: Dictionary = str_to_var(var_to_str(alife.to_save()))
	_clear_all()
	SaveGame.pending = {alife = kept}
	for about: Dictionary in Civilians.for_this_game(game):
		alife.add(about)
	alife.from_save(kept)
	SaveGame.pending = {}
	var again := alife.bands.filter(func(each: Band) -> bool: return each.is_alive())
	check("a saved game knows who lives together, where, and who leads", again.size() == 1 and again[0].members.size() == 2 and again[0].home == HOME and again[0].members[0].id_of() == first)
	check("and how lonely they were", (alife.people[0] as Civilian).anxiety == 0.21)


func _night() -> void:
	var one := one_who("settles", HOME, 700.0, {temper = 0.0})
	var other := one_who("settles", HOME, 760.0, {temper = 0.0}, "apt_2408")
	friends(one, other)
	alife.company.join(one, other)
	var before := Time.get_ticks_msec()
	alife.pass_hours(12.0)
	var took := Time.get_ticks_msec() - before
	check("while I sleep they stay together (%d ms)" % took, one.place == other.place and Company.size_of(alife.band_of(one)) == 2 and took < 2000)


func greets(one: Civilian, more := {}) -> Civilian:
	one.data.merge({careful = 0.0, temper = 0.0}.merged(more, true), true)
	one.anxiety = 0.9
	return one


## Two strangers see each other in a hall: one asks, the other stops, and they come together and talk.
func _stops() -> void:
	game.survivor.position.x = 100.0
	game.survivor.world_x = 100.0
	var one := greets(one_who("settles", HALL, 700.0))
	var other := greets(one_who("settles", HALL, 960.0, {}, "apt_2408"))
	see_each_other([one, other])
	var seen := [false, false]
	live(14.0, func() -> bool:
		seen[0] = seen[0] or alife.greetings.holds(one) and alife.greetings.holds(other)
		seen[1] = seen[1] or alife.social.partner(one) == other
		return seen[1])
	check("one asks and the other stops", seen[0])
	check("they walk up to each other and talk (%d px)" % absf(one.x - other.x), seen[1] and absf(one.x - other.x) < Alife.TALKS)
	alife.social.interrupt(one)
	game.speech._exchanges.clear()
	one.x = 700.0
	check("not again right away", not live_until_asked(6.0))


func live_until_asked(seconds: float) -> bool:
	var asked := [false]
	live(seconds, func() -> bool:
		asked[0] = not alife.greetings.going.is_empty()
		return asked[0])
	return asked[0]


func _asks_me() -> void:
	var one := greets(one_who("settles", HALL, 800.0))
	one.facing = -1.0
	see_each_other([one])
	one.mind.senses.be_told("player", one.place, 600.0)
	one.mind.senses._of("player").has_it = true
	check("whoever sees me stops and asks", live_until_asked(5.0) and alife.greetings.waits_for_me(one) and one.is_chatting())
	var why := alife.greetings.reason_of(one)
	check("for a reason (%s: %s)" % [why, one.says], why != "")
	check("no need to call them", game.hail.takes(one) and game.hail.step == Hail.Step.NOTHING)
	live(8.0, func() -> bool: return Conversation.current(game) != null)
	check("they come over and begin to talk by themselves (%d px)" % absf(one.x - 600.0), Conversation.current(game) != null and Conversation.current(game).with == one and absf(one.x - 600.0) < Person.REACH)
	var x := one.x
	live(2.0)
	check("and stand there", one.x == x and one.is_talking())
	check("they begin with something of their own: %s %s" % [game.speech.last, Conversation.current(game)._answers], why == "meet" and not Conversation.current(game)._answers.is_empty() and alife.greetings.told.has("meet:" + one.id_of()))
	Conversation.current(game).close()
	await wait(0.1)
	live(0.4)
	check("they stay for a moment", alife.greetings.stands_around(one) and one.is_chatting())
	check("and do not ask again right away", not live_until_asked(5.0))
	alife.greetings.from_save({})
	alife.greetings._me_next = INF
	one.memory.erase("greeted_me")
	alife.greetings.stops_a_moment(one)
	var stood := live(5.0, func() -> bool: return not alife.greetings.holds(one))
	check("only for a second or two (%.1f s), then they go on" % stood, stood >= 0.9 and stood <= 2.1)


## Nobody answers: they give up after a real minute, also at twice the speed, and nobody else comes until I am back.
func _no_answer() -> void:
	for fast: bool in [false, true]:
		alife.greetings.from_save({})
		var one := greets(one_who("settles", HALL, 700.0))
		one.facing = -1.0
		see_each_other([one])
		one.mind.senses.be_told("player", one.place, 600.0)
		one.mind.senses._of("player").has_it = true
		live(14.0, func() -> bool: return Conversation.current(game) != null)
		var talk := Conversation.current(game)
		check("they begin a talk", talk != null and talk.with == one and talk.is_theirs)
		if talk == null:
			return
		Engine.time_scale = 2.0 if fast else 1.0
		var step := 0.5 * Engine.time_scale
		for i in 110: # 55 real seconds
			talk._process(step)
		check("55 seconds are fine", not talk._leaving)
		var e := InputEventKey.new()
		e.physical_keycode = KEY_F9
		e.pressed = true
		talk._input(e)
		for i in 110:
			talk._process(step)
		check("a key says that I am there", not talk._leaving)
		for i in 12:
			talk._process(step)
		check("after a minute they go: %s" % game.speech.last, talk._leaving and Openers.leaves(one).has(game.speech.last))
		Engine.time_scale = 1.0
		await get_tree().process_frame
		check("and will come back to it", not alife.greetings.told.has("meet:" + one.id_of()))
		live(4.0)
		check("they are free again", not one.is_talking() and not alife.greetings.holds(one))
		alife.greetings._me_next = 0.0
		alife.greetings._next.clear()
		one.memory.erase("greeted_me")
		one.enter(one.place, 700.0) # they had gone about their business
		one.facing = -1.0
		one.mind.senses.be_told("player", one.place, 600.0)
		one.mind.senses._of("player").has_it = true
		check("nobody asks as long as I am away", not live_until_asked(6.0))
		game._input(e)
		one.enter(one.place, 700.0)
		one.facing = -1.0
		one.mind.senses.be_told("player", one.place, 600.0)
		one.mind.senses._of("player").has_it = true
		check("they do once I am back", live_until_asked(6.0))
		if Conversation.current(game):
			Conversation.current(game).close()
		away(one)
	var other := greets(one_who("settles", HALL, 640.0))
	other.use(game)
	var mine := Conversation.current(game)
	check("a talk that I began", mine != null and not mine.is_theirs)
	if mine:
		for i in 150:
			mine._process(0.5)
		check("never ends by itself", not mine._leaving)
		mine.close()


func _passes() -> void:
	var one := greets(one_who("settles", HALL, 800.0))
	one.facing = -1.0
	one.set_light(true)
	one.mind.senses.be_told("player", one.place, 600.0)
	one.mind.senses._of("player").has_it = true
	live_until_asked(5.0)
	one.x = 700.0
	var most := [0.0]
	game.survivor.direction = -1.0 # it does not move in here, so it is moved
	live(20.0, func() -> bool:
		game.survivor.velocity = -80.0
		game.survivor.world_x = maxf(60.0, game.survivor.world_x - 80.0 * STEP)
		game.survivor.position.x = game.survivor.world_x
		one.mind.senses.be_told("player", one.place, game.survivor.world_x)
		most[0] = maxf(most[0], 700.0 - one.x)
		return not alife.greetings.holds(one))
	game.survivor.direction = 0.0
	game.survivor.velocity = 0.0
	check("nobody goes after me when I walk on (%d px)" % most[0], most[0] < 120.0 and not alife.greetings.holds(one) and Conversation.current(game) == null)
	game.survivor.world_x = 600.0
	game.survivor.position.x = 600.0
	alife.greetings.from_save({})
	one.living().band.want(Band.Wants.HIDE)
	check("nobody asks who hides", not alife.greetings.is_free(one))
	one.living().band.want(Band.Wants.REST)
	var man := soldier(500.0)
	check("with a soldier there he does the talking", alife.greetings.is_player_busy())
	away(man)
	check("without him they may", not alife.greetings.is_player_busy())
	one.mind.opinions.remember("robbed", "player")
	check("nobody asks whom they dislike", not live_until_asked(4.0))


## Called from further off they come over.
func _called() -> void:
	var one := greets(one_who("settles", HALL, 760.0))
	see_each_other([one])
	one.mind.senses.be_told("player", one.place, 600.0)
	one.mind.senses._of("player").has_it = true
	alife.greetings._me_next = INF # they do not ask by themselves
	game.hail.takes(one)
	var x := one.x
	live(9.0, func() -> bool:
		game.hail.update(STEP)
		return Conversation.current(game) != null)
	check("whoever is called comes over (%d to %d)" % [x, one.x], Conversation.current(game) != null and one.x < x - 60.0 and game._goal == null)
	Conversation.current(game).close()
	await wait(0.1)
	one.mind.opinions.remember("robbed", "player")
	check("nobody comes to somebody they dislike", not one.comes_over())


## Others see the two talk: they stop where they are for a second or two and go on, and nobody else stops me for an hour.
func _crowd() -> void:
	var all: Array[Civilian] = []
	for about: Array in [[700.0, "apt_2408"], [820.0, "apt_2404"], [880.0, "apt_2508"], [380.0, "apt_2502"]]:
		all.append(greets(one_who("settles", HALL, about[0], {}, about[1])))
	see_each_other(all)
	for one: Civilian in all:
		for other: Civilian in all:
			alife.social._next[Social.pair_key(one, other)] = INF # nothing to say to each other
		one.mind.opinions.remember("saved", "player")
		one.mind.senses.be_told("player", one.place, 600.0)
		one.mind.senses._of("player").has_it = true
	live(10.0, func() -> bool: return Conversation.current(game) != null)
	var first := Conversation.current(game).with if Conversation.current(game) else null
	check("one of them talks to me", first != null)
	var most := [0]
	var longest := [0.0]
	var since := {}
	live(12.0, func() -> bool:
		most[0] = maxi(most[0], alife.greetings.around.size())
		for each: Dictionary in alife.greetings.around:
			since[each.one] = since.get(each.one, 0.0) + STEP
			longest[0] = maxf(longest[0], since[each.one])
		return false)
	check("the others stop to look (%d of 3), for two seconds at most (%.1f)" % [since.size(), longest[0]], since.size() >= 1 and longest[0] >= 0.9 and longest[0] <= 2.1)
	check("nobody is left standing around us", alife.greetings.around.is_empty())
	Conversation.current(game).close()
	await wait(0.1)
	check("and nobody else stops me right after it", not live_until_asked(20.0))
	var left: float = alife.greetings._next[first.id_of() + " player"] - game.traces.now()
	check("the same one not until tomorrow (%.1f h)" % left, left > 18.0 and left <= 28.0)
	game.clock.advance(1.1)
	for one: Civilian in all: # they have gone about their business
		one.living().job = {}
		alife.band_of(one).want(Band.Wants.REST)
		one.enter(Building.place(HALL), 700.0 + 60.0 * all.find(one))
		one.facing = -1.0
		one.mind.senses.be_told("player", one.place, 600.0)
		one.mind.senses._of("player").has_it = true
	live(20.0, func() -> bool:
		for one: Civilian in all: # and nothing else to do now
			if not alife.greetings.waits_for_me(one):
				one.living().job = {}
				alife.band_of(one).want(Band.Wants.REST)
		return Conversation.current(game) != null)
	check("after that the next one has something to say", Conversation.current(game) != null and Conversation.current(game).with != first)
	if Conversation.current(game):
		Conversation.current(game).close()
	await wait(0.1)


## Soldiers call as well, and take the last steps.
func _calls_over() -> void:
	var man := soldier(800.0)
	alife.greetings.from_save({}) # he may have talked to me in another part
	man.memory.erase("greeted_me")
	squad._go(Squad.Task.CAMP)
	squad.cleared = {name = "Marsh", day = game.clock.day}
	man.memory.met = true
	man.mind.opinions.remember("saved", "player") # they do not all feel like talking
	man.show_himself(STEP)
	alife.greetings._mind_soldiers()
	check("a soldier calls me over (%s)" % game.speech.history[-1].words, alife.greetings.waits_for_me(man) and game.speech.history[-1].name != "You")
	var why := alife.greetings.reason_of(man)
	man.mind.senses.be_told(SoldierSenses.PERSON, man.place, 600.0)
	for i in 600:
		man._for += STEP
		man.show_himself(STEP)
		alife.greetings._mind_army(STEP)
		if not alife.greetings.walks_over(man, STEP) or Conversation.current(game):
			break
	check("comes over (%d px) and begins (%s)" % [absf(man.x - 600.0), why], Conversation.current(game) != null and Conversation.current(game).with == man)
	if Conversation.current(game):
		print("      ", " ".join(Conversation.current(game)._says), Conversation.current(game)._answers)
		Conversation.current(game).close()
	await wait(0.1)
	alife.greetings._mind_army(STEP)
	alife.greetings._mind_talk()
	alife.greetings._mind_soldiers()
	check("then not until tomorrow", not alife.greetings.waits_for_me(man) and alife.greetings._next.get(man.id_of() + " player", 0.0) - game.traces.now() > 18.0)
	check("nobody goes along with me who was not asked to", squad.sweep.stays)
	squad.cleared = {}
	squad._go(Squad.Task.AWAY)
	away(man)


## Every reason has first words that say what it is, words and answers of its own, and a way on to everything else.
func _reasons() -> void:
	alife.greetings._me_next = INF
	var one := greets(one_who("settles", HALL, 640.0))
	var dead := one_who("settles", HALL, 2000.0, {}, "apt_2408")
	var cop := alife.add({id = "test_cop", name = "Marcus Boyd", faction = "police", does = "guards", career = "police", gun = "shotgun", head = true}) as Officer
	cop.enter(Building.place(HALL), 660.0)
	cop.start(Soldier.Does.STANDS)
	var man := soldier(680.0)
	man.memory.met = true
	alife.holding.knows_me = true
	squad.cleared = {name = "Marsh", day = game.clock.day}
	one.mind.opinions.remember("robbed", cop.id_of())
	await wait(0.1)
	var hall := Building.place(HALL)
	var below := Building.place("hall_23_south")
	var now := game.traces.now()
	for who: Person in [one, cop, man]:
		who.mind.senses.notice(Mind.IT, below, 900.0, "saw")
		who.mind.senses.knows[Mind.IT].at = now - 1.0
		who.mind.found["face:" + dead.id_of()] = now - 1.0
		who.mind.keep_out.gas[Building.place("apt_2408")] = [3, now]
		who.mind.overheard = [{id = "x", name = "somebody", about = "food", at = now - 1.0, asked = false}]
		game.hearsay.remember(who, "bang", below, 500.0)
	for what: String in ["death", "way:police", "way:evacuation", "learned:light", "shots", "soldiers", "tracks", "body", "alive", "water", "door"]:
		for who: Civilian in [one, cop]:
			who.mind.untold.append({what = what, who = dead.id_of() if what in ["death", "alive"] else "", place = below, x = 500.0, at = now - 5.0})
	game.needs.levels.health = 0.5
	one.needs.levels.merge({food = 0.3, water = 0.3, health = 0.4}, true)
	one.kit.water = 0
	one.living().job = {}
	for who: Person in [one, cop, man]:
		var seen := {}
		for why: Dictionary in Openers.all(game, who):
			if seen.has(why.what + str(why.about.get("what", ""))):
				continue
			seen[why.what + str(why.about.get("what", ""))] = true
			alife.greetings._army = {one = who, waited = 0.0, reason = why, talks = false}
			var calls: Array = Openers.calls(who, why)
			var tree := Openers.begins(game, who, who.talk())
			var talk := Dialogue.new(tree, who)
			var hello := talk.step(-1)
			var next := talk.step(0) if hello.answers else {}
			var fine: bool = tree.nodes.has("opener") and hello.answers.size() > 1 and next.get("says", "") != "" and next.answers.size() > 1 and next.answers != hello.answers and calls.all(func(line: String) -> bool: return line.length() > 8) and not "{" in str(calls) + hello.says + next.says
			check("%s, %s (%s): %s / %s %s / %s" % [who.called, why.what, why.kind, calls.pick_random(), hello.says, hello.answers, next.get("says", "")], fine)
		check("%s has %d reasons" % [who.called, seen.size()], seen.size() >= (6 if who == man else 14))
	alife.greetings._army = {}
	game.needs.levels.health = 1.0
	squad.cleared = {}
	away(man)


## They see me from here on.
func sees(one: Civilian) -> void:
	one.mind.senses.be_told("player", one.place, 600.0)
	one.mind.senses._of("player").has_it = true


## A warning comes at once, also from far off and from somebody who does not stop. Without a reason nobody comes at all.
func _warns() -> void:
	var one := greets(one_who("settles", HALL, 780.0))
	one.memory.met = true
	one.memory.greeted_me = game.traces.now()
	one.kit.water = 2
	one.needs.levels.merge({food = 0.9, water = 0.9, health = 1.0}, true)
	game.needs.levels.health = 1.0
	sees(one)
	check("nothing to say: %s" % [Openers.choose(game, one)], Openers.choose(game, one).is_empty())
	check("so nobody comes", not live_until_asked(4.0))
	one.memory.erase("greeted_me")
	check("not later either", not live_until_asked(4.0))
	one.memory.greeted_me = game.traces.now()
	alife.greetings._next[one.id_of() + " player"] = INF
	one.x = 1100.0
	one.show_himself(STEP)
	one.mind.senses.notice(Mind.IT, Building.place("hall_23_south"), 500.0, "saw")
	one.mind.senses.knows[Mind.IT].at = game.traces.now() - 0.2
	one.mind.senses._of(Mind.IT).has_it = false
	sees(one)
	var many: int = game.speech.history.size()
	for i in 8:
		alife.greetings._looks_at_me(one)
	var said: Array = game.speech.history.slice(many).map(func(it: Speech.Heard) -> String: return it.words)
	check("whoever saw it calls it out from afar, once: %s" % [said], said.size() == 1 and ("23" in said[0]))
	check("and does not come over for it", alife.greetings.going.is_empty())


## What one has told me the others keep to themselves, and somebody with a need waits until I am free.
func _told_once() -> void:
	var now := game.traces.now()
	var all: Array[Civilian] = []
	for i in 2:
		var one := greets(one_who("settles", HALL, 700.0 + 60.0 * i, {}, ["apt_2404", "apt_2408"][i]))
		one.memory.met = true
		one.kit.water = 2
		one.needs.levels.merge({food = 0.9, water = 0.9, health = 1.0}, true)
		one.mind.untold = [{what = "shots", who = "", place = Building.place("hall_23_south"), x = 500.0, at = now - 2.0}]
		one.mind.opinions.remember("saved", "player")
		all.append(one)
		sees(one)
	see_each_other(all)
	alife.social._next[Social.pair_key(all[0], all[1])] = INF
	var before := [Openers.choose(game, all[0]).get("key", ""), Openers.choose(game, all[1]).get("key", "")]
	check("both know the same: %s" % [before], before[0] == before[1] and before[0] != "")
	check("one comes", live_until_asked(4.0))
	check("the other has nothing left to tell", Openers.choose(game, all[0]).is_empty() and Openers.choose(game, all[1]).is_empty())
	var kept := alife.greetings.to_save()
	alife.greetings.from_save(kept)
	check("a saved game keeps that", alife.greetings.told.has(before[0]))
	alife.greetings.from_save({})
	all[0].kit.water = 0
	all[0].needs.levels.water = 0.3
	check("thirst comes first", Openers.choose(game, all[0]).what == "water" and Openers.choose(game, all[0]).kind == "need")
	all[1].use(game)
	live(0.3)
	check("but not while I talk to somebody", Conversation.current(game) != null and alife.greetings._would_say(all[0]).is_empty())
	Conversation.current(game).close()
	await wait(0.1)
	check("nor right after it", alife.greetings._would_say(all[0]).is_empty())
	alife.greetings.from_save({})
	all[0].memory.erase("greeted_me")
	all[0].start(Soldier.Does.WORKS)
	check("nobody leaves their work for it", alife.greetings._would_say(all[0]).is_empty())
	all[0].start(Soldier.Does.STANDS)
	all[0].living().job = {}
	check("but after it", alife.greetings._would_say(all[0]).get("what", "") == "water")
	all[0].start(Soldier.Does.WORKS)
	all[0].needs.levels.water = 0.1
	check("unless it cannot wait", alife.greetings._would_say(all[0]).get("what", "") == "water")
	all[0].mind.opinions.all.clear()
	all[0].mind.opinions.remember("slight", "player", "did", "", "", -30.0)
	check("nobody asks somebody they can't stand", alife.greetings._would_say(all[0]).is_empty())


## What they are like decides who talks, who says hi, who looks up and who does nothing.
func _regards() -> void:
	var one := greets(one_who("settles", HALL, 700.0))
	one.mind.opinions.all.clear()
	var how := func(more: Dictionary, alone: float, sanity := 0.9) -> float:
		one.data.merge(more, true)
		one.anxiety = alone
		one.needs.levels.sanity = sanity
		return Regard.how(game, one)
	var plain: float = how.call({curious = 0.6, temper = 0.4, careful = 0.5}, 0.5)
	check("a stranger is somewhere in the middle (%.2f)" % plain, absf(plain - 0.5) <= 0.16)
	check("the lonely want to talk more", how.call({}, 1.0) > plain + 0.2)
	check("grumpy and careful people less, and with no nerves left even less", how.call({curious = 0.3, temper = 0.9, careful = 0.9}, 0.2) < plain - 0.3 and Regard.how(game, one) > how.call({}, 0.2, 0.0))
	check("that one looks up at most: %s" % [Regard.in_words(game, one)], Regard.does(game, one) in [Regard.Does.LOOKS_UP, Regard.Does.IGNORES])
	one.mind.opinions.remember("saved", "player")
	how.call({curious = 0.6, temper = 0.4, careful = 0.5}, 0.5)
	check("friends talk: %s" % [Regard.in_words(game, one)], Regard.does(game, one) == Regard.Does.TALKS and Regard.comes_for(game, one, "news"))
	var counts := {}
	for i in 400:
		one.mind.opinions.all.clear()
		how.call({curious = randf_range(0.3, 0.9), temper = randf_range(0.0, 0.85), careful = randf()}, randf_range(0.3, 0.9))
		one.data.id = "x%d" % i
		var what := Regard.in_words(game, one)
		counts[what[0]] = counts.get(what[0], 0) + 1
	check("of 400 strangers %s" % [counts], counts.size() == 4)
	one.data.id = "nobody"


## Whoever passes says hi once an hour at most, stops for it, and goes on.
func _says_hi() -> void:
	alife.greetings._me_next = INF
	var one := greets(one_who("settles", HALL, 700.0))
	one.memory.met = true
	var comes := func(hours: float) -> String:
		var many: int = game.speech.history.size()
		game.welcomes._quiet = 0.0
		alife.greetings.around.clear()
		one.mind.senses.be_told("player", one.place, game.survivor.world_x)
		one.memory.saw_me = game.traces.now() - hours
		for i in 20:
			one.mind.senses._of("player").has_it = true
			game.welcomes.run(0.1)
			if game.speech.history.size() > many:
				return game.speech.history[-1].words
		return ""
	one.memory.erase("greeted_me")
	var said: String = comes.call(1.5)
	check("hi: %s" % said, said in WelcomeTalk.HI.plain[false] + WelcomeTalk.HI.good[false])
	check("they stop for it", alife.greetings.stands_around(one))
	var stood := live(5.0, func() -> bool: return not alife.greetings.stands_around(one))
	check("for a few seconds (%.1f)" % stood, stood > 1.4 and stood < 2.8)
	check("not again within the hour", comes.call(0.5) == "")
	one.memory.greeted_me = game.traces.now() - 1.1
	check("not while I never left", comes.call(0.0) == "")
	check("but after it", comes.call(0.5) != "")
	one.memory.greeted_me = -INF
	one.mind.opinions.remember("slight", "player", "did", "", "", -25.0)
	one.mind.opinions.all = one.mind.opinions.all.filter(func(it: Dictionary) -> bool: return it.what == "slight")
	check("who can't stand me says nothing", comes.call(1.5) == "")
	one.mind.opinions.all.clear()
	one.data.merge({curious = 0.2, temper = 0.85, careful = 1.0}, true)
	one.anxiety = 0.1
	one.needs.levels.sanity = 0.1
	check("nor does somebody who wants to be left alone", comes.call(1.5) == "")


## Who stands near hears what we say, remembers it and brings it up. Whoever is far off does not.
func _overhears() -> void:
	alife.greetings._me_next = INF
	var one := greets(one_who("settles", HALL, 640.0))
	var near := greets(one_who("settles", HALL, 760.0, {}, "apt_2408"))
	var far := greets(one_who("settles", HALL, 1500.0, {}, "apt_2404"))
	for who: Civilian in [one, near, far]:
		who.mind.senses.be_told("player", who.place, 600.0)
	one.mind.senses.be_told(Mind.IT, Building.place("hall_23_south"), 500.0)
	one.use(game)
	var talk := Conversation.current(game)
	check("a talk", talk != null)
	alife.overhears.mine(one, "Is there anything to eat on this floor?")
	alife.overhears.theirs(one, FolkTalk.told(game, one.mind.senses.last_known(Mind.IT), one.place), Loudness.Kind.NORMAL)
	var about := func(who: Civilian) -> Array: return who.mind.overheard.map(func(it: Dictionary) -> String: return it.about)
	check("who is near hears both of us %s" % [about.call(near)], "food" in about.call(near) and "it" in about.call(near))
	check("and knows now where it was", near.mind.senses.last_known(Mind.IT).get("place", "") == Building.place("hall_23_south"))
	check("nobody far off does", far.mind.overheard.is_empty() and far.mind.senses.last_known(Mind.IT).is_empty())
	var chimed := 0
	for i in 20:
		alife.overhears = Overhearing.new(game)
		near.mind.senses._of("player").has_it = true
		near.show_himself(STEP)
		alife.overhears.mine(one, "Where is the food?")
		var said := game.speech.history.size()
		for j in 150:
			alife.overhears.run(STEP)
		chimed += int(game.speech.history.size() > said and game.speech.history[-1].words in Overhearing.RESIDENTS.food)
	check("now and then they say something to it (%d of 20)" % chimed, chimed > 5 and chimed < 19)
	talk.close()
	await wait(0.1)
	check("at first they keep it", alife.overhears.to_bring_up(near).is_empty())
	game.clock.advance(0.6)
	check("later they bring it up (%s)" % str(alife.overhears.to_bring_up(near).get("about", "")), not alife.overhears.to_bring_up(near).is_empty())
	var kept := near.mind.to_save()
	near.mind.overheard = []
	near.mind.from_save(kept)
	check("it is saved", near.mind.overheard.size() == 2)


## A soldier stays where he is, but he begins.
func _at_post() -> void:
	var man := soldier(660.0)
	game.survivor.world_x = 610.0
	game.survivor.position.x = 610.0
	squad._go(Squad.Task.CAMP)
	squad.cleared = {}
	man.show_himself(STEP)
	var begins := func() -> bool:
		live(3.0, func() -> bool: return Conversation.current(game) != null)
		return Conversation.current(game) != null
	alife.greetings._mind_soldiers()
	check("a soldier who does not know me asks for my name first", alife.greetings._soldier_before_me() == null)
	man.mind.opinions.remember("saved", "player") # they do not all feel like talking
	squad.cleared = {name = "Marsh", day = game.clock.day}
	check("one who knows me begins when I stop before him", begins.call() and Conversation.current(game).with == man)
	live(0.5)
	if Conversation.current(game):
		Conversation.current(game).close()
	await wait(0.1)
	check("once in a while, not every time", not begins.call())
	squad.cleared = {}
	squad._go(Squad.Task.AWAY)
	away(man)


## The police as well, once they do not want an ID any more.
func _officer() -> void:
	var one := alife.add({id = "test_cop", name = "Marcus Boyd", faction = "police", does = "guards", career = "police", gun = "shotgun", careful = 0.0, temper = 0.0}) as Officer
	check("an officer", one != null)
	if one == null:
		return
	one.enter(Building.place(HALL), 800.0)
	one.start(Soldier.Does.STANDS)
	alife.band_of(one).want(Band.Wants.REST)
	alife.holding.knows_me = true
	one.mind.senses.be_told("player", one.place, 600.0)
	one.mind.senses._of("player").has_it = true
	one.set_light(true)
	one.facing = -1.0
	live(12.0, func() -> bool: return Conversation.current(game) != null)
	check("comes over and talks (%s)" % one.says, Conversation.current(game) != null and Conversation.current(game).with == one)
	live(0.5)
	if Conversation.current(game):
		Conversation.current(game).close()
	await wait(0.1)
	check("stays for a moment", live(1.0) >= 0.0 and alife.greetings.stands_around(one))


## A face that has not opened yet is asked like anybody else.
func _face() -> void:
	var one := greets(one_who("settles", HALL, 800.0))
	var is_free := alife.greetings.is_free(one)
	var brood: Converts = game.converts
	var fake: Convert = brood.make()
	fake.enter(Building.place(HALL), 1050.0)
	check("somebody free to ask", is_free)
	fake.does = Convert.Does.ROAMS
	check("a convert is asked too", alife.greetings._may_ask(one, fake.id_of(), 250.0))
	fake.does = Convert.Does.HUNTS
	check("not once its face is open", not alife.greetings._may_ask(one, fake.id_of(), 250.0))


## A stranger looks for things on the floor where somebody lives.
func _floor() -> void:
	game.survivor.position.x = 100.0
	game.survivor.world_x = 100.0
	var began := 0
	for i in 12:
		await _fresh()
		alife.quarrels.from_save({})
		alife.greetings.from_save({})
		var one := one_who("settles", HALL, 700.0, {temper = 1.0, brave = 0.9})
		var other := one_who("settles", HALL, 900.0, {temper = 0.0, brave = 0.1}, "apt_2508")
		see_each_other([one, other])
		other.living().job = {deed = "look_around", place = other.place, x = 900.0, worth = 1.0, there = true, left = 4, looks = 30.0}
		seed(i)
		alife.quarrels.looks(one)
		if alife.quarrels.going.is_empty():
			continue
		began += 1
		if began > 1:
			continue
		live(40.0, func() -> bool: return alife.quarrels.going.is_empty())
		check("somebody has to go (%s / %s)" % [one.says, other.says], alife.quarrels.going.is_empty() and (one.mind.keep_out.bars(one.place) or other.mind.keep_out.bars(Building.place(HALL))))
	check("strangers get shouted off the floor, not always (%d of 12)" % began, began > 2)


func _shots(to: String) -> void:
	var one := one_who("settles", HALL, 655.0, {temper = 1.0, brave = 0.8, work = "Nurse, Ward 6", career = "nurse", woman = true, name = "Emi Sato"})
	var other := one_who("settles", HALL, 718.0, {temper = 1.0, career = "chef", name = "Tom Reiter"}, "apt_2408")
	for who: Civilian in [one, other]:
		who.memory.met = true
	game.level.set_power(true)
	alife.are_still = true
	alife.set_process(true) # it draws them
	one.facing = -1.0
	other.facing = -1.0
	one.anxiety = 0.9
	one.mind.senses.be_told("player", one.place, 600.0)
	alife.greetings.ask(one, "player", Openers._reason("meet", "meet", one.id_of()))
	await wait(1.0)
	await _take(to, "asks_me")
	alife.greetings.from_save({})
	var third := one_who("settles", HALL, 330.0, {name = "Rosa Lind", career = "nurse", woman = true}, "apt_2404")
	alife.are_still = false
	for who: Civilian in [one, other, third]:
		who.mind.opinions.remember("kind", "player")
	await wait(9.0)
	await _take(to, "talks")
	if Conversation.current(game):
		Conversation.current(game).close()
	alife.greetings.from_save({})
	third.enter("", 0.0)
	one.x = 655.0
	other.x = 718.0
	alife.are_still = true
	one.facing = 1.0
	alife.social.begin(one, other, [[one, CompanyTalk.LEAVE[0]], [other, CompanyTalk.TALKS_BACK[1]], [one, CompanyTalk.LOUDER[1]]])
	await wait(4.2)
	await _take(to, "quarrel")
	alife.social.talking.clear()
	game.speech._exchanges.clear()
	friends(one, other)
	alife.social.begin(one, other, [[one, CompanyTalk.ASKS[1]], [other, CompanyTalk.YES[1]]])
	await wait(4.0)
	await _take(to, "together")


## Whether somebody fires at the thing within some seconds while it stands there. It does not move.
func _meets_it(where: String, x: float, its_x: float, more: Dictionary) -> bool:
	await _fresh()
	alife.are_still = false
	var one := one_who("settles", where, x, {brave = 0.3}.merged(more))
	one.facing = signf(its_x - x)
	one.set_light(true)
	it_at(where, its_x, Mimic.State.PURSUE)
	one.mind.senses.be_told(Mind.IT, one.place, its_x)
	var fires := [false]
	live(6.0, func() -> bool:
		fires[0] = fires[0] or one.does == Soldier.Does.SHOOTS
		return fires[0] or one.place != Building.place(where))
	return fires[0]


func _cornered() -> void:
	var door: float = Building.ROOMS[HOME][3]
	var gun := {gun = "p12", rounds = 24}
	check("it stands between them and the only door: they shoot", await _meets_it(HOME, door + 330.0, door + 130.0, gun))
	check("without a gun they do not", not await _meets_it(HOME, door + 330.0, door + 130.0, {}))
	check("a way is free: they run, gun or not", not await _meets_it(HOME, door + 100.0, door + 330.0, gun))
