class_name DayClock
extends Node
## Time of day, and the colours that go with it.

const SKY := [
	[5.0, Vector3(0.10, 0.13, 0.21)], [7.0, Vector3(0.66, 0.71, 0.75)], [12.0, Vector3(0.68, 0.79, 0.86)],
	[16.0, Vector3(0.80, 0.74, 0.64)], [18.3, Vector3(0.88, 0.46, 0.28)], [20.0, Vector3(0.10, 0.13, 0.21)],
]
const AMBIENT := [
	[5.0, Vector3(0.10, 0.125, 0.19)], [7.0, Vector3(0.42, 0.46, 0.52)], [12.0, Vector3(0.62, 0.64, 0.64)],
	[16.0, Vector3(0.52, 0.49, 0.45)], [18.5, Vector3(0.33, 0.27, 0.29)], [20.3, Vector3(0.10, 0.125, 0.19)],
]
const SUN := [
	[0.0, Vector3(0.085, 0.12, 0.19)], [4.8, Vector3(0.085, 0.12, 0.19)], [5.6, Vector3.ZERO], [7.0, Vector3(0.95, 0.86, 0.70)], [12.0, Vector3(1.2, 1.15, 1.02)],
	[16.0, Vector3(1.2, 0.96, 0.66)], [18.2, Vector3(1.35, 0.72, 0.36)], [19.4, Vector3.ZERO], [20.6, Vector3(0.085, 0.12, 0.19)],
]

@export var hour := 7.0
## The first of the 28 days is day 1.
@export var day := 1
## Real seconds for one game hour.
@export var seconds_per_hour := 180.0
@export var running := true


func _process(delta: float) -> void:
	if running:
		advance(delta / seconds_per_hour)


func advance(hours: float) -> void:
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1


func sky() -> Vector3:
	return _sample(SKY)


func ambient() -> Vector3:
	return _sample(AMBIENT)


func sun() -> Vector3:
	return _sample(SUN)


## How far sunlight is pushed sideways: right in the morning, left in the evening. The moon follows at night.
func sun_slant() -> float:
	if hour > 19.4 or hour < 5.6:
		return remap(fposmod(hour - 19.4, 24.0), 0.0, 10.2, 70.0, -70.0)
	return clampf(remap(hour, 6.0, 19.0, 80.0, -80.0), -80.0, 80.0)


## 0 in daylight, 1 at night.
func night() -> float:
	if hour > 12.0:
		return clampf(remap(hour, 18.6, 20.0, 0.0, 1.0), 0.0, 1.0)
	return clampf(remap(hour, 5.0, 6.4, 1.0, 0.0), 0.0, 1.0)


func _sample(keys: Array) -> Vector3:
	if hour <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if hour <= keys[i][0]:
			return keys[i - 1][1].lerp(keys[i][1], inverse_lerp(keys[i - 1][0], keys[i][0], hour))
	return keys[-1][1]
