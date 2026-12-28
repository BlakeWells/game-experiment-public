extends "res://dev/lair.gd"
## Development only: how it gets into and out of vents, the openings on the stairs and below the roof, and that it stays
## inside by day. Give a folder for pictures, and the name of one part to run only that.

## Where, x of the hole, and where that leads.
const HOLES := [["hall_25_south", 1285.0], ["apt_2504", 1190.0], ["stairs_24", 330.0], ["site_west", 1180.0]]


func _ready() -> void:
	seed(4)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.2
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.hour = 12.0
	await wait(0.4)
	game.mimic.set_process(false)
	for number in game.building.live:
		game.building.live[number] = true
	for hall in game.building.plugs:
		game.building.plugs[hall] = true
	var args := OS.get_cmdline_user_args()
	for part in ["looks", "times", "stays", "stairs", "peers", "low"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func picture(file: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func one(called: String) -> Interactable:
	return game.level.get_node(called) as Interactable


func _way(where: String, at: float) -> Array:
	for way: Array in game.building.ways(Building.place(where)):
		if absf(way[1] - at) < 2.0 and Building.is_duct(way[0]):
			return way
	return []


## In and out of each kind of hole, one picture after another.
func _looks() -> void:
	for one: Array in HOLES:
		var there := Building.place(one[0])
		await go(one[0], one[1] - 150.0)
		game.building.hatches[one[0]] = true
		game.level.set_power(true)
		for light in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = true
			light.can_falter = false
		var way := _way(one[0], one[1])
		for out: bool in [false, true]:
			var m := put(one[0], one[1])
			m._apart = 0.0
			m.facing = 1.0
			m._begins_to_squeeze(way, out)
			for i in 8:
				if m._hole.is_empty():
					break
				m._hole.done = (i + 0.5) / 8.0
				m._squeeze(0.0)
				m._apart = 0.0
				m._show()
				await wait(0.05)
				await picture("hole_%s_%s_%d" % [one[0], "out" if out else "in", i])
			m._hole = {}
			m.place = there


func _times() -> void:
	for one: Array in HOLES:
		await go(one[0], one[1] + 260.0)
		var m := put(one[0], one[1] - 30.0)
		var way := _way(one[0], one[1])
		var into: String = way[0]
		m.state = Mimic.State.LURE
		m._lured = true
		m.calm = 0.0
		m.heard_in = into
		m.heard_x = way[2]
		game.building.known_vents[one[0]] = true
		var took := 0.0
		m._begins_to_squeeze(way, false)
		while m.place != into and took < 8.0:
			live(0.1)
			took += 0.1
		check("into the hole in %s in %.1f s" % [one[0], took], took > 3.0 and took < 4.2)
		m.place = Building.place(one[0])
		m.x = one[1]
		m._begins_to_squeeze(way, true)
		took = 0.0
		while m.is_in_hole() and took < 8.0:
			live(0.1)
			took += 0.1
			if m.state == Mimic.State.GRAB:
				break
		check("and out of it in %.1f s" % took, took > 3.0 and took < 4.2 and m.state != Mimic.State.GRAB)
	await go("hall_25_south", 900.0)
	var shot := put("hall_25_south", 1285.0)
	shot._begins_to_squeeze(_way("hall_25_south", 1285.0), false)
	live(2.0)
	shot._drop_all()
	check("hit while it hangs there it falls down", not shot.is_in_hole() and Building.short(shot.place) == "hall_25_south")


## By day it never goes out, by night it does.
func _stays() -> void:
	var b := game.building
	b.chained = false
	b.escape_shut = false
	b.hook_up = true
	b.roof_open = true
	b.ladder_down = true
	for path: String in ["roof", "escape_25", "escape_26"]:
		var m := put("hall_26_north", 900.0)
		b.known_vents.clear()
		game.clock.hour = 12.0
		check("not to %s by day" % path, m._route(m.place, m.x, Building.place(path), 500.0).is_empty())
		game.clock.hour = 1.0
		check("but by night", not m._route(m.place, m.x, Building.place(path), 500.0).is_empty())
	game.clock.hour = 1.0
	var out := put("roof", 1500.0)
	game.clock.hour = 11.0
	live(90.0, func() -> bool: return not Building.is_outside(out.place))
	check("when it gets light it goes back in (%s)" % Building.short(out.place), not Building.is_outside(out.place))


func _stairs() -> void:
	for number in [26, 25, 24, 23]:
		var here := "stairs_%d" % number
		await go(here, Building.VENTS[here][1])
		var vent := one("Vent1") as Vent
		check("%s has an open vent" % here, vent != null and vent.is_off())
		vent.use(game)
		await until(func() -> bool: return Building.is_duct(game.level.scene_file_path), 3.0)
		var duct := Building.short(game.level.scene_file_path)
		check("into %s" % duct, duct == Building.duct_of(here) and absf(game.survivor.world_x - Building.VENTS[here][2]) < 40.0)
		await wait(0.5)
		await picture("stairs_vent_%d" % number)
		var others: Array = []
		for node in game.level.get_children():
			if (node is Vent or node is DuctRiser) and node.name != "Out_" + here:
				others.append(absf(node.position.x - Building.VENTS[here][2]))
		check("with room beside it", others.min() > 88.0)
		(one("Out_" + here) as Vent).use(game)
		await until(func() -> bool: return Building.short(game.level.scene_file_path) == here, 3.0)
		check("and back out", Building.short(game.level.scene_file_path) == here)


## By day it looks out onto the roof round the edge of the door, and whoever stands there does not bring it out.
func _peers() -> void:
	game.building.roof_open = true
	await go("roof", 330.0)
	game.flashlight.on = false
	var m := put("roof_access", 700.0)
	m._go_and_look(m._spot_above(Building.place("roof"), 0.0))
	live(20.0, func() -> bool: return m.state == Mimic.State.SPY)
	check("it stands behind the door (%s, %d)" % [Building.short(m.place), m.x], m.state == Mimic.State.SPY and Building.short(m.place) == "roof_access" and absf(m.x - 758.0) < 12.0)
	live(1.0)
	await wait(3.0)
	check("and looks out", m._looks_out != null and m._looks_out.out >= 1.0)
	await picture("peers")
	m._spy_until = INF
	live(60.0)
	check("for as long as it likes, but it stays in there", m.state == Mimic.State.SPY and Building.short(m.place) == "roof_access")
	m._leave_grille()
	await wait(0.1)
	check("then the door is shut again", m._looks_out == null)
	game.building.roof_open = false
	m._go_and_look(m._spot_above(Building.place("roof"), 0.0))
	live(20.0, func() -> bool: return m.state == Mimic.State.SPY)
	live(1.0)
	check("locked, it only listens there", m.state == Mimic.State.SPY and m._looks_out == null)


## In a duct it never stands up, whatever it does and however hurt it is.
func _low() -> void:
	await go("duct_24", 300.0)
	var m := game.mimic
	m.settle()
	m.place = Building.place("duct_24")
	m.x = 386.0
	m.turned = 0.0
	m.ruse = "stroll"
	m._turn(0.1)
	var upright := []
	for hurt: float in [0.0, 0.9]:
		m.wounds = m.wounds_bears * hurt
		for state: Mimic.State in Mimic.State.values():
			if state == Mimic.State.AWAY:
				continue
			m.state = state
			m._sniff = 1.0
			m._bent = 1.0 if state == Mimic.State.TRACK else 0.0
			for clip: String in Mimic.CLIPS:
				m._play(clip)
				m._show()
				if not Mimic.FITS_LOW.any(func(low: String) -> bool: return m.frame >= Mimic.CLIPS[low][0] and m.frame < Mimic.CLIPS[low][0] + Mimic.CLIPS[low][1]):
					upright.append([Mimic.State.keys()[state], clip])
	check("in a duct it never stands up %s" % [upright.slice(0, 5)], upright.is_empty() and m.turned == 1.0 and not m._guise.visible)
	m.state = Mimic.State.ROAM
	m._bent = 0.0
	m._play("walk")
	m._show()
	await wait(0.3)
	await picture("low_hurt")
	m.wounds = 0.0
