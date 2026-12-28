extends "res://dev/social.gd"
## Development only: people who trade with each other, see Barter. After `--`: a part to run only that, or a folder for pictures.

const TRADES := ["swap", "useless", "favor", "keeps", "friends", "disturbed", "vain", "army", "unseen", "door"]

var barter: Barter


func _ready() -> void:
	SaveGame.file = "user://barter_test.save"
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
	barter = alife.barter
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in TRADES:
		if what == "" or what == part:
			await _fresh()
			call("_" + part)
	if what and not what in TRADES:
		await _fresh()
		await _barter_shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func two(mine: Array, theirs: Array, home := "apt_2408") -> Array:
	barter._next.clear()
	barter.going.clear()
	var one := one_who("settles", HALL, 600.0, {pack = mine, temper = 0.1})
	var other := one_who("settles", HALL, 690.0, {pack = theirs, temper = 0.1}, home)
	one.facing = 1.0
	other.facing = -1.0
	for who: Civilian in [one, other]:
		who.needs.levels.merge({food = 0.8, water = 0.8, health = 1.0}, true)
	return [one, other]


## They stand together and it takes its time.
func let_them(one: Soldier, other: Soldier, seconds := 8.0) -> bool:
	alife.are_still = true
	var began := barter.meet(one, other)
	live(seconds, func() -> bool: return barter.going.is_empty())
	alife.are_still = false
	return began


func _swap() -> void:
	var pair := two(["beans", "beans", "beans"], ["water", "water", "water"])
	check("two who miss what the other one has trade", let_them(pair[0], pair[1]))
	for i in 3: # what is said, for whoever reads this
		print("   ", TradeTalk.between(pair[0], pair[1], [["beans"], ["batteries", "bandage"], ["mre"]][i], [["water"], ["water", "water"], ["cigarettes"]][i], false).map(func(line: Array) -> String: return line[1]))
	check("both have food and water now", pair[0].owns("water") > 0 and pair[1].owns("food") > 0 and pair[0].owns("food") > 0 and pair[1].owns("water") > 0)
	check("nothing was lost or made", pair[0].pack.size() + pair[1].pack.size() == 6)
	check("both think better of each other", pair[0].mind.opinions.of(pair[1].id_of()) > 0.0 and pair[1].mind.opinions.of(pair[0].id_of()) > 0.0)
	check("they do not trade again at once", not barter.is_due(pair[0], pair[1]))


func _useless() -> void:
	var pair := two(["beans", "beans"], ["beans", "beans"])
	check("two with the same do not trade", barter.deal(pair[0], pair[1]).is_empty())
	pair = two(["beans", "beans", "water"], ["bandage", "bandage"])
	pair[0].needs.levels.health = 0.5
	pair[1].needs.levels.food = 0.4
	var found := barter.deal(pair[0], pair[1])
	print("   ", found)
	check("somebody hurt gives food for a bandage", found and "bandage" in found.gets and found.gives == ["beans"])


func _favor() -> void:
	var smoke := two(["cigarettes", "cigarettes"], ["beans", "beans"])
	check("only who smokes gives food for cigarettes (%s)" % smoke[1].is_smoker(), barter.deal(smoke[0], smoke[1]).is_empty() != smoke[1].is_smoker())
	var idle := two(["kitchen_knife", "bandage"], ["kitchen_knife", "slat"])
	idle[0].is_given(Item.new("slat"))
	check("a board they were given counts as one", idle[0].loses("slat"))
	check("nobody takes what they have no use for (%s)" % [barter.deal(idle[0], idle[1])], barter.deal(idle[0], idle[1]).is_empty())
	var pair := two([], ["water", "water", "water"])
	pair[0].needs.levels.water = 0.3
	check("a stranger gives nothing for nothing", barter.deal(pair[0], pair[1]).is_empty())
	pair[1].mind.opinions.remember("rescued", pair[0].id_of())
	var before: float = pair[1].mind.opinions.of(pair[0].id_of())
	check("somebody who thinks well of them does", let_them(pair[0], pair[1]) and pair[0].pack == ["water"])
	var after: float = pair[1].mind.opinions.of(pair[0].id_of())
	print("   %.1f -> %.1f, thanks %.1f" % [before, after, pair[0].mind.opinions.of(pair[1].id_of())])
	check("and it is paid with that", after < before - 3.0 and after > 0.0)
	check("whoever got it remembers it", pair[0].mind.opinions.of(pair[1].id_of()) > 3.0)


func _keeps() -> void:
	var pair := two(["bandage", "bandage"], ["water"])
	pair[0].needs.levels.water = 0.2
	check("nobody trades their last bottle away", barter.deal(pair[0], pair[1]).is_empty())


