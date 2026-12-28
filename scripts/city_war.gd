class_name CityWar
extends RefCounted
## The evening of day 6: somebody out there still had guns, and something to shoot at. Tracers go from roof to roof for a
## few hours, with a soft glow where they come from, and now and then something heavier in the streets between. What is
## heard comes later than what is seen. When it stops, nobody is left who could light a fire up there.

## Roofs on the middle row that they fire from, and streets where it goes off.
const ROOFS := [Vector2(485, 63), Vector2(678, 71), Vector2(379, 69), Vector2(568, 56)]
const STREETS := [Vector2(489, 150), Vector2(640, 160), Vector2(330, 158)]
const MAX_TRACERS := 6
const MAX_MUZZLES := 3
## Seconds between two bursts at the height of it, and at its end. Never less than a second: nothing out there flickers.
const EVERY := Vector2(1.5, 9.0)
const PAUSE := Vector2(5.0, 14.0)
const PAUSES := 0.16
## A burst: how many one can see, seconds between them, pixels in a second, and how long one flies.
const MANY := Vector2i(3, 5)
const APART := 0.14
const FAST := 210.0
const FLIES := 0.95
const MISSES := 0.1
## The glow over a roof: seconds until it is full, and until it is gone.
const SWELLS := 0.15
const FADES := 0.5
## Something heavier: how often instead of a burst, and how long that glows.
const HEAVY := 0.12
const HEAVY_GLOWS := 1.6
## Seconds until it is heard, and how loud that is.
const HEARD_AFTER := 1.3
const SHOTS_LOUD := 0.5
const THUD_LOUD := 0.75

## What to hear, and how loud.
signal sounded(what: String, loud: float)

## Each {from, way, age}: `age` below zero has not been fired yet.
var _tracers: Array[Dictionary] = []
## Each {at, age, heavy}.
var _glows: Array[Dictionary] = []
## Each [what, loud, seconds].
var _heard: Array = []
var _next := 2.0


func run(delta: float, how: float) -> void:
	for one: Dictionary in _tracers + _glows:
		one.age += delta
	_tracers = _tracers.filter(func(one: Dictionary) -> bool: return one.age < FLIES)
	_glows = _glows.filter(func(one: Dictionary) -> bool: return one.age < (HEAVY_GLOWS if one.heavy else SWELLS + FADES))
	for one: Array in _heard.duplicate():
		one[2] -= delta
		if one[2] <= 0.0:
			_heard.erase(one)
			sounded.emit(one[0], one[1])
	if how <= 0.0:
		return
	_next -= delta
	if _next > 0.0 or _glows.size() >= MAX_MUZZLES:
		return
	_next = lerpf(EVERY.y, EVERY.x, how) * randf_range(0.8, 1.5)
	if randf() < PAUSES:
		_next += randf_range(PAUSE.x, PAUSE.y)
	if randf() < HEAVY * how:
		_glows.append({at = STREETS.pick_random(), age = 0.0, heavy = true})
		_heard.append(["far_thud", THUD_LOUD, HEARD_AFTER])
	else:
		_burst()


func _burst() -> void:
	var from: Vector2 = ROOFS.pick_random()
	var to: Vector2 = ROOFS.filter(func(roof: Vector2) -> bool: return roof != from and absf(roof.x - from.x) < 330.0).pick_random()
	var many := randi_range(MANY.x, MANY.y)
	for i in many:
		if _tracers.size() < MAX_TRACERS:
			_tracers.append({from = from, way = (to - from).normalized().rotated(randf_range(-MISSES, MISSES)), age = -SWELLS - i * APART})
	_glows.append({at = from, age = 0.0, heavy = false})
	_heard.append(["far_shots", SHOTS_LOUD * randf_range(0.7, 1.0), HEARD_AFTER])


## Where each one is and where it goes, for the city: x, y, and a direction. Zero when there is none.
func tracers() -> PackedVector4Array:
	var list := PackedVector4Array()
	for one: Dictionary in _tracers:
		if one.age > 0.0:
			var at: Vector2 = one.from + one.way * FAST * one.age
			list.append(Vector4(at.x, at.y, one.way.x, one.way.y))
	list.resize(MAX_TRACERS)
	return list


## x, y, how bright, and how wide.
func glows() -> PackedVector4Array:
	var list := PackedVector4Array()
	for one: Dictionary in _glows:
		var bright: float = smoothstep(0.0, SWELLS, one.age) * smoothstep(HEAVY_GLOWS if one.heavy else SWELLS + FADES, SWELLS, one.age)
		list.append(Vector4(one.at.x, one.at.y, bright * (0.8 if one.heavy else 0.5), 26.0 if one.heavy else 7.0))
	list.resize(MAX_MUZZLES)
	return list
