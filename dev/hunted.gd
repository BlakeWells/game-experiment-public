extends Node
## Development only: lets the mimic hear, search, break in, grab and lose interest, and checks each.
## After `--`: the folder for pictures, then 1 or 2 for only half of it.
var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits until something is so, or too long. Returns whether it was.
func until(what: Callable, seconds: float) -> bool:
	while seconds > 0.0:
		if what.call():
			return true
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return false


func press(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


## Puts both somewhere in the hallway, with the mimic calm.
func set_up(survivor_x: float, mimic_x: float, side := 1.0) -> void:
	var m := game.mimic
	game.survivor.let_go()
	game.survivor.place(survivor_x)
	m.arrive()
	m.turned = 1.0 # past the moment in which it stands still and turns
	m.x = mimic_x
	m.facing = side
	m._wait = 60.0
	m._search = 0.0
	m.sounds.clear()
	m.met = 1 # dev/senses is about the first time, and about its nose
	m._met_rests = 60.0
	m._chase = 0.0
	m._to_sniff = 1000.0
	m.temper = m.temper.duplicate()
	m.temper.observes = 0.0 # dev/watches is about that


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.5)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	game.level.set_power(true)
	for node in game.level.get_children(): # its fear of light is for dev/floors
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = false
	if not "2" in OS.get_cmdline_user_args():
		await _hearing()
		await _breath()
		await _grabbing()
	if not "1" in OS.get_cmdline_user_args():
		if game.level.scene_file_path != Mimic.APARTMENT:
			game.travel(Mimic.APARTMENT, "StartHere")
			await wait(1.0)
		await _breaking_in()
		await _giving_up()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _hearing() -> void:
	var m := game.mimic
	var s := game.survivor
	set_up(500.0, 900.0)
	await wait(1.3)
	await picture("mimic_listens")
	check("nothing heard, nothing known", m.sure == 0.0 and m.state == Mimic.State.LISTEN)
	s.crouching = true
	s.direction = -1.0
	await wait(1.2)
	check("sneaking at 400 pixels goes unheard", m.sure == 0.0)
	s.crouching = false
	s.direction = 0.0
	await wait(0.6)
	set_up(700.0, 900.0)
	s.direction = -1.0
	await wait(1.2)
	s.direction = 0.0
	check("walking at 200 pixels makes it come and look (%s)" % Mimic.State.keys()[m.state], m.sure > 0.0 and m.state == Mimic.State.LURE and m.nosy.is_on())
	await wait(0.8)
	await picture("mimic_comes")
	check("its idea of the place is close, not exact (%d for %d)" % [m.heard_x, s.world_x], absf(m.heard_x - s.world_x) < 120.0 and m.heard_x != s.world_x)
	set_up(1000.0, 1350.0)
	s.sprinting = true
	s.direction = -1.0
	await wait(1.5)
	var ran := m.nosy.is_on() and m.state == Mimic.State.LURE
	s.direction = 0.0
	s.sprinting = false
	check("a sprint at 350 pixels brings it nearer, but it does not hunt for that (%.2f roused, %s)" % [m.roused, m.sounds.map(func(a: Array) -> String: return "%d: %.2f" % [a[1], a[2]])], ran)
	await until(func() -> bool: return m.gap() < 170.0, 3.0)
	await picture("mimic_runs")
	set_up(300.0, 1000.0)
	game.noise.emit(Vector2(1300, 300), 1.0)
	await wait(0.3)
	check("an alarm elsewhere draws it away from the survivor", m.facing > 0.0 and absf(m.heard_x - 1300.0) < 60.0)


## Standing dead still without a breath: it walks right past.
func _breath() -> void:
	var m := game.mimic
	var s := game.survivor
	set_up(700.0, 820.0, -1.0)
	s.breath = 1.0
	s.wants_to_hold = true
	await wait(0.5)
	m.state = Mimic.State.ROAM
	m._goal = 560.0
	m._goal_in = Mimic.HALLWAY
	await until(func() -> bool: return m.x < 712.0, 6.0)
	await picture("mimic_passes")
	var past := await until(func() -> bool: return m.x < 666.0, 4.0)
	check("holding still and breathless, it walks past", past and m.state == Mimic.State.ROAM)
	s.wants_to_hold = false
	check("breathing out next to it is heard", await until(func() -> bool: return m.sure > 0.0, 1.5))


