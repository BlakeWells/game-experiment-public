class_name PixelLight
extends Node2D
## A light the renderer picks up automatically. Place it, set the exports, done.

enum Kind {
	LAMP, ## Cone pointing down. Casts shadows and edge light.
	GLOW, ## Soft round glow for screens and signs. No shadows.
	DOOR_GAP, ## Light leaking under a door. Uses `width`.
	SIDES, ## Work lamp on a stand: one cone to the left and one to the right. Casts shadows like a lamp.
	BEAM, ## Narrow beam along `points`, from a light on a gun. Casts shadows.
}

@export var kind := Kind.LAMP
@export var color := Color(1, 1, 0.95)
@export var energy := 1.0
## Lamps: how far the light reaches. Glows: how soft the glow is.
@export var reach := 265.0
## Door gaps only: width of the gap in pixels.
@export var width := 56.0
## How wide a lamp shines, in radians to each side.
@export var spread := 0.8
## Work lamps only: where their cones point, in radians away from straight down.
@export var tilt := 1.3
## Work lamps only: how bright the cones to the left and to the right look. What one can see by them stays the same.
@export var sides := Vector2.ONE
## Glows: how much of a wide, faint halo hangs around it. 0 for lights inside of something. Beams: how much light the walls throw
## back. That is only for the eye: nobody sees more or is seen more by it (see lights_up).
@export_range(0.0, 2.0) var halo := 1.0
## Glows: how many pixels wide the source is. One light makes a whole LED strip or a long sign that way.
@export var long := 0.0
## Warning lamps: seconds for one soft swell from bright to dim and back, 0 for a steady light. Never faster than SWELLS_IN, for flashing
## can cause seizures. What one can see by such a lamp is its average, so nobody notices anything twice in a second.
@export var pulse := 0.0
## Beams only: which way.
var points := Vector2.RIGHT
## Picture of the lit bulb or screen, shown only while this is on.
@export var shine: NodePath
@export var switched_on := true:
	set(to):
		var burns := to and not broken
		if burns != switched_on: # many say it again on every frame
			Brightness.stir()
		switched_on = burns
## How much of all this unrest there is. See Settings.calm.
static var restless := 1.0
## Goes out when the floor has no power.
@export var needs_power := true
## How often the light sags. 0 is steady.
@export_range(0.0, 1.0) var flicker := 0.0
## Door gaps only: someone is standing on the other side.
@export var someone_outside := false

## The fastest swell of a warning lamp in seconds, and how much of its light it loses in between.
const SWELLS_IN := 1.2
const SWELL := 0.8

## A halo fades out this far beyond the glow itself.
const HALO := 80.0

## An unsteady light can dip once in this many seconds, for this long, and by this much.
const DIP_EVERY := 3.0
const DIP_LASTS := 0.9
const DIP := 0.45

## Lights falter around a mimic: from the first distance on they sag, and within the second they die.
const FALTERS := Vector2(400.0, 50.0)
## How much of each kind goes out, and seconds it takes. Always soft and slow, because flashing can cause
## seizures. A lamp never gets darker twice within a second: see `falter`.
const DIES := {Kind.LAMP: 1.0, Kind.GLOW: 0.8, Kind.DOOR_GAP: 0.6, Kind.SIDES: 0.8, Kind.BEAM: 0.6}
const DYING := 0.9
## Seconds until a lamp has recovered.
const RECOVERS := 2.4
## It only begins to recover after the mimic has been further away for this long.
const HOLDS := 1.05
## Seconds between two sags near a mimic, how long one takes, and how long nothing else changes after it.
const SAG_EVERY := 0.9
const SAG_TAKES := 1.1
const SAG_RESTS := 0.55
## A mimic waits this long after a lamp began to dip by itself.
const DIP_RESTS := 1.5

## Where a mimic is in this place, set by the mimic. INF when there is none.
static var haunted_x := INF
## How little light finds hold on it: 0 for somebody whose face only begins to open, 1 for the thing itself.
static var haunted_how := 1.0
## How much of their light the lamps lose to it: less for the small ones.
static var haunted_light := 1.0
## Where converts are in this place: [x, how much of a lamp right there goes out, how far away it is felt]. See Distortion.
static var spots: Array[Vector3] = []
## Where the light itself comes apart: [x, how badly].
static var torn: Array[Vector2] = []
## How much the mains sag everywhere at the moment, set by MainPower.
static var mains_sag := 0.0

## Off for light that is not a real lamp.
var can_falter := true
## 0 is unharmed, 1 is dead.
var faltering := 0.0
var powered := true:
	set(to):
		if powered != to:
			Brightness.stir()
		powered = to
## Shot out. It never burns again, whatever the switch says.
var broken := false:
	set(to):
		broken = to
		switched_on = switched_on and not to
