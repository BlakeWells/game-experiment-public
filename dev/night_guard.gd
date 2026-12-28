extends "res://dev/police.gd"
## Development only: the night guard of floor 20, see NightGuard. After `--`: a part to run only that, or a folder for pictures
## (those need a screen).

const ALL_OF_IT := ["dealt", "watches", "rounds", "checks_in", "finds_food", "stairs_job", "hungry", "known", "criminal", "soldiers", "ordered", "crew", "day"]
const NORTH := "hall_20_north"

var guard: NightGuard
var about := {}


func _ready() -> void:
	SaveGame.file = "user://night_guard_test.save"
	Briefing.happens = false
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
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
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	squad_waits = true
	post = Building.place(Police.post())
	about = alife.person(NightGuard.ID).data.duplicate(true) if alife.person(NightGuard.ID) else {}
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if "/" in what:
		folder = what
		await _pictures()
	else:
		for part: String in ALL_OF_IT:
			if what == "" or part in what.split(","):
				seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
				if part != "dealt":
					_on_duty()
				await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## He and the three officers, at two in the afternoon of the second day, all of them with full stomachs.
func _on_duty() -> void:
	_set_up(2)
	alife.stops = Stops.new(game)
	mimic.place = Building.place("stairs_26")
	game.clock.hour = 14.0
	guard = alife.add(about) as NightGuard
	alife._comes(guard)
	guard.enter(Building.place(NORTH), 1300.0)
	guard.needs.levels.merge({"food": 0.95, "water": 0.95, "rest": 0.9}, true)
	guard.living()._ate = true
	alife.social.know_their_own()
	for one: Folk in alife.people:
		alife.social._next[one.id_of()] = INF
	for one: Officer in [first, second]: # out of the way
		one.enter(Building.place("apt_2107"), 700.0)
		alife.band_of(one).want(Band.Wants.REST)
		alife.band_of(one)._think = 1e9


## Nothing is due but this.
func _only(deed: String) -> void:
	guard.living().stop()
	for other: String in ["guard_round", "check_in"]:
		guard.living().did(other)
	guard.living().done_at.erase(deed)


func _dealt() -> void:
	var one := alife.person(NightGuard.ID)
	check("a new game has him: %s, %s, %d rounds" % [one.called, one.data.home, (one as NightGuard).rounds_left()], one is NightGuard and one.can_shoot() and one.is_out() and one.called == "Samuel Whitlock")
	check("he looks like security (%s)" % str(Wardrobe.worn_by("guard")), Names.describe(one) == NightGuard.SEEN_AS and Wardrobe.worn_by("guard").jacket == "guard_vest")
	check("my detective's coat knows his name", Names.knows(one))
	var before := Flats.where.duplicate()
	var seed_before := Flats.seed_now
	var chosen := Careers.chosen
	var rooms := {}
	for i in 80:
		Careers.begin({chosen = Careers.PLAYED[i % Careers.PLAYED.size()], woman = false, look = {}, seed = 100 + i})
		var files := Flats.where.values()
		if files.any(func(file: String) -> bool: return files.count(file) > 1) or not Careers.PLAYED.all(func(id: String) -> bool: return id == "criminal" or Flats.flat_of(id) in files) or not Flats.FIRST.all(func(file: String) -> bool: return file in files):
			check("game %d: a flat is missing or stands twice" % (100 + i), false)
		for some: bool in [false, true]:
			Civilians.only_some = some
			var his := Civilians.roll().filter(func(entry: Dictionary) -> bool: return entry.career == "guard")
			if his.size() != 1 or not Building.ROOMS[his[0].home][1] in Building.HALLS[20] or his[0].gun != "p12" or not Residents.has_id(his[0]):
				check("game %d%s: he is not on 20" % [100 + i, " with few people" if some else ""], false)
			else:
				rooms[his[0].home] = true
		Civilians.only_some = false
	Careers.begin({chosen = chosen, woman = false, look = {}, seed = seed_before})
	check("the deal is the same again", Flats.where == before)
	check("in 80 games he always lives on 20, armed and with an ID, behind different doors (%s)" % str(rooms.keys()), rooms.size() > 2)


func _watches() -> void:
	_only("")
	var at := {}
	var ways := {}
	var took := goes(700.0, func() -> bool:
		ways[guard.waiting_motion()] = true
		if guard.living().job.get("deed", "") == "stand_watch" and guard.living().job.has("busy") and alife.band_of(guard).wants == Band.Wants.DO: # not after a noise
			at[guard.living().job.x] = true
		return at.size() > 1)
	check("he stands at the scanner and outside the NYPD by turns (%.0f s): %s" % [took, str(at.keys())], at.size() == 2)
	check("and it says so: %s" % Behavior.of(game, guard).doing, Behavior.of(game, guard).doing.begins_with("Standing guard"))
	check("he crosses his arms now and then: %s" % [ways.keys()], ways.has("stands"))
	check("without a gun in his hands", not guard.shows_gun())


