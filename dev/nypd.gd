extends "res://dev/police.gd"
## Development only: the base of the police on floor 20, its cells and beds, and whoever runs it (see Quartermaster). After
## `--`: a part to run only that.

const BASE_PARTS := ["rooms", "cells", "kept", "beds", "sells", "asks", "brings", "scouts", "sends", "supplies", "sent_out", "ten_live", "lives_look", "floor_look", "heir", "radio", "lamps", "sets_up", "tells", "here", "places", "heals", "heals_me", "faces", "newcomers", "storeys", "gear", "gear_asks", "gear_guest", "screens", "smashed", "batteries", "pins", "one_works", "talks_on", "lies_there", "showers", "feeds", "tag_at_home", "tag_on_shelf", "cold"]

var runs: Quartermaster
var cells := Building.place(Building.NYPD.cells.room)


func _ready() -> void:
	SaveGame.file = "user://nypd_test.save"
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
	runs = alife.quartermaster
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	_stocked()
	_lamps_to_base()
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in BASE_PARTS:
		if what == "" or what == part:
			seed(5)
			_set_up()
			runs.from_save(Quartermaster.new(game).to_save())
			game.clock.hour = 17.0
			game.needs.levels.health = 1.0
			alife.holding.knows_me = true # I have shown my ID
			for one: Officer in [first, second, third]:
				_rests(one)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## They begin in the flat of the gamer. The parts below need them at the base.
func _lamps_to_base() -> void:
	var uv := game.uv_lamps
	var flat := Building.place(Flats.door_of(Flats.GAMERS))
	check("three violet lights lie in the gamer's flat on 20, folded up, and the police do not count on them", game.building.floor_of(flat) == 20 and uv.lights.filter(func(one: UvLamps.Light) -> bool: return one.flat == "" and one.place == flat and one.done == 0.0).size() == 3 and uv.lights.filter(func(one: UvLamps.Light) -> bool: return one.flat == "").size() == 3 and uv.folded() == null)
	_store_lamps()


## All three folded up at the base, whatever was before.
func _store_lamps() -> void:
	var uv := game.uv_lamps
	uv.from_save({})
	uv.update()
	for one: UvLamps.Light in uv.lights.duplicate():
		uv.lift(one)
	for x: float in UvLamps.STORED_AT:
		uv.put(post, x)


## As the game begins, before _set_up empties it.
func _stocked() -> void:
	check("the storage begins full: %d meals, %d bottles, %d kits" % [runs.count("food"), runs.count("water"), runs.count("medkit")], runs.count("food") >= 7 and runs.count("water") >= 7 and runs.count("medkit") >= 5)
	print("      %s" % [runs._stored().map(func(item: Item) -> String: return item.code())])
	check("with things to trade, and no ammunition", runs.count("batteries") >= 2 and not runs._stored().any(func(item: Item) -> bool: return item.id in ["shells_12", "bullets_45", "bullets_9mm"] or Guns.is_gun(item)))


func _door(number: int) -> CellDoor:
	return game.place_called(cells).get_children().filter(func(node: Node) -> bool: return node is CellDoor and node.number == number)[0]


func _shelf(things: Array) -> void:
	for id: String in things:
		runs.put_in(Item.new(id))


func _carry(things: Array) -> void:
	game.inventory.hands.fill(null)
	game.inventory.pockets.fill(null)
	game.inventory.in_bag().fill(null)
	for id: String in things:
		game.inventory.take([Item.new(id)], 0)


## I stand in front of her.
func _meet(one: Officer) -> void:
	game.teleport(post, 1240.0)
	await wait(0.1)
	one.enter(post, 1200.0)
	_rests(one)
	one.memory.met = true


func _says(one: Officer, words: String) -> Dictionary:
	var talk := Dialogue.new(one.talk(), one)
	var step := talk.step(-1)
	var i: int = _at(step.answers, words)
	if i < 0:
		return {says = "", answers = step.answers, missing = true}
	return talk.step(i)


func _can_say(one: Officer, words: String) -> bool:
	return _at(Dialogue.new(one.talk(), one).step(-1).answers, words) >= 0


func _rooms() -> void:
	var barracks := Building.place(Building.NYPD.beds.room)
	check("three beds in the barracks", Building.NYPD.beds.at.all(func(x: float) -> bool: return InBed.beds(game, barracks).any(func(bed: Bed) -> bool: return absf(bed.position.x - x) < 3.0)))
	check("two cells", _door(1) != _door(2))
	check("the cells are on their floor, behind the base", game.building.floor_of(cells) == 20)
	var way := Walking.find(game, post, 400.0, cells, 250.0)
	check("an officer finds the way into a cell: %s" % [way], not way.is_empty())
	first.enter(post, 700.0)
	for number: int in [1, 2]:
		var spot: float = Building.NYPD.cells.at[number - 1]
		check("cell %d holds whoever stands there" % number, _door(number).holds(spot) and not _door(number).holds(749.0))


func _cells() -> void:
	game.teleport(cells, 749.0)
	await wait(0.2)
	var body := game.survivor
	for number: int in [1, 2]:
		var door: CellDoor = game.level.get_children().filter(func(node: Node) -> bool: return node is CellDoor and node.number == number)[0]
		var spot: float = Building.NYPD.cells.at[number - 1]
		var out := 749.0
		for shut: bool in [false, true]:
			door.open_up()
			await wait(0.6)
			body.world_x = spot
			await wait(0.1)
			if shut: # with me in it
				door.lock_up()
			await wait(0.6)
			_press(KEY_D if out > spot else KEY_A, true)
			await wait(5.0)
			_press(KEY_D if out > spot else KEY_A, false)
			await wait(0.1)
			check("cell %d, %s: I get to %.0f" % [number, "locked" if shut else "open", body.world_x], door.holds(body.world_x) == shut)
		check("and I can work on the lock: %s" % door.prompt(), door.prompt() != "")
		door.open_up()
		body.world_x = out


func _kept() -> void:
	game.teleport(cells, 749.0)
	await wait(0.2)
	_level_door(2).lock_up()
	runs.accept("scout")
	runs.helped = 3
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.to_save()))
	runs.open = ""
	runs.helped = 0
	runs.from_save(kept.quartermaster)
	check("the errand is kept", runs.open == "scout" and runs.helped == 3 and int(runs.floor_no) == 21)
	game.teleport(post, 400.0)
	await wait(0.2)
	game.teleport(cells, 749.0)
	await wait(0.2)
	check("a locked cell stays locked, the other one open", _level_door(2).locked and not _level_door(1).locked)
	var door := _level_door(2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame._keep(door)))
	door.open_up()
	SaveGame._give(door, saved)
	check("in a saved game as well (%s)" % [saved], door.locked and not door.is_open)
	door.open_up()


func _level_door(number: int) -> CellDoor:
	return game.level.get_children().filter(func(node: Node) -> bool: return node is CellDoor and node.number == number)[0]


func _beds() -> void:
	for i in 3:
		check("somebody who sleeps at bunk %d lies in it" % (i + 1), not InBed.of(game, Building.place(Building.NYPD.beds.room), Building.NYPD.beds.at[i]).is_empty())


func _sells() -> void:
	_shelf(["mre", "mre", "mre", "mre", "mre", "beans", "water", "water", "water", "water", "water", "medkit", "medkit", "medkit", "batteries", "flare", "scrap_metal"])
	await _meet(third)
	game.factions.of("police").standing = 0.6
	third.mind.opinions.remember("gave", "player", "me", "", "", 60.0)
	_carry([])
	game.trading.begin(third)
	await get_tree().process_frame
	var lies: Array = game.trading._theirs.map(func(one: Dictionary) -> String: return one.item.id)
	print("      for sale: %s" % [lies])
	check("she trades out of the storage", game.trading.with == third and "medkit" in lies and "batteries" in lies)
	check("never the flare, the scrap or ammunition", not lies.any(func(id: String) -> bool: return id in ["flare", "scrap_metal", "shells_12", "p12", "shotgun"]))
	var meals := runs.count("food")
	var kits := runs.count("medkit") + third.pack.count("medkit")
	var wares := game.trading.wares
	var i := wares.items.find_custom(func(item: Item) -> bool: return item != null and item.id == "medkit")
	check("I can take a kit", game.bag_screen._take_out(wares.items, i))
	game.bag_screen.close()
	await wait(0.1)
	check("they have one less, and I have it (%d, before %d)" % [runs.count("medkit") + third.pack.count("medkit"), kits], runs.count("medkit") + third.pack.count("medkit") == kits - 1 and game.inventory.has("medkit") and runs.count("food") == meals)
	_carry(["beans"])
	game.trading.begin(third)
	await get_tree().process_frame
	for place: Array in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		for k in place.size():
			if place[k] and place[k].id == "beans":
				game.bag_screen._put_in(place, k)
	game.bag_screen.close()
	await wait(0.1)
	check("what I give lies in the storage", runs.count("food") == meals + 1)
	second.enter(post, 1210.0)
	check("nobody else sells from it", not "medkit" in second.to_trade().slice(second.pack.size()) and second.to_trade().size() <= second.pack.size())
	third.enter(_hall(), 700.0)
	check("and she does not when she is elsewhere", runs.for_sale(third).is_empty())


func _asks() -> void:
	alife.police_radio.stage = PoliceRadio.Stage.WORKS # it would come before anything else
	_shelf(["mre", "mre", "medkit", "medkit", "medkit", "medkit", "water", "water", "water", "water", "water", "water", "water"])
	await _meet(third)
	check("only she has work", _can_say(third, "Is there anything I can do?") and not _can_say(second, "Is there anything I can do?"))
	print("      storage: %s" % _says(third, "What is in the storage?").says)
	var got := _says(third, "Is there anything I can do?")
	print("      %s %s" % [got.says, got.answers])
	check("they are short of food, so she asks for it", runs.next() == "food" and "I'll do it." in got.answers)
	for id: String in Quartermaster.ERRANDS:
		for which: String in ["asks", "takes", "note", "thanks"]:
			check_all(QuartermasterTalk.ERRANDS.has(id) and QuartermasterTalk.ERRANDS[id].has(which), "words for %s, %s" % [id, which])
	third.mind.opinions.remember("shot", "player")
	check("not for somebody who shot at her", _says(third, "Is there anything I can do?").get("says", "") in [QuartermasterTalk.REFUSES, ""])


