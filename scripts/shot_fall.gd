class_name ShotFall
extends Sprite2D
## Somebody who has been shot falls down. This is only what one sees of it: the body is in Carrion at once, with all that
## belongs to it, and stays hidden until they lie exactly where it is. So nothing can go wrong with somebody who is eaten,
## saved or left behind in the middle of it. The pictures are those of ShotLook.
##
## Each way to fall is a list of [seconds, picture, how far they are turned in degrees, how far on the way to where they
## come to lie]. Turning is about the hips, against the way they look, and the lowest part of them always touches the ground.

## Shot from the front: they stagger, hold the wound, their knees give way, and they roll onto their back.
const SLOWLY := [[0.0, "hit", 0, 0.0], [0.12, "hit", -5, 0.15], [0.2, "reels", -4, 0.35], [0.4, "holds", 0, 0.45], [0.78, "buckles", 0, 0.5],
	[0.98, "sinks", -4, 0.6], [1.12, "sinks", -30, 0.75], [1.24, "flops", -66, 0.9], [1.34, "back", -88, 1.0], [1.4, "back", -84, 1.0], [1.48, "back", -90, 1.0]]
## Thrown off their feet.
const AT_ONCE := [[0.0, "hit", 0, 0.0], [0.1, "hit", -10, 0.25], [0.18, "arches", -22, 0.45], [0.34, "flops", -62, 0.85], [0.44, "back", -88, 1.0], [0.5, "back", -83, 1.0], [0.6, "back", -90, 1.0]]
## Shot from behind: onto their face.
const AHEAD := [[0.0, "arches", 0, 0.0], [0.16, "arches", 6, 0.2], [0.34, "pitches", 8, 0.45], [0.52, "pitches", 34, 0.7], [0.68, "drops", 66, 0.9], [0.78, "front", 88, 1.0], [0.84, "front", 85, 1.0], [0.92, "front", 90, 1.0]]
## One of the converts: it tears at the air, goes down on its knees and over, and its claws twitch once or twice more.
const CONVERT := [[0.0, "hit", 0, 0.0], [0.12, "hit", -8, 0.2], [0.24, "reels", -6, 0.4], [0.5, "holds", 4, 0.5], [0.72, "buckles", 0, 0.55], [0.92, "sinks", -8, 0.65],
	[1.08, "sinks", -46, 0.85], [1.18, "flops", -88, 1.0], [1.24, "flops", -82, 1.0], [1.34, "back", -90, 1.0], [1.8, "back", -90, 1.0], [1.84, "flops", -90, 1.0], [1.96, "back", -90, 1.0], [2.5, "back", -90, 1.0], [2.54, "flops", -90, 1.0], [2.64, "back", -90, 1.0], [2.7, "back", -90, 1.0]]
## It was running at somebody, and slides on.
const CONVERT_AHEAD := [[0.0, "arches", 0, 0.0], [0.12, "arches", 8, 0.2], [0.24, "pitches", 14, 0.4], [0.38, "pitches", 42, 0.6], [0.5, "drops", 70, 0.76], [0.6, "front", 90, 0.86], [0.68, "front", 86, 0.93], [0.8, "front", 90, 0.98], [0.95, "front", 90, 1.0]]
## Down, but alive. They come to lie where they stood.
const WOUNDED := [[0.0, "hit", 0, 0.0], [0.12, "hit", -4, 0.0], [0.2, "holds", 2, 0.0], [0.45, "buckles", 0, 0.2], [0.62, "sinks", -4, 0.5], [0.76, "sinks", -36, 0.75], [0.86, "flops", -70, 0.95], [0.95, "hurt_1", -90, 1.0]]
const BREATHES := 0.7
## How often somebody is thrown off their feet instead of falling slowly.
const THROWN := 0.4
## How far from where they stood the middle of the body ends up: behind them, ahead of them, and ahead of a convert that ran.
const BACK := 24.0
const FORWARD := 30.0
const SLIDES := 84.0
## Half as long as anybody is who lies there, and a little more.
const HALF := 72.0
## How bad the picture of a convert is when it is hit. Nothing is left of that once it lies there.
const TORN := 0.9
## How far around the survivor pictures are made before anybody is hit, and seconds from one to the next.
const NEAR := 700.0
const EVERY := 0.05

