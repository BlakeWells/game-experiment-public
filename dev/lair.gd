extends "res://dev/bold.gd"
## Development only: the mimic's nest and what happens to whoever goes in there, the body that it drags home,
## the marks it leaves, and how it examines the ground. Give a folder for pictures.


func _ready() -> void:
	seed(9)
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.hour = 21.0
	await wait(0.4)
	game.mimic.set_process(false)
	game.converts.turning.wants_from = INF # one body is enough for it, so it does not go hunting
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor # else it cannot get to the home
	gate.locked = false
	gate.is_open = true
	await _dragging()
	await _nest()
	await _marks()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _dragging() -> void:
	await go("hall_24_south", 900.0)
	game.building.live[24] = true
	game._mind_power()
	var m := put("apt_2408", 1330.0)
	m.met = 1
	var one := game.carrion.called("apt_2408:Corpse")
	check("it takes the body", m._start_dragging(one) and m.state == Mimic.State.DRAG)
	live(100.0, func() -> bool: return m.place == Building.place("hall_24_south") and m.x < 1000.0)
	m._process(0.0)
	await picture("lair_drag")
	check("through the door and along the hall (%s at %d)" % [Building.short(one.place), one.x], one.place == Building.place("hall_24_south") and absf(one.x - m.x) < 90.0)
	check("the survivor hears it", "Something heavy is being dragged along." in game.said)
	# Disturbed on the way.
	m._next_walk()
	m.state = Mimic.State.OFF
	var kept := SaveGame.collect(game)
	check("a save knows where it lies", kept.carrion["apt_2408:Corpse"].place == Building.place("hall_24_south") and not "Corpse" in kept.places[Building.place("apt_2408")].gone)
	var from := one.x
	game.carrion.put(one, Building.place("hall_24_west"), 200.0)
	game.carrion.from_save(kept.carrion)
	check("and puts it back there", absf(one.x - from) < 1.0 and one.place == Building.place("hall_24_south"))
	game._show(Building.place("apt_2408"))
	check("it is gone from 2408", not game.level.has_node("Corpse") and not game.level.has_node("Body"))
	m = put("hall_24_south", one.x + 20.0)
	m._start_dragging(one)
	var took := live(240.0, func() -> bool: return m.state != Mimic.State.DRAG)
	check("it ends in the nest (after %.0f s, %s at %d)" % [took, Building.short(one.place), one.x], one.place == Mimic.NEST)
	var trail := 0
	for short in ["apt_2408", "hall_24_south", "hall_24_east", "apt_2406"]:
		trail += game.traces.strange_in(Building.place(short)).filter(func(mark: Dictionary) -> bool: return mark.kind == "drag").size()
	check("with a trail of blood all the way (%d marks)" % trail, trail > 40)
	game.clock.hour = 22.7
	m._after = 0.0
	check("from now on it eats there", m._due_at()[0] == Mimic.NEST)
	game.clock.hour = 21.0
	put("hall_25_west", 600.0)
	await go(Building.short(Mimic.NEST), game.carrion.called("apt_2408:Corpse").x - 100.0)
	await light_floor()
	await picture("lair_nest")
	await go("hall_23_south", 700.0)
	await wait(0.3)
	await picture("lair_trail")


