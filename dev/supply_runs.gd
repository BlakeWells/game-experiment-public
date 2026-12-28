extends "res://dev/soldiers.gd"
## Development only: what the soldiers live on. Reyes and her two trips a day, the checkpoint that moves down with them, and
## the one kit for blood tests. After `--`: "runs", "moves", "kit", "asks" (more for the people with them, and
## what the medic needs), "engines" (generators and their plugs), "fetch" (something runs out) or a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://supply_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else "runs"
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	if what in ["runs", "moves", "kit", "asks", "engines", "fetch", "tours", "mains"]:
		game.clock.running = false
		squad.set_process(false)
		game.flight.set_process(false)
		game.factions.set_process(false)
		mimic.set_process(false)
		call("_" + what)
	else:
		await _look(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## They have their camp on 26, with the power on and every door there done.
func _camp(day := 14, hour := 8.5) -> void:
	game.building.chained = true
	at(day, hour)
	game.building.army_rope = true
	game.building.camp = true
	squad.sweep.secured = {Sweep.TOP: true, 26: true}
	squad.sweep._make_theirs(26)
	squad.sweep.floors = [26]
	squad.sweep._since = {26: game.traces.now()}
	squad.sweep._round_at = INF
	squad._generator().start_for(game, Building.place(Building.GENERATORS[26][0]))
	squad._go(Squad.Task.CAMP)
	squad._settle_men()
	run(1.0)


## Hours go by a few minutes at a time, so that nobody skips anything, with some seconds for whoever has to walk.
func _let_pass(hours: float, until := Callable(), walks := 6.0) -> void:
	var left := hours
	while left > 0.0 and not (until.is_valid() and until.call()):
		game.clock.advance(minf(left, 0.1))
		left -= 0.1 + run(walks) / 180.0


func _total(what: String) -> int:
	var many: int = squad.supplies.stock[what] + squad.supplies.cargo.get(what, 0) + squad.supplies.baggage.get(what, 0)
	for number: int in Building.SHAFT_AT:
		many += squad.supplies.lies(number, what)
	for man in squad.men:
		many += man.kit.get(what, 0)
	return many


## In their camp they notice by themselves that the generator runs and the lamps do not.
func _mains() -> void:
	_camp()
	var mains := game.mains
	mains.break_at_once(1)
	check("another cabinet is nothing they see from the camp", not squad.sweep._sits_in_the_dark())
	mains.break_at_once(0)
	check("without its own floor 26 is dark", not game.building.live[26])
	var took := 0
	while mains.broken() and took < 300:
		run(1.0)
		took += 1
	check("they go from their camp and repair both (%d s)" % took, mains.broken().is_empty() and game.building.live[26])
	run(60.0)
	check("and are back in their camp", squad.task == Squad.Task.CAMP and squad.men.all(func(man: Soldier) -> bool: return man.place == Building.place("hall_26_north")))


func _runs() -> void:
	at(14, 6.5)
	var full := Supplies.STOCK
	var fire: int = Supplies.AT_FIRE.rations
	check("the helicopter comes with what it should have", squad.supplies.stock.flashbangs == 6 and squad.supplies.stock.magazines == 10 and squad.supplies.stock.rations == full.rations - fire and squad.supplies.stock.water == full.water - Supplies.AT_FIRE.water)
	_camp(14, 7.6)
	squad.supplies._went = 14 * 2 - 1
	for man in squad.men: # they have used up everything
		man.kit.merge({flashbangs = 0, magazines = 0, rations = 0, water = 0}, true)
	var had := squad.supplies.stock.duplicate()
	var bangs := _total("flashbangs")
	var pilot := squad.pilot
	_let_pass(1.0, squad.supplies.is_out)
	check("she sets out at eight", squad.supplies.is_out() and absf(game.clock.hour - 8.0) < 0.25)
	run(200.0, func() -> bool: return squad.supplies.step == Supplies.Step.THERE)
	var arrived := game.traces.now()
	check("she comes down to them", pilot.place == Building.place(Squad.WINDOW[0]) and squad.supplies.step == Supplies.Step.THERE)
	print("      carries %s" % squad.supplies.in_words(squad.supplies.cargo))
	check("with two flashbangs, three rations and three magazines", squad.supplies.cargo.flashbangs == 2 and squad.supplies.cargo.rations == 3 and squad.supplies.cargo.magazines == 3)
	check("which are gone from the helicopter", had.flashbangs - squad.supplies.stock.flashbangs == 2 and had.magazines - squad.supplies.stock.magazines == 3 and squad.supplies.stock.rations <= had.rations - 2)
	run(20.0)
	check("they take it out of the boxes", squad.men.reduce(func(all: int, man: Soldier) -> int: return all + man.kit.flashbangs, 0) + squad.supplies.lies(26, "flashbangs") == 2 and squad.supplies.cargo.values().max() == 0)
	check("nothing comes from nowhere", _total("flashbangs") == bangs)
	check("nobody takes the helicopter meanwhile", not squad.craft_guard.keeps_busy() and pilot.place != Squad.ROOF)
	_let_pass(1.5, func() -> bool: return squad.supplies.step == Supplies.Step.BACK)
	var stayed := game.traces.now() - arrived
	print("      stayed %.2f h" % stayed)
	check("she stays for an hour", absf(stayed - 1.0) < 0.12)
	run(120.0, func() -> bool: return not squad.supplies.is_out())
	check("and is at her helicopter again", pilot.place == Squad.ROOF and not squad.supplies.is_out() and (not game.building.shaft_rope or squad.task == Squad.Task.SEARCH))
	_let_pass(3.0)
	check("once in the morning only", not squad.supplies.is_out())
	at_hour(19.9)
	_let_pass(1.0, squad.supplies.is_out)
	check("and once at night", squad.supplies.is_out() and absf(game.clock.hour - 20.0) < 0.25)
	run(200.0, func() -> bool: return squad.supplies.step == Supplies.Step.THERE)
	var before := _total("rations")
	SaveGame.write(game)
	var kept := squad.to_save()
	squad.from_save(kept)
	run(0.5)
	check("a saved game has her back on the roof, and loses nothing", pilot.place == Squad.ROOF and not squad.supplies.is_out() and _total("rations") == before)
	# it comes
	at_hour(20.2)
	squad.supplies._went -= 1
	run(200.0, func() -> bool: return squad.supplies.step == Supplies.Step.THERE)
	squad._fall_back()
	run(1.0)
	check("when they run she runs too", squad.supplies.step == Supplies.Step.BACK or pilot.place == Squad.ROOF)
	run(120.0, func() -> bool: return not squad.supplies.is_out())
	check("up to the helicopter", pilot.place == Squad.ROOF and not squad.supplies.is_out())
	# hours at once
	_camp(18, 6.0)
	squad.supplies._went = 18 * 2 - 1
	had = squad.supplies.stock.duplicate()
	game.clock.advance(16.0)
	run(0.5)
	print("      %s after 16 hours, they have %s" % [squad.supplies.stock, squad.men.map(func(man: Soldier) -> Dictionary: return man.kit)])
	check("she did both trips while the survivor slept", squad.supplies._went == 18 * 2 + 1 and squad.supplies.stock.rations < had.rations and pilot.place == Squad.ROOF)
	check("and nobody starved", squad.men.all(func(man: Soldier) -> bool: return man.needs.levels.food > 0.25 and man.needs.levels.water > 0.25))
	# the player helps themselves
	var box := squad.supplies.box(squad.rests_on(), "rations")
	check("the boxes stand there", box != null and Checkpoint.is_there(game, squad.rests_on()))
	# killed below
	squad.supplies.send_now()
	if not squad.supplies.is_out():
		squad.supplies._sets_out()
	run(200.0, func() -> bool: return squad.supplies.step == Supplies.Step.DOWN and pilot.place != Squad.ROOF)
	var carried: int = squad.supplies.cargo.get("magazines", 0)
	Fallen.leave(game, pilot)
	var body: Corpse = game.carrion.all().filter(func(one: Object) -> bool: return one.id == "fallen:pilot")[0].body
	check("what she carried lies with her (%d)" % carried, carried == 0 or body.items.any(func(item: Item) -> bool: return item != null and item.id == "mp5_magazine"))


func at_hour(hour: float) -> void:
	while absf(game.clock.hour - hour) > 0.16:
		game.clock.advance(0.15)
		run(0.1)


func _moves() -> void:
	_camp(14, 8.0)
	squad.supplies._went = 14 * 2 + 9 # she stays up there for this
	for man in squad.men: # they know the survivor, and like them
		man.memory.met = true
		man.mind.opinions.remember("fed", "player", "me", "", "", 60.0)
	check("they rest on 26 first", squad.rests_on() == 26)
	_let_pass(6.0, squad.sweep.is_scouting, 3.0)
	print("      scouts at %.1f h: %s" % [game.clock.hour, squad.sweep._looks_at_floors])
	check("before they move they scout two floors, together as nobody needs them", squad.sweep.is_scouting() and squad.sweep._looks_at_floors == [25, 24] and not squad.sweep.solo)
	run(1200.0, func() -> bool: return squad.task == Squad.Task.CAMP)
	check("and come back", squad.task == Squad.Task.CAMP and squad.sweep._scouted.has(24) and squad.leader().place == Building.place("hall_26_north"))
	var began: float = squad.sweep._since[26]
	_let_pass(24.0, func() -> bool: return squad.sweep._since.has(25), 12.0)
	print("      %s, engines %s" % [squad.objectives.words(), squad.sweep.engines])
	print("      moves after %.1f h" % (game.traces.now() - began))
	check("then they move", squad.sweep._since.has(25))
	run(900.0, func() -> bool: return game.building.posts.has(25))
	check("the checkpoint goes up beside the elevator", game.building.posts.has(25) and squad.rests_on() == 25)
	var notes := game.get("left_notes") as Object
	if notes: # for somebody they think well of, see _knows_me
		check("a note at the old one says where to", notes.to_save().any(func(one: Dictionary) -> bool: return one.place == Building.place("hall_26_north") and "25" in one.text))
		print("      %s" % [notes.to_save()])
	run(30.0)
	squad.sweep.solo = true
	var medic := squad.called("james")
	run(60.0)
	check("the medic holds it (%s)" % Building.short(medic.place), medic.place == Building.place("hallway"))
	squad._doors_left = 0
	squad._door = ""
	squad.sweep.floors.append(25)
	squad.sweep._engine = false
	run(1200.0, func() -> bool: return squad.task == Squad.Task.CAMP)
	run(10.0)
	print("      %s: %s" % [Squad.Task.keys()[squad.task], squad.men.map(func(man: Soldier) -> String: return "%s %d" % [Building.short(man.place), man.x])])
	check("and there they rest", squad.task == Squad.Task.CAMP and squad.men.all(func(man: Soldier) -> bool: return man.place == Building.place("hallway")))
	check("the table stands there, and no longer on 26", Checkpoint.is_there(game, 25) and not Checkpoint.is_there(game, 26))
	var kept := squad.to_save()
	squad.from_save(kept)
	run(0.5)
	check("also in a saved game", squad.rests_on() == 25 and squad.men.all(func(man: Soldier) -> bool: return man.place == Building.place("hallway")) and squad.sweep._since.has(25))
	squad.supplies._went = -1
	squad.supplies.send_now()
	run(300.0, func() -> bool: return squad.supplies.step == Supplies.Step.THERE)
	check("Reyes finds them down there", squad.pilot.place == Building.place("hallway"))
	run(10.0)
	print("      left in her bag: %s" % squad.supplies.cargo) # ammunition and bandages go back up when their box is full
	check("and fills those boxes", ["rations", "water", "spark_plugs"].all(func(what: String) -> bool: return squad.supplies.cargo.get(what, 0) == 0))
	at_hour(fposmod(game.clock.hour + 2.0, 24.0))
	run(200.0, func() -> bool: return not squad.supplies.is_out())
	check("and gets home from there", squad.pilot.place == Squad.ROOF)


func _kit() -> void:
	_camp(14, 9.0)
	squad.supplies._went = 14 * 2
	var kit := squad.test_kit
	var medic := squad.called("james")
	var wells := squad.called("conner")
	check("the medic carries the kit", kit.at == TestKit.At.WITH and squad.screening.has_kit(medic) and not squad.screening.has_kit(wells))
	squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
	squad.screening.begin()
	squad.screening._took_blood(medic)
	run(60.0, func() -> bool: return kit.at == TestKit.At.TABLE)
	check("after the needle the box stands on the table", kit.is_on_table(26) and squad.rests_on() == 26)
	check("and he can read it from there", squad.screening.has_kit(medic))
	var kept := squad.to_save()
	squad.from_save(kept)
	run(0.5)
	check("a saved game still has it there", kit.is_on_table(26) and squad.screening.stage == Screening.Stage.WAITS)
	_let_pass(Screening.TAKES + 0.3, Callable(), 2.0)
	medic = squad.called("james")
	check("it gets done", squad.screening.is_ready() and squad.screening.has_result_for(medic))
	squad.screening.read_by(medic)
	run(60.0, func() -> bool: return kit.at == TestKit.At.WITH)
	check("then he takes it along again", kit.at == TestKit.At.WITH and kit.holder == "james")
	# he dies with it
	medic.enter(Building.place("hall_26_north"), 700.0)
	squad.bury(medic)
	run(3.0)
	var body: Corpse = game.carrion.all().filter(func(one: Object) -> bool: return one.id == "fallen:james")[0].body
	check("it lies with his body", kit.is_lost() and body.items.any(func(item: Item) -> bool: return item != null and item.id == TestKit.ITEM))
	wells = squad.called("conner")
	squad.screening.stage = Screening.Stage.DUE
	check("nobody else can test", not squad.screening.can_draw(wells) and "body" in squad.needle_at(wells))
	print("      \"%s\"" % squad.needle_at(wells))
	kept = squad.to_save()
	squad.from_save(kept)
	check("also in a saved game", kit.is_lost())
	var slot: int = body.items.find_custom(func(item: Item) -> bool: return item != null and item.id == TestKit.ITEM)
	game.inventory.take(body.items, slot)
	check("the survivor can bring it", wells.has_test_kit())
	wells.take_test_kit()
	check("and then he tests", squad.screening.can_draw(wells) and not game.inventory.has(TestKit.ITEM))


## Somebody who stays with the soldiers, with empty pockets.
func _stays_with_them(number: int, x: float) -> Civilian:
	var one := game.alife.add({id = "line_%d" % number, called = "Dana Reed", name = "Dana Reed", side = "survivors", place = Building.place(Squad.WINDOW[0]), x = x, home = "", pack = [], does = "settles", sleeps = [23.0, 5.0], loud = 0.1, careful = 0.2, temper = 0.3, papers = true}) as Civilian
	game.alife._comes(one)
	one.enter(Building.place(Squad.WINDOW[0]), x)
	squad.rescue._take_along(one, squad.leader())
	squad.rescue.with[one.id_of()].sampled = true
	squad.rescue.with[one.id_of()].result_at = INF
	one.needs.levels.food = 0.9
	one.needs.levels.water = 0.9
	return one


## Like `run`, with everybody else living on as well.
func _live(seconds: float, until := Callable()) -> bool:
	while seconds > 0.0 and not (until.is_valid() and until.call()):
		game.alife._process(0.1)
		seconds -= run(0.1)
		for line: Array in squad.radio._talk:
			if ("Bring" in line[1] or _heard.size() % 2 == 1) and not line[1] in _heard: # not their other calls
				_heard.append(line[1])
	return until.is_valid() and until.call()


var _heard := []


func _asks() -> void:
	game.alife.set_process(false)
	at(14, 11.0)
	_camp(14, 12.0)
	var supplies := squad.supplies
	supplies._went = 14 * 2
	var all := _total("bandages")
	check("the box for the medic is empty, so they ask for it", _live(60.0, func() -> bool: return supplies.order.get("bandages", 0) == 3 and supplies.order.get("disinfectant", 0) == 1))
	_live(12.0)
	print("      %s" % [_heard])
	check("over the radio, and she answers", _heard.size() == 2 and "bandages" in _heard[0] and "next run" in _heard[1])
	_heard.clear()
	_live(20.0)
	check("once", _heard.is_empty())
	var people := []
	for i in 3:
		people.append(_stays_with_them(i, squad.leader().x + 60.0 + 40.0 * i))
	check("three more people: three more rations", not _live(3.0, func() -> bool: return supplies.is_out()) and supplies.wanted().get("rations", 0) == 3)
	game.clock.advance(0.6)
	check("and they ask for them", _live(60.0, func() -> bool: return supplies.order.get("rations", 0) == 3 and supplies.order.get("water", 0) == 3))
	_live(12.0)
	print("      %s" % [_heard])
	check("with the reason", _heard.any(func(line: String) -> bool: return "Three more people to feed" in line))
	var kept := squad.to_save()
	squad.from_save(kept)
	check("a saved game keeps what they asked for", supplies.order.get("rations", 0) == 3)
	check("she does not come before the evening", not supplies.is_out())
	# the evening
	at_hour(20.0)
	_live(200.0, func() -> bool: return supplies.step == Supplies.Step.THERE)
	print("      carries %s" % supplies.in_words(supplies.cargo))
	check("she brings what they asked for on top", supplies.cargo.rations == 6 and supplies.cargo.water == 7 and supplies.cargo.bandages == 3 and supplies.cargo.flashbangs == 2)
	if Item.ALL.has("blood_bag"):
		check("and a bag of blood", supplies.cargo.blood_bags == 1)
	_live(20.0)
	await get_tree().process_frame
	check("into the box on the table", supplies.lies(26, "bandages") == 3 and supplies.box(26, "bandages").is_known())
	check("nothing comes from nowhere", _total("bandages") == all)
	for one: Civilian in people:
		one.needs.levels.food = 0.5
		one.needs.levels.water = 0.5
	var fed := _live(150.0, func() -> bool: return people.all(func(one: Civilian) -> bool: return one.needs.levels.food > 0.6 and one.needs.levels.water > 0.6))
	print("      %s, in the box %d" % [people.map(func(one: Civilian) -> String: return "%.2f %.2f %s" % [one.needs.levels.food, one.needs.levels.water, one.pack]), supplies.lies(26, "rations")])
	check("they eat and drink from it", fed)
	_live(400.0, func() -> bool:
		if supplies.step == Supplies.Step.THERE:
			game.clock.advance(0.02)
		return not supplies.is_out())
	check("she is on the roof again", squad.pilot.place == Squad.ROOF and not supplies.is_out())
	# in between
	_empty_boxes()
	for man in squad.men:
		man.does = Soldier.Does.STANDS
	at(15, 14.0)
	supplies._went = 15 * 2
	people[0].needs.levels.food = 0.2
	_heard.clear()
	check("somebody goes hungry: she comes right away", _live(90.0, supplies.is_out) and _heard.any(func(line: String) -> bool: return "now" in line))
	print("      %s, order %s, rush %s, %s, person %s %s" % [_heard, supplies.order, supplies.rush, Supplies.Step.keys()[supplies.step], people[0].pack, people[0].needs.levels.food])
	_live(200.0, func() -> bool: return supplies.step == Supplies.Step.THERE)
	_live(30.0)
	check("and there is something to eat", people[0].needs.levels.food > 0.4)
	_live(400.0, func() -> bool:
		if supplies.step == Supplies.Step.THERE:
			game.clock.advance(0.02)
		return not supplies.is_out())
	# the medic
	var medic := squad.called("james")
	var wells := squad.called("conner")
	_heard.clear()
	medic.kit.bandages = 0
	_empty_boxes()
	supplies.box(26, "bandages").put_one("bandage")
	wells.needs.levels.health = 0.5
	check("the medic treats somebody", _live(90.0, func() -> bool: return wells.needs.levels.health >= Medics.HEALS_TO - 0.01 and not game.medics.uses(medic)))
	check("with the last bandage", not supplies.has_one("bandage", medic))
	wells.needs.levels.health = 0.5
	supplies._left_at = -INF
	supplies._called_at = -INF
	check("without one he cannot", not _live(6.0, func() -> bool: return game.medics.uses(medic)))
	check("so she is asked to come now", _live(90.0, supplies.is_out))
	print("      %s" % [_heard])
	_live(200.0, func() -> bool: return supplies.step == Supplies.Step.THERE)
	check("and then he can", _live(120.0, func() -> bool: return wells.needs.levels.health >= Medics.HEALS_TO - 0.01))
	# hours at once
	_camp(18, 6.0)
	supplies._went = 18 * 2 - 1
	var had := supplies.stock.duplicate()
	game.clock.advance(16.0)
	_live(1.0)
	print("      %s, before %s, %s" % [supplies.stock, had, people.map(func(one: Civilian) -> String: return "%.2f %.2f %s" % [one.needs.levels.food, one.needs.levels.water, one.pack])])
	check("while the survivor slept nobody with them starved", people.all(func(one: Civilian) -> bool: return one.needs.levels.food > 0.2 and one.needs.levels.water > 0.2))
	check("and it came out of the helicopter", supplies.stock.rations < had.rations and supplies.stock.values().min() >= 0)


func _empty_boxes() -> void:
	for what: String in Supplies.ITEMS:
		while squad.supplies._take_from_box(26, what):
			pass


## Before they move he finds the generator of the next floor, she brings a plug for it, and he starts it.
func _engines() -> void:
	at(14, 6.0)
	_camp(14, 7.0)
	var sweep := squad.sweep
	var to := 24
	game.building.posts[25] = true
	sweep.secured[25] = true
	sweep.floors = [26, 25]
	sweep._since = {26: game.traces.now() - 48.0, 25: game.traces.now() - 17.5}
	sweep._round_at = INF
	sweep.camp_floor = 25
	sweep.engines = {}
	for number: int in [25, 26]:
		sweep.starts_at_once(number)
	squad._settle_men()
	squad.supplies._went = 14 * 2 - 1
	var engine := sweep.engine_of(to)
	engine.stop()
	engine.has_plug = false
	var plugs := _total("spark_plugs")
	_let_pass(9.0, func() -> bool: return sweep.engines.get(to, "") == "no plug", 12.0)
	print("      %.1f h, %s" % [game.clock.hour, sweep.engines])
	check("he finds the generator while he scouts, without a plug", sweep.engines.get(to, "") == "no plug" and sweep.is_scouting())
	run(1200.0, func() -> bool: return squad.task == Squad.Task.CAMP)
	check("and comes back", squad.task == Squad.Task.CAMP and squad.men.all(func(man: Soldier) -> bool: return Checkpoint.floor_at(man.place) == 25))
	check("they know that they need one", sweep.plugs_needed() >= 1)
	_heard.clear()
	_let_pass(3.0, func() -> bool: return squad.supplies.order.get("spark_plugs", 0) > 0 or squad.supplies.is_out(), 3.0)
	check("and ask for it", squad.supplies.order.get("spark_plugs", 0) + squad.supplies.cargo.get("spark_plugs", 0) > 0 or squad.supplies.rush or squad.supplies.step == Supplies.Step.LOADS)
	for i in 60:
		if engine.running:
			break
		_let_pass(0.3, func() -> bool: return engine.running, 12.0)
		if OS.has_environment("DBG"):
			print("  cargo %s, %s" % [squad.supplies.cargo, squad.supplies.box(25, "spark_plugs").items.map(func(item: Item) -> String: return item.id if item else "-")])
			print("  %.1f %s %s order %s rush %s waits %s may %s box %d %s kit %s" % [game.clock.hour, Squad.Task.keys()[squad.task], Supplies.Step.keys()[squad.supplies.step], squad.supplies.order, squad.supplies.rush, sweep.waits_for_plug, squad.supplies._may_go(), squad.supplies.lies(25, "spark_plugs"), sweep.engines, squad.men.map(func(man: Soldier) -> String: return "%s %s %s" % [Building.short(man.place), Soldier.Does.keys()[man.does], man.kit.get("spark_plugs", 0)])])
	print("      day %d, %.1f h, plugs %d of %d, %s" % [game.clock.day, game.clock.hour, _total("spark_plugs"), plugs, sweep.engines])
	check("with it he starts the generator", engine.running and engine.has_plug)
	check("before they live there", sweep.camp_floor == 25 and not sweep.secured.has(to))
	check("after two hours of work (%.2f)" % sweep.engine_work.get(to, 0.0), absf(sweep.engine_work.get(to, 0.0) - Sweep.ENGINE_TAKES) < 0.05)
	check("one plug less", _total("spark_plugs") == plugs - 1)
	_let_pass(30.0, func() -> bool: return sweep.camp_floor == to, 4.0)
	print("      day %d, %.1f h" % [game.clock.day, game.clock.hour])
	check("then they move", sweep.camp_floor == to)
	var kept := squad.to_save()
	squad.from_save(kept)
	check("a saved game knows about them", sweep.engines.get(to, "") == "runs" and sweep.engine_work.get(to, 0.0) > 1.9)


## Something runs out: they are gone for a day, and go on where they were.
func _fetch() -> void:
	at(14, 6.0)
	_camp(14, 12.0)
	game.alife.set_process(false)
	var sweep := squad.sweep
	sweep.floors = [26, 25]
	sweep.camp_floor = 26
	sweep.engines = {26: "runs"}
	squad.supplies._went = 14 * 2
	var clean := _stays_with_them(1, squad.leader().x + 80.0)
	var waits := _stays_with_them(2, squad.leader().x + 130.0)
	squad.rescue.with[clean.id_of()].clean = true
	squad.rescue.with[waits.id_of()].sampled = false
	check("nothing has run out", squad.supplies.out_of() == "" and not squad.must_restock())
	var left_at := game.flight._until
	squad.supplies.stock.water = 0
	_empty_boxes()
	for man in squad.men:
		man.kit.water = 0
	check("no water left anywhere", squad.supplies.out_of() == "water")
	squad.test_kit.at = TestKit.At.TABLE
	squad.test_kit.number = 26
	squad.screening.stage = Screening.Stage.WAITS
	squad.screening._ready_at = game.traces.now() + 1.0
	check("not while a sample is in the box", not squad.must_restock())
	squad.screening.stage = Screening.Stage.NONE
	squad.test_kit.at = TestKit.At.WITH
	squad.test_kit.holder = "james"
	var began := game.traces.now()
	_live(300.0, func() -> bool: return squad._packs_for_more)
	print("      after %.1f h, %s" % [game.traces.now() - began, squad.rescue._up])
	check("else they pack up", squad._packs_for_more)
	check("whoever has no result goes home", not squad.rescue.has(waits) and squad.rescue.has(clean))
	var gone := false
	for i in 9000:
		if i % 500 == 0 and OS.has_environment("DBG"):
			print("  %d %s %s, %s, flight %s %s" % [i, Squad.Task.keys()[squad.task], squad.men.map(func(man: Soldier) -> String: return "%s %d %s" % [Building.short(man.place), man.x, Soldier.Does.keys()[man.does]]), Building.short(clean.place), Flight.State.keys()[game.flight.state], squad.pilot.is_out()])
		game.alife._process(0.1)
		game.flight._process(0.1)
		run(0.1)
		if squad.task == Squad.Task.AWAY:
			gone = true
			break
	print("      %s, gone after %.1f h, back in %.1f h, flown %s" % [Squad.Task.keys()[squad.task], game.traces.now() - began, game.flight._back_at - game.traces.now(), squad.rescue.flown])
	check("they fly", gone and squad.supplies.fetching)
	check("with whoever is clean", clean.called in squad.rescue.flown and game.alife.person(waits.id_of()) != null)
	check("for a day", absf(game.flight._back_at - game.traces.now() - 24.0) < 0.5)
	check("their three days go on after that", absf(game.flight._until - left_at - 24.0) < 0.5)
	var kept := {squad = squad.to_save(), flight = game.flight.to_save()}
	squad.from_save(kept.squad)
	game.flight.from_save(kept.flight)
	check("also in a saved game", squad.supplies.fetching and squad.task == Squad.Task.AWAY)
	for i in 23:
		game.clock.advance(1.0)
		game.flight._process(0.1)
		run(0.1)
	check("nobody is there before that", squad.task == Squad.Task.AWAY)
	for i in 3:
		game.clock.advance(0.5)
		for j in 300:
			game.flight._process(0.1)
			run(0.1)
	print("      %s, %s" % [Squad.Task.keys()[squad.task], squad.supplies.stock])
	check("then they are back, with everything", squad.task != Squad.Task.AWAY and squad.supplies.stock.water >= 16 and squad.supplies.stock.spark_plugs == 3 and squad.supplies.stock.toolboxes == 2 and not squad.supplies.fetching)
	check("and do not begin from the top again", sweep.floors == [26, 25])


## Nobody comes without a flare. Then two of them land a day later, stay for three days and are gone for good.
func _tours() -> void:
	at(1, 20.0)
	game.alife.set_process(false)
	var flight := game.flight
	flight.from_save({})
	squad._go(Squad.Task.AWAY)
	_hours(40)
	check("nobody lands without a flare", flight.state == Flight.State.GONE and squad.task == Squad.Task.AWAY)
	check("a flare calls them", flight.call_in())
	_hours(22)
	check("not before a day is over", squad.task == Squad.Task.AWAY)
	_hours(3)
	check("then two of them land", flight.is_landed() and squad.is_out() and squad.men.size() == 2)
	check("for three days", absf(flight.hours_left() - Flight.STAYS) < 2.0)
	_hours(69)
	print("      day %d, %.1f h, %s, floors %s" % [game.clock.day, game.clock.hour, Squad.Task.keys()[squad.task], squad.sweep.floors])
	check("and stay that long", flight.is_landed())
	check("they got down some floors on their ropes (%d, rigged to %d)" % [squad.sweep.floors.size(), game.building.rigged_to()], squad.sweep.floors.size() >= 2 and game.building.rigged_to() <= 25)
	_hours(6)
	check("then they are gone", squad.task == Squad.Task.AWAY and flight.state == Flight.State.GONE)
	flight.from_save(flight.to_save())
	check("for the next day the ship has nobody else", not flight.would_come() and not flight.call_in())
	_hours(47)
	check("and nobody comes back by themselves", squad.task == Squad.Task.AWAY and flight.state == Flight.State.GONE)
	check("a call by radio brings the next team", flight.call_by_radio(2.0))
	_hours(3)
	check("four of them, who begin at the top again", squad.is_out() and squad.men.size() == 4 and squad.sweep.floors.size() <= 1)
	squad.from_save(str_to_var(var_to_str(squad.to_save())))
	check("a saved game knows all four", squad.men.size() == 4 and squad.landed_with == 4)


func _hours(count: int) -> void:
	for i in count:
		game.clock.advance(1.0)
		for j in 4:
			game.flight._process(0.1)
			run(0.1)
		if OS.has_environment("DBG"):
			print("  %d %.1f %s %s until %.1f comes %.1f back %.1f squad %.1f floors %s" % [game.clock.day, game.clock.hour, Flight.State.keys()[game.flight.state], Squad.Task.keys()[squad.task], game.flight._until, game.flight.team, game.flight._back_at, squad._back_at, squad.sweep.floors])


func _look(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_camp_for_pictures()
	for number: int in [26, 25, 24, 23, 22]:
		if number != 26:
			game.building.posts[number] = true
		squad.sweep.camp_floor = number
		squad.test_kit.at = TestKit.At.TABLE
		squad.test_kit.number = number
		squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = game.clock.day}
		squad.screening.begin()
		squad.screening.stage = Screening.Stage.WAITS
		squad.screening._ready_at = game.traces.now() + 1.2
		squad._settle_men()
		var at: Array = Checkpoint.of(number)
		squad.pilot.enter(at[0], Checkpoint.table_x(number) + Supplies.STANDS_AT)
		squad.supplies.step = Supplies.Step.THERE
		squad.supplies._to = [number, at[0]]
		squad.supplies._until = game.traces.now() + 1.0
		squad.supplies._unpacked = true
		game.teleport(at[0])
		await wait(0.6)
		game.survivor.place(at[1] + 40.0)
		await wait(2.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/floor_%d.png" % [folder, number])


func _camp_for_pictures() -> void:
	game.clock.day = 14
	game.clock.hour = 10.0
	squad._last = -1.0
	game.flight.stay(Flight.STAYS)
	game.flight._back_at = 0.0
	game.flight._go(Flight.State.LANDED)
	game.building.army_rope = true
	game.building.camp = true
	squad._step_out()
	squad.sweep.floors = [26]
	squad.sweep._since = {26: game.traces.now()}
	squad.sweep._round_at = INF
	squad.sweep._next_at = INF
	squad._go(Squad.Task.CAMP)