func _grabbing() -> void:
	var m := game.mimic
	var s := game.survivor
	game.inventory.pockets[1] = Item.new("bottle")
	set_up(700.0, 748.0, -1.0)
	s.breath = 1.0
	check("breathing within reach gets the survivor grabbed", await until(func() -> bool: return game.is_seized(), 6.0))
	await wait(0.7)
	await picture("mimic_grabs")
	check("the way out is shown", game.label.visible)
	await press(KEY_E)
	await wait(0.1)
	check("a bottle gets it off, and costs the bottle and two wounds", m.state == Mimic.State.HURT and not game.inventory.has("bottle") and game.body.injuries.size() == 2 and s.is_free())
	check("then it comes after the survivor", await until(func() -> bool: return m.state == Mimic.State.HUNT, 5.0))
	for id: String in game.ESCAPES.map(func(way: Array) -> String: return way[0]):
		while game.inventory.at_hand(id):
			game.inventory.lose(id)
	check("with nothing at hand it gets the survivor again", await until(func() -> bool: return game.is_seized(), 8.0))
	await press(KEY_E)
	check("and there is no way out", game.is_seized() and not game.label.visible)
	await until(func() -> bool: return game.level.scene_file_path == Mimic.APARTMENT, 8.0)
	await until(func() -> bool: return not game._travelling, 4.0)
	check("afterwards it starts again at home, and the mimic is gone", game.level.scene_file_path == Mimic.APARTMENT and m.state == Mimic.State.AWAY and s.is_free())


func _breaking_in() -> void:
	var m := game.mimic
	var s := game.survivor
	s.place(1560.0)
	m.arrive()
	m.x = 330.0
	for what: String in Mimic.ABILITIES: # one that has learned to break doors: every blow does something
		m.abilities[what] = 1
	game.noise.emit(Vector2(1600, 300), 1.0)
	check("a noise at home brings it to the front door, where it listens", await until(func() -> bool: return m.nosy.is_on() and m.place == Mimic.HALLWAY and m.state in [Mimic.State.LISTEN, Mimic.State.SEARCH], 8.0))
	check("another one makes it bang on that", await until(func() -> bool:
		if m.nosy.is_on() and m.state in [Mimic.State.LISTEN, Mimic.State.SEARCH]:
			game.noise.emit(Vector2(1600, 300), 1.0)
		return m.state == Mimic.State.BANG, 6.0))
	s.wants_to_hold = true
	var gave_up := await until(func() -> bool: return m.state != Mimic.State.BANG, 16.0)
	check("quiet makes it give up on the door, which holds (%d left)" % m.front_door, gave_up and m.front_door > 0)
	check("the door shows it", (game.level.get_node("FrontDoor") as Sprite2D).texture.resource_path.contains("cracked"))
	await picture("mimic_door")
	s.wants_to_hold = false
	m.x = 300.0
	s.place(1200.0)
	for i in 12:
		if m.front_door == 0:
			break
		game.noise.emit(Vector2(1600, 300), 1.0)
		await wait(1.0)
	check("noise keeps it going until the door breaks", m.front_door == 0)
	check("then it is inside", await until(func() -> bool: return m.is_here(), 6.0))
	m.abilities.clear()
	await until(func() -> bool: return m.gap() < 200.0, 4.0)
	await picture("mimic_inside")


## Out of breath: in a closet it is heard from less far than out in the open.
func _gasping(closet: Closet) -> void:
	var m := game.mimic
	var s := game.survivor
	var heard_at := func(far: float) -> bool:
		var x := s.world_x
		m.state = Mimic.State.LISTEN
		m._wait = 60.0
		m.x = x + far
		m.facing = 1.0
		m.sure = 0.0
		m.roused = 0.0
		s.wants_to_hold = true
		s.breath = 0.0
		s.winded = true
		var heard := await until(func() -> bool: return m.sure > 0.0, 0.5)
		s.wants_to_hold = false
		return heard
	s.place(closet.position.x)
	game.knows_breath = false
	check("gasping in the open is heard from 120 pixels", await heard_at.call(120.0))
	check("and the survivor learns from it", game.knows_breath and "Too early" in game.thought.text)
	m.x = 1640.0
	game.hide_in(closet)
	await until(func() -> bool: return s.is_hidden(), 4.0)
	check("in a closet not from 120", not await heard_at.call(120.0))
	check("but from 80", await heard_at.call(80.0))
	m.x = 1640.0
	m._listen(60.0)
	m.roused = 0.0
	m.sure = 0.0
	s.breath = 1.0
	s.winded = false
	s.come_out()
	await until(func() -> bool: return s.is_free(), 4.0)
	game._closet = null


