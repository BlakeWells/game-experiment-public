extends "res://dev/points.gd"
## Development only: the head follows the mouse whatever the legs do, and the view opens there. Near people talking comes
## first, except at a door, and a right click offers the rest. The people are made up here. After `--`: a folder for pictures.

const HALL := "hall_24_south"
var s: Survivor
var one: Folk


func _ready() -> void:
	SaveGame.file = "user://glances_test.save"
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.help.visible = false
	game.clock.running = false
	s = game.survivor
	for number: int in game.building.live:
		game.building.live[number] = true
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	await go(HALL, 700.0)
	game.alife.set_process(false)
	one = game.alife.add({id = "glances", name = "Trial", faction = "survivors", career = "nurse"})
	one.set_process(false)
	if not "talks" in OS.get_cmdline_user_args():
		await _looks()
	if not "looks" in OS.get_cmdline_user_args():
		await _talks()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func stands(x: float) -> void:
	one.enter(Building.place(HALL), x)
	one.start(Soldier.Does.STANDS)
	one.live(0.01)
	one.show_himself(0.01)


## Keeps the mouse so far beside the survivor while they move.
func beside(off: float, seconds: float) -> void:
	while seconds > 0.0:
		await point_at(s.position + Vector2(off, -20), 0.01)
		seconds -= get_process_delta_time()


func _looks() -> void:
	stands(-900.0)
	s.facing = 1.0
	await beside(-200.0, 1.0)
	check("standing, only the head turns", s.facing > 0.0 and s.look_side() < 0.0 and s.texture == s._back_look and s.velocity == 0.0)
	check("behind is seen, ahead is not", game.sight.visible_at(s.world_x - 300.0) == 1.0 and game.sight.visible_at(s.world_x + 300.0) == 0.0)
	await picture("glance_stands")
	for way: Array in [["walks", KEY_NONE, 100.0], ["runs", KEY_SHIFT, 260.0], ["sneaks", KEY_CTRL, 60.0]]:
		s.place(700.0)
		s.facing = 1.0
		if way[1] != KEY_NONE:
			key(way[1], true)
		key(KEY_D, true)
		var from := s.world_x
		await beside(-200.0, 1.5)
		check("%s to the right and looks to the left (%d px)" % [way[0], s.world_x - from], s.facing > 0.0 and s.velocity > 30.0 and s.look_side() < 0.0 and s.texture == s._back_look and game.sight.visible_at(s.world_x - 300.0) == 1.0)
		if way[1] == KEY_SHIFT:
			check("at full speed", s.state == Survivor.State.RUN and s.velocity > 190.0)
		await picture("glance_" + way[0])
		key(KEY_D, false)
		if way[1] != KEY_NONE:
			key(way[1], false)
		await beside(-200.0, 0.8)
	# Turning round to flee from what is watched: the view stays on it all the time.
	s.place(700.0)
	s.facing = -1.0
	await beside(-200.0, 1.2)
	key(KEY_SHIFT, true)
	key(KEY_D, true)
	var least := 1.0
	while s.world_x < 1150.0: # before the corner of the hall
		await beside(-200.0, 0.02)
		least = minf(least, game.sight.visible_at(s.world_x - 300.0))
	check("turning to flee never loses sight of it (%.2f)" % least, least == 1.0 and s.facing > 0.0)
	key(KEY_D, false)
	key(KEY_SHIFT, false)
	await beside(200.0, 1.0)
	check("and the mouse ahead brings the eyes back", s.look_side() > 0.0 and s.texture == s._look)
	await beside(-5.0, 0.4)
	check("with the mouse on the body nothing changes", s.look_side() > 0.0)
	s.place(700.0)
	await beside(200.0, 0.5)
	right_mouse(true)
	await beside(-200.0, 1.2)
	check("looking closely still turns the whole body", s.facing < 0.0)
	right_mouse(false)
	await wait(0.4)


