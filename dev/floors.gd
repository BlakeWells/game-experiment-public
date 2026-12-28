extends "res://dev/hunted.gd"
## Development only: walks both floors, checks that every door and corner leads somewhere and back, and
## lets the mimic live there for a while in fast motion. After `--`: the folder for pictures, then
## places, mimic or tour for only that part.


func _ready() -> void:
	var parts := OS.get_cmdline_user_args().slice(1)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.4)
	if parts.is_empty() or "places" in parts:
		_places()
		await _corners()
	if parts.is_empty() or "mimic" in parts:
		_rounds()
		_light()
		_upstairs()
		_watched()
	if parts.is_empty() or "places" in parts:
		_trail()
	if "tour" in parts:
		await _tour()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _places() -> void:
	var b := game.building
	for short: String in Building.WIDTHS:
		var path := Building.place(short)
		var level := game.place_called(path)
		check("%s is as wide as the map says" % short, level.width == Building.WIDTHS[short])
		check("%s says where it is (%s, floor %d)" % [short, level.place_name, level.floor_number], level.place_name != "" and level.floor_number == b.floor_of(path))
		for node in level.get_children():
			if node is WeakWall:
				var other := game.place_called(node.twin_place).get_node(node.twin_name) as WeakWall
				check("  the wall to %s has two sides" % Building.short(node.twin_place), other.twin_place == path)
			elif node is RoomDoor and not node is BalconyDoor:
				var there := game.place_called(node.leads_to)
				check("  %s leads to a spot in %s" % [node.name, Building.short(node.leads_to)], there.has_node(node.arrive_at))
				var way := b.way_to(path, node.leads_to)
				check("  and the map knows it", not way.is_empty() and absf(way[1] - node.position.x - (node.foot if node is InnerStairs else 0.0)) < 4.0)
				if way:
					check("  from the other side too", absf(way[2] - (there.get_node(node.arrive_at) as Node2D).position.x) < 4.0)
		for next: String in [level.left_to, level.right_to]:
			if next:
				check("  its corner to %s leads back" % Building.short(next), game.place_called(next).right_to == path if next == level.left_to else game.place_called(next).left_to == path)
		for node in level.get_children():
			if node is Stash:
				for id: String in node.holds:
					check("  %s is a real thing" % id, Item.ALL.has(id.get_slice(":", 0)))
	check("the map joins every hall of a floor", not b.route(Building.place("hall_24_west"), 10.0, Building.place("hall_24_east"), 500.0).is_empty())
	check("and the floors", not b.route(Mimic.STARTS, 600.0, Building.place("hall_25_west"), 1188.0).is_empty())
	check("the gate keeps it out", b.route(Mimic.HALLWAY, 900.0, Building.place("hall_25_west"), 500.0).is_empty() or not b.is_barred(Mimic.HALLWAY, 900.0, 16.0) or b.route(Mimic.HALLWAY, 900.0, Building.place("hall_25_west"), 500.0)[0] == Building.place("hall_25_east"))
	var near: float = b.carry(Building.place("hall_25_west"), 1188.0, 1.0, Building.place("hall_24_west"), 808.0)[0]
	var far: float = b.carry(Building.place("hall_25_west"), 1188.0, 1.0, Mimic.STARTS, 600.0)[0]
	check("a loud noise at the stairs is faint below (%.2f) and lost on the far side (%.2f)" % [near, far], near > 0.05 and near < 0.5 and far <= 0.0)


