extends Node
## Development only: goes through the map maker as somebody would who uses it, with the real mouse and keys where that
## matters, and takes pictures of each page (`-- shots`, into user://map_maker). Its maps are removed at the end.
## `-- all` opens every place, chooses every thing in it, and puts down everything that there is.

var _wrong := 0
var _shots := false
var _made := []


func _ready() -> void:
	_shots = "shots" in OS.get_cmdline_user_args()
	SaveGame.file = "user://map_maker_test.save"
	SaveGame.start_new()
	reparent.call_deferred(get_tree().root) # it stays while the scenes change
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = null
	MapEditor.enter(get_tree())
	await _wait(5)
	if "all" in OS.get_cmdline_user_args():
		await _touch_everything()
	else:
		await _go_through()
	print("ok map maker" if _wrong == 0 else "WRONG %d" % _wrong)
	for id: String in _made:
		for ending: String in ["", ".old", ".before"]:
			DirAccess.remove_absolute(GameMap.file_of(id) + ending)
	SaveGame.forget("user://map_maker_test.save")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _is(right: bool, what: String) -> void:
	if not right:
		_wrong += 1
		print("WRONG ", what)


func _shoot(called: String) -> void:
	await _wait(3)
	if _shots:
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("user://map_maker")
		get_viewport().get_texture().get_image().save_png("user://map_maker/%s.png" % called)


func _editor() -> MapEditor:
	return get_tree().current_scene as MapEditor


func _mouse(at: Vector2, button := MOUSE_BUTTON_NONE, down := false) -> void:
	var by := get_window().content_scale_factor
	var event: InputEventMouse = InputEventMouseMotion.new() if button == MOUSE_BUTTON_NONE else InputEventMouseButton.new()
	event.position = at * by
	event.global_position = event.position
	if event is InputEventMouseButton:
		event.button_index = button
		event.pressed = down
	Input.parse_input_event(event)
	await _wait(2)


func _click(at: Vector2) -> void:
	await _mouse(at)
	await _mouse(at, MOUSE_BUTTON_LEFT, true)
	await _mouse(at, MOUSE_BUTTON_LEFT, false)


func _press(key: Key, ctrl := false) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.ctrl_pressed = ctrl
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)


## The button with these words on it, clicked with the mouse.
func _button(words: String) -> void:
	for one: Button in _editor().find_children("*", "Button", true, false):
		if one.is_visible_in_tree() and one.text.begins_with(words):
			await _click(one.get_global_rect().get_center())
			return
	_is(false, "there is no button " + words)


func _canvas() -> MapCanvas:
	return _editor()._canvas


func _on_canvas(at: Vector2) -> Vector2:
	return _canvas().get_global_rect().position + _canvas().to_screen(at)


