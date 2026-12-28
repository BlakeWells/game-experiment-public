class_name Melting
extends RefCounted
## A dead convert does not rot, it melts. A day after it died there is only a puddle left of it. One sees it coming: for hours it
## sinks in, and in the last minutes it runs apart. Nobody can eat, bag or drag a puddle, and it gives off no gas. What the
## convert carried lies in it.

## Hours from its death to the puddle, from when on it sinks in, and when it lets go.
const TAKES := 24.0
const SINKS_FROM := 12.0
const RUNS_FOR := 0.1
## How far it has sunk before that.
const SUNK := 0.4
const LOOKS := 0.2
const SIZE := Vector2i(150, 20)
const INKS := [Color("12080b"), Color("1f0b10"), Color("301016"), Color("4a171c"), Color("7a3436")]

## When each of them died, in hours since the beginning, by the id in Carrion.
var died := {}
var _game: Game
var _to_look := 0.0
var _heard := {}


func _init(game: Game) -> void:
	_game = game


## The clock may have jumped ahead since the last time.
func run(delta: float) -> void:
	_to_look -= delta
	if _to_look > 0.0:
		return
	_to_look = LOOKS
	var now := _game.traces.now()
	for one in _game.carrion.all():
		if not one.body.was_convert:
			continue
		var since: float = now - died.get_or_add(one.id, now)
		var was := one.body.melts
		one.body.melts = how_far(since)
		if one.body.melts > SUNK and was < 1.0 and was > 0.0 and one.place == _game.shown_place():
			if not _heard.has(one.id):
				_heard[one.id] = true
				_game.sounds.play_from(one.place, "squelch_0", _game, one.x, 0.6)
			elif one.body.melts >= 1.0:
				_game.sounds.play_from(one.place, "squelch_1", _game, one.x, 0.6)
		if one.body.melts >= 1.0 and not one.body.is_puddle():
			_game.undertaking.gives_up(one)
			one.body.become_puddle()


## From 0 to 1.
static func how_far(hours: float) -> float:
	if hours >= TAKES:
		return 1.0
	var lets_go := TAKES - RUNS_FOR
	return SUNK * smoothstep(SINKS_FROM, lets_go, hours) + (1.0 - SUNK) * smoothstep(lets_go, TAKES, hours)


static var _puddle: ImageTexture

## The same one for all of them. The middle is the thickest, and something of what it was still lies in there.
static func puddle() -> Texture2D:
	if _puddle:
		return _puddle
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var edge := FastNoiseLite.new()
	edge.seed = 5
	edge.frequency = 0.05
	var middle := Vector2(SIZE) / 2.0
	for y in SIZE.y:
		for x in SIZE.x:
			var off := (Vector2(x, y) + Vector2(0.5, 0.5) - middle) / middle
			var deep := 1.0 - off.length() + 0.22 * edge.get_noise_2d(x, y * 3.0) - 0.08
			if deep <= 0.0:
				continue
			var wave := edge.get_noise_2d(x * 2.2 + 90.0, y * 9.0)
			var ink := 0 if deep < 0.07 else (3 if wave > 0.24 else (2 if wave > 0.02 else 1))
			if ink > 1 and wave > 0.34 and y < SIZE.y / 2: # wet
				ink = 4
			image.set_pixel(x, y, INKS[ink])
	for bone: Array in [[Vector2(48, 9), Vector2(57, 7)], [Vector2(50, 12), Vector2(60, 12)], [Vector2(96, 8), Vector2(104, 10)]]: # claws
		var steps := int((bone[1] as Vector2).distance_to(bone[0]))
		for i in steps + 1:
			var at := Vector2i((bone[0] as Vector2).lerp(bone[1], float(i) / steps))
			image.set_pixelv(at, Color("b7aa86") if i < steps - 2 else Color("6d6450"))
			image.set_pixelv(at + Vector2i(0, 1), Color("453b30"))
	_puddle = ImageTexture.create_from_image(image)
	return _puddle


func to_save() -> Dictionary:
	return died.duplicate()


func from_save(kept: Dictionary) -> void:
	died = kept.duplicate()
	_heard.clear()
	_to_look = 0.0