## All the way round floor 24 on foot.
func _corners() -> void:
	var s := game.survivor
	game.travel(Building.place("hall_24_west"), "FromStairs")
	await wait(0.8)
	Engine.time_scale = 3.0
	var seen := []
	for side in 4:
		s.sprinting = true
		s.direction = 1.0
		var from := game.level
		var gaps := from.get_children().filter(func(n: Node) -> bool: return n is LowGap)
		if gaps:
			await until(func() -> bool: return s.world_x > gaps[0].middle() - 60.0, 20.0)
			s.sprinting = false
			s.crouching = true
			await until(func() -> bool: return s.world_x > gaps[0].middle() + 60.0, 20.0)
			s.crouching = false
			s.sprinting = true
		await until(func() -> bool: return game.level != from, 20.0)
		seen.append(Building.short(game.level.scene_file_path))
		check("round the corner without stopping (%d, %d pixels a second)" % [s.world_x, s.velocity], s.velocity > 100.0 and s.world_x < 120.0)
	s.direction = -1.0
	s.sprinting = false
	s.crouching = true
	var here := game.level
	await until(func() -> bool: return game.level != here, 20.0)
	seen.append(Building.short(game.level.scene_file_path))
	s.direction = 0.0
	s.crouching = false
	Engine.time_scale = 1.0
	check("round the floor and back: %s" % ", ".join(seen), seen == ["hall_24_north", "hall_24_east", "hall_24_south", "hall_24_west", "hall_24_south"])


## Lives for so many seconds without anyone watching. Returns the places it was in.
func live(seconds: float, each := Callable()) -> Dictionary:
	var m := game.mimic
	var been := {}
	while seconds > 0.0:
		m._live(0.05)
		been[Building.short(m.place)] = been.get(Building.short(m.place), 0.0) + 0.05
		seconds -= 0.05
		if each and each.call():
			break
	return been


func _rounds() -> void:
	var m := game.mimic
	game._show(Mimic.APARTMENT)
	game.survivor.place(800.0)
	m.settle()
	game.clock.hour = 17.0 # it is up, and no meal takes it upstairs
	var been := live(600.0)
	var below := 0.0
	for place: String in been:
		below += been[place] if game.building.floor_of(Building.place(place)) == m.lives_on else 0.0
	check("in ten quiet minutes it walks its whole floor, goes up only for its habits, and leaves the start alone: %s" % been, been.size() >= 4 and not been.has("hallway") and below > 360.0)


func _light() -> void:
	var m := game.mimic
	var b := game.building
	var north := Building.place("hall_24_north")
	var east := Building.place("hall_24_east")
	b.live[24] = true
	(game.place_called(north).get_node("JunctionBox") as JunctionBox).set_on(true) # it starts out empty
	for hall: String in Building.HALLS[24]:
		(game.place_called(Building.place(hall)).get_node("JunctionBox") as JunctionBox).set_on(true)
		_lamps(Building.place(hall), hall == "hall_24_north")
	check("only the north hall is bright now", b.is_bright(north) and not b.is_bright(east))
	m.settle()
	var been := live(400.0)
	check("left alone it keeps out of the light: %s" % been, not been.has("hall_24_north"))
	check("and the plug stays in", b.plugs[north])
	m.settle()
	m.place = east
	m.x = 100.0
	m.hear(north, 1300.0, 1.0, true)
	live(60.0, func() -> bool: return not b.plugs[north])
	check("a noise in there makes it go in and knock the spark plug out", not b.plugs[north] and not b.is_bright(north))
	var box := game.place_called(north).get_node("JunctionBox") as JunctionBox
	check("which lies on the floor there", game.place_called(north).get_children().any(func(n: Node) -> bool: return n is Stash and n.on_floor and n.items.any(func(i: Item) -> bool: return i != null and i.id == "spark_plug")))
	box.set_on(true)
	_lamps(north, false)
	m.hear(north, 900.0, 1.0, true)
	live(40.0)
	check("with the lamps off it leaves the plug alone", b.plugs[north])
	b.live[24] = false


func _lamps(path: String, on: bool) -> void:
	for node in game.place_called(path).get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = on


