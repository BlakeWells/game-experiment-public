class_name Drink
extends RefCounted
## Alcohol. A few sips take the edge off, more make the hands and eyes unsteady, and all of it is paid back later.

## Sips in the blood from which it shows, and at which it cannot get worse.
const DRUNK_FROM := 2.5
const WORST := 5.0
## Sips that wear off in an hour.
const WEARS_OFF := 0.5
## The hangover begins when this little is left, and lasts this many hours.
const SOBER := 1.0
const HANGOVER := 8.0
## With a hangover: how many times faster water goes, and the sanity lost each hour.
const DRIES := 2.0
const GLOOM := 0.02
## How far the aim drifts at the worst, in pixels of the room.
const SWAY := 46.0

var blood := 0.0
## Hours of hangover that are left.
var hangover := 0.0
var _was_drunk := false


func sip(sips: float) -> void:
	blood += sips
	if blood >= DRUNK_FROM:
		_was_drunk = true
		hangover = 0.0


func pass_time(hours: float) -> void:
	hangover = maxf(0.0, hangover - hours)
	blood = maxf(0.0, blood - WEARS_OFF * hours)
	if _was_drunk and blood < SOBER:
		_was_drunk = false
		hangover = HANGOVER


## 0 is sober, 1 is the worst.
func drunk() -> float:
	return clampf((blood - DRUNK_FROM + 1.0) / (WORST - DRUNK_FROM + 1.0), 0.0, 1.0) if _was_drunk else 0.0


func is_active() -> bool:
	return blood > 0.0 or hangover > 0.0


## How far the eyes and the shoulder are off right now. Slow, like a boat.
func sway() -> Vector2:
	var time := GameSpeed.seconds()
	return Vector2(sin(time * 0.9) + 0.5 * sin(time * 0.53 + 1.0), sin(time * 0.7 + 2.0) + 0.4 * sin(time * 1.1)) * SWAY / 1.5 * drunk()
