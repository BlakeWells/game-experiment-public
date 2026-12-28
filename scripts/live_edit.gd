extends Node
## Development only: restarts the running game when its files change, and carries on at the same
## spot, day and time. Does nothing in an exported game or in the scenes under dev/.

## The list of classes in .godot is written last when files are imported. A restart before that fails on new ones.
const FOLDERS := ["res://scripts", "res://scenes", "res://shaders", "res://.godot/imported", "res://.godot"]
const CLASSES := "res://.godot/global_script_class_cache.cfg"
const KINDS := ["gd", "tscn", "gdshader", "ctex", "cfg"]
## Seconds between looks, and how long the files have to stay quiet before the restart.
const LOOK_EVERY := 0.4
const SETTLE := 1.2
## How long to wait for pictures and classes that are not imported yet. Then nobody is importing them.
const PATIENCE := 25.0

var _seen := {}
var _wait := LOOK_EVERY
var _changed := false
var _quiet := 0.0
## The look that is under way on another thread, or -1, and what it has found.
var _look := -1
var _found := {}


func _ready() -> void:
	var watching := OS.has_feature("editor") and DisplayServer.get_name() != "headless" and not OS.has_feature("movie")
	set_process(watching)
	process_mode = Node.PROCESS_MODE_ALWAYS # also while the menu is open
	if not watching:
		return
	_seen = _stamps()
	# Started while files were being imported: the list of classes in use is an old one.
	var began := Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0
	_changed = FileAccess.get_modified_time(CLASSES) >= floorf(began)
	await get_tree().process_frame
	_carry_on()


func _process(delta: float) -> void:
	_quiet += delta
	_wait -= delta
	if _look < 0:
		if _wait <= 0.0: # there are thousands of files, so the game would stop for a moment each time
			_look = WorkerThreadPool.add_task(func() -> void: _found = _stamps())
		return
	if not WorkerThreadPool.is_task_completed(_look):
		return
	WorkerThreadPool.wait_for_task_completion(_look)
	_look = -1
	_wait = LOOK_EVERY
	var now := _found
	if now != _seen:
		_seen = now
		_changed = true
		_quiet = 0.0
	elif _changed and _quiet > SETTLE and (_quiet > PATIENCE or is_imported()):
		_restart()


func _exit_tree() -> void:
	if _look >= 0:
		WorkerThreadPool.wait_for_task_completion(_look)
		_look = -1


func _stamps() -> Dictionary:
	var found := {}
	for folder: String in FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() in KINDS:
				var path := folder.path_join(file)
				found[path] = FileAccess.get_modified_time(path)
	return found


## Every picture has its imported file and every class is on the list. Files come in bit by bit, with pauses
## that look like the end.
static func is_imported() -> bool:
	var listed := FileAccess.get_file_as_string(CLASSES)
	for file in DirAccess.get_files_at("res://scripts"):
		if file.get_extension() != "gd":
			continue
		for line in FileAccess.get_file_as_string("res://scripts/" + file).split("\n"):
			if line.begins_with("class_name ") and not ("&\"%s\"" % line.trim_prefix("class_name ").strip_edges()) in listed:
				return false
	return _pictures_are_in("res://art")


static func _pictures_are_in(folder: String) -> bool:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "png":
			continue
		var path := folder.path_join(file)
		var about := ConfigFile.new()
		if about.load(path + ".import") != OK:
			return false
		var made: String = about.get_value("remap", "path", "")
		if made != "" and not FileAccess.file_exists(made):
			return false
	for inner in DirAccess.get_directories_at(folder):
		if not _pictures_are_in(folder.path_join(inner)):
			return false
	return true


func _restart() -> void:
	set_process(false) # nothing is being looked at now
	var window := get_window()
	var arguments := ["--path", ProjectSettings.globalize_path("res://")]
	if window.mode == Window.MODE_WINDOWED:
		arguments += ["--position", "%d,%d" % [window.position.x, window.position.y], "--resolution", "%dx%d" % [window.size.x, window.size.y]]
	else:
		arguments += ["--fullscreen"]
	var game := _game()
	var carried := "user://live_%d.save" % OS.get_process_id() # several windows may be open
	var kept := "" # what was going on, or what was carried over if the last version did not start
	var handed_on := false
	if game and game.has_method("is_at_start") and game.is_at_start():
		pass # nobody plays yet, and nothing is lost
	elif game:
		var place: String = game.level.scene_file_path
		var x: float = game.survivor.world_x
		kept = "--live=%s|%f|%d|%f" % [place, x, game.clock.day, game.clock.hour]
		if game.has_method("save"): # everything else as well
			game.save(carried)
	else:
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--live="):
				kept = argument
			elif argument.begins_with("--carried=") and FileAccess.file_exists(argument.trim_prefix("--carried=")):
				carried = argument.trim_prefix("--carried=") # never read, so it goes to the next one
				handed_on = true
	var own := Array(OS.get_cmdline_user_args()).filter(func(argument: String) -> bool: return argument.begins_with("--save="))
	if kept != "":
		own.append(kept)
		if game or handed_on:
			own.append("--carried=" + carried)
	if own:
		arguments += ["--"] + own
	OS.set_restart_on_exit(true, arguments)
	get_tree().quit()


func _carry_on() -> void:
	var game := _game()
	if not game:
		return
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--live="):
			var kept := argument.trim_prefix("--live=").split("|")
			if kept.size() == 4 and ResourceLoader.exists(kept[0]):
				game.clock.day = int(kept[2])
				game.clock.hour = float(kept[3])
				game.resume(kept[0], float(kept[1]))


## The game, if it is running. Not typed on purpose: this script has to keep working while the game's
## own scripts have a mistake in them, or it could not restart once the mistake is gone.
func _game() -> Node:
	var scene := get_tree().current_scene
	return scene if scene and scene.has_method("resume") and scene.level else null
