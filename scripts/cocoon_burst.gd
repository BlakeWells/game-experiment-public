class_name CocoonBurst
extends Node2D
## A cocoon that tears open, before everybody's eyes: its hull flies off in pieces, the upper end goes on swinging from the ceiling
## with guts hanging out of it, and when it was blown up, whoever was in there comes out in pieces, too. Everything falls, bounces
## and stays. Blood on the wall and the floor is kept by Scars, see KillGore and GoreMarks. The pieces themselves lie there for LASTS
## hours. This node stands on the floor below the cocoon, and everything in it is counted from there.

const LASTS := 30.0
const WEIGHT := 640.0
## How the hull tears: columns and rows, and from which row on it comes off.
const TORN := Vector2i(3, 6)
const STAYS_UP := 0.2
## How far pieces fly, next to how far they are from the middle, and with the shot.
const OUT := 5.2
const WITH_IT := 150.0
const UP := Vector2(-190, 40)
## Pieces of people: what is cut out of them, see KillFigure. Always the same few.
const LIMBS := [["near_1", "near_2"], ["shin", "foot"], ["far_thigh"], ["far_1", "far_2"], ["thigh"]]
## Seconds until the guts tear off the upper end, and until everything has come to rest.
const HOLDS := 4.5
const ENDS := 9.0
const BOUNCES := 0.32
const BONES := 7

var place := ""
var at := 0.0
## [node, how fast, how it turns, the row it comes to lie in, rests].
var _pieces := []
var _stump := Sprite2D.new()
var _swing := 0.0
var _swings := 0.0
var _from := Vector2.ZERO
var _long := 0.0
var _for := 0.0
var _gore: KillGore
var _ropes := []
var _game: Game


## `way` is where the shot went and how hard, `gory` whether anybody comes out of it in pieces.
static func begin(game: Game, all: Parasites, of: Cocoon, way: float, gory: bool) -> CocoonBurst:
	var it := CocoonBurst.new()
	it._game = game
	it.place = of.place
	it.at = game.traces.now()
	it.position = of.position
	it.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	it.z_index = 1
	all.remains.append(it)
	game.world.add_child(it)
	it._tears(of, way, all.dice)
	it._gore = KillGore.new(game.level, game.bullets.scars.new_gore(of.place)[0], all.dice)
	it._gore.soaked = game.bullets.scars.soaked
	it.add_child(it._gore)
	it._gore.settle()
	it._spills(of, way, all.dice, gory)
	return it


## The hull, in pieces cut out of its own picture.
func _tears(of: Cocoon, way: float, dice: RandomNumberGenerator) -> void:
	var size := Cocoon.PICTURE.get_size()
	var stays := 0.0 if of.lies else roundf(size.y * STAYS_UP)
	if not of.lies:
		_stump.texture = ImageTexture.create_from_image(_ragged(Rect2i(0, 0, int(size.x), int(stays)), true, dice))
		_stump.centered = false
		_stump.offset = Vector2(-size.x / 2.0, 0)
		_solid(_stump)
		_from = Vector2(0, -of._tall)
		_long = of._sag + 2.0
		_swing = of._swing
		_swings = of._swings + way * 2.6
	var cell := Vector2(size.x / TORN.x, (size.y - stays) / TORN.y)
	for row in TORN.y:
		for column in TORN.x:
			var from := Vector2(column * cell.x, stays + row * cell.y)
			var image := _ragged(Rect2i(from, cell + Vector2(5, 5)), false, dice)
			if image.get_used_rect().get_area() < 60:
				continue
			var off := from + cell / 2.0 - size / 2.0
			var piece := Sprite2D.new()
			piece.texture = ImageTexture.create_from_image(image)
			_adds(piece, of._pod.position + off.rotated(of._pod.rotation), of._pod.rotation, off.rotated(of._pod.rotation), way, dice)


