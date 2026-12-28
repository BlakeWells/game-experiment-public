extends "res://dev/social.gd"
## Development only: giving things to people and getting things from them for reputation, see Trading. After `--`: a part to
## run only that, or a folder for pictures.

const TRADES := ["line", "gift", "buys", "barter", "rules", "enough", "soldier", "cigarettes", "roof", "leaves", "false_one", "saved"]

var bag: BagScreen
var trade: Trading


func _ready() -> void:
	SaveGame.file = "user://trade_test.save"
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
	bag = game.bag_screen
	trade = game.trading
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in TRADES:
		if what == "" or what == part:
			await _fresh()
			bag.close()
			carry([])
			await call("_" + part)
	if what and not what in TRADES:
		await _fresh()
		await _trade_shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func carry(what: Array) -> void:
	game.inventory.hands.fill(null)
	game.inventory.pockets.fill(null)
	game.inventory.in_bag().fill(null)
	for id: String in what:
		game.inventory.take([Item.new(id)], 0)


func somebody(pack: Array, more := {}) -> Civilian:
	var one := one_who("settles", HALL, 640.0, {pack = pack, temper = 0.1}.merged(more))
	one.needs.levels.merge({food = 0.8, water = 0.8, health = 1.0}, true)
	one.memory.met = true
	return one


func open(one: Person) -> bool:
	trade.begin(one)
	await get_tree().process_frame
	return trade.with == one and bag.visible


## With the same clicks that a person makes.
func give(id: String) -> bool:
	for place: Array in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		for i in place.size():
			if place[i] and place[i].id == id:
				bag._put_in(place, i)
				return place[i] == null
	return false


func get_one(id: String) -> bool:
	var i := trade.wares.items.find_custom(func(item: Item) -> bool: return item != null and item.id == id)
	return i >= 0 and bag._take_out(trade.wares.items, i)


func _line() -> void:
	var one := somebody(["beans", "matches"])
	carry(["water"])
	one.use(game)
	await wait(0.2)
	var talking := Conversation.current(game)
	check("one can ask them to trade: %s" % [talking._answers], "Let's trade." in talking._answers)
	talking.pick(talking._answers.find("Let's trade."))
	await wait(0.3)
	check("then the talk is over and their things lie there", Conversation.current(game) == null and bag.visible and trade.with == one)
	check("they stand still for it", one.is_talking())
	bag.close()
	await wait(0.1)
	check("and go on afterwards", trade.with == null and not one.is_talking() and trade.wares == null)


func _gift() -> void:
	var one := somebody([])
	carry(["water", "bandage"])
	await open(one)
	var says := trade.tag_of(game.inventory.pockets[0])
	check("it says what they give for it (%s)" % says, says == "+18")
	check("water goes over", give("water"))
	check("and what they will think of me (%d)" % trade.standing_after(), trade.standing_after() > 14.0 and trade.standing_after() <= 18.0)
	check("not before I am done", opinion(one) == 0.0 and one.kit.water == 0)
	var then := trade.standing_after()
	bag.close()
	check("then they have it and think that of me (%.1f)" % opinion(one), one.kit.water == 1 and absf(opinion(one) - then) < 0.5 and not game.inventory.has("water"))
	check("they say thank you: %s" % game.speech.last, game.speech.last in TradeTalk.AFTER[""].gift)
	await open(one)
	give("bandage")
	get_one("bandage")
	check("what was put there can be taken back", game.inventory.has("bandage") and trade.net() == 0.0)
	bag.close()
	check("and then nothing happened", absf(opinion(one) - then) < 0.5)
	one.needs.levels.food = 0.2
	carry(["noodles"])
	await open(one)
	check("food is worth more to the hungry (%s)" % trade.tag_of(game.inventory.pockets[0]), trade.tag_of(game.inventory.pockets[0]) == "+21")


func _buys() -> void:
	var one := somebody(["beans", "beans", "batteries", "water"])
	await open(one)
	var ids := trade.wares.items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id)
	check("they keep the last meal and the last bottle: %s" % [ids], ids.count("beans") == 1 and "batteries" in ids and not "water" in ids)
	check("a stranger gets nothing for nothing: %s" % bag._message, not get_one("batteries") and "I have 0" in bag._message)
	bag.close()
	alife.social.did(game.survivor, "fed", one)
	one.mind.opinions.remember("robbed", "player", "me", "", "x", -4.0)
	await open(one)
	var cost := -trade.changes(trade.wares.items[ids.find("batteries")])
	check("whoever is liked gets it (%.1f)" % cost, get_one("batteries") and cost > 10.0 and cost < 14.0)
	bag.close()
	check("it costs what it said (%.1f)" % opinion(one), absf(opinion(one) - (24.0 - cost)) < 0.6)
	check("it is mine and no longer theirs", game.inventory.has("batteries") and not "batteries" in one.pack)
	check("they are not thankful for it: %s" % game.speech.last, game.speech.last in TradeTalk.AFTER[""].spent)
	game.clock.advance(200.0)
	check("and later it leaves no grudge (%.1f)" % opinion(one), opinion(one) > -1.5)


