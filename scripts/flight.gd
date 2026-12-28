class_name Flight
extends Node
## The helicopter of the soldiers. Nobody comes by themselves: it takes a signal flare (FlareEvent) or the repaired two-way radio
## of the police (PoliceRadio). A flare brings two men a day later, the radio four of them within hours, see `team`. Then it
## stands on the roof for three days with its engine off. Once a team is gone, the next one takes another flare or call.
##
## It has eight seats, and the soldiers need theirs, see SeatList. When the others are full while the soldiers still work, the
## pilot flies those people to the ship alone and comes back: that is a shuttle, and the soldiers stay in the building. It goes
## on by the clock wherever the survivor is. Helicopter draws it.

signal landed
signal left

enum State {GONE, COMES, LANDED, LEAVES}

const COMES_FOR := 11.0
const LEAVES_FOR := 9.0
## Hours from the flare until it is here, how long it stays, and until one that only fled dares to come back.
const FLARE_TAKES := 24.0
const STAYS := 72.0
const COMES_BACK := 3.0
## Soldiers without the pilot: for a flare, and for a call by radio.
const FOR_FLARE := 2
const FOR_CALL := 4
## Hours to the ship, one way. There and back with the people in the seats. And the least that it stands there after that.
const ONE_WAY := 1.5
const SHUTTLES_FOR := ONE_WAY * 2.0
## Once a team has left for good, the ship has no other one before so many hours are over.
const NEXT_TEAM := 24.0
const STANDS_AFTER := 1.0
## In a save from before there was a time to leave.
const STAYS_ON := 24.0
## The clock moved on by more than this at once: nobody saw it land or leave.
const SKIPPED := 0.2
## Seconds until the skids carry it, and until the engine is off again.
const SETTLES := 2.0
const COOLS := 14.0
## How long the blades take to get going or to stop.
const SPINS_UP := 5.0
const DOOR_X := 2010.0
const LOUD := 2.6

var state := State.GONE
## Seconds in this state, and how fast the blades turn, 0 to 1.
var lasts := 0.0
var spin := 0.0
## The thing was at it. It stays where it is until somebody repairs it.
var broken := false
## In hours since the first day: not before this, away after that, not away before that. Without an end nobody called it.
var _back_at := 0.0
var _until := 0.0
var _held_until := 0.0
## No flare helps before that: they lost somebody.
var _not_before := 0.0
## This stay has only just begun.
var begins := false
## How many soldiers are on board when it lands the next time.
var team := FOR_FLARE
## The pilot is under way with people, and the soldiers are still here.
var shuttles := false
## Somebody waits for a test: it comes back for that until this hour, whatever else was planned.
var _expected_until := 0.0
var _runs_until := 0.0
var _last := -1.0
var _heard := false
var _game: Game


func setup(game: Game) -> void:
	_game = game


func is_landed() -> bool:
	return state == State.LANDED


## Somebody can get in or out.
func is_open() -> bool:
	return is_landed() and lasts > SETTLES


func door_x() -> float:
	return DOOR_X


## A call brings it on any day and at any hour, from the first one on.
func can_answer() -> bool:
	return _game.clock.day <= Evacuation.LAST_DAY


## Whether a flare or a call would bring a team now.
func would_come() -> bool:
	return can_answer() and not is_called() and _game.traces.now() >= _not_before and GameMap.has_soldiers()


## Somebody out there saw a flare. False when they don't come for it.
func call_in(after := FLARE_TAKES, many := FOR_FLARE) -> bool:
	var now := _game.traces.now()
	if now < _not_before or is_called() or not GameMap.has_soldiers():
		return false
	_back_at = now + after
	begins = true
	team = many
	stay(after + STAYS)
	return true


## The ship has heard somebody over the radio and sends a full team, also in place of the two who would come for a flare. False
## when nobody comes: they are only away for something, or have just left for good.
func call_by_radio(after: float) -> bool:
	if broken or state != State.GONE or not can_answer():
		return false
	if not is_called():
		return call_in(after, FOR_CALL)
	if not begins:
		return false
	_back_at = minf(_back_at, _game.traces.now() + after)
	team = FOR_CALL
	return true


## It is here, or on its way.
func is_called() -> bool:
	return state != State.GONE or _game.traces.now() < _until


## Stays so many hours from now on.
func stay(hours: float) -> void:
	_until = _game.traces.now() + hours


func hours_left() -> float:
	return maxf(_until, _expected_until) - _game.traces.now()


## In danger it goes at once, and comes back after a while if there is time. `for_good` means that somebody has to light
## call them again.
func leave_now(for_good := false) -> void:
	if broken:
		return
	if for_good:
		_until = 0.0
		_expected_until = 0.0
		_not_before = _game.traces.now() + NEXT_TEAM
	if state in [State.COMES, State.LANDED]:
		_back_at = _game.traces.now() + COMES_BACK
		_held_until = 0.0
		_go(State.LEAVES)


## It takes off that many hours from now, whoever is still missing by then. See LastMan.
func leaves_in(hours: float) -> void:
	_until = _game.traces.now() + hours
	_expected_until = minf(_expected_until, _until)


## Away for so many hours to fetch something. The time that it stays goes on after that.
func fetch(hours: float) -> void:
	if broken or not state in [State.COMES, State.LANDED]:
		return
	_until = maxf(_until, _game.traces.now()) + hours
	_back_at = _game.traces.now() + hours
	_held_until = 0.0
	_go(State.LEAVES)


