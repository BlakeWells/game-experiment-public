class_name Distortion
extends RefCounted
## What converts do to the picture. One that shows its face can hardly be looked at: it and all around it tears, worst at the
## face, and the light around it comes apart. Its body stays like that when it is dead, but the lamps are left alone then. One
## that still passes for a person looks clean, and only lamps near it are a little uneasy.

## How badly the picture tears around one with an open face, how badly at the face, how far that reaches (1 is for a whole person).
## While it drags somebody along less of it tears, or nobody would see what it does.
const WITH_A_BODY := 0.3
const AROUND := 0.5
const AT_FACE := 1.0
## While it kills somebody one has to see what it does.
const AT_KILL := 0.7
const FACE_REACHES := 0.46
## The same at the face of a dead one, and how badly its body is torn.
const DEAD_FACE := 0.62
const DEAD_FACE_REACHES := 0.36
const DEAD := 0.75
const IN_BAG := 0.4
## Around one of the small ones, its parasites.
const AROUND_SMALL := 0.4
const SMALL_REACHES := 0.4
## A puddle hardly moves any more.
const PUDDLE := 0.32
## What it does to lamps: how much of them goes out, and from how far away. For an open face, and for one that passes for a person.
const LAMPS := Vector2(0.75, 640.0)
const LAMPS_OF_PERSON := Vector2(0.22, 230.0)
## How much light itself comes apart around it.
const TEARS_LIGHT := 1.0
## So many spots of the picture tear at once: the worst ones.
const MOST := 8
## Seconds between two looks for bodies in this place.
const LOOKS := 0.3
## The face in a picture of somebody lying: how far it reaches, in pixels.
const FACE := 17.0
const BEYOND := Vector2(34, 22)
const FLESH := preload("res://shaders/flesh.gdshader")

## How bad it is right now for whoever looks at the worst of them.
var worst := 0.0
var _game: Game
var _bodies: Array[Carrion.Remains] = []
var _place := ""
var _to_look := 0.0
var _strong := {}


func _init(game: Game) -> void:
	_game = game


func run(delta: float) -> void:
	_to_look -= delta
	var place := _game.shown_place()
	if _to_look <= 0.0 or place != _place:
		_to_look = LOOKS
		_place = place
		_bodies.assign(_game.carrion.all().filter(func(one: Carrion.Remains) -> bool: return one.body.was_convert and one.place == place))
	var spots: Array[Vector4] = []
	var lamps: Array[Vector3] = []
	var tears_light: Array[Vector2] = []
	worst = 0.0
	for one: Convert in _game.converts.all:
		var id := one.get_instance_id()
		_strong[id] = move_toward(_strong.get(id, 0.0), (WITH_A_BODY if one.loose.is_lugging() else 1.0) if one.is_open() and one.is_out() and one.is_here() else 0.0, delta * 1.6)
		if not one.is_out() or not one.is_here():
			continue
		var strong: float = _strong[id]
		var shows: Vector2 = LAMPS_OF_PERSON.lerp(Vector2(one.dims_lamps(), LAMPS.y), strong)
		lamps.append(Vector3(one.x, shows.x, shows.y))
		if strong <= 0.0:
			continue
		tears_light.append(Vector2(one.x, strong * TEARS_LIGHT))
		if not one.is_shown():
			continue
		var torments := one.torments()
		var middle := Vector2(one.x, one.position.y - (50.0 if one.low() > 0.0 else 90.0))
		spots.append(Vector4(middle.x, middle.y, torments, 1.0))
		worst = maxf(worst, torments)
		if not one is TurnedSoldier: # he has a look of his own
			var face := one.face_at()
			spots.append(Vector4(face.x, face.y, strong * (AT_KILL if one.kill else one.tears_face()), FACE_REACHES))
	for gone: int in _strong.keys():
		if not is_instance_id_valid(gone):
			_strong.erase(gone)
	for one in _bodies:
		if is_instance_valid(one.body) and one.body.is_inside_tree() and is_instance_valid(one.picture) and one.picture is Sprite2D:
			_dead(one, spots)
	for falls: Tumble in _game.get_tree().get_nodes_in_group("tumbles"):
		if not falls.figure.is_convert:
			continue
		var face := falls.figure.face_now()
		spots.append(Vector4(face.x, face.y, DEAD_FACE, FACE_REACHES))
	for small: Parasite in _game.parasites.alive():
		if small.is_shown():
			spots.append(Vector4(small.x + small._bent, small.position.y - 10.0 - (small.high if small.holds else 0.0), AROUND_SMALL * (1.0 if small.does == Parasite.Does.LEAPS else 0.35), SMALL_REACHES))
	spots.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z > b.z)
	for i in spots.size():
		spots[i].z *= PixelLight.restless
	_game.screen.tear(spots.slice(0, MOST))
	PixelLight.spots = lamps
	PixelLight.torn = tears_light


func _dead(one: Carrion.Remains, spots: Array[Vector4]) -> void:
	var picture := one.picture as Sprite2D
	if picture.texture == null or picture.texture is PlaceholderTexture2D:
		return
	var look := picture.material as ShaderMaterial
	if look == null or look.shader != FLESH:
		look = flesh(float(hash(one.id) % 97))
		look.set_shader_parameter("beyond", BEYOND)
		picture.material = look
	var melts := one.body.melts
	var bag := one.body.material as ShaderMaterial
	if one.body.bagged: # it doesn't hold still in there either
		if bag == null:
			bag = flesh(3.0)
			one.body.material = bag
		bag.set_shader_parameter("amount", IN_BAG * PixelLight.restless)
	elif bag:
		one.body.material = null
	var face := Tumble.head_in(one.look, picture.texture)
	look.set_shader_parameter("amount", lerpf(DEAD, PUDDLE, melts) * PixelLight.restless)
	look.set_shader_parameter("face", Vector3(face.x, face.y, FACE * (1.0 - melts)))
	look.set_shader_parameter("mirrored", 1.0 if picture.flip_h else 0.0)
	look.set_shader_parameter("melts", melts)
	if melts > 0.0:
		look.set_shader_parameter("puddle", Melting.puddle())
	if melts >= 1.0 or not picture.visible:
		return
	var size := picture.texture.get_size()
	var from_middle := (face - size / 2.0) * Vector2(-1.0 if picture.flip_h else 1.0, 1.0)
	var at := picture.global_transform * (from_middle + picture.offset + (Vector2.ZERO if picture.centered else size / 2.0))
	spots.append(Vector4(at.x, at.y, DEAD_FACE * (1.0 - melts), DEAD_FACE_REACHES))


static func flesh(number: float) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = FLESH
	look.set_shader_parameter("number", number)
	return look