static var _next := 0.0

var _look: ShotLook
var _keys: Array
var _level: Level
var _facing := 1.0
var _from_x := 0.0
## Where the hips are in the end, and the line on which they lie.
var _to := Vector2.ZERO
var _for := 0.0
var _landed := Callable()
var _body: Carrion.Remains
var _body_x := 0.0
var _clean := ShaderMaterial.new()
var _glitch: ShaderMaterial


func _init() -> void:
	centered = false
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	add_to_group("alive")
	_clean.shader = preload("res://shaders/turned_pixels.gdshader")
	material = _clean


# --- the dead ---------------------------------------------------------------------------------------------------------------

## Somebody of Folk is dead. Leaves their body, and shows how they fall if they were still on their feet.
static func leave(game: Game, one: Folk, by: Object) -> Carrion.Remains:
	if by is Convert:
		var torn: Carrion.Remains = by.kill.leave_body() if by.kill and by.kill.who == one else (null if one.is_shown() else ConvertKill.leave_unseen(game, one, by))
		if torn:
			return torn
	var side := one.facing if one.facing else 1.0
	var from: float = Alife.x_of(by) if by and game.alife.place_of(by) == one.place else NAN
	var stands := not one.does in [Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.SLEEPS] and game.mimic.grab.laid != one and one.low() <= 0.0
	var pose := "back"
	var x := one.x
	var lay := one.yields.is_lying()
	stands = stands and not one.yields.is_down()
	if one.stains.is_empty() or game.mimic.grab.laid == one: # nothing that bleeds
		pose = "limp"
	elif stands:
		pose = "front" if not is_nan(from) and signf(one.x - from) == side else "back"
		x += side * (FORWARD if pose == "front" else -BACK)
	elif lay:
		pose = "front"
	if one.is_shown() and Tumble.is_on():
		return _tumbles(game, one, by, from, side)
	if game.parasites.is_crushing(one):
		pose = "bites"
	x = _fits(game, one.place, one.x, x)
	var body := game.carrion.leave(one.place, x, ShotLook.key_of(one.data, pose), "folk:" + one.data.id)
	(body.picture as Sprite2D).flip_h = side < 0.0
	var falls := stands and pose != "limp" and one.is_shown()
	var way := signf(one.x - from) if not is_nan(from) and from != one.x else -side
	game.bullets.scars.died(one.place, x, way, by is Mimic, not falls)
	if falls:
		_play(game, body, ShotLook.of(one.data), AHEAD if pose == "front" else (AT_ONCE if randf() < THROWN else SLOWLY), one.x, side, way)
	return body


## The same as a Ragdoll, wherever they are and however they lie, stand or hang there.
static func _tumbles(game: Game, one: Folk, by: Object, from: float, side: float) -> Carrion.Remains:
	var blows := one.blows.felt(game, side)
	var way := signf(one.x - from) if not is_nan(from) and from != one.x else -side
	var is_held := game.mimic.grab.laid == one
	if blows.is_empty() and not is_held and (by is Mimic or by is Convert):
		blows.append([way * side * Tumble.CLAWS.x, Tumble.CLAWS.y])
	var bleeds := not one.stains.is_empty()
	if bleeds:
		game.bullets.scars.died(one.place, one.x, way, by is Mimic, false)
	return Tumble.begin(game, one, {about = one.data, id = "folk:" + one.data.id, blows = blows, bleeds = bleeds, blood = 3 * one.stains.size(),
		cuffed = one.yields.cuffed, headless = game.parasites.is_crushing(one), gun = one.data.gun if one._has_out(one.did_just_now()) else "", up = game.mimic.grab.held_up if is_held else 0.0})


