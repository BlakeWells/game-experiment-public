extends "res://dev/civilians.gd"
## Development only: how bright it is, what the dark does to people, candles, and what becomes of those who lose their mind.
## After `--`: parts to run only those, or `pictures,<folder>` (with xvfb-run and --fixed-fps 60), or
## `wall_film,<folder>` (with --fixed-fps 20): people at a wall, a picture for each frame, and it prints in which ones they hit it.

const DARK_PARTS := ["bright", "wears", "candles", "bed", "breaks", "screams", "stabs", "bangs", "writes", "worships", "accuses", "hoards", "whispers"]


func _checks() -> Array:
	return DARK_PARTS + ["pictures", "wall_film"].filter(func(part: String) -> bool: return part in " ".join(OS.get_cmdline_user_args()))


func mad(kind: String, place := HOME) -> Civilian:
	var one := one_who("settles", place, 900.0, {}, place)
	one.needs.levels.sanity = 0.05
	alife.madness.begin(one, kind)
	return one


func _bright() -> void:
	var path := Building.place(HOME)
	var level := game.place_called(path)
	var light: Brightness = game.brightness
	for blind: Node in level.find_children("*", "WindowBlinds", true, false):
		blind.raised = false
	game.clock.hour = 12.0
	var window: WindowLight = level.find_children("*", "WindowLight", true, false)[0]
	var x := Brightness._x_in(level, window) + window.panes[0].x
	var shut := light.at(path, x)
	for blind: Node in level.find_children("*", "WindowBlinds", true, false):
		blind.raised = true
	check("raised blinds let the day in at once: %.2f, before %.2f" % [light.at(path, x), shut], light.at(path, x) > 0.7 and shut < Brightness.DIM)
	game.clock.hour = 1.0
	live(1.0)
	check("at night they do not: %.2f" % light.at(path, x), light.at(path, x) < Brightness.DIM)
	var candle := Item.new("candle")
	Candle.light(candle)
	Stash.drop(level, candle, 700.0)
	var far := 0.0
	while light.still(path, 700.0 + far) >= Brightness.DIM:
		far += 10.0
	check("a candle lights %d to each side" % far, far > 120.0 and far < 260.0)
	check("the Mimic takes no notice of it", light.still(path, 700.0, true) < Brightness.DIM and mimic._game.squad.senses.light_at(path, 700.0, true) < Brightness.DIM)
	var from := Time.get_ticks_usec()
	for i in 2000:
		light.still(path, float(i % 1500))
	print("asking costs %.2f microseconds" % ((Time.get_ticks_usec() - from) / 2000.0))
	from = Time.get_ticks_usec()
	for i in 200:
		light._work_out(path, 0.0)
	print("working out a flat costs %.2f microseconds" % ((Time.get_ticks_usec() - from) / 200.0))
	from = Time.get_ticks_usec()
	for i in 200:
		Brightness.stir()
		light._work_out(path, 0.0)
	print("and with a look for what shines there %.2f" % ((Time.get_ticks_usec() - from) / 200.0))
	Candle.put_out(candle)
	Stash.heap_at(level, 700.0, 30.0).redraw()
	check("blown out it is dark, and a day is left: %.1f" % candle.lasts, light.still(path, 700.0) < Brightness.DIM and candle.lasts > 23.9)
	Candle.light(candle)
	Stash.heap_at(level, 700.0, 30.0).redraw()
	game.clock.day += 1
	game.clock.hour = 2.0
	game.glowsticks.update()
	Glowsticks.burn_down(Candle.all_in(level, false)[0][0].items if Candle.all_in(level, false) else [])
	live(1.0)
	check("after a day it is a stub, and dark", light.still(path, 700.0) < Brightness.DIM and Candle.all_in(level, true).is_empty())
	var again := Item.new(Item.new("candle:7.5").code())
	check("what is left of one is kept", is_equal_approx(again.lasts, 7.5))