var _seed := randf() * 100.0
var _time := 0.0
## The last stretch of DIP_EVERY in which a mimic was near. The lamp does not dip by itself in it.
var _disturbed := -INF
## Seconds into a sag, or below 0 for seconds until the next.
var _sag := -SAG_EVERY * fposmod(_seed, 1.0)
## How long the mimic has been further away than the lamp shows.
var _calm := 0.0


func _enter_tree() -> void:
	add_to_group("pixel_lights")


func _process(delta: float) -> void:
	_time += delta
	falter(falter_at(global_position.x) if can_falter else 0.0, delta)
	if shine:
		(get_node(shine) as CanvasItem).modulate.a = shown_energy() / energy


## How far to each side its light can still be seen. Anything nearer to the screen has to be drawn.
func seen_from() -> float:
	match kind:
		Kind.LAMP, Kind.SIDES: return maxf(reach, 210.0) # 210 is where the bright edge on people ends
		Kind.GLOW: return reach * 4.0 + HALO + long / 2.0
		Kind.BEAM: return reach
	return width / 2.0 + 16.0


static func falter_at(x: float) -> float:
	var most := haunted_light * smoothstep(FALTERS.x, FALTERS.y, absf(x - haunted_x))
	for spot in spots:
		most = maxf(most, spot.y * smoothstep(spot.z, FALTERS.y, absf(x - spot.x)))
	return most


## Goes a little further towards `wanted`, from 0 for unharmed to 1 for dead. Dimming, sagging and recovering
## never happen at the same time, so at least a second lies between two times it gets darker.
func falter(wanted: float, delta: float) -> void:
	var turn := _time / DIP_EVERY + _seed
	if faltering == 0.0 and _dips_in(turn) and fposmod(turn, 1.0) * DIP_EVERY < DIP_RESTS:
		return
	if faltering > 0.0:
		_disturbed = floorf(turn)
		_sag += delta
		if _sag > SAG_TAKES + SAG_RESTS:
			_sag = -SAG_EVERY
	if _sag >= 0.0:
		return
	_calm = _calm + delta if wanted < faltering else 0.0
	if wanted > faltering:
		faltering = move_toward(faltering, wanted, delta / DYING)
	elif _calm > HOLDS:
		faltering = move_toward(faltering, wanted, delta / RECOVERS)
	if faltering > 0.0:
		_disturbed = floorf(turn)


## How far it counts as light to see by, for people and for the mimic, and how strong. A cone to the side passes most of
## what stands on the floor, so it helps as little as a glow.
func lights_up() -> Vector2:
	match kind:
		Kind.LAMP: return Vector2(reach * 0.7, 1.0)
		Kind.SIDES: return Vector2(reach * 0.5, 0.18)
		Kind.BEAM: return Vector2(1.0, 0.0) # whoever holds it is what counts, see Folk.gun_light_on
	return Vector2(reach * 1.5 + long / 2.0, 0.3)


## How near to it hands can work and eyes can read.
func reads_to() -> float:
	return reach * {Kind.LAMP: 0.45, Kind.SIDES: 0.33}.get(kind, 1.0) + long / 2.0


## How bright it looks at this moment. For what one can see by it, ask current_energy.
func shown_energy() -> float:
	if pulse <= 0.0:
		return current_energy()
	var dim := SWELL * restless * pow(sin(PI * (_time / maxf(pulse, SWELLS_IN) + _seed)), 2.0)
	return current_energy() * (1.0 - dim) / (1.0 - SWELL * restless * 0.5)


func current_energy() -> float:
	if faltering == 0.0:
		return _steady_energy()
	var sag := 0.5 * restless * faltering * pow(sin(PI * clampf(_sag / SAG_TAKES, 0.0, 1.0)), 4.0)
	return _steady_energy() * (1.0 - DIES[kind] * restless * faltering) * (1.0 - sag)


func _steady_energy() -> float:
	if not switched_on or (needs_power and not powered):
		return 0.0
	if needs_power and mains_sag > 0.0: # nothing else changes meanwhile
		return energy * (1.0 - mains_sag * restless)
	# Now and then the light sags softly and recovers. Never fast or hard: flashing can cause seizures.
	var turn := _time / DIP_EVERY + _seed
	if not _dips_in(turn):
		return energy
	var part := minf(fposmod(turn, 1.0) * DIP_EVERY / DIP_LASTS, 1.0)
	return energy * (1.0 - DIP * restless * pow(sin(PI * part), 2.0))


func _dips_in(turn: float) -> bool:
	return flicker > 0.0 and floorf(turn) > _disturbed and fposmod(sin(floorf(turn) * 91.7) * 437.5, 1.0) <= 0.25 + flicker * 0.5
