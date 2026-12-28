class_name Blackout
extends Node
## Who has power, and the night on which the water ends.
##
## Between the fifth and the tenth day a gas main blows up in the street below and tears the water main open. The light of it
## comes through the windows and wakes whoever sleeps. From then on no tap is fed any more, and no generator brings that back:
## each home only has what stands in its pipes, HOLDS half-litres, and the tank on the roof. The power stays on. It fails in
## the main electrical room, see MainPower.

const DAYS := Vector2i(5, 10)
const HOURS := Vector2(1.5, 5.0)
## Seconds after the light until the shock is here, until the pressure drops, and until one understands what that was.
const SHOCK := 1.0
const PIPES_GO := 1.9
const WORDS := 4.6
## Half-litres that still come out of the pipes of one home, brown.
const HOLDS := 4
## Hours for which the radio speaks of it.
const ON_AIR := 36.0
const NEWS := "This is USS Bataan. A gas main exploded in your part of the city. The water main is broken and will not be repaired. Save the water that you have."
## Floors with a supply from the city, which need no generator. In this building none has any left. On a map of its own these are
## the floors that are switched on there.
static var MAINS := []
## Where the generator runs when a game begins, besides the floor where the survivor lives. Everywhere else somebody has to
## start it first, see Building.GENERATORS.
const LIT := [25]

## In hours since the first day.
var at := 0.0
var happened := false
## By home, how many half-litres were taken from its pipes since.
var drawn := {}
## Somebody sleeps through the hours: it waits until their eyes are open.
var holds := false
var _since := -1.0
## Whether those generators were started. Not in games from before.
var _is_lit := false
var _game: Game


func setup(game: Game) -> void:
	_game = game
	at = randi_range(DAYS.x, DAYS.y) * 24.0 + randf_range(HOURS.x, HOURS.y)


## Hours from now, or INF.
func comes_in() -> float:
	var left := at - _game.traces.now()
	return left if not happened and left > 0.0 else INF


## What comes from the city.
func has_mains(floor_number: int) -> bool:
	return floor_number in MAINS and _game.mains.carries(floor_number)


## A generator of its own, and a whole cabinet between that and its lamps. Whatever stands on the generator itself, like the
## elevator, does without the cabinet.
func _is_fed(number: int, running: bool) -> bool:
	return running and _game.mains.carries(number) or has_mains(number)


## Somebody saw to it that the lights are on where the survivor lives.
func light_home() -> void:
	_is_lit = true
	for number: int in LIT + ([Flats.floor_of_door(Flats.home_door)] if Flats.has_moved() else []):
		var engine := _game.building.generator_of(number)
		if engine and not engine.running and not engine.wrecked:
			engine.start_for(_game, Building.place(Building.GENERATORS[number][0]))
	refresh()


## The generator of a floor began to run or stopped.
func feed(number: int, running: bool) -> void:
	if _game.building.live.has(number):
		_game.building.live[number] = _is_fed(number, running)


## Something changed in the main electrical room, or in all of the building.
func refresh() -> void:
	for number: int in _game.building.live:
		if Building.GENERATORS.has(number) or number in MAINS:
			_game.building.live[number] = _is_fed(number, _game.building.is_engine_on(number))


## After a saved game was opened. In one from before every floor had a generator others may have fed it, and in one from when
## the explosion took the power too its floors are lit again.
func settle() -> void:
	if _is_lit:
		refresh()
	else:
		light_home()


func begin() -> void:
	holds = false
	happened = true
	at = _game.traces.now() # the console can bring it early
	_since = 0.0
	_game.story.strike_near()


func _process(delta: float) -> void:
	if _game == null or _game.level == null or not _game.level.is_inside_tree():
		return
	if not happened:
		if _game.traces.now() >= at and not holds:
			begin()
		return
	if _since < 0.0:
		return
	var before := _since
	_since += delta
	if before < SHOCK and _since >= SHOCK:
		_game.sounds.play("wall_falls", _game, _game.survivor.world_x, 0.9)
		_game.sounds.play("glass", _game, _game.survivor.world_x + 200.0, 0.25)
		_game.mains.dip()
		_game.mimic.unrest = 0.0 # it does not know where to look either
	elif before < PIPES_GO and _since >= PIPES_GO:
		_cut()
	elif before < WORDS and _since >= WORDS:
		_since = -1.0
		_game.say("That was the gas, down in the street. And now the pipes are rattling. The water.")


func _cut() -> void:
	_game.water_works = false


# --- what is left of the water -----------------------------------------------------------------------------------------

## Half-litres that the taps of that place still give.
func left_in(path: String) -> int:
	if _game.water_works:
		return 1 << 20
	return HOLDS - int(drawn.get(_home(path), 0)) if happened else 0


## Somebody takes that many out of them. Returns how many came.
func draws(path: String, many: int) -> int:
	var came := mini(many, left_in(path))
	if not _game.water_works and came > 0:
		drawn[_home(path)] = int(drawn.get(_home(path), 0)) + came
	return came


func is_brown() -> bool:
	return happened and not _game.water_works


static func _home(path: String) -> String:
	return Building.home_of(Building.short(path))


## What the radio says about it, or "".
func on_air() -> String:
	return NEWS if is_brown() and _game.traces.now() - at < ON_AIR else ""


func to_save() -> Dictionary:
	return {at = at, happened = happened, drawn = drawn.duplicate(), lit = _is_lit}


## In a game from before this existed it still comes, on one of the next nights.
func from_save(kept: Dictionary) -> void:
	happened = kept.get("happened", false)
	drawn = kept.get("drawn", {}).duplicate()
	at = kept.get("at", at)
	_since = -1.0
	_is_lit = kept.get("lit", false)
	if not happened and at < DAYS.x * 24.0 and _game.traces.now() < DAYS.x * 24.0: # from before it was this late
		at = randi_range(DAYS.x, DAYS.y) * 24.0 + randf_range(HOURS.x, HOURS.y)
	while not happened and not kept.has("at") and at < _game.traces.now():
		at += 24.0
