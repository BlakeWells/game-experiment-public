class_name ArmedLook
extends RefCounted
## The survivor without arms, for the times when Arms draws them, made out of the pictures there are and of whatever is
## worn. The upper body is the one picture that shows it exactly from the side, and it goes on top of the legs of every
## movement in FITS. Nothing here has to be drawn again for new clothes.

## The picture that the upper body and the arm come from: the arm is stretched out level in it.
const FROM := 160
## Where the belt is in it, the near shoulder, and the row in which the neck stands on the body.
const BELT := Vector2i(57, 66)
const SHOULDER := Vector2i(59, 38)
const NECK := 31
## The back of the body in it, row by row from [last row, first column]: what is left of that is the other arm.
const BACK := [[28, 56], [30, 53], [32, 50], [34, 49], [37, 48], [41, 47], [139, 47]]
const BACK_WOMAN := [[28, 56], [30, 53], [32, 50], [34, 49], [41, 48], [48, 49], [54, 51], [60, 50], [64, 49], [68, 48], [139, 47]]
## In front of the chest, above FRONT_FROM: the arm. The edge of the chest is drawn on from the row below it.
const FRONT := 68
const FRONT_FROM := 46
## The first free column in front of the shoulder, in the rows from 30 on.
const CORNER := [61, 62, 64, 65, 66, 67]
## No more than this of an arm sticks out behind the back.
const BARE := 6
## By picture: how far the upper body moves right and down, and how far it leans ahead.
static var FITS := _fits()
## Clips in which one can be armed, and what stands in for those that need a hand for something else.
const INSTEAD := {"breath": ["idle", 0], "low_breath": ["sneak", 0]}
## Upper arm and forearm in it: the column of the joint, the first column that shows nothing but the arm, the row of its
## middle there, how much lower that is a column further, how long it is, and how thick at both ends. A hanging arm is thinner
## than the shoulder of a raised one, so a column that is too thick loses rows from its middle and keeps its edges.
const UPPER_ARM := {joint = 61, clear = 72, middle = 41.5, falls = 0.2, long = 18, thick = [12, 10]}
const FOREARM := {joint = 79, clear = 83, middle = 43.5, falls = -0.05, long = 17, thick = [10, 8]}
## Where a strap is in front of the arm, and where it goes instead.
const STRAP := Rect2i(72, 30, 28, 24)
const HANGS := [Vector2i(54, 34), Vector2i(64, 58)]
## Where a vest is open at the side.
const ARMHOLE := Rect2i(56, 36, 11, 12)
## The other hand, for its colours: skin or a glove.
const PALM := Rect2i(33, 73, 9, 7)
## A hand around a grip: light, middle, dark.
const FIST := [".hhm..", "hhhhm.", "hhhmmd", "hhmmmd", "hmmmdd", ".mmdd."]
## The patch on the upper arm of a drawn uniform.
const BADGE := Rect2i(7, 6, 6, 7)
## The near shoulder of a drawn uniform, from SHOULDER: its chest is turned towards us. See source_art/navy_uniform/armed_chest.py.
const STARTS := Vector2(-16, 6)
const PALM_AT := Vector2(3, 3)
## A hand can hang in front of so many rows below the belt, and in these columns.
const HEALS := 34
## So many rows below the hem the seat of somebody who runs may be as wide as it is drawn.
const SEAT := 14
const HEALED := Vector2i(24, 82)
## The line around every piece of clothing. See source_art/outline.py, which draws it.
const INK := Color8(18, 21, 26)

## The body with its head ahead and with its head turned round, on sheets like those of the Wardrobe.
var ahead: ImageTexture
var back: ImageTexture
var pieces: Array
## Light, middle and dark of the hands.
var tones: Array