func _rounds() -> void:
	_only("guard_round")
	var seen := {}
	guard.living().choose()
	var took := goes(500.0, func() -> bool:
		if guard.does == Soldier.Does.LISTENS:
			seen[guard.place] = true
		return not guard.living().is_due("guard_round", 1.0))
	check("a round goes through all four halls (%.0f s, %d)" % [took, seen.size()], seen.size() == 4)


func _checks_in() -> void:
	game.resume(post, 1300.0)
	await wait(0.2)
	game.clock.hour = 16.0 # she is up
	third.enter(post, 1300.0)
	third.start(Soldier.Does.STANDS)
	_rests(third)
	_only("check_in")
	alife.armory.left.p12 = 28 # as much as there is once the officers have filled their pistols
	for node: Node in game.place_called(guard.living().home_path()).get_children():
		if node is Stash:
			node._fill()
			node.items.fill(null)
	guard.kit.loose = 0
	guard.kit.rounds = 5
	guard.pack.erase("beans")
	guard.counts()
	for node: Node in game.place_called(Police.storage()).get_children():
		if node is Stash and not node is Corpse and null in node.items:
			node.items[node.items.find(null)] = Item.new("beans")
			break
	guard.mind.senses.notice(Mind.IT, Building.place("hall_21_north"), 500.0, "saw")
	guard.mind.senses.knows[Mind.IT].at = game.traces.now() - 2.0
	var before := game.speech.history.size()
	for i in 20: # with nothing to eat he now and then goes through his own flat first
		guard.living().choose()
		if guard.living().job.get("deed", "") == "check_in":
			break
	var took := goes(200.0, func() -> bool: return guard.living().job.get("deed", "") == "check_in" and guard.living().job.has("asked"))
	check("he goes in to them (%.0f s), %s" % [took, guard.place.get_file()], guard.place == post)
	for i in 40:
		if game.speech.is_in_exchange(guard):
			await wait(1.0)
	for line: Speech.Heard in game.speech.history.slice(before):
		print("     ", line.name, ": ", line.words)
	check("they know what he saw", third.mind.senses.last_known(Mind.IT).get("place", "") == Building.place("hall_21_north"))
	check("he gets rounds (%d) and something to eat (%d)" % [guard.rounds_left(), guard.kit.rations], guard.rounds_left() == 17 and guard.kit.rations == 1)
	check("their locker is empty, so he goes to look for food: %s" % str(guard.memory.get("police_job", {})), guard.memory.get("police_job", {}).get("what", "") == "food")


func _finds_food() -> void:
	_only("")
	guard.memory.police_job = {what = "food", until = game.traces.now() + 14.0, found = [], rooms = 0}
	var room := ""
	for each: String in ["apt_2001", "apt_2002", "apt_2006"]:
		if each != about.home:
			room = each
			game.building.doors[Building.place(each)] = 0
			for node: Node in game.place_called(Building.place(each)).get_children():
				if node is Stash and not node is Corpse:
					node._fill()
					if null in node.items:
						node.items[node.items.find(null)] = Item.new("beans")
	guard.living().choose()
	var took := goes(1500.0, func() -> bool: return DeedsOfNightGuard.PoliceJob.is_over(guard.memory.get("police_job", {found = [], rooms = 9})))
	check("he goes through flats for them (%.0f s): %s" % [took, str(guard.memory.get("police_job", {}))], guard.memory.has("police_job") and guard.memory.police_job.found.size() > 0)
	var found: int = guard.memory.get("police_job", {}).get("found", []).size()
	took = goes(500.0, func() -> bool: return not guard.memory.has("police_job"))
	var lie := 0
	for node: Node in game.place_called(Police.storage()).get_children():
		if node is Stash and not node is Corpse:
			lie += node.items.filter(func(item: Item) -> bool: return item != null and item.id in Civilian.FOOD + ["water"]).size()
	check("and puts it into their locker (%.0f s): %d of %d" % [took, lie, found], found > 0 and lie >= found)


func _stairs_job() -> void:
	_only("")
	guard.memory.police_job = {what = "stairs", until = game.traces.now() + 14.0, found = [], rooms = 0}
	guard.living().choose()
	var took := goes(200.0, func() -> bool: return guard.living().job.has("busy") and guard.place.get_file().begins_with("stairs_20"))
	check("he stands at the stairs for them (%.0f s)" % took, guard.place == Building.place("stairs_20"))
	took = goes(400.0, func() -> bool: return not guard.memory.has("police_job"))
	check("until it is done (%.0f s)" % took, took > 100.0 and not guard.memory.has("police_job"))