## Hearing nothing at a hiding place it tries elsewhere first, unless it saw the survivor go in.
func _walking_off(closet: Closet) -> void:
	var m := game.mimic
	var s := game.survivor
	m.heard_x = closet.position.x
	m._saw_in = false
	m._begin_search()
	var away: Array[float] = []
	for i in Mimic.TRIES_ELSEWHERE:
		m._next_spot()
		away.append(absf(m._goal - m.heard_x))
	check("having heard nothing it first walks off (%s)" % [away], away.min() >= 150.0)
	m._saw_in = true
	m._begin_search()
	m._next_spot()
	check("but not if it saw somebody go in", m._goal == m.heard_x)
	for lit: bool in [false, true]:
		m.x = 1640.0
		m._listen(60.0)
		s.place(closet.position.x)
		game.flashlight.on = lit
		await wait(0.7)
		m.x = closet.position.x + 200.0
		m.facing = -1.0
		m._listen(60.0)
		await wait(0.1)
		game.hide_in(closet)
		await wait(0.1)
		check("going in %s is %s" % ["with the light on" if lit else "in the dark", "seen" if lit else "not seen"], s.is_hiding() and m._saw_in == lit)
		m.x = 1640.0
		m._listen(60.0)
		m.roused = 0.0
		m.sure = 0.0
		game.flashlight.on = false
		await until(func() -> bool: return s.is_hidden(), 4.0)
		s.come_out()
		await until(func() -> bool: return s.is_free(), 4.0)
		game._closet = null


func _giving_up() -> void:
	var m := game.mimic
	var s := game.survivor
	var closet: Closet
	for node in game.level.get_children():
		if node is Closet:
			closet = node
	closet.leads_to = "" # the kind that is only a niche; dev/closets looks at the others
	m.x = 1640.0
	m.roused = 0.0
	m.sure = 0.0
	m._listen(60.0)
	await _gasping(closet)
	await _walking_off(closet)
	s.place(closet.position.x)
	await wait(0.2)
	game.hide_in(closet)
	await until(func() -> bool: return s.is_hidden(), 4.0)
	s.breath = 1.0
	s.wants_to_hold = true
	await wait(0.3)
	m.x = closet.position.x + 240.0
	m.heard_x = closet.position.x
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m._dare = 1.0
	m._hunt()
	await until(func() -> bool: return m.state != Mimic.State.HUNT, 5.0)
	check("it stops at the closet and hears nothing", m.state != Mimic.State.GRAB and m.gap() < 60.0)
	await picture("mimic_closet")
	m._wait = maxf(m._wait, 1.5) # the picture took its time
	s.wants_to_hold = false
	check("until the survivor breathes", await until(func() -> bool: return game.is_seized(), 6.0))
	m.leave()
	s.let_go()
	await wait(0.2)
	s.place(400.0)
	m.arrive()
	m.place = Mimic.APARTMENT
	m.x = 1500.0
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor # else it is shut in up here
	gate.locked = false
	gate.is_open = true
	m._trouble = 200.0
	m._to_sniff = 1000.0 # what it smells is for dev/senses, and somebody stands in the open here
	m.heard_x = 1500.0
	m.heard_in = m.place
	m._begin_search()
	check("it loses interest and leaves", await until(func() -> bool: return m.state == Mimic.State.LEAVE, 40.0))
	var seen := []
	var out := await until(func() -> bool:
		var told := "%s sure %.2f roused %.2f trouble %.0f" % [Mimic.State.keys()[m.state], m.sure, m.roused, m._trouble]
		if seen.is_empty() or seen[-1].get_slice(" ", 0) != told.get_slice(" ", 0):
			seen.append(told)
		return m.place == Mimic.HALLWAY, 20.0)
	print(seen)

	check("back out through the broken door (%s, %s at %d)" % [Mimic.State.keys()[m.state], Building.short(m.place), m.x], out)