func _talks() -> void:
	var thing: Interactable = null
	for node in game.level.get_children(): # a door that nothing else stands at
		if node is RoomDoor and not node is Vent and node.is_a_door() and node.is_known() and node.prompt() != "" and absf(node.position.x - (game.level.walk_from + game.level.walk_to) / 2.0) < 700.0:
			thing = node
	print("      %s: %s" % [thing.name, thing.prompt()])
	var x := thing.global_position.x
	stands(x + 6.0)
	s.place(x - 130.0)
	s.facing = 1.0
	await point_at(one.global_position, 1.0) # until the view has come round
	for spot: Vector2 in [Vector2(0, -120), Vector2(0, -64), Vector2(0, -10), Vector2(26, -64), Vector2(-26, -64)]:
		await point_at(one.global_position + spot, 0.35)
		check("the mouse %s from the feet, in front of a door: %s" % [spot, words().slice(0, 3)], game.pointing.thing == one and game.pointing.row().words == "Talk" and game.hovered == one)
	await picture("talk_hover")
	check("the door comes after it", game.pointing.rows.any(func(row: Dictionary) -> bool: return row.thing == thing))
	await look_at(one.global_position + Vector2(0, -64), 0.7)
	check("the card has it all: %s" % [words()], words()[0] == "Talk" and words().size() > 1)
	await picture("talk_card")
	right_mouse(false)
	await wait(0.4)
	await point_at(one.global_position + Vector2(0, -64), 0.2)
	await _quick_right()
	check("a quick right click lists it too: %s" % [game.actions.choices.map(func(row: Array) -> String: return row[0])], game.actions.visible and game.actions.choices[0][0] == "Talk" and game.actions.choices.size() > 1)
	await picture("talk_list")
	game.actions.close()
	await point_at(one.global_position + Vector2(0, -64), 0.2)
	await click_there()
	await wait(2.0)
	check("a click walks there and talks", one.memory.met and absf(s.world_x - one.x) < 60.0)
	_stop_talking()
	# At a door the door comes first, unless the mouse is right on somebody.
	stands(x + 26.0)
	s.place(x)
	await point_at(Vector2(x - 24.0, 230.0), 0.4)
	check("somebody beside me at a door, the mouse on the door: %s" % [words().slice(0, 6)], game.pointing.rows[0].thing == thing and game._selected() == thing and game.pointing.rows.any(func(row: Dictionary) -> bool: return row.thing == one and row.words == "Talk"))
	await picture("door_beside")
	while game.pointing.row().thing != one:
		await wheel()
	check("the wheel gets to talking, and E belongs to it", game._acts_on_pointed())
	one.memory.said = 0
	await _press_e()
	await wait(1.6) # "Hey", and then they turn round
	check("E talks then", one.memory.said == 1)
	_stop_talking()
	await point_at(one.global_position + Vector2(12, -64), 0.4)
	check("the mouse right on them talks: %s" % [words().slice(0, 3)], game.pointing.row().words == "Talk" and game._selected() == one)
	await picture("talk_at_door")
	game._mouse_rests = INF
	await wait(0.2)
	check("and stays with them when the mouse rests", game._selected() == one)
	await point_at(Vector2(x - 24.0, 230.0), 0.4)
	game._choose(null)
	game._mouse_rests = INF
	await wait(0.2)
	check("without the mouse E is for the door", game._selected() == thing and game.label.visible)
	await picture("door_keys")
	for i in game._in_reach().size():
		if game._selected() != one:
			game._choose_next(1)
	check("X gets to them", game._selected() == one)
	game._choose(null)
	await _press_e()
	await wait(1.5)
	check("E goes through the door", game.level.scene_file_path == thing.leads_to)
	await go(HALL, x)
	# Away from any door.
	var free := _free_spot()
	s.place(free)
	stands(free + 26.0)
	await point_at(Vector2(free - 60.0, 40.0), 0.4)
	game._choose(null)
	check("close to somebody E talks", game._selected() == one)
	game._mouse_rests = INF
	await wait(0.2)
	await picture("talk_keys")
	stands(free + 45.0)
	await wait(0.2)
	check("a step away it no longer does", game._selected() != one)
	await point_at(one.global_position + Vector2(0, -64), 0.3)
	check("but pointing at them still does", game.pointing.row().words == "Talk" and game.can_reach(one))
	await point_at(Vector2(free - 60.0, 40.0), 0.2)
	s.place(x)
	stands(x + 26.0)
	one.start(Soldier.Does.AIMS)
	await wait(0.2)
	check("nobody talks in a fight", game._selected() != one and game.someone_to_talk_to() == null)
	one.start(Soldier.Does.STANDS)
	# Out of sight.
	stands(x - 200.0)
	s.place(x)
	await beside(150.0, 1.2)
	check("nobody can be found behind one's back", Pointing.person_at(game, one.global_position + Vector2(0, -64)) == null)


## Somewhere in the hall with nothing else near.
func _free_spot() -> float:
	for at in range(int(game.level.walk_from) + 120, int(game.level.walk_to) - 120, 10):
		if not game.level.get_children().any(func(node: Node) -> bool: return node is Interactable and not node is Person and absf(node.global_position.x - at) < node.reach + 60.0):
			return at
	check("there is a free spot in the hall", false)
	return 0.0


func _quick_right() -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = down
		e.position = game._mouse
		Input.parse_input_event(e)
		await wait(0.05)


func _press_e() -> void:
	key(KEY_E, true)
	await wait(0.1)
	key(KEY_E, false)
	await wait(0.2)


func _stop_talking() -> void:
	if Conversation.current(game):
		Conversation.current(game).close()
