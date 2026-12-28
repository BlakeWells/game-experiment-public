class_name KillFigure
extends Arms
## Somebody in a kill by a convert, in pieces like those of Surrender, but also lifted, torn or without a head. KillMoves says
## how they move, and ConvertKill plays it. It works for all clothes and bodies, nothing is drawn for it. What is left of
## somebody afterwards is made here as well, see `left_of`.

const RED := [Color("2a0a0d"), Color("4a1216"), Color("7a1d20"), Color("9c2f31")]
const PINK := [Color("4a1216"), Color("a8474a"), Color("c96f6a")]
const BONE := [Color("8d8672"), Color("d8d0b4")]
const SKIN := [Color("8a5a44"), Color("b98468")]
## What they lie there as, by the kind of kill: which half, with a head, and how far they are open.
const LEFT := {
	"guts": {half = "", head = true, gutted = 1.0},
	"mauls": {half = "", head = true, gutted = 1.0},
	"bites": {half = "", head = false, gutted = 0.0},
	"halves": {half = "upper", head = true, gutted = 0.0},
	"legs": {half = "lower", head = false, gutted = 0.0},
}
## Blood on them, in this order: [part, where on it, how big]. The same ones every time, so that nothing jumps in the end.
const STAINS := [["trunk", Vector3(0.6, 0.5, 4.4)], ["trunk", Vector3(0.45, 0.25, 3.8)], ["thigh", Vector3(0.6, 0.2, 4.2)], ["near_1", Vector3(0.6, 0.5, 3.4)], ["head", Vector3(0.7, 0.75, 3.0)], ["trunk", Vector3(0.7, 0.75, 4.8)],
	["far_thigh", Vector3(0.5, 0.35, 4.0)], ["near_2", Vector3(0.5, 0.5, 3.0)], ["head", Vector3(0.5, 0.9, 3.2)], ["trunk", Vector3(0.3, 0.6, 3.6)], ["shin", Vector3(0.6, 0.3, 3.4)], ["near_0", Vector3(0.5, 0.6, 3.2)], ["far_1", Vector3(0.5, 0.5, 3.4)], ["thigh", Vector3(0.4, 0.7, 3.4)]]
## What gets on a convert meanwhile: its face, its chest and its arms up to the elbows.
const SPLASHES := [["near_2", Vector3(0.5, 0.4, 5.0)], ["near_1", Vector3(0.7, 0.5, 4.2)], ["far_2", Vector3(0.5, 0.4, 5.0)], ["trunk", Vector3(0.7, 0.2, 4.6)], ["head", Vector3(0.7, 0.8, 4.4)], ["far_1", Vector3(0.7, 0.5, 4.2)], ["trunk", Vector3(0.6, 0.45, 5.0)],
	["thigh", Vector3(0.6, 0.3, 4.0)], ["head", Vector3(0.5, 0.95, 4.0)], ["near_1", Vector3(0.3, 0.5, 4.0)], ["trunk", Vector3(0.45, 0.7, 4.4)], ["shin", Vector3(0.6, 0.4, 3.4)]]
## The room around the feet in which they are painted when they are made into one picture.
const CANVAS := Rect2i(-110, -130, 220, 170)
const FROM_BEHIND := ["far_1", "far_0", "far_2", "far_foot", "far_shin", "far_thigh", "foot", "shin", "thigh", "trunk", "head", "near_1", "near_0", "near_2"]
## At most so often a second the glitch jumps, as in mimic.gdshader.
const HZ := 2.6

static var _left := {}
## Those that are only half done: [figure, picture, how many of its pieces are in it].
static var _making := {}