## A piece of the picture with torn edges, wet on the inside.
static func _ragged(from: Rect2i, only_below: bool, dice: RandomNumberGenerator) -> Image:
	var whole := Cocoon.PICTURE.get_image()
	from = from.intersection(Rect2i(Vector2i.ZERO, whole.get_size()))
	var image := whole.get_region(from)
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var wide := image.get_width()
	var tall := image.get_height()
	var bites := []
	for i in 4:
		var one := []
		var deep := dice.randf_range(1.0, 4.0)
		for j in maxi(wide, tall):
			deep = clampf(deep + dice.randf_range(-1.6, 1.6), 0.0, 7.0)
			one.append(deep)
		bites.append(one)
	for y in tall:
		for x in wide:
			if image.get_pixel(x, y).a < 0.5:
				continue
			var left: float = tall - 1 - y - bites[0][x]
			if not only_below:
				left = minf(left, minf(y - bites[1][x], minf(x - bites[2][y], wide - 1 - x - bites[3][y])))
			if left < 0.0:
				image.set_pixel(x, y, Color.TRANSPARENT)
			elif left < 3.0:
				image.set_pixel(x, y, KillFigure.RED[1 + (x + y) % 2])
			elif left < 5.0:
				image.set_pixel(x, y, image.get_pixel(x, y).lerp(KillFigure.RED[2], 0.6))
	return image


func _solid(one: Sprite2D) -> void:
	one.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	one.add_to_group("alive")
	add_child(one)


func _adds(one: Sprite2D, where: Vector2, turned: float, off: Vector2, way: float, dice: RandomNumberGenerator) -> void:
	_solid(one)
	one.position = where
	one.rotation = turned
	var fast := off * OUT * dice.randf_range(0.6, 1.3) + Vector2(way * WITH_IT * dice.randf_range(0.3, 1.3), dice.randf_range(UP.x, UP.y))
	_pieces.append([one, fast, dice.randf_range(-9.0, 9.0), clampf(dice.randfn(5.0, 6.0), -6.0, 15.0), false])


func _spills(of: Cocoon, way: float, dice: RandomNumberGenerator, gory: bool) -> void:
	var middle := of._pod.position
	_gore.spray(middle, Vector2(way * 240.0, -120.0), 150 if gory else 50, 0.8)
	_gore.spray(middle, Vector2(-way * 130.0, -90.0), 70 if gory else 30, 1.2)
	_gore.spray(middle + Vector2(0, 30), Vector2(0, 160), 60 if gory else 40, 1.3)
	_gore.ring(0.0, 40 if gory else 16, 210.0)
	_gore.pool(way * 14.0, 26.0, 58.0 if gory else 30.0)
	if not gory:
		return
	_gore.pool(way * 62.0, 17.0, 30.0)
	if not of.lies: # out of what still hangs there
		_ropes.append(_gore.rope(func() -> Vector2: return _end() + Vector2(-5, 0), Callable(), 74.0, 18))
		_ropes.append(_gore.rope(func() -> Vector2: return _end() + Vector2(6, 0), Callable(), 48.0, 12))
	_gore.rope(func() -> Vector2: return middle, Callable(), 80.0, 18).from = Callable()
	_gore.skull = [middle + Vector2(0, -8), Vector2(way * 95.0 + dice.randf_range(-30, 30), -130.0)]
	var figure := KillFigure.new()
	figure.dress(Fallen.about_of(of.who.look) if of.who is Soldier and not of.who is Folk else ConvertKill.about_of(_game, of.who), false)
	figure.bloody = KillFigure.STAINS.size()
	for limb: Array in LIMBS:
		var piece := _limb(figure, limb)
		if piece:
			var off := Vector2(dice.randf_range(-22, 22), dice.randf_range(-44, 44))
			_adds(piece, middle + off, dice.randf_range(-PI, PI), off, way, dice)
	figure.free()
	for i in BONES:
		var bone := Sprite2D.new()
		bone.texture = _bone(dice)
		var off := Vector2(dice.randf_range(-20, 20), dice.randf_range(-40, 40))
		_adds(bone, middle + off, dice.randf_range(-PI, PI), off, way, dice)


## The lower end of what still hangs from the ceiling.
func _end() -> Vector2:
	return _from + Vector2(0, _long + Cocoon.PICTURE.get_size().y * STAYS_UP - 6.0).rotated(-_swing)