func _hungry() -> void:
	_only("")
	guard.pack.clear()
	guard.counts()
	guard.needs.levels.food = 0.3
	guard.living().been_through.clear()
	for node: Node in game.place_called(guard.living().home_path()).get_children():
		if node is Stash:
			node._fill()
			node.items.fill(null)
	guard.living().choose()
	check("with nothing left to eat he goes out for it: %s" % Behavior.of(game, guard).doing, guard.living().job.get("deed", "") == "search")
	guard.living().hungry_since = game.traces.now() - 100.0
	guard.living()._think_over(guard)
	check("and he does not begin to rob or wander", guard.living().way == "stands_guard" and guard.living().band.home == about.home)


func _known() -> void:
	guard.enter(Building.place(NORTH), 700.0)
	first.enter(Building.place(NORTH), 500.0)
	first.facing = 1.0
	first.mind.watch(STEP)
	check("an officer sees him and lets him be", not alife.custody.may_take(guard, first) and not alife.stops.may_stop(guard, first) and first.mind.opinions.of(guard.id_of()) >= Opinions.LIKES)
	guard.start(Soldier.Does.AIMS)
	alife.stops._minds_guns()
	check("also with the pistol out", guard.shows_gun() and not alife.stops.is_armed(guard) and not alife.is_hostile(first, guard) and not alife.is_hostile(guard, first))


func _criminal() -> void:
	var he := alife.add(Outlaw.ENTRY.merged({home = "apt_2408"})) as Outlaw
	alife._comes(he)
	he.enter(Building.place(NORTH), 700.0)
	guard.enter(Building.place(NORTH), 1000.0)
	guard.facing = -1.0
	check("the criminal does not hold him up", not DeedsOfOutlaw.HoldUp.may_rob(he.living(), he, guard))
	guard.set_light(true)
	he.set_light(true)
	guard.mind.senses.notice(he.id_of(), he.place, he.x)
	guard.mind.senses.knows[he.id_of()].has_it = true
	he.start(Soldier.Does.STANDS)
	check("he does nothing to a man who stands there", not alife.is_hostile(guard, he))
	he.start(Soldier.Does.AIMS)
	check("but he goes for one who holds a gun in his hall", alife.is_hostile(guard, he))
	var victim := _person(NORTH, 560.0, {pack = ["water"]})
	alife.band_of(victim)._think = 90.0
	he.facing = -1.0
	alife.stops.begins(victim, he)
	var took := goes(25.0, func() -> bool: return guard.is_in_fight() or guard.kit.rounds < 12)
	check("also when he sees him rob somebody (%.0f s): %s" % [took, Behavior.of(game, guard).doing], guard.is_in_fight() or guard.kit.rounds < 12)


func _soldiers() -> void:
	var man: Soldier = squad.men[0] if squad.men else null
	check("the soldiers want his ID like anybody's, and he has one", Residents.has_id(guard.data))
	if man == null:
		return
	guard.start(Soldier.Does.AIMS)
	man.mind.senses.be_told(guard.id_of(), guard.place, guard.x, 1.0)
	squad.gun_law._mind_others()
	check("they do not shoot at him for the pistol", not squad.rescue.wanted.has(guard.id_of()))


func _ordered() -> void:
	game.resume(Building.place(NORTH), 700.0)
	await wait(0.2)
	guard.enter(Building.place(NORTH), 760.0)
	guard.living().stop()
	if not alife.orders.takes_orders(guard): # Orders goes by `obeys`, since the new list of orders
		check("a detective can give him orders, which this version does not know yet", guard.data.get("obeys", "") == "police" and guard.may_come())
		return
	check("a detective can give him orders", alife.orders.takes_orders(guard) and guard in alife.orders._crew())
	var tree: Dictionary = game.findings.talk_of(guard, guard.talk()) if game.findings.has_method("talk_of") else guard.talk()
	check("also in the talk", "search" in str(tree).to_lower() or "food" in str(tree).to_lower())
	print("     ", guard.words().hello, " / ", guard.words().who)
	alife.orders.give("stay", [guard])
	check("he stays where he is told to", alife.partners.has(guard) and alife.orders.order_of(guard).get("what", "") == "stay")
	alife.orders.give("food", [guard])
	check("he goes and looks for food: %s" % Behavior.of(game, guard).doing, alife.orders.order_of(guard).get("what", "") == "food")
	alife.orders.give("home", [guard])
	check("and back to what he did", not alife.partners.has(guard) and guard.living().way == "stands_guard" and guard.living().band.home == about.home)
	alife.orders.give_plan({what = "guard", floor = 20, place = "hall_20_south", x = 600.0, hours = 3.0, after = "base"}, [guard])
	var order: Dictionary = alife.orders.order_of(guard)
	check("he takes one with a place and a time: %s" % order.get("place", ""), order.get("place", "").get_file().get_basename() == "hall_20_south" and is_equal_approx(order.get("until", 0.0), game.traces.now() + 3.0))
	guard.living().stop()
	var there := 0.0
	for i in 38: # a quarter of an hour each: three hours there, and up to six at the base to report to me
		game.clock.hour = fposmod(game.clock.hour + 0.25, 24.0)
		guard.living().skip(0.25, game.clock.hour)
		alife.orders.run(99.0)
		there += 0.25 if guard.place == Building.place("hall_20_south") else 0.0
		if not alife.partners.has(guard):
			break
	check("he stands there for about three hours (%.2f)" % there, there > 2.7 and there < 3.6)
	check("then he is back on duty: %s" % Behavior.of(game, guard).doing, not alife.partners.has(guard) and guard.living().way == "stands_guard" and guard.living().band.home == about.home)
	Careers.chosen = "office"
	check("nobody else can", not alife.orders.takes_orders(guard))
	Careers.chosen = "police"


