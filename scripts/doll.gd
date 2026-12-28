class_name Doll
extends Node2D
## Somebody in pieces that turn on their joints: trunk, head, and both legs as thigh, shin and foot. Arms does the same for the
## arms. The pieces are cut out of the picture of them standing, whatever they wear and whatever their body is, so nothing has
## to be drawn for new clothes, and every movement goes smoothly from one pose to the next. See Surrender for the movements.
##
## Angles are in degrees, clockwise if they face right: a thigh at -90 points ahead, a shin at 90 points back, a trunk at 90
## lies on its belly. However they are bent, the lowest part of them touches the ground.

## The joints of the legs, by row of the picture of somebody standing, and the column between both legs.
const HIP := 77
const KNEE := 102
const ANKLE := 126
const BETWEEN := 51
## The middle of the picture, and the row below the soles.
const MIDDLE := 50
const FLOOR := 138
## So far below the belt a jacket goes on. Anything longer would stand out like a board.
const HEM := 10
## Nothing narrower than this stands beside a leg.
const STRAY := 3
## Lying down, the other leg is so much further up in the picture, as it is further away.
const BESIDE := 3.0
## In a pose: where the hips are, ahead of where they stood, and then these angles.
enum {HIPS, TRUNK, HEAD, THIGH, SHIN, FOOT, FAR_THIGH, FAR_SHIN, FAR_FOOT}
const LIMBS := ["thigh", "shin", "foot"]
## From behind to the front.
const ORDER := ["far_foot", "far_shin", "far_thigh", "foot", "shin", "thigh", "trunk", "head"]

static var _cuts := {}

## Pieces by name: [picture, the joint in it].
var _cut := {}
var _sprites := {}
## Where the near shoulder is now, and the chest, with this node as the origin.
var shoulder := Vector2.ZERO
var chest := Vector2.ZERO
var trunk_turn := 0.0


func _init() -> void:
	var clean := ShaderMaterial.new()
	clean.shader = preload("res://shaders/turned_pixels.gdshader")
	for part: String in ORDER:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.material = clean
		_sprites[part] = sprite
		add_child(sprite)
		sprite.add_to_group("alive") # only seen where the survivor can see


func trunk() -> Sprite2D:
	return _sprites.trunk


func set_layers(layers: int) -> void:
	visibility_layer = layers
	for part: Sprite2D in _sprites.values():
		part.visibility_layer = layers


## Puts on what somebody wears. `about` is like Folk.data.
func dress(about: Dictionary, key: String) -> void:
	var cut := cut_of(about, key)
	if cut != _cut:
		wear(cut)


func wear(cut: Dictionary) -> void:
	_cut = cut
	for part: String in ORDER:
		_sprites[part].texture = cut[part][0]
		_sprites[part].offset = -cut[part][1]


## Takes on a pose. Everything is counted from the ground below the middle of them.
func bend(pose: Array) -> void:
	var turns := {trunk = pose[TRUNK], head = pose[HEAD], thigh = pose[THIGH], shin = pose[SHIN], foot = pose[FOOT],
		far_thigh = pose[FAR_THIGH], far_shin = pose[FAR_SHIN], far_foot = pose[FAR_FOOT]}
	for part: String in turns:
		turns[part] = snappedf(deg_to_rad(turns[part]), Arms.STEP)
	trunk_turn = turns.trunk
	var at := {trunk = Vector2.ZERO, head = (_cut.neck as Vector2).rotated(trunk_turn)}
	for side: String in ["", "far_"]:
		at[side + "thigh"] = _cut[side + "hip"] * Vector2(cos(trunk_turn), 1.0) - Vector2(0, BESIDE * absf(sin(trunk_turn)) * float(side != ""))
		at[side + "shin"] = at[side + "thigh"] + (_cut[side + "knee"] as Vector2).rotated(turns[side + "thigh"])
		at[side + "foot"] = at[side + "shin"] + (_cut[side + "ankle"] as Vector2).rotated(turns[side + "shin"])
	var lowest := -INF
	for part: String in ORDER:
		for spot: Vector2 in _cut[part][2]:
			lowest = maxf(lowest, at[part].y + spot.rotated(turns[part]).y)
	var by := Vector2(_cut.stands + pose[HIPS], -lowest)
	for part: String in ORDER:
		_sprites[part].position = (at[part] + by).round()
		_sprites[part].rotation = turns[part]
	shoulder = ((_cut.shoulder as Vector2).rotated(trunk_turn) + by).round()
	chest = shoulder + Vector2(6, 10).rotated(trunk_turn)


# --- cutting ----------------------------------------------------------------------------------------------------------------

static func cut_of(about: Dictionary, key: String) -> Dictionary:
	if not _cuts.has(key):
		if _cuts.size() >= 24:
			_cuts.erase(_cuts.keys()[0])
		_cuts[key] = _make(FolkArms.wears_of(about), about.woman, int(about.get("beard", 0)), FolkArms.build_of(about))
	return _cuts[key]