func _wears() -> void:
	game.clock.hour = 1.0
	var one := one_who("settles", HOME, 900.0, {}, HOME)
	one.gun_light_on = false
	var needs := one.needs
	needs.levels.sanity = 1.0
	needs.bright = 0.0
	needs.asleep = false
	for i in 40:
		needs.pass_time(0.25)
	var dark: float = 1.0 - needs.levels.sanity
	needs.levels.sanity = 1.0
	needs.dark_for = 0.0
	needs.bright = 1.0
	for i in 40:
		needs.pass_time(0.25)
	check("ten hours in the dark take %d of 100, in the light %d" % [dark * 100, (1.0 - needs.levels.sanity) * 100], dark > 0.35 and needs.levels.sanity > 0.8)
	needs.bright = 0.0
	needs.levels.sanity = 1.0
	needs.asleep = true
	for i in 40:
		needs.pass_time(0.25)
	check("asleep nobody minds it", needs.levels.sanity > 0.8)
	one._looked_at_light = -INF
	one.pass_time(0.01)
	check("they see how dark it is: %.2f" % needs.bright, needs.is_in_dark())


func _candles() -> void:
	game.clock.hour = 20.5
	var path := Building.place(HOME)
	_no_candles(path)
	for number: int in game.building.live:
		game.building.live[number] = false
	var one := one_who("settles", HOME, 700.0, {}, HOME)
	one.living()._ate = true
	one.mind.brave = 0.2
	one.pack.append("candle")
	one.needs.levels.food = 1.0
	one.needs.levels.water = 1.0
	check("it is dark at home", game.brightness.still(path, one.x) < Brightness.DIM and not game.building.has_power(path))
	live(60.0, func() -> bool: return not Candle.all_in(game.place_called(path), true).is_empty())
	check("they light a candle", not Candle.all_in(game.place_called(path), true).is_empty() and not "candle" in one.pack)
	live(260.0, func() -> bool: return one.living().job.get("deed", "") == "by_candle" and one.living().job.get("busy", 0.0) > 1.0)
	check("the timid sit down beside it: %s" % one.living().job.get("deed", ""), one.living().job.get("deed", "") == "by_candle" and one.kneels and game.brightness.at(path, one.x) >= Brightness.DIM)


func _bed() -> void:
	game.clock.hour = 23.5
	var path := Building.place(HOME)
	_no_candles(path)
	var one := one_who("settles", HOME, 700.0, {}, HOME)
	one.data.schedule = [[22.0, 7.0]] if one.data.get("schedule") is Array else one.data.get("schedule")
	one.living()._ate = true
	var candle := Item.new("candle")
	Candle.light(candle)
	Stash.drop(game.place_called(path), candle, 800.0)
	one.start(Soldier.Does.STANDS)
	live(90.0, func() -> bool: return one.does == Soldier.Does.SLEEPS)
	check("they blow it out and go to sleep", one.does == Soldier.Does.SLEEPS and Candle.all_in(game.place_called(path), true).is_empty() and Candle.all_in(game.place_called(path), false).size() == 1)


## What other parts left there.
func _no_candles(path: String) -> void:
	for lit: bool in [true, false]:
		for each: Array in Candle.all_in(game.place_called(path), lit):
			each[0].free()
	Brightness.stir()


func _breaks() -> void:
	var one := one_who("settles", HOME, 900.0, {}, HOME)
	one.gets("kitchen_knife")
	var seen := {}
	for i in 600:
		var kind: String = alife.madness.pick(one)
		seen[kind] = seen.get(kind, 0) + 1
	print("     kinds of 600: ", seen)
	check("nobody whispers without a body", not seen.has("whispers") and seen.size() >= 6)
	one.needs.levels.sanity = 0.5
	alife.madness.wears_on(one, 30.0)
	check("nobody breaks with enough sanity", one.mind.madness == "")
	one.needs.levels.sanity = 0.0
	for i in 40:
		alife.madness.wears_on(one, 1.0)
		if one.mind.madness:
			break
	check("without any they do: %s" % one.mind.madness, one.mind.madness != "")
	var kept: Dictionary = one.mind.to_save()
	one.mind.from_save(kept)
	check("it is kept in a saved game", one.mind.madness != "" and one.mind.mad.has("until"))
	one.needs.levels.sanity = 0.4
	one.calm_down()
	alife.madness.wears_on(one, 0.01)
	check("good words bring them back", one.mind.madness == "")
	one.needs.levels.sanity = 0.1
	alife.madness.begin(one, "writes")
	alife.madness.wears_on(one, 0.01)
	one.mind.mad.until = 0.0
	alife.madness.wears_on(one, 0.01)
	check("or it wears off", one.mind.madness == "" and one.needs.levels.sanity >= 0.4)


