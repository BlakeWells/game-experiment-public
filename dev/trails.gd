extends "res://dev/flats.gd"
## Development only: the traces the survivor leaves, wiping them away, the mimic that follows them, and looking
## round with the right mouse button. After `--`: a folder for pictures.
var m: Mimic
var s: Survivor
var t: Traces


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5 # neither fed nor hungry
	get_window().unfocusable = true
	game.help.visible = false
	seed(6)
	await wait(0.5)
	m = game.mimic
	s = game.survivor
	t = game.traces
	game._show(Building.place("hall_24_south"))
	for node in game.level.get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = false
	_ages()
	await _parts()
	print("WRONG in total: ", bad)
	get_tree().quit()


## How old a mark is: a guess for most people, to the minute from the third level of intelligence on.
func _ages() -> void:
	t.add(game.level.scene_file_path, 700.0, "blood")
	var mark: Dictionary = t.in_place(game.level.scene_file_path)[-1]
	var said := {}
	for hours: float in [0.0, 0.5, 1.2, 5.25, 12.0, 30.0]:
		mark.at = t.now() - hours
		game.wiping.target = mark
		game.wiping.has_read = 1.0
		Stats.levels.intelligence = 2
		var guess := game.wiping.words()
		Stats.levels.intelligence = 4
		said[hours] = [guess, game.wiping.words()]
		print("      %s" % [said[hours]])
	Stats.levels.intelligence = 2
	game.wiping.target = {}
	t.remove(game.level.scene_file_path, mark)
	check("most people only guess how old a mark is", "maybe" in said[5.25][0] and not "5 h 15" in said[5.25][0] and "fresh" in said[0.0][0])
	check("a clever survivor knows it", "5 h 15 min old" in said[5.25][1] and "30 min old" in said[0.5][1])


func kinds() -> Dictionary:
	var found := {}
	for mark: Dictionary in t.in_place(game.level.scene_file_path):
		found[mark.kind] = found.get(mark.kind, 0) + 1
	return found


func start_at(x: float) -> void:
	s.let_go()
	s.place(x)
	await wait(0.15)
	t.marks.clear()
	t.heat = 0.0


func go(side: Key, seconds: float, with: Array = []) -> void:
	for k: Key in with:
		key(k, true)
	key(side, true)
	await wait(seconds)
	key(side, false)
	for k: Key in with:
		key(k, false)
	await wait(0.5)