static func _fits() -> Dictionary:
	var fits := {}
	var down := {"idle": [-2, -2, -2, -2, -2, -2, -2, -2], "start": [-1, 0, -2, -2, -2],
		"walk": [0, 0, -1, -2, -2, -2, -2, -1, 0, 0, -1, -2, -2, -2, -2, -1], "stop_a": [0, -1, -2, -2], "stop_b": [1, 0, -1, -2]}
	for clip: String in down:
		for i: int in down[clip].size():
			var breathes: int = [0, 0, 0, 1, 1, 1, 1, 0][i] if clip == "idle" else 0
			fits[Wardrobe.CLIPS[clip][0] + i] = [Vector2i(-5 + breathes, down[clip][i]), 0.0]
	var runs := [Vector2i(-4, 2), Vector2i(-3, 3), Vector2i(-2, 3), Vector2i(-5, 1), Vector2i(-6, 3), Vector2i(-4, 3), Vector2i(-3, 1)]
	for i in runs.size():
		fits[Wardrobe.CLIPS.run[0] + i] = [runs[i], Survivor.RUN_LEANS[i]]
	fits[Wardrobe.CLIPS.crouch[0]] = [Vector2i(-12, 8), 0.12]
	for i in [1, 2]:
		fits[Wardrobe.CLIPS.crouch[0] + i] = [Vector2i(-15, 28), 0.2]
	for i in 8:
		fits[Wardrobe.CLIPS.sneak[0] + i] = [Vector2i(-15 + [0, 1, 1, 2, 2, 1, 1, 0][i], 28 + [0, 0, 0, 1, 1, 1, 0, 0][i]), 0.2]
	return fits


static func has(number: int) -> bool:
	return FITS.has(number)


## Where something of the picture FROM is in another one, from the middle of the picture.
static func spot_in(number: int, of: Vector2i) -> Vector2:
	var fit: Array = FITS.get(number, FITS[0])
	return Vector2(of + fit[0] + Vector2i(roundi((BELT.y - of.y) * fit[1]), 0) - Wardrobe.FRAME / 2)


## `legs` is a whole sheet of what is worn below. Of the rest only the picture FROM is needed: `chest` with its arms, what
## comes `over` it, and the head, once for each way that it can look. `bare` is the skin below. `vest` is what is worn without sleeves over the rest.
## `ready` is for an outfit that was drawn without arms: see _ready_arm(). `bent` is one of
## Wardrobe.BUILDS whose map moves the trunk, see _bend. `behind` is the bag on the back.
static func make(legs: Image, chest: Image, over: Image, head: Image, head_back: Image, bare: Image, woman: bool, vest: Image = null, ready: Image = null, bent := "", behind: Image = null) -> ArmedLook:
	var made := ArmedLook.new()
	made.pieces = _ready_arm(ready) if ready else _cut_arm(chest, bare)
	made.tones = _ready_tones(ready) if ready else _tones(chest)
	var body := ready.get_region(Rect2i(Vector2i.ZERO, Wardrobe.FRAME)) if ready else body_of(chest, woman, vest)
	_put_strap(over)
	Wardrobe._lay(body, over)
	if behind:
		body = _before(behind, body)
	var hips := _hips(legs)
	var bodies := [body, _shorter(body)]
	var sheets := []
	for i in 2: # as many rows as the finished looks have, not the drawn sheets
		sheets.append(Image.create_empty(legs.get_width(), Wardrobe.ROWS * Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8))
	for number: int in FITS:
		_put(sheets, number, legs, hips, bodies, [head, head_back], ready != null)
	if bent:
		_bend(sheets, legs, hips, bodies, [head, head_back], bent)
	made.ahead = ImageTexture.create_from_image(sheets[0])
	made.back = ImageTexture.create_from_image(sheets[1])
	return made