static func _make(wears: Dictionary, woman: bool, beard: int, build: String) -> Dictionary:
	var parts := GrabbedLook.make(wears, woman, beard, build)
	wears = parts._wears
	var by: Vector2i = ArmedLook.FITS[Wardrobe.SIDE][0]
	var belt := ArmedLook.BELT.y + by.y
	var all := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
	var before := Wardrobe._only
	Wardrobe._only = Wardrobe._cell(Wardrobe.SIDE)
	var legs := Wardrobe._sheet(parts._of + wears.get("trousers", "legs")).duplicate() as Image
	Wardrobe._lay(legs, Wardrobe._sheet(parts._of + wears.get("shoes", "feet")))
	legs.fill_rect(Rect2i(0, 0, all.size.x, belt - 1), Color.TRANSPARENT)
	var lower := _empty()
	lower.blend_rect(parts._hips, all, by)
	lower.blend_rect(legs, all, Vector2i.ZERO)
	ArmedLook._mend(lower, belt + 6, belt + 26)
	var body := parts._body
	if wears.has("armed"): # drawn without arms
		body = Wardrobe._whole(wears.armed).get_region(all)
	var upper := _empty()
	upper.blend_rect(body, all, by)
	if build:
		lower = Wardrobe._reshaped(lower, build)
		upper = Wardrobe._reshaped(upper, build)
	Wardrobe._only = before
	EatingLook._clear_threads(lower)
	upper.fill_rect(Rect2i(0, belt + HEM, all.size.x, all.size.y), Color.TRANSPARENT)

	var made := {}
	var hips := Vector2(_middle(lower, HIP), HIP)
	made.stands = hips.x - MIDDLE
	for side: String in ["", "far_"]:
		var leg := lower.duplicate() as Image
		if side:
			leg.fill_rect(Rect2i(0, 0, BETWEEN + 1, all.size.y), Color.TRANSPARENT)
		else:
			leg.fill_rect(Rect2i(BETWEEN + 1, 0, all.size.x, all.size.y), Color.TRANSPARENT)
		_clear_other(leg)
		var joints := []
		for row: int in [HIP, KNEE, ANKLE]:
			joints.append(Vector2(_middle(leg, row), row))
		made[side + "hip"] = joints[0] - hips
		made[side + "knee"] = joints[1] - joints[0]
		made[side + "ankle"] = joints[2] - joints[1]
		for i in 3:
			made[side + LIMBS[i]] = _piece(leg, joints[i], joints[i + 1] if i < 2 else Vector2.INF)
	var trunk_of := lower.duplicate() as Image
	_round_off(trunk_of, hips, 1.0)
	trunk_of.blend_rect(upper, all, Vector2i.ZERO)
	made.trunk = _cut_out(trunk_of, hips)
	var neck := parts._neck + Vector2(by)
	made.head = _cut_out(parts._head, parts._neck)
	made.neck = neck - hips
	made.shoulder = Vector2(ArmedLook.SHOULDER + by + EatingLook.SHOULDERS.get(build, Vector2i.ZERO)) - hips
	return made


static func _empty() -> Image:
	return Image.create_empty(Wardrobe.FRAME.x, Wardrobe.FRAME.y, false, Image.FORMAT_RGBA8)


## First and last column in a row.
static func _wide(of: Image, row: int) -> Vector2i:
	var used := of.get_region(Rect2i(0, row, of.get_width(), 1)).get_used_rect()
	return Vector2i(used.position.x, used.end.x - 1) if used.has_area() else Vector2i(BETWEEN, BETWEEN)


## What is left of the line around the other leg.
static func _clear_other(leg: Image) -> void:
	for y in range(HIP, leg.get_height()):
		var runs := []
		for x in leg.get_width():
			if leg.get_pixel(x, y).a > 0.0:
				if runs.is_empty() or runs[-1].y != x - 1:
					runs.append(Vector2i(x, x))
				runs[-1].y = x
		var longest: Vector2i = runs.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return a if a.y - a.x >= b.y - b.x else b) if runs else Vector2i.ZERO
		for run: Vector2i in runs:
			if run != longest and run.y - run.x < STRAY:
				leg.fill_rect(Rect2i(run.x, y, run.y - run.x + 1, 1), Color.TRANSPARENT)


static func _middle(of: Image, row: int) -> float:
	var wide := _wide(of, row)
	return roundf((wide.x + wide.y + 1) / 2.0)


## Part of a leg from one joint to the next, or to its end, with round ends that fit into each other.
static func _piece(leg: Image, from: Vector2, to: Vector2) -> Array:
	var part := leg.duplicate() as Image
	_round_off(part, from, -1.0)
	if to != Vector2.INF:
		_round_off(part, to, 1.0)
	return _cut_out(part, from)


## Beyond a joint, down (1) or up (-1), only a half circle is left, with the line that goes round all clothes.
static func _round_off(part: Image, joint: Vector2, way: float) -> void:
	var wide := _wide(part, int(joint.y))
	var radius := (wide.y - wide.x + 1) / 2.0
	var middle := Vector2((wide.x + wide.y + 1) / 2.0, joint.y + 0.5)
	for y in part.get_height():
		if (y - joint.y) * way <= 0.0:
			continue
		for x in part.get_width():
			var far := (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(middle)
			if far > radius:
				part.set_pixel(x, y, Color.TRANSPARENT)
			elif far > radius - 1.0 and part.get_pixel(x, y).a > 0.0:
				part.set_pixel(x, y, ArmedLook.INK)


## [picture, joint in it, outline around that joint].
static func _cut_out(part: Image, joint: Vector2) -> Array:
	var used := part.get_used_rect()
	if not used.has_area():
		used = Rect2i(joint, Vector2i.ONE)
	var spots := PackedVector2Array()
	for y in range(used.position.y, used.end.y):
		var row := part.get_region(Rect2i(0, y, part.get_width(), 1)).get_used_rect()
		if row.has_area():
			for x: int in [row.position.x, row.end.x]:
				spots.append(Vector2(x, y) - joint)
				spots.append(Vector2(x, y + 1) - joint)
	return [ImageTexture.create_from_image(part.get_region(used)), joint - Vector2(used.position), Geometry2D.convex_hull(spots)]
