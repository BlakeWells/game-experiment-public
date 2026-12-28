class_name Lockpick
extends Control
## Picking a lock: a small cut through it, hanging beside the door, while the game goes on. The mouse or W and S
## lift the pin that is next. Near the right height it turns warm; held there for a moment it sets. Pushed
## past it, it snaps back, loudly, and bends the pick. Shaking hands make all of this harder.

const PANEL := Vector2(158, 88)
const PIN := 11.0
## Where the pins stand and how far they can be lifted, in pixels of the panel.
const FLOOR := 57.0
const TRAVEL := 24.0
const BRASS := Color("8d7a4c")
const STEEL := Color("9aa3a8")
const CASE := Color("23262b")
const EDGE := Color("5b626c")
const WARM := Color("d8a45c")
const DONE := Color("86ab8c")

## How close to its height a pin sets, and how far beyond it snaps back.
const CLOSE := 0.07
const TOO_FAR := 0.15
const HOLDS := 0.35
## The pick has to come down this far before the pin can be tried again.
const LOW := 0.12
## How far the survivor stands from the lock.
const ARM := 37.0
const MISTAKES := 3
const BY_KEYS := 0.42
const BY_MOUSE := 0.0052
const CLICK := 0.05
const SNAP := 0.25

## Set once a pin has been set: from then on nobody needs the hint.
static var _knows := false

var height := 0.0
var _game: Game
var _lock: Lock
var _where: Level
var _held := 0.0
var _dropped := false
var _time := 0.0
var _began := false
var _leaving := false


static func start(game: Game, lock: Lock) -> void:
	if not game.survivor.is_free() or game.get_children().any(func(node: Node) -> bool: return node is Lockpick and not node._leaving):
		return
	var pick := Lockpick.new()
	pick._game = game
	pick._where = game.level
	pick._lock = lock
	pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(pick)
	var survivor := game.survivor
	var x := lock.spot.x
	var space := game.level.space_around(survivor.world_x)
	var side := signf(x - survivor.world_x) if absf(x - survivor.world_x) > 6.0 else survivor.facing
	if x - side * ARM < space.x or x - side * ARM > space.y:
		side = -side
	var spot := x - side * ARM
	survivor.facing = side
	survivor.act([
		{clip = "walk", time = 0.12 + absf(spot - survivor.world_x) / 110.0, x = spot, rounds = 0.5 + absf(spot - survivor.world_x) / 60.0},
		{clip = "drink", time = 0.3, pictures = [0, 1, 2]},
		{clip = "drink", time = 1.0, pictures = [3], hold = true},
	])
	if not _knows:
		game.say("Move the mouse up, slowly. Stop where the pin turns warm.")


## How much the hand shakes: a tired mind, a hurt arm, drink.
func unsteady() -> float:
	var needs := _game.needs
	return minf(0.09, 0.05 * smoothstep(0.35, 0.05, needs.levels.sanity) + 0.05 * (_game.body.clumsy() - 1.0) + 0.05 * needs.drink.drunk())


func _process(delta: float) -> void:
	if _leaving:
		return
	_time += delta
	var survivor := _game.survivor
	_began = _began or survivor._clip == "drink"
	if survivor.direction != 0.0 or not survivor.is_acting() or _game.is_seized() or _game.is_busy_elsewhere() or _game.level != _where:
		stop()
		return
	if _began:
		height += (_down(KEY_W, KEY_UP) - _down(KEY_S, KEY_DOWN)) * BY_KEYS * delta
	height = clampf(height, 0.0, 1.0)
	_try_pin(delta)
	scale = Vector2.ONE * BagScreen.zoom_for(_game.size)
	# On the far side of the lock, so the survivor stays in view.
	var at := _game.screen.to_screen(_lock.spot)
	var beside := at + Vector2(14.0 if survivor.facing > 0.0 else -14.0 - PANEL.x, -PANEL.y - 6.0) * scale
	position = beside.clamp(Vector2(8, 8) * scale, _game.size - (PANEL + Vector2(8, 8)) * scale).round()
	queue_redraw()