func _screams() -> void:
	var one := mad("screams")
	var heard: int = game.speech.history.size()
	var loud := [0]
	live(60.0, func() -> bool: return one.living().job.get("n", 0) >= 3)
	check("they scream: %d times in %s" % [one.living().job.get("n", 0), Building.short(one.place)], one.living().job.get("n", 0) >= 3)
	mimic.place = one.place
	mimic.x = one.x + 200.0
	one.mind.senses.notice(Mind.IT, one.place, mimic.x, "saw")
	live(3.0)
	check("and don't run from it", alife.band_of(one).wants == Band.Wants.DO)
	mimic.place = Building.place("duct_24_north")


func _stabs() -> void:
	var one := mad("stabs")
	one.gets("kitchen_knife")
	var other := one_who("settles", "apt_2404", 900.0, {}, "apt_2404")
	var hall := Building.place("hall_24_north")
	one.enter(hall, 500.0)
	other.enter(hall, 760.0)
	one.facing = 1.0
	var was: float = other.needs.levels.health
	live(40.0, func() -> bool: return other.needs.levels.health < was)
	check("they go for whoever they see: health %.2f" % other.needs.levels.health, other.needs.levels.health < was)


func _bangs() -> void:
	var one := mad("bangs")
	one.mind.mad.style = "bangs_head"
	live(70.0, func() -> bool: return one.living().job.get("busy", 0.0) > 12.0)
	var job := one.living().job
	check("they stand right at a wall and face it: %.1f, wall at %.1f" % [one.x, job.get("wall", 0.0)], job.get("busy", 0.0) > 12.0 and is_equal_approx(absf(one.x - job.wall), WallArms.WALL) and one.facing == signf(job.wall - one.x))
	check("each blow is counted and hurts next to nothing: %d, %.3f" % [one.mind.mad.hits, one.needs.levels.health], one.mind.mad.hits >= 3 and one.needs.levels.health < 1.0 and one.needs.levels.health > 0.98)
	var seen := {}
	live(100.0, func() -> bool:
		seen[one.pose] = true
		return false)
	check("they rest in between: %s" % ", ".join(seen.keys()), seen.has("bangs_head") and (seen.has("leans") or seen.has("clutches")))
	check("there is blood on the forehead (%.0f) and on the wall %s" % [one.brow, game.bullets.scars.in_place(one.place)], one.brow > 0.8 and game.bullets.scars.in_place(one.place).get("beaten", []).size() == 1)
	for i in 400:
		Deeds.of("mad_bangs").at_once(one.living(), one, job)
	check("but it never does them much harm: %.2f" % one.needs.levels.health, one.needs.levels.health > 0.9)
	live(20.0, func() -> bool: return one.pose == "bangs_head" and one.does == Soldier.Does.WORKS)
	one.stand_still()
	live(0.1)
	var hits: int = one.mind.mad.hits
	live(8.0)
	check("after a word from somebody they stop for a while (%s)" % one.pose, one.pose == "leans" and one.mind.mad.hits == hits)
	live(30.0, func() -> bool: return one.pose == "bangs_head" and one.does == Soldier.Does.WORKS)
	one.mind.senses.notice(Mind.IT, one.place, one.x - one.facing * 300.0)
	var way := one.facing
	live(0.2)
	check("they turn round when they hear the monster in there", one.facing == -way and one.does != Soldier.Does.WORKS)
	var was := [mimic.place, mimic.x, mimic.state]
	it_at(Building.short(one.place), one.x - way * 260.0)
	live(4.0, func() -> bool: return one.living().band.wants == Band.Wants.FLEE)
	check("and run from it: %s" % Band.Wants.keys()[one.living().band.wants], one.living().band.wants == Band.Wants.FLEE)
	mimic.settle()
	mimic.place = was[0]
	mimic.x = was[1]
	mimic.state = was[2]
	alife.madness.comes_back(one)
	one.brow = 3.0
	one.pass_time(Brow.LASTS)
	check("a day later the blood is gone", one.brow == 0.0)
	var hot := mad("bangs")
	hot.mind.mad.style = "bangs_fists"
	live(90.0, func() -> bool: return hot.mind.mad.hits >= 6 if hot.mind.mad.has("hits") else false)
	check("others use both fists: %d" % hot.mind.mad.get("hits", 0), hot.mind.mad.get("hits", 0) >= 6 and hot.brow == 0.0)
	for motion: String in WallArms.MOTIONS_AT:
		var takes := WallArms.lasts_for(motion)
		check("%s ends as it begins" % motion, WallArms.moment(motion, 0.0)[1].distance_to(WallArms.moment(motion, takes - 0.001)[1]) < 1.0)
	var walled := 0
	for path: String in Building.ROOMS:
		walled += int(WallArms.walls(game, Building.place(path)).size() == 2)
	check("flats have two walls (%d places), halls none" % walled, walled > 20 and WallArms.walls(game, "res://scenes/hall_24_east.tscn").is_empty())


