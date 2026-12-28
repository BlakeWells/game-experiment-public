extends "res://dev/flats.gd"
## Development only: floor 20 is shut off. Nobody gets from 21 to 20 on any way but through the furniture on the stairs, which
## takes 20 hours of work. Every vent on 20 is welded, and the elevator never goes there. And between 23 and 22 there is a smaller heap on the stairs,
## and no fire escape. After `--`: the folder for pictures.


func begin(who: Dictionary) -> void:
	if game:
		game.queue_free()
		await wait(0.2)
	Careers.next = who
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	game.mimic.set_process(false)
	await wait(0.4)


func here() -> String:
	return Building.short(game.level.scene_file_path)


func _ready() -> void:
	SaveGame.file = "user://seal20_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	get_window().unfocusable = true
	await begin({chosen = "office", seed = 77})
	game.clock.running = false
	game.inventory.take([Item.new("flashlight")], 0)
	_shut()
	await _lift()
	await _heap()
	await _outside()
	await _open()
	await _barricade()
	await _others()
	print("DONE")
	get_tree().quit()


func go(room: String, x: float) -> void:
	game._enter(Building.place(room), "Wall")
	game.survivor.let_go()
	game.survivor.place(x)
	await wait(0.5)


## Everywhere one gets from a place with every door open and a rope in every shaft, but not through what is shut for good.
func reached(from: String, by_tin := false) -> Dictionary:
	var walls := game.building
	var seen := {Building.place(from): true}
	var edge := [Building.place(from)]
	while edge:
		var here: String = edge.pop_back()
		var next := walls.ways(here).filter(func(way: Array) -> bool:
			var both := [Building.short(here), Building.short(way[0])]
			if way[3] == Building.Way.RISER and not by_tin and "duct_20_east" in both:
				return false
			return not (walls.post_shut and "stairs_20" in both and "stairs_21" in both) and not (walls.post_shut and Building.is_shaft(here, way[0]))).map(func(way: Array) -> String: return way[0])
		if Building.BELOW.has(Building.short(here)):
			next.append(Building.place(Building.BELOW[Building.short(here)]))
		for one: String in next:
			if not seen.has(one):
				seen[one] = true
				edge.append(one)
	return seen


## With the flashlight on, or there is nothing to see.
func shot(file: String) -> void:
	game.flashlight.on = true
	game.survivor.facing = -1.0 if "from_20" in file or "from_22" in file else 1.0
	game.level.gloom = 1.0 # to see how it is drawn
	await wait(0.3)
	await picture(file)


func _shut() -> void:
	var walls := game.building
	var up := reached(Flats.HOME)
	check("with everything else open home leads to nothing on 20 (%s)" % [up.keys().filter(func(one: String) -> bool: return walls.floor_of(one) == 20)], not up.keys().any(func(one: String) -> bool: return walls.floor_of(one) == 20))
	check("but down to 21 and up to the roof", up.has(Building.place("roof")) and up.has(Building.place("hall_21_south")))
	check("the police get round on 20, up to the heap", reached("checkpoint_20").has(Building.place("stairs_20")) and not reached("checkpoint_20").has(Building.place("stairs_21")))
	_welded()
	check("people do not", Walking.find(game, Building.place("hall_21_south"), 400.0, Building.place("hall_20_south"), 400.0, [Walking.LIFT]).is_empty())


func _welded() -> void:
	var walls := game.building
	var on_20 := Building.VENTS.keys().filter(func(room: String) -> bool: return walls.floor_of(Building.place(room)) == 20)
	var loose := on_20.filter(func(room: String) -> bool:
		var vents := game.place_called(Building.place(room)).get_children().filter(func(node: Node) -> bool: return node is Vent)
		return vents.is_empty() or vents.any(func(vent: Vent) -> bool: return vent.is_off() or vent._kind() != "blocked"))
	check("all %d vents on 20 are welded, also in the places themselves %s" % [on_20.size(), loose], on_20.size() >= 11 and loose.is_empty())
	check("no hole in a ceiling there", not Building.RISERS.any(func(riser: Array) -> bool: return not Building.is_duct(riser[0]) and walls.floor_of(Building.place(riser[0])) == 20))
	check("their doors are what they were", not on_20.any(func(room: String) -> bool: return Building.is_metal(room) and not Building.METAL.has(room)))
	var way := func() -> bool: return not walls.route(Building.place("hall_21_south"), 400.0, Building.place("hall_20_south"), 400.0).is_empty()
	check("the Mimic gets into the tin of 20", not walls.route(Building.place("hall_21_south"), 400.0, Building.place("duct_20_east"), 300.0).is_empty())
	check("but not out of it", not way.call())
	walls.vents_open["mailroom_20"] = true
	var knew: Dictionary = walls.known_vents.duplicate()
	walls.known_vents["mailroom_20"] = true
	check("before it has torn a grille off", way.call())
	walls.vents_open.erase("mailroom_20")
	walls.known_vents = knew


