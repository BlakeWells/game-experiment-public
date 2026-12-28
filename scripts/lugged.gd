class_name Lugged
extends Node2D
## A body that a convert drags along, seen in the picture. The convert bends down to it, takes hold of both ankles, or of both
## wrists when the head is nearer to where it goes, straightens up and pulls it along in jerks, walking backwards. What it holds
## stays in its claws, and all the rest of the body slides and sways behind as in Ragdoll. In the end it is put down, and keeps
## lying the way it was dragged. LooseBody draws the convert itself, ConvertHunt says when and where to.
##
## Bodies that are not made of pieces, like those from the day before, or in a bag, are held at their near end.

enum Part {BENDS, LIFTS, PULLS, LOWERS, RISES, OVER}
const TAKES := {Part.BENDS: 0.65, Part.LIFTS: 0.45, Part.LOWERS: 0.45, Part.RISES: 0.4}
## Where the claws are while it pulls, from its feet, and how far beside what it takes hold of it stands.
const HOLD := Vector2(40, -31)
const STANDS_OFF := 30.0
## How far it goes with one pull, and how uneven that is.
const PULL := 30.6
const JERKS := 0.6
## So soon what it holds is really in its claws, from where it lay.
const GRASPS := 0.12
## Let go of, a body comes to rest for at most so long. Then its picture is made, and it slides that long to where that lies.
const SETTLES := 1.1
const SLIDES := 0.25
## Through a door: it is pulled into the dark behind it, so far up in the picture, and comes out of it the same way.
const GOES_IN := 0.75
const DEEP := Vector2(34, -26)
const COMES_OUT := 0.45
## From the middle of a body in a bag to its end.
const BAG := 56.0
const HOLD_LOW := Vector2(38, -9)
const FEET := [Ragdoll.ANKLE, Ragdoll.FAR_ANKLE]
const WRISTS := [Ragdoll.PALM, Ragdoll.FAR_PALM]
const COLLAR := [Ragdoll.NECK, Ragdoll.NECK]

var part := Part.BENDS
var now := 0.0
## Which way it goes with it, 1 is to the right.
var goes := 1.0
## How far it has come with it.
var way := 0.0
var figure: KillFigure
var doll: Ragdoll
var _game: Game
var _level: Level
var _body: Carrion.Remains
var _by: Convert
var _side := 1.0
var _pose := {}
var _grip: Array = FEET
var _palms := PackedVector2Array()
var _held := false
var _holds_for := 0.0
var _free_for := -1.0
var _paints: KillFigure
var _picture: Image
var _done := 0
var _key := ""
var _off := Vector2.INF
var _slid := 0.0
var _in_for := -1.0
var _out_for := INF
var _last: PackedFloat32Array


## `moves` when it comes through a door with the body in its claws already.
static func begin(game: Game, body: Carrion.Remains, by: Convert, goes_to: float, moves := false) -> Lugged:
	var it := Lugged.new()
	it._game = game
	it._level = game.place_called(body.place)
	it._body = body
	it._by = by
	it.goes = goes_to
	if can_bend(body):
		it._cut_up(moves)
	if moves:
		it.part = Part.PULLS
	it._level.add_child(it)
	return it


## Whether this body is made of pieces and lies there open.
static func can_bend(body: Carrion.Remains) -> bool:
	return body.look.begins_with(Folk.LOOK) and body.body.bagged == "" and not body.body.covered and body.picture is Sprite2D and body.picture.visible


## Where it has to stand to take hold of that body and drag it that way.
static func spot_for(body: Carrion.Remains, goes_to: float) -> float:
	return _edge_of(body, goes_to) + goes_to * STANDS_OFF


static func _edge_of(body: Carrion.Remains, on: float) -> float:
	var picture := body.picture as Sprite2D
	if picture == null or not picture.visible:
		return body.x + on * BAG
	var box := picture.get_transform() * picture.get_rect()
	return (box.end.x - 8.0) if on > 0.0 else (box.position.x + 8.0)


func _init() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	add_to_group("alive")
	z_index = 1


# --- the body in pieces ----------------------------------------------------------------------------------------------------