func _barter() -> void:
	var one := somebody(["lockpick"])
	carry(["cigarettes", "bandage", "matches"])
	await open(one)
	check("not for nothing", not get_one("lockpick"))
	give("cigarettes")
	check("cigarettes alone are too little: %s" % bag._message, not get_one("lockpick"))
	give("bandage")
	check("with a bandage it works", get_one("lockpick"))
	check("and then I cannot take the bandage back", not get_one("bandage") and bag._message != "")
	check("something is left over for me (%.1f)" % trade.net(), trade.net() > 5.0)
	bag.close()
	check("both have what they wanted: %s" % [one.pack], game.inventory.has("lockpick") and "cigarettes" in one.pack and "bandage" in one.pack and not "lockpick" in one.pack)
	check("and the rest counts for me (%.1f)" % opinion(one), opinion(one) > 4.0 and opinion(one) < 10.0)
	# Back and forth is no way to earn anything.
	var before := opinion(one)
	for i in 6:
		await open(one)
		if get_one("cigarettes"):
			bag.close()
			await open(one)
			give("cigarettes")
		bag.close()
	check("buying it and giving it back earns nothing (%.1f, before %.1f)" % [opinion(one), before], opinion(one) <= before + 0.1)


func _rules() -> void:
	var one := somebody([])
	carry(["id_card", "bottle", "keycard:apt_2504"])
	await open(one)
	check("my ID stays with me: %s" % bag._message, not give("id_card") and "keep" in bag._message)
	check("nor does anybody want trash: %s" % bag._message, not give("bottle") and "no use" in bag._message)
	check("keys stay as well", not give("keycard"))
	bag.close()
	one.faction = "police"
	carry(["flare"])
	await open(one)
	check("the police want to be told about a flare: %s" % bag._message, not give("flare") and "tell" in bag._message)
	bag.close()
	one.faction = "survivors"
	one.gets("batteries")
	one.mind.opinions.remember("stole", "player", "me", "", "y", -40.0)
	carry(["water"])
	await open(one)
	check("whoever dislikes me shows nothing, but takes a present", trade.wares.is_bare() and give("water"))
	bag.close()
	check("and thinks a little better of me (%.1f)" % opinion(one), opinion(one) > -30.0)
	one.mind.opinions.remember("shot", "player")
	check("somebody who hates me does not even do that", trade.ask(one) == "trades_not")
	carry(["bullets_45:9"])
	var other := somebody(["bullets_45:7"])
	other.mind.opinions.remember("fed", "player")
	await open(other)
	check("bullets join mine and count as taken", get_one("bullets_45") and trade.taken().size() == 1 and game.inventory.count("bullets_45") == 16)
	bag.close()
	check("all seven are gone from the bag: %s" % [other.pack], other.pack.is_empty())


func _enough() -> void:
	var one := somebody([])
	var worth := []
	for i in 8:
		carry(["water"])
		await open(one)
		var before := opinion(one)
		give("water")
		bag.close()
		worth.append(roundi(opinion(one) - before))
	check("each further bottle is worth less: %s" % [worth], worth[0] >= 15 and worth[7] <= 3)
	check("nobody can be bought altogether (%.0f)" % opinion(one), opinion(one) < 75.0)


func _soldier() -> void:
	var man := soldier(640.0)
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
	man.kit.merge({rations = 4, water = 4, magazines = 5, flashbangs = 2}, true)
	carry(["batteries"])
	game.factions.all.military.standing = 0.3
	await open(man)
	check("soldiers spare what they have enough of: %s" % [trade._theirs.map(func(it: Dictionary) -> String: return it.code)], trade._theirs.any(func(it: Dictionary) -> bool: return it.code == "mre") and trade._theirs.any(func(it: Dictionary) -> bool: return it.code == "mp5_magazine:30"))
	check("a good name with them can be spent", get_one("mp5_magazine"))
	bag.close()
	check("on what it costs (%.0f)" % alife.social.name_with("military"), alife.social.name_with("military") < 10.0 and alife.social.name_with("military") >= 0.0 and man.kit.magazines == 4)
	check("the magazine is full", game.inventory.find("mp5_magazine").rounds == 30)
	await open(man)
	give("batteries")
	bag.close()
	alife.social._pass_on()
	game.clock.advance(0.1)
	var named := alife.social.name_with("military")
	alife.social._pass_on()
	check("a present counts with him and with the others (%.1f, %+.1f)" % [opinion(man), alife.social.name_with("military") - named], opinion(man) > 8.0 and alife.social.name_with("military") > named + 1.0)
	check("he has it with him", "batteries" in man.things())
	man.mind.opinions.all.clear()
	man.mind.opinions.remember("gave", "player", "me", "", "z", NAN, 30.0)
	game.factions.all.military.standing = 0.1
	trade.spend(man, 20.0)
	check("both pay their share (%.1f, %.1f)" % [opinion(man), alife.social.name_with("military")], absf(opinion(man) - 15.0) < 0.3 and absf(alife.social.name_with("military") - 5.0) < 0.1)
	game.factions.all.military.standing = -0.4
	check("with a bad name nobody sells me anything", not trade.sells(man) and trade.purse_with(man) == 0.0)
	away(man)