func _brings() -> void:
	for id: String in ["food", "water", "medicine", "plug", "metal"]:
		_set_up()
		alife.police_radio.stage = PoliceRadio.Stage.WORKS # it would come before anything else
		runs.from_save(Quartermaster.new(game).to_save())
		if id == "plug":
			_engine(false)
			(third.living() as Duty).knows_engine("no plug")
		var food := ["beans", "beans", "beans", "beans", "beans", "beans", "beans", "mre"]
		var water := ["water", "water", "water", "water", "water", "water", "water", "water"]
		_shelf(["batteries", "batteries"] + (food if id != "food" else []) + (water if id != "water" else []) + (["medkit", "medkit", "medkit", "medkit"] if id != "medicine" else []))
		await _meet(third)
		_carry([])
		third.pack.erase("scrap_metal")
		for one: Officer in [first, second, third]:
			while one.loses("scrap_metal"):
				pass
			while id == "food" and one.a_meal():
				one.loses(one.a_meal())
			while id == "water" and one.loses("water"):
				pass
		print("      next: %s" % runs.next())
		check("%s: asked for when it is missing" % id, runs.next() == id or id == "metal" and (runs._is_needed("metal") or (third.living() as Duty).open_vents(third).is_empty()) or id == "plug" and runs._is_needed("plug"))
		runs.accept(id)
		check("%s: it stands in the phone" % id, game.inventory.find("phone") == null or game.inventory.find("phone").notes.any(func(note: Array) -> bool: return note[0] == Quartermaster.TITLE))
		check("%s: nothing to hand over yet" % id, not _can_say(third, "I have what you asked for."))
		_carry({"food": ["beans", "noodles", "mre"], "water": ["water", "water", "water"], "medicine": ["bandage", "bandage", "disinfectant"], "plug": ["scrap_metal", "scrap_metal", "electric_scrap:3"], "metal": ["scrap_metal", "scrap_metal", "scrap_metal"]}[id])
		var likes := third.mind.opinions.of("player")
		var all := runs._stored().size()
		var got := _says(third, "I have what you asked for.")
		print("      %s: %s | I have %s" % [id, got.says, game.inventory.carried().map(func(item: Item) -> String: return item.code())])
		check("%s: done, paid, and she likes me better (%.0f, before %.0f; %d things, before %d)" % [id, third.mind.opinions.of("player"), likes, runs._stored().size(), all], runs.open == "" and "yours" in got.says and third.mind.opinions.of("player") > likes)
		check("%s: not again right away" % id, runs.next() != id)
		if id == "plug":
			check("one electrical scrap is left, and they can build a plug", game.inventory.count("electric_scrap") == 1 and (third.living() as Duty).can_make_plug())


func _scouts() -> void:
	await _meet(third)
	runs.accept("scout")
	check("floor 21", runs.floor_no == 21)
	for hall: String in Building.HALLS[21]:
		check("not done before I saw %s" % hall, not runs.is_ready())
		game.teleport(Building.place(hall), 500.0)
		await wait(0.1)
		runs.run()
	await _meet(third)
	_shelf(["mre", "water"])
	var got := _says(third, "I did what you asked.")
	print("      %s" % got.says)
	check("then it is, and she pays", runs.open == "" and game.inventory.has("mre"))


func _sends() -> void:
	await _meet(third)
	_shelf(["mre", "water"])
	runs.accept("guest")
	var one := put("test_guest", "survivors", Building.short(post), 1100.0, {does = "settles", home = "apt_2006", pack = [], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.0, brave = 0.5, temper = 0.3}) as Civilian
	one.memory.met = true
	var answers: Array = Dialogue.new(runs.tells(one, one.talk()), one).step(-1).answers
	check("I can tell a resident: %s" % [answers.filter(func(line: String) -> bool: return "police" in line)], answers.any(func(line: String) -> bool: return "police" in line))
	runs.send(one)
	check("they know of it from me", one.mind.ways.get("police", {}).get("who", "") == "player")
	check("only once", not Dialogue.new(runs.tells(one, one.talk()), one).step(-1).answers.any(func(line: String) -> bool: return "police hold" in line))
	alife.custody.receives(one)
	check("they arrive, and it counts", runs.guest == one.id_of() and _can_say(third, "I did what you asked."))


func _heir() -> void:
	check("Kowalski runs it", runs.head() == third)
	runs.accept("water")
	alife.lose(third, null)
	check("after her somebody else does, and knows of the errand", runs.head() == first and runs.open == "water")
	alife.lose(first, null)
	alife.lose(second, null)
	runs.run()
	check("with nobody left nothing is asked", runs.head() == null and runs.open == "")


func _radio() -> void:
	check("she needs the part for the radio", runs._is_needed("radio"))
	alife.police_radio.stage = PoliceRadio.Stage.WORKS
	check("and not once it works", not runs._is_needed("radio"))


func check_all(ok: bool, what: String) -> void:
	if not ok:
		check(what, false)