func _cut_up(moves: bool) -> void:
	_pose = ShotLook.read(_body.look)
	var picture := _body.picture as Sprite2D
	_side = -1.0 if picture.flip_h else 1.0
	if moves: # it comes feet first, or whatever is left of them
		var head_ahead := _shape_of(_pose.pose)[Ragdoll.TRUNK] > 0.0
		picture.flip_h = head_ahead == (goes > 0.0)
		_side = -1.0 if picture.flip_h else 1.0
		_out_for = 0.0
		modulate.a = 0.0
	figure = Tumble.painter(_pose.about, _pose.pose, _pose.convert)
	add_child(figure)
	var shape := _shape_of(_pose.pose)
	shape[Ragdoll.X] = 0.0
	shape[Ragdoll.Y] = 0.0
	var slope := Corpse.slope_at(_level, _body.x) * _side if _level.is_on_stairs(_body.x) else 0.0
	for i in range(Ragdoll.TRUNK, Ragdoll.SIZE):
		shape[i] += slope
	figure.lay(shape)
	var lies := picture.get_transform() * picture.get_rect()
	position = Vector2(roundf(lies.get_center().x), _level.feet_y - roundf(_level.height_at(lies.get_center().x)))
	scale.x = _side
	var box := figure.box()
	shape[Ragdoll.X] = -box.get_center().x - (box.size.x / 2.0 * goes * _side if moves else 0.0)
	shape[Ragdoll.Y] = lies.end.y - position.y - box.end.y
	var head_at := shape[Ragdoll.X] + (figure.doll._cut.neck as Vector2).rotated(shape[Ragdoll.TRUNK]).x
	if figure.half == "upper" or figure.half == "" and (head_at - shape[Ragdoll.X]) * _side * goes > 0.0:
		_grip = COLLAR if figure.cuffed else WRISTS
	doll = Ragdoll.new()
	doll.curls = false
	doll.bound = figure.cuffed
	var low := maxf(lies.end.y - position.y, 4.0)
	var from := position
	doll.floor_at = func(ahead: float) -> float: return _level.feet_y - _level.height_at(from.x + ahead * _side) - from.y + low
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	doll.begin(figure.doll._cut, shape, Vector2.ZERO, [], dice)
	doll.lies_still()
	_last = shape
	figure.lay(shape)
	picture.visible = false


static func _shape_of(pose: String) -> PackedFloat32Array:
	if Ragdoll.is_name(pose):
		return Ragdoll.shape_of(pose)
	if KillFigure.LEFT.has(pose):
		return KillFigure.shape_left(pose)
	var shape := Ragdoll.shape_of(Tumble.ON_BACK)
	for i: int in [Ragdoll.UPPER, Ragdoll.FORE, Ragdoll.FAR_UPPER, Ragdoll.FAR_FORE]:
		shape[i] = 0.1
	if pose == "front": # the same, face down
		for i in range(Ragdoll.TRUNK, Ragdoll.SIZE):
			shape[i] = PI / 2.0
		shape[Ragdoll.UPPER] = PI
		shape[Ragdoll.FORE] = PI
		shape[Ragdoll.FAR_UPPER] = PI
		shape[Ragdoll.FAR_FORE] = PI
	return shape


## Where the claws have to go: what they take hold of, as long as they do not have it, in the room.
func wrists() -> PackedVector2Array:
	var found := PackedVector2Array()
	for i in 2:
		if doll:
			found.append(to_global(doll.spot(_grip[i])))
		else:
			var picture := _body.picture as Sprite2D
			var low := (picture.get_transform() * picture.get_rect()).end.y if picture and picture.visible else _level.feet_y + 14.0
			found.append(_level.to_global(Vector2(_edge_of(_body, goes), low - 9.0 - 3.0 * i)))
	return found


## Where it holds that from its own feet, and how low it has to stay bent for it.
func hold() -> Vector2:
	return HOLD if doll else HOLD_LOW


func stays_low() -> float:
	return 0.0 if doll else 0.55


## The claws are there now.
func holds(palms: PackedVector2Array) -> void:
	_palms = palms


# --- how far it is ------------------------------------------------------------------------------------------------------------

