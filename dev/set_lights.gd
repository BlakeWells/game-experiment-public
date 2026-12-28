extends "res://dev/civilians.gd"
## Development only: battery lights that are set up, see SetLights: what they light, how long they last, the alarm, and what
## residents do with them. After `--`: parts to run only those.

const LIGHT_PARTS := ["lasts", "lights", "wails", "home", "alarm_home", "bed", "moves", "wire", "wire_home",
	"by_light", "officers", "soldiers", "breaks_through", "smashes", "kept"]


func _checks() -> Array:
	return LIGHT_PARTS


## Dark, and nothing of that kind stands there.
func dark(place: String) -> String:
	var path := Building.place(place)
	game.clock.hour = 21.0 # nobody sleeps yet
	Glowstick.now = game.traces.now()
	for number: int in game.building.live:
		game.building.live[number] = false
	game.place_called(path).set_power(false)
	for each: Array in Candle.all_in(game.place_called(path), true) + Candle.all_in(game.place_called(path), false):
		each[0].free()
	for found: Array in game.set_lights.all():
		game.set_lights.remove(found[0], found[1])
	Brightness.stir()
	return path


func pass_hours(hours: float) -> void:
	game.clock.hour += hours
	Glowstick.now = game.traces.now()


func up(path: String, code: String, x: float, by := "") -> Array:
	var item := Item.new(code)
	var wide := Gadgets.picture(item.id).get_size()
	var row := SetLights.row_of(item, Vector2(x - floorf(wide.x / 2.0), 300.0 - wide.y), 1.0, by)
	game.set_lights.add(path, row)
	return row


func _lasts() -> void:
	var path := dark(HOME)
	for id: String in SetLights.ALL:
		check("%s has a name, pictures, a worth and a kind" % id, Item.ALL.has(id) and Gadgets.picture(id + "_lit").get_size() == Gadgets.picture(id).get_size() and Trading.WORTH.has(id) and Stocks.kind_of(id) == "gear")
		var item := Item.new(id + ":0.50")
		check("%s keeps its batteries in words" % id, is_equal_approx(item.charge, 0.5) and Item.new(item.code()).charge == item.charge and item.title() == Item.ALL[id].name)
	var row := up(path, "lantern:0.5", 700.0)
	var about: Dictionary = row[4]
	var full := SetLights.shines(about)
	pass_hours(12.0)
	game.set_lights.update(0.1)
	check("half a day later a quarter is left: %.2f" % SetLights.charge_of(about), absf(SetLights.charge_of(about) - 0.25) < 0.02 and SetLights.shines(about) == full)
	SetLights.turn(about, false)
	pass_hours(48.0)
	check("switched off it keeps that", absf(SetLights.charge_of(about) - 0.25) < 0.02 and SetLights.shines(about) == 0.0)
	SetLights.turn(about, true)
	pass_hours(10.5)
	check("near the end it is weaker: %.2f" % SetLights.shines(about), SetLights.shines(about) < 0.8 and SetLights.shines(about) > 0.4)
	pass_hours(3.0)
	game.set_lights.update(0.1)
	check("then it is dark", SetLights.charge_of(about) == 0.0 and not about.on)
	SetLights.turn(about, true)
	check("and stays dark", not about.on)
	SetLights.fill(about)
	SetLights.turn(about, true)
	check("new batteries fill it", SetLights.charge_of(about) > 0.99 and SetLights.is_lit(about))
	check("it comes down with what is left in it", absf(game.set_lights.remove(path, row).charge - 1.0) < 0.01 and game.set_lights.all().is_empty())


func _lights() -> void:
	var path := dark(HOME)
	var mimic := game.mimic
	mimic.place = path
	mimic.x = 760.0
	for id: String in SetLights.ALL:
		check_quiet(game.brightness.still(path, 700.0) < Brightness.DIM and game.set_lights.on_it(path, 760.0) == 0.0, "dark before " + id)
		var row := up(path, id + ":1", 700.0)
		var far := 0.0
		while far < 900.0 and game.brightness.still(path, 700.0 + far) >= Brightness.DIM:
			far += 20.0
		var its := game.set_lights.on_it(path, 730.0)
		print("      %s: people see %d to each side, on the Mimic %.2f" % [id, far, its])
		check("%s lights the place, for the Mimic too" % id, its > 0.04 and game.brightness.still(path, 700.0, true) > 0.05 and (far > 60.0 or id == SetLights.WARNER))
		check_quiet(mimic.light_on_it() >= game.set_lights.on_it(path, mimic.x), "it is not on it: " + id)
		SetLights.turn(row[4], false)
		check_quiet(game.brightness.still(path, 700.0) < Brightness.DIM and game.set_lights.on_it(path, 730.0) == 0.0, "still bright: " + id)
		game.set_lights.remove(path, row)


