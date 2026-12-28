class_name FlareWatchEvent
extends WorldEvent
## Whoever lights a signal flare and then waits beside it is not alone up there for long. A flare is heard and seen all over the house,
## by the thing as well. The night after, it goes to where the flare burned and looks whether anybody is there: on the roof, or in the flat
## with the balcony. It knows where the flare was and nothing else: up there it finds people with its senses, or it does not.
##
## It walks, or climbs up the outside where no way leads to the roof. Nobody has to watch: hours that go by at once count as well,
## for residents who wait up there (`skip`) and for the survivor asleep (`comes_in`).

## It comes so many hours after dark, and no more once it gets light.
const AFTER_DARK := Vector2(0.5, 5.0)
const DARK_FROM := 20.0
const DARK_UNTIL := 5.0
## Seconds that it looks round, how long in one spot, and how long it tries at all.
const LOOKS := 96.0
const ONE_SPOT := 24.0
const GIVES_UP := 300.0
## Seconds for which it goes by what it noticed, and how often it does.
const FRESH := 8.0
const TURNS := 2.0
const TOO_SLOW := 60.0
## Whoever waits there out of sight of the game is noticed so often.
const NOTICES := 0.7
const BUSY := [Mimic.State.AWAY, Mimic.State.GRAB, Mimic.State.HURT, Mimic.State.PURSUE, Mimic.State.HUNT, Mimic.State.FEED, Mimic.State.DRAG, Mimic.State.FLEE, Mimic.State.WITHDRAW]

## Where a flare burned: {place, x, at}. `at` is the hour at which it goes there, or {} when there is nothing to look at.
var spot := {}
var _since := 0.0
var _there := 0.0
## It cannot get into the flat, so it stands and listens at the door of it, or hangs at the glass of the balcony.
var _at_door := false
var _climbed := false
var _last := 0.0


func saw(place: String, x: float) -> void:
	if _game.mimic.state == Mimic.State.AWAY:
		return
	if not _game.building.knows(place): # the balcony
		place = Mimic.APARTMENT
	spot = {place = place, x = x, at = _game.traces.now() + _until_dark() + randf_range(AFTER_DARK.x, AFTER_DARK.y)}


## Hours until it is dark, 0 at night. What is left of a night may be too short, then it is the next one.
func _until_dark() -> float:
	var hour := _game.clock.hour
	return 0.0 if hour >= DARK_FROM or hour + AFTER_DARK.y < DARK_UNTIL else DARK_FROM - hour


func _is_dark() -> bool:
	return _game.clock.hour >= DARK_FROM or _game.clock.hour < DARK_UNTIL


func update(delta: float) -> void:
	var now := _game.traces.now()
	var passed := now - _last
	_last = now
	if not on or spot.is_empty():
		return
	if is_running:
		if not _run(delta):
			stop()
		return
	if now < spot.at:
		return
	if passed > 1.0 and now - spot.at > 0.5: # hours went by at once
		skip()
		return
	if not _is_dark(): # it could not come this night
		spot.at = now + _until_dark() + AFTER_DARK.x
	elif _can_begin():
		start()


## In so many hours it is there, if the survivor lies down where the flare burned. INF when it does not come.
func comes_in() -> float:
	if spot.is_empty() or is_running or not on or _game.mimic.state in BUSY or _is_guarded():
		return INF
	var here := _game.level.scene_file_path
	if not _game.building.knows(here):
		here = Mimic.APARTMENT
	return maxf(0.05, spot.at - _game.traces.now()) if here == spot.place else INF


## Nobody watched. Whoever waited there may have been found.
func skip() -> void:
	if not _game.mimic.state in BUSY and not _is_guarded():
		for band: Band in _game.alife.bands:
			if band.is_alive() and band.place() == spot.place and band.place() != _game.shown_place() and randf() < NOTICES * (band.living.hidden() if band.living else 1.0):
				_game.event_log.note("father", "It looks where the flare burned, and somebody is there", spot.place)
				band.is_found_by_it()
	spot = {}


## They are up there with guns and lamps, and it has heard them land. That is for NightRaidEvent.
func _is_guarded() -> bool:
	return spot.place == Squad.ROOF and _game.squad.is_out()