## The map of a body knows where the head and the back are in each finished picture. Here the trunk is upright, so in pictures of
## running and crouching the map would tear the head. There trunk and head are bent as in the first picture, and the legs by themselves.
static func _bend(sheets: Array, legs: Image, hips: Image, bodies: Array, heads: Array, build: String) -> void:
	for i in sheets.size():
		sheets[i] = Wardrobe._reshaped(sheets[i], build)
	legs = Wardrobe._reshaped(legs, build)
	var all := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
	var by: Vector2i = FITS[0][0]
	var bend := func(what: Image) -> Image:
		var moved := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
		moved.blend_rect(what, all, by)
		Wardrobe._only = Wardrobe._cell(0)
		moved = Wardrobe._reshaped(moved, build)
		Wardrobe._only = Rect2i()
		var done := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
		done.blend_rect(moved, all, -by)
		return done
	bodies = bodies.map(bend)
	heads = heads.map(bend)
	for number: int in FITS:
		if number >= Wardrobe.CLIPS.run[0]:
			_put(sheets, number, legs, hips, bodies, heads)


## The top of the trousers in the picture FROM, where no hand hangs in front of them.
static func _hips(legs: Image) -> Image:
	var hips := legs.get_region(Wardrobe._cell(FROM))
	hips.fill_rect(Rect2i(0, 0, BACK[-1][1], Wardrobe.FRAME.y), Color.TRANSPARENT)
	hips.fill_rect(Rect2i(0, 82, Wardrobe.FRAME.x, Wardrobe.FRAME.y), Color.TRANSPARENT)
	return hips


## The body in front of the bag on its back.
static func _before(behind: Image, body: Image) -> Image:
	var both := behind.duplicate() as Image
	Wardrobe._lay(both, body)
	return both


## The strap of a satchel hung over the arm. Without the arm it goes across the chest.
static func _put_strap(over: Image) -> void:
	var strap := over.get_region(STRAP)
	over.fill_rect(STRAP, Color.TRANSPARENT)
	var used := strap.get_used_rect()
	if not used.has_area():
		return
	var ink := strap.get_pixelv(used.position + used.size / 2)
	if ink.a < 0.5:
		return
	for y in range(HANGS[0].y, HANGS[1].y):
		var x := roundi(lerpf(HANGS[0].x, HANGS[1].x, inverse_lerp(HANGS[0].y, HANGS[1].y, y)))
		over.fill_rect(Rect2i(x, y, 2, 1), ink)
		over.set_pixel(x + 2, y, ink.darkened(0.35))


static func _put(sheets: Array, number: int, legs: Image, hips: Image, bodies: Array, heads: Array, whole := false) -> void:
	var cell := Wardrobe._cell(number)
	var fit: Array = FITS[number]
	var all := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
	var under := legs.get_region(cell)
	var belt: int = BELT.y + fit[0].y
	var low: bool = number >= Wardrobe.CLIPS.crouch[0]
	# What sticks out behind the belt was hidden by an arm.
	under.fill_rect(Rect2i(0, 0, BELT.x + fit[0].x - 8 if low else all.size.x, belt - (6 if low else 1)), Color.TRANSPARENT)
	if number < Wardrobe.CLIPS.run[0] and not whole: # who runs has no hand there, and drawn uniforms have whole legs
		_heal(under, belt)
	if number >= Wardrobe.CLIPS.run[0] and not low and not whole:
		_tuck(under, bodies[0], fit)
	if low: # the belly hangs over the belt
		under.fill_rect(Rect2i(0, 0, BELT.x + fit[0].x + 18, belt - 3), Color.TRANSPARENT)
	var below := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
	_lean(below, hips, fit[0], fit[1])
	if not low:
		below.blend_rect(under, all, Vector2i.ZERO)
		_mend(below, belt + 6, belt + 26)
	_lean(below, bodies[1 if low else 0], fit[0], fit[1])
	if low: # the knees are in front of the belly
		below.blend_rect(under, all, Vector2i.ZERO)
	for i in sheets.size():
		var done := below.duplicate() as Image
		# The body leans row by row. A face would be pulled out of shape by that, so the head moves as a whole.
		done.blend_rect(heads[i], all, fit[0] + Vector2i(roundi((BELT.y - NECK) * fit[1]), 0))
		sheets[i].blit_rect(done, all, cell.position)


