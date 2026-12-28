class_name Blood
extends Node2D
## Blood on people and in the air. Stains stay on the clothes of whoever was hit, in every picture of theirs, below the
## chest where vests end, for as long as their health is below Needs.BLOODY_BELOW. Splashes are single drops that fall and stay on the floor for a while.

const DARK := Color("4a1216")
const WET := Color("7a1d20")
const MOST := 7
const WEIGHT := 420.0
const LIES := 20.0
const DROPS := 9
## Less than this is no wound.
const NO_WOUND := 0.02
## How wide somebody upright is for their height, and from where on they lie.
const UPRIGHT := Vector2(0.45, 1.3)

static var _images := {}
static var _spots := {}
## Its own, so that checks with a fixed seed stay as they are.
static var _dice := RandomNumberGenerator.new()

## Each is [where, which way, seconds in the air].
var _drops: Array = []
var _ground := 0.0
var _time := 0.0


## Some more of it: x and y as parts of whoever wears it, and how big.
static func stain(stains: Array[Vector3], much := 1) -> void:
	for i in much + 1:
		if stains.size() < MOST:
			stains.append(Vector3(randf_range(0.3, 0.7), randf_range(0.42, 0.7), randf_range(2.0, 3.6)))


## Call it every frame. Whoever is hurt has blood on them, the more the worse it is, and has none left once they are well
## enough again. True when something changed.
static func keep_up(stains: Array[Vector3], needs: Needs) -> bool:
	if needs.levels.health > Needs.BLOODY_BELOW - 0.001:
		var had := not stains.is_empty()
		stains.clear()
		return had
	var wounds := needs.wounds()
	var due := mini(MOST, 2 + int(wounds * 8.0)) if wounds > NO_WOUND else 0
	if stains.size() >= due:
		return false
	while stains.size() < due:
		stains.append(_somewhere(_dice))
	return true


static func _somewhere(dice: RandomNumberGenerator) -> Vector3:
	return Vector3(dice.randf_range(0.3, 0.7), dice.randf_range(0.42, 0.7), dice.randf_range(2.0, 3.6))


## The picture that a sprite shows, as a part of its texture.
static func cell_of(sprite: Sprite2D) -> Rect2i:
	var size := Vector2i(sprite.texture.get_size()) / Vector2i(sprite.hframes, sprite.vframes)
	return Rect2i(Vector2i(sprite.frame % sprite.hframes, sprite.frame / sprite.hframes) * size, size)


## Paints stains over the picture that a sprite shows, only where there is somebody in it. Call it while that sprite draws.
static func paint(on: CanvasItem, texture: Texture2D, cell: Rect2i, stains: Array[Vector3], flipped: bool, centered := true) -> void:
	var from := -Vector2(cell.size) / 2.0 if centered else Vector2.ZERO
	for i in stains.size():
		for spot: Vector3i in _where(texture, cell, stains[i], i):
			var x := cell.size.x - 1 - spot.x if flipped else spot.x
			on.draw_rect(Rect2(from.floor() + Vector2(x, spot.y), Vector2.ONE), WET if spot.z else DARK)


## The pixels of one stain in one picture. They are looked up once.
static func _where(texture: Texture2D, cell: Rect2i, stain_at: Vector3, number: int) -> Array:
	var key := "%d %s %s" % [texture.get_instance_id(), cell.position, stain_at]
	if _spots.has(key):
		return _spots[key]
	if _spots.size() > 12000:
		_spots.clear()
		_images.clear()
	if not _images.has(texture.get_instance_id()):
		_images[texture.get_instance_id()] = texture.get_image()
	var image: Image = _images[texture.get_instance_id()]
	var found := []
	var part := image.get_region(cell)
	var body := part.get_used_rect()
	if body.has_area():
		var middle := Vector2(body.position) + Vector2(body.size) * Vector2(stain_at.x, stain_at.y)
		if body.size.x > body.size.y * UPRIGHT.x and body.size.x < body.size.y * UPRIGHT.y: # a gun or an arm sticks out: not on that
			middle.x = _trunk(part, body) + body.size.y * UPRIGHT.x * (stain_at.x - 0.5)
		# To the nearest pixel of them in that row: an arm or a leg may be somewhere else now.
		for off in body.size.x:
			var x := int(middle.x) + (off / 2 if off % 2 else -off / 2)
			if x >= 0 and x < part.get_width() and part.get_pixel(x, int(middle.y)).a > 0.5:
				middle.x = x
				break
		var wide := ceili(stain_at.z)
		for y in range(-wide, wide * 2 + 1):
			for x in range(-wide, wide + 1):
				var ragged := fposmod(sin(x * 12.9 + y * 78.2 + number * 37.7) * 437.5, 1.0)
				var far := Vector2(x, y * (1.0 if y < 0 else 0.6)).length() + ragged * 1.6
				var at := Vector2i(middle) + Vector2i(x, y)
				if far < stain_at.z and Rect2i(Vector2i.ZERO, part.get_size()).has_point(at) and part.get_pixelv(at).a > 0.5:
					found.append(Vector3i(at.x, at.y, 1 if far < stain_at.z * 0.45 else 0))
	_spots[key] = found
	return found


## The column around which most of somebody is.
static func _trunk(part: Image, body: Rect2i) -> float:
	var sum := 0.0
	var count := 0
	for y in range(body.position.y + body.size.y / 3, body.end.y, 3):
		for x in range(body.position.x, body.end.x, 3):
			if part.get_pixel(x, y).a > 0.5:
				sum += x
				count += 1
	return sum / count if count else body.get_center().x


## Drops fly off somebody who stands with their feet at `feet`, to the side of `way`.
static func splash(game: Game, feet: Vector2, way: float, much := 1) -> void:
	var it := Blood.new()
	it.position = feet
	it.z_index = 2
	it.visibility_layer = PixelRenderer.ART
	for i in DROPS * much:
		it._drops.append([Vector2(randf_range(-4, 4), randf_range(-72, -50)), Vector2(way * randf_range(10, 120), randf_range(-70, 20)), 0.0])
	game.level.add_child(it)


func _process(delta: float) -> void:
	_time += delta
	for drop: Array in _drops:
		if drop[0].y < 4.0 + absf(drop[1].x) * 0.05:
			drop[1].y += WEIGHT * delta
			drop[0] += drop[1] * delta
	modulate.a = clampf(LIES - _time, 0.0, 1.0)
	if _time > LIES:
		queue_free()
	elif _time < 2.0:
		queue_redraw()


func _draw() -> void:
	for i in _drops.size():
		var at: Vector2 = _drops[i][0].round()
		var lies := at.y >= 4.0
		draw_rect(Rect2(at, Vector2(3 if lies and i % 3 == 0 else (2 if lies else 1), 1 if lies else 2)), DARK if lies else WET)
