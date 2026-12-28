extends "res://dev/civilians.gd"
## Development only: the night after a signal flare the Mimic looks where it burned, see FlareWatchEvent. After `--`: a part to run only
## that.

const WATCHES := ["plans", "walks", "climbs", "nobody", "balcony", "unseen", "asleep", "saved"]

var watch: FlareWatchEvent


func _checks() -> Array:
	watch = game.factions.event("flare_watch")
	return WATCHES


func _lights(place: String, x: float, hour: float) -> void:
	squad._go(Squad.Task.AWAY)
	mimic.settle()
	mimic.senses.forget()
	mimic.knows.clear()
	mimic.place = Building.place("hall_23_west")
	mimic.x = 600.0
	mimic._floor = 23
	mimic.state = Mimic.State.ROAM
	watch.is_running = false
	watch.spot = {}
	watch._last = game.traces.now()
	game.clock.hour = hour
	watch._last = game.traces.now()
	game.burn_flare(place, x, "somebody")


func _opens(all: bool) -> void:
	game.building.chained = not all
	game.building.roof_open = all
	game.building.hook_up = all


## Until so many seconds are over or `until` says so.
func passes(seconds: float, until := Callable(), with_people := false) -> bool:
	var gone := 0.0
	while gone < seconds:
		game.clock.advance(STEP / game.clock.seconds_per_hour)
		mimic._live(STEP)
		watch.update(STEP)
		if with_people:
			alife._mind_touch()
		gone += STEP
		if until.is_valid() and until.call():
			return true
	return not until.is_valid()


func _plans() -> void:
	_lights(Squad.ROOF, 860.0, 10.0)
	check("a flare in the morning: it comes after dark (in %.1f h)" % (watch.spot.at - game.traces.now()), watch.spot.at - game.traces.now() >= 10.0 and watch.spot.at - game.traces.now() <= 15.1)
	passes(2.0)
	check("not by day", not watch.is_running)
	_lights(Squad.ROOF, 860.0, 22.0)
	check("a flare at night: in the same night (in %.1f h)" % (watch.spot.at - game.traces.now()), watch.spot.at - game.traces.now() <= 5.1)
	_lights(Squad.ROOF, 860.0, 3.0)
	check("late at night: in the next one", watch.spot.at - game.traces.now() >= 17.0)
	_lights("res://scenes/balcony.tscn", 200.0, 10.0)
	check("one on the balcony counts for the flat", watch.spot.place == Mimic.APARTMENT)


func _due() -> void:
	watch.spot.at = game.traces.now()
	game.clock.hour = 23.0
	watch.spot.at = game.traces.now()
	watch._last = game.traces.now()


func _walks() -> void:
	_opens(true)
	_lights(Squad.ROOF, 860.0, 10.0)
	_due()
	var one := one_who("settles", "roof", 1000.0)
	check("it sets out", passes(2.0, func() -> bool: return watch.is_running))
	check("and gets to the roof", passes(250.0, func() -> bool: return mimic.place == Squad.ROOF))
	check("where it finds whoever waits there, with its own senses", passes(95.0, func() -> bool: return one.does == Soldier.Does.HELD or not one.is_out(), true))


func _climbs() -> void:
	_opens(false)
	_lights(Squad.ROOF, 860.0, 10.0)
	_due()
	passes(2.0)
	check("no way leads up: it takes the wall", mimic.is_on_wall())
	check("and is up there", passes(90.0, func() -> bool: return mimic.place == Squad.ROOF))
	check("it looks round and is done", passes(200.0, func() -> bool: return not watch.is_running) and watch.spot.is_empty())
	check("it does not stay up there (%s)" % Building.short(mimic.place), passes(60.0, func() -> bool: return mimic.place != Squad.ROOF))


func _nobody() -> void:
	_opens(true)
	_lights(Squad.ROOF, 860.0, 10.0)
	_due()
	squad._go(Squad.Task.CAMP)
	passes(2.0)
	check("not while soldiers are here", not watch.is_running and watch.spot.is_empty() or not squad.is_out())
	squad._go(Squad.Task.AWAY)


func _balcony() -> void:
	_opens(true)
	_lights("res://scenes/balcony.tscn", 200.0, 10.0)
	game.resume(Building.place("hall_21_north"), 400.0)
	_due()
	check("it looks at the flat with the balcony", passes(2.0, func() -> bool: return watch.is_running))
	passes(200.0, func() -> bool:
		return not watch.is_running or watch._there > 1.0)
	print("      %s it is in %s, %s, on the wall: %s" % [watch._there, Building.short(mimic.place), Mimic.State.keys()[mimic.state], mimic.is_on_wall()])
	check("and stands before its door, in it or at the glass", watch._there > 1.0 or watch._climbed)


func _unseen() -> void:
	_opens(true)
	var found := 0
	for i in 20:
		_clear_all()
		_lights(Squad.ROOF, 860.0, 10.0)
		var one := one_who("settles", "roof", 1000.0)
		watch._last = game.traces.now()
		game.clock.advance(22.0)
		watch.update(0.25)
		found += int(not one.is_out() or one.needs.levels.health < 0.9)
	check("a night that nobody watches: often it finds whoever waits up there (%d of 20)" % found, found >= 5 and found < 20 and watch.spot.is_empty())
	_clear_all()
	_lights(Squad.ROOF, 860.0, 10.0)
	var below := one_who("settles", "hall_21_north", 500.0)
	game.clock.advance(22.0)
	watch.update(0.25)
	check("and nobody who is elsewhere", below.is_out())


func _asleep() -> void:
	_lights(Squad.ROOF, 860.0, 21.0)
	check("whoever sleeps elsewhere is left alone", watch.comes_in() == INF)
	game.resume(Squad.ROOF, 700.0)
	check("asleep on the roof one wakes up when it comes (in %.1f h)" % watch.comes_in(), watch.comes_in() < 6.0)
	game.clock.advance(watch.comes_in())
	watch.arrives()
	check("over the edge, a few seconds later", mimic.is_on_wall() and passes(8.0, func() -> bool: return mimic.place == Squad.ROOF))


func _saved() -> void:
	_lights(Squad.ROOF, 860.0, 10.0)
	var kept := game.factions.to_save()
	var at: float = watch.spot.at
	watch.spot = {}
	game.factions.from_save(kept)
	check("a saved game knows it", watch.spot.get("at", 0.0) == at and watch.spot.place == Squad.ROOF)
