extends "res://dev/ragdolls.gd"
## Development only: what converts do to the picture and the lamps, and how they melt, see Distortion and Melting. After `--`:
## "film" with "melts", "person" or "lamps" (for --write-movie), or the name of a part. Without anything: all checks.

const PARTS_HERE := ["lamps", "person", "stays", "melts", "sleeps", "keeps", "cost"]


func _ready() -> void:
	process_priority = 100
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "film":
		films = true
		await _film_of(args[1])
	else:
		for part: String in PARTS_HERE:
			if args.is_empty() or args[0] == part:
				_empty()
				_bury()
				print("--- ", part)
				await call("_check_" + part)
		print("WRONG in total: ", bad)
	get_tree().quit()


func a_lamp(at: float) -> PixelLight:
	var lamp := PixelLight.new()
	lamp.kind = PixelLight.Kind.LAMP
	lamp.reach = 300.0
	lamp.energy = 1.0
	lamp.needs_power = false
	lamp.position = Vector2(at, 90.0)
	game.level.add_child(lamp)
	return lamp


## The Mimic does not run here, and would tell the lamps where it is.
func _process(delta: float) -> void:
	super(delta)
	if game and game.converts:
		PixelLight.haunted_x = game.converts.haunts()
		game.screen.disturb(game.converts.unrest * PixelLight.restless)


func _bury() -> void:
	for one in game.carrion.all().duplicate():
		if one.made:
			for node: Node in [one.picture, one.body]:
				node.get_parent().remove_child(node)
				node.queue_free()


func _dies() -> Carrion.Remains:
	makes(PLACE)
	it.start(Convert.Does.STUNNED)
	await wait(0.3)
	var id := it.id_of()
	hits(it, "p12", NAN, true)
	await wait(3.2)
	return game.carrion.called(id)


func _check_lamps() -> void:
	var lamp := a_lamp(PLACE + 60.0)
	makes(PLACE)
	it.start(Convert.Does.STUNNED)
	it._for = -20.0
	var dips := 0
	var was := lamp.current_energy()
	var falls := false
	var least := was
	for i in 300:
		await get_tree().process_frame
		if it.does != Convert.Does.STUNNED:
			it.start(Convert.Does.STUNNED)
		var now := lamp.current_energy()
		if now < was - 0.0005 and not falls:
			dips += 1
			falls = true
		elif now > was + 0.0005:
			falls = false
		was = now
		least = minf(least, now)
	check("a lamp beside an open face goes down to less than half (%.2f)" % least, least < 0.5)
	check("and gets darker not more than about once a second (%d in %.1f s)" % [dips, 300.0 / 60.0], dips <= 6)
	hits(it, "p12", NAN, true)
	await wait(12.0)
	check("once it is dead the lamp recovers (%.2f)" % lamp.current_energy(), lamp.faltering < 0.05)
	check("and light holds together", PixelLight.torn.is_empty())


func _check_person() -> void:
	var lamp := a_lamp(PLACE + 60.0)
	makes(PLACE)
	it.stage = 0
	it.start(Convert.Does.WAITS)
	await wait(2.5)
	check("one that passes for a person is not torn", not it.is_open() and game.converts.distortion.worst == 0.0 and it._body.material == null)
	check("a lamp near it is only uneasy (%.2f)" % lamp.faltering, lamp.faltering > 0.05 and lamp.faltering < 0.3)


func _check_stays() -> void:
	var one: Carrion.Remains = await _dies()
	await wait(1.0)
	var look := one.picture.material as ShaderMaterial
	check("its body is still torn", look != null and look.shader == Distortion.FLESH and look.get_shader_parameter("amount") > 0.5)
	game.carrion.put(one, one.place, one.x + 90.0)
	await wait(0.5)
	check("also when it was dragged off", (one.picture.material as ShaderMaterial).get_shader_parameter("amount") > 0.5)


