class_name GunLamp
extends RefCounted
## The flashlight on a gun of Guns.ALL (its `lamp`): the small case below the barrel, and the beam that goes wherever the
## barrel points. Whoever holds the gun says where that is.

const COOL := Color(0.93, 0.97, 1.0)
const REACH := 430.0
const ENERGY := 1.25
## How much of it the walls throw back (PixelLight.halo), for the survivor and for others: several of them are often together.
const BOUNCES := 1.0
const THEIRS := 0.4
## Case, rail, glass off and on, black line.
const INKS := {"k": Color("0b0c10"), "c": Color("4c4f55"), "d": Color("2e3036"), "h": Color("74787f"), "o": Color("5b6b78"), "w": Color("f4fbff")}
const LONG := ["..dd.....", "kkkkkkkkk", "khhcckhok", "kcccdkcok", "kkkkkkkkk"]
const SHORT := [".dd...", "kkkkkk", "khcchk", "kdccok", "kkkkkk"]

static var _pictures := {}

var is_on := false
var strength := 1.0
var _case := Sprite2D.new()
var _beam := PixelLight.new()
var _kind: Dictionary


func _init(kind: Dictionary, holds: Node2D, material: Material, bounces := THEIRS) -> void:
	_kind = kind
	_case.centered = false
	_case.material = material
	_case.offset = kind.lamp - kind.grip
	_beam.kind = PixelLight.Kind.BEAM
	_beam.color = COOL
	_beam.reach = REACH
	_beam.halo = bounces
	_beam.energy = 0.0
	_beam.needs_power = false
	_beam.can_falter = false
	holds.add_child(_case)
	holds.add_child(_beam)


func put_away(away: bool) -> void:
	_case.visible = not away
	_beam.visible = not away


## `at` and `turn` are those of the grip, `side` is where the person looks.
func show_at(at: Vector2, turn: float, side: float, delta: float) -> void:
	_case.texture = _picture(_is_long(), is_on)
	_case.position = at.round()
	_case.rotation = turn
	_beam.position = (at + glass().rotated(turn)).round()
	_beam.points = Vector2.from_angle(turn) * Vector2(side, 1.0)
	_beam.energy = move_toward(_beam.energy, ENERGY * strength if is_on else 0.0, delta * 5.0)
	_beam.switched_on = _beam.energy > 0.01


## The same light on the same gun, drawn by somebody else from now on: it does not go out in between.
func shine_like(other: GunLamp) -> void:
	is_on = other.is_on
	_beam.energy = other._beam.energy


## From the grip, along the barrel.
func glass() -> Vector2:
	return _kind.lamp - _kind.grip + Vector2(LONG[1].length() if _is_long() else SHORT[1].length(), 2.5)


func _is_long() -> bool:
	return _kind.has("cycle")


func remove() -> void:
	_case.queue_free()
	_beam.queue_free()


static func _picture(long: bool, on: bool) -> Texture2D:
	var key := [long, on]
	if not _pictures.has(key):
		var rows: Array = LONG if long else SHORT
		var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var ink: String = rows[y][x]
				if ink != ".":
					image.set_pixel(x, y, INKS["w" if ink == "o" and on else ink])
		_pictures[key] = ImageTexture.create_from_image(image)
	return _pictures[key]
