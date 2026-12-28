class_name MainPower
extends Node
## The main electrical room on floor 26. What the generators make comes up there, and goes from three cabinets to the lamps of the floors.
## Each cabinet carries some of them: without it a floor has no light, whether its generator runs or not. Only what hangs on the generator itself goes on, such as the elevator.
##
## This keeps what is broken. MainCabinet, MainBoard and GeneratorPanel are what one sees of it, Blackout asks it who has power, the Mimic
## breaks it (ItsSabotage), and soldiers and residents mend it like the survivor.

const ROOM := "machine_26"
const FLOOR := 26
const CABINETS := [[26, 25], [24, 23, 22], [21, 20]]
## Blows that one stands. From BEATEN on it shows.
const BLOWS := 9
const BEATEN := 3
## How loud a blow is, and the end of a cabinet.
const STRUCK := 1.0
## While it is beaten the lamps of its floors sag, once for every blow, softly: never faster than this, because flashing can
## cause seizures.
const SAG_TAKES := 1.1
const SAG := 0.45

## Blows that each has taken.
var blows := [0, 0, 0]
## By floor, since when its generator runs, in hours since the first day. The hour meters on the board show it.
var since := {}
var remarks := BoardRemarks.new()
var _sags := INF
var _game: Game


func setup(game: Game) -> void:
	_game = game
	remarks.setup(game)
	PixelLight.mains_sag = 0.0


static func exists() -> bool:
	return GameMap.has(ROOM)


static func path() -> String:
	return Building.place(ROOM)


## The cabinet that a floor hangs on, or -1.
static func cabinet_for(number: int) -> int:
	for i in CABINETS.size():
		if number in CABINETS[i]:
			return i
	return -1


static func floors_of(which: int) -> String:
	var all: Array = CABINETS[which].map(func(number: int) -> String: return str(number))
	return ", ".join(all.slice(0, -1)) + " and " + all[-1]


func is_broken(which: int) -> bool:
	return blows[which] >= BLOWS


func broken() -> Array:
	return range(CABINETS.size()).filter(is_broken) if exists() else []


func whole() -> Array:
	return range(CABINETS.size()).filter(func(which: int) -> bool: return not is_broken(which)) if exists() else []


## Whether anything gets through the room to that floor. A map without the room has nothing that could fail.
func carries(number: int) -> bool:
	var which := cabinet_for(number)
	return not exists() or which < 0 or not is_broken(which)


## Where one stands in the room.
func x_of(which: int) -> float:
	var node := cabinet(which)
	return node.position.x if node else 0.0


func cabinet(which: int) -> MainCabinet:
	if not exists():
		return null
	for node: Node in _game.place_called(path()).get_children():
		if node is MainCabinet and node.number == which:
			return node
	return null


func engine_changed(number: int, on: bool) -> void:
	if on:
		since[number] = _game.traces.now()
	else:
		since.erase(number)


## Something hits one. True when that was the end of it.
func strike(which: int) -> bool:
	if is_broken(which):
		return true
	blows[which] += 1
	var x := x_of(which)
	var ends := is_broken(which)
	_game.sounds.play_across(path(), "bang", _game, x)
	_game.hint_from(path(), x, STRUCK)
	if _feeds_here(which) and _game.level.power:
		_sags = 0.0
	if ends:
		_game.sounds.play_across(path(), "plug_out", _game, x)
		_changed()
	_show(which, ends)
	return ends


## Both at once and unseen: the survivor slept through it.
func break_at_once(which: int) -> void:
	blows[which] = BLOWS
	_changed()
	_show(which, false)


func mend(which: int) -> void:
	blows[which] = 0
	_changed()
	_show(which, false)
	_game.sounds.play_from(path(), "power_comes", _game, x_of(which), 0.7)


## The ground shook: every lamp sags once.
func dip() -> void:
	_sags = 0.0


## Whether the lamps where the survivor is hang on that cabinet.
func _feeds_here(which: int) -> bool:
	var number := _game.building.floor_of(_game.level.scene_file_path)
	return number in CABINETS[which] and _game.building.knows(_game.level.scene_file_path)


func _changed() -> void:
	var had := _game.level.power
	_game.blackout.refresh()
	_game._mind_power()
	if had and not _game.level.power and _game.level.scene_file_path != path():
		_game.say("Everything went off at once. That came from the main electrical room, on floor 26.")


func _show(which: int, sparks: bool) -> void:
	if _game.is_loaded(path()):
		cabinet(which).change(sparks)


func _process(delta: float) -> void:
	remarks.update(delta)
	if _sags == INF:
		return
	_sags += delta
	PixelLight.mains_sag = SAG * pow(sin(PI * minf(_sags / SAG_TAKES, 1.0)), 2.0)
	if _sags >= SAG_TAKES:
		_sags = INF
		PixelLight.mains_sag = 0.0


func to_save() -> Dictionary:
	return {blows = blows.duplicate(), since = since.duplicate()}


## In a game from before the room was there everything is whole.
func from_save(kept: Dictionary) -> void:
	blows = kept.get("blows", [0, 0, 0]).duplicate()
	since = {}
	for number: Variant in kept.get("since", {}):
		since[int(number)] = kept.since[number]