func _press(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = down
	Input.parse_input_event(e)


## The violet lights where they stand: they hang on the generator, turn the Mimic back at the door, and nothing does once it stands still.
func _lamps() -> void:
	var engine: Generator = game.building.generator_of(20)
	var hall := Building.place("hall_20_north")
	var lamps := mimic.hunt.lamps
	for one: Officer in [first, second, third]:
		one.enter(post, 1650.0)
		_rests(one)
	_stand(["door", "inside", "vent"])
	engine.stop()
	game.teleport(Building.place("machine_20"), 300.0)
	game.uv_lamps.update()
	check("without the generator they are dark", not game.uv_lamps.burn_in(hall))
	var dark := await _comes(hall)
	check("in the dark it gets into the base, after %.0f s" % dark, dark < 60.0)
	engine.start_for(game, Building.place("machine_20"))
	game.uv_lamps.update()
	check("they burn once the generator runs", game.uv_lamps.burn_in(hall) and game.uv_lamps.burn_in(post))
	lamps.met = 1 # the first time, see dev/luring lamps
	var burnt := await _comes(hall)
	check("then it never gets in (%.0f), turned back %d times, and it knows the spot" % [burnt, lamps.turned_back], burnt == INF and lamps.turned_back > 0 and lamps.bar("checkpoint_20"))
	check("and leaves them alone for hours", mimic._leaves_men_until > game.traces.now() + 4.0 and mimic.state != Mimic.State.PURSUE)
	var before := lamps.turned_back
	var again := await _comes(hall)
	check("the second time it stops where the light begins, unburnt (%d)" % (lamps.turned_back - before), again == INF and lamps.turned_back == before)
	for worst: Array in [[400.0, 1.0, 0.0], [400.0, 1.0, 30.0], [1500.0, 1.0, 30.0]]:
		lamps.knows.clear()
		mimic.mood.now.y = worst[1]
		mimic.fury = worst[2]
		var got := await _comes(hall, worst[0])
		check("nor from %d, as brave%s as it gets (%.0f, at %d)" % [worst[0], " and furious" if worst[2] > 0.0 else "", got, mimic.x], got == INF)
	for habit: String in [ItsLamps.HABIT, "flashlight"]:
		mimic.learned[habit] = 50.0
	mimic.abilities.merge({hardened = true, shield = true})
	lamps.knows.clear()
	check("nor when it has met light fifty times", await _comes(hall, 400.0) == INF)
	mimic.abilities.clear()
	mimic.learned.clear()
	mimic.mood.now.y = 0.0
	mimic.fury = 0.0
	check("a welded grille behind a lamp is no way in either", game.uv_lamps.at(post, Building.VENTS.checkpoint_20[1]) > 0.9)
	mimic.learned[ItsLamps.HABIT] = float(Mimic.LEARNED)
	mimic.place = Building.place("hall_20_south")
	mimic.x = 500.0
	mimic.calm = 0.0
	check("after three times it goes for the generator", lamps.goes_for_engine() and mimic._cuts[0] == "generator")
	for i in 4000:
		if not engine.running:
			break
		mimic._process(1.0 / 30.0)
	game.uv_lamps.update()
	check("and stops it: the lamps are out", not engine.running and not game.uv_lamps.burn_in(hall))
	mimic.place = hall
	mimic.x = 300.0
	lamps.mind()
	check("it sees that they are dark, and forgets them", not lamps.knows_on(20))
	var free := await _comes(hall)
	check("then the base is open again, after %.0f s" % free, free < 60.0)
	engine.start_for(game, Building.place("machine_20"))
	game.uv_lamps.update()
	first.enter(post, 1650.0)
	check("nights that nobody watches count them too", is_equal_approx((alife.band_of(first).living as Duty).hidden(), _hidden_in_the_dark(engine) * UvLamps.FINDS))
	mimic.hunt.from_save(mimic.hunt.to_save())
	mimic.state = Mimic.State.AWAY


func _hidden_in_the_dark(engine: Generator) -> float:
	engine.stop()
	game.uv_lamps.update()
	return (alife.band_of(first).living as Duty).hidden()


## It hunts them, from the end of the hall. Seconds until it is in the base, or INF.
func _comes(hall: String, from := 1500.0) -> float:
	mimic.settle()
	mimic.place = hall
	mimic.x = from
	mimic.pain = 0.0
	mimic.calm = 0.0
	mimic._cuts = ["done"]
	mimic.senses.be_told(first.id_of(), post, first.x)
	mimic._angry_at_men = Mimic.PURSUES
	mimic._leaves_men_until = 0.0
	mimic.state = Mimic.State.PURSUE
	mimic._slowed = 1.0
	for i in 60 * 30:
		mimic._process(1.0 / 30.0)
		if mimic.place == post:
			return i / 30.0
		if mimic.state == Mimic.State.LEAVE:
			return INF
	return INF


## Three of them set up at these spots, whoever did that.
func _stand(spots: Array) -> void:
	var uv := game.uv_lamps
	_store_lamps()
	for one: Officer in [first, second, third]:
		one.mind.lessons.uv = 1.0
	for one in uv.lights:
		one.known = true
	for spot: String in spots:
		var one := uv.lights[0]
		uv.lift(one)
		uv.go_on(uv.put(Building.place(UvLamps.SPOTS[spot][0]), UvLamps.SPOTS[spot][1]), 1.0)


func _runs(on: bool) -> void:
	var engine: Generator = game.building.generator_of(20)
	if on:
		engine.start_for(game, Building.place("machine_20"))
	else:
		engine.stop()
	game.uv_lamps.update()
	for one: Officer in [first, second, third]:
		(one.living() as Duty).engine = "runs" if on else "no plug"


## They do it themselves: first the lamps on the ceiling, then the violet lights, an hour for each.
func _sets_up() -> void:
	var uv := game.uv_lamps
	var duty := third.living() as Duty
	_stand([])
	_runs(false)
	first.enter(post, 1650.0)
	second.enter(post, 1750.0)
	third.enter(post, 1250.0)
	game.building.live[20] = true
	_runs(true)
	for one: Officer in [first, second, third]:
		one.mind.lessons.erase("uv")
	check("to them it is an old lamp, until they know what UV light does", Deeds.of("set_uv").plan(duty, third).is_empty())
	_runs(false)
	var switches := game.place_called(post).get_children().filter(func(node: Node) -> bool: return node is LightSwitch and node.on_wall)
	for it: LightSwitch in switches:
		it.turn(false)
	check("three lie folded in the storage", uv.lights.size() == 3 and uv.lights.all(func(one: UvLamps.Light) -> bool: return one.place == post and one.done == 0.0))
	game.building.live[20] = false
	check("without power they do neither", Deeds.of("base_light").plan(duty, third).is_empty() and Deeds.of("set_uv").plan(duty, third).is_empty())
	game.building.live[20] = true
	game.building.plugs[Building.place("hall_20_north")] = true
	_runs(true)
	check("with power there is something to switch on", game.building.has_power(post) and not Deeds.of("base_light").plan(duty, third).is_empty())
	_sees_to_it(third, "base_light", func() -> bool: return switches.all(func(it: LightSwitch) -> bool: return it.is_on()))
	check("then the base is lit", switches.size() == 3 and switches.all(func(it: LightSwitch) -> bool: return it.is_on()))
	third.mind.lessons.uv = 1.0
	check("once they know they set it up", not Deeds.of("set_uv").plan(duty, third).is_empty())
	var since := game.traces.now()
	_sees_to_it(third, "set_uv", func() -> bool: return uv.lights.any(func(one: UvLamps.Light) -> bool: return one.done > 0.1))
	check("one is at the first of them after %.2f h, in %s" % [game.traces.now() - since, uv.light_at("door") != null], uv.light_at("door") != null)
	check("  and nobody else begins with another", Deeds.of("set_uv").plan(first.living(), first).is_empty() or alife.band_of(first) == alife.band_of(third))
	check("  a light that is not ready does not burn", not uv.burn_in(Building.place("hall_20_north")))
	since = game.traces.now()
	_sees_to_it(third, "set_uv", func() -> bool: return uv.light_at("door").is_up())
	check("it takes about an hour: %.2f" % (game.traces.now() - since + 0.1), absf(game.traces.now() - since - 0.9) < 0.15 and uv.burn_in(Building.place("hall_20_north")))
	for i in 12:
		_sees_to_it(third, "set_uv", func() -> bool: return uv.lights.size() == 3 and uv.lights.all(func(one: UvLamps.Light) -> bool: return one.is_up()))
	check("all three stand: %s" % [UvLamps.SPOTS.keys().filter(func(spot: String) -> bool: return uv.light_at(spot) != null)], uv.light_at("door") != null and uv.light_at("stairs") != null and uv.light_at("inside") != null)
	duty.done_at.erase("move_uv")
	third.mind.senses.knows.erase(Mind.IT) # whatever they made of the noises in between
	third.mind.fear.clear()
	check("and stay there without a reason", Deeds.of("set_uv").plan(duty, third).is_empty())
	third.mind.senses.be_told(Mind.IT, Building.place("machine_20"), 500.0)
	var job := Deeds.of("set_uv").plan(duty, third)
	check("it was at the generator: they fetch the one that matters least", not job.is_empty() and job.place == post and job.does == "fetches")
	duty.did("move_uv")
	check("  but not all the time", Deeds.of("set_uv").plan(duty, third).is_empty())
	duty.done_at.erase("move_uv")
	_sees_to_it(third, "set_uv", func() -> bool: return uv.light_at("engine") != null and uv.light_at("engine").is_up())
	check("  and it stands at the generator", uv.light_at("engine") != null and uv.light_at("inside") == null and uv.lights.size() == 3)
	var kept: Dictionary = str_to_var(var_to_str(uv.to_save()))
	uv.from_save(kept)
	uv.update()
	check("a save keeps where they stand", uv.lights.size() == 3 and uv.light_at("engine").is_up() and is_instance_valid(uv.light_at("engine").node) == game.is_loaded(Building.place("machine_20")))
	uv.lift(uv.light_at("engine"))
	third.gets(UvLamps.ITEM)
	check("one that is carried counts", uv.carried() == 1 and Deeds.of("set_uv").plan(duty, third).get("does", "") == "sets up")
	Deeds.of("set_uv").at_once(duty, third, Deeds.of("set_uv").plan(duty, third))
	check("while time is skipped it is quicker", uv.lights.size() == 3 and uv.carried() == 0 and uv.lights.all(func(one: UvLamps.Light) -> bool: return one.is_up()))


## A police officer tells them where, or takes it over.
func _tells() -> void:
	var uv := game.uv_lamps
	var duty := third.living() as Duty
	_stand(["door", "stairs", "inside"])
	_runs(true)
	third.enter(post, 1200.0)
	third.memory.met = true
	const ABOUT := "About the UV lights."
	check("an office worker has no say in it", not _can_say(third, ABOUT))
	Careers.chosen = "police"
	check("a colleague has", _can_say(third, ABOUT))
	var talk := Dialogue.new(third.talk(), third)
	var step := talk.step(-1)
	step = talk.step(_at(step.answers, ABOUT))
	print("      %s\n      %s" % [step.says, step.answers])
	check("they say where the lights are, and offer the other spots", "at the stairs" in step.says and _at(step.answers, "Put one at the generator.") >= 0 and _at(step.answers, "Put one at the stairs.") < 0)
	step = talk.step(_at(step.answers, "Put one at the generator."))
	check("they agree: %s" % step.says, uv.asked == ["engine"] and step.answers.size() > 3)
	duty.did("move_uv")
	_sees_to_it(third, "set_uv", func() -> bool: return uv.light_at("engine") != null and uv.light_at("engine").is_up())
	check("and one stands there, at once and not in twelve hours", uv.light_at("engine") != null)
	step = talk.step(_at(step.answers, ABOUT))
	step = talk.step(_at(step.answers, "I'll place all three myself."))
	duty.done_at.erase("move_uv")
	uv.asked = ["west"]
	check("mine from now on: %s" % step.says, uv.by_me and Deeds.of("set_uv").plan(duty, third).is_empty())
	step = talk.step(_at(step.answers, ABOUT))
	step = talk.step(_at(step.answers, "You place them again."))
	check("and theirs again: %s" % step.says, not uv.by_me and not Deeds.of("set_uv").plan(duty, third).is_empty())
	uv.asked = []
	Careers.chosen = "office"


## "Put one here": from the talk and from the list, with one to spare and without.
func _here() -> void:
	var uv := game.uv_lamps
	var orders := alife.orders
	var hall := Building.place("hall_20_east")
	_stand(["door", "stairs"])
	_runs(true)
	Careers.chosen = "police"
	alife.partners.with.clear()
	game.teleport(hall, 500.0)
	await wait(0.2)
	first.enter(hall, 560.0)
	first.memory.met = true
	_runs(false)
	check("not without the generator: %s" % PoliceTalk.light_here(first).says, uv.trouble_here() == OrdersTalk.UV_ENGINE_OFF)
	_runs(true)
	var talk := Dialogue.new(first.talk(), first)
	var step := talk.step(-1)
	step = talk.step(_at(step.answers, "About the UV lights."))
	check("the talk offers it: %s" % [step.answers], _at(step.answers, "Put one here.") >= 0)
	step = talk.step(_at(step.answers, "Put one here."))
	check("they go: %s" % step.says, orders.order_of(first).get("what", "") == "uv")
	var said := {}
	var is_back := func() -> bool:
		said[first.says] = true
		return not orders.is_at_work(first)
	print("      %.0f s" % goes(600.0, is_back))
	goes(6.0, func() -> bool: return first.says in OrdersTalk.UV_DONE)
	var one := uv.near(hall, 500.0)
	check("one stands exactly there and burns, and stays: %s" % first.says, one != null and one.is_fed() and one.pinned and uv.lights.size() == 3)
	check("the others stay where they were", uv.light_at("door") != null and uv.light_at("stairs") != null)
	check("no second one on that spot", uv.trouble_here() == OrdersTalk.UV_THERE)
	game.teleport(hall, 900.0)
	await wait(0.2)
	first.enter(hall, 960.0)
	orders._open_lights([first])
	print("      ", game.actions.title, game.actions.choices.map(func(row: Array) -> String: return row[0]))
	check("all in use: I pick which one moves", game.actions.choices.size() == 3)
	game.actions.pick(uv.lights.find(uv.light_at("stairs")))
	check("they go: %s" % first.says, orders.order_of(first).get("what", "") == "uv")
	orders.at_once(first, 0.5)
	check("it is on the way", UvLamps.ITEM in first.pack and uv.light_at("stairs") == null)
	goes(600.0, is_back)
	check("that one moved: %s" % [said.keys()], uv.near(hall, 900.0) != null and uv.near(hall, 900.0).is_fed() and uv.near(hall, 500.0) != null and uv.light_at("door") != null)
	game.teleport(Building.place("roof"), 500.0)
	await wait(0.2)
	check("not on the roof: %s" % uv.trouble_here(), uv.trouble_here() == OrdersTalk.UV_OUTSIDE)
	alife.partners.with.clear()
	Careers.chosen = "office"


## The survivor carries one and sets it up.
func _places() -> void:
	var uv := game.uv_lamps
	_stand(["stairs", "inside"])
	_runs(true)
	_carry([])
	var hall := Building.place("hall_20_north")
	game.teleport(post, 1500.0)
	await wait(0.2)
	var one: UvLamps.Light = uv.lights.filter(func(it: UvLamps.Light) -> bool: return not it.is_up())[0]
	check("they don't let everybody touch it", not uv.may_touch(one) and one.node.second_prompt() == "")
	Careers.chosen = "police"
	check("a colleague may: %s, %s" % [one.node.prompt(), one.node.second_prompt()], uv.may_touch(one) and one.node.second_prompt() == "Pick it up")
	one.node.second_use(game)
	await wait(0.2)
	check("it is in the bag", game.inventory.has(UvLamps.ITEM) and uv.lights.size() == 2)
	game.teleport(hall, 420.0)
	await wait(0.2)
	for band in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		for item: Variant in band:
			if item and item.id == UvLamps.ITEM:
				game.gadgets.set_up(item, Vector2(394.0, 198.0), 1.0)
	check("it is out of the bag", not game.inventory.has(UvLamps.ITEM) and uv.lights.size() == 3)
	var since := game.traces.now()
	await wait(4.0)
	one = uv.lights[-1]
	check("it stands after %.2f h, and burns" % (game.traces.now() - since), one.is_up() and one.is_fed() and one.place == hall and one.x == 420.0 and absf(game.traces.now() - since - 1.0) < 0.1)
	check("the officers leave it there", one.pinned and uv.spare(third, true) != one)
	check("prompt: %s" % one.node.prompt(), one.node.prompt() == "Fold it up")
	_runs(false)
	check("without the generator it is dark", not one.is_fed())
	Careers.chosen = "office"
	_carry([])


## The lieutenant closes the wounds of whoever she knows to be hurt, as long as there is first aid.
func _heals() -> void:
	var medics := game.medics
	game.teleport(Building.place("machine_20"), 300.0)
	alife.partners.with.clear()
	check("only she is a medic", Medics.is_medic(third) and not Medics.is_medic(first) and not Medics.is_medic(second))
	for one: Officer in [first, second, third]:
		one.pack.erase("medkit")
		one.needs.levels.health = 1.0
	_shelf(["medkit", "bandage", "disinfectant"])
	third.enter(post, 700.0)
	second.enter(post, 900.0)
	first.enter(Building.place("ready_20"), 400.0)
	var who := _taken_in(1100.0)
	who.pack.clear()
	who.needs.levels.health = 0.45
	goes(200.0, func() -> bool: return who.needs.levels.health >= 0.7)
	check("somebody they took in is at %.2f" % who.needs.levels.health, is_equal_approx(who.needs.levels.health, 0.7))
	goes(2.0)
	check("that took a bandage and the disinfectant", runs.count("bandage") == 0 and runs.count("disinfectant") == 0 and runs.count("medkit") == 1)
	# In another room, in a cell: the other officer tells her.
	alife.holding.put_in(who)
	who.needs.levels.health = 0.4
	for node: Node in game.place_called(cells).get_children():
		if node is LightSwitch:
			node.turn(true)
	first.enter(cells, alife.holding.before(alife.holding.inside[who.id_of()].cell))
	first.mind.senses.be_told(who.id_of(), cells, who.x, 1.0)
	third.enter(post, 700.0)
	third.mind.senses.forget()
	check("she knows nothing of it yet", medics.knows_of.get(third.id_of(), {}).is_empty() and Deeds.of("tend").plan(third.living(), third).is_empty())
	_rests(first)
	first.facing = signf(who.x - first.x)
	goes(3.0, func() -> bool: return medics.knows_of[third.id_of()].has(who.id_of()))
	print("      he stands at %.0f, %s sees that: %s" % [who.x, first.called, first.mind.senses.has(who.id_of())])
	check("she is told", medics.knows_of[third.id_of()].has(who.id_of()))
	var job := Deeds.of("tend").plan(third.living(), third)
	check("she gets a kit first: %s" % [job], job.get("place", "") == Police.storage() and job.get("fetches", false))
	third.enter(post, 1500.0)
	_starts(third, "tend")
	var spots := {}
	goes(120.0, func() -> bool:
		if medics.patient_of(third) == who and third.does == Soldier.Does.WORKS:
			spots["%.0f, %.0f" % [third.x, who.x]] = true
		return who.needs.levels.health > 0.69)
	check("through the bars (%s): %.2f" % [spots.keys(), who.needs.levels.health], who.needs.levels.health > 0.69 and spots.size() == 1 and alife.holding.is_behind_bars(who))
	goes(3.0)
	check("  the kit is gone, %d left" % runs.count("medkit"), runs.count("medkit") == 0 and medics.is_out_of_aid(third))
	# Nothing left.
	who.needs.levels.health = 0.4
	medics._said_none = -INF
	var said := {}
	goes(20.0, func() -> bool:
		said[third.says] = true
		return PoliceTalk.NO_FIRST_AID.any(func(line: String) -> bool: return line in said))
	check("she says that there is none", PoliceTalk.NO_FIRST_AID.any(func(line: String) -> bool: return line in said))
	check("nobody is healed with nothing", who.needs.levels.health < 0.5)
	runs.done_at.medicine = game.traces.now()
	check("and that is the errand now: %s" % runs.offer(third).says, runs.next() == "medicine")
	who.needs.levels.health = 1.0


## The survivor: by asking, and by standing there.
func _heals_me() -> void:
	var medics := game.medics
	Careers.chosen = "police"
	for one: Officer in [first, second, third]:
		one.pack.erase("medkit")
	await _meet(third)
	game.survivor.direction = 0.0
	third.memory.met = true
	game.needs.levels.health = 0.4
	check("asking with nothing there: %s" % third.looks_at_me(), third.may_look_at_me() and medics.answer_of(third) == "treats_nothing")
	_shelf(["medkit", "medkit"])
	var talk := Dialogue.new(third.talk(), third)
	var step := talk.step(-1)
	check("I can ask: %s" % [step.answers], _at(step.answers, "I'm hurt. Can you look at my wound?") >= 0)
	step = talk.step(_at(step.answers, "I'm hurt. Can you look at my wound?"))
	check("yes: %s" % step.says, medics.patient_of(third) == game.survivor)
	for i in 1500:
		goes(1.0 / 30.0)
		await get_tree().process_frame
		if medics.cases.is_empty():
			break
	check("I am at %.2f, for one kit" % game.needs.levels.health, is_equal_approx(game.needs.levels.health, 0.7) and runs.count("medkit") == 1)
	await wait(1.0)
	game.needs.levels.health = 0.5
	var after := 0.0
	for i in 1500:
		goes(1.0 / 30.0)
		await get_tree().process_frame
		if medics.patient_of(third) == game.survivor:
			break
		after += 1.0 / 30.0
	check("without a word from me she begins after %.1f s" % after, medics.patient_of(third) == game.survivor and after > 1.0)
	while medics.cases.has(third.id_of()) and medics.cases[third.id_of()].sits < 1.0:
		goes(1.0 / 30.0)
		await get_tree().process_frame
	game.survivor.direction = 1.0
	goes(0.1)
	check("walking off ends it", medics.cases.is_empty())
	game.survivor.direction = 0.0
	await wait(0.6)
	goes(20.0)
	check("and she leaves me alone then", medics.cases.is_empty())
	game.needs.levels.health = 1.0
	Careers.chosen = "office"


## Converts: UV light does nothing to them.
func _faces() -> void:
	var hall := Building.place("hall_20_north")
	_stand(["door"])
	_runs(true)
	game.teleport(Building.place("machine_20"), 300.0)
	for one: Convert in game.converts.all.duplicate():
		one.die()
	var it: Convert = game.converts.make(20)
	third.enter(hall, 1000.0)
	_rests(third)
	for lit: bool in [true, false]:
		_runs(lit)
		it.does = Convert.Does.HUNTS
		it.enter(hall, 420.0)
		it._prey = third
		it._prey_id = third.id_of()
		var got := INF
		for i in 60 * 12:
			it.mind.senses.be_told(third.id_of(), hall, third.x)
			it.live(1.0 / 60.0)
			if absf(it.x - third.x) < 30.0 or it._prey == null:
				got = i / 60.0
				break
		check("%s it gets there after %.1f s" % ["in UV light" if lit else "in the dark", got], got < INF and (absf(it.x - third.x) < 60.0 or not third.is_out()))
	_runs(true)
	it.does = Convert.Does.ROAMS
	it.die()


## Once they know that a face can open, whoever they bring in sits in a cell first. Before that they let it in.
func _newcomers() -> void:
	var holding := alife.holding
	game.teleport(Building.place("machine_20"), 300.0)
	var one := alife.add({id = "newcomer", name = "June Alder", faction = "residents", does = "hoards", home = "apt_2006", day = 1}) as Civilian
	alife._comes(one)
	check("they don't know about faces, so nobody has to wait", not first.mind.knows_that("faces") and not holding.looks_first(first))
	first.mind.learn("faces", 1.0)
	check("now he does, and the others don't: nobody told them", holding.looks_first(first) and not holding.looks_first(second))
	Holding.looks_at_everybody = false
	check("switched off", not holding.looks_first(first))
	Holding.looks_at_everybody = true
	one.enter(post, 900.0)
	first.enter(post, 1000.0)
	one.memory.showed_id = true
	alife.custody._comes_along(one, first)
	alife.custody.hold(one, true)
	alife.custody.arrives(one)
	check("a resident sits there for %.1f h" % holding.hours_left(one), holding.is_behind_bars(one) and absf(holding.hours_left(one) - Holding.HOURS_LOOK) < 0.1 and holding.looked_at() == 1)
	holding.lets_out(one, first)
	one.enter(post, 1850.0)
	check("and lives with them afterwards", not holding.has(one) and Custody._is_here(one))
	for it: Convert in game.converts.all.duplicate():
		it.die()
	for shot: bool in [true, false]:
		var it: Convert = game.converts.make(20)
		it.enter(cells, Building.NYPD.cells.at[0])
		alife.custody.take(it, first)
		alife.custody.hold(it, true)
		holding.put_in(it, 0)
		check("a convert too, and it looks like anybody (%d)" % it.x, holding.is_behind_bars(it) and not it.is_open())
		for i in 60 * 3:
			it.live(1.0 / 60.0)
		check("it sits there", not it.is_open() and holding.inside[it.id_of()].has("opens"))
		holding.inside[it.id_of()].opens = 0.0
		first.enter(post, 1100.0)
		first.start(Soldier.Does.STANDS)
		first.kit.rounds = 8
		second.enter(post, 300.0)
		third.enter(post, 400.0)
		var far := it.x
		var got := 0.0
		for i in 60 * 150:
			got += 1.0 / 60.0
			it.live(1.0 / 60.0)
			if shot:
				alife._process(1.0 / 60.0)
				game.bullets.update(1.0 / 60.0)
			if holding.has(it):
				far = maxf(far, it.x)
			if not it.is_out() or not holding.has(it) and not it.is_open() or not shot and not holding.has(it):
				break
		if shot:
			check("he shoots it through the bars after %.0f s, it came to %.0f of %.0f" % [got, far, holding.door_of(0).position.x], not it.is_out() and first.is_fit() and far < holding.door_of(0).position.x)
		else:
			check("with nobody there it breaks out after %.0f s" % got, it.is_out() and holding.door_of(0).broken or it.stage == 0)
			it.die()
	holding.door_of(0).broken = false
	holding.inside.clear()


## The stairs in the ready room, and who sleeps up there.
func _storeys() -> void:
	var up := Building.place("checkpoint_20_up")
	check("they get upstairs and back", ["ready_20", "checkpoint_20_up", "barracks_20", "guests_20", "wash_20"].all(func(room: String) -> bool: return not Walking.find(game, post, 400.0, Building.place(room), 400.0).is_empty()) and not Walking.find(game, Building.place("guests_20"), 800.0, Building.place("hall_20_north"), 400.0).is_empty())
	check("it belongs to the base", Building.home_of("checkpoint_20_up") == Police.post() and game.building.floor_of(up) == 20 and game.building.section_of(up) == Building.place("hall_20_north"))
	var bunks: int = Building.storeys(Police.post()).reduce(func(sum: int, room: String) -> int: return sum + InBed.beds(game, Building.place(room)).size(), 0)
	check("eight bunks: %d" % bunks, bunks == 8)
	var who := _taken_in(1200.0)
	who.schedule[0] = [0.0, 23.9]
	var bed := alife.band_of(who).rests_at(who)
	check("whoever they took in sleeps there as well: %s" % [bed], Building.short(bed[0]) in ["barracks_20", "guests_20"])
	await _to(post, 1732.0)
	await wait(0.2)
	game.survivor.world_x = 1732.0
	var stairs := game.level.get_node("Up") as InnerStairs
	stairs.use(game)
	await wait(4.0)
	check("I walk up: %s at %.0f" % [Building.short(game.level.scene_file_path), game.survivor.world_x], game.level.scene_file_path == up)
	(game.level.get_node("Down") as InnerStairs).use(game)
	await wait(4.0)
	check("and down: %s at %.0f" % [Building.short(game.level.scene_file_path), game.survivor.world_x], game.level.scene_file_path == post)
	var north := Building.place("hall_20_north")
	_carry([])
	await _to(north, 1760.0)
	await wait(0.2)
	var steel := game.level.get_node("ToCells") as CardDoor
	check("the steel door to the cells asks me for a card", not steel._is_open() and not steel._has_card())
	_carry(["nypd_keycard"])
	check("which I have", steel._has_card())
	steel.use(game)
	await wait(4.0)
	check("with one I walk in: %s at %.0f" % [Building.short(game.level.scene_file_path), game.survivor.world_x], game.level.scene_file_path == cells)
	game.level.get_node("ToHall").use(game)
	await wait(4.0)
	check("and out again: %s at %.0f" % [Building.short(game.level.scene_file_path), game.survivor.world_x], game.level.scene_file_path == north)


func _to(place: String, x: float) -> void:
	for i in 50:
		if game.teleport(place, x):
			break
		await wait(0.1)


func _taken_in(x: float) -> Civilian:
	var who := _person(Building.short(post), x, {name = "Ada Quist", brave = 0.9})
	alife.custody.receives(who)
	return who


func _all_in_case() -> void:
	for path: String in game.hauling.stands:
		game.hauling.stands[path] = game.hauling.stands[path].filter(func(one: Array) -> bool: return one[0] != Gadgets.KIND)
	alife.watch_gear.from_save({})
	alife.watch_gear._links().get("tags", []).clear()
	var case := alife.watch_gear.case()
	for i in case.items.size():
		case.items[i] = null
	for kind: String in [WatchGear.CAMERA, WatchGear.SENSOR]:
		for i in 3:
			alife.watch_gear.put_back(kind)
	for one: Officer in [first, second, third]:
		one.pack = one.pack.filter(func(id: String) -> bool: return not WatchGear.is_gear(id))
		for what: String in ["set_gear", "move_gear", "ask_gear", "watch_screens"]:
			one.living().done_at.erase(what)


## Three cameras and three sensors, and where the officers put them.
func _gear() -> void:
	var gear := alife.watch_gear
	check("they begin with three of each: %s" % gear.words(), gear.in_case(WatchGear.CAMERA) == 3 and gear.in_case(WatchGear.SENSOR) == 3)
	_all_in_case()
	for one: Officer in [first, second]:
		one.enter(post, 1500.0)
	third.enter(post, 1250.0)
	_runs(false)
	check("not before the generator runs", Deeds.of("set_gear").plan(third.living(), third).is_empty())
	game.building.live[20] = true
	game.building.plugs[Building.place("hall_20_north")] = true
	_runs(true)
	for i in 6:
		third.living().done_at.erase("set_gear")
		var before := gear.up().size()
		_sees_to_it(third, "set_gear", func() -> bool: return gear.up().size() > before)
		if i == 0:
			check("then the most important spot first: %s" % [gear.up()], gear.up().size() == 1 and gear.at_spot("stairs") != [])
			check("  and nobody begins with the next at once", Deeds.of("set_gear").plan(first.living(), first).is_empty())
	print("      ", WatchGear.SPOTS.keys().filter(func(spot: String) -> bool: return gear.at_spot(spot) != []))
	check("all six stand: %s" % gear.words(), gear.up().size() == 6 and gear.cameras().size() == 3 and gear.in_case(WatchGear.CAMERA) == 0)
	check("their computer knows them", gear.up().all(func(found: Array) -> bool: return found[1][4].tag in gear._links().tags))
	third.living().done_at.erase("set_gear")
	third.living().done_at.erase("move_gear")
	third.mind.senses.knows.erase(Mind.IT)
	third.mind.fear.clear()
	check("they stay there without a reason", Deeds.of("set_gear").plan(third.living(), third).is_empty())
	third.mind.senses.be_told(Mind.IT, Building.place("mailroom_20"), 900.0)
	var job := Deeds.of("set_gear").plan(third.living(), third)
	check("it was in the mailroom: one goes there (%s)" % [job], job.get("does", "") == "takes down")
	_sees_to_it(third, "set_gear", func() -> bool: return gear.at_spot("mail") != [] or gear.at_spot("mail_vent") != [])
	check("  and stands there: %s" % gear.words(), (gear.at_spot("mail") != [] or gear.at_spot("mail_vent") != []) and gear.up().size() == 6)
	var kept: Dictionary = str_to_var(var_to_str(gear.to_save()))
	gear.from_save(kept)
	check("a save keeps what is connected", gear.up().size() == 6)


## Kowalski asks me for it.
func _gear_asks() -> void:
	var gear := alife.watch_gear
	_all_in_case()
	_runs(true)
	_shelf(["mre", "mre", "mre", "mre", "mre", "mre", "mre", "water", "water", "water", "water", "water", "water", "water", "medkit", "medkit", "medkit", "medkit", "batteries"])
	third.data.head = true
	alife.police_radio.stage = PoliceRadio.Stage.WORKS # it would come before anything else
	await _meet(third)
	_carry([])
	check("she needs it: %s" % runs.next(), runs.next() == "gear")
	print("      ", runs.offer(third).says)
	var said := runs.accept("gear")
	print("      ", said.says)
	var mine := game.inventory.carried().filter(func(item: Item) -> bool: return item != null and WatchGear.is_gear(item.id))
	check("I have one with a number: %s" % runs.spot, mine.size() == 1 and mine[0].tag == runs.tag and runs.open == "gear" and gear.in_case(WatchGear.SPOTS[runs.spot][0]) == 2)
	check("it is not done yet, and they do not send anybody else there", not runs.is_ready() and gear.free_spot(third) != runs.spot)
	var kept: Dictionary = str_to_var(var_to_str(runs.to_save()))
	runs.from_save(kept)
	check("a save keeps the spot", runs.spot != "" and runs.tag == mine[0].tag)
	var about: Array = WatchGear.SPOTS[runs.spot]
	await _to(Building.place(about[1]), about[2] + 60.0)
	await wait(0.2)
	await game.gadgets.set_up(mine[0], Vector2(about[2] - 4.0, WatchGear.SENSOR_AT), about[3])
	check("set up there it is done", runs.is_ready() and gear.up().size() == 1)
	var thanks := runs.finish(third)
	check("and paid: %s" % thanks, runs.open == "" and runs.done_at.has("gear"))
	runs.done_at.clear()
	runs.accept("gear")
	runs.give_up(third)
	check("whoever gives up brings it back", runs.open == "" and gear.in_case(WatchGear.CAMERA) == 3 and gear.in_case(WatchGear.SENSOR) == 2)


## Somebody they took in does one, once a day.
func _gear_guest() -> void:
	var gear := alife.watch_gear
	_all_in_case()
	game.building.live[20] = true
	_runs(true)
	third.enter(post, 1250.0)
	first.enter(post, 1500.0)
	second.enter(post, 1500.0)
	var who := _taken_in(1100.0)
	goes(1.0)
	var asked := false
	for i in 12:
		third.living().done_at.erase("ask_gear")
		who.memory.erase("sets_gear")
		_sees_to_it(third, "ask_gear", func() -> bool: return not third.living().is_due("ask_gear", 1.0))
		asked = asked or not third.living().is_due("ask_gear", 1.0)
		if who.memory.has("sets_gear"):
			break
	check("somebody is asked and says yes: %s" % who.memory.get("sets_gear", ""), asked and who.memory.has("sets_gear") and DeedsOfGear.carried(who) != "")
	check("  and nobody asks again today", Deeds.of("ask_gear").plan(first.living(), first).is_empty() and Deeds.of("ask_gear").plan(third.living(), third).is_empty())
	var spot: String = who.memory.get("sets_gear", "stairs")
	check("only where no key is needed", WatchGear.SPOTS[spot][6])
	goes(240.0, func() -> bool: return gear.at_spot(spot) != [])
	if gear.at_spot(spot) == []:
		print("      ", who.memory, " ", who.pack, " ", who.place, " ", who.living().job, " afraid ", who.mind.is_afraid(), " plan ", Deeds.of("gear_for_police").plan(who.living(), who), " wants ", alife.band_of(who).wants, " told ", who.living()._is_told_to_stay_in(who))
	check("it stands %s: %s" % [WatchGear.SPOTS[spot][5], gear.words()], gear.at_spot(spot) != [] and not who.memory.has("sets_gear"))
	goes(240.0, func() -> bool: return who.place == post)
	check("and they come back", who.place == post)


## What the computer in the control room tells whoever sits there, and only that.
func _screens() -> void:
	var gear := alife.watch_gear
	_all_in_case()
	game.building.live[20] = true
	for hall: String in Building.HALLS[20]:
		game.building.plugs[Building.place(hall)] = true
	_runs(true)
	third.data.head = true
	first.enter(post, 1500.0)
	second.enter(post, 1560.0)
	third.enter(post, 1000.0)
	check("whoever runs the base sits there, the others don't", not Deeds.of("watch_screens").plan(third.living(), third).is_empty() and Deeds.of("watch_screens").plan(first.living(), first).is_empty())
	third.living().did("watch_screens")
	check("  not without a break", Deeds.of("watch_screens").plan(third.living(), third).is_empty())
	third.living().done_at.erase("watch_screens")
	for spot: String in ["stairs", "lifts", "generator"]:
		gear.take_out(WatchGear.SPOTS[spot][0])
		gear.set_up(spot)
	var place := Building.place("stairs_20")
	var watch := Deeds.of("watch_screens") as DeedsOfScreens.WatchScreens
	third.mind.been.clear()
	for one: Officer in [first, second, third]:
		one.mind.been.erase(place)
	var row: Array = gear.at_spot("stairs")[1]
	game.gadgets._feel(place, row, 1.0, false)
	first.living().did("walk_floor")
	watch._reads_sensors(third.living(), third)
	check("a sensor that nobody answers for: %s" % [gear.moves], gear.moves.size() == 1 and gear.moves[0].place == place and first.living().is_due("walk_floor", 9.0))
	check("  that says nothing about who it was", third.mind.senses.last_known(Mind.IT).is_empty() if third.mind.senses.last_known(Mind.IT) is Dictionary else third.mind.senses.last_known(Mind.IT) == null)
	watch._reads_sensors(third.living(), third)
	check("  and is read once", gear.moves.size() == 1)
	game.clock.advance(1.0)
	game.gadgets._feel(place, row, 1.0, false)
	first.mind.been[place] = game.traces.now()
	watch._reads_sensors(third.living(), third)
	check("one of theirs says that it was them", gear.moves.size() == 1)
	# the camera at the generator looks to the left
	var camera: TripodCamera = gear.cameras()[0]
	var sees := Cctv.reach_of(camera)
	check("a tripod sees one side only: %s" % sees, absf(sees.y - WatchGear.SPOTS.generator[2]) < 4.0 and sees.x < 400.0)
	var room := Building.place("machine_20")
	for node in game.place_called(room).find_children("*", "PixelLight", true, false):
		node.switched_on = true
	alife._lights.clear()
	mimic.place = room
	mimic.x = 450.0
	mimic.state = Mimic.State.LISTEN
	third.mind.lessons.clear()
	watch.looks_at(third.living(), third, camera)
	check("it stands before the camera: light %.2f, seen %s" % [alife.light_at(room, 450.0), gear.seen], gear.seen.size() == 1 and third.mind.senses.since(Mind.IT) < 1.0)
	mimic.x = 720.0
	gear.seen.clear()
	watch.looks_at(third.living(), third, camera)
	check("behind the camera nobody sees it", gear.seen.is_empty())
	mimic.state = Mimic.State.AWAY
	var who := _person("machine_20", 420.0, {name = "Olga Brandt"})
	watch.looks_at(third.living(), third, camera)
	check("a resident on a screen: the others hear of it and may fetch them", gear.people.has(who.id_of()) and first.mind.senses.since(who.id_of()) < 1.0)
	print("      ", GearTalk.report(game))
	game.clock.advance(5.0)
	for i in 5:
		gear.moves.append({place = place, x = 516.0, at = game.traces.now() - 24.0 * i})
	print("      ", GearTalk.report(game))
	check("she sees a habit in it: %s" % gear.habit(), gear.habit().get("place", "") == place)
	check("and says so when I ask", _can_say(third, "What do the cameras show?"))


## It has hit one of the cameras. Whoever watches notices the black picture, and Kowalski asks me for another one.
func _smashed() -> void:
	var gear := alife.watch_gear
	_all_in_case()
	game.building.live[20] = true
	_runs(true)
	_shelf(["mre", "mre", "mre", "mre", "mre", "mre", "mre", "water", "water", "water", "water", "water", "water", "water", "medkit", "medkit", "medkit", "medkit", "batteries"])
	third.data.head = true
	while "batteries" in third.pack:
		third.pack.erase("batteries")
	alife.police_radio.stage = PoliceRadio.Stage.WORKS
	await _meet(third)
	for i in 3:
		gear.take_out(WatchGear.CAMERA)
		gear.take_out(WatchGear.SENSOR)
	gear.set_up("generator")
	(gear.cameras()[0] as TripodCamera).break_it(game)
	check("nobody knows of it yet", gear.lost.is_empty() and runs.next() != "smashed")
	var watch := Deeds.of("watch_screens") as DeedsOfScreens.WatchScreens
	watch._reads_sensors(third.living(), third)
	check("at the screens they see that one is gone: %s" % [gear.lost], gear.lost.size() == 1)
	check("and she asks for another: %s" % runs.next(), runs.next() == "smashed")
	print("      ", runs.offer(third).says)
	runs.accept("smashed")
	_carry(["electric_scrap:3"])
	check("three pieces of scrap will do", runs.has_goods())
	print("      ", runs.hand_over(third).says)
	check("it lies in the case, and my scrap is gone", gear.in_case(WatchGear.CAMERA) == 1 and gear.lost.is_empty() and not game.inventory.has("electric_scrap"))
	gear.set_up("generator")
	check("the new one stands where the old one lay", game.gadgets.all().size() == 1 and gear.at_spot("generator") != [])


## A sensor runs dry after three days.
func _batteries() -> void:
	var gear := alife.watch_gear
	_all_in_case()
	game.building.live[20] = true
	_runs(true)
	_shelf(["mre", "mre", "mre", "mre", "mre", "mre", "mre", "water", "water", "water", "water", "water", "water", "water", "medkit", "medkit", "medkit", "medkit"])
	while runs.take_out("batteries"):
		pass
	third.data.head = true
	while "batteries" in third.pack:
		third.pack.erase("batteries")
	alife.police_radio.stage = PoliceRadio.Stage.WORKS
	await _meet(third)
	for i in 3:
		gear.take_out(WatchGear.CAMERA)
		gear.take_out(WatchGear.SENSOR)
	gear.set_up("lifts")
	var row: Array = gear.at_spot("lifts")[1]
	check("it runs", game.gadgets.is_running(row) and gear.empty_ones().is_empty())
	row[4].runs_out = game.traces.now() - 0.1
	check("then it is empty", not game.gadgets.is_running(row) and gear.empty_ones() == ["lifts"])
	check("without batteries they can do nothing, so she asks: %s" % runs.next(), Deeds.of("set_gear").plan(third.living(), third).is_empty() and runs.next() == "batteries")
	runs.accept("batteries")
	_carry(["batteries", "batteries"])
	var step := runs.hand_over(third)
	check("I may choose what I get: %s" % step.says, step.answers.size() == 4 and runs.count("batteries") == 2 and runs.open == "")
	first.enter(post, 1500.0)
	first.living().stop()
	print("      ", step.answers[2].do.call().says)
	check("one of them walks with me", first.comes_with_me() or second.comes_with_me())
	alife.partners.drop(first)
	alife.partners.drop(second)
	_sees_to_it(third, "set_gear", func() -> bool: return game.gadgets.is_running(row))
	check("they change it themselves", game.gadgets.is_running(row) and runs.count("batteries") == 1)


## What she pins on the map is what they have seen, and I can read it.
func _pins() -> void:
	var gear := alife.watch_gear
	_all_in_case()
	game.building.live[20] = true
	game.building.plugs[Building.place("hall_20_north")] = true
	_runs(true)
	third.data.head = true
	third.enter(post, 700.0)
	third.mind.senses.knows.erase(Mind.IT)
	third.living().done_at.erase("pin_map")
	check("nothing to pin, nothing to do", Deeds.of("pin_map").plan(third.living(), third).is_empty())
	third.mind.senses.be_told(Mind.IT, Building.place("hall_22_east"), 500.0)
	check("only she does it", Deeds.of("pin_map").plan(first.living(), first).is_empty())
	_sees_to_it(third, "pin_map", func() -> bool: return gear.pins.size() == 1)
	check("one pin: %s" % [gear.pins], gear.pins.size() == 1 and gear.pins[0].place == Building.place("hall_22_east"))
	third.living().done_at.erase("pin_map")
	check("and not twice", Deeds.of("pin_map").plan(third.living(), third).is_empty())
	for pin: Dictionary in gear.pins:
		check("it has a spot on the map", SightingMap.spot_of(game, pin, Rect2(0, 0, 40, 40)).x == 40.0)
	await _to(post, 336.0)
	await wait(0.2)
	(game.level.get_node("SightingMap") as SightingMap).use(game)
	await wait(0.2)
	check("I can read it", get_tree().root.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is SightingMap.Close))
	var kept: Dictionary = str_to_var(var_to_str(gear.to_save()))
	gear.from_save(kept)
	check("a save keeps the pins", gear.pins.size() == 1)