## Who runs leans ahead of their own seat, which then sticks out behind the back like a tail. It goes behind what is worn above,
## and below the hem it comes out again little by little.
static func _tuck(under: Image, body: Image, fit: Array) -> void:
	var leaned := Image.create_empty(under.get_width(), under.get_height(), false, Image.FORMAT_RGBA8)
	_lean(leaned, body, fit[0], fit[1])
	var hem := leaned.get_used_rect().end.y - 1
	var edge := 0
	for y in range(BELT.y + fit[0].y - 1, hem + SEAT + 1):
		if y <= hem:
			edge = 0
			while edge < under.get_width() - 1 and leaned.get_pixel(edge, y).a == 0.0:
				edge += 1
		var to := edge if y <= hem else edge - (y - hem)
		if under.get_region(Rect2i(0, y, to, 1)).get_used_rect().has_area():
			under.fill_rect(Rect2i(0, y, to, 1), Color.TRANSPARENT)
			if y > hem and under.get_pixel(to, y).a > 0.0:
				under.set_pixel(to, y, INK)


## No hem between the knees.
static func _shorter(body: Image) -> Image:
	var part := body.duplicate() as Image
	part.fill_rect(Rect2i(0, BELT.y + 3, Wardrobe.FRAME.x, Wardrobe.FRAME.y), Color.TRANSPARENT)
	return part


## Whole rows move, so every pixel stays a pixel.
static func _lean(on: Image, what: Image, by: Vector2i, lean: float) -> void:
	if lean == 0.0:
		on.blend_rect(what, Rect2i(Vector2i.ZERO, what.get_size()), by)
		return
	for y in what.get_height():
		on.blend_rect(what, Rect2i(0, y, what.get_width(), 1), by + Vector2i(roundi((BELT.y - y) * lean), y))


## Where a hand hung in front of the trousers there is a hole in them with a line around it, or a dent in the back of them. Both
## are filled with the cloth beside them, from the row `belt` on. The gap between two legs stays open.
static func _heal(on: Image, belt: int) -> void:
	var data := on.get_data().to_int32_array()
	var wide := on.get_width()
	var ink := INK.to_abgr32()
	if ink > 0x7fffffff: # as the array has it
		ink -= 0x100000000
	var last := belt + HEALS
	for y in range(belt, last + 1): # some clear pixels have a colour
		for at in range(y * wide + HEALED.x, y * wide + HEALED.y + 1):
			if data[at] & 0xff000000 == 0:
				data[at] = 0
	var backs := []
	var fronts := []
	while belt < last - 1 and data.slice(belt * wide + HEALED.x, belt * wide + HEALED.y + 1).count(0) >= HEALED.y - HEALED.x - 5:
		belt += 1
	var high := last - belt
	for y in range(belt, last + 1):
		var row := y * wide
		var from := HEALED.x
		while from < HEALED.y and data[row + from] == 0:
			from += 1
		var to := HEALED.y
		while to > from and data[row + to] == 0:
			to -= 1
		if from >= to:
			return
		backs.append(from)
		fronts.append(to)
	# The dent: the back goes straight from each row to the one that sticks out most below it.
	var straight := backs.duplicate()
	var i := 0
	while i < high:
		var best := i + 1
		for k in range(i + 2, high + 1):
			if (backs[k] - backs[i]) * (best - i) < (backs[best] - backs[i]) * (k - i):
				best = k
		for k in range(i + 1, best):
			straight[k] = mini(backs[k], roundi(lerpf(backs[i], backs[best], float(k - i) / (best - i))))
		i = best
	# Up between the legs, as long as that gets no wider.
	var open := {}
	var gap := Vector2i(-1, -1)
	for y in range(last, belt - 1, -1):
		var row := y * wide
		var found := Vector2i(-1, -1)
		var x: int = backs[y - belt]
		while x <= fronts[y - belt]:
			if data[row + x] != 0:
				x += 1
				continue
			var end := x
			while data[row + end + 1] == 0:
				end += 1
			if y == last and end - x > found.y - found.x or gap.x >= 0 and x <= gap.y and end >= gap.x and end - x <= gap.y - gap.x + 2:
				found = Vector2i(x, end)
			x = end + 1
		gap = found
		if gap.x < 0:
			break
		open[y] = gap
	var holes := []
	for y in range(belt, last + 1):
		var between: Vector2i = open.get(y, Vector2i(-1, -1))
		for x in range(straight[y - belt], fronts[y - belt]):
			if data[y * wide + x] == 0 and not (x >= between.x and x <= between.y):
				holes.append(Vector2i(x, y))
	if holes.is_empty():
		return
	var filled := {}
	for hole: Vector2i in holes:
		filled[hole] = true
	for hole: Vector2i in holes: # and the line around it
		for beside: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			var at := hole + beside
			if at.y < belt or at.y > last or data[at.y * wide + at.x] != ink or at.x >= fronts[at.y - belt]:
				continue
			var between: Vector2i = open.get(at.y, Vector2i(-9, -9))
			if at.x < between.x - 1 or at.x > between.y + 1:
				filled[at] = true
	var cloth := 0
	for y in range(belt, last + 1):
		var row := y * wide
		for x in range(straight[y - belt], fronts[y - belt]):
			if not filled.has(Vector2i(x, y)):
				continue
			for away in range(1, 40):
				var found := 0
				for beside: int in [x + away, x - away]:
					if beside > HEALED.x and beside < HEALED.y and data[row + beside] != 0 and data[row + beside] != ink and not filled.has(Vector2i(beside, y)):
						found = data[row + beside]
						break
				if found:
					cloth = found
					break
			if cloth:
				data[row + x] = cloth
		if straight[y - belt] < backs[y - belt]:
			data[row + straight[y - belt]] = ink
	on.set_data(wide, on.get_height(), false, Image.FORMAT_RGBA8, data.to_byte_array())