func _writes() -> void:
	var one := mad("writes")
	var had: int = game.left_notes.all.size()
	live(240.0, func() -> bool: return game.left_notes.all.size() >= had + 3)
	check("notes hang on the walls: %d" % (game.left_notes.all.size() - had), game.left_notes.all.size() >= had + 3)
	for note: Dictionary in game.left_notes.all.slice(had):
		print("     ", str(note.text).replace("\n", " "))


func _worships() -> void:
	game.clock.hour = 1.0
	var one := mad("worships")
	one.gets("beans")
	live(240.0, func() -> bool: return one.mind.mad.n > 0)
	check("in the night they open a door", one.mind.mad.n > 0)
	game.clock.hour = 13.0
	live(150.0, func() -> bool: return not "beans" in one.pack)
	check("and leave it something to eat", not "beans" in one.pack)


func _accuses() -> void:
	game.clock.hour = 13.0
	var one := one_who("settles", HOME, 900.0, {}, HOME)
	one.gets("kitchen_knife")
	var other := one_who("settles", "apt_2404", 900.0, {}, "apt_2404")
	var third := one_who("settles", "apt_2406", 900.0, {}, "apt_2406")
	var hall := Building.place("hall_24_north")
	one.enter(hall, 500.0)
	third.enter(hall, 700.0)
	other.enter(Building.place("hall_24_west"), 300.0)
	one.mind.senses.notice(other.id_of(), other.place, other.x, "saw")
	one.needs.levels.sanity = 0.0
	alife.madness.begin(one, "accuses")
	check("they mean a neighbor: %s" % one.mind.mad.name, one.mind.mad.whom in [other.id_of(), third.id_of()])
	one.mind.mad.whom = other.id_of()
	live(120.0, func() -> bool:
		if third.place != one.place or absf(third.x - one.x) > 300.0:
			third.enter(one.place, one.x + 100.0)
		return third.mind.opinions.of(other.id_of()) < 0.0)
	check("whoever hears it thinks worse of them: %d" % third.mind.opinions.of(other.id_of()), third.mind.opinions.of(other.id_of()) < 0.0)
	one.mind.mad.since = -10.0
	one.enter(hall, 500.0)
	other.enter(hall, 640.0)
	one.facing = 1.0
	var was: float = other.needs.levels.health
	one.living().stop()
	for i in 8:
		if one.living().band.wants != Band.Wants.FIGHT:
			one.enter(hall, 500.0)
			one.facing = 1.0
		live(0.5)
	live(60.0, func() -> bool: return other.needs.levels.health < was)
	var band := one.living().band # who is after them may also run away in time
	check("then they try to kill them: health %.2f, %s" % [other.needs.levels.health, Band.Wants.keys()[band.wants]], other.needs.levels.health < was or band.wants == Band.Wants.FIGHT and band._foe == other.id_of() and one.in_hand == "kitchen_knife")


func _hoards() -> void:
	game.clock.hour = 1.0
	var one := mad("hoards")
	var path := Building.place("apt_2408")
	game.unlock_broken("apt_2408")
	for x: float in [500.0, 800.0]:
		Stash.drop(game.place_called(path), Item.new("candle"), x)
	one.mind.been[path] = 0.0
	one.pack.append_array(["candle", "candle"])
	one.enter(path, 600.0)
	live(500.0, func() -> bool: return Candle.all_in(game.place_called(one.living().home_path()), true).size() >= 3)
	var lit := Candle.all_in(game.place_called(one.living().home_path()), true).size()
	check("they carry them home and light them all: %d, %d trips" % [lit, one.mind.mad.n], lit >= 3 and one.mind.mad.n >= 1)


