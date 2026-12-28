extends Node2D
## Development only: how long the police live. The whole building goes on by itself, monster, converts, residents and officers, and
## the survivor is no part of it. Sixteen hours of each day pass step by step, the night at once, as when somebody sleeps.
## Run it with --headless. With PLUGS=4 in the environment they have so many spark plugs more, with DARK=1 their violet lamps never burn, and with TAUGHT=1 they know all about the monster from the first day and have a flare. ON=1 goes on when all of the police are dead. SOLDIERS=1: the helicopter comes too. RADIOS=1: the Mimic has a hand radio of the police and one of the soldiers from the start. DOUBTS=1: nobody falls for calls for help of the Mimic. TRACE=1 prints the last seconds before each death. After `--`: the first seed, how many games, and how many days each.

const STEP := 0.1
const NIGHT := Vector2(23.0, 7.0)

var game: Game


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	var from := int(asked[0]) if asked.size() > 0 else 1
	var games := int(asked[1]) if asked.size() > 1 else 1
	var days := int(asked[2]) if asked.size() > 2 else 7
	SaveGame.file = "user://police_days_%d.save" % from
	for i in games:
		await _live_through(from + i, days)
	get_tree().quit()


func _live_through(number: int, days: int) -> void:
	seed(number)
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4000 + number * 17}
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	await get_tree().create_timer(0.3).timeout
	seed(number)
	if OS.has_environment("RADIOS"):
		game.mimic.calls.radio.has = {"police": INF, "army": INF}
	game.handsets.fooled.is_off = OS.has_environment("DOUBTS")
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers]:
		node.set_process(false)
	game.clock.running = false
	game._travelling = true # nobody sees the survivor
	if OS.has_environment("NOPOLICE"):
		for one: Folk in game.alife.people.duplicate():
			if one is Officer:
				game.alife.remove(one)
	for i in int(OS.get_environment("PLUGS")):
		game.alife.person("nypd_delgado").gets("spark_plug")
	if OS.has_environment("TAUGHT"): # by me, everything there is to know, and I brought them a flare as well
		for one: Folk in game.alife.people:
			if one is Officer:
				one.mind.sleeps_at = game.mimic.rests()
				for what: String in Mind.LESSONS:
					one.mind.lessons[what] = 1.0
		game.alife.person("nypd_delgado").gets("flare")
	var start := game.traces.now()
	var began := Time.get_ticks_msec()
	var fell := {}
	var told := 0.0
	var residents := _residents().size()
	var converts := {}
	var log := []
	var stop := ""
	var tick := 0
	var ring := []
	var said := 0
	var shut: bool = game.building.post_shut
	while game.clock.day <= days:
		if Person.is_in([NIGHT.x, NIGHT.y], game.clock.hour):
			var hours := fposmod(NIGHT.y - game.clock.hour, 24.0) + 0.01
			game.clock.advance(hours)
			game.converts.pass_hours(hours)
			game.alife.pass_hours(hours)
			game.mimic.pass_hours(hours)
		else:
			_step()
		if (game.building.roof_open or fell.size() == 3) and not OS.has_environment("ON"): # it is decided
			break
		if OS.has_environment("HOURS") and game.traces.now() > start + float(OS.get_environment("HOURS")):
			break
		for one: Convert in game.converts.all:
			if not converts.has(one.id_of()):
				converts[one.id_of()] = true
				log.append("%s day %d" % [one.id_of(), game.clock.day])
		tick += 1
		if OS.has_environment("TRACE") and tick % 5 == 0: # the last seconds before each death
			for one: Folk in game.alife.people:
				if one is Officer and one.is_out() and (one.place == game.mimic.place or one.needs.levels.health < 0.5 or game.converts.alive().any(func(it: Convert) -> bool: return it.place == one.place)):
					var near := game.converts.alive().filter(func(it: Convert) -> bool: return it.place == one.place).map(func(it: Convert) -> String: return "%s x%d %s" % [it.id_of(), it.x, Convert.Does.keys()[it.does]])
					ring.append("%.4f %s %s x%d %s hp%.2f r%d+%d f%d %s | mimic %s x%d %s%s sees %s %s" % [game.clock.hour, one.surname(), Building.short(one.place), one.x, Soldier.Does.keys()[one.does], one.needs.levels.health, one.kit.rounds, one.kit.magazines, one.kit.flashbangs, game.alife.band_of(one).words().left(60), Building.short(game.mimic.place), game.mimic.x, Mimic.State.keys()[game.mimic.state], " stunned" if game.mimic.is_stunned() else "", one.mind.senses.has(Mind.IT), str(near)])
			ring = ring.slice(-100)
		for one: Folk in game.alife.people:
			if one is Officer and not one.is_out() and not fell.has(one.data.id):
				fell[one.data.id] = game.clock.day
				if ring:
					print("--- %s\n" % one.surname(), "\n".join(ring))
					ring.clear()
				log.append("%s died day %d, %02d:00 in %s, %s" % [one.surname(), game.clock.day, int(game.clock.hour), Building.short(one.place) if one.place else "?", one.memory.get("killed_by", "?") + "  " + str(one.needs.levels)])
		if game.clock.hour >= told + 3.0 or game.clock.hour < told:
			told = game.clock.hour
			for band: Band in game.alife.bands:
				if band.living is Duty and band.is_alive():
					log.append("d%d %02dh %s engine %s food %d%% water %d%% locker %d/%d stairs %.1f done %s" % [game.clock.day, int(told), band.words(), (band.living as Duty).engine, band.leader().needs.levels.food * 100.0, band.leader().needs.levels.water * 100.0, band.living.meals(), band.living.bottles(), game.building.post_work, str(band.living.done_at.keys())])
		if game.building.post_shut != shut:
			shut = game.building.post_shut
			log.append("day %d, %02d:00: the stairs are free" % [game.clock.day, int(game.clock.hour)])
		while said < log.size(): # at once, so that a long run can be watched
			print("     ", number, ": ", log[said])
			said += 1
		var ascent := game.alife.ascent
		if stop != ascent.base:
			stop = ascent.base
			log.append("day %d, %02d:00: they stay in %s" % [game.clock.day, int(game.clock.hour), stop])
		if ascent.fired:
			log.append("day %d, %02d:00: their flare burns on the roof" % [game.clock.day, int(game.clock.hour)])
			break
		if fell.size() == 3 and not OS.has_environment("ON"):
			break
	var duties := []
	for one: Folk in game.alife.people:
		if one is Officer and one.is_out() and one.living() is Duty:
			duties.append("%s %s: food %d%%" % [one.surname(), str(one.living().done_at.keys().size()), one.needs.levels.food * 100.0])
	if OS.has_environment("NOPOLICE"):
		print("     seconds: ", spent)
		return
	var locker := (game.alife.bands.filter(func(band: Band) -> bool: return band.living is Duty)[0].living as Duty)
	print("LAMPS %d generator %.0f h by day, UV up %.0f h, base lit %.0f h, turned back the Mimic %d times, the police lived %.0f h. %s" % [number, lit, up, base_lit, game.mimic.hunt.lamps.turned_back, game.traces.now() - start, game.uv_lamps.words()])
	lit = 0.0
	up = 0.0
	base_lit = 0.0
	print("ROOF %d %s" % [number, "yes, door open on day %d" % game.clock.day if game.building.roof_open else "no"])
	print("     stops %s, helpers %d, deaths by cause %s" % [game.alife.stops.counts, game.alife.custody.guests().filter(func(one: Civilian) -> bool: return one.memory.has("helps_police")).size(), game.event_log.deaths])
	print("GAME %d  dead %d of 3 %s  residents %d of %d  converts %d, brought in %d  flare %d plugs %d scrap %d, welded %d, dark %d  guests %d  mimic on %d  (%.0f s)" % [number, fell.size(), str(fell.values()), _residents().size(), residents, converts.size(), game.alife.custody.brought_in, locker.total("flare"), locker.total("spark_plug"), locker.total("scrap_metal"), game.building.vents_sealed.size(), locker.dark.size(),
		_residents().filter(func(one: Folk) -> bool: return one.living().way == "shelters").size(), game.building.floor_of(game.mimic.place), (Time.get_ticks_msec() - began) / 1000.0])
	var its := game.mimic.calls.radio
	print("RADIO %d soldiers left %d, police left %d, the Mimic has %s, spoke %d times, called for help %d times, went for it %s" % [number, game.squad.men.size(), 3 - fell.size(), its.has.keys(), its.calls, its.cried, game.handsets.fooled.times])
	print("     seconds: ", spent.keys().map(func(what: String) -> String: return "%s %.1f" % [what, spent[what] / 1e6]))
	for line: String in duties:
		print("     ", line)
	game.queue_free()
	await get_tree().process_frame


