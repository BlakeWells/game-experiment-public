class_name Ascent
extends RefCounted
## The way of the police up to the roof, which they only take while `leaves_base` is on (`game.alife.ascent`), where a flare brings the soldiers. They hold the checkpoint until
## they have a flare or gave up hoping for their radio, and until the furniture is off the stairs (DeedsOfPolice.ClearPost). Then they go up STEP floors at a time and stay DAYS on each stop: they rest, look into the halls
## around and plan the next part, see RoutePlan. On the roof they fire the flare. When they meet the soldiers they join them:
## the two from Emergency Service go with them, the patrol officer stands guard at the helicopter.
## Hardly anybody is meant to live long enough for that. The deeds are in deeds_of_ascent.gd.

## The designer, 27 Dec 2026: their hub is the base on floor 20, and they repair the radio there. True lets them move up again as told above.
static var leaves_base := false
const STEP := 2
const DAYS := 2.0
const TOP := 26
## The day on which they stop waiting for a flare that somebody brings them, and go to look for the one on the roof.
const GIVES_UP := 6
## Item that opens the door to the roof. One of them has it, and it lies with the dead.
const CARD := "roof_card"

## Where they stay now, or "" for the checkpoint where they were posted.
var base := ""
var route: RoutePlan
## They have fired their flare, and they have met soldiers.
var fired := false
var has_joined := false
## They have read or heard that a flare lies in the red locker on the roof, see Duty.reads_in.
var knows_locker := false
## They were on the roof, and there was none left. Now they wait for whoever lands.
var found_none := false
var _game: Game


func _init(game: Game) -> void:
	_game = game


## The room that all of them come back to.
func home() -> String:
	return base if base else Police.post()


func has_begun() -> bool:
	return route != null


## With a flare in their hands they go up at once: only on the roof somebody comes for it. Without one they wait until GIVES_UP,
## and for as long as they can still hope for their radio. Never before the stairs are free, or with a team on its way.
func may_begin(duty: Duty) -> bool:
	if not leaves_base or has_begun() or duty.is_cut_off() or Police.post() == "" or _game.flight.is_called():
		return false
	return duty.total("flare") > 0 or _game.clock.day >= GIVES_UP and not _game.alife.police_radio.keeps_them()


func begin() -> void:
	var now := _game.traces.now()
	route = RoutePlan.new(_game.building.floor_of(Building.place(home())), TOP, STEP, DAYS)
	# They know the floor where they have been all the time, and rested there.
	route.arrives(route.floor_now, now - DAYS * 24.0)
	for hall: String in Building.HALLS[route.floor_now]:
		route.scouts(hall, now)


func arrives(room: String) -> void:
	base = room
	route.arrives(_game.building.floor_of(Building.place(room)), _game.traces.now())


## On the last floor, rested, and nothing left but the roof.
func may_go_out() -> bool:
	return route != null and route.is_there() and route.has_rested(_game.traces.now())


## Whether the soldiers are in the building, or on its roof, as far as somebody who joined them can say.
func are_soldiers_here() -> bool:
	return has_joined and _game.squad.task != Squad.Task.AWAY


## Where the soldiers said they are: {place, x}, or {}. Whoever joined them listens to their radio.
func soldiers_at() -> Dictionary:
	return _game.squad.reported_at() if are_soldiers_here() else {}


func joins() -> void:
	has_joined = true


## Whoever knows that it takes those who are alone does not leave anybody alone: they go about as one group from then on.
func _keeps_together() -> void:
	var bands: Array = _game.alife.bands.filter(func(band: Band) -> bool: return band.living is Duty and band.is_alive() and not _game.alife.partners.has(band.leader()))
	if has_joined:
		if bands.size() == 1:
			for one: Folk in bands[0].members.duplicate():
				if one.is_out() and one.data.does == "guards" and bands[0].members.size() > 1 and bands[0].living.way == "patrols":
					bands[0].members.erase(one)
					_game.alife._band_for(one).members.append(one)
		return
	if bands.size() < 2 or not bands.all(func(band: Band) -> bool: return band.leader() != null and band.leader().mind.knows_that("alone")):
		return
	bands.sort_custom(func(a: Band, b: Band) -> bool: return a.living.way == "patrols" and b.living.way != "patrols")
	if bands[0].place() != bands[1].place() or bands[1].wants == Band.Wants.FIGHT or bands[0].living.way != "patrols":
		return
	bands[1].living.stop()
	for one: Folk in bands[1].members.duplicate():
		bands[1].members.erase(one)
		bands[0].members.append(one)
	_game.alife.bands.erase(bands[1])


## The helicopter leaves, and whoever of them has had the test does not stay behind.
func run() -> void:
	_keeps_together()
	if not are_soldiers_here() or _game.squad.task != Squad.Task.BOARD and (not _game.squad.task in [Squad.Task.FALL_BACK, Squad.Task.HOLD] or _game.squad._to_camp):
		return
	for one: Folk in _game.alife.alive():
		if one is Officer and not _game.squad.rescue.has(one) and _game.squad.rescue.may_go_up(one):
			_game.squad.rescue.takes_officer(one)


# --- keeping it ---------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {base = base, route = route.to_save() if route else {}, fired = fired, has_joined = has_joined, knows_locker = knows_locker, found_none = found_none}


func from_save(kept: Dictionary) -> void:
	base = kept.get("base", "")
	route = RoutePlan.from_save(kept.route) if kept.get("route", {}) else null
	fired = kept.get("fired", false)
	has_joined = kept.get("has_joined", false)
	knows_locker = kept.get("knows_locker", false)
	found_none = kept.get("found_none", false)
