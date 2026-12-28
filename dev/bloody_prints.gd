extends "res://dev/soldiers.gd"
## Development only: whoever walks through the blood of a body leaves bloody footprints that get fainter, and those are read,
## followed and wiped like all other marks. After `--`: a folder for pictures.

const HALL := "hall_24_south"
const BODY := 700.0
var hall := Building.place(HALL)
var soles: BloodySoles
var body: Carrion.Remains
var t: Traces


func _ready() -> void:
	SaveGame.file = "user://bloody_prints_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	RenderingServer.render_loop_enabled = false
	soles = game.bloody_soles
	t = game.traces
	seed(3)
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, game.alife]:
		one.set_process(false)
	for one: Soldier in squad.everybody():
		one.set_process(false)
	mimic.settle()
	mimic.state = Mimic.State.AWAY
	game._show(hall)
	game.survivor.world_x = 300.0
	for one in game.carrion.all().filter(func(it: Carrion.Remains) -> bool: return it.place == hall):
		game.carrion.put(one, Building.place("hall_26_north"), 500.0)
	body = game.carrion.leave(hall, BODY, "res://art/dead_james.png")
	if OS.get_cmdline_user_args():
		await _pictures()
	else:
		await _survivor()
		_others()
		_monster()
		_read()
		await _wiped()
		_kept()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func steps_of(who := "") -> Array:
	return t.in_place(hall).filter(func(mark: Dictionary) -> bool: return mark.kind == "bloody" and (who == "" or Traces.whose(mark) == who))


func over() -> void:
	t.marks.clear()
	t.covered.clear()
	t.strange.clear()
	soles._walks.clear()
	soles.look()


func until(what: Callable, seconds: float) -> void:
	while seconds > 0.0 and not what.call():
		await get_tree().process_frame
		seconds -= get_process_delta_time()


## Somebody goes from one spot to another, a few pixels at a time.
func goes(id: String, from: float, to: float, sneaks := false) -> int:
	var x := from
	soles.walk(id, hall, x, sneaks)
	while x != to:
		x = move_toward(x, to, 3.0)
		soles.walk(id, hall, x, sneaks)
	return steps_of(id).size()


func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _survivor() -> void:
	over()
	game.survivor.world_x = BODY - 160.0
	await wait(0.2)
	press(KEY_D, true)
	await until(func() -> bool: return game.survivor.world_x > BODY + 420.0, 12.0)
	press(KEY_D, false)
	await wait(0.4)
	var all := steps_of("player")
	check("the survivor walks past a body and leaves bloody prints (%d)" % all.size(), all.size() >= 8)
	check("only behind it", all.all(func(mark: Dictionary) -> bool: return mark.x > BODY))
	check("they point the way they went", all.all(func(mark: Dictionary) -> bool: return mark.side == 1.0))
	check("each is fainter than the one before (%.2f to %.2f)" % [all[0].strong, all[-1].strong], range(1, all.size()).all(func(i: int) -> bool: return all[i].strong < all[i - 1].strong))
	check("left and right in turn", range(1, all.size()).all(func(i: int) -> bool: return all[i].y != all[i - 1].y))


func _others() -> void:
	over()
	var many := goes("one", BODY - 200.0, BODY + 900.0)
	check("they stop after some steps (%d)" % many, many == BloodySoles.STEPS)
	over()
	many = goes("one", BODY + 200.0, BODY - 600.0)
	check("the other way as well, pointing there", many >= 12 and steps_of().all(func(mark: Dictionary) -> bool: return mark.side == -1.0 and mark.x < BODY))
	over()
	check("nobody who stays away from it has any", goes("one", BODY + 80.0, BODY + 600.0) == 0)
	many = goes("sneaks", BODY - 100.0, BODY + 900.0, true)
	check("sneaking leaves fewer (%d)" % many, many == BloodySoles.STEPS / BloodySoles.SNEAKS)
	over()
	body.body.left = 0.2
	soles.look()
	many = goes("one", BODY - 100.0, BODY + 900.0)
	check("so does an old one or one that was eaten (%d)" % many, many == BloodySoles.STEPS_OLD)
	over()
	body.body.covered = true
	soles.look()
	many = goes("one", BODY - 100.0, BODY + 900.0)
	check("and one under a sheet (%d)" % many, many == BloodySoles.STEPS_OLD / 2)
	body.body.covered = false
	body.body.left = 1.0
	over()
	# A soldier, somewhere else than the survivor, found by the game itself.
	var man: Soldier = squad.men[0]
	man.start(Soldier.Does.WALKS)
	man.place = hall
	game._show(Building.place("apt_2408"))
	for i in 120:
		man.x = BODY - 100.0 + i * 5.0
		soles._process(0.02)
	check("soldiers leave them too, also where nobody sees it (%d)" % steps_of(man.id_of()).size(), steps_of(man.id_of()).size() >= 10)
	over()
	man.is_carried = true
	for i in 120:
		man.x = BODY - 100.0 + i * 5.0
		soles._process(0.02)
	check("but not one who is carried", steps_of().is_empty())
	man.is_carried = false
	man.start(Soldier.Does.ABOARD)
	game._show(hall)
	over()
	for i in 12:
		goes("crowd %d" % i, BODY - 100.0, BODY + 900.0)
	check("a crowd does not cover the floor (%d)" % steps_of().size(), steps_of().size() == Traces.MOST_BLOODY)
	t.add(hall, 100.0, "sweat")
	check("and pushes out no other marks", t.in_place(hall).size() == Traces.MOST_BLOODY + 1)


