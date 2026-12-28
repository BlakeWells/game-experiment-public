extends "res://dev/civilians.gd"
## Development only: what people think of each other and of the player, and why. See Social, Opinions and SocialTalk.
## After `--`: a part to run only that, or a folder for pictures.

const SOCIAL := ["fades", "witness", "gossip", "group", "outlaw", "chats", "tone", "trees", "effects", "door", "warns", "favors", "keeps", "apart"]


func _ready() -> void:
	SaveGame.file = "user://social_test.save"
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
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in SOCIAL:
		if what == "" or what == part:
			await _fresh()
			await call("_" + part)
	if what and not what in SOCIAL:
		await _fresh()
		await _shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _fresh() -> void:
	seed(11)
	_clear_all()
	alife.social.reports.clear()
	alife.social.talking.clear()
	alife.social._next.clear()
	game.factions.all.military.standing = 0.0
	squad.outlaw = ""
	squad.cleared = {}
	game.building.live[24] = true
	if game.shown_place() != Building.place(HALL):
		game.resume(Building.place(HALL), 600.0)
		await wait(0.8)
	game.survivor.position.x = 600.0
	game.survivor.world_x = 600.0
	game.flashlight.on = true


func opinion(one: Soldier) -> float:
	return one.mind.opinions.of("player")


func soldier(x: float) -> Soldier:
	var man: Soldier = squad.men[0]
	man.enter(Building.place(HALL), x)
	man.does = Soldier.Does.STANDS # also when he was dead a moment ago
	man.facing = signf(600.0 - x)
	man.mind.opinions.all.clear()
	man.mind.senses._of("player").has_it = true
	return man


func away(man: Soldier) -> void:
	man.place = ""
	man.start(Soldier.Does.ABOARD)


func looks_at_me(one: Folk, seconds := 3.0) -> bool:
	alife.are_still = true
	one.facing = signf(game.survivor.world_x - one.x)
	live(seconds, func() -> bool: return one.mind.senses.has("player"))
	alife.are_still = false
	return one.mind.senses.has("player")


func _fades() -> void:
	var one := one_who("settles", HALL, 700.0)
	var all := one.mind.opinions
	check("nobody has an opinion of somebody they never met", all.of("player") == 0.0)
	all.remember("fed", "player")
	check("a meal is worth something (%d)" % all.of("player"), absf(all.of("player") - 28.0) < 0.1)
	all.remember("fed", "player")
	check("the second one a little less (%d)" % all.of("player"), absf(all.of("player") - 50.4) < 0.2)
	for i in 6:
		all.remember("fed", "player")
	check("and there is an end to it (%d)" % all.of("player"), absf(all.of("player") - 60.0) < 0.1)
	game.clock.advance(120.0)
	var later := all.of("player")
	check("after five days it counts less (%d)" % later, later > 15.0 and later < 60.0)
	game.clock.advance(130.0)
	check("and then it is forgotten", all.of("player") == 0.0)
	all.remember("robbed", "player", "me", "", "x")
	check("the same event never counts twice", not all.remember("robbed", "player", "told", "", "x"))


func _witness() -> void:
	var one := one_who("settles", HALL, 760.0)
	var victim := one_who("settles", HALL, 680.0, {}, "apt_2408")
	var blind := one_who("settles", HALL, 1000.0, {}, "apt_2404")
	check("they see me", looks_at_me(one))
	one.mind.senses._of(victim.id_of()).has_it = true
	blind.mind.senses.close_eyes()
	alife.social.did(game.survivor, "shot", victim)
	check("whoever is shot remembers it, whoever saw it as well, whoever saw nothing does not (%d, %d, %d)" % [opinion(victim), opinion(one), opinion(blind)], opinion(victim) <= -70.0 and opinion(one) < -20.0 and opinion(blind) == 0.0)
	check("and is an enemy from then on, while the other one is not", alife.is_hostile(victim, game.survivor) and not alife.is_hostile(one, game.survivor))
	one.mind.opinions.all.clear()
	one.mind.opinions.remember("robbed", victim.id_of())
	alife.social.did(game.survivor, "killed", victim)
	check("nobody weeps for somebody who robbed them (%d)" % opinion(one), opinion(one) > 0.0)


func _gossip() -> void:
	var one := one_who("settles", HALL, 700.0)
	var other := one_who("settles", HALL, 780.0, {}, "apt_2408")
	alife.social.did(game.survivor, "fed", one)
	var lines := alife.social._gossip(one, other)
	print("      ", lines.map(func(it: Array) -> String: return it[1]))
	check("they tell others who gave them food, and it counts half (%.1f)" % opinion(other), opinion(other) > 2.0 and opinion(other) < 8.0 and lines.size() == 2)
	check("once", alife.social._gossip(one, other).is_empty())
	other.mind.opinions.remember("insult", one.id_of())
	other.mind.opinions.remember("insult", one.id_of())
	alife.social.did(game.survivor, "robbed", one)
	var before := opinion(other)
	check("nobody believes whom they do not like", alife.social._gossip(one, other).size() == 2 and opinion(other) == before)
	var third := one_who("settles", HALL, 820.0, {}, "apt_2404")
	alife.social._gossip(one, third)
	alife.social._gossip(one, third)
	print("      ", third.mind.opinions.reasons("player").map(func(it: Array) -> String: return third.mind.opinions.why(it[0])))
	check("others do", opinion(third) < -5.0)