func _lift() -> void:
	var stops := {}
	for hall: String in ["hall_21_north", "hall_20_north"]:
		await go(hall, 300.0)
		var lift := game.level.get_children().filter(func(node: Node) -> bool: return node is Lift)[0] as Lift
		stops[hall] = lift._stops()
		check("%s: pressing the button does no harm (%s)" % [hall, lift.prompt()], lift._goes_to() > 0)
		lift.use(game)
	await go("hall_20_south", 560.0)
	await shot("welded_hall")
	await go("duct_20_south", 580.0)
	await shot("welded_from_inside")
	check("the elevator has no stop on 20 (%s)" % [stops], not 20 in stops.hall_21_north and stops.hall_20_north.is_empty())


func _heap() -> void:
	await go("stairs_21", 560.0)
	var heap := game.level.get_node("StairHeap") as StairHeap
	await shot("heap_from_21")
	check("it says how much work it is (%s)" % heap.seen_as(), "10 hours" in heap.seen_as())
	game.survivor.place(620.0)
	key(KEY_D, true)
	await wait(1.2)
	check("nobody walks past it (%.0f)" % game.survivor.world_x, here() == "stairs_21" and game.survivor.world_x < 680.0)
	key(KEY_D, false)
	await wait(0.3)
	var before := game.traces.now()
	var rest: float = game.needs.levels.rest
	await heap.use(game)
	check("two hours of work take two hours and make tired, and the officers go on below (%.1f h, %.1f done, rest %.2f to %.2f)" % [game.traces.now() - before, game.building.post_work, rest, game.needs.levels.rest], game.building.post_work > 1.99 and game.building.post_work < 8.01 and absf(game.traces.now() - before - 2.0) < 0.05 and game.needs.levels.rest < rest)
	game.building.post_work = 0.0
	game.building.clear_post(5.0)
	await wait(0.2)
	await shot("heap_half")
	await go("stairs_20", 420.0)
	check("the other side is the same heap (%s)" % (game.level.get_node("StairHeap") as StairHeap).seen_as(), "5 hours" in (game.level.get_node("StairHeap") as StairHeap).seen_as())
	await shot("heap_from_20_half")
	game.building.post_work = 0.0
	await wait(0.2)
	await shot("heap_from_20")


func _outside() -> void:
	await go("escape_21", 560.0)
	check("the fire escape ends there", game.level.right_to == "" and not game.level.has_node("FromRight") and not ResourceLoader.exists("res://scenes/escape_20.tscn"))
	await shot("escape_21")
	for shaft: Array in [["duct_21_east", 270.0], ["duct_20_east", 340.0]]:
		await go(shaft[0], shaft[1])
		var riser := game.level.get_node("Riser") as DuctRiser
		game.building.duct_ropes["duct_20_east"] = true
		check("%s: bars (%s)" % [shaft[0], riser.prompt()], riser.narrow and riser.prompt() in ["Look up", "Look down"])
		game.building.duct_ropes.clear()
		await shot("bars_" + shaft[0])
	for door: String in ["apt_2101", "apt_2103", "apt_2106"]:
		check("no rope from the balcony of %s" % door, not Building.BELOW.has(door))


func _open() -> void:
	var kept := SaveGame.collect(game)
	check("a save knows it", kept.post_shut == true and kept.post_work == game.building.post_work)
	await go("stairs_21", 560.0)
	for man in 3:
		game.building.clear_post(10.0 / 3.0 + 0.01)
	await wait(0.6)
	check("three people need 4 hours, then the way is free", not game.building.post_shut and (game.level.get_node("StairHeap") as StairHeap).is_open and not Walking.find(game, Building.place("hall_21_south"), 400.0, Building.place("hall_20_south"), 400.0).is_empty())
	await _still_no_lift()
	await go("stairs_21", 560.0)
	game.survivor.place(620.0)
	key(KEY_D, true)
	check("and one walks down", await until(func() -> bool: return here() == "stairs_20", 8.0))
	key(KEY_D, false)
	await wait(0.8)
	await shot("heap_gone")


## With the stairs clear, the elevator repaired and power everywhere.
func _still_no_lift() -> void:
	var walls := game.building
	var on_21 := Building.place("hall_21_north")
	var on_20 := Building.place("hall_20_north")
	walls.lift_work = Building.LIFT_TAKES
	await go("hall_21_north", 300.0)
	var lift := game.level.get_children().filter(func(node: Node) -> bool: return node is Lift)[0] as Lift
	check("the elevator still has no stop on 20 (%s)" % [lift._stops()], not 20 in lift._stops())
	var way := Walking.find(game, on_21, 400.0, on_20, 400.0, [Walking.LIFT])
	check("people walk down the stairs", way.any(func(leg: Array) -> bool: return leg[0] == Building.place("stairs_20")))
	walls.lift_work = 0.0
	game.squad.hangs_shaft_rope(true, 20)
	check("the soldiers' rope ends on 21 (%d)" % walls.shaft_low, walls.shaft_low == 21 and not lift._has_rope_below())
	walls.shaft_rope = false
	for i in Escort.WAY.size() - 1: # every leg of the way up joins the next one
		var leg: Array = Escort.WAY[i]
		var to: String = Building.place(Escort.WAY[i + 1][0])
		if leg[2] in ["corner", "stairs"]:
			check("escort: %s to %s" % [leg[0], Escort.WAY[i + 1][0]], walls.ways(Building.place(leg[0])).any(func(one: Array) -> bool: return one[0] == to and absf(one[1] - leg[1]) < 1.0))


