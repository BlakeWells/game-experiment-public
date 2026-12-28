class_name Handwork
extends Control
## Something done with the hands, seen close up beside whatever it is done to, while the game goes on. The mouse is
## the hand: hold the left button to grip, and move the way a real hand would. Holding E does it as well, slowly and
## without mistakes. Tired, drunk or hurt hands shake. Walking off or Escape puts everything down.
## Extend this: `_work` moves with the hand, `_slowly` does the same for E, `_paint` draws. Call `finish` at the end.

const PANEL := Vector2(140, 112)
const PICTURES := "res://art/close/%s.png"
const CASE := Color("202328")
const EDGE := Color("4e555f")
## How long the finished work can be looked at.
const LOOKS := 0.35
## What is left of its colors in the dark.
const DIM := 0.5

static var current: Handwork
## Kept, because what is drawn has to outlive the drawing.
static var _art := {}

var game: Game
## What it is done to, in the room. Vector2.INF for something in the survivor's own hands.
var at := Vector2.INF
var on_done := Callable()
## The screen it was started from. Closing that stops it.
var screen: Control
## Where the hand is, in the panel, and how far it moved since the last picture.
var hand := PANEL / 2.0
var moved := Vector2.ZERO
var grips := false
## Set in the picture in which the button went down.
var just_gripped := false
var by_key := false
var hint := ""
var _time := 0.0
var _speed := 0.0
var _finished := -1.0
var _where: Level
var _leaving := false
var _light := 1.0


## Starts it, unless the hands are busy. `posture` is what the survivor does meanwhile.
static func start(with: Game, work: Handwork, posture := []) -> bool:
	if is_going_on() or posture and not with.survivor.is_free() or with.survivor.is_hiding():
		return false
	current = work
	work.game = with
	work._where = with.level
	work.mouse_filter = Control.MOUSE_FILTER_IGNORE
	work.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	with.add_child(work)
	if posture:
		with.survivor.act(posture)
	work._begin()
	return true


static func is_going_on() -> bool:
	return is_instance_valid(current) and not current._leaving


func _begin() -> void:
	pass


func _work(_delta: float) -> void:
	pass


func _slowly(_delta: float) -> void:
	pass


func _paint() -> void:
	pass


## The right mouse button or the wheel.
func _turn_over() -> void:
	pass


func finish() -> void:
	if _finished < 0.0:
		_finished = LOOKS
		hint = ""


func stop() -> void:
	if _leaving:
		return
	_leaving = true
	if at != Vector2.INF and not game.is_seized() and game.survivor.is_acting():
		game.survivor.let_go()
	queue_free()


## How much the hands shake, in pixels of the panel.
func unsteady() -> float:
	var needs := game.needs
	return 3.0 * smoothstep(0.35, 0.05, needs.levels.sanity) + 1.5 * smoothstep(0.25, 0.0, needs.levels.rest) + 5.0 * (game.body.clumsy() - 1.0) + 4.0 * needs.drink.drunk()


func _process(delta: float) -> void:
	if _leaving:
		return
	_time += delta
	var survivor := game.survivor
	var left := survivor.direction != 0.0 or absf(survivor.velocity) > 5.0 or at != Vector2.INF and not survivor.is_acting()
	if left or game.is_seized() or game.level != _where or is_instance_valid(screen) and not screen.visible:
		stop()
		return
	_place()
	var shakes := Vector2(sin(_time * 7.1) + 0.6 * sin(_time * 4.3 + 1.0), sin(_time * 6.3 + 2.0) + 0.6 * sin(_time * 3.7)) / 1.6 * unsteady()
	var now := (game._mouse - position) / scale + shakes
	moved = now - hand
	hand = now
	if _finished >= 0.0:
		_finished -= delta
		if _finished < 0.0:
			_leaving = true
			if at != Vector2.INF and survivor.is_acting():
				survivor.let_go()
			queue_free()
			if on_done.is_valid():
				on_done.call()
			return
	else:
		by_key = Input.is_physical_key_pressed(KEY_E)
		if by_key:
			_slowly(delta)
		else:
			_work(delta)
	just_gripped = false
	queue_redraw()