func _wails() -> void:
	var path := dark("hall_24_north")
	var row := up(path, "warning_lamp:1", 700.0)
	var one := one_who("settles", "hall_24_north", 640.0)
	var far := one_who("settles", "hall_24_north", 1300.0)
	far.mind.senses.knows.clear()
	check("it waits", game.set_lights.is_armed(row))
	check("I may pass, and so may who lives with me", game.set_lights.wears_tag("", game.survivor) and not game.set_lights.wears_tag("", one))
	game.set_lights.passes([path, row], game.survivor)
	check_quiet(not row[4].wails, "it wails at me")
	for i in 10:
		one.x += 8.0
		game.gadgets.update(0.3)
	check("somebody comes past and it wails", row[4].wails)
	check("everybody around hears it", not far.mind.senses.knows.is_empty())
	check("not faster than 3 times a second", SetLights.SWELLS >= PixelLight.SWELLS_IN and SetLights.EVERY > 1.0)
	for i in 160:
		game.set_lights.update(0.1)
	check("after a while it stops and rests", not row[4].wails and not game.set_lights.is_armed(row))
	for i in 460:
		game.set_lights.update(0.1)
	check("then it is ready again", game.set_lights.is_armed(row))
	row[4].by = one.data.id
	check("whoever set it up may pass, others not", game.set_lights.wears_tag(row[4].by, one) and not game.set_lights.wears_tag(row[4].by, far) and not game.set_lights.wears_tag(row[4].by, game.mimic) and not game.set_lights.wears_tag(row[4].by, game.survivor))


func _at_home(pack: Array) -> Civilian:
	var one := one_who("settles", HOME, 700.0, {}, HOME)
	one.living()._ate = true
	one.pack.assign(pack)
	one.needs.levels.food = 1.0
	one.needs.levels.water = 1.0
	return one


func _home() -> void:
	for code: String in ["puck_light:0.80", "led_strip_blue:0.80", "lantern:0.80", "work_light:0.80"]:
		var path := dark(HOME)
		var one := _at_home([code])
		check("they set up a %s" % code.get_slice(":", 0), do(one, "set_light") and game.set_lights.all(path).size() == 1 and one.pack.is_empty())
		if game.set_lights.all(path).size() == 1:
			var row: Array = game.set_lights.all(path)[0][1]
			check("and it is light where they are", game.brightness.still(path, one.x) >= Brightness.DIM and row[4].by == one.data.id)
			SetLights.turn(row[4], false)
			check("one that is off they switch on", do(one, "set_light") and SetLights.is_lit(row[4]))
			row[4].until = Glowstick.now
			game.set_lights.update(0.1)
			check("without batteries they can't", not do(one, "set_light"))
			one.pack.append("batteries")
			check("with some they change them", do(one, "set_light") and SetLights.charge_of(row[4]) > 0.95 and SetLights.is_lit(row[4]) and one.pack.is_empty())
		one.does = Soldier.Does.DEAD
	var path := dark(HOME)
	var one := _at_home(["lantern:0.80"])
	live(90.0, func() -> bool: return not game.set_lights.all(path).is_empty())
	check("they think of it by themselves", not game.set_lights.all(path).is_empty())


func _alarm_home() -> void:
	var path := dark(HOME)
	var one := _at_home(["warning_lamp:1"])
	var door := game.place_called(path).get_node("ToHallway") as Node2D
	check("an alarm goes behind the door", do(one, "set_light") and game.set_lights.all(path).size() == 1 and absf(SetLights.middle_of(game.set_lights.all(path)[0][1]) - door.position.x) < 280.0)
	one.x += 60.0
	game.gadgets.update(0.3)
	one.x += 8.0
	game.gadgets.update(0.3)
	check("it lets them pass", game.set_lights.armed().size() == 1)


