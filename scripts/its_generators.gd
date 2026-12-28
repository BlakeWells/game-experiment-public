class_name ItsGenerators
extends RefCounted
## The Mimic cannot stand the noise of a generator. The longer one runs, the angrier it gets, and after a few days it goes
## there and wrecks it: the plug is gone, and somebody has to work on it for an hour (Generator.repair).
##
## It only knows of those that it has heard with its own ears, and since when. Whoever switches one off has peace: where it
## comes by and hears nothing any more it forgets, and when it stands in front of one that is off it leaves. Two beams of light or a wound drive it off for a while. The main electrical room is another matter, see
## ItsSabotage, and comes first.

## Hours of noise that it puts up with, about.
const BEARS := Vector2(60.0, 96.0)
## The same generator is left alone for so many hours after it was wrecked.
const NOT_AGAIN := 72.0
## Hours since it last heard one, before silence where it should hear it counts, and until it forgets it anyway.
const FORGETS := 12.0
const FADES := 120.0
const LISTENS_EVERY := 3.0
const EARS := 3.0
## How far that moves its mood at the most, with all of them together. Small, because an angry one attacks people more often.
const ANGERS := 0.35
const BLOWS := 7
const BLOW := 1.5
const STRUCK := 1.0
const ARM := 40.0
const KEEPS_AT_IT := 5.0
const AGAIN := Vector2(12.0, 30.0)
const BEAMS := 2
## Hours before it tries again whether there is a way.
const TRIES_AGAIN := 24.0
## While the survivor sleeps: how likely it comes by one of them in an hour, and how often people with guns stop it.
const COMES_BY := 0.12
const STOPPED := 0.6

## By floor: {since, last, bears}, in hours since the first day.
var heard := {}
## By floor, when it last wrecked that one.
var wrecked_at := {}
var is_on := false
var goes_for := -1
## By floor, since when it knows that there is no way to that one.
var shut := {}
## After it was driven off, not before that hour.
var next_at := -INF
var _blows := 0
var _beams := 0
var _until := 0.0
var _blow_in := 0.0
var _wait := 0.0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func _now() -> float:
	return _game.traces.now()


static func _at(number: int) -> Array:
	return Sweep.engine_at(number)