## A wrecked generator: one of them repairs it, and the others stand apart and look out, whichever band they belong to.
func _one_works() -> void:
	var engine: Generator = game.building.generator_of(20)
	var room := Building.place("machine_20")
	_runs(false)
	engine.wrecked = true
	engine.repaired = 0.0
	for one: Officer in [first, second, third]:
		one.enter(room, engine.position.x - 150.0)
		one.living().stop()
		(one.living() as Duty).engine = "wrecked"
		for id: String in ["electric_scrap", "electric_scrap", "spark_plug"]:
			one.gets(id)
	check("the patrol goes to repair it", _starts(first, "start_engine"))
	check("so the post does not", Deeds.of("start_engine").plan(third.living(), third).is_empty())
	(third.living() as Duty).begin("start_engine", {place = room, x = first.living().job.x, worth = 2.0}) # it did not hear of that
	var worst := INF
	var most := 0
	var deaf := func() -> bool: # noises from before would call them away
		for one: Officer in [first, second, third]:
			one.mind.senses.knows.erase(Alife.SOMEBODY)
		return false
	goes(14.0, deaf) # until each has found their place
	for i in 40:
		goes(0.5, deaf)
		var there := [first, second, third].filter(func(one: Officer) -> bool: return one.place == room)
		most = maxi(most, there.filter(func(one: Officer) -> bool: return one.does == Soldier.Does.WORKS).size())
		for a: Officer in there:
			for b: Officer in there:
				if a != b:
					worst = minf(worst, absf(a.x - b.x))
	print("      ", [first, second, third].map(func(one: Officer) -> String: return "%s %d %s" % [one.place.get_file(), one.x, Soldier.Does.keys()[one.does]]), " repaired ", engine.repaired, " wrecked ", engine.wrecked, " runs ", engine.running, " jobs ", first.living().job, third.living().job)
	check("one of them works, not two (%d)" % most, most == 1 and engine.repaired > 0.0)
	check("nobody stands inside another (%.0f)" % worst, worst > 40.0)
	engine.wrecked = false
	engine.repaired = 0.0
	for one: Officer in [first, second]: # and on the way
		one.enter(Building.place("hall_20_north"), 300.0)
	for i in 120:
		alife.band_of(first).travel(first, first.place, 1500.0, Person.WALKS, STEP)
		alife.band_of(second).travel(second, second.place, 1500.0, Person.WALKS, STEP)
	check("two who walk the same way do not walk as one (%.0f)" % absf(first.x - second.x), absf(first.x - second.x) > 20.0)


