class_name Tumble
extends Node2D
## Whoever dies falls as a Ragdoll, people as well as converts. Like ShotFall this is only what one sees of it: the body is in Carrion at once, where the
## fall will end, and stays hidden until then. The fall is worked out ahead of what one sees, a part of it in every picture, and
## then the picture of the body is made out of the last shape, one piece at a time. So nothing stops when several fall at once.

## How much of it a bullet gives them, in pixels a second, and how much of that goes up. Pellets of one shot count together, and
## fewer of them hit from afar.
const PUSH := Vector2(130.0, 25.0)
const BLAST := Vector2(470.0, 190.0)
## A convert that a shell finishes off is thrown this fast, and up. Of its own speed only a part is left.
const THROWN := Vector2(200.0, 205.0)
const KEEPS := 0.15
## What its chest gets on top of that, so that it goes head first.
const CHEST := [250.0, 60.0]
## The glitch hides less of it as long as it flies.
const TORN_THROWN := 0.55
## What the claws of the Mimic or of a convert give.
const CLAWS := Vector2(300.0, 90.0)
const BLAST_FAR := 420.0
const BLAST_LEFT := 0.35
## Of a hit so long ago nothing is left.
const FORGOTTEN := 0.25
## Room to the wall for the thickest part of them.
const WALL := 4.0
## So many steps of the fall before the first picture, and in each one after that.
const FIRST := 12
const STEPS := 16
const FROM_BEHIND := KillFigure.FROM_BEHIND
## Around the hips, for the picture of them.
const CANVAS := Rect2i(-125, -125, 250, 250)
const CURL := 0.6
## Flat on the back, for a game that is saved before it is known how they lie there.
const ANYHOW := "fell -40 -36 -70 -10 -40 -60 -20 -40 60 100 70 90"
## The same for people.
const ON_BACK := "fell -39 -37 -44 -37 -36 -44 -30 -30 30 50 20 40"
## How wide a bed is from the middle of whoever lies in it, and how far below that the mattress is.
const BED := 75.0
const IN_BED := 19.0
## How much of a hit goes on to the gun in their hands.
const GUN_FEELS := 0.35
## Arms and hands of people are only a little bent when they lie there.
const RESTS := 0.25
## How badly it is torn while it falls: it gets a little less, and stays.
const TEARS := 1.4
const TORN := 1.2
## Things in a room that somebody can fall onto, and how far down in their picture that is.
const SOFT := {"sofa": 0.42, "sofa_lux": 0.42, "armchair": 0.45, "lounge_chair": 0.5, "bed": 0.45, "double_bed": 0.45, "bed_metal": 0.45, "bed_red": 0.45}
const HARD := ["dining", "dining_small", "dining_lux", "table_lux", "coffee_table", "work_table", "desk", "desk_student", "desk_lux", "workbench", "pool_table"]
const LOWEST := 8.0
## What is left without a head looks like after this kind of kill.
const HEADLESS := "bites"

var figure := KillFigure.new()
var _about := {}
var doll: Ragdoll
var now := 0.0
var _game: Game
var _level: Level
var _side := 1.0
var _body: Carrion.Remains
var _body_x := 0.0
var _picture: Image
var _paints: KillFigure
var _done := 0
## From where the last shape is drawn to where the picture will lie.
var _off := Vector2.ZERO
var _is_known := false
var _drop := 0.0
var _landed := false
var _slope := 0.0
var _is_convert := false
var _bleeds := true
var _torn := TORN
var _blood := 0
## The bed they died in, as one of Ragdoll.tops, or empty.
var _mattress := []


## Whether the dead fall like this at all. See Cast.
static func is_on() -> bool:
	return Cast.of("convert", "ragdoll") > 0.0