## An arm or a leg of theirs, in one picture, torn off at the upper end.
static func _limb(figure: KillFigure, parts: Array) -> Sprite2D:
	figure.stand_as(Stance.STANDS, [PI / 2.0, PI / 2.0, PI / 2.0, PI / 2.0])
	var image := Image.create_empty(KillFigure.CANVAS.size.x, KillFigure.CANVAS.size.y, false, Image.FORMAT_RGBA8)
	for part: String in parts:
		figure._add_to(image, part)
	var used := image.get_used_rect()
	if used.get_area() < 20:
		return null
	image = image.get_region(used)
	for y in mini(5, image.get_height()):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				image.set_pixel(x, y, Color.TRANSPARENT if y < (x * 7) % 4 else KillFigure.BONE[1] if absi(x - image.get_width() / 2) < 2 else KillFigure.RED[1 + (x + y) % 3])
	var one := Sprite2D.new()
	one.texture = ImageTexture.create_from_image(image)
	return one


static func _bone(dice: RandomNumberGenerator) -> ImageTexture:
	var long := dice.randi_range(8, 17)
	var image := Image.create_empty(long, 5, false, Image.FORMAT_RGBA8)
	for x in long:
		var knob := x < 2 or x > long - 3 and dice.randf() < 0.6
		for y in range(0 if knob else 1, 5 if knob else 4):
			if knob and y == 2 and (x == 0 or x == long - 1):
				continue
			image.set_pixel(x, y, KillFigure.RED[2] if dice.randf() < 0.22 else KillFigure.BONE[0 if y > 2 else 1])
	return ImageTexture.create_from_image(image)


# --- every frame ---------------------------------------------------------------------------------------------------------

func is_over() -> bool:
	return _game.traces.now() - at > LASTS


func live(delta: float) -> void:
	visible = place == _game.shown_place()
	if not visible:
		return
	_for += delta
	if _stump.is_inside_tree():
		_swings += (-sin(_swing) * Cocoon.PULLS_BACK * 1.6 - _swings * 0.7) * delta
		_swing = clampf(_swing + _swings * delta, -1.1, 1.1)
		_stump.position = _from + Vector2(0, _long).rotated(-_swing)
		_stump.rotation = snappedf(-_swing, 0.02)
		queue_redraw()
	for piece: Array in _pieces:
		if not piece[4]:
			_falls(piece, delta)
	if _gore == null:
		return
	_gore.live(delta)
	if _for > HOLDS:
		for rope: Dictionary in _ropes:
			rope.from = Callable()
	if _for > ENDS:
		_gore.stays()
		_gore.queue_free()
		_gore = null


func _falls(piece: Array, delta: float) -> void:
	var one := piece[0] as Sprite2D
	piece[1].y += WEIGHT * delta
	one.position += piece[1] * delta
	one.rotation += piece[2] * delta
	var level := _game.level
	var x := position.x + one.position.x
	if x < level.walk_from or x > level.walk_to:
		piece[1].x *= -0.4
		one.position.x = clampf(x, level.walk_from, level.walk_to) - position.x
	# The flatter it lies, the nearer to the floor.
	var size := one.texture.get_size()
	var tall := (absf(size.x * sin(one.rotation)) + absf(size.y * cos(one.rotation))) / 2.0
	var ground: float = piece[3] - tall * 0.8
	if one.position.y < ground or piece[1].y < 0.0:
		return
	one.position.y = ground
	if piece[1].y < 60.0:
		var flat := roundf(one.rotation / PI) * PI + (PI / 2.0 if size.y > size.x * 1.3 else 0.0)
		one.rotation = lerp_angle(one.rotation, flat, minf(1.0, delta * 14.0))
		piece[1] = Vector2(piece[1].x * maxf(0.0, 1.0 - 9.0 * delta), 0.0)
		piece[2] = 0.0
		if absf(piece[1].x) < 4.0 and absf(angle_difference(one.rotation, flat)) < 0.05:
			piece[4] = true
			one.position = one.position.round()
		return
	piece[1] = Vector2(piece[1].x * 0.55, -piece[1].y * BOUNCES)
	piece[2] *= 0.5


func _draw() -> void:
	if not _stump.is_inside_tree():
		return
	for off: float in [-16.0, -7.0, 0.0, 8.0, 17.0]:
		var from := _stump.position + Vector2(off * 0.25, 5)
		draw_line(from.round(), (_from + Vector2(off, 0)).round(), Cocoon.THREAD, 2.0)
		draw_line(from.round() + Vector2(1, 0), (_from + Vector2(off + 1, 0)).round(), Cocoon.THREAD_EDGE, 1.0)
