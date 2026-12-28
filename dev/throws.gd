extends Node
## Development only: throws things with real key presses and a real mouse button, and checks where they land
## and who hears them. After `--`: the folder for pictures.
var game: Game
var bad := 0
var heard: Array = []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(what: Callable, seconds := 3.0) -> bool:
	while seconds > 0.0:
		if what.call():
			return true
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return false


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func press(k: Key) -> void:
	await key(k, true)
	await key(k, false)


## Points at a place along the room.
func point(x: float) -> void:
	var e := InputEventMouseMotion.new()
	e.position = game.screen.to_screen(Vector2(x, 260.0))
	Input.parse_input_event(e)
	await get_tree().process_frame


func button(down: bool, which := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = game._mouse
	Input.parse_input_event(e)
	await get_tree().process_frame


func aim(x: float, seconds := 0.7) -> void:
	await point(x)
	await button(true)
	while seconds > 0.0:
		await point(x) # the camera may still be moving
		seconds -= get_process_delta_time()


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


## What lay about before does not count.
var _lay := []


func lies_at() -> float:
	for heap: Stash in get_tree().get_nodes_in_group("heaps"):
		if not heap in _lay and heap.items.any(func(item: Item) -> bool: return item != null) and game.level.is_ancestor_of(heap):
			return heap.global_position.x
	return INF


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.noise.connect(func(at: Vector2, loudness: float) -> void: heard.append([at, loudness]))
	await wait(0.5)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	game.level.set_power(true)
	await _throwing()
	await _things()
	await _in_hand()
	await _mimic()
	await _door()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _throwing() -> void:
	var s := game.survivor
	var t := game.throwing
	var pockets := game.inventory.pockets
	var can := Item.new("beans")
	_lay = get_tree().get_nodes_in_group("heaps")
	pockets[1] = can
	s.place(700.0)
	await wait(0.4)
	var hour := game.clock.hour
	await press(KEY_2)
	check("2 holds the second pocket ready, and the clock stays", t.item == can and pockets[1] == can and absf(game.clock.hour - hour) < 0.1)
	await wait(0.4)
	await picture("throw_pockets")
	await press(KEY_2)
	check("again puts it away", t.item == null)
	pockets[3] = null # not the own card
	await press(KEY_4)
	check("an empty pocket holds nothing", t.item == null)
	await press(KEY_2)
	await point(900.0)
	await button(true)
	await button(false)
	await wait(0.6)
	check("a short click throws nothing", pockets[1] == can and t.item == can)
	game._goal = null
	s.place(700.0)
	await aim(900.0)
	check("holding the button aims", t.is_aiming() and absf(t._landing.x - 900.0) < 4.0)
	await picture("throw_aim")
	await button(true, MOUSE_BUTTON_RIGHT)
	await button(false, MOUSE_BUTTON_RIGHT)
	await button(false)
	await wait(0.6)
	check("right click cancels", pockets[1] == can and not t.is_aiming())
	await aim(560.0)
	check("the survivor turns to where it goes (%d, side %d, %s)" % [s.world_x, s.look_side(), Survivor.State.keys()[s.state]], s.look_side() == -1.0 and absf(s.world_x - 700.0) < 20.0)
	await button(false)
	check("it leaves the pocket", await until(func() -> bool: return pockets[1] == null))
	await wait(0.2)
	await picture("throw_flies")
	check("and lands where it was aimed (%d)" % lies_at(), await until(func() -> bool: return absf(lies_at() - 560.0) < 16.0))
	check("with one noise there (%s)" % [heard], heard.size() == 1 and absf(heard[0][0].x - 560.0) < 8.0 and is_equal_approx(heard[0][1], 0.9))
	check("facing that way afterwards", await until(func() -> bool: return s.is_free()) and s.facing == -1.0)
	await picture("throw_lies")
	s.place(560.0)
	await wait(0.1)
	var heap: Stash = Stash.heap_at(game.level, 560.0)
	heap.use(game)
	check("it can be picked up again", can in pockets)

	pockets[1] = Item.new("bottle")
	heard.clear()
	s.place(700.0)
	await press(KEY_2)
	await aim(850.0)
	await button(false)
	await until(func() -> bool: return not heard.is_empty())
	await wait(0.1)
	await picture("throw_broken")
	check("a bottle breaks, loudly", heard.size() == 1 and is_equal_approx(heard[0][1], 0.975) and lies_at() == INF and game.level.get_children().any(func(n: Node) -> bool: return n is Shards))
	check("not further than an arm can throw (%.6f)" % absf(t._reachable(5000.0).x - s.world_x), absf(t._reachable(5000.0).x - s.world_x) < Throwing.FARTHEST + 0.01 and t._reachable(-5000.0).x >= game.level.walk_from)
	var highest := INF
	for i in 21:
		highest = minf(highest, Throwing.along(t._hand(), Vector2(1100, 322), Throwing.rise(t._hand(), Vector2(1100, 322), game.level.ceiling), i / 20.0).y)
	check("and under the ceiling", highest > game.level.ceiling)

	pockets[1] = Item.new("cloth")
	await press(KEY_2)
	await aim(800.0)
	await key(KEY_D, true)
	await button(false)
	await key(KEY_D, false)
	await until(func() -> bool: return pockets[1] == null)
	await wait(1.0)
	check("cloth hardly makes a sound", heard.size() == 2 and heard[1][1] == 0.15)
	Stash.heap_at(game.level, 800.0).items.fill(null)

	pockets[1] = Item.new("lighter")
	await press(KEY_2)
	await aim(850.0)
	s.seize(720.0)
	check("nothing is thrown while something holds on", s.is_acting())
	game.mimic.state = Mimic.State.GRAB
	game.throwing.update(0.0)
	game.mimic.leave() # before it does any harm
	await button(false)
	s.let_go()
	await wait(0.5)
	check("and it is still there", pockets[1] != null and not t.is_aiming())
	pockets[1] = null


## Throws whatever is in the second pocket and waits for it to land.
func _toss(x: float) -> void:
	await press(KEY_2)
	await aim(x)
	await button(false)
	heard.clear()
	await until(func() -> bool: return not heard.is_empty())
	await until(func() -> bool: return game.survivor.is_free())


func _things() -> void:
	var s := game.survivor
	var pockets := game.inventory.pockets
	var bag := game.bag_screen
	s.place(700.0)
	var light := Item.new("flashlight")
	pockets[1] = light
	var before := light.charge
	await _toss(850.0)
	check("a flashlight loses some charge", absf(before - light.charge - 0.1) < 0.001)
	var phone: Item = pockets[2]
	pockets[2] = null
	pockets[1] = phone
	await _toss(856.0)
	var heap := Stash.heap_at(game.level, 850.0)
	check("the phone joins the heap it lands on", light in heap.items and phone in heap.items and not bag.buttons().has("Phone"))
	heap.use(game)
	check("and still works afterwards", game.inventory.has("phone") and bag.buttons().has("Phone") and phone.opened.is_empty())
	pockets[1] = null
	var slat := Item.new("slat")
	game.inventory.hands[0] = slat
	bag.open(null, false)
	await wait(0.2)
	var spot: Array = bag.spots().filter(func(one: Array) -> bool: return one[0][one[1]] == slat)[0]
	for choice: Array in bag._choices(spot):
		if choice[0] == "Throw":
			choice[1].call()
	check("the wheel readies what is in a hand", game.throwing.item == slat and not bag.visible)
	await aim(860.0)
	await button(false)
	await until(func() -> bool: return game.inventory.hands[0] == null)
	check("and it can be thrown", game.inventory.hands[0] == null)
	await wait(1.2)
	Stash.heap_at(game.level, 860.0).items.fill(null)


## In both directions, ahead and behind: the body faces the throw before the arm moves, the thing is in the
## hand until it flies, and it flies along the arc that was shown.
func _in_hand() -> void:
	var s := game.survivor
	var t := game.throwing
	for way: Vector2 in [Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
		s.place(700.0)
		s.facing = way.x
		var can := Item.new("beans")
		game.inventory.pockets[1] = can
		await press(KEY_2)
		await aim(700.0 + way.y * 180.0, 0.3)
		await button(false)
		await until(func() -> bool: return s.is_winding_up())
		var faced := s.look_side() == way.y
		var from := t._hand()
		var to := t._end()
		var high := Throwing.rise(from, to, game.level.ceiling)
		var last := Vector2.INF
		var held := true
		var off := 0.0
		var flown := 0
		for i in 400:
			await get_tree().process_frame
			var flying := game.level.get_children().filter(func(n: Node) -> bool: return n is Thrown)
			if flying:
				flown += 1
				var at: Vector2 = flying[0].position
				var part := inverse_lerp(from.x, to.x, at.x)
				var nearest := INF
				for aside: float in [-1.0, -0.5, 0.0, 0.5, 1.0]: # it is drawn on whole pixels, and the arc is steep
					nearest = minf(nearest, absf(at.y - Throwing.along(from, to, high, part + aside / (to.x - from.x)).y))
				off = maxf(off, nearest)
			elif flown:
				break
			elif t._held.visible:
				last = t._held.position
				held = held and last.distance_to(s.throwing_hand()) < 1.5 and s.look_side() == way.y
		check("facing %d, throwing %d: turned first, held, let go %.1f from the hand, %.1f off the arc" % [way.x, way.y, last.distance_to(from), off], faced and held and last.distance_to(from) < 2.0 and flown > 1 and off < 2.0)
		await until(func() -> bool: return s.is_free())
		for heap: Stash in get_tree().get_nodes_in_group("heaps"):
			heap.items.fill(null)
			heap.changed()


## It goes to where the can came down, not to whoever threw it.
func _mimic() -> void:
	var m := game.mimic
	var s := game.survivor
	game.building.plugs[Mimic.HALLWAY] = false # else it goes and puts the lamps out first
	game.level.set_power(false)
	s.place(700.0)
	game.inventory.pockets[1] = Item.new("beans")
	m.arrive()
	m.x = 1000.0
	m.facing = -1.0
	m._wait = 60.0
	m._to_sniff = 1000.0 # this is about its ears
	await press(KEY_2)
	await aim(1110.0)
	check("throwing goes over its head, unheard so far", m.sure == 0.0)
	await button(false)
	await until(func() -> bool: return m.sure > 0.0)
	check("it hears the can at %d (it landed at 1110)" % m.heard_x, absf(m.heard_x - 1110.0) < 40.0)
	var nearest := INF
	var left := 9.0
	while m._search <= 0.0 and left > 0.0: # it starts searching on arrival
		await get_tree().process_frame
		left -= get_process_delta_time()
		nearest = minf(nearest, absf(m.x - s.world_x))
	await picture("throw_mimic")
	check("and searches there, not near the survivor (%d, never closer than %d)" % [m.x, nearest], m._search > 0.0 and absf(m.x - 1110.0) < 70.0 and nearest > 280.0)


func _door() -> void:
	game.mimic.leave()
	game.travel(Mimic.APARTMENT, "StartHere")
	await wait(1.0)
	var doors := get_tree().get_nodes_in_group("side_doors").filter(func(one: SideDoor) -> bool: return game.level.is_ancestor_of(one) and one.is_blocking())
	check("there is a closed door to try", not doors.is_empty())
	for door: SideDoor in doors:
		game.survivor.place(door.middle() - 150.0)
		check("a closed door stops it", game.throwing._reachable(door.middle() + 100.0).x < door.middle())