func _bed() -> void:
	var path := dark(HOME)
	game.clock.hour = 23.5
	var one := _at_home([])
	var row := up(path, "lantern:1", 800.0, one.data.id)
	one.start(Soldier.Does.STANDS)
	live(90.0, func() -> bool: return one.does == Soldier.Does.SLEEPS)
	check("they switch it off and go to sleep", one.does == Soldier.Does.SLEEPS and not row[4].on and SetLights.charge_of(row[4]) > 0.95)


func _moves() -> void:
	var path := dark(HOME)
	var one := _at_home([])
	var row := up(path, "lantern:1", 800.0, one.data.id)
	up(path, "lantern:1", 900.0)
	one.living().next_home = "apt_2404"
	(Deeds.of("move") as DeedsOfHome.Move).at_once(one.living(), one, {to = "apt_2404"})
	check("moving out they take theirs, not mine", SetLights.in_pack(one.pack).begins_with("lantern") and game.set_lights.all(path).size() == 1 and not game.set_lights.all(path).has([path, row]))
	up(path, "puck_light:1", 800.0, one.data.id)
	one.place = path
	check("what is still there they fetch", do(one, "take_light") and SetLights.in_pack(one.pack, func(id: String) -> bool: return id == "puck_light") != "")


func _kept() -> void:
	var path := dark(HOME)
	up(path, "warning_lamp:0.5", 700.0)[4].wails = true
	var saved: Dictionary = str_to_var(var_to_str(game.hauling.to_save()))
	game.hauling.from_save(saved)
	game.set_lights.from_save()
	var row: Array = game.set_lights.all(path)[0][1]
	check("saved and loaded it is the same, only quiet", SetLights.is_lit(row[4]) and absf(SetLights.charge_of(row[4]) - 0.5) < 0.01 and not row[4].wails)


# --- light to work by, see WorkLights -------------------------------------------------------------------------------------

## The machine room of a floor, dark, with a plug in the generator that nobody has started.
func _dark_engine(number: int) -> Generator:
	var at := Sweep.engine_at(number)
	dark(at[0])
	var engine := game.building.generator_of(number)
	engine.stop()
	engine.has_plug = false
	return engine


func words_seen(did: Array) -> bool:
	return did.size() > 1


## Lets them start it. What they did with a light on the way, in order.
func _starts_engine(one: Civilian, number: int, engine: Generator) -> Array:
	var life := one.living()
	var at := Sweep.engine_at(number)
	var did := []
	life.stop()
	var begins := func() -> void: life._begin({deed = "start_engine" if life is Duty else "engine", place = Building.place(at[0]), x = at[1] - Deed.ARM, worth = 2.0})
	begins.call()
	one.enter(Building.place(at[0]), at[1] - 160.0)
	one.start(Soldier.Does.STANDS)
	live(120.0, func() -> bool:
		if not engine.running and life.job.get("place", "") != Building.place(at[0]): # something else came up
			begins.call()
		Glowstick.now = game.traces.now()
		var words := game.work_lights.words(one)
		if words and (did.is_empty() or did[-1] != words):
			did.append(words)
		if one.does == Soldier.Does.WORKS and not words and engine.has_plug and not engine.running and not "works" in did:
			did.append("works")
			if words_seen(did):
				check("they work in the light: %.2f" % game.brightness.still(one.place, one.x), game.brightness.still(one.place, one.x) >= Glowsticks.TOO_DARK)
		return engine.running and life.job.get("place", "") != Building.place(at[0]))
	print("      ", did, " ", one.pack)
	return did


func _by_light() -> void:
	var engine := _dark_engine(24)
	var room := Building.place(Sweep.engine_at(24)[0])
	var one := _at_home(["spark_plug", "work_light:0.50"])
	var did := _starts_engine(one, 24, engine)
	check("a resident lights the generator before the work, and takes the light home", engine.running and did == ["Setting up a work light", "works", "Folding up the work light"])
	check("with less in it than before: %s" % [one.pack], one.pack.size() == 1 and one.pack[0].begins_with("work_light:0.") and game.set_lights.all(room).is_empty())
	engine = _dark_engine(24)
	one.pack.assign(["spark_plug", "work_light:0.00", "batteries"])
	did = _starts_engine(one, 24, engine)
	check("an empty one gets new batteries", engine.running and one.pack.size() == 1 and SetLights.in_pack(one.pack) > "work_light:0.9")
	engine = _dark_engine(24)
	one.pack.assign(["spark_plug"])
	var mine := up(room, "work_light:0.50", Sweep.engine_at(24)[1] - 200.0)
	SetLights.turn(mine[4], false)
	did = _starts_engine(one, 24, engine)
	check("one of mine that is off they switch on, and leave it there", engine.running and did == ["Switching a light on", "works"] and SetLights.is_lit(mine[4]) and one.pack.is_empty())
	engine = _dark_engine(24)
	one.pack.assign(["spark_plug"])
	did = _starts_engine(one, 24, engine)
	check("without any they work in the dark", engine.running and did == ["works"])


