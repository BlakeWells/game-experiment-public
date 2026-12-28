class_name Climate
extends RefCounted
## How warm it is in every place, in degrees Celsius. It follows the weather outside slowly, better with power, and
## heaters and coolers push it. The survivor only feels it, and guesses; a thermometer knows.

const OUTSIDE := 6.0
const SWINGS := 5.0
const WARMEST_AT := 15.0
## Without heating, how much of the weather comes in, and what a building with power adds.
const WALLS := 13.0
const LETS_IN := 0.35
const POWERED := 4.0
## What is colder or warmer than the rest, by the beginning of the name of the place.
const ELSEWHERE := {"hall": -2.0, "stairs": -4.0, "duct": -1.0, "machine": 3.0, "storage": -2.0, "maintenance": -2.0, "apt_26": -1.5, "apt_2408": 13.0, "apt_2406": -4.0}
## Hours until a room has gone most of the way.
const TAKES := 0.6
## How far off a guess can be when the body is a degree too cold or too warm.
const FEELS := 2.0

## By the path of each place that was entered.
var degrees := {}
var _pushes := {}
var _at := -1.0


static func outside(hour: float) -> float:
	return OUTSIDE + SWINGS * cos((hour - WARMEST_AT) / 24.0 * TAU)


## Appliances call this about once a second while they run.
func push(place: String, by: float) -> void:
	_pushes[place] = _pushes.get(place, 0.0) + by


## What a place comes to by itself.
func rests_at(game: Game, place: String) -> float:
	var level := game.place_called(place)
	var weather := outside(game.clock.hour)
	if level.outdoors:
		return weather
	var here := Building.short(place)
	var all := WALLS + (weather - OUTSIDE) * LETS_IN + (POWERED if game.building.has_power(place) else 0.0)
	var longest := ""
	for part: String in ELSEWHERE:
		if here.begins_with(part) and part.length() > longest.length():
			longest = part
	return all + ELSEWHERE.get(longest, 0.0)


## Call after the appliances have worked. Hours that were slept or waited count in full.
func update(game: Game, places: Array) -> void:
	var now := game.clock.day * 24.0 + game.clock.hour
	var hours := maxf(0.0, now - _at) if _at >= 0.0 else 0.0
	_at = now
	for place: String in places:
		var goal: float = rests_at(game, place) + _pushes.get(place, 0.0)
		degrees[place] = lerpf(degrees[place], goal, 1.0 - exp(-hours / TAKES)) if degrees.has(place) and not game.place_called(place).outdoors else goal
	_pushes.clear()


func at(game: Game, place: String) -> float:
	return degrees.get(place, rests_at(game, place))


static func fahrenheit(celsius: float) -> int:
	return roundi(celsius * 1.8 + 32.0)


## What the survivor can say about it: exactly with a thermometer, otherwise a feeling and a round number.
func words(game: Game) -> String:
	var real := at(game, game.level.scene_file_path)
	if game.inventory.has("thermometer"):
		return "%d F" % fahrenheit(real)
	var felt := real + (game.needs.warmth - Needs.FINE) * FEELS
	var name := "Hot"
	for one: Array in [[2.0, "Freezing"], [9.0, "Very cold"], [14.0, "Cold"], [18.0, "Cool"], [23.0, "Comfortable"], [27.0, "Warm"]]:
		if felt < one[0]:
			name = one[1]
			break
	return "%s, maybe %d F" % [name, roundi(fahrenheit(felt) / 10.0) * 10]


func to_save() -> Dictionary:
	return {degrees = degrees.duplicate(), at = _at}


func from_save(kept: Dictionary) -> void:
	degrees = kept.get("degrees", {}).duplicate()
	_at = kept.get("at", -1.0)
