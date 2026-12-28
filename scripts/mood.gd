class_name Mood
extends RefCounted
## How a mimic feels, on two axes: from curious (-1) to angry (1), and from timid (-1) to confident (1). Every saved
## game has one with a nature of its own. What people do to it moves it away from there, and the hours bring it back.

## What moves it: towards anger, and towards confidence.
const MOVES := {
	"light": Vector2(0.2, 0.0), "blinded": Vector2(0.0, -0.15), "woken": Vector2(0.4, 0.0), "fought": Vector2(0.35, -0.25),
	"bottle": Vector2(0.35, -0.3), "camera": Vector2(0.1, 0.0), "bolt": Vector2(0.2, -0.05), "held": Vector2(0.05, -0.15),
	"trapped": Vector2(0.1, -0.1), "food": Vector2(0.4, 0.0),
	"mark": Vector2(-0.04, 0.0), "vent": Vector2(-0.1, 0.0), "lure": Vector2(-0.06, 0.0),
	"caught": Vector2(0.0, 0.3), "hid": Vector2(0.0, 0.05),
}
## The same for each second of something: somebody runs from it, or does not know that it is there.
const FLED := 0.012
const UNSEEN := 0.004
## So far it comes back to its nature in an hour, and so much more curious that gets with every hour awake.
const FADES := 0.06
const WONDERS := 0.006
const MOST_CURIOUS := -0.7
const NATURES := 0.6
## This confident, a bright hall no longer keeps it out.
const BRAVE := 0.6

var nature := Vector2.ZERO
var now := Vector2.ZERO
## Something that keeps it away from its nature as long as it lasts, such as hunger.
var pull := Vector2.ZERO


func roll() -> void:
	nature = Vector2(randf_range(-NATURES, NATURES), randf_range(-NATURES, NATURES))
	now = nature


func feel(what: String) -> void:
	move(MOVES[what])


func move(by: Vector2) -> void:
	now = (now + by).clamp(-Vector2.ONE, Vector2.ONE)


func pass_time(hours: float, awake: bool) -> void:
	if awake:
		nature.x = minf(nature.x, maxf(nature.x - WONDERS * hours, MOST_CURIOUS))
	var rest := (nature + pull).clamp(-Vector2.ONE, Vector2.ONE)
	now = Vector2(move_toward(now.x, rest.x, FADES * hours), move_toward(now.y, rest.y, FADES * hours))


## From 0 to 1.
func anger() -> float:
	return maxf(0.0, now.x)


func curiosity() -> float:
	return maxf(0.0, -now.x)


func is_brave() -> bool:
	return now.y >= BRAVE


func words() -> String:
	var one := "angry" if now.x > 0.3 else ("curious" if now.x < -0.3 else "")
	var other := "confident" if now.y > 0.3 else ("timid" if now.y < -0.3 else "")
	return " and ".join([one, other].filter(func(word: String) -> bool: return word != "")) if one + other else "calm"