func _residents() -> Array:
	return game.alife.people.filter(func(one: Folk) -> bool: return one is Civilian and not one is Officer and one.is_out())


var spent := {}


## Hours in which the generator of their floor ran, a violet light burned, and there was light on the ceiling of the base.
var lit := 0.0
var up := 0.0
var base_lit := 0.0


func _step() -> void:
	game.uv_lamps.update()
	if OS.has_environment("DARK"):
		UvLamp.fed.clear()
	lit += STEP / game.clock.seconds_per_hour if UvLamp.fed.get(20, false) else 0.0
	up += STEP / game.clock.seconds_per_hour if game.uv_lamps.lights.any(func(one: UvLamps.Light) -> bool: return one.is_fed()) else 0.0
	if game.building.has_power(Building.place(UvLamps.STORE)) and game.place_called(Building.place(UvLamps.STORE)).get_children().any(func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.is_on()):
		base_lit += STEP / game.clock.seconds_per_hour
	game.clock.advance(STEP / game.clock.seconds_per_hour)
	for part: Array in [["blackout", game.blackout._process], ["dangers", game.dangers._process], ["mimic", game.mimic._live], ["bullets", game.bullets.update], ["squad", game.squad._process], ["alife", game.alife._process], ["converts", game.converts._process], ["factions", game.factions._process], ["handsets", game.handsets.update], ["sightings", game.sightings.update]] + ([["flight", game.flight._process]] if OS.has_environment("SOLDIERS") else []):
		var from := Time.get_ticks_usec()
		part[1].call(STEP)
		var took := Time.get_ticks_usec() - from
		spent[part[0]] = spent.get(part[0], 0) + took
		if took > 25000 and OS.has_environment("HOURS"):
			print("   slow: %s %d ms, %s" % [part[0], took / 1000, ", ".join(game.alife.bands.filter(func(band: Band) -> bool: return band.living != null and band._think > Band.THINKS - 0.05).map(func(band: Band) -> String: return band.id + " " + str(band.living.job.get("deed", Band.Wants.keys()[band.wants]))))])
	if game.mimic.state == Mimic.State.GRAB:
		game.survivor.let_go()
		game.mimic.settle()
		game.mimic.state = Mimic.State.ROAM