func _down(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


## Where the tip of the pick really is.
func tip() -> float:
	var shakes := unsteady() * (sin(_time * 7.1) + 0.6 * sin(_time * 4.3 + 1.0)) / 1.6
	return clampf(height + shakes, 0.0, 1.0)


func _try_pin(delta: float) -> void:
	if _dropped:
		_dropped = height > LOW
		return
	var off := tip() - _lock.sets_at[_lock.pins_set]
	if off > TOO_FAR * Careers.much("picks"):
		_dropped = true
		_held = 0.0
		_sound(SNAP)
		_bend_pick()
	elif absf(off) < CLOSE * Careers.much("picks"):
		_held += delta
		if _held >= HOLDS:
			_held = 0.0
			_lock.pins_set += 1
			_knows = true
			height = 0.0
			_sound(CLICK)
			Stats.practise(_game, "pin")
			if _lock.pins_set >= _lock.sets_at.size():
				_lock.on_open.call()
				Stats.practise(_game, "lock")
				_game.inventory.use_up("lockpick")
				_game.say(_lock.done + " The pick stays in there.")
				stop()
	else:
		_held = maxf(0.0, _held - delta * 2.0)


func _sound(loudness: float) -> void:
	_game.noise_meter.add(loudness)
	_game.noise.emit(_lock.spot, loudness)
	_game.sounds.play("pin_slips" if loudness == SNAP else "pin_sets", _game, _lock.spot.x, 0.9)


## Three mistakes and it is gone.
func _bend_pick() -> void:
	var pick := _game.inventory.find("lockpick")
	pick.bent += 1
	if pick.bent < MISTAKES:
		return
	_game.inventory.use_up("lockpick")
	_game.say("It snapped.")
	stop()


## What is set stays set.
func stop() -> void:
	if _leaving:
		return
	_leaving = true
	if _game.survivor._clip in ["drink", "walk"] and _game.survivor.is_acting() and not _game.is_seized():
		_game.survivor.act([{clip = "drink", time = 0.24, pictures = [2, 1, 0]}])
	queue_free()


## Before the game sees it: these belong to the lock now.
func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventMouseMotion:
		if _began:
			height = clampf(height - event.relative.y * BY_MOUSE / scale.y * 2.0, 0.0, 1.0)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key: Key = event.physical_keycode
		if key in [KEY_W, KEY_S, KEY_UP, KEY_DOWN, KEY_E, KEY_R, KEY_X, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.is_echo() and key in [KEY_E, KEY_ESCAPE]:
				stop()


func _draw() -> void:
	if _lock == null:
		return
	draw_rect(Rect2(Vector2(1, 1), PANEL), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, PANEL), EDGE)
	draw_rect(Rect2(Vector2.ONE, PANEL - Vector2(2, 2)), CASE)
	var many := _lock.sets_at.size()
	var left := floorf((PANEL.x - many * (PIN + 5.0) + 5.0) / 2.0) + 4.0
	# The core of the lock and the line where the pins have to part.
	draw_rect(Rect2(5, 26, PANEL.x - 10, 36), BRASS.darkened(0.62))
	draw_rect(Rect2(5, 26, PANEL.x - 10, 1), BRASS.darkened(0.2))
	draw_rect(Rect2(5, FLOOR + 1.0, PANEL.x - 10, 4), Color("0b0c0f"))
	for i in many:
		var x := left + i * (PIN + 5.0)
		draw_rect(Rect2(x - 1.0, 6, PIN - 1.0, FLOOR - 5.0), Color("0b0c0f"))
		var lift := 0.0
		var color := BRASS
		if i < _lock.pins_set:
			lift = _lock.sets_at[i]
			color = DONE.darkened(0.15)
		elif i == _lock.pins_set and not _dropped:
			lift = tip()
			color = BRASS.lightened(0.12).lerp(WARM, smoothstep(TOO_FAR, CLOSE * 0.7, absf(lift - _lock.sets_at[i])))
		# Each is cut so that its top meets the line when it is at its height.
		var foot := FLOOR - roundf(lift * TRAVEL)
		var tall := roundf(FLOOR - 26.0 - _lock.sets_at[i] * TRAVEL)
		draw_rect(Rect2(x, foot - tall, PIN - 3.0, tall), color)
		draw_rect(Rect2(x + 1.0, foot, PIN - 5.0, 1), color)
		var above := foot - tall - 1.0
		draw_rect(Rect2(x, above - 6.0, PIN - 3.0, 6), STEEL.darkened(0.35))
		for y in range(8, int(above) - 6, 3): # the spring
			draw_rect(Rect2(x + (0.0 if y % 2 else 2.0), y, PIN - 5.0, 1), STEEL.darkened(0.5))
	# The pick, in from the left, with its tip under the pin that is next.
	var under := left + mini(_lock.pins_set, many - 1) * (PIN + 5.0) + 3.0
	var end := FLOOR + 2.0 - roundf(tip() * TRAVEL)
	draw_rect(Rect2(2, FLOOR + 3.0, under - 4.0, 1), STEEL)
	draw_rect(Rect2(under - 2.0, end, 1, FLOOR + 4.0 - end), STEEL)
	draw_rect(Rect2(under - 2.0, end, 4, 1), STEEL)
	# How much the pick can still take.
	var pick := _game.inventory.find("lockpick")
	for i in MISTAKES - (pick.bent if pick else MISTAKES):
		draw_rect(Rect2(PANEL.x - 9.0 - i * 5, 6, 3, 3), Color(STEEL, 0.8))
	draw_string(BagScreen.FONT, Vector2(6, 14), "%d of %d" % [_lock.pins_set, many], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.DIM, 0.9))
	draw_string(BagScreen.FONT, Vector2(6, PANEL.y - 9.0), what_now(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, WARM if is_warm() else BagScreen.INK)


## At its height: it only has to stay there for a moment.
func is_warm() -> bool:
	return not _dropped and _lock.pins_set < _lock.sets_at.size() and absf(tip() - _lock.sets_at[_lock.pins_set]) < CLOSE * Careers.much("picks")


## What to do next, in a few words.
func what_now() -> String:
	if _dropped:
		return "Too far. All the way down"
	if is_warm():
		return "Hold it there"
	return "Slowly up: mouse or W, S"
