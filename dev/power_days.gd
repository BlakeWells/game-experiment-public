extends "res://dev/police_days.gd"
## Development only: who has power when. The whole building goes on by itself as in police_days, and every generator that
## starts, stops or is wrecked is told. With WHO=26 in the environment also what those who live on that floor do, with MAINS=1 as it was with power from the city. After `--`: the first seed, how many games, and how many days each.


func _live_through(number: int, days: int) -> void:
	seed(number)
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4000 + number * 17}
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	await get_tree().create_timer(0.3).timeout
	seed(number)
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers]:
		node.set_process(false)
	game.clock.running = false
	game._travelling = true # nobody sees the survivor
	if OS.has_environment("MAINS"): # to compare: city power on three floors, as it was before
		Blackout.MAINS = [25, 23, 20]
		game.blackout.refresh()
	var began := Time.get_ticks_msec()
	var were := {}
	var seen := {}
	var residents := _residents()
	print("%d: residents who care: %s" % [number, residents.filter(func(one: Folk) -> bool: return one.data.get("cares", true)).map(func(one: Folk) -> String: return "%s (%s, nerve %.1f)" % [one.called, one.data.home, one.mind.nerve()])])
	var did := {}
	var after := -1
	var tick := 0
	while game.clock.day <= days:
		if Person.is_in([NIGHT.x, NIGHT.y], game.clock.hour):
			var hours := fposmod(NIGHT.y - game.clock.hour, 24.0) + 0.01
			game.clock.advance(hours)
			game.converts.pass_hours(hours)
			game.alife.pass_hours(hours)
			game.mimic.pass_hours(hours)
			print("%d: day %d, floors with light %s; the Mimic: %s; %d of %d residents, %d officers" % [number, game.clock.day, game.building.live.keys().filter(func(on: int) -> bool: return game.building.live[on]), game.mimic.generators.words(), _residents().size(), residents.size(), game.alife.people.filter(func(one: Folk) -> bool: return one is Officer and one.is_out()).size()])
		else:
			_step()
		tick += 1
		if tick % 10:
			continue
		var its := game.mimic.generators
		if its.goes_for != after:
			print("  %d: day %d, %04.1f h: the Mimic %s, next %.0f h, %s in %s, hurt %s" % [number, game.clock.day, game.clock.hour, "goes for %d" % its.goes_for if its.is_on else "ends that", its.next_at - game.traces.now(), Mimic.State.keys()[game.mimic.state], Building.short(game.mimic.place), game.mimic.is_hurt()])
			after = its.goes_for
		for on: int in Building.GENERATORS:
			var engine := game.building.generator_of(on)
			var now := "wrecked" if engine.wrecked else ("runs" if engine.running else ("stands still" if engine.has_plug else "no plug"))
			if were.get(on, "no plug") != now:
				were[on] = now
				var near := game.alife.people.filter(func(one: Folk) -> bool: return one.place == Building.place(Building.GENERATORS[on][0])).map(func(one: Folk) -> String: return one.called)
				print("  %d: day %d, %04.1f h: floor %d %s%s, there: %s" % [number, game.clock.day, game.clock.hour, on, now, " (makeshift)" if engine.plug_id != "spark_plug" and engine.has_plug else "", near])
		for one: Folk in game.alife.people:
			var life: Living = (one as Civilian).living() if one is Civilian and one.is_out() else null
			var deed: String = life.job.get("deed", "") if life else ""
			if life and OS.has_environment("WHO") and life.home_path() and game.building.floor_of(life.home_path()) == int(OS.get_environment("WHO")) and did.get(one, "") != deed:
				did[one] = deed
				print("    %d: %04.1f h: %s (nerve %.2f, %s): %s %s" % [game.clock.day, game.clock.hour, one.called, one.mind.nerve(), "cares" if one.data.get("cares", true) else "does not care", deed if deed else life.band.words().left(60), Building.short(life.job.get("place", ""))])
			if deed in ["engine", "find_plug", "take_plug", "open_to_engine", "mains"]:
				seen[deed] = seen.get(deed, {})
				seen[deed][one.called] = true
	print("%d: at it: %s (%.0f s)" % [number, seen.keys().map(func(deed: String) -> String: return "%s %s" % [deed, seen[deed].keys()]), (Time.get_ticks_msec() - began) / 1000.0])
	game.queue_free()
	await get_tree().process_frame
