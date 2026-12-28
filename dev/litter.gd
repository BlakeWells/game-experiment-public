extends "res://dev/senses.gd"
## Development only: rubbish that is stepped on goes flat and silent, tells others that somebody came through, and is
## forgotten once it is cleared away. After `--`: a folder for pictures.


var _listens: Ears


func _ready() -> void:
	seed(5)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game.mimic.set_process(false)
	await go("hall_24_north", 600.0)
	for node in game.level.get_children():
		if node is Litter:
			node.free()
	_listens = Ears.new()
	game.sounds.add_sibling(_listens)
	game.sounds = _listens
	if OS.get_cmdline_user_args():
		await _pictures()
	else:
		await _steps()
		await _kept()
		await _evidence()
	print("WRONG in total: ", bad)
	get_tree().quit()


## Counts what the rubbish does, among the footsteps.
class Ears extends Sounds:
	var heard := 0

	func play(what: String, in_game: Game, at_x: float, loud := 1.0, from := 0.0) -> void:
		heard += 1 if what in ["cans", "soft"] else 0
		super(what, in_game, at_x, loud, from)


func lay(kind: String, x: float) -> Litter:
	var piece := Litter.new()
	piece.kind = kind
	piece.position = Vector2(x, 312)
	game.level.add_child(piece)
	return piece


func press_down(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


## Walks across it once and says how often that could be heard.
func cross(piece: Litter, side := 1.0, with := KEY_NONE) -> int:
	var from := piece.position.x - side * 60.0
	game.survivor.place(from)
	game.survivor.velocity = 0.0
	await wait(0.2)
	_listens.heard = 0
	var way := KEY_D if side > 0.0 else KEY_A
	if with:
		press_down(with, true)
	press_down(way, true)
	var left := 8.0
	while (game.survivor.world_x - piece.position.x) * side < 50.0 and left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
	press_down(way, false)
	if with:
		press_down(with, false)
	await wait(0.3)
	check("got across the %s" % piece.kind, left > 0.0)
	return _listens.heard


func marks() -> Array:
	return game.traces.in_place(game.level.scene_file_path).filter(func(mark: Dictionary) -> bool: return mark.kind == "litter")


func _steps() -> void:
	Stats.levels.intelligence = 4 # sees which way they went
	game.traces.marks.clear()
	var can := lay("can", 760.0)
	check("the first step on a can is heard once and dents it", await cross(can) == 1 and can.steps == 1 and not can.is_flat() and marks().is_empty())
	check("the second is heard and flattens it", await cross(can, -1.0) == 1 and can.is_flat())
	check("it says so: %s" % can.seen_as(), can.seen_as().begins_with("Flattened can. Stepped on, fresh") and can.seen_as().ends_with("going left"))
	check("the third makes no sound", await cross(can) == 0 and can.steps == 2)
	check("one mark is there, of the step that flattened it", marks().size() == 1 and marks()[0].side == -1.0 and marks()[0].n == can.mark)
	check("the mark itself is not drawn or wiped", game.wiping.shows(marks()[0]) == 0.0)
	can.use(game)
	check("E only looks at a flat one", not can.is_queued_for_deletion() and marks().size() == 1 and can.prompt().begins_with("Look at"))
	can.second_use(game)
	check("cleared away, nothing is left of either", can.is_queued_for_deletion() and marks().is_empty())
	var cup := lay("cup", 760.0)
	check("one step is enough for a cup", await cross(cup) == 1 and cup.is_flat() and await cross(cup, -1.0) == 0)
	cup.second_use(game)
	var peel := lay("peel", 760.0)
	check("a peel was never heard, but shows it too", await cross(peel) == 0 and peel.is_flat() and marks().size() == 1)
	peel.second_use(game)
	var bottle := lay("bottle", 760.0)
	check("a sprint flattens a bottle at once", await cross(bottle, 1.0, KEY_SHIFT) == 1 and bottle.is_flat())
	bottle.second_use(game)
	await wait(0.1)
	for kind: String in Litter.KINDS:
		var one := lay(kind, 900.0)
		one.steps = Litter.KINDS[kind][3]
		one._show()
		check("there is a picture of a %s" % one.called(), one._picture != null)
		one.free()


func _kept() -> void:
	var box := lay("box", 760.0)
	await cross(box)
	await cross(box)
	var again := Litter.new()
	again.kind = "box"
	again.from_save(box.to_save())
	game.level.add_child(again)
	check("a saved one is still flat", again.is_flat() and again.mark == box.mark and again.seen_as() == box.seen_as())
	again.free()
	var old := Litter.new()
	old.kind = "box"
	old.from_save({at = 500.0})
	check("one from an older save is whole", not old.is_flat() and old.position.x == 500.0)
	old.free()
	box.second_use(game)


func _evidence() -> void:
	var hall := game.level.scene_file_path
	game.traces.marks.clear()
	var cup := lay("cup", 760.0)
	await cross(cup)
	game.traces.marks[hall] = marks() # no footprints
	check("soldiers find it", game.squad.leads.signs_in(hall).any(func(clue: Dictionary) -> bool: return clue.kind == "litter" and clue.side == 1.0))
	game.alife._signs.clear()
	check("so does everybody else", game.alife.signs_in(hall).any(func(sign: Dictionary) -> bool: return sign.kind == "litter"))
	await go("apt_2408", 600.0)
	var m := fresh("hall_24_north", 560.0)
	m._followed = 0
	m.met = 1
	GameMap.now["cast"] = {father = {intelligence = 4}}
	check("the monster takes it up", m._take_up_trail(Traces.GAP))
	live(20.0, func() -> bool: return m.knows.has("player") and m.knows.player.side > 0.0)
	check("and learns which way they went", m.knows.has("player") and m.knows.player.side > 0.0 and game.traces.in_place(hall).is_empty())
	await go("hall_24_north", 600.0)
	for node in game.level.get_children():
		if node is Litter:
			check("the cup still lies there, flat", node.is_flat())
			node.use(game)


func _pictures() -> void:
	game.level.set_power(true)
	game.survivor.place(900.0)
	var x := 770.0
	for kind: String in ["can", "bottle", "box", "wood", "cup", "takeout"]:
		for steps: int in ([0, 1, 2] if Litter.KINDS[kind][3] == 2 else [0, 1]):
			var one := lay(kind, x)
			one.steps = steps
			one._show()
			x += 26.0
	await wait(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/litter.png" % OS.get_cmdline_user_args()[0])
