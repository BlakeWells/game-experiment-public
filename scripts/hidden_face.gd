class_name HiddenFace
extends Node2D
## The mimic behind a grille, looking into a hall or a room: its face between the slats, or upside down out of the hole
## in a ceiling, or round the edge of the door to the roof. It draws back when light falls on it, and comes again.

const FACE := preload("res://art/mimic_face.png")
## The openings between the slats of art/vent.png, from its middle, and the inside of the open one.
const SLOTS := [-13, -8, -3, 2, 7]
const INSIDE := Rect2(-26, -12, 52, 22)
## Of its face behind a grille, and out of the ceiling.
const EYES := Rect2(0, 0, 26, 24)
const HANGS := 34.0
## The bright spots in its eyes, in art/mimic_face.png.
const GLINTS := [Vector2(8, 13), Vector2(17, 14)]
## How near a beam has to be, and how long it stays away then.
const LIGHT_REACHES := 230.0
const SHY := Vector2(5.0, 11.0)

var game: Game
## In the ceiling of a hall, or in a wall.
var overhead := false
var is_open := false
## A steel door that it holds open by a hand's width. This node is where the picture of the door is then.
var ajar := false
## The gap at most, seen from there, where the face is in it, and its fingers.
const GAP := Rect2(59, 6, 11, 151)
const FACE_AT := 21.0
const FINGERS_AT := 78.0
## 0 when nothing can be seen of it.
var out := 0.0
var _shy := 0.0
var _said := false
## The little that its eyes give back, even in the dark.
var _glints := GlowDots.new()
var _face := Node2D.new()


func _init() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN # for the glints, the face is only seen in light
	_face.visibility_layer = PixelRenderer.ART
	_face.draw.connect(_draw_face)
	add_child(_face)
	z_index = 1
	add_child(_glints)


func is_seen() -> bool:
	return out > 0.4 and is_inside_tree() and game.sight.visible_at(position.x) > 0.5


func _process(delta: float) -> void:
	var survivor := game.survivor
	var far := absf(survivor.world_x - position.x)
	if game.flashlight.on and far < LIGHT_REACHES * game.flashlight.far() and (position.x - survivor.world_x) * game.flashlight.side(survivor) > 0.0 and out > 0.3:
		_shy = randf_range(SHY.x, SHY.y)
	_shy = maxf(0.0, _shy - delta)
	var before := out
	out = move_toward(out, 0.0 if _shy > 0.0 else 1.0, delta * (4.0 if _shy > 0.0 else 0.45))
	if is_seen() and far < 260.0 and not _said:
		_said = true
		game.needs.take({"sanity": -0.05})
		game.say("The door to the stairs is open a hand's width. Something stands in it." if ajar else "Something is looking at me from up there." if overhead else "There is a face behind the grille.")
	if out != before:
		_face.queue_redraw()
		_shine()


func _shine() -> void:
	var dots := []
	if ajar and out >= 1.0:
		dots.append([Rect2(Vector2(GAP.position.x + 6, FACE_AT + 13), Vector2(1, 1)), Color(0.55, 0.57, 0.5)])
		_glints.put(dots)
		return
	if out >= 1.0 and (is_open or not overhead):
		for eye: Vector2 in GLINTS:
			var at := Vector2(13, 3) - eye - Vector2(1, 1) + Vector2(0, HANGS) if overhead else Vector2(-13, INSIDE.position.y - 2.0) + eye
			if not is_open: # through the third slot
				at.y = SLOTS[2] + 1.0
			dots.append([Rect2(at.round(), Vector2(1, 1)), Color(0.55, 0.57, 0.5)])
	_glints.put(dots)


func _draw_face() -> void:
	if out <= 0.0:
		return
	var dim := Color(0.62, 0.64, 0.66, 1.0)
	if ajar: # first the door moves, then the fingers come round it, and then the face
		var wide := roundf(GAP.size.x * smoothstep(0.0, 0.5, out))
		_face.draw_rect(Rect2(GAP.end.x - wide, GAP.position.y, wide, GAP.size.y), Color("06080a"))
		_face.draw_rect(Rect2(GAP.end.x - wide, GAP.position.y, 1, GAP.size.y), Color("5d2c24"))
		if out > 0.5:
			for i in 4:
				_face.draw_rect(Rect2(GAP.position.x - 4, FINGERS_AT + i * 4, 6, 2), Color("7f847c"))
				_face.draw_rect(Rect2(GAP.position.x - 4, FINGERS_AT + i * 4 + 2, 5, 1), Color("3d423d"))
			var shows := roundf(9.0 * smoothstep(0.5, 1.0, out))
			_face.draw_texture_rect_region(FACE, Rect2(GAP.end.x - shows, FACE_AT, shows, 34), Rect2(4, 0, shows, 34), dim)
		return
	if overhead:
		if not is_open: # fingers through the bars
			for i in 4:
				_face.draw_rect(Rect2(-13 + i * 6, 3, 2, roundf((6 - absi(i - 1)) * out)), Color("7f847c"))
			return
		var shown := roundf(HANGS * smoothstep(0.0, 1.0, out)) # the top of its head comes first
		_face.draw_set_transform(Vector2(13, 3), PI)
		_face.draw_texture_rect_region(FACE, Rect2(0, -shown, 26, shown), Rect2(0, 0, 26, shown), dim)
		return
	var side := roundf((1.0 - smoothstep(0.0, 1.0, out)) * 30.0)
	if is_open:
		var left := maxf(-13.0 + side, INSIDE.position.x)
		var wide := minf(26.0, INSIDE.end.x - left)
		_face.draw_texture_rect_region(FACE, Rect2(left, INSIDE.position.y, wide, 22), Rect2(0, 2, wide, 22), dim.darkened(0.25))
		return
	for slot: int in SLOTS:
		_face.draw_texture_rect_region(FACE, Rect2(-13, slot, 26, 2), Rect2(0, slot + 15, 26, 2), Color(dim.darkened(0.15), out))