## They ask for my ID, I show it, and then I ask about the radio: no answer of the arrest comes back.
func _talks_on() -> void:
	alife.holding.knows_me = false
	_carry(["id_card"])
	await _meet(third)
	var talk := Dialogue.new(third.talk(), third)
	var step := talk.step(-1)
	var says := func(from: Array, words: String) -> int: return from.find_custom(func(one: String) -> bool: return words in one)
	check("they want to see an ID: %s" % [step.answers], says.call(step.answers, "Here is my ID") >= 0)
	step = talk.step(says.call(step.answers, "Here is my ID"))
	var all: Array = step.answers
	check("then we can talk", all.size() > 5)
	check("nobody wants my ID any more", not third.wants_papers())
	for line: String in ["Is anybody coming to rescue us?", "What do you need?", "Have you seen that thing anywhere?"]:
		if line in step.answers:
			step = talk.step(_at(step.answers, line))
			check("after \"%s\" the same answers follow" % line, step.answers.size() > 5 and says.call(step.answers, "my ID") < 0)
	alife.stops.from_save({})


## Somebody who was shot in a hall where I am not: whoever watches them sees them lie there.
func _lies_there() -> void:
	var hall := Building.place("hall_20_north")
	await _to(post, 700.0)
	third.enter(hall, 900.0)
	_rests(third)
	var who := _person("hall_20_north", 1100.0)
	who.data.gun = ""
	who.be_shot(900.0, 0.1, third)
	who.needs.levels.health = 0.2
	who.bring_down()
	for i in 80:
		goes(STEP)
	game.spectator.follow(who)
	await wait(0.3)
	goes(0.5)
	check("they lie in that hall, not in mine: %s" % [who._fall], who.does == Soldier.Does.DOWN and is_instance_valid(who._fall) and who._fall.get_parent() == game.place_called(hall) and who._fall.is_visible_in_tree())
	game.spectator.stop()