## All the time, whatever it does.
func mind(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LISTENS_EVERY
		_listen()
	if is_on:
		if _now() > _until or _it.is_hurt() or _it.calm > 0.0:
			gives_up()
	elif not _it.sabotage.is_on and wants() >= 0 and _it.state in ItsSabotage.CAN_LEAVE and not _it.is_hurt() and _it.calm <= 0.0 and _it.fury <= 0.0:
		begin(wants())


func _listen() -> void:
	if _it.state == Mimic.State.AWAY:
		return
	for number: int in Building.GENERATORS:
		if Plugs.hum_at(_game, number, _it.place, _it.x, EARS) > 0.0:
			_hears(number)
		elif heard.has(number) and (_is_at(number) or _now() - heard[number].last > (FORGETS if Plugs.reach_of(_game, number, _it.place, _it.x, EARS) > 0.0 else FADES)):
			heard.erase(number)


func _hears(number: int) -> void:
	if not heard.has(number):
		heard[number] = {since = _now(), last = _now(), bears = randf_range(BEARS.x, BEARS.y)}
	heard[number].last = _now()


## It stands in the room itself, so it would hear it.
func _is_at(number: int) -> bool:
	return not _at(number).is_empty() and _it.place == Building.place(_at(number)[0])


## From 0 to 1: how far it is from having enough of that one.
func anger_at(number: int) -> float:
	return clampf((_now() - heard[number].since) / heard[number].bears, 0.0, 1.0) if heard.has(number) else 0.0


## For its mood, beside hunger.
func pull() -> Vector2:
	return Vector2(minf(ANGERS, heard.keys().reduce(func(sum: float, number: int) -> float: return sum + 0.25 * anger_at(number), 0.0)), 0.0)


## The floor whose generator it has had enough of, or -1.
func wants() -> int:
	if _now() < next_at:
		return -1
	var ripe := heard.keys().filter(func(number: int) -> bool: return anger_at(number) >= 1.0 and _now() - wrecked_at.get(number, -INF) >= NOT_AGAIN and _now() - shut.get(number, -INF) >= TRIES_AGAIN)
	ripe.sort_custom(func(a: int, b: int) -> bool: return heard[a].since < heard[b].since)
	return ripe[0] if ripe else -1


## For the console.
func words() -> String:
	if is_on:
		return "at the one on floor %d now" % goes_for
	var all := heard.keys().map(func(number: int) -> String: return "floor %d, %d%% of what it bears" % [number, anger_at(number) * 100.0])
	return ", ".join(all) if all else "has heard none"


func begin(number: int) -> void:
	_it._leave_grille()
	is_on = true
	goes_for = number
	_blows = 0
	_beams = 0
	_until = _now() + KEEPS_AT_IT
	goes_on()


## Called whenever it has nothing better to do. True when it goes back to this.
func goes_on() -> bool:
	if not is_on or _it.calm > 0.0:
		return false
	_it._floor = goes_for
	_it._visit = Mimic.VISITS.y
	_it.state = Mimic.State.WRECK
	_blow_in = BLOW
	return true


func feels_light() -> void:
	if is_on:
		_beams += 1
		if _beams >= BEAMS:
			gives_up()


## Welded in, or behind furniture: that one has to wait, and it thinks of the others.
func _finds_no_way(number: int) -> void:
	shut[number] = _now()
	_ends()


## Driven off, or hurt.
func gives_up() -> void:
	next_at = _now() + randf_range(AGAIN.x, AGAIN.y)
	_ends()


func _ends() -> void:
	is_on = false
	goes_for = -1
	if _it.state == Mimic.State.WRECK:
		_it._next_walk()


## What it does meanwhile, as Mimic.State.WRECK.
func do(delta: float) -> void:
	var at := _at(goes_for)
	if not is_on or at.is_empty():
		_ends()
		return
	var room := Building.place(at[0])
	var here := _it.place == room
	if here and not _game.building.is_engine_on(goes_for): # somebody has switched it off, and that is all it wants
		heard.erase(goes_for)
		_ends()
		return
	if not here or absf(at[1] - _it.x) > ARM + 4.0:
		_blow_in = BLOW * 0.5
		_it._play("walk")
		if _it._move(at[1] - ARM * (signf(at[1] - _it.x) if here and at[1] != _it.x else 1.0), room, Mimic.GOES, delta) and _it.place != room and _it.state == Mimic.State.WRECK: # no way there
			_finds_no_way(goes_for)
		return
	_it._play("bang")
	_it._face(at[1])
	_blow_in -= delta
	if _blow_in > 0.0:
		return
	_blow_in = BLOW
	_blows += 1
	_game.sounds.play_across(room, "bang", _game, at[1])
	_game.hint_from(room, at[1], STRUCK)
	_game.squad.hear_steps(room, _it.x, SoldierSenses.BANGS, true)
	_game.alife.noise(room, _it.x, STRUCK, null)
	if _blows >= BLOWS:
		_wrecks(goes_for)
		_ends()


func _wrecks(number: int) -> void:
	var engine := _game.building.generator_of(number)
	var here := _game.building.floor_of(_game.level.scene_file_path) == number and _game.level.power
	engine.wreck()
	_game.sounds.play_across(Building.place(_at(number)[0]), "plug_out", _game, engine.position.x)
	_game.event_log.note("power", "The Mimic wrecked the generator on floor %d" % number, Building.place(_at(number)[0]))
	wrecked_at[number] = _now()
	heard.erase(number)
	if here and not _game.level.power:
		_game.say("Everything went off at once. That was the generator.")


## The survivor slept for so long. Returns whether the light went out meanwhile.
func pass_hours(hours: float) -> bool:
	if is_on:
		is_on = false
		goes_for = -1
	if _it.state == Mimic.State.AWAY:
		return false
	for number: int in Building.GENERATORS:
		if not _game.building.is_engine_on(number):
			if heard.has(number) and _now() - heard[number].last > FORGETS:
				heard.erase(number)
		elif randf() < 1.0 - pow(1.0 - COMES_BY, hours):
			_hears(number)
	var number := wants()
	if number < 0 or _it.is_hurt() or not _game.building.is_engine_on(number):
		return false
	var door: Array = Building.ROOMS[_at(number)[0]]
	if _it._route(_it.place, _it.x, Building.place(door[1]), door[2], false, -1, true).is_empty() and _it.place != Building.place(door[1]):
		_finds_no_way(number)
		return false
	if randf() < STOPPED and _game.alife.everybody().any(func(one: Soldier) -> bool: return one.is_awake() and not one.out_of_ammo() and _game.building.floor_of(one.place) == number):
		gives_up()
		return false
	var had := _game.building.has_power(_game.level.scene_file_path)
	_wrecks(number)
	return had and not _game.building.has_power(_game.level.scene_file_path)


func to_save() -> Dictionary:
	return {heard = heard.duplicate(true), wrecked_at = wrecked_at.duplicate(), next_at = next_at, shut = shut.duplicate()}


func from_save(kept: Dictionary) -> void:
	heard = kept.get("heard", {}).duplicate(true)
	wrecked_at = kept.get("wrecked_at", {}).duplicate()
	next_at = kept.get("next_at", -INF)
	shut = kept.get("shut", {}).duplicate()