## What the flaps of the face are multiplied with.
var _tint := Color.WHITE
var doll := Doll.new()
var side := 1.0
var is_convert := false
var has_head := true
## "" is whole, "upper" and "lower" are what is left of somebody torn apart.
var half := ""
## How wide the wound in the belly is, from 0 to 1.
var gutted := 0.0
## 0 is the open face as ever, 1 spread wide, 2 shut around whatever is in between.
var maw := 0.0
var bulge := 0.0
## Steel around both wrists.
var cuffed := false
## How far the claws bend in, and whether the color is gone from its skin.
var curls := 0.0
var is_grey := false
const GREYS := 0.65
var _look: ShotLook
var _key := ""
## How far down in the picture they come to lie, once they do.
var nearer := 13.0
## How much of STAINS or SPLASHES is on them.
var bloody := 0
var _pieces := {}
var _over := Node2D.new()
var _under := Node2D.new()
var _mouth := Vector2.ZERO
## The middle of an open face from the neck, how far it reaches, and how far around the head and the other pieces it is torn.
const FACE := Vector2(5, -13)
const REACHES := 24.0
const BEYOND_FACE := Vector2(30, 26)
const BEYOND := Vector2(16, 6)
var _glitch := {}
var _torn := 0.0
var _time := 0.0
var _clean: Material


func _init() -> void:
	super()
	add_child(_under)
	move_child(_under, 1)
	add_child(doll)
	move_child(doll, 2)
	_front.z_index = 2
	_over.z_index = 3
	add_child(_over)
	_over.draw.connect(_draw_over)
	_under.draw.connect(_draw_under)
	_pieces = doll._sprites.duplicate()
	for i in 3:
		_pieces["near_%d" % i] = _near[i]
		_pieces["far_%d" % i] = _far[i]
	_clean = doll.trunk().material
	for part: String in _pieces:
		(_pieces[part] as Sprite2D).draw.connect(_draw_blood.bind(part))
		_pieces[part].add_to_group("alive") # only seen where the survivor can see
	for layer: Node2D in [_over, _under]:
		layer.add_to_group("alive")


func dress(about: Dictionary, convert: bool) -> void:
	is_convert = convert
	var skin: Vector3 = Wardrobe.SKINS.get(Wardrobe.looks_of(FolkArms.wears_of(about)).skin, Vector3.ONE)
	_tint = Color(skin.x, skin.y, skin.z)
	doll._cut = {}
	if TurnedPieces.is_one(about):
		var made := TurnedPieces.of(about.career)
		doll.wear(made.cut)
		wear(made.arms)
		return
	doll.dress(about, Folk.key_of(about))
	var pieces: Array = FolkArms.look_of(about, Folk.key_of(about)).pieces
	if convert:
		var look := ShotLook.of(about, true)
		_look = look
		_key = Folk.key_of(about)
		doll._cut = doll._cut.duplicate()
		var head := _head_of(Folk.key_of(about), look, 0.0)
		doll._cut.head = head
		doll._sprites.head.texture = head[0]
		doll._sprites.head.offset = -head[1]
		var face := Wardrobe._sheet("open_4").get_region(Wardrobe._cell(ArmedLook.FROM)).get_used_rect()
		_mouth = Vector2(face.get_center()) - look._parts._neck
		pieces = pieces.duplicate()
		pieces[2] = [_claw(), ShotLook.WRIST, PI / 2.0]
	wear(pieces)
	for part: String in _pieces: # what is painted on them goes by the picture
		_pieces[part].queue_redraw()


static var _heads := {}

## An open head as a piece of Doll. Cut only once.
static func _head_of(key: String, look: ShotLook, grey: float) -> Array:
	key = "%s %.2f" % [key, grey]
	if not _heads.has(key):
		if _heads.size() >= 24:
			_heads.erase(_heads.keys()[0])
		_heads[key] = Doll._cut_out(look._in_tone(4, grey)[0] if grey > 0.0 else look._heads[4], look._parts._neck)
	return _heads[key]


static var _claws: ImageTexture

static func _claw() -> ImageTexture:
	if _claws == null:
		_claws = ImageTexture.create_from_image(ShotLook._claw)
	return _claws


## Whoever is near something that may kill them: their pieces are cut one step at a time, so that nothing stops later. True when
## there was something left to do.
static func prepare(about: Dictionary) -> bool:
	var key := Folk.key_of(about)
	if not Doll._cuts.has(key):
		Doll.cut_of(about, key)
		return true
	if not FolkArms._looks.has(key):
		FolkArms.look_of(about, key)
		return true
	return false