## Three showers and two toilets, for the survivor and for them.
func _showers() -> void:
	var wash := Building.place("wash_20")
	var level := game.place_called(wash)
	var stalls := level.get_children().filter(func(node: Node) -> bool: return node is Shower)
	check("three showers and two toilets", stalls.size() == 3 and stalls.all(func(one: Shower) -> bool: return one.curtained) and level.get_children().filter(func(node: Node) -> bool: return node is Toilet).size() == 2)
	alife.partners.with.clear()
	var duty := third.living() as Duty
	duty.engine = "runs"
	_runs(true)
	third.enter(post, 1500.0)
	duty.done_at.clear()
	var deed := Deeds.of("wash")
	game.water_works = false
	check("not without water", deed.plan(duty, third).is_empty())
	game.water_works = true
	var next := deed.plan(duty, third)
	check("an officer wants a shower: %s" % [next], not next.is_empty() and duty.can_go(third, next, deed))
	if next.is_empty():
		return
	await _to(wash, 540.0)
	level.set_power(true)
	for light: PixelLight in level.find_children("*", "PixelLight", true, false):
		light.switched_on = true
	duty.begin("wash", next)
	var hidden := [false]
	print("      %.0f s there" % goes(90.0, func() -> bool: return DeedsOfWashing.stall_of(third) != ""))
	third.show_himself(0.02)
	hidden[0] = not third.visible
	await wait(0.3)
	var stall := level.get_node(NodePath(next.stall)) as Shower
	check("behind the curtain, and nobody sees them: %s" % third.place, hidden[0] and stall.is_taken and stall.washes_here(game) == third)
	if OS.get_cmdline_user_args().size() > 1: # a folder for pictures, and the part
		await picture("officer_washes")
	print("      %.0f s in it" % goes(40.0, func() -> bool: return DeedsOfWashing.stall_of(third) == ""))
	third.show_himself(0.02)
	await wait(0.3)
	check("out again, and not twice a day", third.visible and not stall.is_taken and deed.plan(duty, third).is_empty())
	var mine: Shower = stalls[0]
	game.mimic.state = Mimic.State.AWAY
	game.survivor.world_x = mine.global_position.x
	game.needs.levels.sanity = 0.3
	mine.use(game)
	await wait(5.0)
	check("I take one", game.washing)
	if OS.get_cmdline_user_args().size() > 1: # a folder for pictures, and the part
		await picture("i_wash")
	await wait(8.0)
	check("and feel better: %.2f" % game.needs.levels.sanity, not game.washing and game.needs.levels.sanity > 0.6)