func _nest() -> void:
	# While it is out.
	var m := put("hall_23_north", 900.0)
	m.met = 1
	m.fury = 0.0
	m._after = 0.0
	m.home_known = 1.0
	await go(Building.short(Mimic.NEST), 700.0)
	live(5.0)
	check("out in the halls it does not know that somebody is in its nest", m.fury <= 0.0 or m.is_here())
	game.traces.add(m.nest, 700.0, "print", 1.0, 0.0, "player")
	m.state = Mimic.State.ROAM
	m._goal_in = m.nest
	m._goal = 400.0
	var took := live(60.0, func() -> bool: return m.fury > 0.0)
	check("coming home it notices somebody in there (after %.0f s)" % took, took > 0.5 and took < 60.0)
	took = live(90.0, func() -> bool: return m.is_here())
	check("and is there soon (after %.0f s)" % took, m.is_here())
	check("nothing calms it then", m.boldness() == 1.0 and not m._would_rather_watch())
	game._show(Building.place("hall_25_west"))
	m.pressure = 1.0
	m._live(0.05)
	check("it does not lose interest", m.fury > 0.0 and m.calm == 0.0)
	var came := live(230.0, func() -> bool: return m._goal_in == Mimic.APARTMENT)
	check("knowing the home, it goes there (after %.0f s)" % came, came < 229.0)
	# Asleep in there.
	game.clock.hour = 10.2
	m = put(Building.short(Mimic.NEST), 270.0)
	m.fury = 0.0
	m._after = 0.0
	m.state = Mimic.State.SLEEP
	await go(Building.short(Mimic.NEST), 900.0)
	game.survivor.crouching = true
	took = live(30.0, func() -> bool: return m.fury > 0.0)
	check("asleep, it takes a while to notice somebody who sneaks (%.0f s)" % took, took > 7.0 and took < 12.0)
	# It comes home and finds traces.
	game.clock.hour = 21.0
	game.survivor.crouching = false
	await go("hall_25_west", 900.0)
	m = put("hall_23_east", 300.0)
	m.fury = 0.0
	m._after = 0.0
	m._nest_seen = game.traces.count
	game.traces.add(Mimic.NEST, 900.0, "print", 0.9)
	m._goal_in = Mimic.NEST
	m._goal = 210.0
	m.state = Mimic.State.ROAM
	live(60.0, func() -> bool: return m.fury > 0.0)
	check("traces in its nest make it furious, too", m.fury > 0.0)


func _marks() -> void:
	var m := put("hall_25_south", 900.0)
	m.fury = 0.0
	m._after = 0.0
	await go("hall_25_south", 600.0)
	game.building.live[25] = true
	game._mind_power()
	game.traces.strange.clear()
	m.state = Mimic.State.ROAM
	m._goal_in = m.place
	m._goal = 400.0
	m.calm = 0.0
	for i in 200:
		m._step(4.0, Mimic.ROAMS)
		m.x -= 2.0
	var feet := game.traces.strange_in(m.place).size()
	check("it leaves footprints (%d)" % feet, feet > 6)
	check("which it does not follow itself", game.traces.near(m.place, 700.0, 600.0).is_empty() or game.traces.near(m.place, 700.0, 600.0).kind != "foot")
	put("hall_24_north", 300.0)
	await light_floor()
	await picture("lair_feet")
	game.clock.hour += 4.2
	game.traces._tidy()
	check("they fade within hours", game.traces.strange_in(Building.place("hall_25_south")).is_empty())
	game.clock.hour -= 4.2
	game.needs.levels.sanity = 0.65
	var calm := game.wiping.imagined(game.level.scene_file_path).size()
	game.needs.levels.sanity = 0.05
	var seen := 0
	for hour in 12:
		game.clock.hour = hour + 0.5
		seen += 1 if game.wiping.imagined(game.level.scene_file_path).size() > 0 else 0
	check("without sanity there are more than are real (%d of 12 hours)" % seen, calm == 0 and seen > 6)
	game.needs.levels.sanity = 0.65
	game.clock.hour = 12.0
	# Bent over the ground.
	m = put("hall_25_south", 720.0)
	m.facing = -1.0
	m.state = Mimic.State.TRACK
	m._trail_to = {place = m.place, x = 690.0, n = 1}
	m._sniff = 1.4
	m._to_sniff = 1000.0
	for i in 14:
		m._live(0.05)
	await picture("lair_examines")
	check("it bends down to a trail", m._bent > 0.8 and m.state == Mimic.State.TRACK)
	m._sniff = 0.0
	m.state = Mimic.State.ROAM
	for i in 20:
		m._show()
	check("and stands up again", m._bent == 0.0 and m.scale == Vector2.ONE and m.rotation == 0.0)


## A lamp that is not in the game, on the floor ahead.
func light_floor() -> void:
	var lamp := PixelLight.new()
	lamp.kind = PixelLight.Kind.GLOW
	lamp.color = Color(1.0, 0.95, 0.85)
	lamp.energy = 0.3
	lamp.reach = 260.0
	lamp.needs_power = false
	lamp.can_falter = false
	lamp.position = Vector2(game.survivor.world_x + 90.0, 285.0)
	game.level.add_child(lamp)
	await wait(0.4)


## Much brighter than the game shows it, to judge what is drawn.
func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image = image.get_region(Rect2i(200, 300, 880, 350))
		image.adjust_bcs(1.4, 1.0, 1.0)
		image.save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])