static func leave_convert(game: Game, one: Convert) -> void:
	var side := one.facing if one.facing else 1.0
	var way := signf(one.x - one._hit_from) if not is_nan(one._hit_from) and one._hit_from != one.x else -side
	if one.is_shown() and one.low() <= 0.0 and Tumble.is_on():
		var blast := one.blows.blast(game)
		game.bullets.scars.died_of(blast, one.place, one.x, way, false)
		game.sounds.play_from(one.place, "convert_hurt", game, one.x, 0.5)
		var ahead := one.loose.speed if one.loose.visible else 0.0
		Tumble.begin(game, one, {about = one.looks(), convert = true, id = one.id_of(), shape = one.loose.shape(), speed = ahead, blows = one.blows.felt(game, side), blast = blast})
		return
	var ran: bool = one._clip == "run" and one.does != Convert.Does.STUNNED
	var pose := "front" if ran or way == side else "back"
	var x := _fits(game, one.place, one.x, one.x + side * ((SLIDES if ran else FORWARD) if pose == "front" else -BACK))
	var body := game.carrion.leave(one.place, x, ShotLook.key_of(one.looks(), pose, true), one.id_of())
	(body.picture as Sprite2D).flip_h = side < 0.0
	var falls := one.is_shown() and one.low() <= 0.0
	game.bullets.scars.died_of(one.blows.blast(game), one.place, x, way, not falls)
	if falls:
		game.sounds.play_from(one.place, "convert_hurt", game, one.x, 0.5)
		_play(game, body, ShotLook.of(one.looks(), true), CONVERT_AHEAD if pose == "front" else CONVERT, one.x, side, way)


## Not into a wall, and not through a closed door.
static func _fits(game: Game, place: String, from: float, to: float) -> float:
	var level := game.place_called(place)
	var space := level.space_around(from) if level.is_inside_tree() else Vector2(level.walk_from, level.walk_to)
	space = Vector2(maxf(space.x, level.walk_from), minf(space.y, level.walk_to))
	return roundf(clampf(to, space.x + HALF, space.y - HALF) if space.y - space.x > 2.0 * HALF else clampf(from, level.walk_from + 40.0, level.walk_to - 40.0))


static func _play(game: Game, body: Carrion.Remains, look: ShotLook, keys: Array, from_x: float, side: float, way: float) -> void:
	var fall := ShotFall.new()
	fall._body = body
	fall._body_x = body.x
	var picture := body.picture as Sprite2D
	picture.visible = false
	fall._landed = func() -> void:
		game.sounds.play_from(body.place, "lands", game, body.x, 0.7)
		game.bullets.scars.pool(body.place, body.x, way)
	fall._begin(body.body.get_parent() as Level, look, keys, from_x, side, (picture.get_transform() * picture.get_rect()))


## Falls, and lies there until this is freed. Whoever made it calls show_at() and breathe().
func wounded(level: Level, look: ShotLook, x: float, side: float) -> void:
	look.finish()
	var size := look.lies_in("hurt_1").size
	var low := minf(level.feet_y + clampf(size.y - Corpse.COVERS, Corpse.NEARER.x, Corpse.NEARER.y), level.floor_bottom - 3.0) - level.height_at(x)
	_begin(level, look, WOUNDED, x, side, Rect2(x - size.x / 2.0, low - size.y, size.x, size.y))


## `lies` is the picture of the body in the place.
func _begin(level: Level, look: ShotLook, keys: Array, from_x: float, side: float, lies: Rect2) -> void:
	look.finish()
	_look = look
	_keys = keys
	_level = level
	_facing = side
	_from_x = from_x
	texture = look.sheet
	hframes = ShotLook.COLUMNS
	vframes = look.rows()
	var last: Array = keys[-1]
	var box := look.lies_in(last[1])
	var hips: Vector2 = look.hips[last[1]]
	_to = Vector2(lies.get_center().x + side * (hips.rotated(deg_to_rad(last[2])) - box.get_center()).x, lies.end.y)
	if look.is_convert:
		_glitch = ShaderMaterial.new()
		_glitch.shader = preload("res://shaders/mimic.gdshader")
		_glitch.set_shader_parameter("grid", Vector2(hframes, vframes))
		_glitch.set_shader_parameter("head", Vector2(20.0, 76.0))
		_glitch.set_shader_parameter("sinks", 0.0)
	level.add_child(self)
	show_at(0.0)