## Where that is among the answers, in the words of a resident or of a police officer.
static func _at(answers: Array, words: String) -> int:
	return answers.find_custom(func(line: String) -> bool: return line in [words, CopTalk.TO_COPS.get(words, words), CopTalk.MINE.get(words, words), CopTalk.TO_BOSS.get(words, words), words.replace("Put one", "Set one up"), words.replace("Put one", "I'd put one").replace(".", ", Lieutenant.")])


## Kowalski says "a word about our supplies" to her detective, comes over, and it is about them.
func _supplies() -> void:
	Careers.chosen = "police"
	alife.greetings.from_save({})
	alife.greetings._me_next = 0.0
	await _meet(third)
	_shelf(["mre", "mre", "water", "water", "water", "water", "water", "water", "water", "medkit", "medkit", "medkit", "medkit"])
	for id: String in ["radio", "plug"]:
		runs.done_at[id] = game.traces.now()
	first.enter(post, 700.0)
	second.enter(post, 760.0)
	check("food is what they lack", runs.next() == "food")
	third.enter(post, 1420.0)
	third.facing = -1.0
	var calls := func() -> bool:
		_sees_me(third)
		return alife.greetings.reason_of(third) == "job"
	live(8.0, calls)
	check("she calls me: %s" % third.says, calls.call() and "upplies" in third.says or "food" in third.says)
	# I walk away.
	live(4.0, func() -> bool:
		game.survivor.velocity = -120.0
		game.survivor.world_x -= 120.0 * STEP
		_sees_me(third)
		return not alife.greetings.waits_for_me(third))
	game.survivor.velocity = 0.0
	check("I walk on, and she says so: %s" % third.says, third.says in PoliceTalk.BOSS_IT_CAN_WAIT and not alife.greetings.told.has("job:food"))
	check("when I talk to her now, that comes first: %s" % Dialogue.new(Openers.begins(game, third, third.talk()), third).step(-1).says, "2 meals" in Dialogue.new(Openers.begins(game, third, third.talk()), third).step(-1).says)
	game.clock.advance(0.5)
	live(3.0, calls)
	check("not right away again", not alife.greetings.waits_for_me(third))
	game.clock.advance(0.6)
	game.teleport(post, 1240.0)
	await wait(0.1)
	live(8.0, calls)
	check("an hour later she does: %s" % third.says, alife.greetings.waits_for_me(third))
	for i in 4: # a noise may come between, then she tries it again soon
		live(12.0, func() -> bool:
			_sees_me(third)
			return Conversation.current(game) != null)
		if Conversation.current(game):
			break
		print("      %s" % third.says)
		game.clock.advance(Greetings.FOR_DETECTIVE_SOON)
		third.mind.senses.knows.clear()
		third.living().stop()
		third.enter(post, 1330.0)
	var talk := Conversation.current(game)
	check("she comes over and begins to talk (%d px away)" % absf(third.x - game.survivor.world_x), talk != null and talk.with == third)
	if talk == null:
		return
	print("      %s\n      %s" % [game.speech.last, talk._answers])
	if OS.get_cmdline_user_args().size() > 1:
		game.set_anchors_preset(Control.PRESET_TOP_LEFT) # there is no screen above it here that it could fill
		game.set_deferred("size", Vector2(get_window().size))
		game.set_deferred("position", Vector2.ZERO)
		await wait(3.0)
		await picture("supplies")
	talk.close()
	await wait(0.1)
	var step := _asks_for("food")
	check("every way out has words: %s" % [step.answers], step.answers.has("I'll look for food myself.") and step.answers.has("We should ration the food.") and step.answers.has("I need time to think about it, Lieutenant."))
	var usual: float = first.needs.wears.food
	print("      %s" % _picks("food", "We should ration the food.").says)
	first.pass_time(0.01)
	check("rations: food goes %.2f as fast, and they tire faster" % (first.needs.wears.food / usual), is_equal_approx(first.needs.wears.food, usual * Quartermaster.SHORT) and first.needs.wears.rest > 1.0)
	check("she does not ask for it again today", runs.next() != "food")
	check("I can end it", _says(third, "We can drop the rations, Lieutenant.").says == QuartermasterTalk.RATIONS_END)
	first.pass_time(0.01)
	check("and they eat as before", is_equal_approx(first.needs.wears.food, usual) and not first.needs.wears.has("rest"))
	runs.done_at.erase("food")
	print("      %s" % _picks("food", "I need time to think about it, Lieutenant.").says)
	check("not now: she asks again in %.0f hours" % (alife.greetings._soon[third.id_of()] - game.traces.now()), is_equal_approx(alife.greetings._soon[third.id_of()] - game.traces.now(), Quartermaster.LATER))
	_picks("food", "I'll look for food myself.")
	check("I do it myself: an errand", runs.open == "food")
	for id: String in Quartermaster.ERRANDS:
		check("words for the detective about %s: %s" % [id, Openers.calls(third, {what = "job", about = {errand = id, floor = 21}})[0]], not "{" in Openers.calls(third, {what = "job", about = {errand = id, floor = 21}})[0])
	Careers.chosen = "office"


func _sees_me(one: Officer) -> void:
	one.mind.senses.be_told("player", one.place, game.survivor.world_x)
	one.mind.senses._of("player").has_it = true


func _asks_for(id: String) -> Dictionary:
	return Dialogue.new({start = "hello", nodes = {hello = runs._to_detective(third, id)}}, third).step(-1)


func _picks(id: String, words: String) -> Dictionary:
	var talk := Dialogue.new({start = "hello", nodes = {hello = runs._to_detective(third, id)}}, third)
	return talk.step(talk.step(-1).answers.find(words))


## The detective has her send somebody, who looks for it and puts it into the storage.
func _sent_out() -> void:
	Careers.chosen = "police"
	alife.greetings.from_save({})
	await _meet(third)
	_shelf(["mre"])
	first.enter(post, 900.0)
	first.pack.assign(first.pack.filter(func(id: String) -> bool: return not id in Civilian.FOOD))
	var name := first.spoken_name()
	var answers: Array = _asks_for("food").answers
	check("whoever is free can go, not her: %s" % [answers], answers.has("%s could look for food." % name) and not answers.any(func(line: String) -> bool: return third.spoken_name() in line))
	print("      %s" % _picks("food", "%s could look for food." % name).says)
	var order := alife.orders.order_of(first)
	check("he is off", alife.orders.is_at_work(first) and order.get("stocks", "") == "food" and runs._is_out_for("food"))
	var had := runs.count("food")
	live(5.0)
	check("on the way to %s" % first.living().job.get("place", ""), first.living().job.get("deed", "") == "order_find")
	order.found = ["beans", "mre"] # what he finds is chance, so this is given
	first.gets("beans")
	first.gets("mre")
	order.until = game.traces.now()
	first.enter(post, 900.0)
	live(60.0, func() -> bool: return not alife.partners.has(first))
	check("back, it lies in the storage: %d, was %d; %s" % [runs.count("food"), had, first.says], runs.count("food") == had + 2 and not first.pack.has("beans"))
	check("he belongs to the others again", not first.comes_with_me() and alife.band_of(first) == alife.band_of(third))
	var why := Openers.all(game, third).filter(func(it: Dictionary) -> bool: return it.what == "back")
	check("she tells me", why.size() == 1)
	if why:
		print("      %s  %s" % [Openers.calls(third, why[0]), Openers._node(game, third, why[0]).says])
	check("once", runs.back.is_empty())
	Careers.chosen = "office"


