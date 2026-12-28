class_name Crawl
extends RefCounted
## How somebody gets through below a fallen ceiling (LowGap): down before it, slowly through, and up again behind it. Everybody
## who walks by themselves has one, people in Person.walk_to and the Mimic in _move, whether somebody sees it or not, and it
## costs them the same when they flee or chase.

## Seconds until they are down, and until they stand again.
const DOWN_FOR := 0.7
const UP_FOR := 0.5
## Below it they are so much slower than they want to be, and never faster than this, in pixels a second.
const SLOWER := 0.6
const FASTEST := 40.0
## Half the stretch in which they are down.
const REACH := LowGap.UNDER + 10.0
## What such a gap adds to a way, in pixels: they go round it when the other way is about as long.
const COSTS := 250.0
## Seconds after which somebody who stopped beside it is up again.
const STOPS := 0.4

## From 0, upright, to 1, down.
var _low := 0.0
var _moved := 0.0


## How far they get in this time on their way to a spot.
func get_on(game: Game, place: String, x: float, to: float, speed: float, delta: float) -> float:
	var far := speed * delta
	var gap := LowGap.near(game, place, x, REACH + far)
	if gap == null:
		_low = 0.0
		return far
	var now := GameSpeed.seconds()
	if now - _moved > STOPS and absf(x - gap.middle()) > LowGap.UNDER:
		_low = 0.0
	_moved = now
	var side := signf(to - x)
	var from := (x - gap.middle()) * side # below 0 it is still ahead
	if from > REACH - 0.5: # behind them
		if _low <= 0.0:
			return far
		_low = maxf(0.0, _low - delta / UP_FOR)
		return 0.0
	if from < -REACH - 0.5: # up to it
		return minf(far, -REACH - from)
	if (to - gap.middle()) * side < -REACH + 0.5: # no further than its edge
		return far
	if _low < 1.0:
		_low = minf(1.0, _low + delta / DOWN_FOR)
		return 0.0
	return minf(minf(speed * SLOWER, FASTEST) * delta, REACH - from)


## How far down they are there, for the pictures: whoever is right below it is all the way down.
func low(game: Game, place: String, x: float) -> float:
	var gap := LowGap.near(game, place, x, REACH + 1.0)
	if gap == null:
		return 0.0
	if absf(x - gap.middle()) < LowGap.UNDER:
		return 1.0
	return _low if GameSpeed.seconds() - _moved < STOPS else 0.0
