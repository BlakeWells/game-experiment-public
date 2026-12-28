class_name Guilt
extends RefCounted
## What sticks to a convert after a kill (`convert.guilt`): blood all over it, more with each one, for everybody to see. Every kill
## makes it more suspicious, too. Once an hour that is rolled, and when it hits, whoever sees it in the light within the next hour
## looks twice, and knows what it is. So nobody can go on killing for long. A kill dries and wears off after a day.

## What one kill adds, up to certain.
const PER_KILL := 0.2
## Hours between two rolls, for how long one that hits shows, and until a kill has worn off.
const EVERY := 1.0
const SHOWS_FOR := 1.0
const WEARS_OFF := 24.0
## How much blood one kill leaves, and how much there can be on it.
const STAINS := 3
const MOST := 12
## In the dark nobody sees blood, or only from this near.
const IN_LIGHT := 0.2
const NEAR := 110.0

const SAYS := ["That blood... that isn't yours. Get away from me!", "What did you do? Stay back!", "You're covered in it. You killed somebody!"]

## When each of its kills was, the oldest first.
var kills := []
## Until when it shows, and when that is rolled again.
var shows_until := -INF
var _next := INF
var _it: Convert
var _game: Game


func _init(it: Convert, game: Game) -> void:
	_it = it
	_game = game


func has_killed() -> void:
	var now := _game.traces.now()
	if kills.is_empty():
		_next = now + Cast.of("convert", "rolls")
	kills.append(now)
	for i in STAINS:
		if _it.stains.size() < MOST: # its arms, its chest and its face, not only below a vest
			_it.stains.append(Vector3(randf_range(0.28, 0.72), randf_range(0.14, 0.66), randf_range(2.4, 4.4)))


## From 0 to 1.
func suspicion() -> float:
	return minf(1.0, kills.size() * float(Cast.of("convert", "suspicion")))


func shows() -> bool:
	return _game.traces.now() < shows_until


## Hours that nobody saw it count, too.
func run() -> void:
	var now := _game.traces.now()
	while not kills.is_empty() and now - kills[0] > WEARS_OFF:
		kills.pop_front()
		_it.stains.resize(maxi(0, _it.stains.size() - STAINS))
	if kills.is_empty():
		_next = INF
		return
	while now >= _next:
		if randf() < suspicion():
			shows_until = _next + SHOWS_FOR
		_next += maxf(0.1, Cast.of("convert", "rolls"))


## Somebody has it before their eyes. True when they see now what it is.
func gives_away(one: Person) -> bool:
	if not shows() or absf(one.x - _it.x) > NEAR and _game.alife.light_at(_it.place, _it.x) < IN_LIGHT:
		return false
	one.mind.learn("faces", 1.0)
	one.mind.remember_face(_it.id_of())
	if one is Folk:
		one.say(SAYS.pick_random(), "blood_on_it")
	return true


func words() -> String:
	if kills.is_empty():
		return "None, no blood on it"
	return "%d%%, blood of %d on it%s" % [roundi(suspicion() * 100.0), kills.size(), ", whoever sees it now knows what it is" if shows() else ""]


func to_save() -> Dictionary:
	return {kills = kills.duplicate(), shows = shows_until, next = _next}


func from_save(kept: Dictionary) -> void:
	kills = kept.get("kills", []).duplicate()
	shows_until = kept.get("shows", -INF)
	_next = kept.get("next", INF)