func _cigarettes() -> void:
	var man: Soldier = squad.called("james")
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
	man.enter(Building.place(HALL), 640.0)
	man.does = Soldier.Does.STANDS
	man.mind.opinions.all.clear()
	man.memory.erase("smokes")
	man.needs.levels.sanity = 0.5
	carry(["cigarettes", "matches"])
	await open(man)
	give("cigarettes")
	bag.close()
	check("the pack is gone, the matches are not: %s" % game.speech.last, not game.inventory.has("cigarettes") and game.inventory.has("matches") and "save them" in game.speech.last)
	check("it calms him, and he likes me (%.1f)" % opinion(man), absf(man.needs.levels.sanity - 0.65) < 0.02 and opinion(man) >= Opinions.LIKES)
	carry(["cigarettes"])
	await open(man)
	give("cigarettes")
	bag.close()
	check("a second pack: %s" % game.speech.last, "Another" in game.speech.last)
	game.factions.all.military.standing = -0.4
	carry(["cigarettes"])
	await open(man)
	give("cigarettes")
	bag.close()
	check("also with a bad name: %s" % game.speech.last, "what you did" in game.speech.last)
	away(man)


## Reyes has the helicopter behind her.
func _roof() -> void:
	game.resume(Squad.ROOF, 1900.0)
	await wait(0.5)
	var her := squad.pilot
	her.enter(Squad.ROOF, 1940.0)
	her.does = Soldier.Does.STANDS
	her.mind.opinions.all.clear()
	her.mind.opinions.remember("gave", "player", "me", "", "q", NAN, 60.0)
	var had: int = squad.supplies.stock.rations
	check("it opens", await open(her))
	print("      ", trade._theirs.map(func(it: Dictionary) -> String: return it.code))
	check("a ration out of the helicopter", get_one("mre"))
	bag.close()
	check("is missing there", squad.supplies.stock.rations == had - 1)
	carry(["bandage"])
	had = squad.supplies.stock.bandages
	await open(her)
	give("bandage")
	bag.close()
	check("and what I give goes in there", squad.supplies.stock.bandages == had + 1)
	away(her)


func _leaves() -> void:
	var one := somebody([])
	carry(["water"])
	await open(one)
	give("water")
	one.does = Soldier.Does.DOWN
	await wait(0.2)
	check("when something happens to them it is over", not bag.visible and trade.with == null)
	check("and what I put there lies on the floor", Stash.heap_at(game.level, game.survivor.world_x).items.any(func(item: Item) -> bool: return item != null and item.id == "water") and opinion(one) == 0.0)
	var man := soldier(640.0)
	man.things().append("batteries")
	var body := Fallen.leave(game, man)
	check("what a soldier was given is found on him or beside him", (body.items + Stash.heap_at(game.level, body.position.x + 30.0).items).any(func(item: Item) -> bool: return item != null and item.id == "batteries"))
	man.things().clear()
	away(man)


func _false_one() -> void:
	var it := Convert.new()
	it.called = "Test Person"
	var tree := trade.talk_of(it, ConvertTalk.FACE)
	var asks: Array = tree.nodes.asks.answers.map(func(one: Dictionary) -> String: return one.say)
	check("what only looks like a person can be asked as well", "Let's trade." in asks and tree.nodes.asks.answers[asks.find("Let's trade.")].do.call() == "trades_not" and tree.nodes.has("trades_not"))
	check("and the original is as it was", not ConvertTalk.FACE.nodes.has("trades_not") and ConvertTalk.FACE.nodes.asks.answers.size() == 5)
	it.free()


func _saved() -> void:
	var one := somebody([])
	carry(["water"])
	await open(one)
	give("water")
	SaveGame.write(game)
	check("saving settles it first", trade.with == null and "water" in one.pack and opinion(one) > 10.0)
	SaveGame.forget(SaveGame.file)
	var kept: Array = bytes_to_var(var_to_bytes(one.mind.opinions.to_save()))
	var before := opinion(one)
	one.mind.opinions.from_save(kept)
	check("and it is kept as it was", absf(opinion(one) - before) < 0.01 and one.mind.opinions.why(one.mind.opinions.all[0]) == "Gave me things")


func _trade_shots(to: String) -> void:
	var one := somebody(["beans", "beans", "batteries", "lockpick", "water", "matches"], {name = "Elena Marsh", woman = true})
	one.set_light(true)
	one.mind.opinions.remember("fed", "player")
	carry(["water", "bandage", "cigarettes", "scrap_metal"])
	one.use(game)
	get_tree().process_frame.connect(func() -> void: one.show_himself(0.016))
	await wait(1.5)
	await _take_picture(to, "asks")
	Conversation.current(game).close()
	await wait(0.2)
	await open(one)
	give("bandage")
	get_one("lockpick")
	await wait(0.6)
	await _take_picture(to, "trade")
	bag.close()
	await wait(0.6)
	await _take_picture(to, "after")


func _take_picture(to: String, file: String) -> void:
	await _take(to, file)
