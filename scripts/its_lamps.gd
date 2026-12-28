class_name ItsLamps
extends RefCounted
## What the Mimic makes of the violet lamps of the police (`mimic.hunt.lamps`). They burn it like the sun, and it never gets used to
## that. What it does about them it learns in three steps (the designer's rule), one for each time that it meets one (`met`):
## 1. It is held back: it can't get through, turns round and tries again later.
## 2. It has understood what they are, and runs. From then on it knows that spot and keeps away from it, for as long as it remembers it
##    burning. It only looks there again after that, or when it comes by and sees that it is dark.
## 3. It sends one of its converts who has nothing to do. They feel nothing in that light, so one goes there with its human face and
##    folds the lamp up, or breaks it once they have seen that a folded one comes back. See Converts.sabotages.
##
## With no convert to send it goes for the generator that feeds them, once it was turned back LEARNED times, if it takes nobody to be
## near that.

## Hours for which it takes a lamp to burn that it saw burning, and which it leaves the people behind it alone.
const REMEMBERS := 12.0
const LEAVES := 5.0
## The same while it has not understood what held it back, and hours until coming to one counts as another time.
const HELD := 0.3
const MEETS_AGAIN := 0.25
## Hours until it sends the next one.
const SENDS_AGAIN := 3.0
## Seconds in their light until it turns back, whatever its mood and whatever it has learned: The designer's rule is that it never gets used
## to violet light. From the edge of it to the door of the base it needs twice that.
const BEARS := 2.5
## Hours between two tries at the generator.
const TRIES := 72.0
const HABIT := "violet lamps"

## By place: {x, at}, the last lamp there that burned it, or that it saw burning since.
var knows := {}
var tried_at := -INF
## How many times it met one, and when that was and when it last sent a convert.
var met := 0
var met_at := -INF
var sent_at := -INF
## For the console and for measuring.
var turned_back := 0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


## Every now and then: it sees whether those that it knows still burn, once it is in the same place.
func mind() -> void:
	if not knows.has(_it.place):
		return
	if _game.uv_lamps.burn_in(_it.place):
		knows[_it.place].at = _game.traces.now()
	else:
		knows.erase(_it.place)


func is_lit() -> bool:
	return _game.uv_lamps.at(_it.place, _it.x) > Glowsticks.BURNS_FROM


## It stood in that light for as long as it can bear. True when it was a lamp, and it is on its way out.
func turns_back() -> bool:
	if not is_lit():
		return false
	var lamp := _game.uv_lamps.between(_it.place, _it.x, _it.x)
	turned_back += 1
	_it._learn(HABIT)
	_it.sabotage.feels_light()
	_meets()
	if met < 2:
		_game.event_log.note("mimic", "A UV light holds the Mimic back", _it.place)
		_leaves(lamp.x, HELD)
		return true
	knows[_it.place] = {x = lamp.x, at = _game.traces.now()}
	_game.event_log.note("mimic", "The Mimic runs from a UV light", _it.place)
	_it.be_driven_off()
	_leaves(lamp.x)
	if met > 2:
		sends()
	return true


func _meets() -> void:
	if _game.traces.now() - met_at >= MEETS_AGAIN:
		met += 1
	met_at = _game.traces.now()


## One of its converts goes to one of the lamps that it knows. True while one is at that, or was not long ago.
func sends() -> bool:
	if met < 3:
		return false
	if _game.traces.now() - sent_at < SENDS_AGAIN:
		return true
	for place: String in knows:
		var lamp := _game.uv_lamps.near(place, knows[place].x)
		if _remembers(place) and lamp and _game.converts.sabotages(lamp):
			sent_at = _game.traces.now()
			return true
	return false


## On its way to `to`, in the place where it is. True when a lamp that it knows is in between, and it lets that be. Once it is in the
## light, or only wants out of there, it goes on.
func turns_off(to: float) -> bool:
	if not knows.has(_it.place) or not _it.state in [Mimic.State.ROAM, Mimic.State.GO, Mimic.State.SEARCH, Mimic.State.TRACK, Mimic.State.VISIT, Mimic.State.PURSUE, Mimic.State.STALK]:
		return false
	var lamp := _game.uv_lamps.between(_it.place, _it.x, to)
	if lamp == null or absf(_it.x - lamp.x) < UvLamps.BURNS_TO:
		return false
	if absf(_it.x - lamp.x) > UvLamps.BURNS_TO + 60.0: # it goes up to where the light begins
		return false
	_leaves(lamp.x)
	_meets()
	sends()
	return true


func _leaves(from: float, hours := LEAVES) -> void:
	var out := signf(_it.x - from) if _it.x != from else -_it.facing
	_it.calls.visit.end() # else it goes on to the room that it was on its way to, right through the light
	_it._give_up_men()
	_it._leaves_men_until = maxf(_it._leaves_men_until, _game.traces.now() + hours)
	_it.facing = out


## Whether it takes the way into that room to be lit by one: the hall before its door, or the room behind it.
func bar(where: String) -> bool:
	return [Building.place(where), Building.place(Building.ROOMS[where][1]) if Building.ROOMS.has(where) else ""].any(func(place: String) -> bool: return _remembers(place) and (place == Building.place(where) or absf(knows[place].x - Building.ROOMS[where][2]) < 160.0))


func _remembers(place: String) -> bool:
	return knows.has(place) and _game.traces.now() - knows[place].at < REMEMBERS


func knows_on(level: int) -> bool:
	return knows.keys().any(func(place: String) -> bool: return _remembers(place) and _game.building.floor_of(place) == level)


## It has understood what feeds them, and sets out to stop that.
func goes_for_engine() -> bool:
	if not _it.has_learned(HABIT) or _game.traces.now() - tried_at < TRIES or sends():
		return false
	for place: String in knows:
		if not _remembers(place):
			continue
		var light := _it._light_of_theirs(place)
		if light and light[0] == "generator":
			tried_at = _game.traces.now()
			_it._after_men = false
			_it._leave_grille()
			_it._leaves_men_until = 0.0
			_it._come_down(light[1], light[2])
			_it._angry_at_men = Mimic.PURSUES * 4.0
			_it._seeks_for = -1.0
			_it._cuts = light
			_it.state = Mimic.State.PURSUE
			return true
	return false


func words() -> String:
	return "met them %d times, knows %d violet lamps%s" % [met, knows.size(), ", and what feeds them" if _it.has_learned(HABIT) else ""]


func to_save() -> Dictionary:
	return {knows = knows.duplicate(true), tried_at = maxf(tried_at, -999.0), turned_back = turned_back, met = met, met_at = maxf(met_at, -999.0), sent_at = maxf(sent_at, -999.0)}


func from_save(kept: Dictionary) -> void:
	knows = kept.get("knows", {}).duplicate(true)
	tried_at = kept.get("tried_at", -999.0)
	turned_back = kept.get("turned_back", 0)
	met = kept.get("met", 0)
	met_at = kept.get("met_at", -999.0)
	sent_at = kept.get("sent_at", -999.0)