func _monster() -> void:
	over()
	mimic.place = hall
	mimic.x = BODY - 150.0
	mimic.state = Mimic.State.ROAM
	for i in 400:
		mimic._move(BODY + 1000.0, hall, Mimic.ROAMS, 0.05)
		soles._process(0.05)
	var feet := t.strange_in(hall).filter(func(mark: Dictionary) -> bool: return mark.kind == "foot")
	var red := feet.filter(func(mark: Dictionary) -> bool: return mark.blood > 0.0)
	check("the monster's own feet are bloody for a while (%d of %d)" % [red.size(), feet.size()], red.size() >= 8 and red.size() < feet.size() and red.all(func(mark: Dictionary) -> bool: return mark.x > BODY - 60.0))
	check("and it leaves no shoe prints", steps_of().is_empty())
	over()
	goes("convert:nurse", BODY - 100.0, BODY + 300.0)
	check("it does not follow those that it made itself", t.near(hall, BODY + 100.0, 300.0).is_empty() and t.next(hall, BODY + 100.0, 0).is_empty())
	goes("player", BODY - 100.0, BODY + 300.0)
	check("it follows the survivor's", t.near(hall, BODY + 100.0, 300.0).get("kind", "") == "bloody")
	mimic.state = Mimic.State.AWAY


func _read() -> void:
	over()
	goes("player", BODY - 100.0, BODY + 300.0)
	squad.leads.start_over()
	check("soldiers read them", squad.leads.signs_in(hall).any(func(clue: Dictionary) -> bool: return clue.kind == "bloody"))
	check("and whoever runs after somebody follows them", t.tracks_ahead(hall, BODY + 60.0, 0)[1].kind == "bloody")
	game.alife._signs.clear()
	var signs := game.alife.signs_in(hall).filter(func(sign: Dictionary) -> bool: return sign.kind == "bloody")
	var man: Soldier = squad.men[0]
	check("everybody else finds them", signs.size() > 5 and not game.alife.is_one_of_theirs(man, signs[0].by))
	check("nobody wonders about those of their own people", game.alife.is_one_of_theirs(man, squad.men[1].id_of()))


func _wiped() -> void:
	over()
	goes("player", BODY - 100.0, BODY + 300.0)
	var mark: Dictionary = steps_of()[3]
	var many := steps_of().size()
	var w := game.wiping
	w.target_is = ""
	w.target = mark
	w._finish(false)
	check("bare hands only smear one", mark in steps_of() and mark.get("smeared", false))
	w.target = mark
	w._finish(true)
	check("a cloth takes it away", steps_of().size() == many - 1)
	soles._walks.player.left = 9
	t.clean_shoes()
	check("washed shoes leave none", soles._walks.player.left == 0)
	await wait(0.1)


func _kept() -> void:
	var many := steps_of().size()
	var kept := t.to_save()
	print("      %d bytes for %d prints" % [JSON.stringify(kept.marks).length(), many])
	t.marks.clear()
	t.from_save(kept)
	check("they are saved", steps_of().size() == many)
	for mark: Dictionary in steps_of():
		mark.at -= 13.0
	t._tidy()
	check("and gone after half a day", steps_of().is_empty())


func _pictures() -> void:
	over()
	game.survivor.world_x = BODY - 160.0
	await wait(0.2)
	press(KEY_D, true)
	await until(func() -> bool: return game.survivor.world_x > BODY + 330.0, 12.0)
	press(KEY_D, false)
	mimic.place = hall
	for i in 14:
		t.add_strange(hall, BODY - 70.0 - i * 32.0, "foot", 0.7, -1.0, 1.0 - i * 0.06)
	game.survivor.world_x = BODY + 60.0
	await wait(1.0)
	await shot("prints_dark")
	for node in game.level.get_children():
		if node is PixelLight:
			node.needs_power = false
			node.switched_on = true
	await wait(1.0)
	await shot("prints_light")
	game.survivor.world_x = BODY - 260.0
	await wait(1.0)
	await shot("prints_monster")


## Frames are only drawn for the pictures, so run this with --fixed-fps 60.
func shot(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await picture(file)
	RenderingServer.render_loop_enabled = false