func _group() -> void:
	var man := soldier(900.0)
	var one := one_who("settles", HALL, 700.0)
	man.mind.senses._of(one.id_of()).has_it = true
	alife.social.did(game.survivor, "fed", one)
	alife.social._pass_on()
	check("the soldiers do not know it at once", alife.social.name_with("military") == 0.0)
	game.clock.advance(0.1)
	alife.social._pass_on()
	check("but once he has reported it (%.0f)" % alife.social.name_with("military"), absf(alife.social.name_with("military") - 4.0) < 0.1)
	alife.social.did(game.survivor, "robbed", one)
	man.start(Soldier.Does.DEAD)
	game.clock.advance(0.1)
	alife.social._pass_on()
	check("a dead witness reports nothing", absf(alife.social.name_with("military") - 4.0) < 0.1)
	man.start(Soldier.Does.STANDS)
	man.mind.senses._of("player").has_it = false
	alife.social.did(game.survivor, "robbed", one)
	check("and what nobody saw is not reported", alife.social.reports.is_empty())
	game.factions.all.military.standing = 0.5
	alife.social.fade(48.0)
	check("a name fades slowly", absf(game.factions.all.military.standing - 0.46) < 0.001)
	away(man)


func _outlaw() -> void:
	var man := soldier(900.0)
	squad._go(Squad.Task.CAMP)
	game.factions.all.military.standing = -0.8
	man.mind.senses._of("player").has_it = false
	alife.social._mind_outlaw()
	check("with the worst name they do not shoot before they see me", squad.outlaw == "")
	man.mind.senses._of("player").has_it = true
	alife.social._mind_outlaw()
	check("and then they do", squad.outlaw == "reputation" and squad.task == Squad.Task.HOSTILE)
	squad.outlaw = ""
	squad._go(Squad.Task.AWAY)
	away(man)


func _chats() -> void:
	var one := one_who("settles", HALL, 700.0, {temper = 0.1, work = "Nurse, Ward 6"})
	var other := one_who("settles", HALL, 770.0, {temper = 0.1}, "apt_2408")
	for who: Folk in [one, other]:
		who.set_light(true)
		who.living().band.want(Band.Wants.REST)
		who.living().band._until = 900.0
		who.living().band.home = ""
		who.data.sleeps = [2.0, 3.0]
	one.facing = 1.0
	other.facing = -1.0
	var before := game.speech.history.size()
	var stood := false
	var talked := 0
	var was := false
	alife.are_still = true
	for i in 9000:
		live(STEP)
		alife._let_them_talk()
		game.speech._go_on(STEP)
		game.speech._now += STEP
		var now := one.is_chatting()
		stood = stood or now and other.is_chatting() and signf(other.x - one.x) == one.facing and signf(one.x - other.x) == other.facing
		talked += int(now and not was)
		was = now
	alife.are_still = false
	for it in game.speech.history.slice(before):
		print("      %s: %s" % [it.name, it.words])
	check("two who stand together talk now and then (%d times in five minutes)" % talked, talked >= 2 and talked <= 12)
	check("they stand still and look at each other", stood)
	check("and it is heard", game.speech.history.size() >= before + 4)
	check("they think something of each other afterwards (%.0f, %.0f)" % [one.mind.opinions.of(other.id_of()), other.mind.opinions.of(one.id_of())], one.mind.opinions.has_any(other.id_of()) and other.mind.opinions.has_any(one.id_of()))


func _tone() -> void:
	var one := one_who("settles", HALL, 700.0, {temper = 0.4})
	var other := one_who("settles", HALL, 770.0, {}, "apt_2408")
	var rude := []
	for feeling: float in [-60.0, 0.0, 60.0]:
		one.mind.opinions.all.clear()
		if feeling:
			one.mind.opinions.remember("robbed", other.id_of(), "me", "", "", feeling)
		var got := {}
		for i in 600:
			var kind := alife.social.kind_between(one, other)
			got[kind] = got.get(kind, 0) + 1
		print("      %+d: %s" % [feeling, got])
		rude.append(got.get("slight", 0) + got.get("insult", 0))
	check("people are ruder to those they dislike: %s" % [rude], rude[0] > rude[1] * 2 and rude[1] > rude[2] and rude[0] < 500)
	var fine := true
	for kind: String in SocialTalk.ALL:
		for i in 120:
			one.needs.levels.food = randf()
			one.needs.levels.sanity = randf()
			one.data.work = Residents.all().pick_random().work
			one.mind.lessons = {"holes": float(randi() % 2)}
			for line: Array in SocialTalk.between(game, one, other, kind) + [[one, SocialTalk.asked(game, one, kind)]]:
				if "{" in line[1] or line[1].contains(" a .") or line[1].length() < 3 or line[1].contains("  "):
					print("      ", line[1])
					fine = false
	check("every line is whole", fine)