## Small gaps in the trousers where a hand hung in front of them.
static func _mend(on: Image, from: int, to: int) -> void:
	var data := on.get_data()
	var row := on.get_width() * 4
	for y in range(from, to):
		for at in range(y * row + 30 * 4, y * row + 75 * 4, 4):
			if data[at + 3] != 0 or data[at - row + 3] == 0:
				continue
			for below in range(1, 7):
				if data[at + below * row + 3] != 0:
					for i in 4:
						data[at + i] = data[at - row + i]
					break
	on.set_data(on.get_width(), on.get_height(), false, Image.FORMAT_RGBA8, data)


static func body_of(chest: Image, woman: bool, vest: Image = null) -> Image:
	var body := _without_arms(chest, BACK_WOMAN if woman else BACK)
	if vest:
		_close_vest(body, vest)
	_line(body)
	return body


## Where an arm was cut away the body gets its line back.
static func _line(body: Image) -> void:
	var sides := []
	for y in range(NECK, BELT.y):
		for x in range(BACK[-1][1] - 12, FRONT + 12):
			var ink := body.get_pixel(x, y)
			if ink.a > 0.0 and (body.get_pixel(x - 1, y).a == 0.0 or body.get_pixel(x + 1, y).a == 0.0) and not (y < SHOULDER.y and _is_skin(ink)):
				sides.append(Vector2i(x, y))
	for side: Vector2i in sides:
		body.set_pixelv(side, INK)


