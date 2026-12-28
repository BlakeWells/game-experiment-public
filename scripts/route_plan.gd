class_name RoutePlan
extends RefCounted
## How a group moves through the building: so many floors at a time, and on each stop it stays, looks into the halls around and
## plans the next part. Who walks, and how, is not known here: soldiers and police both use it (see Duty and Squad).
## Times are hours since the first day, as from game.traces.now().

## The floor where they stay, the one where they want to get to, and how many they go at a time.
var floor_now := 0
var floor_to := 0
var step := 2
## How long they stay on each stop at least.
var days_each := 1.0
var since := 0.0
## Halls that they have seen from this stop: {hall: when}.
var seen := {}


func _init(from := 0, to := 0, how_far := 2, days := 1.0) -> void:
	floor_now = from
	floor_to = to
	step = how_far
	days_each = days


func arrives(at_floor: int, now: float) -> void:
	floor_now = at_floor
	since = now
	seen.clear()


func scouts(hall: String, now: float) -> void:
	seen[Building.short(hall)] = now


func is_there() -> bool:
	return floor_now == floor_to


## Where they stay next. A floor that is not in the building is stepped over.
func next_floor() -> int:
	var side := signi(floor_to - floor_now)
	var next := floor_now
	for i in range(1, absi(floor_to - floor_now) + 1):
		if Building.HALLS.has(floor_now + side * i):
			next = floor_now + side * i
			if i >= step:
				break
	return next


## The hall by the elevators there.
func next_hall() -> String:
	return Building.HALLS[next_floor()][0]


## What they have not looked at yet: their own floor first, then each on the way to the next stop.
func halls_left() -> Array:
	var left := []
	var side := signi(floor_to - floor_now)
	for i in absi(next_floor() - floor_now) + 1:
		for hall: String in Building.HALLS.get(floor_now + side * i, []):
			if not seen.has(hall):
				left.append(hall)
	return left


func has_rested(now: float) -> bool:
	return now - since >= days_each * 24.0


func may_move(now: float) -> bool:
	return not is_there() and has_rested(now) and halls_left().is_empty()


func to_save() -> Dictionary:
	return {floor_now = floor_now, floor_to = floor_to, step = step, days_each = days_each, since = since, seen = seen.duplicate()}


static func from_save(kept: Dictionary) -> RoutePlan:
	var plan := RoutePlan.new(int(kept.floor_now), int(kept.floor_to), int(kept.step), float(kept.days_each))
	plan.since = kept.since
	plan.seen = kept.seen.duplicate()
	return plan