## How low it is bent, from 0 to 1, and how much of its weight hangs on the body.
func bends() -> float:
	match part:
		Part.BENDS: return smoothstep(0.0, 1.0, now / TAKES[part])
		Part.LIFTS: return 1.0 - smoothstep(0.0, 1.0, now / TAKES[part])
		Part.LOWERS: return smoothstep(0.0, 1.0, now / TAKES[part])
		Part.RISES: return 1.0 - smoothstep(0.0, 1.0, now / TAKES[part])
	return 0.0


func leans() -> float:
	match part:
		Part.LIFTS: return smoothstep(0.0, 1.0, now / TAKES[part])
		Part.PULLS: return 1.0
		Part.LOWERS: return 1.0 - smoothstep(0.0, 1.0, now / TAKES[part])
	return 0.0


func is_held() -> bool:
	return part in [Part.LIFTS, Part.PULLS, Part.LOWERS]


## It goes in jerks: fast with every pull, nearly still between two of them, and in the end as fast as ever.
func pace() -> float:
	return (1.0 - JERKS * cos(way / PULL * TAU)) / sqrt(1.0 - JERKS * JERKS)


func puts_down() -> void:
	if part == Part.PULLS or part == Part.LIFTS:
		part = Part.LOWERS
		now = 0.0


func is_going_down() -> bool:
	return part in [Part.LOWERS, Part.RISES]


## In a hurry, or because it died.
func drops() -> void:
	part = Part.OVER
	_held = false


## Where the body is by now, for everybody who looks for it.
func middle() -> float:
	if doll:
		return position.x + doll.spot(Ragdoll.HIPS).x * _side
	return _body.x


## Nothing more to see of it: the body itself lies there again.
func _is_needed() -> bool:
	return is_instance_valid(_by) and _by.does == Convert.Does.DRAGS and _by.own.lug == self and _by.is_here()


func _process(delta: float) -> void:
	if _in_for >= 0.0:
		_goes_in(delta)
		return
	if doll and part == Part.PULLS and is_instance_valid(_body.body) and _body.body.get_parent() != _level and is_instance_valid(_by) and _by.place == _body.place:
		_in_for = 0.0
		part = Part.OVER
		_by.own.lug = null
		if is_instance_valid(_body.picture):
			_body.picture.visible = true
		return
	if _out_for < COMES_OUT:
		if is_instance_valid(_by) and _by.passing: # still on the other side
			return
		_out_for += delta
		modulate.a = smoothstep(0.0, COMES_OUT, _out_for)
	if not is_instance_valid(_body.body) or not is_instance_valid(_body.picture) and doll or _body.body.get_parent() != _level or _body.body.bagged and doll:
		_leaves()
		return
	if part != Part.OVER and not _is_needed():
		drops()
	if part != Part.OVER:
		now += delta
		if TAKES.has(part) and now >= TAKES[part]:
			now = 0.0
			part = {Part.BENDS: Part.LIFTS, Part.LIFTS: Part.PULLS, Part.LOWERS: Part.RISES, Part.RISES: Part.OVER}[part]
	_held = is_held() and not _palms.is_empty()
	_holds_for = _holds_for + delta if _held else 0.0
	if doll == null:
		_slides()
		return
	if _off == Vector2.INF:
		_lives(delta)
	if is_held() or part == Part.BENDS:
		_free_for = -1.0
		return
	_free_for = maxf(_free_for, 0.0) + delta
	if _off != Vector2.INF:
		_comes_to_rest(delta)
	elif _paints:
		_paint()
	elif _free_for > SETTLES or _free_for > 0.3 and doll.is_still():
		_knows()


## The body itself is in the other place already.
func _goes_in(delta: float) -> void:
	_in_for += delta
	var pins := {}
	for i in 2:
		if i < _palms.size():
			pins[_grip[i]] = to_local(_palms[i] + DEEP * Vector2(goes, 1.0) * smoothstep(0.0, 0.5, _in_for))
	figure.lay(doll.live(delta, pins))
	var dark := smoothstep(0.1, 0.5, _in_for)
	modulate = Color(1.0 - 0.7 * dark, 1.0 - 0.7 * dark, 1.0 - 0.66 * dark, 1.0 - smoothstep(0.4, GOES_IN, _in_for))
	if _in_for >= GOES_IN:
		doll = null
		queue_free()