static func _without_arms(chest: Image, back: Array) -> Image:
	var body := chest.duplicate() as Image
	var y := 0
	for edge: Array in back:
		if edge[0] >= 28:
			body.fill_rect(Rect2i(0, 27 if y == 0 else y, edge[1], edge[0] - (27 if y == 0 else y) + 1), Color.TRANSPARENT)
		y = edge[0] + 1
	for row in range(37, BELT.y): # where the back is narrower, some of a bare arm is left
		for x in range(BACK[-1][1], BACK[-1][1] + BARE):
			var ink := body.get_pixel(x, row)
			if ink.a > 0.0 and not _is_skin(ink):
				body.fill_rect(Rect2i(0, row, x, 1), Color.TRANSPARENT)
				break
	body.fill_rect(Rect2i(FRONT, 30, Wardrobe.FRAME.x, FRONT_FROM - 30), Color.TRANSPARENT)
	body.fill_rect(Rect2i(FRONT + 4, FRONT_FROM, Wardrobe.FRAME.x, 40), Color.TRANSPARENT)
	for i in CORNER.size(): # the raised shoulder
		body.fill_rect(Rect2i(CORNER[i], 30 + i, 20, 1), Color.TRANSPARENT)
	for row in range(36, FRONT_FROM):
		var out := mini(FRONT + mini(2, (row - 36) / 2), FRONT + 3)
		for x in range(FRONT - 2, out + 1):
			var edge := body.get_pixel(x, FRONT_FROM + 2)
			if edge.a > 0.0:
				body.set_pixel(x, row, edge)
	for row in range(FRONT_FROM, FRONT_FROM + 5): # the lower edge of the sleeve
		for x in range(FRONT - 4, FRONT + 4):
			if body.get_pixel(x, row).a == 0.0:
				body.fill_rect(Rect2i(x, row, 20, 1), Color.TRANSPARENT)
				break
	for x in range(FRONT, FRONT + 4):
		if body.get_pixel(x, FRONT_FROM + 6).a == 0.0:
			body.fill_rect(Rect2i(x, FRONT_FROM - 2, 20, 6), Color.TRANSPARENT)
			break
	return body


static func _is_skin(ink: Color) -> bool:
	return ink.h > 0.03 and ink.h < 0.1 and ink.s > 0.2 and ink.s < 0.46 and ink.v > 0.6 or Wardrobe.is_tanned(ink)


static func _cut_arm(chest: Image, bare: Image) -> Array:
	return [_limb(chest, bare, UPPER_ARM), _limb(chest, bare, FOREARM), _fist(_tones(chest))]


## The same out of a picture with the body on its left half and the pieces on its right one, by source_art/navy_uniform.
static func _ready_arm(ready: Image) -> Array:
	var pieces := []
	for one: Array in [[UPPER_ARM, 0], [FOREARM, 20]]:
		var from: int = one[0].thick[0] / 2
		var size := Vector2i(from + one[0].long + one[0].thick[1] / 2 + 2, one[0].thick[0] + 4)
		var piece := ready.get_region(Rect2i(Vector2i(Wardrobe.FRAME.x, one[1]), size))
		pieces.append([ImageTexture.create_from_image(piece), Vector2(from + 1, size.y / 2), 0.0])
		if one[1] == 0: # the patch is on the outside, so the far arm shows none
			for x in range(BADGE.position.x, BADGE.end.x):
				piece.blit_rect(piece, Rect2i(BADGE.end.x, BADGE.position.y, 1, BADGE.size.y), Vector2i(x, BADGE.position.y))
			pieces[0].append_array([ImageTexture.create_from_image(piece), STARTS])
	pieces.append(_fist(_ready_tones(ready)))
	return pieces


static func _ready_tones(ready: Image) -> Array:
	return range(3).map(func(i: int) -> Color: return ready.get_pixel(Wardrobe.FRAME.x + i, 40))


## `tones`: light, middle and dark.
static func _fist(tones: Array) -> Array:
	var fist := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	for y in FIST.size():
		for x in FIST[y].length():
			if FIST[y][x] != ".":
				fist.set_pixel(x + 1, y + 1, tones["hmd".find(FIST[y][x])])
	return [ImageTexture.create_from_image(fist), PALM_AT + Vector2.ONE - Vector2(Arms.PALM, 0), 0.0]