func _trees() -> void:
	_talks()
	var one := one_who("settles", HALL, 700.0, {name = "Test Person", room = "2403"})
	var fine := true
	for tree: Dictionary in [FolkTalk.DOOR, SoldierTalk.JAMES, SoldierTalk.CONNER]:
		for id: String in tree.nodes:
			for answer: Dictionary in tree.nodes[id].get("answers", []):
				var who: Object = one if tree == FolkTalk.DOOR else squad.men[0]
				fine = fine and (answer.get("to", "") == "" or tree.nodes.has(answer.to)) and (not answer.has("do") or who.has_method(answer.do)) and (not answer.has("if") or who.has_method(str(answer.if).trim_prefix("!")))
		for id: String in ["no_favors"] if tree != FolkTalk.DOOR else ["opens", "stays_shut", "wary"]:
			fine = fine and tree.nodes.has(id)
	check("doors and soldiers have all the answers", fine)


func _effects() -> void:
	var one := one_who("settles", HALL, 700.0, {pack = ["beans", "beans", "beans", "beans"], temper = 0.6})
	one.memory.met = true
	it_at("hall_25_south", 400.0)
	one.mind.senses.be_told(Mind.IT, Building.place("hall_25_south"), 400.0, 1.0)
	check("they tell a stranger what they know: %s" % one.words().news, "25" in one.words().news)
	one.mind.opinions.remember("insult", "player")
	check("and lie to whom they dislike: %s" % one.words().news, one.lies_to_me() and not "25" in one.words().news)
	check("and share nothing", one.share_food() == "no_food")
	one.mind.opinions.remember("stole", "player")
	check("or do not talk at all", one.turns_away() in FolkTalk.HAD_ENOUGH)
	one.mind.opinions.all.clear()
	alife.social.did(game.survivor, "fed", one)
	check("a friend shares food, once a day", one.share_food() == "shares" and one.share_food() == "no_food")
	game.clock.day += 1
	check("and again the next day", one.share_food() == "shares")
	game.clock.day -= 1
	var bandit := one_who("robs", HALL, 760.0, {pack = ["kitchen_knife"], temper = 0.9})
	looks_at_me(bandit)
	var plan := Deeds.of("rob").plan(bandit.living(), bandit)
	check("a robber goes for me (%s)" % plan.get("who", ""), not plan.is_empty())
	for who: String in ["player", one.id_of()]:
		bandit.mind.opinions.remember("fed", who)
	check("but not when I fed them", Deeds.of("rob").plan(bandit.living(), bandit).is_empty())


func _door() -> void:
	var one := one_who("settles", "apt_2404", 900.0, {}, "apt_2404")
	one.memory.met = true
	var hall: String = Building.ROOMS["apt_2404"][1]
	game.resume(Building.place(hall), Building.ROOMS["apt_2404"][2])
	await wait(0.2)
	var door := game.level.get_node_or_null("To" + Building.ROOMS["apt_2404"][0]) as LockedDoor
	door.locked = true
	door.broken = false
	one.at_door = door
	check("a door can be asked to open", one.can_be_let_in())
	check("a stranger stays out", one.let_in() == "stays_shut" and door.locked)
	alife.social.did(game.survivor, "fed", one)
	one.mind.lessons["faces"] = 1.0
	check("who knows that voices lie is careful", one.let_in() == "wary" and door.locked)
	one.mind.lessons.clear()
	check("a friend is let in", one.let_in() == "opens" and not door.locked and one.living().band._is_welcome(one))
	alife.social._mind_doors(Social.DOOR_STAYS + 1.0)
	check("and the door is locked again after a while", door.locked)


func _warns() -> void:
	var one := one_who("settles", HALL, 700.0)
	check("they see me", looks_at_me(one))
	one.mind.senses.be_told(Mind.IT, Building.place("hall_24_west"), 400.0, 1.0)
	alife.social._warn_of_it(one)
	check("somebody who does not know me says nothing", one.says == "")
	alife.social.did(game.survivor, "fed", one)
	alife.social._warn_of_it(one)
	check("a friend warns me: %s" % one.says, "floor" in one.says)