func _feet(from: String, to: String) -> bool:
	return not Walking.find(game, Building.place(from), 800.0 if "hall" in from else 440.0, Building.place(to), 800.0 if "hall" in to else 440.0).is_empty()


func _barricade() -> void:
	var walls := game.building
	check("nobody walks from 23 to 22", not _feet("hall_23_south", "stairs_22") and not _feet("stairs_22", "hall_23_south"))
	check("but from 22 to 21", _feet("stairs_22", "hall_21_south"))
	var fire := func(a: String, b: String) -> bool: return walls.ways(Building.place(a)).any(func(way: Array) -> bool: return way[0] == Building.place(b))
	check("the fire escape joins 24 and 23, and 22 and 21, not 23 and 22", fire.call("escape_24", "escape_23") and fire.call("escape_23", "escape_24") and fire.call("escape_22", "escape_21") and fire.call("escape_21", "escape_22") and not fire.call("escape_23", "escape_22") and not fire.call("escape_22", "escape_23"))
	for floor_now: int in [23, 22]:
		await go("escape_%d" % floor_now, 380.0)
		var there := game.level
		check("and so do its pictures on %d (%s, %s)" % [floor_now, there.left_to, there.right_to], (there.right_to == "") == (floor_now == 23) and (there.left_to == "") == (floor_now == 22))
		await shot("escape_%d" % floor_now)
	await go("stairs_22", 330.0)
	await shot("small_from_22")
	await go("stairs_23", 560.0)
	var heap := game.level.get_node("StairHeap") as StairHeap
	await shot("small_from_23")
	check("a small heap (%s)" % heap.seen_as(), "8 hours" in heap.seen_as() or "7 hours" in heap.seen_as())
	game.survivor.place(620.0)
	key(KEY_D, true)
	await wait(1.2)
	key(KEY_D, false)
	check("nobody walks past it (%.0f)" % game.survivor.world_x, here() == "stairs_23" and game.survivor.world_x < 680.0)
	await wait(0.3)
	game.needs.levels.rest = 1.0
	await heap.use(game)
	check("two hours of work count (%.1f)" % walls.barricade_work, walls.barricade_work >= 2.0 and walls.barricade_shut)
	var kept := SaveGame.collect(game)
	check("a save knows it", kept.barricade_shut and kept.barricade_work == walls.barricade_work)
	walls.clear_barricade(6.0)
	await wait(0.6)
	check("after eight the way is free (%s %s, %s %s %s)" % [walls.barricade_work, heap.is_open, _feet("stairs_23", "stairs_22"), _feet("hall_23_south", "stairs_23"), _feet("stairs_22", "hall_21_south")], not walls.barricade_shut and heap.is_open and _feet("hall_23_south", "hall_21_south"))
	game.survivor.place(620.0)
	key(KEY_D, true)
	check("and one walks down", await until(func() -> bool: return here() == "stairs_22", 8.0))
	key(KEY_D, false)
	await wait(0.5)


## Residents who live near it take it apart by themselves.
func _others() -> void:
	await begin({chosen = "office", seed = 78})
	var walls := game.building
	var clears := Deeds.of("clear_way")
	var near := game.alife.bands.filter(func(band: Band) -> bool: return band.living and not band.living is Duty and band.home and walls.floor_of(Building.place(band.home)) in [21, 22, 23, 24])
	var able := 0
	for band: Band in near:
		var one := band.leader() as Civilian
		var job := clears.plan(band.living, one) if one else {}
		if job:
			able += 1
			clears.at_once(band.living, one, job)
			check("%s on %d works on its own side, and not again at once (%s)" % [one.called, walls.floor_of(Building.place(band.home)), Building.short(job.place)], job.place == Building.place("stairs_23" if walls.floor_of(Building.place(band.home)) > 22 else "stairs_22") and clears.plan(band.living, one).is_empty())
	check("residents near it can do it (%d of %d, %.0f hours done)" % [able, near.size(), walls.barricade_work], near.is_empty() or able > 0 and walls.barricade_work == able * DeedsOfHome.ClearWay.AT_ONCE)
	var hours := 0.0
	while walls.barricade_shut and hours < 24.0 * 8.0:
		game.clock.advance(1.0)
		game.alife.pass_hours(1.0)
		hours += 1.0
	check("nobody helps them, and it is gone after %.1f days (%.1f hours of work)" % [hours / 24.0, walls.barricade_work], not walls.barricade_shut)