## Part of the arm as a straight piece with round ends, column by column out of the picture.
static func _limb(chest: Image, bare: Image, of: Dictionary) -> Array:
	var ends := [of.thick[0] / 2, of.thick[1] / 2]
	var high: int = of.thick[0] + 4
	var piece := Image.create_empty(ends[0] + of.long + ends[1] + 2, high, false, Image.FORMAT_RGBA8)
	var clear: int = of.clear
	while clear > of.clear - 4 and _shows_skin(chest, bare, clear, of): # a short sleeve that ends before
		clear -= 1
	for x in range(-ends[0], of.long + ends[1]):
		var column := _column(chest, maxi(of.joint + x, clear), of)
		var thick := minf(column.size(), roundf(lerpf(of.thick[0], of.thick[1], clampf(x / float(of.long), 0.0, 1.0))))
		var past := maxf(-x - 0.5, x + 0.5 - of.long)
		if past > 0.0:
			var round_end := thick / 2.0
			thick = minf(thick, 2.0 * roundf(sqrt(maxf(0.0, round_end * round_end - past * past))))
		var top := high / 2 - int(thick) / 2
		for i in int(thick):
			piece.set_pixel(ends[0] + 1 + x, top + i, column[i if i < int(thick) / 2 else column.size() - int(thick) + i])
	return [ImageTexture.create_from_image(piece), Vector2(ends[0] + 1, high / 2), 0.0]


static func _shows_skin(chest: Image, bare: Image, x: int, of: Dictionary) -> bool:
	for y in range(int(of.middle) - 4, int(of.middle) + 5):
		if bare.get_pixel(x, y).a > 0.0 and (chest.get_pixel(x, y) == bare.get_pixel(x, y) or Wardrobe.is_tanned(chest.get_pixel(x, y))):
			return true
	return false


## The pixels of the arm in one column, from its upper edge to its lower one.
static func _column(chest: Image, x: int, of: Dictionary) -> Array:
	var middle := roundi(of.middle + (x - of.clear) * of.falls)
	var column := []
	for way: int in [-1, 1]:
		var y := middle if way < 0 else middle + 1
		while absi(y - middle) < (8 if way < 0 else 7) and chest.get_pixel(x, y).a > 0.0:
			if way < 0:
				column.push_front(chest.get_pixel(x, y))
			else:
				column.append(chest.get_pixel(x, y))
			y += way
	return column


## Where the arm came out of a vest one would look at the shirt below it, as wide as a raised shoulder. And behind the vest
## is only the other arm.
static func _close_vest(body: Image, vest: Image) -> void:
	for y in range(ARMHOLE.position.y, BELT.y):
		var seen := {}
		var most := Color.TRANSPARENT
		var back := -1
		for x in range(40, ARMHOLE.position.x):
			var ink := vest.get_pixel(x, y)
			if ink.a > 0.0:
				back = x if back < 0 else back
				seen[ink] = seen.get(ink, 0) + 1
				if seen[ink] > seen.get(most, 0):
					most = ink
		if back < 0:
			continue
		body.fill_rect(Rect2i(0, y, back, 1), Color.TRANSPARENT)
		if y < ARMHOLE.end.y:
			body.fill_rect(Rect2i(ARMHOLE.position.x, y, ARMHOLE.size.x, 1), most)
			body.set_pixel(ARMHOLE.end.x - 1, y, vest.get_pixel(ARMHOLE.end.x - 1, ARMHOLE.end.y + 4))
			body.fill_rect(Rect2i(ARMHOLE.end.x, y, 20, 1), Color.TRANSPARENT)
		else: # a tie or a sleeve that hung in front
			var front := ARMHOLE.end.x
			while vest.get_pixel(front, y).a > 0.0:
				front += 1
			body.fill_rect(Rect2i(front, y, 20, 1), Color.TRANSPARENT)


## Light, middle and dark of the hand, whatever it wears.
static func _tones(chest: Image) -> Array:
	var all := []
	for y in range(PALM.position.y, PALM.end.y):
		for x in range(PALM.position.x, PALM.end.x):
			var ink := chest.get_pixel(x, y)
			if ink.a > 0.5 and not ink.is_equal_approx(INK):
				all.append(ink)
	if all.is_empty():
		all = [INK if chest.get_pixelv(PALM.get_center()).a > 0.5 else Color("d8b093")]
	all.sort_custom(func(one: Color, other: Color) -> bool: return one.get_luminance() > other.get_luminance())
	return [all[int(all.size() * 0.2)], all[int(all.size() * 0.6)], all[mini(int(all.size() * 0.92), all.size() - 1)].darkened(0.12)]
