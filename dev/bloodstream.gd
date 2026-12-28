extends "res://dev/medics.gd"
## Development only: blood as a stat. Give a part, a folder for pictures (needs a screen), or nothing for all of it.

const OURS := ["loses", "weak", "regrows", "people", "bag", "medic", "stock", "saved"]


func _ready() -> void:
	SaveGame.file = "user://bloodstream_test.save"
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
	if what and not what in OURS:
		await _show(what)
		get_tree().quit()
		return
	for part: String in OURS:
		if what == "" or what == part:
			seed(11)
			game.resume(game.APARTMENT, 1200.0)
			_clear_all()
			game.needs.levels.merge({"health": 1.0, "blood": 1.0, "food": 1.0, "water": 1.0}, true)
			game.body.injuries.clear()
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func fed(health := 1.0, blood := 1.0) -> Needs:
	var needs := Needs.new()
	needs.levels = {"health": health, "blood": blood, "food": 1.0, "water": 1.0, "rest": 1.0, "sanity": 1.0}
	return needs


func pass_fed(needs: Needs, hours: float) -> void:
	for i in int(hours * 2.0):
		needs.pass_time(0.5)
		needs.levels.merge({"food": 1.0, "water": 1.0}, true)


func _loses() -> void:
	var needs := fed()
	needs.body.hurt("left_arm", "deep")
	pass_fed(needs, 2.0)
	check("a deep wound takes blood (%.2f after two hours)" % needs.levels.blood, absf(needs.levels.blood - 0.73) < 0.02)
	check("and no health at first (%.2f)" % needs.levels.health, needs.levels.health == 1.0)
	check("the page says so", needs.reason("blood") == "Bleeding" and needs.rate("blood") < -0.1)
	pass_fed(needs, 6.0)
	check("undressed for long it takes health too (%.2f)" % needs.levels.health, needs.levels.health < 0.95)
	var once := fed()
	once.body.hurt("left_arm", "deep")
	once.pass_time(8.0)
	check("one long night is the same as many hours (%.2f and %.2f)" % [once.levels.health, needs.levels.health], absf(once.levels.health - needs.levels.health) < 0.03)
	needs.pass_time(48.0)
	check("there is always some left", needs.levels.blood >= Needs.LEAST_BLOOD and needs.levels.health >= Needs.LEAST_HEALTH)
	game.be_shot(0.3)
	check("a shot spills some at once (%.2f)" % game.needs.levels.blood, game.needs.levels.blood < 0.95)


func _weak() -> void:
	var needs := game.needs
	var at := func(blood: float) -> Array:
		needs.levels.blood = blood
		needs.act_on(game.survivor)
		return [game.survivor.pace, game.survivor.wind, needs.slowness(), game.survivor.can_run, needs.stage("blood")]
	var well: Array = at.call(1.0)
	check("at 80 nothing is felt", at.call(0.8) == well)
	var low: Array = at.call(0.5)
	check("at 50 slower, shorter of breath and clumsier", low[0] < well[0] and low[1] < well[1] and low[2] > well[2] and low[3] and low[4] == 2)
	check("at 30 nobody runs", not at.call(0.3)[3])
	var thin := fed(0.5, 0.5)
	thin.asleep = true
	thin.pass_time(4.0)
	check("health does not come back below 60, not even asleep (%.2f)" % thin.levels.health, thin.levels.health < 0.5)


func _regrows() -> void:
	var needs := fed(0.6, 0.6)
	pass_fed(needs, 24.0)
	check("a quarter a day comes back (%.2f)" % needs.levels.blood, absf(needs.levels.blood - 0.85) < 0.02)
	check("health still stops at 70 awake (%.2f)" % needs.levels.health, is_equal_approx(needs.levels.health, 0.7))
	var dry := fed(1.0, 0.6)
	dry.levels.water = 0.2
	dry.pass_time(5.0)
	check("not without water", is_equal_approx(dry.levels.blood, 0.6))


func _people() -> void:
	var one := put("bleeds", "survivors", HALL, 700.0, {})
	one.needs.levels = fed().levels
	one.be_shot(0.0, 0.25, null)
	var after: float = one.needs.levels.blood
	check("somebody shot loses blood (%.2f)" % after, after < 0.95 and one.needs.is_bleeding())
	one.needs.levels.health = 0.6
	one.pass_time(3.0)
	check("and more until it clots (%.2f)" % one.needs.levels.blood, one.needs.levels.blood < after - 0.05)
	one.pass_time(4.0)
	check("then it stops", not one.needs.is_bleeding())
	var walked := func(blood: float) -> float:
		one.needs.levels.blood = blood
		one.enter(Building.place(HALL), 700.0)
		one.walk_to(1200.0, Person.WALKS, 1.0)
		return one.x - 700.0
	check("with little blood they are slower", walked.call(0.4) < walked.call(1.0) * 0.9)
	one.needs.levels.merge({"blood": 0.3, "health": 0.05}, true)
	one.pass_time(1.0)
	check("without help one can die of it", not one.is_out())


func _hold(work: TransfusionWork, seconds: float, at: Vector2) -> void:
	work.grips = true
	for i in int(seconds * 20.0):
		if work._finished >= 0.0:
			return
		work.hand = at
		work._work(0.05)


