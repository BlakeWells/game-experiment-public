class_name Flashlight
extends RefCounted
## The one flashlight that shines for the survivor: clipped to the shoulder, or held in a hand (see HeldLight). It points where the
## mouse points, on the side the survivor faces. With a gun in the hands that has a light of its own (Guns.ALL, `lamp`) it is
## that one, and points where the barrel does.

const STEEPEST := 0.95
const ENERGY := 1.5
const REACH := 460.0
## Seconds of light in a full set of batteries.
const LASTS := 1500.0
## By id. `power` is what it does to eyes and to the Mimic, compared to the one on the shoulder, `shows` how well it gives its owner
## away, from 0 to 1. Those with `at` are held in the hand: that is their picture in art/torches.png.
const KINDS := {
	"flashlight": {reach = REACH, energy = ENERGY, lasts = LASTS, power = 1.0, shows = 1.0},
	"penlight": {reach = 250.0, energy = 1.0, lasts = 2400.0, power = 0.5, shows = 0.7, at = 0, long = 11.0, says = "Weak and short, but lasts long and draws fewer looks."},
	"hand_torch": {reach = 480.0, energy = 1.55, lasts = 1500.0, power = 1.0, shows = 1.0, at = 1, long = 12.0, says = "As bright as one for the shoulder."},
	"heavy_torch": {reach = 680.0, energy = 2.0, lasts = 1100.0, power = 1.3, shows = 1.0, at = 2, long = 17.0, says = "Half again as far as any other, and the batteries go faster."},
}
## Below this the survivor notices.
const LOW := 0.15

## What a mimic nearby leaves of its light.
const LEFT := 0.4

var on := false
## It is the light on the gun. GunLamp draws that one.
var from_gun := false
var strength := 1.0
## One of KINDS: what it is that shines now.
var kind: Dictionary = KINDS.flashlight
var _time := 0.0
var at := Vector2.ZERO
var angle := 0.12
var facing := 1.0
var _offset := Vector2(0, -30)


static func is_held(id: String) -> bool:
	return KINDS.has(id) and KINDS[id].has("at")


## Whole outfits have one like that on the shoulder.
func be(id: String) -> void:
	kind = KINDS.get(id, KINDS.flashlight)


## How far it reaches, compared to the one on the shoulder. For everything that has a distance of its own for its light.
func far() -> float:
	return kind.reach / REACH


## `target` is the spot in the room that the mouse points at, `from` where the glass is.
func update(survivor: Survivor, target: Vector2, delta: float, from := survivor.shoulder()) -> void:
	_time += delta
	var near := smoothstep(300.0, 90.0, absf(survivor.world_x - PixelLight.haunted_x)) * PixelLight.haunted_light
	var wanted_strength := lerpf(1.0, LEFT, near) * (1.0 - 0.45 * near * pow(sin(PI * _time / PixelLight.SAG_EVERY), 4.0))
	strength = move_toward(strength, wanted_strength, delta * 1.2)
	# Smoothed relative to the body, so the light does not hop with every picture of a step.
	var offset := from - survivor.position
	_offset = _offset.lerp(offset, 1.0 - exp(-delta * 20.0))
	at = survivor.position + _offset
	facing = survivor.look_side()
	var away := target - at
	var wanted := clampf(atan2(away.y, maxf(absf(away.x), 30.0)), -STEEPEST, STEEPEST)
	angle = lerpf(angle, wanted, 1.0 - exp(-delta * 14.0))


## `from` is the glass of the light on the gun, `turn` where the barrel points, down is positive.
func follow_gun(survivor: Survivor, from: Vector2, turn: float) -> void:
	at = from
	angle = turn
	facing = survivor.facing


## It is not where the survivor's hands and shoulder are, see FallenLight.
func lies(where: Vector2, turn: float, side_of_it: float, is_gun: bool) -> void:
	at = where
	angle = turn
	facing = side_of_it
	from_gun = is_gun


## The side that it shines to.
func side(survivor: Survivor) -> float:
	return survivor.facing if from_gun else survivor.look_side()


func direction() -> Vector2:
	return Vector2(cos(angle) * facing, sin(angle))