## The Lieutenant asks him to sleep in the crew's room, and a detective can as well.
func _crew() -> void:
	var barracks := Building.place(Building.NYPD.beds.room)
	guard.enter(post, 1200.0)
	third.enter(post, 1140.0)
	guard.memory.erase("was_asked_in")
	var lines: Array = Deeds.of("check_in")._talks(guard.living(), guard, third)
	for line: Array in lines:
		print("     ", line[0].called, ": ", line[1])
	check("the Lieutenant asks him", lines.any(func(line: Array) -> bool: return line[1] in NightGuardTalk.STAY_WITH_US))
	await wait(0.1)
	check("and he does", guard.is_in_crew() and guard.living().way == "stands_guard" and not guard in alife.custody.guests())
	check("the base still belongs to the officers", alife.holder_of(post) != alife.band_of(guard))
	var bed: Array = alife.band_of(guard)._bed_for(guard)
	check("his bed is in the crew's room: %s" % [bed], bed and bed[0] == barracks)
	game.clock.hour = 6.5
	guard.needs.levels.rest = 0.2
	alife.band_of(guard).want(Band.Wants.REST)
	var took := goes(400.0, func() -> bool: return guard.place == barracks and guard.does == Soldier.Does.SLEEPS)
	check("he sleeps there (%.0f s, %s)" % [took, guard.place.get_file()], guard.place == barracks and guard.does == Soldier.Does.SLEEPS)
	game.clock.hour = 14.0
	guard.start(Soldier.Does.STANDS)
	guard.leaves_crew()
	check("a detective sends him home again", guard.living().band.home == about.home and not guard.is_in_crew())
	check("and can ask him back", guard.may_join_crew() and NightGuardTalk.ASK_IN in str(alife.orders.talk_of(guard, guard.talk())))
	guard.joins_crew()
	guard.living().stop()
	guard.living().choose()
	check("he keeps doing his rounds: %s" % [guard.living().job.get("deed", "")], guard.living().job.get("deed", "") in ["stand_watch", "guard_round", "check_in", "eat", "search", "fetch"])
	guard.leaves_crew()


## A whole day of it, seen by nobody.
func _day() -> void:
	game.resume(Building.place("apt_2506"), 600.0)
	await wait(0.2)
	var did := {}
	for i in 24:
		game.clock.hour = fposmod(game.clock.hour + 1.0, 24.0)
		guard.living().skip(1.0, game.clock.hour)
		var stats: Array = [guard.does == Soldier.Does.SLEEPS, guard.place.get_file().get_basename()]
		did[str(stats)] = did.get(str(stats), 0) + 1
	print("     ", did)
	check("a day of his at once", did.size() > 2 and guard.is_fit() and guard.living().band.home == about.home)


func _pictures() -> void:
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	_on_duty()
	_rests(third)
	var hall := Building.place(NORTH)
	game.resume(hall, 800.0)
	await wait(0.3)
	game.level.set_power(true)
	alife.set_process(true)
	for shot: Array in [["scanner", 640.0, 830.0, 1], ["door", 978.0, 830.0, 0]]:
		guard.enter(hall, shot[1])
		guard.memory.stood_at = shot[3]
		_only("")
		guard.living().choose()
		game.survivor.world_x = shot[2]
		await wait(4.0)
		game.survivor.facing = signf(guard.x - shot[2])
		await wait(0.3)
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await _picture(folder.path_join(shot[0] + ".png"))
		RenderingServer.render_loop_enabled = false
