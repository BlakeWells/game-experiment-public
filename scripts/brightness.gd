class_name Brightness
extends RefCounted
## How bright every spot of the building is, from 0 to 1 (`game.brightness`), whether somebody sees it or not. Everything asks
## this one value: what the dark does to a mind, what people do about it, and how well anybody sees. It comes from lamps,
## daylight through the windows, candles, glowsticks and whatever people carry.
##
## A place is worked out as a whole, in strips of CELL, and kept until KEEPS is over or something in the game was switched,
## opened, cracked or lit (`stir`). So asking costs next to nothing, however many ask.

const CELL := 40.0
## Seconds that what was worked out holds, and that the list of what shines in a place holds.
const KEEPS := 0.4
const KEEPS_SOURCES := 3.0
## Below this it is dark: it wears people down, and they do something about it.
const DIM := 0.2
## How far daylight comes into a room from the glass, and how bright it is right there.
const DAY_REACHES := 900.0
const DAY := 0.9
## What a light in their own hands is worth to somebody who stands behind it, and what night vision goggles are.
const OWN_LIGHT := 0.6
const GOGGLES := 0.3

static var _stirs := 0
## How often a light was put somewhere or taken away.
static var _comes := 0

## By place: {at, stirs, all, its}, each a value for every strip. `its` is without candles, see Candle.
var _places := {}
## By place: {at, comes, lights, windows, outdoors}.
var _sources := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Something shines now that did not, or the other way round. `is_new`: it was not there at all before.
static func stir(is_new := false) -> void:
	_stirs += 1
	if is_new:
		_comes += 1


## With everything that shines there, whoever's light that is.
func at(place: String, x: float) -> float:
	return _game.alife.light_at(place, x)


## The same for somebody who may hold a light of their own, or wear goggles.
func around(one: Person) -> float:
	var own := 0.0
	if one is Soldier:
		own = OWN_LIGHT if one.gun_light_on else (GOGGLES if one.sees == Soldier.Sees.NIGHT_VISION else 0.0)
	return maxf(own, at(one.place, one.x))


func is_dark(place: String, x: float) -> bool:
	return at(place, x) < DIM


## Only what stands or hangs there: lamps, windows, and candles unless it is the Mimic that asks.
func still(place: String, x: float, for_it := false) -> float:
	var now: float = _game.alife._lived
	var kept: Dictionary = _places.get(place, {})
	if kept.is_empty() or kept.stirs != _stirs or absf(now - kept.at) > KEEPS:
		kept = _work_out(place, now)
		_places[place] = kept
	var strips: PackedFloat32Array = kept.its if for_it else kept.all
	return strips[clampi(int(x / CELL), 0, strips.size() - 1)]


func _work_out(place: String, now: float) -> Dictionary:
	var strips := maxi(1, ceili(_game.building.width(place) / CELL))
	var its := PackedFloat32Array()
	its.resize(strips)
	if _game.building.is_bright(place):
		its.fill(1.0)
		return {at = now, stirs = _stirs, all = its, its = its}
	var from := _sources_in(place, now)
	var day: float = 1.0 - _game.clock.night()
	if from.outdoors:
		its.fill(day)
	elif day > 0.0:
		for window: Array in from.windows:
			var lets_in: float = window[2].lets_in() if is_instance_valid(window[2]) else 1.0
			for i in strips:
				var x := (i + 0.5) * CELL
				its[i] = maxf(its[i], DAY * day * lets_in * (1.0 - maxf(0.0, maxf(window[0] - x, x - window[1])) / DAY_REACHES))
	var all := its
	var has_candles := false
	for source: Array in from.lights:
		if not is_instance_valid(source[0]):
			continue
		var light: PixelLight = source[0]
		var shine := light.lights_up()
		var strong := light.current_energy() * shine.y
		if strong <= 0.0 or shine.x <= 0.0:
			continue
		if light is Candle and not has_candles:
			has_candles = true
			all = its.duplicate()
		var x: float = source[1]
		for i in range(maxi(0, int((x - shine.x) / CELL)), mini(strips - 1, int((x + shine.x) / CELL)) + 1):
			var lit := minf(1.0, strong * smoothstep(shine.x, shine.x * 0.35, absf(x - (i + 0.5) * CELL)))
			all[i] = maxf(all[i], lit) # candles come last, so until then both are the same list
	return {at = now, stirs = _stirs, all = all, its = its}


## Where everything stands does not change while it stays, so only what comes and goes costs a look through the place.
func _sources_in(place: String, now: float) -> Dictionary:
	var kept: Dictionary = _sources.get(place, {})
	if kept and kept.comes == _comes and absf(now - kept.at) < KEEPS_SOURCES:
		return kept
	var level := _game.place_called(place)
	var lights := []
	var windows := []
	for light: PixelLight in level.find_children("*", "PixelLight", true, false):
		if light.kind != PixelLight.Kind.DOOR_GAP and not light is PhoneLight:
			lights.append([light, _x_in(level, light)])
	lights.sort_custom(func(a: Array, b: Array) -> bool: return not a[0] is Candle and b[0] is Candle) # see _work_out
	var blinds := {}
	for one: WindowBlinds in level.find_children("*", "WindowBlinds", true, false):
		blinds[one.get_node_or_null(one.window)] = one
	for window: WindowLight in level.find_children("*", "WindowLight", true, false):
		if window.panes.size() > 0:
			var x := _x_in(level, window)
			windows.append([x + window.panes[0].x, x + window.panes[-1].y, blinds.get(window)])
	kept = {at = now, comes = _comes, lights = lights, windows = windows, outdoors = level.outdoors}
	_sources[place] = kept
	return kept


## Also for a place that is not on the screen.
static func _x_in(level: Node, what: Node2D) -> float:
	var x := what.position.x
	var over := what.get_parent()
	while over != level and over is Node2D:
		x += (over as Node2D).position.x
		over = over.get_parent()
	return x