func _officers() -> void:
	var post := Police.post()
	var number := Police.FLOOR
	var engine := _dark_engine(number)
	var all := []
	for about: Dictionary in Police.roster():
		if about.id in ["nypd_boyd", "nypd_kowalski"]:
			alife.add(about)
			all.append(alife.person(about.id))
	check("two of them bring one: %s" % [all.map(func(one: Officer) -> Array: return one.pack)], all.size() == 2 and all.all(func(one: Officer) -> bool: return SetLights.in_pack(one.pack).begins_with("work_light")))
	var boyd: Officer = all[0]
	all[1].does = Soldier.Does.ABOARD # else she is there first
	boyd.pack.append("spark_plug")
	var did := _starts_engine(boyd, number, engine)
	check("an officer works by it and packs it up", engine.running and did == ["Setting up a work light", "works", "Folding up the work light"] and SetLights.in_pack(boyd.pack).begins_with("work_light"))
	var room := Building.place(Sweep.engine_at(number)[0])
	boyd.loses(SetLights.in_pack(boyd.pack))
	up(room, "work_light:0.50", 200.0, "nypd_boyd")
	var fetch := (Deeds.of("take_light") as DeedsOfSetLights.TakeAlong).plan(all[1].living(), all[1])
	check("what one left behind another one fetches", fetch and fetch.place == room and post != "")


func _soldiers() -> void:
	var engine := _dark_engine(24)
	var at := Sweep.engine_at(24)
	var room := Building.place(at[0])
	var man := squad._all.filter(func(one: Soldier) -> bool: return one.look == "james")[0] as Soldier
	squad.men = [man]
	man.enter(room, at[1] - 140.0)
	man.start(Soldier.Does.STANDS)
	man.kit.spark_plugs = 1
	squad.sweep.engine_work[24] = Sweep.ENGINE_TAKES - 0.05
	check("he has one with him", man.kit.get("work_light", 0.0) == 1.0)
	var did := []
	for i in 2400:
		game.clock.advance(STEP / 180.0)
		Glowstick.now = game.traces.now()
		man._for += STEP
		var words := game.work_lights.words(man)
		if words and (did.is_empty() or did[-1] != words):
			did.append(words)
		if squad.sweep.visits_engine(man, 24, STEP):
			break
	print("      ", did, " ", man.kit)
	check("a soldier works by it and packs it up", engine.running and did == ["Setting up a work light", "Folding up the work light"] and man.kit.get("work_light", 0.0) > 0.9 and game.set_lights.all(room).is_empty())


## Furniture across a dark hall, on foot with the squad's own way of walking.
func _breaks_through() -> void:
	var hall := dark("hallway")
	var furniture := game.place_called(hall).get_node("Blockade") as Blockade
	furniture.minutes = 0.5
	var man := squad._all.filter(func(one: Soldier) -> bool: return one.look == "conner")[0] as Soldier
	squad.men = [man]
	squad.task = Squad.Task.SEARCH
	var side := signf(furniture.position.x - 1300.0)
	man.enter(hall, 1300.0)
	man.start(Soldier.Does.STANDS)
	squad.breach.known = {"hallway:Blockade": Breach.Kind.FURNITURE}
	var did := []
	for i in 4000:
		game.clock.advance(STEP / 180.0)
		Glowstick.now = game.traces.now()
		squad.breach.run(STEP)
		man._for += STEP
		if not squad.breach.meets(man, furniture.position.x + 200.0 * side, STEP):
			if absf(man.x - furniture.position.x - 200.0 * side) < 5.0:
				break
			man.walk_to(furniture.position.x + 200.0 * side, Soldier.WALKS, STEP)
		var words := game.work_lights.words(man)
		if words and (did.is_empty() or did[-1] != words):
			did.append(words)
	print("      ", did, " ", int(man.x), " furniture at ", furniture.position.x)
	check("he tears furniture down by his light and takes it along", furniture.broken and did == ["Setting up a work light", "Folding up the work light"] and man.kit.get("work_light", 0.0) > 0.9 and game.set_lights.all(hall).is_empty())