func _later(hours: float) -> void:
	game.clock.hour += hours
	while game.clock.hour >= 24.0:
		game.clock.hour -= 24.0
		game.clock.day += 1
	await wait(0.6)


func _check_melts() -> void:
	var one: Carrion.Remains = await _dies()
	one.body.items[0] = Item.new("bandage")
	one.body._filled = true
	await _later(11.0)
	check("after 11 hours it lies there as it fell", one.body.melts == 0.0 and one.is_food())
	await _later(9.0)
	check("after 20 hours one sees that it sinks (%.2f, \"%s\")" % [one.body.melts, one.body.seen_as()], one.body.melts > 0.1 and one.body.melts < 0.5 and one.is_food())
	await _later(3.98)
	check("in the last minutes it runs apart (%.2f)" % one.body.melts, one.body.melts > 0.45 and one.body.melts < 1.0)
	await _later(0.1)
	check("after 24 hours it is a puddle", one.body.is_puddle() and one.body.melts == 1.0)
	check("nobody can eat it", not one.is_food() and game.carrion.near(one.place, one.x, 50.0, true) != one)
	check("what it carried lies in there (\"%s\")" % one.body.prompt(), one.body.items[0] != null and one.body.prompt() == "Reach into the puddle")
	game.toxic_air.gas._look(1.0)
	check("and it gives off no gas", not game.toxic_air.gas.gives_off(game.toxic_air.gas.bodies[one.id]))


## The clock jumps over all of it.
func _check_sleeps() -> void:
	var one: Carrion.Remains = await _dies()
	await _later(30.0)
	check("whoever slept through it finds a puddle", one.body.is_puddle())


func _check_keeps() -> void:
	var one: Carrion.Remains = await _dies()
	var id := one.id
	await _later(20.0)
	var melts := one.body.melts
	var kept: Dictionary = JSON.parse_string(JSON.stringify({carrion = game.carrion.to_save(), converts = game.converts.to_save()}))
	_empty()
	_bury()
	game.converts.melting.died.clear()
	game.converts.from_save(kept.converts)
	game.carrion.from_save(kept.carrion)
	await wait(0.5)
	one = game.carrion.called(id)
	check("a save knows how far it was (%.2f)" % one.body.melts, absf(one.body.melts - melts) < 0.02 and melts > 0.1)
	await _later(5.0)
	kept = JSON.parse_string(JSON.stringify({carrion = game.carrion.to_save(), converts = game.converts.to_save()}))
	_empty()
	_bury()
	game.converts.from_save(kept.converts)
	game.carrion.from_save(kept.carrion)
	await wait(0.5)
	check("and a puddle stays one", game.carrion.called(id).body.is_puddle())


func _check_cost() -> void:
	for i in 6:
		makes(PLACE - 200.0 + i * 70.0)
		it.start(Convert.Does.STUNNED)
	await wait(0.5)
	var began := Time.get_ticks_usec()
	for i in 200:
		game.converts.distortion.run(0.016)
	var each := (Time.get_ticks_usec() - began) / 200000.0
	check("six of them at once cost %.3f ms a picture" % each, each < 0.5)


func _film_of(what: String) -> void:
	game.level.set_power(true)
	game.survivor.place(PLACE - 170.0)
	game.survivor.facing = 1.0
	for called: String in ["BurstCase", "Suitcase", "HandMarks", "BinPic", "Pushchair"]:
		if game.level.has_node(called):
			game.level.get_node(called).visible = false
	if what == "person":
		makes(PLACE + 260.0)
		it.stage = 0
		it.start(Convert.Does.WAITS)
		print("begins at frame %d" % Engine.get_process_frames())
		await wait(3.0)
		return
	print("begins at frame %d" % Engine.get_process_frames())
	await _dies()
	game.clock.hour += 12.0
	for i in 130: # the hours in which it sinks, fast
		game.clock.hour += 11.85 / 130.0
		await get_tree().process_frame
	for i in 120:
		game.clock.hour += 0.16 / 120.0
		await get_tree().process_frame
	await wait(3.0)