## `hands` are palms from the near shoulder, or spots in the stage if `pinned`.
func pose_as(pose: Array, x: float, up: float, hands: Array, pinned: Array, turns: Array) -> void:
	scale.x = side
	position = Vector2(roundf(x), roundf(nearer * smoothstep(35.0, 85.0, absf(pose[Doll.TRUNK])) if not is_convert else 0.0))
	doll.bend(pose)
	for sprite: Sprite2D in doll._sprites.values():
		sprite.position.y -= roundf(up)
	doll.shoulder.y -= roundf(up)
	tilts = doll.trunk_turn
	show_half()
	_front.position = doll.shoulder
	holds.position = doll.shoulder
	_behind.position = doll.shoulder
	var at := []
	for i in 2:
		at.append((hands[i] as Vector2).lerp((to_mine(pinned[i][0]) - doll.shoulder), pinned[i][1]) if pinned[i] else hands[i])
	near = at[0]
	far = at[1]
	near_turn = near.angle() if is_nan(turns[0]) else turns[0]
	far_turn = far.angle() if is_nan(turns[1]) else turns[1]
	update()
	var layers := PixelRenderer.ART | PixelRenderer.OCCLUDER
	set_layers(layers)
	doll.set_layers(layers)
	_over.visibility_layer = layers
	_under.visibility_layer = layers
	visibility_layer = layers
	doll.trunk().queue_redraw()
	_over.queue_redraw()
	_under.queue_redraw()


## Puts every piece where it is in a shape of Ragdoll. This node is on the line of their feet, where they stood.
func lay(shape: PackedFloat32Array) -> void:
	var cut := doll._cut
	var hips := Vector2(shape[Ragdoll.X], shape[Ragdoll.Y])
	var turn := snappedf(shape[Ragdoll.TRUNK], STEP)
	doll.trunk_turn = turn
	_lay_piece(doll._sprites.trunk, hips, turn)
	_lay_piece(doll._sprites.head, hips + (cut.neck as Vector2).rotated(turn), shape[Ragdoll.HEAD])
	doll._sprites.head.visible = has_head and half != "lower"
	if not has_head:
		_over.queue_redraw()
	for leg: Array in [["", Ragdoll.THIGH, 0.0], ["far_", Ragdoll.FAR_THIGH, Doll.BESIDE]]:
		var on := hips + (cut[leg[0] + "hip"] as Vector2) * Vector2(cos(turn), 1.0) - Vector2(0, leg[2] * absf(sin(turn)))
		var joints := [cut[leg[0] + "knee"], cut[leg[0] + "ankle"], Vector2.ZERO]
		for i in 3:
			_lay_piece(doll._sprites[leg[0] + Doll.LIMBS[i]], on, shape[leg[1] + i])
			on += (joints[i] as Vector2).rotated(shape[leg[1] + i])
	doll.shoulder = (hips + (cut.shoulder as Vector2).rotated(turn)).round()
	swing([shape[Ragdoll.UPPER], shape[Ragdoll.FORE], shape[Ragdoll.FAR_UPPER], shape[Ragdoll.FAR_FORE]])
	_solid()


func _lay_piece(piece: Sprite2D, on: Vector2, turn: float) -> void:
	piece.position = on.round()
	piece.rotation = snappedf(turn, STEP)


## Both arms by where they point: near upper arm and forearm, then the far ones. The hands go on that way.
func swing(ways: Array) -> void:
	tilts = doll.trunk_turn
	_front.position = doll.shoulder
	_behind.position = doll.shoulder
	holds.position = doll.shoulder
	var long: Vector2 = doll._cut.get("arm", Vector2(UPPER, FORE))
	for arm: Array in [[_near, Vector2.ZERO, ways[0], ways[1]], [_far, FAR_SHOULDER, ways[2], ways[3]]]:
		var joint: Vector2 = arm[1] + Vector2.from_angle(arm[2]) * long.x
		_turn(arm[0][0], arm[1], arm[2])
		_turn(arm[0][1], joint, arm[3])
		_turn(arm[0][2], joint + Vector2.from_angle(arm[3]) * long.y, arm[3] + curls)