func _friends() -> void:
	var pair := two(["beans", "beans", "beans"], ["water", "water", "water"])
	pair[0].mind.opinions.remember("robbed", pair[1].id_of())
	check("nobody trades with somebody they cannot stand (%.0f)" % pair[0].mind.opinions.of(pair[1].id_of()), not barter.may_trade(pair[0], pair[1]))
	var robber := one_who("robs", HALL, 640.0, {pack = ["water", "water"]})
	check("nor with a robber", not barter.may_trade(pair[1], robber))


func _disturbed() -> void:
	var pair := two(["beans", "beans", "beans"], ["water", "water", "water"])
	barter.meet(pair[0], pair[1])
	pair[1].x += 400.0
	live(8.0)
	check("whoever is driven off before it is done keeps their things", pair[0].pack.count("beans") == 3 and barter.going.is_empty())


func _vain() -> void:
	var pair := two([], ["water"])
	pair[0].needs.levels.water = 0.3
	pair[1].set_light(true)
	alife.are_still = true
	live(2.5)
	alife.are_still = false
	var said := []
	var life: Living = pair[0].living()
	life.job = Deeds.of("swap").plan(life, pair[0])
	check("somebody without water goes up to whoever they see", not life.job.is_empty())
	if life.job:
		life.job.deed = "swap"
		life.band.want(Band.Wants.DO, [life.job.place, life.job.x])
		live(25.0, func() -> bool:
			for talk: Dictionary in game.speech._exchanges:
				for line: Array in talk.lines:
					if not line[1] in said:
						said.append(line[1])
			return life.job.get("deed", "") != "swap")
	print("   ", said)
	check("asks in vain, and gets a no", said.any(func(line: String) -> bool: return line in TradeTalk.ASKS_IN_VAIN.values()) and pair[1].pack == ["water"] and pair[0].pack.is_empty())
	check("does not ask the same one again", Deeds.of("swap").plan(life, pair[0]).is_empty())


func _army() -> void:
	squad._go(Squad.Task.AWAY)
	var man: Soldier = squad.men[0]
	man.enter(Building.place(HALL), 690.0)
	man.start(Soldier.Does.STANDS)
	man.kit.rations = 4
	man.kit.water = 0
	man.needs.levels.water = 0.3
	var pair := two(["water", "water", "water"], [])
	pair[1].x = 2000.0
	pair[0].needs.levels.food = 0.3
	print("   ", man.to_trade(), " ", barter.deal(man, pair[0]))
	check("a soldier trades rations for water", let_them(man, pair[0]) and pair[0].pack.count("water") < 3 and pair[0].owns("food") > 0)
	check("two soldiers do not", not barter.may_trade(man, squad.men[1]))


func _unseen() -> void:
	var pair := two(["beans", "beans", "beans"], ["water", "water", "water"])
	alife.social.pass_hours(1.5)
	check("they also do it while time passes at once", pair[0].owns("water") > 0 and pair[1].owns("food") > 0)


func _door() -> void:
	var pair := two(["beans", "beans", "beans"], [])
	var home: String = Building.place("apt_2408")
	pair[1].place = home
	pair[1].needs.levels.food = 0.4
	var life: Living = pair[1].living()
	var node: Node = game.place_called(home)
	var drawer: Stash = node.find_children("*", "Stash", true, false).filter(func(one: Stash) -> bool: return not one is Corpse)[0]
	drawer._fill()
	life.stores[home] = str(node.get_path_to(drawer))
	drawer.items.fill(null)
	for i in 3:
		drawer.items[i] = Item.new("water")
	check("three bottles lie in the drawer", life.bottles() == 3)
	check("somebody who asks at the door gets something for it", barter.through_door(pair[0], pair[1]) and pair[0].owns("water") > 0 and pair[1].owns("food") > 0)
	check("the rest is still theirs", life.bottles() + pair[0].owns("water") == 3)


func _barter_shots(folder: String) -> void:
	var pair := two(["beans", "beans", "beans"], ["water", "water", "water"])
	for one: Civilian in pair:
		one.set_light(true)
	game.survivor.world_x = 500.0
	game.survivor.facing = 1.0
	alife.are_still = true
	barter.meet(pair[0], pair[1])
	for picture: Array in [["asks", 1.5], ["answers", 3.0], ["hands_over", 1.3]]:
		var left: float = picture[1]
		while left > 0.0:
			alife._process(0.05)
			left -= 0.05
			await get_tree().process_frame
		for one: Civilian in pair:
			one.show_himself(0.016)
		await _take(folder, picture[0])
