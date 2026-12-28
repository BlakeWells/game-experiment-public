class_name Climb
extends Control
## Climbing along a rope of sheets from one balcony to the next, hand over hand. Every move takes some grip,
## and holding still with no key down gives it back. A gust makes it worse for a moment; the rope swings harder
## just before. With no grip left the survivor slides, and has one short chance to grab hold again.

## From one balcony to the one below, in pixels.
const STOREY := 250.0
## Feet over the lower railing.
const DOWN := 232.0
## At the top the hands are on the railing, where the rope begins. Nobody climbs higher than that.
const TOP := 38.0
## One hand past the other.
const HAND := 13.0
const SECONDS := 0.42
## Somebody rested gets all the way up without a stop. With every bit of tiredness it takes more grip, and resting gives back less.
const COSTS := 0.036
const UP_COSTS := 1.2
const RESTS := 0.2
const GUST_COSTS := 1.6
const TIRED := 1.3
const TIRED_GRIP := 0.4
const WARNS := 1.1
const GUST_LASTS := 1.7
const SLIDES := 150.0
const CHANCE := 0.85
## Falling from no higher than this ends on the balcony below, with a hurt leg.
const SAFE := 62.0
## The hands in the pictures, from the middle of the body, and how far above the feet they hold the rope.
const ROPE_IN_HAND := 5.0
const HANDS := 50.0
const PICTURES := [1, 2, 3, 2]

## Known after the first time.
static var _knows := false

var grip := 1.0
## For development scenes, which play without keys.
var steered := 0.0
## How far down, from 0 to DOWN.
var lower := 0.0
var _game: Game
var _step := 0
var _move := 0.0
var _way := 0.0
var _gust := 6.0
var _slips := -1.0
var _switching := false
var _over := false
## Whoever slid has their injury already.
var _was_hurt := false


## `way` is 1 for down and -1 for up.
static func start(game: Game, way: float) -> Climb:
	var climb := Climb.new()
	climb._game = game
	climb.lower = TOP if way > 0.0 else DOWN
	climb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	climb.grip = 1.0 - TIRED_GRIP * climb._tired()
	game.add_child(climb)
	game.move_child(climb, game.label.get_index())
	game.survivor.facing = -1.0
	climb._hang()
	if not _knows:
		_knows = true
		game.say("Hand over hand. Rest before my fingers give out.")
	return climb


func is_slipping() -> bool:
	return _slips >= 0.0


func labels() -> Array:
	return [["E", "Grab hold"]] if is_slipping() else [["S", "Down"]] + ([["W", "Up"]] if RopeStrength.can(false) else []) + [["", "Let go of the keys to rest"]]


## From 0, rested, to 1: too little sleep, or too little to eat the day before.
func _tired() -> float:
	return maxf(_game.needs.vitals.fatigue, smoothstep(0.65, 0.05, _game.needs.levels.rest))


## What makes the hands weaker: no sleep above all, hurt arms, drink.
func _burden() -> float:
	var needs := _game.needs
	return Careers.much("climb") * (1.0 + 0.45 * (_game.body.clumsy() - 1.0) + 0.4 * needs.drink.drunk() + TIRED * _tired() + (0.06 if _game.inventory.worn[Item.SLOTS.find("bag")] else 0.0))


func _process(delta: float) -> void:
	if _over:
		return
	_blow(delta)
	if is_slipping():
		_slide(delta)
	elif not _switching:
		climb_on(_game._held(KEY_S, KEY_DOWN) - _game._held(KEY_W, KEY_UP) if _game.keys_work else steered, delta)
	if _over:
		return
	_hang()
	scale = Vector2.ONE * _game._text_scale
	position = (_game.screen.to_screen(_game.survivor.position + Vector2(0, -78)) - Vector2(BreathBar.WIDTH / 2.0, 0) * scale).round()
	queue_redraw()


