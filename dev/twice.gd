extends "res://dev/console.gd"
## Development only: twice the speed. The game really goes that fast, every step stays as long as at the normal speed, a stutter
## makes none too long, the buttons and the key work, everything is as before afterwards, and nothing in the game goes by real
## time. It needs real time, so neither --fixed-fps nor other work beside it. After `--`: a folder for pictures (needs a screen).

## These only draw or listen to the player's fingers.
const REAL_TIME := ["behavior_card.gd", "checkpoint.gd", "desk_notes.gd", "desktop_screen.gd", "faction_page.gd", "live_edit.gd", "main.gd", "shot_fall.gd", "watch_dock.gd"]
const FOR := 6.0

var _steps: Array[float] = []


func _ready() -> void:
	SaveGame.file = "user://twice_test.save"
	Settings.developer_keys = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1280, 720)
	_nobody_goes_by_real_time()
	game = load("res://scenes/main.tscn").instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(1.0)
	c = game.console
	game.mimic.settle() # somebody to watch
	if OS.get_cmdline_user_args():
		await _pictures()
	else:
		RenderingServer.render_loop_enabled = false # a computer without a graphics card draws too slowly for this
		await _goes_twice_as_fast()
		await _stutters()
		await _stands_still()
	await _is_switched()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _process(delta: float) -> void:
	_steps.append(delta)


func _nobody_goes_by_real_time() -> void:
	var found := []
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not file in REAL_TIME and FileAccess.get_file_as_string("res://scripts/" + file).replace("never by Time.get_ticks_msec", "").contains("Time.get_ticks_msec"):
			found.append(file)
	check("nothing goes by real time, except for what only draws %s" % [found], found.is_empty())


## Hours on the clock and seconds in the game for each real second, and how long the steps were.
func _measure() -> Dictionary:
	await wait(0.5)
	_steps.clear()
	var from := Time.get_ticks_usec()
	var hours := game.clock.day * 24.0 + game.clock.hour
	var passed := GameSpeed.seconds()
	while Time.get_ticks_usec() - from < FOR * 1000000.0:
		await get_tree().process_frame
	var real := (Time.get_ticks_usec() - from) / 1000000.0
	var steps := _steps.duplicate()
	steps.sort()
	var told := {clock = (game.clock.day * 24.0 + game.clock.hour - hours) * game.clock.seconds_per_hour / real, went = (GameSpeed.seconds() - passed) / real,
		middle = steps[steps.size() / 2] * 1000.0, most = steps[-1] * 1000.0, each_second = steps.size() / real}
	print("   %.2f times as fast, %d steps a second, middle %.1f ms, longest %.1f ms" % [told.went, told.each_second, told.middle, told.most])
	return told


func _goes_twice_as_fast() -> void:
	Engine.max_fps = 60 # a usual screen
	var once := await _measure()
	game.speed.go_fast(true)
	var twice := await _measure()
	check("the clock goes at the normal speed, then twice as fast", absf(once.clock - 1.0) < 0.05 and absf(twice.clock - 2.0) < 0.1)
	check("the steps are as long as before", absf(once.middle - twice.middle) < 1.0)
	check("no step is longer than %.1f ms" % (GameSpeed.LONGEST * 1000.0), twice.most <= GameSpeed.LONGEST * 1000.0 + 0.1)
	check("the button says 2x", game.speed.words() == "2x")


## Work that takes much too long, once and then all the time.
func _stutters() -> void:
	_steps.clear()
	for i in 5:
		OS.delay_msec(150)
		await get_tree().process_frame
		await get_tree().process_frame
	check("a stutter makes no long step (%.1f ms)" % (_steps.max() * 1000.0), _steps.max() <= GameSpeed.LONGEST + 0.0001)
	_steps.clear()
	var until_then := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until_then:
		OS.delay_msec(25)
		await get_tree().process_frame
	check("a slow computer gets less speed, not longer steps (%s, %.1f ms)" % [game.speed.words(), _steps.max() * 1000.0], _steps.max() <= GameSpeed.LONGEST + 0.0001 and game.speed.real < 1.6 and game.speed.words() != "2x")


func _stands_still() -> void:
	get_tree().paused = true
	var before := GameSpeed.seconds()
	for i in 20:
		await get_tree().process_frame
	check("time in the game stands still with the game", GameSpeed.seconds() == before)
	get_tree().paused = false
	game.speed.go_fast(false)


func _is_switched() -> void:
	game.speed.go_fast(false)
	var usual := [Engine.time_scale, Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame, Engine.max_fps, DisplayServer.window_get_vsync_mode()]
	await tap(KEY_U)
	check("U makes it fast", game.speed.is_fast and Engine.time_scale == 2.0)
	await tap(KEY_U)
	check("U again: as before", not game.speed.is_fast and usual == [Engine.time_scale, Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame, Engine.max_fps, DisplayServer.window_get_vsync_mode()])
	await hit(TestConsole.speed_button())
	check("so does the button beside the console", game.speed.is_fast)
	await hit(TestConsole.speed_button())
	check("and back", not game.speed.is_fast)
	game.spectator.open_list()
	await get_tree().process_frame
	await get_tree().process_frame
	var one := game.spectator._speed_button()
	await hit(Rect2(one.position, one.size))
	check("the button while watching somebody", game.speed.is_fast and game.spectator.is_on())
	await tap(KEY_U)
	check("U while watching", not game.speed.is_fast and game.spectator.is_on())
	game.spectator.stop()
	game.speed.go_fast(true)
	Settings.developer_keys = false
	await get_tree().process_frame
	await get_tree().process_frame
	check("without the keys for testing it ends", not game.speed.is_fast)
	Settings.developer_keys = true
	game.speed.go_fast(true)
	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check("a new game begins at the normal speed", Engine.time_scale == 1.0 and Engine.max_fps == usual[3])


func _pictures() -> void:
	await picture("speed_1x")
	game.speed.go_fast(true)
	await picture("speed_2x")
	await hit(TestConsole.button())
	await picture("speed_console")
	await hit(TestConsole.button())
	game.spectator.open_list()
	for i in 10:
		await get_tree().process_frame
	await picture("speed_watching")
	game.spectator.stop()