## Whoever dies in the picture. `dead` says how: about = who that is, as in Folk.data, id = that of the body, blows = as Ragdoll
## wants them, and for a convert also convert = true, shape = how it is right now and speed = how fast it moves ahead. For everybody
## else Stance finds that out, and there can be bleeds, blood = how much of it is on them, cuffed, gun = what they had in their
## hands, headless, and up = how far off the ground they are held. A convert with blast = that of Blows is thrown, see BlownAway.
static func begin(game: Game, one: Person, dead: Dictionary) -> Carrion.Remains:
	var it := Tumble.new()
	it._game = game
	it._side = one.facing if one.facing else 1.0
	it._level = game.place_called(one.place)
	it._is_convert = dead.get("convert", false)
	it._about = dead.about
	it._bleeds = dead.get("bleeds", true)
	it._blood = clampi(dead.get("blood", 0), 0, KillFigure.STAINS.size())
	it.figure.cuffed = dead.get("cuffed", false)
	it.figure.has_head = not dead.get("headless", false)
	if not it.figure.has_head:
		it._blood = KillFigure.STAINS.size()
	it.position = Vector2(roundf(one.x), it._level.feet_y - roundf(it._level.height_at(one.x)))
	it.figure.dress(it._about, it._is_convert)
	it.figure.bloody = mini(6 + one.stains.size(), KillFigure.SPLASHES.size()) if it._is_convert else it._blood
	if it._is_convert and not dead.has("shape"):
		dead.merge(Stance.of_turned(one as TurnedSoldier, it.figure))
	if not it._is_convert:
		dead.merge(Stance.of(one as Soldier, it.figure, dead.get("up", 0.0)))
		it._side = dead.side
		if dead.bed:
			it.position.x = roundf(dead.bed.at.x)
			dead.shape[Ragdoll.Y] = dead.bed.at.y - it.position.y
			it._mattress = [-BED, BED, dead.bed.at.y + IN_BED - it.position.y]
	it.scale.x = it._side
	var blast: float = dead.get("blast", 0.0)
	var up := 0.0
	if blast:
		dead.speed = dead.speed * KEEPS + blast * it._side * THROWN.x
		dead.blows = [[signf(blast) * it._side * CHEST[0], CHEST[1]]]
		up = THROWN.y * absf(blast)
		it._torn = TORN_THROWN
	it.doll = it._falls(dead.shape, Vector2(dead.speed, -up), dead.blows)
	var key := ShotLook.key_of(it._about, ANYHOW if it._is_convert else Ragdoll.name_with(Ragdoll.shape_of(ON_BACK), 0.0, it._blood, it.figure.cuffed, "" if it.figure.has_head else HEADLESS), it._is_convert) # until it is known how
	Folk.keep_lying(key, PlaceholderTexture2D.new())
	it._body = game.carrion.leave(one.place, ShotFall._fits(game, one.place, it.position.x, it.position.x), key, dead.id)
	Folk.forget_lying(key)
	(it._body.picture as Sprite2D).flip_h = it._side < 0.0
	it._body.picture.visible = false
	it._body_x = it._body.x
	it.doll.go_on(FIRST)
	it._level.add_child(it)
	it._show(0.0)
	if blast:
		BlownAway.begin(game, it._level, it, blast)
	if dead.get("gun", ""):
		var push: Vector2 = Vector2(dead.speed, -40.0) + dead.blows.reduce(func(all: Vector2, blow: Array) -> Vector2: return all + Vector2(blow[0], -blow[1]) * GUN_FEELS, Vector2.ZERO)
		DroppedGun.leave(game, it._level, it._body, dead.gun, it.position + (it.figure._front.position + it.figure.near) * Vector2(it._side, 1.0), it._side, (push + Vector2(randf_range(20.0, 80.0), -randf_range(20.0, 90.0))) * Vector2(it._side, 1.0))
	return it._body


func _init() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	add_to_group("alive")
	add_to_group("tumbles")
	add_child(figure)


func _falls(shape: PackedFloat32Array, speed: Vector2, blows: Array) -> Ragdoll:
	var one := Ragdoll.new()
	var x := position.x
	var y := position.y
	one.floor_at = func(ahead: float) -> float: return _level.feet_y - _level.height_at(x + ahead * _side) - y
	var room := _level.space_around(x) if _level.is_inside_tree() else Vector2(_level.walk_from, _level.walk_to)
	room = Vector2(maxf(room.x, _level.walk_from) - WALL, minf(room.y, _level.walk_to) + WALL)
	if _mattress:
		room = Vector2(maxf(room.x, x - BED), minf(room.y, x + BED)) # nobody is thrown out of their bed
	one.space = Vector2(room.x - x, room.y - x) if _side > 0.0 else Vector2(x - room.y, x - room.x)
	one.tops = _tops(x) if _mattress.is_empty() else [_mattress]
	one.curls = _is_convert
	one.bound = figure.cuffed
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	one.begin(figure.doll._cut, shape, speed, blows, dice)
	return one


