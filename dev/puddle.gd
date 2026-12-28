extends "res://dev/alife.gd"
## Development only: the water with the live cable, for everybody. After `--`: a part to run only that, or a folder for
## pictures.

const CHECKS := ["mops", "people", "careful", "convert", "monster", "soldiers", "police", "led", "plug", "lamps", "keeps"]
const WET := "hall_25_west"
var water: LiveWater
var box: JunctionBox


func _ready() -> void:
	SaveGame.file = "user://puddle_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.dangers, game.converts]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in CHECKS:
		if not what in CHECKS or what == part:
			seed(11)
			_clear_all()
			_make_wet(WET)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## As it was when the game began, with the power on, and nobody knows.
func _make_wet(hall: String) -> void:
	var level := game.place_called(Building.place(hall))
	water = level.get_node("Water1")
	box = level.get_node("JunctionBox")
	water.dried = 0.0
	water.planked = false
	water.splintered = false
	game.building.live[level.floor_number] = true
	if not box.plug:
		box.set_on(true)
	game.dangers.from_save({})
	game.dangers._rests.clear()


func pass_by(seconds: float, until := Callable(), it_lives := false, army := false) -> float:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(STEP / 180.0)
		if it_lives:
			mimic._live(STEP)
		if army:
			game.flight._process(STEP)
			squad._process(STEP)
		game.converts._process(STEP)
		alife._process(STEP)
		game.dangers._process(STEP)
		gone += STEP
		if until.is_valid() and until.call():
			break
	return gone


# --- keys, as in dev/locks.gd ---

