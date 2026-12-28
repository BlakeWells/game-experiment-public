class_name InBed
extends RefCounted
## How people lie in a bed: on the mattress, the head on the pillow, whichever way the bed stands, and under the blanket if it
## still has one.

## Where the mattress begins in each picture, in rows from its top. A new bed needs a line here, else they sleep on the floor.
const MATTRESS := {"bed": 22, "bed_metal": 32, "bed_red": 27, "double_bed": 32, "king_bed": 48, "bunk_bed": 80, "steel_bunk": 80, "field_bed": 10, "mattress": 16}
## All other pillows are at the left end.
## Two beds, one above the other, and how much higher the upper one is. Whoever sleeps up there is this much to the right of the
## middle, which is how `of` knows.
const STACKED := {"steel_bunk": 54.0}
const UPPER := 8.0
const PILLOW_RIGHT := ["bunk_bed", "steel_bunk"]
## From the end with the pillow to the middle of whoever lies there.
const MIDDLE := 74.0
## In one that is no wider than this they lie a little further up, and the feet hang over the end.
const SHORT := 140.0
## How deep they lie in it, with and without a blanket, and how far that rises over them.
const LIES := Vector2(5.0, 9.0)
const RISES := 16
## So near to the middle of a bed, sleeping means sleeping in it.
const NEAR := 80.0

## In these there is room for two, side by side: one of them lies this much nearer to us, the other a little
## deeper than alone, or an arm would stick out above the blanket.
const FOR_TWO := ["double_bed", "king_bed"]
const NEARER := Vector2(6.0, 9.0)
const FARTHER := Vector2(0.0, 4.0)

static var _blankets := {}


static func sleeps(bed: Bed) -> int:
	return spots(bed).size()


## Where the body of whoever sleeps in it is, one for each who has room. The lower bed comes first.
static func spots(bed: Bed) -> Array:
	var called := _called(bed.picture())
	return [bed.position.x, bed.position.x + UPPER] if STACKED.has(called) else [bed.position.x, bed.position.x] if called in FOR_TWO else [bed.position.x]


## Every bed of a place that somebody can lie down in.
static func beds(game: Game, place: String) -> Array:
	return game.place_called(place).get_children().filter(func(node: Node) -> bool: return node is Bed and not node.portable and node.picture() != null and MATTRESS.has(_called(node.picture())))


## The bed that somebody sleeps in at this spot: {at: the middle of their body, facing, blanket: a picture or null, corner}, or {}.
static func of(game: Game, place: String, x: float, who: Folk = null) -> Dictionary:
	var best: Bed = null
	for bed: Bed in beds(game, place):
		if absf(bed.position.x - x) < NEAR and (best == null or absf(bed.position.x - x) < absf(best.position.x - x)):
			best = bed
	if best == null:
		return {}
	var picture := best.picture()
	var called := _called(picture)
	var left := (called in PILLOW_RIGHT) == picture.flip_h
	var up: float = STACKED[called] if STACKED.has(called) and x > best.position.x + UPPER / 2.0 else 0.0
	var blanket := _blanket(called) if best.sheets >= 2 or up > 0.0 else null
	var wide: float = picture.texture.get_width()
	var middle := MIDDLE if wide > SHORT else MIDDLE - 4.0
	var aside := Vector2.ZERO
	if who and called in FOR_TWO:
		var people := game.alife.people
		var beside := people.filter(func(other: Folk) -> bool: return other != who and other.does == Soldier.Does.SLEEPS and other.is_out() and other.place == place and absf(other.x - best.position.x) < NEAR)
		if beside:
			aside = NEARER if people.find(beside[0]) < people.find(who) else FARTHER
			aside.x *= 1.0 if left else -1.0
	return {
		at = aside + picture.position + Vector2(middle if left else wide - middle, MATTRESS[called] - up - (LIES.x if blanket else LIES.y)),
		facing = 1.0 if left else -1.0, blanket = blanket, corner = picture.position - Vector2(0, RISES + up), flip = picture.flip_h}


static func _called(picture: Sprite2D) -> String:
	return Hauling.picture_of(picture).get_slice("_bare", 0)


## What the picture with the blanket has more than the one without, and higher, because somebody is below it.
static func _blanket(called: String) -> Texture2D:
	if _blankets.has(called):
		return _blankets[called]
	_blankets[called] = null
	if not ResourceLoader.exists("res://art/%s_bare1.png" % called):
		return null
	var made := (load("res://art/%s.png" % called) as Texture2D).get_image()
	var bare := (load("res://art/%s_bare1.png" % called) as Texture2D).get_image()
	var over := Image.create_empty(made.get_width(), made.get_height() + RISES, false, Image.FORMAT_RGBA8)
	for x in made.get_width():
		var top := -1
		for y in range(maxi(0, MATTRESS[called] - 14), made.get_height()):
			var color := made.get_pixel(x, y)
			if color.a < 0.5 or color == bare.get_pixel(x, y):
				continue
			if top < 0:
				top = y
			over.set_pixel(x, y + RISES, color)
		if top < 0:
			continue
		over.set_pixel(x, top, made.get_pixel(x, top))
		for y in range(top + 1, top + RISES + 1):
			over.set_pixel(x, y, made.get_pixel(x, mini(top + 4, made.get_height() - 1)))
	_blankets[called] = ImageTexture.create_from_image(over)
	return _blankets[called]