func _bag() -> void:
	game.needs.levels.blood = 0.5
	check("no bag, no blood", TransfusionWork.begin(game) == null)
	game.inventory.take([Item.new("blood_bag")], 0)
	check("it can be carried", game.inventory.has("blood_bag"))
	var work := TransfusionWork.begin(game)
	work.set_process(false)
	_hold(work, 1.5, TransfusionWork.VEIN + Vector2(20, 0))
	check("beside the vein nothing happens", work._in == 0.0)
	_hold(work, 1.5, TransfusionWork.VEIN)
	_hold(work, 3.0, Vector2(90, 80))
	check("held low nothing runs", work._in == 1.0 and work.share == 0.0)
	_hold(work, 12.0, Vector2(90, 20))
	work.set_process(true)
	await wait(1.0)
	check("held up it runs in (%.2f), and the bag is gone" % game.needs.levels.blood, absf(game.needs.levels.blood - 0.8) < 0.02 and not game.inventory.has("blood_bag"))
	check("health is as it was", game.needs.levels.health == 1.0)
	var there := game.actions.rows_for_me().size()
	check("the list about me still opens", there >= 2)


func _medic() -> void:
	both()
	var rynn := squad.called("james")
	var wells := squad.called("conner")
	wells.needs.levels.merge({"health": 0.4, "blood": 0.75}, true)
	wells.needs.bleeds = 0.1
	treat(40.0, func() -> bool: return wells.needs.levels.health >= 0.7 and not game.medics.uses(rynn))
	check("a medic stops the bleeding and heals to 70 (%.2f)" % wells.needs.levels.health, not wells.needs.is_bleeding() and is_equal_approx(wells.needs.levels.health, 0.7))
	game.teleport(Building.place(HALL))
	await wait(0.5)
	both()
	rynn = squad.called("james")
	rynn.kit.blood_bags = 0
	game.survivor.place(620.0)
	game.needs.levels.merge({"health": 1.0, "blood": 0.5}, true)
	game.inventory.take([Item.new("blood_bag")], 0)
	check("he sees that blood is missing", game.medics.can_treat_survivor(rynn))
	game.medics.asked(rynn)
	for i in 900:
		treat(0.05)
		await get_tree().process_frame
		if game.medics.cases.is_empty():
			break
	check("and gives a bag (%.2f)" % game.needs.levels.blood, game.needs.levels.blood > 0.75)
	check("but no health above that", game.needs.levels.health <= 1.0)


func _stock() -> void:
	both()
	var wells := squad.called("conner")
	var rynn := squad.called("james")
	rynn.kit.merge({"blood_bags": 1, "bandages": 0}, true)
	wells.needs.levels.merge({"health": 0.7, "blood": 0.5}, true)
	treat(40.0, func() -> bool: return wells.needs.levels.blood > 0.7)
	check("Wells gets a bag out of the stock (%.2f)" % wells.needs.levels.blood, wells.needs.levels.blood > 0.75 and rynn.kit.blood_bags == 0)
	treat(10.0)
	wells.needs.levels.merge({"health": 0.9, "blood": 0.95}, true)
	wells.needs.bleeds = 0.12
	check("that took no bandage, and without one he cannot dress anybody", not game.medics._can_see_to(wells, rynn))
	rynn.kit.bandages = 1
	treat(40.0, func() -> bool: return not wells.needs.is_bleeding())
	check("and is dressed when he only bleeds", not wells.needs.is_bleeding() and is_equal_approx(wells.needs.levels.health, 0.9))


func _saved() -> void:
	var one := put("keeps", "survivors", HALL, 700.0, {})
	one.needs.levels.blood = 0.44
	one.needs.bleeds = 0.2
	var kept := one.to_save()
	one.needs = fed()
	one.from_save(kept)
	check("people keep it", is_equal_approx(one.needs.levels.blood, 0.44) and is_equal_approx(one.needs.bleeds, 0.2))
	kept.levels.erase("blood")
	one.needs = fed()
	one.from_save(kept)
	check("a save from before has all of it", one.needs.levels.blood == 1.0)


func _show(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var snap := func(called: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, called])
	game.resume(game.APARTMENT, 1200.0)
	game.needs.levels.merge({"health": 0.62, "blood": 0.52}, true)
	game.body.hurt("left_arm", "deep")
	game.inventory.take([Item.new("blood_bag")], 0)
	await wait(1.0)
	game.open_body()
	await wait(1.0)
	await snap.call("body")
	game.body.injuries.clear()
	game.body_screen.chosen = ""
	await wait(0.3)
	await snap.call("body_whole")
	var work := TransfusionWork.begin(game, game.body_screen)
	work._in = 1.0
	work.share = 0.4
	work.set_process(false)
	work._place()
	work.hand = Vector2(100, 28)
	work.queue_redraw()
	await wait(0.2)
	await snap.call("transfusion")
	work.stop()
	game.body_screen.close()
	await wait(0.2)
	game.open_bag()
	await wait(1.0)
	await snap.call("bag")
	game.bag_screen.close()
	await wait(0.2)
	game.bag_screen.open()
	await wait(0.3)
	game.bag_screen._open_phone(Item.new("phone"))
	await wait(0.6)
	game.bag_screen.page.app = "Health"
	await wait(0.3)
	await snap.call("phone")