func _process(delta: float) -> void:
	if _body == null:
		return
	_for += delta
	var there := is_instance_valid(_body.body) and is_instance_valid(_body.picture) and _body.body.get_parent() == _level and absf(_body.x - _body_x) < 1.0
	var last: float = _keys[-1][0]
	if _landed.is_valid() and there and (_for >= last or absf(_key(_for)[1]) > 80.0):
		var landed := _landed
		_landed = Callable()
		landed.call()
	if there and _for < last:
		show_at(_for)
		return
	if is_instance_valid(_body.picture):
		_body.picture.visible = true
	_body = null
	queue_free()


## Left behind in the middle of it: they lie there.
func _exit_tree() -> void:
	if _body and is_instance_valid(_body.picture):
		_body.picture.visible = true
		if _landed.is_valid():
			_landed = Callable()


## The picture, degrees and way at that moment.
func _key(time: float) -> Array:
	var i := 0
	while i < _keys.size() - 2 and time >= _keys[i + 1][0]:
		i += 1
	var one: Array = _keys[i]
	var next: Array = _keys[i + 1]
	if time >= next[0]:
		return [next[1], float(next[2]), next[3]]
	var part := inverse_lerp(one[0], next[0], time)
	return [one[1], lerpf(one[2], next[2], part), lerpf(one[3], next[3], part)]


func show_at(time: float) -> void:
	var now := _key(time)
	_put(now[0], now[1], now[2])
	if _glitch:
		var torn := TORN * (1.0 - smoothstep(0.15, 0.75, time)) * PixelLight.restless
		_glitch.set_shader_parameter("amount", torn)
		material = _glitch if torn > 0.05 else _clean


## Wounded and on the floor.
func breathe(time: float) -> void:
	_put("hurt_1" if fmod(time, BREATHES * 2.0) < BREATHES else "hurt_2", -90.0, 1.0)


func _put(pose: String, degrees: float, way: float) -> void:
	frame = _look.number(pose)
	var hips: Vector2 = _look.hips[pose]
	var turn := deg_to_rad(degrees)
	if absf(degrees) < 89.0:
		turn = snappedf(turn, Arms.STEP)
	var lowest := -INF
	for spot: Vector2 in _look.outlines[pose]:
		lowest = maxf(lowest, (spot - hips).rotated(turn).y)
	var x := roundf(lerpf(_from_x + _facing * (hips.x - ShotLook.MIDDLE), _to.x, way))
	# Whoever lies there lies nearer to the viewer than anybody stands.
	var ground := lerpf(_level.feet_y - _level.height_at(x), _to.y, sin(minf(absf(turn), PI / 2.0)))
	position = Vector2(x, roundf(ground - lowest))
	offset = -hips
	scale = Vector2(_facing, 1.0)
	rotation = turn * _facing
	z_index = 1 if absf(degrees) > 20.0 else 0


# --- ahead of time ------------------------------------------------------------------------------------------------------------

## The pictures of those near the survivor, one after the other, so that nothing stops when a shot falls.
static func prepare(game: Game) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next:
		return
	_next = now + EVERY
	ConvertKill.prepare(game)
	var all: Array = game.alife.alive() + game.converts.alive()
	for man in game.squad.everybody():
		if man.is_shown() and KillFigure.prepare(Fallen.about_of(man.look)):
			return
	for one: Folk in game.alife.alive(): # what everybody falls in comes first
		if one.is_shown() and absf(one.x - game.survivor.world_x) < NEAR and KillFigure.prepare(one.data):
			return
	for one: Person in all:
		if one is TurnedSoldier or not one.is_shown() or absf(one.x - game.survivor.world_x) > NEAR:
			continue
		if not ShotLook.of(one.looks() if one is Convert else (one as Folk).data, one is Convert).step():
			return