func point(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	Input.parse_input_event(event)


func right(down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = down
	event.position = at
	Input.parse_input_event(event)


func left(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		Input.parse_input_event(event)
		await get_tree().process_frame


func _leaving() -> void:
	await start_at(200.0)
	await go(KEY_D, 5.0, [KEY_CTRL])
	check("sneaking leaves nothing (%s)" % kinds(), kinds().is_empty())
	await start_at(200.0)
	await go(KEY_D, 9.0)
	var walked := kinds()
	check("walking leaves a few prints (%s)" % walked, walked.get("print", 0) in [1, 2, 3] and not walked.has("scuff") and not walked.has("sweat"))
	await start_at(200.0)
	game.traces._to.scuff = 60.0
	await go(KEY_D, 4.5, [KEY_SHIFT])
	await picture("sprinted")
	var ran := kinds()
	check("sprinting leaves scuffs (%s)" % ran, ran.get("scuff", 0) in [1, 2, 3, 4])
	await start_at(200.0)
	game.body.hurt("left_arm", "deep")
	await go(KEY_D, 3.0)
	check("a deep wound leaves blood (%s)" % kinds(), kinds().get("blood", 0) >= 2)
	game.body.injuries.clear()
	var old: Dictionary = t.in_place(game.level.scene_file_path)[0]
	old.at -= 200.0
	t._tidy()
	check("marks fade away", not old in t.in_place(game.level.scene_file_path))


func _looking() -> void:
	await start_at(700.0)
	s.facing = 1.0
	var wide := get_viewport().get_visible_rect().size
	var before := game.screen.camera.x
	point(Vector2(wide.x * 0.97, wide.y * 0.6))
	right(true, Vector2(wide.x * 0.97, wide.y * 0.6))
	await wait(1.4)
	check("the view reaches ahead (%d)" % (game.screen.camera.x - before), game.screen.camera.x - before > 180.0)
	await picture("looks_far")
	point(Vector2(wide.x * 0.03, wide.y * 0.6))
	await wait(1.6)
	check("standing, the survivor turns round to look behind", s.facing < 0.0 and s.state == Survivor.State.IDLE and absf(s.world_x - 700.0) < 25.0)
	check("and the view goes there (%d)" % (game.screen.camera.x - before), game.screen.camera.x - before < -180.0)
	key(KEY_D, true)
	await wait(1.5)
	check("walking on, the survivor looks over the shoulder", s.facing > 0.0 and s.velocity > 20.0 and s.look_side() < 0.0 and s.texture == s._back_look)
	await picture("looks_back")
	key(KEY_D, false)
	right(false, Vector2.ZERO)
	await wait(1.2)
	check("letting go brings the view back, but the eyes stay with the mouse", s.look_side() < 0.0 and absf(game.screen.reached) < 4.0)
	point(Vector2(wide.x * 0.97, wide.y * 0.6))
	await wait(0.4)
	check("and with the mouse ahead they look ahead", s.look_side() == s.facing and s.texture == s._look)


func _wiping() -> void:
	for cloth: bool in [false, true]:
		await start_at(700.0)
		var here := game.level.scene_file_path
		t.add(here, 724.0, "sweat")
		t.add(here, 1000.0, "scuff")
		if cloth:
			t.marks[here].clear()
			t.add(here, 724.0, "blood")
			game.inventory.pockets[3] = Item.new("cloth")
		s.facing = 1.0
		await wait(0.2)
		var at := game.screen.to_screen(Vector2(724, 318))
		point(at)
		right(true, at)
		await wait(0.55)
		var kind := "blood" if cloth else "sweat"
		for i in 40:
			point(game.screen.to_screen(Vector2(724, 318)))
			await wait(0.1)
		check("only looking leaves it there, and tells about it (%s)" % game.wiping.words(), kinds().has(kind) and game.wiping.has_read >= 1.0 and "old" in game.wiping.words() and not s.crouching)
		await picture("looks" + ("_blood" if cloth else ""))
		var button := game.attention.clean_button().get_center()
		var x := s.world_x
		point(button)
		await wait(0.3)
		await left(button)
		check("the button in the corner switches cleaning on", game.attention.cleans)
		await wait(0.3)
		check("nothing else happens there", kinds().has(kind) and s.world_x == x and s.facing > 0.0)
		point(game.screen.to_screen(Vector2(724, 318)))
		await wait(0.2)
		await picture("wipes" + ("_blood" if cloth else ""))
		for i in 40:
			point(game.screen.to_screen(Vector2(724, 318)))
			await wait(0.1)
		right(false, at)
		check("with cleaning on, holding the right button wipes %s away (%s left)" % ["blood with a cloth" if cloth else "sweat", kinds()], not kinds().has("blood" if cloth else "sweat"))
		await wait(0.4)
		right(true, at)
		await wait(0.3)
		check("the next look begins without it", not game.attention.cleans)
		right(false, at)
		await wait(0.3)
	game.inventory.pockets[3] = null


func calm(x: float) -> void:
	m.settle()
	m.place = game.level.scene_file_path
	m.x = x
	m._followed = 0
	m.sure = 0.0
	m.roused = 0.0
	m._to_sniff = 1000.0 # else it smells them there and leaves the trail


func _following() -> void:
	var here := game.level.scene_file_path
	var next := game.level.right_to
	await start_at(80.0)
	s.crouching = true
	for x: float in [500.0, 650.0, 800.0, 1000.0, 1200.0, 1400.0]:
		t.add(here, x, "sweat")
	t.add(next, 60.0, "sweat")
	t.add(next, 250.0, "scuff")
	Engine.time_scale = 4.0
	calm(470.0)
	m._goal = 300.0
	m._goal_in = here
	check("it notices a trace it walks past", await until(func() -> bool: return m.state == Mimic.State.TRACK, 4.0))
	check("follows it round the corner", await until(func() -> bool: return m.place == next, 90.0))
	check("to its end", await until(func() -> bool: return m.read_to("player") == t.count, 30.0))
	check("and searches there", await until(func() -> bool: return m.state in [Mimic.State.LISTEN, Mimic.State.SEARCH], 5.0))
	check("it remembers where (%s)" % m.heat, m.heat.get(here, 0.0) > 0.1 and m.heat.get(next, 0.0) > 0.0)
	await start_at(80.0)
	for x: float in [500.0, 650.0, 1480.0]: # 830 pixels are wiped away
		t.add(here, x, "sweat")
	calm(470.0)
	m._take_up_trail()
	await until(func() -> bool: return m.state != Mimic.State.TRACK, 40.0)
	check("a gap in the trail loses it (at %d)" % m.x, m.read_to("player") < t.count)
	Engine.time_scale = 1.0


func _stalking() -> void:
	await start_at(900.0)
	m.temper = m.temper.duplicate()
	m.temper.observes = 0.0 # dev/watches is about that
	m.met = 1
	m._met_rests = 1000.0
	m._chase = 0.0
	m._to_sniff = 1000.0
	Engine.time_scale = 3.0
	calm(300.0)
	m.heard_x = 900.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m._hunt()
	check("knowing of somebody, it stalks", m.state == Mimic.State.STALK)
	s.facing = 1.0
	await until(func() -> bool: return m.gap() < 230.0, 12.0)
	await wait(1.0)
	check("and stays behind (%d away, %s)" % [m.gap(), Mimic.State.keys()[m.state]], m.gap() > 150.0 and m.state in [Mimic.State.STALK, Mimic.State.TRACK, Mimic.State.LISTEN])
	await picture("stalks")
	m._hunt()
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.heard_x = m.x + 400.0
	m._shy = 0.0
	m._nerve = Mimic.NERVE
	s.facing = -1.0
	point(Vector2(get_viewport().get_visible_rect().size.x * 0.03, 400.0)) # the eyes follow the mouse
	await wait(0.6)
	var x := m.x
	await wait(0.6)
	check("looked at, it stands still", absf(m.x - x) < 2.0)
	s.place(m.x + 230.0)
	m._dare = 1.0
	m.heard_x = s.world_x
	m.sure = 1.0
	m._sensed_ago = 0.0
	await wait(0.3)
	print("gap ", m.gap(), " believed ", m.heard_x - m.x)
	check("once it dares, it comes (%s)" % Mimic.State.keys()[m.state], m.state in [Mimic.State.HUNT, Mimic.State.GRAB])
	Engine.time_scale = 1.0
	check("words come back wrong: %s" % Whisper.twisted("Something heard that. Below me."), Whisper.twisted("Something heard that.") != "something heard that...")


## After `--`: "marks" or "hunts" for one half of it.
func _parts() -> void:
	var only := OS.get_cmdline_user_args()
	if not "hunts" in only:
		await _leaving()
		await _looking()
		await _wiping()
	if not "marks" in only:
		GameMap.now["cast"] = {"father": {"intelligence": Stats.KNOWS_WAY}} # a duller one sets off the wrong way now and then
		await _following()
		await _stalking()