func _upstairs() -> void:
	var m := game.mimic
	m.settle()
	game._show(Mimic.HALLWAY)
	game.survivor.place(1650.0)
	for i in 60: # half a minute of walking
		m.hear(Mimic.HALLWAY, 600.0, 0.35)
		live(0.5)
	check("walking upstairs does not bother it (%.2f)" % m.unrest, m.unrest < 0.05 and m.state != Mimic.State.GO)
	for i in 60:
		m.hear(Mimic.HALLWAY, 600.0, 1.0)
		live(0.3)
	check("nor does sprinting, two floors away", m._floor == m.lives_on)
	m.place = Building.place("hall_24_west")
	m.x = 700.0
	m.state = Mimic.State.LISTEN
	m.hear(Building.place("hall_25_west"), 600.0, 1.15, true)
	check("boards that are nailed up do", m._floor == 25 and m.state in [Mimic.State.GO, Mimic.State.LURE])
	var took := 0.0
	var west := Building.place("hall_25_west")
	var been := live(200.0, func() -> bool: return m.place == west)
	for t: float in been.values():
		took += t
	check("it comes up the stairs (%d s: %s)" % [took, been], m.place == west)
	live(60.0, func() -> bool: return m.place == Mimic.HALLWAY)
	check("but not past the locked gate", m.place != Mimic.HALLWAY)
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor
	gate.locked = false
	gate.is_open = true
	gate.amount = 1.0
	m.settle()
	m.place = Building.place("hall_24_west") # from the floor below again
	m.x = 700.0
	for i in 100:
		if m._floor == 25 and m.state == Mimic.State.GO:
			break
		m.hear(Mimic.HALLWAY, 600.0, Pistol.LOUD, true)
		live(0.3)
	live(250.0, func() -> bool: return m.place == Mimic.HALLWAY)
	check("with the gate open it reaches the first hall", m.place == Mimic.HALLWAY)
	live(60.0, func() -> bool: return not game.building.plugs[Mimic.HALLWAY])
	check("and first of all it puts the light out", not game.building.plugs[Mimic.HALLWAY] and not game.level.power)
	game._show(Mimic.APARTMENT)
	game.survivor.place(800.0)
	been = live(500.0, func() -> bool: return m._floor == m.lives_on and m.place == Mimic.STARTS)
	check("when it stays quiet it goes home again (%s)" % been, m._floor == m.lives_on)


## One picture of every place, as it looks when somebody comes in.
func _tour() -> void:
	for short: String in Building.WIDTHS:
		if short in ["office_apartment"]:
			continue
		game._show(Building.place(short))
		for node in game.level.get_children():
			if node is PixelLight:
				node.switched_on = true
		game.level.set_power(true)
		for part: float in [0.27, 0.73]:
			game.survivor.place(game.level.width * part)
			await wait(0.35)
			await picture("tour_%s_%d" % [short, part * 100])


## The date on the wall opens the laptop, a mail there tells the number of the safe.
func _trail() -> void:
	var flat := game.place_called(Building.place("apt_2508"))
	var date: String = (flat.get_node("Note1") as Note).text
	var laptop := flat.get_node("Laptop1") as Laptop
	var safe := flat.get_node("Safe1") as Safe
	check("the date under the photo is the password", "14 June" in date and laptop.password == "1406" and laptop.hint != "")
	check("a mail has the number of the safe", "".join(laptop.mails).replace(" ", "").contains(safe.code) and safe.holds.has("spark_plug"))
	var seen := (game.place_called(Building.place("apt_2502")).get_node("Laptop1") as Laptop).camera_places
	for path: String in seen:
		check("  a camera in %s" % Building.short(path), game.place_called(path).get_children().any(func(n: Node) -> bool: return n is WallCamera))
	check("the axe is in its case", (game.place_called(Building.place("hall_25_east")).get_node("InAxeCase") as Stash).holds.has("fire_axe"))


## Whoever watches it too long loses the camera, and it learns.
func _watched() -> void:
	var m := game.mimic
	m.arrive()
	var took := []
	for short: String in ["hall_24_south", "hall_24_north", "hall_24_west"]:
		var path := Building.place(short)
		var camera: WallCamera
		for node in game.place_called(path).get_children():
			if node is WallCamera:
				camera = node
		var time := 0.0
		while not camera.broken and time < 60.0:
			if m.state != Mimic.State.BLIND:
				m.place = path
				m.x = camera.position.x + 150.0
				m.state = Mimic.State.LISTEN
				m._wait = 9.0
			camera.watched.emit(camera, 0.05)
			m._live(0.05)
			time += 0.05
		took.append(snappedf(time, 0.1))
	check("watched too long, it tears the camera down, sooner each time (%s s)" % [took], took[0] < 20.0 and took[1] < took[0] and took[2] < took[1] and m.cameras_found == 3)
	m.leave()
