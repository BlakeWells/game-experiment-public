extends "res://dev/flats.gd"
## Development only: whether the FPS counter tells the truth, is seen on every screen, and stays hidden once turned off.
## After `--`: a folder for pictures, which need a screen (xvfb-run). It needs real time, so no --fixed-fps.
const FILE := "user://test_fps.save"


func _ready() -> void:
	SaveGame.file = FILE
	Settings.file = FILE + ".cfg"
	_clean()
	get_tree().current_scene = null # else this node is thrown away with it
	get_window().unfocusable = true
	await _launch()
	check("it is there in the main menu", game.fps.visible and game.menu.visible)
	await wait(1.5)
	await picture("fps_menu")
	game.menu.close()
	await wait(1.0)
	await _counts()
	await picture("fps_game")
	game.open_bag()
	await wait(0.5)
	check("over the bag", game.fps.visible and game.fps.get_index() > game.bag_screen.get_index())
	await picture("fps_bag")
	game.bag_screen.close()
	await press(KEY_F3)
	await wait(2.5)
	var t := game.fps.times
	check("F3 adds where the time goes (%s)" % game.fps.words, game.fps.visible and t.game > 0.5 and t.worst >= t.game and "game" in game.fps.words)
	var before := t.game
	var busy := Busy.new()
	add_child(busy)
	await wait(2.5)
	check("a game that thinks 60 ms longer is seen in it (%.0f, then %.0f)" % [before, t.game], absf(t.game - before - 60.0) < 25.0)
	await picture("fps_times")
	busy.queue_free()
	game.open_bag()
	await wait(0.3)
	await press(KEY_F3)
	await get_tree().process_frame
	check("F3 again hides it, with the bag open too", not game.fps.visible and not Settings.fps)
	Settings.fps = true
	Settings.open()
	check("and that is kept", not Settings.fps)
	game.bag_screen.close()
	game.menu.open()
	game.menu._go(Menu.Page.SETTINGS)
	await wait(0.2)
	game.menu._press("fps")
	await get_tree().process_frame
	await get_tree().process_frame
	check("the settings bring it back", game.fps.visible and Settings.fps)
	await picture("fps_settings")
	game.menu._go(Menu.Page.KEYS)
	await wait(0.2)
	await picture("fps_keys")
	print("WRONG in total: ", bad)
	_clean()
	get_tree().quit()


class Busy:
	extends Node
	func _process(_delta: float) -> void:
		OS.delay_msec(60)


func _launch() -> void:
	Menu.shown = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.8)
	game = get_tree().current_scene as Game


## Frames drawn over three seconds against what it says. A slow computer changes its speed, so not to the last frame.
func _counts() -> void:
	Engine.max_fps = 20
	await wait(2.2)
	var frames := Engine.get_frames_drawn()
	var began := Time.get_ticks_usec()
	await wait(3.0)
	var real := (Engine.get_frames_drawn() - frames) * 1000000.0 / (Time.get_ticks_usec() - began)
	check("it says %s, counted %.1f" % [game.fps.words, real], absf(game.fps.words.to_int() - real) <= maxf(2.0, real * 0.25))
	Engine.max_fps = 0


func _clean() -> void:
	SaveGame.forget(FILE)
	if FileAccess.file_exists(Settings.file):
		DirAccess.remove_absolute(Settings.file)