func _can_begin() -> bool:
	if _is_guarded():
		spot = {}
		return false
	return not _game.mimic.is_on_wall() and not _game.mimic.state in BUSY and not _game.mimic.is_hurt()


func _begin() -> void:
	_since = 0.0
	_there = 0.0
	_at_door = false
	_climbed = false
	_game.event_log.note("father", "It goes to look where the flare burned", spot.place)
	_goes_there()


## The survivor sleeps where the flare burned, and wakes up because something comes over the edge or stands at the door.
func arrives() -> void:
	is_running = true
	_since = TOO_SLOW
	_there = 0.0
	if spot.place == Squad.ROOF:
		_game.mimic.climbs_to(Squad.ROOF, 4.0)
		_game.sounds.play_from(Squad.ROOF, "drag", _game, _game.level.walk_to, 0.6)
	else:
		_goes_there()


func _goes_there() -> void:
	var mimic := _game.mimic
	var to := _where_to_look()
	if mimic.place == spot.place or not mimic._route(mimic.place, mimic.x, spot.place, to).is_empty():
		if mimic.place == spot.place or _since < TOO_SLOW * 2.0:
			mimic._come_down(spot.place, to)
			return
	if mimic.is_here():
		return
	if Building.ROOMS.has(Building.short(spot.place)):
		var door: Array = Building.ROOMS[Building.short(spot.place)]
		if not mimic._route(mimic.place, mimic.x, Building.place(door[1]), door[2]).is_empty():
			_at_door = true
			mimic._come_down(Building.place(door[1]), door[2])
		elif spot.place == Mimic.APARTMENT and not _at_door:
			_at_door = true
			mimic.climbs_to_balcony()
			_climbed = true
		return
	if spot.place == Squad.ROOF:
		mimic.climbs_to(Squad.ROOF, NightRaidEvent.CLIMBS * maxi(1, _game.building.floor_of(Squad.ROOF) - _game.building.floor_of(mimic.place)))


## Where it noticed somebody a moment ago, else where the flare burned first and then from one end to the other.
func _where_to_look() -> float:
	var senses := _game.mimic.senses
	for id: String in senses.knows:
		var known := senses.last_known(id)
		if known and known.place == spot.place and senses.since(id) < FRESH:
			return known.x
	var width := _game.building.width(spot.place)
	return [clampf(spot.x, 60.0, width - 60.0), width * 0.25, width * 0.75, width * 0.5][int(_there / ONE_SPOT) % 4]


func _run(delta: float) -> bool:
	var mimic := _game.mimic
	_since += delta
	if _since > GIVES_UP or mimic.state == Mimic.State.AWAY:
		return false
	if mimic.is_on_wall():
		return true
	if _climbed and mimic.place != spot.place: # the balcony door is shut
		return false
	var short := Building.short(spot.place)
	if mimic.place != spot.place and not (_at_door and mimic.place == Building.place(Building.ROOMS[short][1]) and (_there > 0.0 or absf(mimic.x - Building.ROOMS[short][2]) < 60.0)):
		if _there > 0.0: # after somebody, or on its way home
			return false
		if fmod(_since, 9.0) < delta and not mimic.state in BUSY:
			_goes_there()
		return true
	if mimic.state in BUSY: # it has found somebody
		return true
	var was := int(_there / ONE_SPOT)
	_there += delta
	if _there < LOOKS:
		if (int(_there / ONE_SPOT) != was or fmod(_there, TURNS) < delta) and mimic.place == spot.place and not mimic._has_them():
			_goes_there()
		return true
	if spot.place == Squad.ROOF and mimic._route(Squad.ROOF, mimic.x, mimic.nest, 100.0).is_empty():
		mimic.climbs_to(Building.place(Building.HALLS[Building.HALLS.keys().max()][0]), 12.0) # down the way it came
	return false


func _end() -> void:
	spot = {}


func to_save() -> Dictionary:
	return {spot = spot.duplicate(), last = _last}


func from_save(kept: Dictionary) -> void:
	is_running = false
	spot = kept.get("spot", {}).duplicate()
	_last = kept.get("last", 0.0)