## What stands around there, as Ragdoll wants it.
func _tops(x: float) -> Array:
	var all := []
	for node in _level.get_children():
		var sprite := node as Sprite2D
		if sprite == null or not sprite.visible or sprite.texture == null or absf(sprite.position.x - x) > 400.0:
			continue
		var what := Hauling.picture_of(sprite)
		if not SOFT.has(what) and not what in HARD:
			continue
		var box := Hauling.box_of(sprite)
		var top := box.position.y + box.size.y * float(SOFT.get(what, 0.0)) - position.y
		if top > -LOWEST:
			continue
		var from := (box.position.x - x) * _side
		var to := (box.end.x - x) * _side
		all.append([minf(from, to) + 6.0, maxf(from, to) - 6.0, top])
	return all


# --- what is left ----------------------------------------------------------------------------------------------------------

## Now it is known how they will lie there, and where.
func _knows() -> void:
	var last := doll.shapes[-1]
	var x := position.x + last[Ragdoll.X] * _side
	_slope = Corpse.slope_at(_level, x) * _side if _level.is_on_stairs(x) else 0.0
	x = roundf(x)
	var pose := Ragdoll.name_of(last, _slope) if _is_convert else Ragdoll.name_with(last, _slope, _blood, figure.cuffed, "" if figure.has_head else HEADLESS)
	var key := ShotLook.key_of(_about, pose, _is_convert)
	_paints = painter(_about, pose, _is_convert)
	_picture = Image.create_empty(CANVAS.size.x, CANVAS.size.y, false, Image.FORMAT_RGBA8)
	_body.look = key
	_body.body.raised = _above_floor(last)


## How far the lowest part of them is off the floor, for whoever lies on something.
func _above_floor(shape: PackedFloat32Array) -> float:
	figure.lay(shape)
	var box := figure.box()
	var ground: float = doll.floor_at.call(box.get_center().x)
	var gap := ground - box.end.y
	return roundf(gap) if gap > LOWEST and doll.tops.any(func(top: Array) -> bool: return box.end.x > top[0] and box.position.x < top[1]) else 0.0


## Somebody who lies like that, ready to be painted. The hips are in the middle of CANVAS.
static func painter(about: Dictionary, pose: String, convert: bool) -> KillFigure:
	var one := KillFigure.new()
	one.dress(about, convert)
	if convert:
		one.turn_grey()
		one.curls = CURL
		one.bloody = 9
	else:
		var more := Ragdoll.more_in(pose)
		one.curls = RESTS
		one.bloody = more[0]
		one.cuffed = more[1]
		var kind := kind_of(pose)
		if kind:
			one.bloody = KillFigure.STAINS.size()
			one.tear(kind)
	one.lay(Ragdoll.shape_of(pose))
	return one


## How a convert tore somebody apart who lies there like that, one of KillMoves.KINDS, or "".
static func kind_of(pose: String) -> String:
	return pose if pose in KillMoves.KINDS else (Ragdoll.more_in(pose)[2] as String if Ragdoll.is_name(pose) else "")


## All of it at once, for a body from a save.
static func picture_of(about: Dictionary, pose: String, convert: bool) -> ImageTexture:
	var one := painter(about, pose, convert)
	var image := Image.create_empty(CANVAS.size.x, CANVAS.size.y, false, Image.FORMAT_RGBA8)
	for part: String in FROM_BEHIND:
		one._add_to(image, part, CANVAS)
	one.paint_stumps(image, CANVAS)
	var used := image.get_used_rect()
	_heads[ShotLook.key_of(about, pose, convert)] = _head_from(one, used)
	one.free()
	return ImageTexture.create_from_image(image.get_region(used))


static var _heads := {}

static func _head_from(figure_lying: KillFigure, used: Rect2i) -> Vector2:
	var head := figure_lying.doll._sprites.head as Sprite2D
	return head.transform * KillFigure.FACE - Vector2(CANVAS.position + used.position)


## Where the face is in the picture of a dead one. In the drawn poses it is on the left, or on the right face down.
static func head_in(look: String, picture: Texture2D) -> Vector2:
	if _heads.has(look):
		return _heads[look]
	var size := picture.get_size()
	var is_front: bool = look.begins_with(Folk.LOOK) and ShotLook.read(look).pose == "front"
	_heads[look] = Vector2(size.x - 16.0 if is_front else 16.0, size.y * 0.5)
	return _heads[look]