func _hung(path: String, x: float, by := "") -> Array:
	var row := CanWires.row_of(Vector2(x - 13.0, CanWires.FOOT - 50.0), by)
	game.can_wires.add(path, row)
	return row


func _crosses(one: Object, x: float, speed: float) -> void:
	game.gadgets._was.clear()
	one.x = x - 30.0
	for i in 12:
		game.gadgets.update(Gadgets.EVERY)
		one.x += speed * Gadgets.EVERY
	game.gadgets.update(Gadgets.EVERY)


func _wire() -> void:
	var path := dark(HOME)
	var row := _hung(path, 700.0)
	var far := one_who("settles", HOME, 600.0, {}, HOME)
	far.x = 640.0
	_crosses(far, 700.0, 78.0)
	check("in the dark somebody walks into it", not row[4].up and far.stays > 0.0)
	row[4].up = true
	up(path, "work_light:1", 760.0)
	Glowstick.now = game.traces.now()
	_crosses(far, 700.0, 78.0)
	check("in the light they step over it: %.2f" % game.brightness.still(path, 700.0), row[4].up)
	_crosses(far, 700.0, 212.0)
	check("but not at a run", not row[4].up)
	row[4].up = true
	mimic.place = path
	mimic.state = Mimic.State.ROAM
	_crosses(mimic, 700.0, 78.0)
	check("the Mimic walks right into it", not row[4].up)
	mimic.state = Mimic.State.AWAY
	mimic.place = ""
	var saved: Dictionary = str_to_var(var_to_str(game.hauling.to_save()))
	game.hauling.from_save(saved)
	check("saved and loaded it still lies there", game.can_wires.all(path).size() == 1 and not game.can_wires.all(path)[0][1][4].up)
	check("it can be made", Item.CRAFTS.any(func(one: Array) -> bool: return one[0] == CanWires.ITEM) and Trading.WORTH.has(CanWires.ITEM) and Stocks.kind_of(CanWires.ITEM) == "gear")
	game.hauling.stands.clear()


func _wire_home() -> void:
	var path := dark(HOME)
	var one := _at_home([CanWires.ITEM])
	check("they hang one behind their door", do(one, "set_light") and one.pack.is_empty() and game.can_wires.all(path).size() == 1)
	var row: Array = game.can_wires.all(path)[0][1]
	_crosses(one, CanWires.middle_of(row), 78.0)
	check("and step over it in the dark", row[4].up)
	row[4].up = false
	check("one that fell they hang up again", do(one, "set_light") and row[4].up)


func _smashes() -> void:
	var path := dark("hall_24_west")
	var row := up(path, "work_light:1", 700.0)
	mimic.place = path
	mimic.x = 640.0
	mimic.learned.erase(ItsSmashing.HABIT)
	mimic.state = Mimic.State.LISTEN
	for i in 200:
		mimic.hunt.smashing.feels(STEP)
	check("it bears the first one", mimic.learned.get(ItsSmashing.HABIT, 0.0) == 1.0 and mimic.state == Mimic.State.LISTEN)
	mimic.learned[ItsSmashing.HABIT] = float(Mimic.LEARNED)
	mimic.hunt.smashing.feels(STEP)
	check("later it goes for it", mimic.state == Mimic.State.BLIND and mimic.hunt.smashing.is_on() and Behavior.of(game, mimic).doing.begins_with("Smashing"))
	for i in 400:
		mimic._time += STEP
		if mimic.hunt.smashing.is_on():
			mimic._tear_down(STEP)
	check("and smashes it", game.set_lights.all(path).is_empty() and mimic.hunt.smashing.smashed == 1 and mimic.state != Mimic.State.BLIND and not row[4].on)
	up(path, "work_light:1", mimic.x + 40.0)
	mimic.state = Mimic.State.LISTEN
	mimic.hunt.smashing.feels(STEP)
	check("not the next one right after that", mimic.state == Mimic.State.LISTEN)
	mimic.place = ""