func _go_through() -> void:
	await _shoot("1_shelf")
	# the building of the game
	await _button("Change the building")
	await _button("Done")
	_made.append(MapEditor.map.id)
	await _shoot("2_plan")
	_editor()._plan.chosen = "hall_25_west"
	_editor()._about.show_part("hall_25_west")
	await _shoot("3_plan_hall")
	_editor().open_place("office_apartment")
	await _shoot("4_place")
	_is(MapEditor.map.places.is_empty(), "looking at a place already changes the map")
	# put something down with the mouse
	var before: int = _editor().here().nodes.size()
	_editor().hold("door_room")
	_editor().hold(MapCatalogue.pieces("living")[3].id)
	await _mouse(_on_canvas(Vector2(800, 250)))
	await _shoot("5_holds")
	await _click(_on_canvas(Vector2(800, 250)))
	_is(_editor().here().nodes.size() > before, "nothing was put down")
	_is(_canvas().chosen.size() == 1, "what was put down is not chosen")
	await _shoot("6_chosen")
	# move it with the mouse
	var of: String = _canvas().chosen[0]
	var box: Rect2 = _canvas()._boxes[of]
	var from := _on_canvas(box.get_center())
	await _mouse(from, MOUSE_BUTTON_LEFT, true)
	await _mouse(from + Vector2(20, 0))
	await _mouse(from + Vector2(20, 0), MOUSE_BUTTON_LEFT, false)
	_is(absf(_canvas()._boxes[of].position.x - box.position.x - 20.0 / _canvas().view) < 2.0, "it was not moved: %s %s" % [box, _canvas()._boxes.get(of)])
	await _press(KEY_D, true)
	_is(_canvas().chosen[0] != of, "no copy")
	await _press(KEY_DELETE)
	for i in 4:
		await _press(KEY_Z, true)
	_is(_editor().here().nodes.size() == before and MapEditor.map.places.is_empty(), "undo does not lead back")
	await _press(KEY_Y, true)
	_is(_editor().here().nodes.size() > before, "redo does nothing")
	# rooms
	await _button("Rooms")
	_canvas().room = 0
	_editor()._walls.fill()
	await _shoot("7_rooms")
	var rooms: int = _editor().here().wall.rooms.size()
	_editor().split_room(0, true)
	_is(_editor().here().wall.rooms.size() == rooms + 1, "no new wall")
	var border: float = _canvas()._border_x(0)
	_canvas().look_at_x(border)
	from = _on_canvas(Vector2(border + 6.0, 200.0))
	await _mouse(from)
	await _mouse(from, MOUSE_BUTTON_LEFT, true)
	await _mouse(from + Vector2(-15, 0))
	await _mouse(from + Vector2(-15, 0), MOUSE_BUTTON_LEFT, false)
	_is(_canvas()._border_x(0) < border, "the wall was not moved")
	_is(_editor()._doors_at(_canvas()._border_x(0)).size() == 1, "its door stayed behind")
	_editor().paint_room(0, "brick" if WallPainter.looks("flat").any(func(one: Dictionary) -> bool: return one.id == "brick") else WallPainter.looks("flat")[6].id, false)
	_editor().widen_room(1, 80)
	await _shoot("8_rooms_changed")
	await _button("Place")
	await _shoot("9_settings")
	await _button("Things")
	# its own picture
	var image := Image.create(48, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color.TEAL)
	image.save_png("user://my picture.png")
	_editor().take_picture("user://my picture.png")
	_is(MapEditor.map.pictures.has("my_picture"), "the picture did not get in")
	_editor().put_piece("own:my_picture", Vector2(700, 200), false)
	await _shoot("10_own_picture")
	# written and read again
	_editor()._save_now()
	var again := GameMap.read(GameMap.file_of(MapEditor.map.id))
	_is(again.get("places", {}).has("office_apartment"), "it was not saved")
	_editor().show_check()
	await _shoot("11_check")
	_editor().asks.close()
	# into the game and back
	_editor().open_place("office_apartment")
	await _press(KEY_F5)
	await _wait(60)
	var game := get_tree().current_scene as Game
	_is(game != null and GameMap.data("office_apartment").size() > 0, "the game does not play it")
	await _shoot("12_game")
	await _press(KEY_F5)
	await _wait(5)
	_is(_editor() != null and MapEditor.place == "office_apartment", "F5 does not lead back")
	_is(SaveGame.file == "user://map_maker_test.save", "the real saved game is mixed up")
	# somewhere else in the building
	_editor().try_out("hall_24_south", 600.0)
	for i in 400:
		await _wait(1)
		game = get_tree().current_scene as Game
		if game and game.level and Building.short(game.level.scene_file_path) == "hall_24_south":
			break
	_is(game != null and Building.short(game.level.scene_file_path) == "hall_24_south", "it begins somewhere else")
	await _press(KEY_F5)
	await _wait(5)
	await _press(KEY_ESCAPE)
	await _press(KEY_ESCAPE)
	await _shoot("13_shelf")
	# a building of its own
	await _button("New building")
	await _shoot("14_new")
	await _button("Build it")
	_made.append(MapEditor.map.id)
	await _shoot("15_own_plan")
	var floors := MapBuilder.floors_of(MapEditor.map).size()
	_editor().do(func() -> void: MapBuilder.add_floor(MapEditor.map, 26, 1, 1, false))
	_is(MapBuilder.floors_of(MapEditor.map).size() == floors + 1, "no new floor")
	_editor().open_place("apt_2602" if GameMap.is_in(MapEditor.map, "apt_2602") else "apt_2601")
	await _shoot("15b_empty_flat")
	_editor().open_place(GameMap.HALL)
	_editor().put_piece(MapCatalogue.pieces("doors", "door")[0].id, Vector2(700, 292), false)
	await _shoot("16_own_hall")
	_editor().asks.close()
	_editor().leave()
	await _wait(10)
	game = get_tree().current_scene as Game
	_is(game != null and game.menu.visible and not GameMap.trying, "the game does not come back with its menu")
	await _shoot("17_menu")
	# a new game on the own building, saved, and played on from the saved game
	GameMap.use_for_new_games(_made[1])
	game.menu.begin_as({chosen = "nurse", woman = true, look = {}, seed = 3})
	await _wait(30)
	game = get_tree().current_scene as Game
	_is(GameMap.is_own() and GameMap.now.id == _made[1], "the new game is not on the chosen map")
	game.resume(Building.place("apt_2402"), 500.0)
	await _wait(10)
	await _shoot("18_own_flat")
	game.resume(Building.place("hall_24_north"), 600.0)
	await _wait(40)
	await _shoot("19_own_hall")
	game.resume(Building.place("apt_2402"), 500.0)
	await _wait(10)
	_is(game.save() and SaveGame.read().get("map", {}).get("id", "") == _made[1], "the map is not in the saved game")
	GameMap.use_for_new_games("")
	SaveGame.pending = SaveGame.read()
	get_tree().reload_current_scene()
	await _wait(30)
	game = get_tree().current_scene as Game
	_is(GameMap.is_own() and Building.short(game.level.scene_file_path) == "apt_2402", "the saved game does not go on on its map")


func _touch_everything() -> void:
	var map := MapBuilder.original("Everything")
	_made.append(map.id)
	_editor()._start(map)
	var things := 0
	for file in DirAccess.get_files_at("res://scenes"):
		var short := file.get_basename()
		if not GameMap.is_in(map, short) or short.begins_with("duct") or short in ["main"]:
			continue
		_editor().open_place(short)
		_is(MapEditor.place == short, "%s does not open" % short)
		if MapEditor.place != short:
			continue
		for of: String in _canvas()._boxes.keys():
			_canvas().chosen = [of]
			_editor()._details_again()
			things += 1
		_editor()._to_plan()
		await _wait(1)
	print(things, " things chosen")
	for where: String in ["apt_2404", "hall_24_south"]:
		_editor().open_place(where)
		var x := 100.0
		for one: Dictionary in MapCatalogue.pieces():
			var before: int = _editor().here().nodes.size()
			_editor().put_piece(one.id, Vector2(x, one.y), false)
			_editor().asks.close()
			_is(_editor().here().nodes.size() > before or _editor()._said.text != "", "%s cannot be put into %s" % [one.id, where])
			x = 100.0 + fmod(x + 90.0, 1300.0)
			if _editor().here().nodes.size() > 500: # not all at once
				_editor().undo()
				MapEditor.map.places.erase(where)
				_editor().changed(true)
		print(where, " takes everything")