## A part of the fall, or one piece more of the picture.
func _paint() -> void:
	if _is_known:
		return
	if not doll.is_over:
		doll.go_on(STEPS)
		if doll.is_over and _is_there():
			_knows()
		return
	if _paints == null: # somebody has already moved it
		_is_known = true
		return
	if _done < FROM_BEHIND.size():
		_paints._add_to(_picture, FROM_BEHIND[_done], CANVAS)
		_done += 1
		return
	_is_known = true
	_paints.paint_stumps(_picture, CANVAS)
	_heads[_body.look] = _head_from(_paints, _picture.get_used_rect())
	_paints.free()
	if not is_instance_valid(_body.picture):
		return
	var used := _picture.get_used_rect()
	var picture := _body.picture as Sprite2D
	picture.texture = ImageTexture.create_from_image(_picture.get_region(used))
	Folk.keep_lying(_body.look, picture.texture)
	var middle := Vector2(used.get_center() + CANVAS.position) # from the hips to the middle of it
	var last := doll.shapes[-1]
	if not _is_there():
		_body.body.lie_down(picture)
		return
	var raised := _body.body.raised
	var x := roundf(position.x + (last[Ragdoll.X] + middle.rotated(_slope).x) * _side)
	_game.carrion.put(_body, _body.place, x)
	_body.moved = false
	if raised > 0.0:
		_body.body.raised = raised
		_body.body.lie_down(picture)
	_body_x = _body.x
	# The hips in the picture as it lies there, and in the last shape.
	var hips := picture.position + (Vector2(-middle.x * _side, -middle.y)).rotated(picture.rotation)
	_off = (hips - position) * Vector2(_side, 1.0) - Vector2(last[Ragdoll.X], last[Ragdoll.Y])


func _is_there() -> bool:
	return is_instance_valid(_body.body) and is_instance_valid(_body.picture) and _body.body.get_parent() == _level and absf(_body.x - _body_x) < 1.0


# --- every frame --------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _body == null: # over
		return
	now += delta
	_paint()
	if not _is_there() or now >= doll.lasts() and _is_known:
		_ends()
		return
	if not _landed and doll.lands_at >= 0.0 and now >= doll.lands_at:
		_lands()
	_show(delta)


## Where the hips are now, in the place.
func hips() -> Vector2:
	var shape := doll.at(now)
	return position + Vector2(shape[Ragdoll.X] * _side, shape[Ragdoll.Y])


## How fast it moves to the right.
func goes() -> float:
	return (doll.at(now)[Ragdoll.X] - doll.at(now - 0.05)[Ragdoll.X]) * _side / 0.05 if now > 0.05 else 0.0


func has_landed() -> bool:
	return _landed


func _lands() -> void:
	_landed = true
	_game.sounds.play_from(_body.place, "lands", _game, _body.x, clampf(0.4 + doll.lands_with / 900.0, 0.5, 1.0))


func _show(delta: float) -> void:
	var shape := doll.at(now)
	# Whoever lies there lies nearer to the viewer than anybody stands, and in the end exactly where the picture is.
	# On a bed or a table they stay as far back as that stands.
	var above: float = doll.floor_at.call(shape[Ragdoll.X]) - shape[Ragdoll.Y]
	_drop = smoothstep(0.6, 1.45, absf(shape[Ragdoll.TRUNK])) * (1.0 - smoothstep(16.0, 28.0, above))
	var ends := smoothstep(0.6, 1.7, now)
	var by := Vector2(0.0, Corpse.NEARER.x * _drop * (1.0 - ends))
	if _is_known:
		by += _off * ends
	else:
		by.y += Corpse.NEARER.x * _drop * ends
	shape = shape.duplicate()
	shape[Ragdoll.X] += by.x
	shape[Ragdoll.Y] += by.y
	figure.curls = (CURL if _is_convert else RESTS) * smoothstep(0.7, 1.6, now)
	if now > 0.6:
		figure.turn_grey()
	figure.lay(shape)
	if _is_convert:
		figure.disturb(lerpf(_torn, Distortion.DEAD, smoothstep(0.2, TEARS, now)), delta)
	z_index = 1


func _ends() -> void:
	if not _landed and _is_there():
		_lands()
	if is_instance_valid(_body.picture):
		_body.picture.visible = true
		if _is_there() and _bleeds:
			_game.bullets.scars.pool(_body.place, _body.x, _side, _body.body.raised)
	_body = null
	queue_free()


## Left behind in the middle of it: they lie there.
func _exit_tree() -> void:
	if _body == null:
		return
	while not _is_known:
		_paint()
	if is_instance_valid(_body.picture):
		_body.picture.visible = true
	_body = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _is_known and is_instance_valid(_paints):
		_paints.free()