## The same by a pose of Doll, with the feet on the ground.
func stand_as(pose: Array, ways: Array) -> void:
	doll.bend(pose)
	swing(ways)
	_solid()


## Where the upper arm and the forearm point that bring a palm there. Both spots are counted from the near shoulder.
func reach(palm: Vector2, shoulder: Vector2) -> Array:
	var long: Vector2 = doll._cut.get("arm", Vector2(UPPER, FORE))
	var a := long.x
	var b := long.y + PALM
	var away := palm - shoulder
	var gap := clampf(away.length(), absf(a - b) + 1.0, a + b - 0.1)
	var way := away.normalized() if away.length() > 0.01 else Vector2.DOWN
	var along := (a * a - b * b + gap * gap) / (2.0 * gap)
	var joint := shoulder + way * along + Vector2(-way.y, way.x) * sqrt(maxf(0.0, a * a - along * along))
	return [(joint - shoulder).angle(), (shoulder + way * gap - joint).angle()]


func shape_now(pose: Array, ways: Array) -> PackedFloat32Array:
	var hips: Vector2 = doll._sprites.trunk.position
	var shape := PackedFloat32Array([hips.x, hips.y])
	for i in range(Doll.TRUNK, Doll.FAR_FOOT + 1):
		shape.append(deg_to_rad(pose[i]))
	shape.append_array(PackedFloat32Array(ways))
	return shape


## What all of it takes up, around this node.
func box() -> Rect2:
	var all := Rect2()
	for part: String in doll._sprites:
		var piece := doll._sprites[part] as Sprite2D
		for spot: Vector2 in doll._cut[part][2]:
			var at_spot := piece.position + spot.rotated(piece.rotation)
			all = Rect2(at_spot, Vector2.ZERO) if not all.has_area() and all.position == Vector2.ZERO else all.expand(at_spot)
	for layer: Node2D in [_front, _behind]:
		for i in 2:
			all = all.expand(layer.position + (_near if layer == _front else _far)[i + 1].position)
	return all


## The middle of the face, in the room.
func face_now() -> Vector2:
	return doll._sprites.head.global_transform * FACE


## In all the layers a person is in.
func _solid() -> void:
	if visibility_layer == PixelRenderer.ART | PixelRenderer.OCCLUDER and doll.trunk().visibility_layer == visibility_layer:
		return
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	set_layers(visibility_layer)
	doll.set_layers(visibility_layer)
	_over.visibility_layer = visibility_layer
	_under.visibility_layer = visibility_layer


## The color goes out of the skin of a dead convert.
func turn_grey() -> void:
	if is_grey or not is_convert or _look == null:
		return
	is_grey = true
	var pale: Array = _look._in_tone(4, GREYS)
	var head := _head_of(_key, _look, GREYS)
	doll._sprites.head.texture = head[0]
	doll._sprites.head.offset = -head[1]
	wear(pale[1].map(func(piece: Array) -> Array: return [ImageTexture.create_from_image(piece[0]), piece[1], piece[2]]))
	for part: String in _pieces:
		_pieces[part].queue_redraw()


func to_mine(spot: Vector2) -> Vector2:
	return (spot - position) * Vector2(side, 1.0)


func to_stage(spot: Vector2) -> Vector2:
	return position + spot * Vector2(side, 1.0)


## Spots of them, in the stage.
func at(what: String, further := Vector2.ZERO) -> Vector2:
	var hips: Vector2 = doll._sprites.trunk.position
	var up := {"hips": Vector2.ZERO, "belly": Vector2(9, -9), "waist": Vector2(0, -8), "ribs": Vector2(8, -22), "chest": Vector2(6, -30), "back": Vector2(-8, -24)}
	if what == "hand":
		return to_stage(_front.position + near)
	if what == "far_hand":
		return to_stage(_front.position + far)
	if what == "neck":
		return to_stage((doll._sprites.head as Sprite2D).position + further)
	if what == "face":
		return to_stage((doll._sprites.head as Sprite2D).position + Vector2(3, -13).rotated(doll._sprites.head.rotation) + further)
	if what == "mouth":
		return to_stage((doll._sprites.head as Sprite2D).position + _mouth.rotated(doll._sprites.head.rotation) + further)
	return to_stage(hips + ((up[what] as Vector2) + further).rotated(doll.trunk_turn))