func _lives(delta: float) -> void:
	if _paints or _palms.is_empty() or part == Part.BENDS:
		return
	var pins := {}
	if _held:
		var tight := smoothstep(0.0, GRASPS, _holds_for)
		for i in 2:
			var to := to_local(_palms[i])
			pins[_grip[i]] = doll.spot(_grip[i]).lerp(to, maxf(0.15, tight))
	_last = doll.live(delta, pins)
	figure.lay(_last)


## In one piece: its end comes along with the claws, a little off the floor.
func _slides() -> void:
	var picture := _body.picture as Sprite2D
	if part == Part.OVER:
		if picture:
			picture.rotation = 0.0
			_body.body.lie_down(picture)
		_leaves()
		return
	if not _held:
		return
	var at := _level.to_local(_palms[0]).x
	_game.carrion.put(_body, _body.place, _body.x + (at - _edge_of(_body, goes)) * minf(1.0, _holds_for / GRASPS))
	if picture and picture.centered and not _level.is_on_stairs(_body.x):
		picture.rotation = -goes * 0.09 * leans()
		_body.body.lie_down(picture)


# --- what lies there afterwards -------------------------------------------------------------------------------------------------

func _knows() -> void:
	var x := roundf(middle())
	var slope := Corpse.slope_at(_level, x) * _side if _level.is_on_stairs(x) else 0.0
	var name_of := Ragdoll.name_of(_last, slope) if _pose.convert else Ragdoll.name_with(_last, slope, figure.bloody, figure.cuffed, Tumble.kind_of(_pose.pose))
	_key = ShotLook.key_of(_pose.about, name_of, _pose.convert)
	_paints = Tumble.painter(_pose.about, name_of, _pose.convert)
	_picture = Image.create_empty(Tumble.CANVAS.size.x, Tumble.CANVAS.size.y, false, Image.FORMAT_RGBA8)
	_done = 0


## One piece in each picture, so that nothing stops for it.
func _paint() -> void:
	if _done < KillFigure.FROM_BEHIND.size():
		_paints._add_to(_picture, KillFigure.FROM_BEHIND[_done], Tumble.CANVAS)
		_done += 1
		return
	_paints.paint_stumps(_picture, Tumble.CANVAS)
	var used := _picture.get_used_rect()
	Tumble._heads[_key] = Tumble._head_from(_paints, used)
	_paints.free()
	_paints = null
	var picture := _body.picture as Sprite2D
	picture.texture = ImageTexture.create_from_image(_picture.get_region(used))
	Folk.keep_lying(_key, picture.texture)
	_body.look = _key
	picture.flip_h = _side < 0.0
	picture.rotation = 0.0
	var from_hips := Vector2(used.get_center() + Tumble.CANVAS.position)
	var slope := Corpse.slope_at(_level, middle()) if _level.is_on_stairs(middle()) else 0.0
	var turned := (from_hips * Vector2(_side, 1.0)).rotated(slope)
	_body.beside = 0.0
	_game.carrion.put(_body, _body.place, roundf(middle() + turned.x))
	var lies := picture.position if picture.centered else picture.position + (picture.texture.get_size() / 2.0).rotated(picture.rotation)
	_off = (lies - (from_hips * Vector2(_side, 1.0)).rotated(picture.rotation) - position) * Vector2(_side, 1.0) - Vector2(_last[Ragdoll.X], _last[Ragdoll.Y])


func _comes_to_rest(delta: float) -> void:
	_slid += delta
	figure.position = _off * smoothstep(0.0, 1.0, _slid / SLIDES)
	if _slid >= SLIDES and part == Part.OVER:
		_leaves()


func _leaves() -> void:
	if is_instance_valid(_body.picture) and is_instance_valid(_body.body) and _body.body.bagged == "":
		_body.picture.visible = true
	doll = null
	queue_free()


## Whoever watches goes away, or it goes through a door: the body lies there the way it is.
func _exit_tree() -> void:
	if doll and _in_for < 0.0 and is_instance_valid(_body.picture) and is_instance_valid(_body.body):
		if _off == Vector2.INF and _body.body.get_parent() == _level:
			if _paints == null:
				_knows()
			while _paints:
				_paint()
		_body.picture.visible = _body.body.bagged == ""
	doll = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_paints):
		_paints.free()
