class_name ItsSmashing
extends RefCounted
## What the Mimic makes of battery lights that people set up (`mimic.hunt.smashing`), see SetLights. The first times it only bears
## them. Each time that one has hurt it for a while counts, and after Mimic.LEARNED times it has understood that these things break:
## from then on it goes for one that shines on it and smashes it, as long as nobody keeps it busier than that. It knows nothing of
## lights that it does not stand in. This is not about violet lamps: those burn it before it gets there, whatever it has learned.

const HABIT := "set lights"
## So strong the light on it has to be, where the beam of a flashlight is 1, and for so many seconds.
const FROM := 0.15
const HURTS_AFTER := 6.0
## Hours until the same light counts again, and until it smashes the next one.
const COUNTS_AGAIN := 1.0
const AGAIN := 0.75
const GIVES_UP := 12.0
const LOUD := 1.0
const CAN := [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.GO, Mimic.State.SEARCH, Mimic.State.TRACK, Mimic.State.STALK, Mimic.State.LEAVE]

## For the console and for measuring.
var smashed := 0
var next_at := -INF
var _hurt_for := 0.0
## Rows of those that have hurt it, and when.
var _counted := []
## The one it goes for: [path, row], or [].
var _goal := []
var _since := 0.0
var _strikes := false
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func is_on() -> bool:
	return not _goal.is_empty()


## The one that shines on it the most, where it stands: [path, row], or [].
func _brightest() -> Array:
	var best := []
	var most := FROM
	for found: Array in _game.set_lights.all(_it.place):
		var x := SetLights.middle_of(found[1])
		var how: Vector2 = SetLights.ALL[found[1][4].id].on_it
		var strong := how.y * SetLights.shines(found[1][4]) * smoothstep(how.x, how.x * 0.5, absf(x - _it.x))
		if strong >= most and not Gadgets.is_walled_off(_game.place_called(_it.place), x, _it.x):
			most = strong
			best = found
	return best


## Every frame in which it lives.
func feels(delta: float) -> void:
	if is_on() or not _it.state in CAN or _game.set_lights.on_it(_it.place, _it.x) < FROM:
		_hurt_for = maxf(0.0, _hurt_for - delta)
		return
	_hurt_for += delta
	var now := _game.traces.now()
	if _it.has_learned(HABIT) and now >= next_at:
		_goal = _brightest()
		_since = 0.0
		_strikes = false
		if _goal:
			_it.state = Mimic.State.BLIND
			_it._blows = 0
		return
	if _hurt_for < HURTS_AFTER:
		return
	_hurt_for = 0.0
	var by := _brightest()
	_counted = _counted.filter(func(one: Array) -> bool: return now - one[1] < COUNTS_AGAIN)
	if by and not _counted.any(func(one: Array) -> bool: return is_same(one[0], by[1])):
		_counted.append([by[1], now])
		_it._learn(HABIT)


## It goes there and brings its arm down on it.
func do(delta: float) -> void:
	_since += delta
	var row: Array = _goal[1]
	var x := SetLights.middle_of(row)
	if _it.place != _goal[0] or _since > GIVES_UP or not SetLights.is_lit(row[4]) or not _game.set_lights.all(_goal[0]).any(func(found: Array) -> bool: return is_same(found[1], row)):
		_ends()
		return
	if not _strikes:
		_it._play("walk")
		if _it._move(x - (signf(x - _it.x) if absf(x - _it.x) > 1.0 else _it.facing) * 20.0, _it.place, Mimic.GOES, delta) or absf(x - _it.x) < 24.0:
			_strikes = true
			_it._time = 0.0
		return
	_it._play("bang")
	_it._face(x)
	if _it._time < Mimic.BLOW:
		return
	smash(_goal[0], row)
	_ends()


## Only parts are left of it.
func smash(path: String, row: Array) -> void:
	var x := SetLights.middle_of(row)
	_game.set_lights.remove(path, row)
	Stash.drop(_game.place_called(path), Item.new("electric_scrap"), x)
	smashed += 1
	_game.sounds.play_from(path, "glass", _game, x, LOUD)
	_game.hint_from(path, x, LOUD)
	_game.alife.noise(path, x, LOUD, _it, false, "bang")
	_game.event_log.note("mimic", "The Mimic smashes a %s" % SetLights.ALL[row[4].id].name, path)
	if _it.is_here():
		_game.say("It went for the light. It knows what those are now.")


func _ends() -> void:
	_goal = []
	next_at = _game.traces.now() + AGAIN
	if _it.state == Mimic.State.BLIND:
		_it._go_on()


func to_save() -> Dictionary:
	return {smashed = smashed, next_at = maxf(next_at, -999.0)}


func from_save(kept: Dictionary) -> void:
	smashed = kept.get("smashed", 0)
	next_at = kept.get("next_at", -999.0)
	_goal = []