## One frame of moving down (1), up (-1) or resting (0).
func climb_on(wanted: float, delta: float) -> void:
	if wanted < 0.0 and not RopeStrength.can(false): # there is only one way for them
		wanted = 0.0
	if _move <= 0.0:
		_way = wanted
		if _way == 0.0:
			if _gust > 0.0:
				grip = minf(1.0, grip + RESTS * delta / _burden())
			return
		_move = SECONDS
		_step += 1
		Stats.practise(_game, "climb")
		Stats.practise(_game, "pull")
		_game.sounds.play("soft", _game, _game.survivor.world_x, 0.2)
	_move -= delta
	lower = clampf(lower + _way * HAND * delta / SECONDS, TOP, DOWN)
	grip -= COSTS * delta / SECONDS * _burden() * (UP_COSTS if _way < 0.0 else 1.0) * (GUST_COSTS if _gust < 0.0 else 1.0)
	if grip <= 0.0:
		grip = 0.0
		_slips = 0.0
		_game.sounds.play("soft", _game, _game.survivor.world_x, 0.7)
	elif lower >= DOWN and _way > 0.0 or lower <= TOP and _way < 0.0:
		_arrive()


func _blow(delta: float) -> void:
	_gust -= delta
	if _gust < -GUST_LASTS:
		_gust = randf_range(5.0, 9.0)
	var rope := _rope()
	if rope:
		rope.swing = lerpf(rope.swing, 7.0 if _gust < WARNS else 2.2, 1.0 - exp(-delta * 2.0))


func _slide(delta: float) -> void:
	lower = minf(lower + SLIDES * minf(delta, CHANCE - _slips), DOWN) # no further in a long frame than in short ones
	_slips += delta
	if lower >= DOWN: # the railing below stops it
		_was_hurt = true
		_slips = -1.0
		_game.body.hurt("left_leg" if randf() < 0.5 else "right_leg", "sprain")
		_game.noise.emit(_game.survivor.position, 0.7)
		_game.say("My leg.")
		_arrive()
	elif _slips >= CHANCE:
		_over = true
		if DOWN - lower < SAFE:
			lower = DOWN
			_was_hurt = true
			_game.body.hurt("left_leg" if randf() < 0.5 else "right_leg", "fracture")
			_game.noise.emit(_game.survivor.position, 0.9)
			_over = false
			_slips = -1.0
			_arrive()
		else:
			_game.fall()


## E, or a click, in the moment of sliding.
func grab_hold() -> void:
	if not is_slipping() or _over:
		return
	_slips = -1.0
	_was_hurt = true
	_move = 0.0
	grip = 0.35
	_game.body.hurt("left_arm" if randf() < 0.5 else "right_arm", "burn")
	_game.noise.emit(_game.survivor.position, 0.3)
	_game.say("Got it. My hands are burning.")


## In the picture. Halfway the view changes to the other balcony.
func _hang() -> void:
	var below := lower > STOREY / 2.0
	if below != _game.is_at_lower_end and not _switching:
		_switch(below)
	var rope := _rope()
	var at := lower - (STOREY if _game.is_at_lower_end else 0.0)
	var y := _game.survivor.ground() + at
	_game.survivor.hang(PICTURES[_step % PICTURES.size()], at, SheetRope.X + ROPE_IN_HAND + (rope.sways(y) if rope else 0.0))
	if rope:
		rope.held = _game.survivor.ground() + at - HANDS


func _rope() -> SheetRope:
	return _game.level.get_node_or_null("SheetRope") as SheetRope


func _switch(below: bool) -> void:
	_switching = true
	await _game.climb_past(below)
	_switching = false


func _arrive() -> void:
	_over = true
	if _rope():
		_rope().held = INF
	if _switching: # only after a very quick slide
		await get_tree().create_timer(0.3).timeout
	_game.end_climb()
	if lower >= DOWN and not _was_hurt:
		RopeStrength.land(_game)
	queue_free()


func _draw() -> void:
	var weak := grip < 0.3
	draw_rect(Rect2(0, 0, BreathBar.WIDTH, 2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(0, 0, roundf(BreathBar.WIDTH * grip), 2), Color("a8483c") if weak else Color("c8ad84"))