func _favors() -> void:
	var man: Soldier = squad.men.filter(func(it: Soldier) -> bool: return it.look == "james")[0]
	man.enter(Building.place(HALL), 700.0)
	man.kit.rations = 5
	man.kit.water = 5
	man.memory.erase("gave_on")
	game.inventory.pockets.fill(null)
	check("a stranger gets two rations a day", man.give_food() == "gives" and man.give_food() == "gives" and man.give_food() == "gave")
	game.factions.all.military.standing = 0.4
	game.inventory.pockets.fill(null)
	check("somebody with a good name another one", man.give_food() == "gives" and man.give_food() == "gave")
	game.body.hurt("left_arm", "deep")
	game.factions.all.military.standing = 0.0
	check("the medic sees to a stranger too", man.treat_me() == "treats" and game.medics.patient_of(man) == game.survivor)
	game.medics.cases.clear()
	game.factions.all.military.standing = -0.4
	check("and does nothing for whoever kills people", man.give_food() == "no_favors" and man.treat_me() == "no_favors" and not game.medics.uses(man))
	game.body.injuries.clear()
	away(man)


func _keeps() -> void:
	var one := one_who("settles", HALL, 700.0)
	alife.social.did(game.survivor, "fed", one)
	alife.social._next["a b"] = 5.0
	var kept: Dictionary = bytes_to_var(var_to_bytes(alife.to_save()))
	one.mind.opinions.all.clear()
	alife.social._next.clear()
	alife.from_save(kept)
	check("opinions are saved", absf(opinion(one) - 28.0) < 0.1 and alife.social._next["a b"] == 5.0)
	kept.people[0].mind.erase("opinions")
	kept.people[0].grudges = {"player": -0.7}
	one.mind.opinions.all.clear()
	alife.from_save(kept)
	check("and a grudge of an older game becomes one (%d)" % opinion(one), absf(opinion(one) + 70.0) < 0.1)


## Hours that nobody sees.
func _apart() -> void:
	var one := one_who("settles", "apt_2408", 700.0, {sleeps = [2.0, 3.0]})
	var other := one_who("settles", "apt_2408", 800.0, {sleeps = [2.0, 3.0]}, "apt_2404")
	var began := Time.get_ticks_usec()
	for i in 12:
		alife.social.pass_hours(0.5)
	one.memory.met = true
	Names.learn(game, one.called)
	var row := func(it: Array) -> String: return it[0]
	check("contacts are people, factions are groups", one.called in ContactsPage.people_met(game).map(row) and not one.called in ContactsPage.groups(game).map(row) and ContactsPage.people_met(game).map(row).all(func(name: String) -> bool: return not name in game.factions.all.values().map(func(it: Faction) -> String: return it.short)))
	check("they talk while nobody is there (%.0f, %d ms)" % [one.mind.opinions.of(other.id_of()), (Time.get_ticks_usec() - began) / 1000], one.mind.opinions.has_any(other.id_of()))


## The phone, a talk with somebody who likes the survivor, one between two others, and the console.
func _shots(to: String) -> void:
	var one := one_who("settles", HALL, 660.0, {temper = 0.1, work = "Nurse, Ward 6"})
	var other := one_who("settles", HALL, 740.0, {temper = 0.1}, "apt_2408")
	var man := soldier(300.0)
	for who: Soldier in [one, other, man]:
		who.memory.met = true
		if who is Folk:
			who.set_light(true)
	one.facing = 1.0
	other.facing = -1.0
	one.mind.opinions.remember("fed", "player")
	one.mind.opinions.remember("fought", "player")
	one.mind.opinions.remember("robbed", "player", "saw", other.id_of(), "", -12.0)
	other.mind.opinions.remember("robbed", "player")
	game.factions.all.military.standing = 0.42
	var social := alife.social
	social.begin(one, other, SocialTalk.between(game, one, other, "deep"))
	await wait(1.2)
	await _take(to, "talk_of_others")
	social.talking.clear()
	one.use(game)
	await wait(1.0)
	await _take(to, "talk")
	if Conversation.current(game):
		Conversation.current(game).close()
	var phone := game.inventory.find("phone")
	game.bag_screen.open()
	await wait(0.3)
	game.bag_screen._open_phone(phone)
	await wait(0.4)
	await _take(to, "phone_home")
	game.bag_screen.page.app = "Info"
	await wait(0.4)
	await _take(to, "phone_contacts")
	game.bag_screen.page.message = 2
	await wait(0.4)
	await _take(to, "phone_contact")
	game.bag_screen.page.message = -1
	var page: PhonePage = game.bag_screen.page
	page.click(page.buttons()["tab Factions"].get_center())
	check("a click opens the other tab", page.tab == "Factions" and page._texts().size() == 1)
	await wait(0.4)
	await _take(to, "phone_factions")
	game.bag_screen.close()
	await wait(0.3)


func _take(to: String, file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, file])
