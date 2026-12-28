extends Node2D
## Development only: what people do with a day, in percent of the hours in which they are awake, and what stops them. The whole
## building goes on by itself, the survivor is no part of it. Run it with --headless. After `--`: the seed, how many games, and how
## many hours each. CALM=1 in the environment leaves the monster and its converts out, TRACE=1 prints what the officers do one after the other.
## It fails when officers talk more than TALKS_MOST, or work at the stairs less than WORKS_LEAST of the hours once the power is on.

const STEP := 0.1
const TALKS_MOST := 0.1
const WORKS_LEAST := 0.5

var game: Game


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	var from := int(asked[0]) if asked.size() > 0 else 1
	var games := int(asked[1]) if asked.size() > 1 else 1
	var hours := float(asked[2]) if asked.size() > 2 else 15.0
	SaveGame.file = "user://workday_%d.save" % from
	for i in games:
		await _live_through(from + i, hours)
	get_tree().quit()


func _live_through(number: int, hours: float) -> void:
	seed(number)
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4000 + number * 17}
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	await get_tree().create_timer(0.3).timeout
	seed(number)
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers, game.speech]:
		node.set_process(false)
	game.clock.running = false
	game._travelling = true # nobody sees the survivor
	var is_calm := OS.has_environment("CALM")
	if is_calm:
		game.mimic.state = Mimic.State.AWAY
		for one: Convert in game.converts.alive():
			one.place = ""
	var start := game.traces.now()
	var sums := {} # who: {what: hours}
	var last := {}
	var since := {}
	var cuts := {}
	var free_at := -1.0
	var worked := 0.0
	var stairs := 0.0
	var part := STEP / game.clock.seconds_per_hour
	while game.traces.now() < start + hours:
		_step(is_calm)
		if free_at < 0.0 and game.building.is_engine_on(Police.FLOOR):
			free_at = game.traces.now()
			print("     %d: the power is on after %.1f h" % [number, free_at - start])
		for one: Folk in game.alife.alive():
			if one is not Civilian or not one.is_out() or one.place == "":
				continue
			var group := "Police" if one is Officer else "Residents"
			var what := game.records.kind_of_work(one)
			if what == "Sleeps" or one.does == Soldier.Does.SLEEPS:
				continue
			if one is Officer and free_at >= 0.0 and game.building.post_shut:
				stairs += part
				worked += part if one.does == Soldier.Does.WORKS and one.place == Building.place("stairs_20") else 0.0
			for key: String in [group, one.surname()] if one is Officer else [group]:
				var sum: Dictionary = sums.get_or_add(key, {})
				sum[what] = sum.get(what, 0.0) + part
			if one is Officer and last.get(one, "") != what:
				var was: String = last.get(one, "")
				if was == "Clear post":
					var cut: String = what if what != "Look" else "Look: " + str(game.alife.band_of(one).leader().mind.news().slice(0, 1).map(func(it: Dictionary) -> String: return "%s %s %s" % [it.who, it.how, Building.short(it.place)]))
					cuts[cut] = cuts.get(cut, 0) + 1
				if OS.has_environment("TRACE"):
					print("     d%d %05.2f %-9s %-14s %s" % [game.clock.day, game.clock.hour, one.surname(), what, Building.short(one.place)])
				last[one] = what
				since[one] = game.traces.now()
	for who: String in sums:
		var all: float = sums[who].values().reduce(func(sum: float, by: float) -> float: return sum + by, 0.0)
		var kinds: Array = sums[who].keys()
		kinds.sort_custom(func(a: String, b: String) -> bool: return sums[who][a] > sums[who][b])
		print("%d %-10s %5.1f h awake: %s" % [number, who, all, ", ".join(kinds.slice(0, 9).map(func(what: String) -> String: return "%s %.0f%%" % [what, sums[who][what] / all * 100.0]))])
	var lines := {}
	var known := {}
	for one: Folk in game.alife.people:
		known[one.id_of()] = "Police" if one is Officer else "Residents"
	for each: Dictionary in game.records.said:
		if known.has(each.who):
			lines[known[each.who]] = lines.get(known[each.who], 0) + 1
	print("%d LINES in %.0f hours: %s" % [number, hours, lines])
	print("%d STAIRS %.1f of %.0f h done, hands on it %.0f%% of the time since the power is on, cut short by %s" % [number, game.building.post_work, Building.POST_TAKES, worked / maxf(stairs, 0.01) * 100.0, cuts])
	var police: Dictionary = sums.get("Police", {})
	var talks: float = police.get("Talks", 0.0) / maxf(0.01, police.values().reduce(func(sum: float, by: float) -> float: return sum + by, 0.0))
	print("%s: officers talk %.1f%% of the time" % ["ok" if talks <= TALKS_MOST else "WRONG", talks * 100.0])
	if stairs > 1.0:
		print("%s: officers work at the stairs %.0f%% of the time" % ["ok" if worked / stairs >= WORKS_LEAST else "WRONG", worked / stairs * 100.0])
	game.queue_free()
	await get_tree().process_frame


func _step(is_calm: bool) -> void:
	game.uv_lamps.update()
	game.clock.advance(STEP / game.clock.seconds_per_hour)
	for each: Callable in [game.speech._process, game.blackout._process, game.dangers._process, game.bullets.update, game.squad._process, game.alife._process, game.factions._process] + ([] if is_calm else [game.mimic._live, game.converts._process]):
		each.call(STEP)
	if game.mimic.state == Mimic.State.GRAB:
		game.survivor.let_go()
		game.mimic.settle()
		game.mimic.state = Mimic.State.ROAM