# --- blood and glitch --------------------------------------------------------------------------------------------------------

func stain(much: int) -> void:
	bloody += much
	for part: String in _pieces:
		_pieces[part].queue_redraw()


func _stains_on(part: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for one: Array in (SPLASHES if is_convert else STAINS).slice(0, bloody):
		if one[0] == part:
			found.append(one[1])
	return found


func _draw_blood(part: String) -> void:
	var sprite := _pieces[part] as Sprite2D
	if sprite.texture == null:
		return
	sprite.draw_set_transform(sprite.offset)
	if cuffed and part in WRISTS:
		for spot: Array in _steel(sprite):
			sprite.draw_rect(Rect2(spot[0], Vector2.ONE), spot[1])
	if bloody > 0:
		Blood.paint(sprite, sprite.texture, Rect2i(Vector2i.ZERO, Vector2i(sprite.texture.get_size())), _stains_on(part), false, false)
	if part == "trunk" and half == "" and gutted > 0.0:
		for spot: Array in _wound(-sprite.offset, gutted):
			sprite.draw_rect(Rect2(spot[0], Vector2.ONE), spot[1])


## The end of the forearm, as [[pixel, color]].
const WRISTS := ["near_1", "far_1"]

static func _steel(forearm: Sprite2D) -> Array:
	var way := Vector2.from_angle(forearm.get_meta("turned", 0.0))
	var spots := []
	for along in 3:
		for across in range(-3, 4):
			var spot := Vector2i((-forearm.offset + way * (FORE - 3.0 + along) + way.orthogonal() * across).floor())
			if not spots.any(func(one: Array) -> bool: return one[0] == spot):
				spots.append([spot, Surrender.STEEL[2 if absi(across) == 3 else along]])
	return spots


## Open from the belt to the ribs: [[pixel, color]].
static func _wound(hips: Vector2, wide_open: float) -> Array:
	var spots := []
	for y in range(-int(6 + 18 * wide_open), 1):
		var wide := int((3.0 + 5.0 * wide_open) * sin(PI * clampf((y + 6 + 18 * wide_open) / (7.0 + 18 * wide_open), 0.08, 0.95)) + float(y % 2 == 0))
		for x in range(-wide, wide + 1):
			spots.append([Vector2i(hips) + Vector2i(5 + x, y), RED[1] if absi(x) >= wide - 1 else (BONE[0] if y < -12 and y % 4 == 0 else RED[0])])
	return spots


## Its shape does not hold, worst when it does the worst. Every piece slips for itself, and the flaps of the face hang beside
## where they were.
func disturb(amount: float, delta: float) -> void:
	_time += delta
	_torn = amount * PixelLight.restless
	for part: String in _pieces:
		var sprite := _pieces[part] as Sprite2D
		if _torn <= 0.02:
			sprite.material = _clean
			continue
		if not _glitch.has(part):
			_glitch[part] = Distortion.flesh(float(_glitch.size()))
			_glitch[part].set_shader_parameter("beyond", BEYOND_FACE if part == "head" else BEYOND)
		if part == "head":
			var middle := FACE - sprite.offset
			_glitch[part].set_shader_parameter("face", Vector3(middle.x, middle.y, REACHES))
		_glitch[part].set_shader_parameter("amount", _torn * (0.45 if part == "head" else 0.7))
		sprite.material = _glitch[part]


## How far the picture has slipped right now. It holds still between two jumps.
func _slips(number: float) -> Vector2:
	var tick := floorf(_time * HZ)
	var dice := fposmod(sin(tick * 12.9 + number * 78.2) * 437.5, 1.0)
	return Vector2(roundf((dice - 0.5) * 12.0 * _torn), roundf((fposmod(dice * 7.0, 1.0) - 0.5) * 4.0 * _torn))


# --- what is torn ----------------------------------------------------------------------------------------------------------

func _draw_under() -> void:
	if is_convert and maw > 0.0:
		_petals(_under, [-1.0, 0.45], true)


func _draw_over() -> void:
	if is_convert:
		if maw > 0.0:
			if _torn > 0.3:
				_over.draw_set_transform(_slips(3.0) * 1.6)
				_petals(_over, [-0.5, 0.95], false, Color(0.1, 0.2, 0.22, 0.45 * minf(_torn, 1.0)))
			_over.draw_set_transform(_slips(1.0) * 0.5)
			_petals(_over, [-0.5, 0.05, 0.95], false)
			_over.draw_set_transform(Vector2.ZERO)
		return
	for spot: Array in _stumps():
		_over.draw_rect(Rect2(spot[0], Vector2.ONE), spot[1])


## Everything that is torn off, as [[pixel, color]].
func _stumps() -> Array:
	var trunk := doll._sprites.trunk as Sprite2D
	var spots := []
	if not has_head and half != "lower":
		spots += _stump((doll._sprites.head as Sprite2D).position, doll.trunk_turn, 5, -1.0)
	if half == "upper":
		spots += _stump(trunk.position + Vector2(0, -4).rotated(doll.trunk_turn), doll.trunk_turn, 10, 1.0)
	if half == "lower":
		spots += _stump(trunk.position + Vector2(0, 1), doll.trunk_turn if absf(doll.trunk_turn) > 1.2 else 0.0, 9, -1.0)
	return spots


## Ragged flesh across an end of the body with the spine in the middle. `way` is -1 for up.
static func _stump(spot: Vector2, turn: float, wide: int, way: float) -> Array:
	var spots := []
	for x in range(-wide, wide + 1):
		var ragged := fposmod(sin(x * 12.9 + wide) * 437.5, 1.0)
		var long := int(2 + ragged * 4) if wide < 8 else int((9 if way > 0.0 else 2) + ragged * 6)
		var from := -3 + int(fposmod(ragged * 7.0, 1.0) * 4.0) # no straight edge anywhere
		if way > 0.0: # and narrower towards the end
			long = int((9.0 + ragged * 6.0) * (1.0 - 0.75 * pow(absf(x) / wide, 2.0)))
		for y in range(from, long):
			var ink: Color = RED[0] if y < from + 2 else (RED[1] if y == long - 1 or absi(x) == wide else (RED[3] if ragged > 0.6 else RED[2]))
			spots.append([(spot + Vector2(x, y * way).rotated(turn)).round(), ink])
	for y in range(0, 17 if way > 0.0 else 5): # the spine
		for x in 3:
			spots.append([(spot + Vector2(x - 1 + roundf(sin(y * 0.35)), y * way).rotated(turn)).round(), BONE[0] if y % 3 == 0 or x == 2 else BONE[1]])
	return spots


## The flaps of the face. Each hangs on the edge of the mouth, skin outside and flesh with teeth inside. Shut, they lie
## over whatever they have like a hood.
func _petals(on: CanvasItem, which: Array, behind: bool, shade := Color.TRANSPARENT) -> void:
	var head := doll._sprites.head as Sprite2D
	var mouth := (head.position + _mouth.rotated(head.rotation)).round()
	var opened := minf(maw, 1.0)
	var shut := clampf(maw - 1.0, 0.0, 1.0)
	var long := lerpf(10.0, 23.0, opened) + shut * 3.0 + bulge * 2.0
	if behind:
		on.draw_circle(mouth + Vector2(1, 0), 6.0 + 4.0 * opened, RED[0])
	for one: float in which:
		var spread := lerpf(one * 1.75, 0.0, shut) + head.rotation * (1.0 - 0.6 * shut)
		var root := mouth + Vector2(-2, one * (9.0 + 4.0 * shut + bulge * 3.0))
		var way := Vector2.from_angle(spread)
		var out := Vector2(0, one)
		var tip := root + way * long - out * (12.0 * shut) + Vector2(-way.y, way.x) * signf(one) * (1.0 - shut) * 5.0
		var middle := root + way * long * 0.55 + out * (4.0 * shut + 4.0 * bulge) - Vector2(-way.y, way.x) * signf(one) * (1.0 - shut) * 3.0
		var broad := lerpf(5.0, 7.5, shut)
		_strip(on, root, middle, tip, broad, shade if shade.a > 0.0 else RED[1])
		if shade.a > 0.0: # only where it was
			continue
		if shut > 0.4 and not behind:
			_strip(on, root, middle, tip, broad - 1.2, SKIN[1] * _tint)
			for i in 9: # veins, and what runs out between them
				var part := 0.08 + 0.1 * i
				var spot := root.lerp(middle, part).lerp(middle.lerp(tip, part), part)
				on.draw_rect(Rect2((spot + Vector2(0, 2.0 * sin(i * 2.1 + one * 9.0))).round(), Vector2(3, 1)), (SKIN[0] * _tint).lerp(RED[3], 0.5))
				if i > 5:
					on.draw_rect(Rect2((spot + Vector2(0, 3)).round(), Vector2(2, 2)), RED[2])
		else:
			_strip(on, root, middle, tip, broad - 1.2, RED[2])
			_strip(on, root, middle, tip, broad - 3.2, RED[3])
			for i in 5: # teeth
				var part := 0.2 + 0.15 * i
				var spot := root.bezier_interpolate(root.lerp(middle, 0.66), tip.lerp(middle, 0.66), tip, part)
				on.draw_rect(Rect2((spot + Vector2(0, 2 if i % 2 else -3)).round(), Vector2(2, 1)), BONE[1])


static func _strip(on: CanvasItem, root: Vector2, middle: Vector2, tip: Vector2, broad: float, ink: Color) -> void:
	var one := PackedVector2Array()
	var other := PackedVector2Array()
	var was := root
	for i in 11:
		var part := i / 10.0
		var spot := root.lerp(middle, part).lerp(middle.lerp(tip, part), part)
		var way := (spot - was).normalized() if i else (middle - root).normalized()
		was = spot
		var wide := maxf(0.6, broad * sqrt(maxf(0.0, 1.0 - pow(part, 2.5))) * (0.8 + 0.35 * sin(part * PI)))
		one.append(spot + Vector2(-way.y, way.x) * wide)
		other.append(spot - Vector2(-way.y, way.x) * wide)
	for i in 10: # in pieces, so that no bend can break it
		on.draw_colored_polygon(PackedVector2Array([one[i], one[i + 1], other[i + 1]]), ink)
		on.draw_colored_polygon(PackedVector2Array([one[i], other[i + 1], other[i]]), ink)


# --- what is left of them ----------------------------------------------------------------------------------------------------

## Somebody as they lie there after such a kill, or only their "legs": {picture, middle = from where they stood to the middle of the
## picture, below = how far it goes below the line of their feet}, all of it as if they faced right.
static func left_of(about: Dictionary, kind: String) -> Dictionary:
	while not make_left(about, kind):
		pass
	return _left["%s %s" % [Folk.key_of(about), kind]]


## The same in small steps, one in each picture, so that nothing stops for it. True once it is there.
static func make_left(about: Dictionary, kind: String) -> bool:
	var key := "%s %s" % [Folk.key_of(about), kind]
	if _left.has(key):
		return true
	if not _making.has(key):
		var one := KillFigure.new()
		one.dress(about, false)
		one.half = LEFT[kind].half
		one.has_head = LEFT[kind].head
		one.gutted = LEFT[kind].gutted
		one.bloody = STAINS.size()
		one.nearer = 0.0
		var moves := KillMoves.of("halves" if kind == "legs" else kind)
		var last: Dictionary = KillMoves.full(moves.legs if kind == "legs" else moves.they)[-1]
		one.pose_as(last.p, 0.0, last.up, [last.n, last.f], [[], []], [last.nt, last.ft])
		_making[key] = [one, Image.create_empty(CANVAS.size.x, CANVAS.size.y, false, Image.FORMAT_RGBA8), 0]
		return false
	var work: Array = _making[key]
	var figure := work[0] as KillFigure
	if work[2] < FROM_BEHIND.size():
		figure._add_to(work[1], FROM_BEHIND[work[2]])
		work[2] += 1
		return false
	figure.paint_stumps(work[1])
	figure.free()
	_making.erase(key)
	if _left.size() >= 24:
		_left.erase(_left.keys()[0])
	var used: Rect2i = work[1].get_used_rect()
	_left[key] = {picture = ImageTexture.create_from_image(work[1].get_region(used)), middle = used.get_center().x + CANVAS.position.x, below = float(used.end.y + CANVAS.position.y)}
	return true


func paint_stumps(on: Image, canvas := CANVAS) -> void:
	for spot: Array in _stumps():
		var at_pixel := Vector2i(spot[0]) - canvas.position
		if Rect2i(Vector2i.ZERO, canvas.size).has_point(at_pixel):
			on.set_pixelv(at_pixel, spot[1])


## Only what is left of somebody after such a kill.
func tear(kind: String) -> void:
	half = LEFT[kind].half
	has_head = LEFT[kind].head
	gutted = LEFT[kind].gutted
	show_half()


func show_half() -> void:
	for part: String in doll._sprites:
		doll._sprites[part].visible = half == "" or (part in ["trunk", "head"]) == (half == "upper")
	doll._sprites.head.visible = has_head and half != "lower"
	var trunk := doll.trunk()
	trunk.region_enabled = half == "upper" # nothing below the belt
	if trunk.region_enabled:
		trunk.region_rect = Rect2(0, 0, trunk.texture.get_width(), -trunk.offset.y - 1.0)
	_front.visible = half != "lower"
	_behind.visible = half != "lower"


## How they lie there after such a kill, as a shape of Ragdoll.
static func shape_left(kind: String) -> PackedFloat32Array:
	var moves := KillMoves.of(kind)
	var last: Dictionary = KillMoves.full(moves.they)[-1]
	var one := KillFigure.new()
	one.tilts = deg_to_rad(last.p[Doll.TRUNK])
	one.near = last.n
	one.far = last.f
	one.near_turn = one.near.angle() if is_nan(last.nt) else last.nt
	one.far_turn = one.far.angle() if is_nan(last.ft) else last.ft
	one.update()
	var ways := []
	for arm: Array in [one._near, one._far]:
		for i in 2:
			ways.append(arm[i].rotation + arm[i].get_meta("turned", 0.0))
	var shape := one.shape_now(last.p, ways)
	one.free()
	return shape


## One piece as it is now. See CANVAS for where in the picture that is.
func _add_to(on: Image, part: String, canvas := CANVAS) -> void:
	var sprite := _pieces[part] as Sprite2D
	var layer := sprite.get_parent() as Node2D
	if not sprite.visible or not layer.visible or sprite.texture == null:
		return
	var image := sprite.texture.get_image().duplicate() as Image
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var stained := _stains_on(part)
	for i in stained.size():
		for spot: Vector3i in Blood._where(sprite.texture, Rect2i(Vector2i.ZERO, image.get_size()), stained[i], i):
			image.set_pixel(spot.x, spot.y, Blood.WET if spot.z else Blood.DARK)
	if cuffed and part in WRISTS:
		for spot: Array in _steel(sprite):
			if Rect2i(Vector2i.ZERO, image.get_size()).has_point(spot[0]):
				image.set_pixelv(spot[0], spot[1])
	if part == "trunk" and half == "" and gutted > 0.0:
		for spot: Array in _wound(-sprite.offset, gutted):
			if Rect2i(Vector2i.ZERO, image.get_size()).has_point(spot[0]):
				image.set_pixelv(spot[0], spot[1])
	if sprite.region_enabled:
		image = image.get_region(Rect2i(sprite.region_rect))
	if layer == _behind:
		image = EatingLook._shaded(image)
	var from := layer.position if layer in [_front, _behind] else Vector2.ZERO
	EatingLook._turn(on, [image, -sprite.offset, 0.0], from + sprite.position - Vector2(canvas.position), sprite.rotation)
