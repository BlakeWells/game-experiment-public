extends "res://dev/flats.gd"
## Development only: the gas that bodies give off, what masks do about it, and what people do. After `--` a folder for pictures, and "pictures" for
## nothing else.

const ROOM := "apt_2502"
const HALL := "hall_25_west"
var gas: CorpseGas


func _ready() -> void:
	SaveGame.file = "user://gas_test_%d.save" % OS.get_process_id()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	seed(5)
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game, game.mimic, game.squad, game.flight, game.factions, game.alife, game.converts]:
		one.set_process(false)
	gas = game.toxic_air.gas
	gas.thick.clear()
	for id: String in game.carrion.all().map(func(one: Carrion.Remains) -> String: return one.id):
		game.carrion.called(id).body.left = 0.0 # only what is put there here
	if not "pictures" in OS.get_cmdline_user_args():
		_checks()
	await _pictures()
	print("WRONG in total: ", bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _checks() -> void:
	_spreads()
	_stacks()
	_goes_away()
	_masks()
	_survivor()
	_people()
	_sleeper()
	_saves()


func pass_days(days: float) -> void:
	game.clock.advance(days * 24.0)
	gas.run(game.traces.now())


func level_in(short: String) -> int:
	return gas.level_in(Building.place(short))


func put_body(short: String, x := 600.0) -> Carrion.Remains:
	return game.carrion.leave(Building.place(short), x, "")


func clear() -> void:
	for one in game.carrion.all():
		one.body.left = 0.0
	gas.thick.clear()
	gas.bodies.clear()
	gas._last = -1.0
	gas.run(game.traces.now())


func _spreads() -> void:
	clear()
	put_body(ROOM)
	gas.run(game.traces.now())
	pass_days(0.9)
	check("nothing on the first day", gas.thick.is_empty())
	pass_days(0.3)
	check("after a day it is in the room", level_in(ROOM) == 1 and level_in(HALL) == 0)
	pass_days(1.0)
	check("a day later in the hall outside, through the shut door", level_in(HALL) == 1 and level_in("hallway") == 0)
	pass_days(1.0)
	check("and a day later round the corner", level_in("hallway") == 1 and level_in("stairs_25") == 1 and level_in("hall_25_east") == 0)
	check("one body never makes more than level 1", gas.thick.values().max() <= 1.0)
	var far := gas.thick.size()
	pass_days(1.0)
	check("on and on (%d places, then %d)" % [far, gas.thick.size()], gas.thick.size() > far)
	check("not into the open air", not gas.thick.keys().any(func(path: String) -> bool: return Building.is_outside(path)))


func _stacks() -> void:
	clear()
	for i in 2:
		put_body(ROOM, 500.0 + 100.0 * i)
	pass_days(1.4)
	check("two bodies make level 2", level_in(ROOM) == 2)
	for i in 3:
		put_body(ROOM, 700.0 + 100.0 * i)
	pass_days(1.4)
	check("five make level 3, and no more", level_in(ROOM) == 3 and gas.thick[Building.place(ROOM)] <= 3.0)
	check("which is as thick next door (%d)" % level_in(HALL), level_in(HALL) == 3)
	pass_days(1.0)
	check("and thinner two places on (%d)" % level_in("hallway"), level_in("hallway") == 2)
	clear()
	put_body(ROOM)
	put_body("apt_2501")
	pass_days(3.5)
	check("piles in two rooms do not add up", gas.thick.values().max() <= 1.0 and level_in(HALL) == 1)


func _goes_away() -> void:
	clear()
	var one := put_body(ROOM)
	pass_days(1.5)
	game.carrion.put(one, Building.place("apt_2404"), 500.0)
	pass_days(0.4)
	check("a body that was carried off takes the gas along", level_in(ROOM) == 0 and level_in("apt_2404") == 1)
	one.body.left = 0.0
	pass_days(0.4)
	check("bones give off none", gas.thick.is_empty())
	clear()
	one = put_body(ROOM)
	one.body.covered = true
	pass_days(1.5)
	check("under a sheet it takes longer", level_in(ROOM) == 0)
	pass_days(0.8)
	check("but it comes", level_in(ROOM) == 1)
	clear()
	put_body(ROOM)
	pass_days(9.0)
	check("after a week it is over", gas.thick.is_empty())


func _masks() -> void:
	for id: String in ["rag_mask", "sewn_mask", "bandana", "n95", "gas_mask"]:
		var kept := [1, 2, 3].map(func(level: int) -> float: return ToxicAir.keeps_out(id, level))
		print("      %s keeps out %s" % [id, kept])
		check("%s is enough for level 1" % id, kept[0] == 1.0)
		check("%s in level 3" % id, kept[2] == 1.0 if id == "gas_mask" else kept[2] < 0.35)
	check("a welding mask is for sparks", ToxicAir.keeps_out("welding_mask", 1) == 0.0 and ToxicAir.keeps_out("", 1) == 0.0)


## Seconds of it, without the rest of the game.
func breathe(level: int, mask: String, seconds: float) -> float:
	gas.thick[Building.place(ROOM)] = float(level)
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new(mask) if mask else null
	game.needs.levels.health = 1.0
	for i in int(seconds * 10.0):
		game.toxic_air.update(game, 0.1)
	return game.needs.levels.health


func _survivor() -> void:
	clear()
	game._enter(Building.place(ROOM), "Wall")
	game.survivor.let_go()
	game._travelling = false
	check("level 1 with a rag: nothing (%.2f)" % breathe(1, "rag_mask", 60.0), breathe(1, "rag_mask", 60.0) == 1.0)
	var bare := breathe(1, "", 60.0)
	check("without anything it wears one down (%.2f)" % bare, bare < 0.99 and bare > 0.9)
	bare = breathe(1, "", 1500.0)
	check("but not to death (%.2f)" % bare, absf(bare - ToxicAir.SPARES) < 0.01)
	var rag := breathe(2, "rag_mask", 40.0)
	var n95 := breathe(2, "n95", 40.0)
	check("level 2: a rag helps (%.2f), an N95 more (%.2f)" % [rag, n95], rag < n95 and n95 > 0.9 and rag > breathe(2, "", 40.0))
	n95 = breathe(3, "n95", 40.0)
	var full := breathe(3, "gas_mask", 40.0)
	check("level 3: an N95 does not do (%.2f), a gas mask does (%.2f)" % [n95, full], n95 < 0.6 and full == 1.0)
	game.inventory.worn[Item.SLOTS.find("face")] = null
	game.needs.levels.health = 1.0


func add_somebody(id: String, more := {}) -> Folk:
	var one := game.alife.add({id = id, name = id.capitalize(), home = ROOM, place = Building.place(ROOM), x = 600.0, does = "settles", career = "nurse"}.merged(more, true))
	one.place = Building.place(ROOM)
	one.x = 600.0
	one.start(Soldier.Does.STANDS)
	return one


func live(seconds: float, done := Callable()) -> float:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(0.1 / 180.0)
		game.alife._process(0.1)
		gone += 0.1
		if done.is_valid() and done.call():
			break
	return gone


func _people() -> void:
	clear()
	game._enter(Building.place("hall_24_south"), "FromLeft")
	game.alife.people.clear()
	game.alife.bands.clear()
	game.clock.hour = 12.0
	var one := add_somebody("ada")
	put_body(ROOM)
	pass_days(1.3)
	gas.thick[Building.place(ROOM)] = 1.0
	live(3.0)
	check("in level 1 they tie a cloth over their mouth", one.mask() == "rag_mask" and one.needs.levels.health > 0.95)
	check("and stay", one.place == Building.place(ROOM) and game.alife.band_of(one).home == ROOM)
	check("and look like it", Folk.dressed(one.data) != null)
	put_body(ROOM)
	put_body(ROOM)
	gas.bodies.clear()
	for body in game.carrion.all():
		if body.is_food():
			gas.bodies[body.id] = {place = body.place, dead = 30.0, here = 6.0}
	gas.thick[Building.place(ROOM)] = 3.0
	var took := live(120.0, func() -> bool: return one.place != Building.place(ROOM))
	check("from level 3 they run (%.0f seconds, %.2f health)" % [took, one.needs.levels.health], one.place != Building.place(ROOM) and one.needs.levels.health > 0.3)
	check("it is their home no longer", game.alife.band_of(one).home != ROOM)
	check("they know why", one.mind.keep_out.chokes_in(Building.place(ROOM)))
	live(200.0)
	check("and do not go back (%s)" % Building.short(one.place), one.place != Building.place(ROOM) and one.needs.levels.health > 0.3)
	var two := add_somebody("eve", {band = "eve"})
	gas.thick[Building.place(ROOM)] = 2.0
	gas._last = game.traces.now()
	gas.bodies.erase(gas.bodies.keys().back())
	took = live(90.0, func() -> bool: return game.alife.band_of(two).home != ROOM and two.place != Building.place(ROOM))
	check("out of level 2 they take their things along (%.0f seconds, %.2f health, home %s)" % [took, two.needs.levels.health, game.alife.band_of(two).home], took < 89.0 and two.needs.levels.health > 0.5)
	game.alife.remove(two)
	var other := add_somebody("bert", {home = "apt_2404", band = "bert"})
	other.place = Building.place("apt_2404")
	check("nobody knows of it by themselves", not other.mind.keep_out.bars(Building.place(ROOM)))
	one.mind.talk_with(other.mind)
	check("but they tell each other", other.mind.keep_out.bars(Building.place(ROOM)))
	var third := add_somebody("cora", {home = "apt_2404", band = "cora"})
	third.start(Soldier.Does.DOWN)
	third.comes_to = 9999.0
	third.place = Building.place(ROOM)
	live(300.0, func() -> bool: return third.does == Soldier.Does.DEAD)
	var last: Dictionary = game.event_log.entries.back() if game.event_log.entries else {}
	check("whoever cannot get away dies of it (%s)" % last.get("cause", ""), third.does == Soldier.Does.DEAD and last.get("cause", "") == "gas")
	var cop := add_somebody("dan", {career = "", wears = {top = "swat"}, band = "dan", home = ""})
	live(20.0)
	check("a gas mask is enough for all of it", cop.needs.levels.health > 0.95 and cop.mask() == "gas_mask")
	gas.thick.clear()
	for body in game.carrion.all():
		body.body.left = 0.0
	one.place = Building.place("hall_24_south")
	live(1.3 * 180.0)
	check("in clean air the cloth comes off again", one.mask() == "" or one.place in gas.thick)
	game.alife.people.clear()
	game.alife.bands.clear()


func _sleeper() -> void:
	clear()
	game._enter(Building.place(ROOM), "Wall")
	gas.thick[Building.place(ROOM)] = 2.0
	game.needs.levels.health = 1.0
	game.toxic_air.sleep(game, 6.0)
	check("nobody dies of it in their sleep (%.2f)" % game.needs.levels.health, absf(game.needs.levels.health - ToxicAir.SPARES_SLEEPER) < 0.02)
	game.needs.levels.health = 1.0
	gas.thick.clear()


func _saves() -> void:
	clear()
	put_body(ROOM)
	pass_days(2.5)
	var before := gas.thick.duplicate()
	var kept: Dictionary = str_to_var(var_to_str(game.toxic_air.to_save()))
	gas.thick.clear()
	gas.bodies.clear()
	game.toxic_air.from_save(kept)
	check("it is saved", gas.thick == before and gas.bodies.size() > 0)
	var id: String = gas.bodies.keys().back()
	game.toxic_air.from_save({id: [Building.place(ROOM), game.traces.now() - 60.0]})
	gas.run(game.traces.now())
	check("saves from before still work", gas.bodies.has(id) and is_equal_approx(gas.bodies[id].here, 36.0))


func _pictures() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	game.set_process(true)
	game.needs.levels.health = 1.0
	clear()
	game.clock.hour = 20.0
	for shot: Array in [["hall_24_west", 640.0, true], ["laundry_23", 500.0, false], [ROOM, 900.0, true]]:
		game._enter(Building.place(shot[0]), "Wall")
		game.survivor.let_go()
		game.survivor.place(shot[1])
		game.level.set_power(shot[2])
		for node in game.level.get_children():
			if node is LightSwitch and shot[2]:
				node.turn(true)
		game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
		game.flashlight.on = shot[0] == "laundry_23"
		for level in 4:
			game.inventory.worn[Item.SLOTS.find("face")] = [null, Item.new("rag_mask"), Item.new("n95"), Item.new("gas_mask")][level]
			game.survivor.wear(game.inventory)
			gas.thick.clear()
			gas.thick[Building.place(shot[0])] = float(level)
			gas._last = game.traces.now()
			await wait(0.7)
			await picture("%s_%d" % [shot[0], level])