func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func until(what: Callable, seconds := 4.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func is_ready() -> bool:
	return game.survivor.is_free()


func stand(x: float) -> void:
	await until(is_ready)
	game.survivor.place(x)
	game.survivor.space = game.level.space_around(x)
	await wait(0.15)


## The way a player does it, with real keys.
func _mops() -> void:
	game._show(Building.place(WET))
	await stand(water.position.x + water.half + 24.0)
	await until(is_ready)
	check("live, it can only be looked at", water.is_live() and water.prompt() == "Look at the water")
	await picture("puddle_live")
	box.set_on(false)
	await wait(0.3)
	check("without power it can be mopped up", water.prompt() == "Hold to mop it up")
	game._chosen = water # not the paper beside it
	await key(KEY_E, true)
	await until(func() -> bool: return water.dried > 0.4, 14.0)
	await picture("puddle_mopping")
	check("holding E mops (%.2f)" % water.dried, water.dried > 0.4)
	await key(KEY_E, false)
	await wait(0.4)
	var left := water.dried
	await wait(0.6)
	check("letting go stops, and what is done stays done", water.dried == left and left < 1.0)
	await key(KEY_E, true)
	await until(water.is_gone, 14.0)
	await key(KEY_E, false)
	check("then it is dry", water.is_gone() and not water.is_live())
	box.set_on(true)
	await wait(0.4)
	game.body.injuries.clear()
	await stand(water.position.x + 5.0)
	await wait(0.5)
	check("with the power back nobody gets a shock", game.level.power and game.body.injuries.is_empty())
	await picture("puddle_dry")
	water.dried = 0.0
	water.cover()
	await stand(water.position.x + 5.0)
	await wait(0.5)
	check("on a plank nobody gets a shock either", water.is_live() and game.body.injuries.is_empty())
	await stand(water.position.x + water.half + 60.0)
	await picture("puddle_plank")
	water.break_plank()
	await wait(0.4)
	await picture("puddle_splinters")
	game.survivor.place(water.position.x + 5.0)
	await wait(0.5)
	check("but once it is broken", not game.body.injuries.is_empty())
	game.resume(game.APARTMENT, 1200.0)


## The other halls of the floor, with everything open that shuts them off when the game begins.
func _open_ring(opens: bool) -> void:
	for hall: String in Building.HALLS[25]:
		for node: Node in game.place_called(Building.place(hall)).get_children():
			if node is SideDoor:
				node.is_open = opens
				node.amount = float(opens)


## Step by step to a spot in the wet hall. Returns how long it took.
func _goes(one: Folk, to_x: float, seconds: float) -> float:
	var gone := 0.0
	while gone < seconds and not (one.place == Building.place(WET) and absf(one.x - to_x) < 8.0):
		if not game.dangers.works(one, STEP):
			alife.band_of(one).travel(one, Building.place(WET), to_x, Person.WALKS, STEP)
		gone += pass_by(STEP)
	return gone


## Everybody sees it in time. They stay on their side, or go round by the other halls of the floor.
func _people() -> void:
	var beyond := water.position.x - 250.0
	var one := put("one", "survivors", WET, box.position.x - 90.0, {intelligence = 1, brave = 1.0, does = "roams"})
	var band := alife.band_of(one)
	alife.are_still = true
	pass_by(STEP)
	check("from far off they know nothing", not game.dangers.knows(one, water))
	_goes(one, beyond, 20.0)
	check("they see it and stay on their side (x %d, health %.2f)" % [one.x, one.needs.levels.health], one.x > water.position.x + water.half and one.needs.levels.health > 0.95 and game.dangers.knows(one, water))
	check("nothing beyond it tempts them", not band.is_way_to(Building.place(WET), beyond))
	_open_ring(true)
	var gone := _goes(one, beyond, 240.0)
	check("where there is a way round they take it (%d s, health %.2f)" % [gone, one.needs.levels.health], gone > 30.0 and one.x < beyond + 10.0 and one.needs.levels.health > 0.95)
	check("and leave the power on", box.plug)
	_open_ring(false)
	water.cover()
	game.dangers.learn(one, water)
	gone = _goes(one, box.position.x, 30.0)
	check("over a plank they walk (%d s)" % gone, gone < 14.0 and one.x > water.position.x + water.half and one.needs.levels.health > 0.95)
	alife.are_still = false


## No way round, and their home is on the other side.
func _careful() -> void:
	var one := put("one", "survivors", WET, box.position.x - 90.0, {intelligence = 5, does = "roams"})
	var other := put("other", "survivors", WET, box.position.x + 200.0, {intelligence = 1, brave = 1.0})
	game.dangers.learn(one, water)
	game.dangers.known.erase("other")
	one.mind.talk_with(other.mind)
	check("they tell others about it", game.dangers.knows(other, water))
	alife.remove(other)
	alife.band_of(one).home = "apt_2502"
	alife.are_still = true
	var gone := 0.0
	while gone < 60.0 and one.place != Building.place("apt_2502"):
		if not game.dangers.works(one, STEP):
			alife.band_of(one).travel(one, Building.place("apt_2502"), 300.0, Person.WALKS, STEP)
		gone += pass_by(STEP)
	alife.are_still = false
	check("whoever has to get home takes the power off first (%d s, health %.2f)" % [gone, one.needs.levels.health], not box.plug and one.place == Building.place("apt_2502") and one.needs.levels.health > 0.95)


func _convert() -> void:
	var one := game.converts._add("office")
	one.enter(Building.place(WET), box.position.x - 90.0)
	one.start(Convert.Does.ROAMS)
	one.asks_from = game.traces.now() + 99.0
	one._goal = [Building.place(WET), water.position.x - 200.0, 5.0]
	_open_ring(true)
	pass_by(240.0, func() -> bool: return one.hits > 0 or one.x < water.position.x - 100.0)
	check("a convert does as people do and goes round", one.hits == 0 and one.x < water.position.x - 100.0 and box.plug)
	_open_ring(false)
	one.enter(Building.place(WET), water.position.x + 200.0)
	pass_by(STEP)
	one.x = water.position.x
	pass_by(STEP)
	check("and is hurt like them", one.hits == Convert.SHOCK)
	one.hits = one.bears() - 1.0
	one.enter(Building.place(WET), water.position.x + 120.0)
	one.start(Convert.Does.ROAMS)
	one._goal = [Building.place(WET), water.position.x - 200.0, 5.0]
	pass_by(60.0, func() -> bool: return one.does == Convert.Does.DEAD)
	check("it does not walk to its death in there", one.does != Convert.Does.DEAD and one.x > water.position.x)
	one.die()


func _monster() -> void:
	it_at(WET, box.position.x - 90.0, Mimic.State.ROAM)
	mimic._goal_in = Building.place(WET)
	mimic._goal = water.position.x - 200.0
	var before := mimic.wounds
	pass_by(60.0, func() -> bool: return mimic.wounds > before or mimic.x < water.position.x - 100.0, true)
	check("the Mimic is hurt as well (%.1f of %.1f)" % [mimic.wounds, mimic.wounds_bears], mimic.wounds > before)
	check("and flinches", mimic.state == Mimic.State.HURT)
	pass_by(2.0, Callable(), true)
	mimic.x = box.position.x - 90.0
	mimic.state = Mimic.State.ROAM
	mimic.sure = 0.0
	mimic._goal_in = Building.place(WET)
	mimic._goal = water.position.x - 200.0
	before = mimic.wounds
	pass_by(60.0, func() -> bool: return not box.plug or mimic.x < water.position.x - 100.0, true)
	check("next time it strikes the plug out first", not box.plug and mimic.wounds <= before)
	_make_wet(WET)
	water.cover()
	it_at(WET, water.position.x + 160.0, Mimic.State.ROAM)
	mimic._goal_in = Building.place(WET)
	mimic._goal = water.position.x - 200.0
	before = mimic.wounds
	pass_by(60.0, func() -> bool: return water.splintered, true)
	check("a plank breaks below it, and it stands in the water", water.splintered and not water.planked and mimic.wounds > before)
	_make_wet(WET)
	water.cover()
	box.set_on(false)
	it_at(WET, water.position.x + 160.0, Mimic.State.ROAM)
	mimic._goal_in = Building.place(WET)
	mimic._goal = water.position.x - 200.0
	before = mimic.wounds
	pass_by(60.0, func() -> bool: return water.splintered, true)
	check("without power only the plank suffers", water.splintered and mimic.wounds <= before)
	mimic.state = Mimic.State.AWAY


## Both soldiers in the hall, on their way through it.
func _army_in(hall: String, x: float) -> void:
	back_to_life()
	open_stairs()
	at(8, 12.0)
	mimic.state = Mimic.State.AWAY
	squad._rest_until = 0.0
	run_army(40.0, func() -> bool: return squad.task == Squad.Task.SEARCH)
	for i in 2:
		squad.men[1 - i].enter(Building.place(hall), x + i * 60.0)
		squad.men[1 - i].start(Soldier.Does.STANDS)
	squad._target = [Building.place(hall), x]
	squad._lamps_left = 0


func run_army(seconds: float, until := Callable()) -> float:
	return pass_by(seconds, until, false, true)


func _soldiers() -> void:
	_army_in(WET, box.position.x - 60.0)
	squad._target = [Building.place(WET), water.position.x - 250.0]
	var health := 1.0
	var gone := run_army(60.0, func() -> bool:
		health = minf(health, squad.men.map(func(man: Soldier) -> float: return man.needs.levels.health).min())
		return water.planked)
	check("they throw a plank over it (%d s), and nobody is hurt (%.2f)" % [gone, health], water.planked and health > 0.95 and box.plug)
	run_army(30.0, func() -> bool: return squad.leader().x < water.position.x - 100.0)
	check("and walk on over it", squad.leader().x < water.position.x - 100.0 and squad.leader().needs.levels.health > 0.95)
	water.break_plank()
	for man in squad.men:
		man.enter(Building.place(WET), water.position.x + 220.0 + 40.0 * squad.men.find(man))
		man.facing = -1.0
	squad._target = [Building.place(WET), water.position.x - 250.0]
	run_army(40.0, func() -> bool: return water.planked)
	check("a broken one is replaced when they see it", water.planked)
	_make_wet("hall_24_south")
	_army_in("hall_24_south", 420.0)
	box.set_on(false)
	game.dangers.learn(squad.men[0], water)
	run_army(100.0, func() -> bool: return box.plug)
	check("where the power is off they lay the plank first, then turn it on", water.planked and box.plug)


func _police() -> void:
	for about: Dictionary in Police.roster():
		alife.add(about)
	var cop := alife.person("nypd_boyd") as Officer
	var band := alife.band_of(cop)
	for each: Folk in band.members:
		alife._comes(each)
		each.enter(Building.place(WET), box.position.x - 90.0 + 30.0 * band.members.find(each))
		each.facing = -1.0
	band.want(Band.Wants.ROAM, [Building.place(WET), water.position.x - 250.0])
	band._until = 60.0
	var gone := pass_by(40.0, func() -> bool: return water.planked)
	check("police throw a plank over it as well (%d s)" % gone, water.planked and box.plug and band.members.all(func(each: Folk) -> bool: return each.needs.levels.health > 0.95))


## Whoever stands in front of it for whatever reason does not stand there for good.
func _led() -> void:
	var one := put("one", "survivors", WET, water.position.x + 200.0, {brave = 1.0})
	game.dangers.learn(one, water)
	game.dangers.chores["busy"] = {kind = "wire", ground = water, idle = -999.0} # somebody else is at it for ever
	alife.are_still = true
	var gone := 0.0
	while gone < 60.0 and one.x > water.position.x - 100.0:
		one.walk_to(water.position.x - 150.0, Person.WALKS, STEP)
		gone += pass_by(STEP)
	alife.are_still = false
	check("nobody waits there for ever (%d s)" % gone, gone > 10.0 and one.x < water.position.x - 90.0)


func _plug() -> void:
	_make_wet("hall_24_south")
	water.cover()
	_army_in("hall_24_south", 700.0)
	box.knock_out(game)
	check("struck, it is broken", box.broken and not box.plug)
	var uses := Toolbox.uses_of(squad.men)
	run_army(60.0, func() -> bool: return box.plug)
	check("they repair it with their tools (%d uses, then %d)" % [uses, Toolbox.uses_of(squad.men)], box.plug and Toolbox.uses_of(squad.men) == uses - 1)


func _lamps() -> void:
	_make_wet("hall_24_south")
	water.cover()
	var light := game.place_called(Building.place("hall_24_south")).get_node("LightSwitch") as LightSwitch
	light.turn(false)
	check("dark", not game.building.is_bright(Building.place("hall_24_south")))
	_army_in("hall_24_south", 500.0)
	run_army(40.0, light.is_on)
	check("soldiers turn the lights on", light.is_on() and game.building.is_bright(Building.place("hall_24_south")))
	(light.get_node(light.lights[0]) as PixelLight).switched_on = true
	(light.get_node(light.lights[-1]) as PixelLight).switched_on = false
	game.dangers.from_save({})
	run_army(40.0, func() -> bool: return not light.leaves_dark())
	check("also when only some are off", not light.leaves_dark())
	light.turn(false)
	box.knock_out(game)
	for man in squad.men:
		man.kit.merge({toolbox = 0, field_kit = 0}, true)
	game.dangers.from_save({})
	run_army(10.0)
	check("not without power", not light.is_on())


func _keeps() -> void:
	water.dried = 1.0
	game.dangers.known = {"one": {water.key(): 3.0}}
	var kept := SaveGame.keep_place(water.get_parent())
	var known := game.dangers.to_save()
	water.dried = 0.0
	game.dangers.from_save({})
	SaveGame.restore_place(water.get_parent(), kept)
	game.dangers.from_save(known)
	check("a dry floor and what they know are kept", water.is_gone() and game.dangers.known.one.has(water.key()))
	_make_wet(WET)
	squad.sweep._make_theirs(25)
	check("hours at once: the floor has its plank and is lit", water.planked and box.plug)