func _whispers() -> void:
	game.clock.hour = 13.0
	var one := one_who("settles", HOME, 900.0, {}, HOME)
	var other := one_who("settles", "apt_2404", 900.0, {}, "apt_2404")
	var hall := Building.place("hall_24_north")
	other.enter(hall, 700.0)
	alife.lose(other, null)
	one.enter(hall, 500.0)
	for i in 60:
		one.enter(hall, 640.0)
		one.facing = 1.0
		live(0.1)
	var body := DeedsOfMadness.body_for(one)
	check("they have found the body", not body.is_empty())
	one.needs.levels.sanity = 0.0
	alife.madness.begin(one, "whispers")
	live(60.0, func() -> bool: return one.living().job.get("busy", 0.0) > 20.0)
	check("they kneel beside it: %d away" % absf(one.x - body.get("x", 0.0)), one.living().job.get("busy", 0.0) > 20.0 and one.kneels and absf(one.x - body.x) < 80.0)


func _pictures() -> void:
	var folder := OS.get_cmdline_user_args()[-1].split(",")[1]
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for scene: String in ["candle", "bangs", "hoards", "whispers"]:
		game.clock.hour = 23.0
		game.resume(Building.place(HOME), 260.0 if scene == "bangs" else 620.0)
		await wait(0.1)
		_clear_all()
		_no_candles(Building.place(HOME))
		for number: int in game.building.live:
			game.building.live[number] = false
		game.survivor.facing = -1.0 if scene == "bangs" else 1.0
		var one := one_who("settles", HOME, 110.0 if scene == "bangs" else 760.0, {brave = 0.1}, HOME)
		one.start(Soldier.Does.STANDS)
		var level := game.place_called(one.place)
		for x: float in {"candle": [800.0], "bangs": [170.0], "hoards": [640.0, 740.0, 850.0]}.get(scene, [700.0]):
			var candle := Item.new("candle")
			Candle.light(candle)
			Stash.drop(level, candle, x)
		if scene == "whispers":
			var dead := one_who("settles", "apt_2404", 900.0, {}, "apt_2404")
			dead.enter(one.place, 810.0)
			alife.lose(dead, null)
			one.mind.bodies["body " + game.carrion.all()[-1].id] = [one.place, 810.0]
		if scene != "candle":
			one.needs.levels.sanity = 0.0
			alife.madness.begin(one, scene)
		alife.set_process(true)
		if scene == "candle":
			one.living().job = Deeds.of("by_candle").plan(one.living(), one).merged({deed = "by_candle"})
			one.living().band.want(Band.Wants.DO, [one.living().job.place, one.living().job.x])
		await wait(9.0)
		while scene == "bangs" and not (one.pose == "bangs_head" and fposmod(one.beats_for, 2.3) > 1.03):
			await get_tree().process_frame
		for i in 2:
			await wait(0.35 * i)
			RenderingServer.render_loop_enabled = true
			for frame in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("%s_%d.png" % [scene, i]))
			RenderingServer.render_loop_enabled = false
		print("     ", scene, " ", one.place, " ", one.x, " ", one.living().job)
		alife.set_process(false)


func _wall_film() -> void:
	var folder := OS.get_cmdline_user_args()[-1].split(",")[1]
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var number := 0
	for scene: Array in [["bangs_head", 8, 9.0, {}], ["bangs_fists", 100, 9.0, {woman = true}], ["bangs_head", 86, 13.0, {}]]:
		game.clock.hour = 23.0
		game.resume(Building.place(HOME), 262.0)
		await wait(0.1)
		_clear_all()
		_no_candles(Building.place(HOME))
		game.bullets.scars.in_place(Building.place(HOME)).erase("beaten")
		for floor_there: int in game.building.live:
			game.building.live[floor_there] = false
		game.survivor.facing = -1.0
		var one := one_who("settles", HOME, 80.0, scene[3], HOME)
		for x: float in [130.0, 190.0]:
			var candle := Item.new("candle")
			Candle.light(candle)
			Stash.drop(game.place_called(one.place), candle, x)
		one.needs.levels.sanity = 0.0
		alife.madness.begin(one, "bangs")
		one.mind.mad.style = scene[0]
		one.mind.mad.hits = scene[1]
		alife.set_process(true)
		await wait(2.0)
		RenderingServer.render_loop_enabled = true
		var hits: int = one.mind.mad.hits
		for i in int(scene[2] * 20.0):
			if scene[1] == 86 and i == 160:
				game.survivor.facing = -1.0
				one.use(game)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(folder.path_join("wall_%04d.jpg" % number), 0.92)
			if one.mind.mad.get("hits", hits) != hits:
				hits = one.mind.mad.hits
				print("HIT ", number)
			number += 1
		RenderingServer.render_loop_enabled = false
		alife.set_process(false)
