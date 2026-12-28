class_name Brow
extends RefCounted
## Blood on the forehead of somebody who beat it against a wall, from 0 to MOST, and what of it runs down the face. It is painted on
## the picture that is shown, along the front of the head, so it fits every face and every build.

const MOST := 3.0
## Hours until all of it is dry and gone.
const LASTS := 24.0
## In the picture that ArmedLook cuts from: the forehead of somebody upright.
const UPRIGHT := Vector2i(67, 17)
## So far to both sides of where it should be the front of the head is looked for.
const LOOKS := Vector2i(9, 8)
## By how much there is: pixels back from the front and down, and how far it runs down the face.
const BLOTS := [[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(0, -1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(2, 0)], [Vector2i(1, -1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(0, 3)]]
const RUNS := [0, 5, 10]

static var _images := {}
static var _fronts := {}


## `at` is the forehead in that picture. Call it while `body` draws.
static func paint(body: Sprite2D, at: Vector2i, much: float) -> void:
	var cell := Blood.cell_of(body)
	var level := mini(ceili(much), BLOTS.size())
	var spots := {}
	for i in level:
		for spot: Vector2i in BLOTS[i]:
			spots[spot] = Blood.WET if spot.x == 0 else Blood.DARK
	for down in RUNS[level - 1] if level else 0:
		spots[Vector2i(1 if down % 4 == 3 else 0, 3 + down)] = Blood.DARK
	for spot: Vector2i in spots:
		var front := _front(body.texture, cell, at + Vector2i(0, spot.y))
		if front < 0:
			continue
		var x := front - 1 - spot.x # the first one is the black line around them
		x = cell.size.x - 1 - x if body.flip_h else x
		body.draw_rect(Rect2((-Vector2(cell.size) / 2.0).floor() + Vector2(x, at.y + spot.y), Vector2.ONE), spots[spot])


## The column of the front of the head in that row, or -1.
static func _front(texture: Texture2D, cell: Rect2i, at: Vector2i) -> int:
	var key := "%d %s %s" % [texture.get_instance_id(), cell.position, at]
	if not _fronts.has(key):
		if _fronts.size() > 4000:
			_fronts.clear()
			_images.clear()
		var id := texture.get_instance_id()
		if not _images.has(id):
			_images[id] = texture.get_image()
		var image: Image = _images[id]
		_fronts[key] = -1
		for x in range(mini(at.x + LOOKS.x, cell.size.x - 1), maxi(at.x - LOOKS.y, 0) - 1, -1):
			if image.get_pixelv(cell.position + Vector2i(x, at.y)).a > 0.5:
				_fronts[key] = x
				break
	return _fronts[key]