## Ten people whom the detective sent there, and what they do with the place in two days.
func _ten_live() -> void:
	Careers.chosen = "police"
	await _meet(third)
	_shelf(["mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "mre", "water", "water", "water", "water", "water", "water", "water", "water", "water", "water"])
	var all := []
	for i in 11:
		var one := put("test_lives_%d" % i, "survivors", "hall_20_north", 700.0 + 40.0 * i, {does = "settles", home = "apt_2006" if i % 2 else "", pack = ["beans", "beans", "beans", "water", "water", "water"], sleeps = [23.0, 6.0], loud = 0.2, careful = 0.3, brave = 0.5, temper = 0.3}) as Civilian
		one.memory.met = true
		all.append(one)
	check("there is room for ten, and not for eleven", all.map(func(one: Civilian) -> bool: return alife.custody.moves_in(one)).count(true) == 10 and not alife.custody.has_room(true))
	check("the officers would have stopped at %d" % Custody.GUESTS, alife.custody.is_full())
	all[-1].enter(Building.place("hall_26_north"), 900.0) # not before their eyes
	alife.lose(all.pop_back(), null)
	live(150.0, func() -> bool: return all.all(func(one: Civilian) -> bool: return Building.home_of(Building.short(one.place)) == Building.short(post)))
	check("they walk there by themselves: %s" % [all.map(func(one: Civilian) -> String: return Building.short(one.place))], all.all(func(one: Civilian) -> bool: return Building.home_of(Building.short(one.place)) == Building.short(post)))
	var did := {}
	var ate_at := {}
	var sat_at := {}
	var slept := {}
	var most := 0
	var crew := [first, second, third]
	game.clock.hour = 20.5
	all[0].needs.levels.food = Person.EATS_BELOW - 0.1 # one of them is hungry before the night
	all[0].kit.rations = 1
	var hours: float = float(OS.get_environment("HOURS")) if OS.get_environment("HOURS") else 4.0 # HOURS=14 for the morning as well
	for step in int(hours * 60.0): # three seconds at a time
		live(3.0)
		var beds := {}
		for one: Civilian in all + crew:
			if not is_instance_valid(one) or not one.is_out():
				continue
			if one.does == Soldier.Does.SLEEPS:
				var it := InBed.of(game, one.place, one.x, one)
				if it:
					beds[[one.place, it.at]] = beds.get([one.place, it.at], 0) + 1
					slept[one.id_of()] = Building.short(one.place)
			elif one.does == Soldier.Does.EATS:
				ate_at[Building.short(one.place)] = ate_at.get(Building.short(one.place), 0) + 1
			elif one in all and one.does == Soldier.Does.STANDS and Person.is_in([8.0, 22.0], game.clock.hour):
				sat_at[Building.short(one.place)] = sat_at.get(Building.short(one.place), 0) + 1
			if DeedsOfWashing.stall_of(one):
				did[[one.id_of(), one.living().job.deed]] = true
		most = maxi(most, beds.size())
		if step % 60 == 0:
			print("      %04.1f: %s" % [game.clock.hour, (all + crew).map(func(one: Civilian) -> String: return "%s %s %s" % [Building.short(one.place).trim_suffix("_20"), Soldier.Does.keys()[one.does].to_lower(), one.living().job.get("deed", "")] if is_instance_valid(one) and one.is_out() else "-")])
		if beds.values().any(func(many: int) -> bool: return many > 1):
			check("two lie in the same bed: %s" % [beds], false)
			break
	print("      most in beds at once: %d; slept %s" % [most, slept])
	print("      ate in %s, spent the day in %s" % [ate_at, sat_at])
	var alive := all.filter(func(one: Civilian) -> bool: return one.is_out())
	check("everybody they took in slept in a bed of their own (%d of %d)" % [alive.filter(func(one: Civilian) -> bool: return slept.has(one.id_of())).size(), alive.size()], alive.size() == 10 and alive.all(func(one: Civilian) -> bool: return slept.has(one.id_of())))
	check("they shower: %d, and use the toilet: %d" % [did.keys().filter(func(it: Array) -> bool: return it[1] == "wash").size(), did.keys().filter(func(it: Array) -> bool: return it[1] == "toilet").size()], did.keys().filter(func(it: Array) -> bool: return it[1] == "wash").size() >= 6 and did.keys().filter(func(it: Array) -> bool: return it[1] == "toilet").size() >= 8)
	check("they eat in the kitchen", ate_at.get("checkpoint_20_up", 0) > 0)
	Careers.chosen = "office"


## Pictures of it: the room for guests at night, the bench in the ready room, and a stall that is taken.
func _lives_look() -> void:
	if OS.get_cmdline_user_args().size() < 2: # needs a window
		return
	var draws := RenderingServer
	draws.render_loop_enabled = false # needs --fixed-fps
	for room: String in ["guests_20", "ready_20", "checkpoint_20"]:
		game.building.live[20] = true
		game.teleport(Building.place(room), 130.0 if room != "checkpoint_20" else 420.0)
		game.set_anchors_preset(Control.PRESET_TOP_LEFT)
		game.set_deferred("size", Vector2(get_window().size))
		game.set_deferred("position", Vector2.ZERO)
		await wait(0.3)
		var here := Building.place(room)
		var looks := ["apt_2408", "apt_2404", "apt_2406", "apt_2006"]
		var spots := []
		if room == "guests_20":
			for bed: Bed in InBed.beds(game, here).slice(0, 3):
				spots.append_array(InBed.spots(bed))
		else:
			spots = [925.0, 978.0, 1069.0] if room == "ready_20" else [190.0, 330.0]
		for i in spots.size():
			var one := put("test_look_%s_%d" % [room, i], "survivors", room, spots[i], {does = "shelters", home = "checkpoint_20", pack = [], sleeps = [23.0, 6.0], loud = 0.2, careful = 0.3, brave = 0.5, temper = 0.3, she = i % 2 == 0, body = ["", "", "old", "", "", "old"][i]}) as Civilian
			one.start(Soldier.Does.SLEEPS if room == "guests_20" else Soldier.Does.STANDS)
			one.facing = 1.0
			alife.band_of(one).want(Band.Wants.REST)
		game.building.plugs[Building.place("hall_20_north")] = true
		game.survivor.facing = 1.0
		game.teleport(here, 470.0 if room == "guests_20" else (900.0 if room == "ready_20" else 420.0))
		game.level.set_power(true)
		for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = true
		alife.greetings._me_next = INF
		for i in 420:
			for one: Folk in alife.people:
				if one.place == here and str(one.data.id).begins_with("test_look"):
					one.x = spots[int(str(one.data.id).get_slice("_", str(one.data.id).get_slice_count("_") - 1))]
					one._for += 1.0 / 60.0
					one.show_himself(1.0 / 60.0)
			await get_tree().process_frame
		await wait(1.0)
		draws.render_loop_enabled = true
		await wait(0.2)
		await picture("lives_" + room)
		draws.render_loop_enabled = false
		for one: Folk in alife.people.duplicate():
			if str(one.data.id).begins_with("test_look"):
				one.hide()
				one.enter(Building.place("hall_26_north"), 900.0)


## Pictures of the rooms of the base and of the halls around it, with all lamps on. After the folder: "floor_look".
func _floor_look() -> void:
	if OS.get_cmdline_user_args().size() < 2: # needs a window
		return
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	game.building.live[20] = true
	game.clock.hour = 13.0
	for hall: String in Building.HALLS[20]:
		game.building.plugs[Building.place(hall)] = true
	game.uv_lamps.from_save({}) # back in the flat of the gamer
	game.uv_lamps.update()
	var gamer := Flats.door_of(Flats.GAMERS)
	for spot: Array in [[gamer, 1080.0], [gamer, 1430.0], ["checkpoint_20", 1050.0], ["checkpoint_20", 1650.0], ["ready_20", 420.0], ["ready_20", 1050.0], ["morgue_20", 500.0], ["cells_20", 850.0], ["guests_20", 800.0], ["hall_20_north", 1300.0], ["hall_20_north", 1750.0], ["hall_20_west", 660.0], ["hall_20_east", 660.0], ["hall_20_south", 1200.0]]:
		game.teleport(Building.place(spot[0]), spot[1])
		game.set_anchors_preset(Control.PRESET_TOP_LEFT)
		game.set_deferred("size", Vector2(get_window().size))
		game.set_deferred("position", Vector2.ZERO)
		await wait(0.3)
		game.level.set_power(true)
		for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = true
		await wait(1.2)
		RenderingServer.render_loop_enabled = true
		await wait(0.2)
		await picture("floor_%s_%d" % [spot[0], spot[1]])
		RenderingServer.render_loop_enabled = false


## Whoever sits in a cell gets their meals from the Lieutenant, out of the storage, and a bandage when they are hurt.
func _feeds() -> void:
	await _to(post, 700.0)
	_shelf(["beans", "beans", "water", "water", "bandage"])
	third.enter(post, 700.0)
	_rests(third)
	first.enter(Building.place("barracks_20"), 303.0)
	_rests(first)
	var who := _person("cells_20", 250.0)
	alife.holding.put_in(who, 0)
	who.needs.levels.health = 0.5
	who.pack.clear()
	alife.holding.inside[who.id_of()].fed = alife.holding._now() - Holding.MEALS
	alife.holding._wait = 0.0
	alife.holding.run(0.1)
	check("the Lieutenant sees to it herself: %s" % [alife.holding._errand], runs.is_head(third) and alife.holding._errand.get("by", "") == third.id_of())
	var before := runs.count("food")
	var was_there := [false]
	var took := goes(120.0, func() -> bool:
		was_there[0] = was_there[0] or third.place == third.living().store_path()
		return alife.holding._errand.is_empty())
	print("     ", game.speech.history.slice(-2).map(func(line: Speech.Heard) -> String: return line.words))
	check("she goes to the storage first (%.0f s)" % took, was_there[0] and took < 119.0)
	check("they have food, water and a bandage: %s, %s" % [who.pack, who.kit.rations], who.kit.rations + who.pack.size() >= 3)
	check("which is gone from the shelf", runs.count("food") == before - 1)
	alife.holding.inside[who.id_of()].fed = alife.holding._now() - Holding.MEALS
	third.start(Soldier.Does.SLEEPS)
	alife.holding._wait = 0.0
	alife.holding.run(0.1)
	check("while she sleeps a trooper does it", alife.holding._errand.get("by", "") in [first.id_of(), second.id_of()])
	alife.holding._errand = {}
	alife.holding.lets_out(who)


func _dies(one: Officer, room: String, x: float) -> String:
	one.enter(Building.place(room), x)
	var id := one.id_of()
	alife.lose(one, null)
	return id


## A colleague died in their own base and has the tag on him: nobody asks me for it.
func _tag_at_home() -> void:
	await _to(post, 700.0)
	var id := _dies(second, "cells_20", 900.0)
	var tag: Dictionary = alife.teams.tags[id]
	tag.at -= 30.0 # long ago, while the others were out
	tag.who = {first.id_of(): "asks", third.id_of(): "asks"}
	for one: Officer in [first, third]:
		one.enter(post, 700.0 if one == third else 1300.0)
		_rests(one)
		one.mind.trauma.loses(id, "told", post)
	alife.teams.run(1.0)
	check("one of them means to get it: %s" % [tag.who], tag.who.values().count("goes") == 1)
	check("and nobody asks me", alife.teams.missing(first) == "" and alife.teams.missing(third) == "")
	var took := game.traces.now()
	_sees_to_it(first if tag.who[first.id_of()] == "goes" else third, "take_tag", func() -> bool: return tag.done)
	took = (game.traces.now() - took) * 180.0
	check("they have it after %.0f s" % took, tag.done and tag.get("taken_by", "") in [first.id_of(), third.id_of()])
	tag.done = true


## I carried it there and put it on the floor, and they never heard who died. It is found by whoever passes.
func _tag_on_shelf() -> void:
	await _to(post, 700.0)
	first.enter(Building.place("barracks_20"), 303.0)
	_rests(first)
	var id := _dies(second, "cells_20", 900.0)
	var tag: Dictionary = alife.teams.tags[id]
	var lies := alife.teams.duty.body_of(id)
	var at := alife.teams.duty.item_in(lies, id)
	Stash.drop(game.place_called(post), lies.body.items[at], 900.0)
	lies.body.items[at] = null
	tag.who = {}
	tag.place = Building.place("hall_24_north")
	third.enter(Building.place("ready_20"), 900.0)
	_rests(third)
	third.living().stop()
	alife.teams.run(1.0)
	check("nobody knows of it", not "goes" in tag.who.values())
	third.enter(post, 1050.0)
	alife.teams.run(1.0)
	check("she sees it on the floor: %s" % [tag.who], tag.who.get(third.id_of(), "") == "goes")
	_sees_to_it(third, "take_tag", func() -> bool: return tag.done)
	check("and picks it up", tag.get("taken_by", "") == third.id_of())


## The dead of floor 20 go into the cold room, a dead colleague's tag first.
func _cold() -> void:
	await _to(post, 700.0)
	var cold := Building.place(Building.NYPD.morgue.room)
	var way := game.building.route(post, 400.0, cold, 500.0)
	check("there is a way into it", not way.is_empty())
	var id := _dies(second, "checkpoint_20", 1000.0)
	alife.teams.tags[id].who = {}
	third.enter(post, 900.0)
	_rests(third)
	var lies := game.carrion.called("folk:" + id)
	Undertaking.knows_it_lies(third, lies)
	_sees_to_it(third, "bag_body", func() -> bool: return lies.place == cold and third.tows == null and first.tows == null)
	check("she brings him there: %s %.0f" % [lies.place.get_file(), lies.x], lies.place == cold and lies.body.bagged == "army")
	check("and one of them has his tag", alife.teams.tags[id].done and lies.body.items.all(func(item: Item) -> bool: return item == null or item.id != Teamwork.TAG))
	check("the next one goes beside him: %s" % [game.undertaking.away_from(post, third)], game.undertaking.away_from(post, third)[1] < 900.0)
	var other := _person("hall_20_north", 1100.0)
	check("others still use the landing", Building.short(game.undertaking.away_from(other.place, other)[0]) == "stairs_20")