## The seats are full: she flies them out and comes back, and the soldiers go on without her. Their time does not end before that.
func shuttle() -> void:
	if broken or state != State.LANDED:
		return
	_back_at = _game.traces.now() + SHUTTLES_FOR
	_until = maxf(_until, _back_at + STANDS_AFTER)
	_held_until = 0.0
	_go(State.LEAVES)
	shuttles = true


## Waits this many minutes of the game, also past its time. With the engine running when they may have to leave at any
## moment.
func hold(minutes: float, runs := true) -> void:
	if runs:
		_runs_until = maxf(_runs_until, _game.traces.now() + minutes / 60.0)
	_held_until = maxf(_held_until, _game.traces.now() + minutes / 60.0)


## Comes back within this many hours, also when its time was up.
func expect(hours: float) -> void:
	_expected_until = _game.traces.now() + hours


## 1 is right here, 0 is gone.
func nearness() -> float:
	match state:
		State.COMES: return clampf(lasts / COMES_FOR, 0.0, 1.0)
		State.LANDED: return 1.0
		State.LEAVES: return clampf(1.0 - lasts / LEAVES_FOR, 0.0, 1.0)
	return 0.0


## Where its searchlight is, from the middle of the door, how far to each side it reaches on the roof, and how dark it has to
## be for it. It only burns while the engine runs.
const SUN_AT := Vector2(-236, 78)
const SUN_REACHES := 380.0
const SUN_FROM := 0.25


func has_sun_on() -> bool:
	return spin > 0.6 and _game.clock.night() > SUN_FROM


## That light is on that spot.
func lights(place: String, x: float) -> bool:
	return place == Squad.ROOF and has_sun_on() and absf(x - (door_x() + SUN_AT.x + Helicopter.FROM.x * away())) < SUN_REACHES


## How far on its way it is: 0 on the roof, 1 out of sight.
func away() -> float:
	return pow(1.0 - nearness(), 2.0)


func is_due() -> bool:
	var now := _game.traces.now()
	return now >= _back_at and now < maxf(_until, _expected_until)


func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	var now := _game.traces.now()
	if _until < 0.0:
		_until = now + STAYS_ON
	var skipped := _last >= 0.0 and absf(now - _last) > SKIPPED
	_last = now
	lasts += delta
	match state:
		State.GONE:
			if is_due():
				_go(State.LANDED if skipped else State.COMES)
				if skipped:
					lasts = COOLS
					landed.emit()
				else:
					_say("A helicopter. It is coming down.")
		State.COMES:
			if lasts >= COMES_FOR:
				_go(State.LANDED)
				landed.emit()
		State.LANDED:
			if not broken and not is_due() and now >= _held_until and not _is_waiting_for_somebody():
				_go(State.GONE if skipped else State.LEAVES)
				if skipped:
					_is_off()
				else:
					_say("It is leaving.")
		State.LEAVES:
			if lasts >= LEAVES_FOR:
				_go(State.GONE)
				_is_off()
	var turns := state in [State.COMES, State.LEAVES] or state == State.LANDED and not broken and (lasts < COOLS or now < _runs_until)
	spin = 1.0 if state in [State.COMES, State.LEAVES] else move_toward(spin, 1.0 if turns else 0.0, delta / SPINS_UP)
	if not state in [State.COMES, State.LEAVES]:
		_heard = false
	elif not _heard and nearness() * spin > 0.5: # once each time: after that the mimic knows what it is
		_heard = true
		_game.mimic.hear_people(Building.place(Squad.WINDOW[0]), Squad.WINDOW[1], LOUD) # it looks at the floor below them


func _is_off() -> void:
	left.emit()


## Blood of somebody is in the box, or she lies beside it: also when the survivor sleeps through all that.
func _is_waiting_for_somebody() -> bool:
	var squad := _game.squad
	return squad.is_out() and (squad.test_line.holds_craft() or not squad.pilot.can_fly())


func _say(words: String) -> void:
	if Building.short(_game.level.scene_file_path) == "roof":
		_game.say(words)


## Leaving for good, not only out of danger, for supplies or with people: then the next team takes a while.
func _go(to: State) -> void:
	if state in [State.COMES, State.LANDED] and to in [State.LEAVES, State.GONE] and _until - _game.traces.now() < COMES_BACK:
		_not_before = maxf(_not_before, _game.traces.now() + NEXT_TEAM)
	if to == State.LANDED:
		shuttles = false
	state = to
	lasts = 0.0


func to_save() -> Dictionary:
	return {here = state in [State.COMES, State.LANDED], back_at = _back_at, until = _until, not_before = _not_before, begins = begins, team = team, shuttles = shuttles, broken = broken, held_until = _held_until, expected_until = _expected_until}


func from_save(kept: Dictionary) -> void:
	state = State.GONE # what goes on now does not count as leaving
	_back_at = kept.get("back_at", 0.0)
	_until = kept.get("until", -1.0 if kept.get("here", false) else 0.0)
	_not_before = kept.get("not_before", 0.0)
	begins = kept.get("begins", false)
	broken = kept.get("broken", false)
	_held_until = kept.get("held_until", 0.0)
	_expected_until = kept.get("expected_until", 0.0)
	_last = -1.0
	_go(State.LANDED if kept.get("here", false) else State.GONE)
	team = kept.get("team", FOR_FLARE)
	shuttles = kept.get("shuttles", false)
	lasts = COOLS