## Beside the thing it is done to, or in front of the chest.
func _place() -> void:
	scale = Vector2.ONE * BagScreen.zoom_for(game.size)
	var survivor := game.survivor
	var lit := game.flashlight.on or game.is_lit_at(survivor.position if at == Vector2.INF else at)
	_light = move_toward(_light, 1.0 if lit else DIM, 0.05)
	var corner := game.screen.to_screen(survivor.position + Vector2(0, -14)) - PANEL * scale / 2.0
	if screen: # beside what is open
		corner.x = game.screen.to_screen(survivor.position).x - 24.0 * scale.x
	if at != Vector2.INF:
		var side := 1.0 if at.x >= survivor.world_x else -1.0
		corner = game.screen.to_screen(at) + Vector2(18.0 if side > 0.0 else -18.0 - PANEL.x, -PANEL.y / 2.0) * scale
	position = corner.clamp(Vector2(8, 8) * scale, game.size - (PANEL + Vector2(8, 8)) * scale).round()


## Everything belongs to the hands meanwhile.
func _input(event: InputEvent) -> void:
	if _leaving:
		return
	var click := event as InputEventMouseButton
	if click:
		get_viewport().set_input_as_handled()
		if click.button_index == MOUSE_BUTTON_LEFT:
			grips = click.pressed
			just_gripped = just_gripped or click.pressed
		elif click.pressed:
			_turn_over()
		return
	var key := event as InputEventKey
	if key and key.physical_keycode in [KEY_E, KEY_R, KEY_ESCAPE, KEY_X]:
		get_viewport().set_input_as_handled()
		if key.pressed and key.physical_keycode == KEY_ESCAPE:
			stop()


func _exit_tree() -> void:
	if current == self:
		current = null


# --- for the work itself ---

## How far the hand went round `middle` in this picture, in turns; clockwise is more than 0.
func went_round(middle: Vector2, delta: float) -> float:
	var before := hand - moved - middle
	var now := hand - middle
	if before.length() < 3.0 or now.length() < 3.0:
		return 0.0
	var turn := before.angle_to(now) / TAU
	_speed = lerpf(_speed, absf(turn) / maxf(delta, 0.001), 1.0 - exp(-delta * 9.0))
	return turn


## Turns in a second, evened out.
func speed() -> float:
	return _speed


func sound(what: String, loud: float, heard: float) -> void:
	var x := game.survivor.world_x if at == Vector2.INF else at.x
	game.sounds.play(what, game, x, loud)
	if heard > 0.0:
		game.noise.emit(game.survivor.position if at == Vector2.INF else at, heard)


func picture(what: String, place: Vector2, flipped := false) -> void:
	if not _art.has(what):
		_art[what] = load(PICTURES % what)
	var art: Texture2D = _art[what]
	var tone := Color(_light, _light, _light)
	if flipped:
		draw_texture_rect(art, Rect2(place.round() + Vector2(0, 0), Vector2(-art.get_width(), art.get_height())), false, tone)
	else:
		draw_texture(art, place.round(), tone)


func block(place: Rect2, color: Color) -> void:
	draw_rect(Rect2(place.position.round(), place.size), Color(color.r * _light, color.g * _light, color.b * _light, color.a))


## A line of single pixels, so that nothing in here is smoother than the rest of the game.
func stroke(from: Vector2, to: Vector2, color: Color, wide := 1.0) -> void:
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i in steps + 1:
		block(Rect2(from.lerp(to, float(i) / maxf(steps, 1.0)) - Vector2.ONE * floorf(wide / 2.0), Vector2.ONE * wide), color)


func _draw() -> void:
	draw_rect(Rect2(Vector2(2, 2), PANEL), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(Vector2.ZERO, PANEL), EDGE)
	draw_rect(Rect2(Vector2.ONE, PANEL - Vector2(2, 2)), CASE)
	_paint()
	if hint:
		var wide := BagScreen.FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(BagScreen.FONT, Vector2(roundf((PANEL.x - wide) / 2.0), PANEL.y - 4.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, BagScreen.DIM)
