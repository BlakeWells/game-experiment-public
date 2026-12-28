class_name GameSpeed
extends Node
## For testing: everything in the building at twice the speed, and the time that has passed in the game.
## The game takes twice as many steps, never longer ones: a frame stays as long for everybody in it as at the normal speed, so
## nobody walks past a door or misses a sound because of it. For that the picture no longer waits for the screen.
## A computer that cannot keep up gets less than twice the speed. The steps never get longer than LONGEST, whatever happens.
##
## Whatever people do, know or wait for has to go by `delta`, the clock or `seconds()`, never by Time.get_ticks_msec().

const TWICE := 2.0
const STEPS := 60
## Of the game, in seconds.
const LONGEST := 1.0 / 30.0
## The engine cuts a frame short that is longer than MOST of its beats for physics, which the game has no other use for. As a
## beat may be left over from the frame before, the longest is one more.
const BEATS := 480
const MOST := int(LONGEST / TWICE * BEATS) - 1
## So often it measures how fast the game really goes, in real seconds.
const MEASURES := 1.0

## More than any wait, so that nothing seems to have happened just now when the game begins.
static var _passed := 1000.0

var is_fast := false
## How fast the game goes, measured. 0 while it is not known yet.
var real := 0.0
var _was := {}
var _since := 0
var _went := 0.0


## Time that has passed in the game while it was not stopped. It does not come back with a saved game.
static func seconds() -> float:
	return _passed


func _init() -> void:
	process_priority = -1000 # before anybody asks


func _process(delta: float) -> void:
	_passed += delta
	if not is_fast:
		return
	if not Settings.developer_keys:
		go_fast(false)
		return
	_went += delta
	var now := Time.get_ticks_usec()
	if now - _since >= MEASURES * 1000000.0:
		real = _went / (now - _since) * 1000000.0
		_begin_measuring()


func go_fast(yes: bool) -> void:
	if yes == is_fast:
		return
	is_fast = yes
	real = 0.0
	_begin_measuring()
	if yes:
		_was = {beats = Engine.physics_ticks_per_second, most = Engine.max_physics_steps_per_frame, jitter = Engine.physics_jitter_fix, frames = Engine.max_fps, waits = DisplayServer.window_get_vsync_mode()}
		Engine.physics_ticks_per_second = BEATS
		Engine.max_physics_steps_per_frame = MOST
		Engine.physics_jitter_fix = 0.0 # it would shift a little time from one step to the next
		Engine.max_fps = int(STEPS * TWICE)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.time_scale = TWICE
	else:
		Engine.time_scale = 1.0
		Engine.physics_ticks_per_second = _was.beats
		Engine.max_physics_steps_per_frame = _was.most
		Engine.physics_jitter_fix = _was.jitter
		Engine.max_fps = _was.frames
		DisplayServer.window_set_vsync_mode(_was.waits)


func switch() -> void:
	go_fast(not is_fast)


## 1x or 2x, or what it really is when the computer cannot keep up.
func words() -> String:
	if not is_fast:
		return "1x"
	return "2x" if real <= 0.0 or real > TWICE * 0.95 else "%.1fx" % real


func _begin_measuring() -> void:
	_since = Time.get_ticks_usec()
	_went = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED: # time that stood still does not count
		_begin_measuring()


## The menu, the map maker and a new game begin at the normal speed.
func _exit_tree() -> void:
	go_fast(false)
