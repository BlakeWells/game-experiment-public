class_name ItsShaft
extends RefCounted
## The Mimic climbs through the elevator shaft between floors 21 and 20 (`mimic.hunt.shaft`), where the doors on 20 are broken and
## nobody else gets through. At first floor 20 is safe from that: it only thinks of the shaft from day DAYS on, once it has taken
## somebody to be down there for WANTS hours, and it goes down at most once in EVERY hours. Back up it can go whenever it likes.
##
## It cannot be missed: it scrapes along the shaft for CLIMBS seconds first, and officers who hear that get ready for it like for a
## grille (GrilleWatch). Deep inside their base, behind its steel door, they don't. What one sees of it is up to BrokenLift and Lift, by `step`, `time` and `at`.

enum Step { NONE, IN, CLIMBS, OUT }

const TOP := 21
const BOTTOM := 20
const DAYS := 4
const WANTS := 12.0
const EVERY := 72.0
## How sure it has to be of a room on 20.
const SURE := 0.05
## Now and then on its rounds it goes down there on its own account.
const LIKES := 0.25

## Seconds it takes to get in, through the shaft, and out: at the broken doors, and on 21.
const IN := 2.6
const CLIMBS := 14.0
const OUT_BROKEN := 9.0
const OUT := 3.4
## Going in it is behind the doors after so many seconds, and coming out on 21 in front of them.
const BEHIND := 0.9
const BEFORE := 1.9
const SCRAPES := 1.9
const LOUD := 1.4

## When what happens at the broken doors: it hangs down with its hands first, looks, is gone upwards, drops, puts one hand round a
## door and then the other, pushes twice, and stands in front of them.
const HANGS := 0.8
const LOOKS := 3.0
const PULLS_UP := 3.7
const DROPS := 4.1
const LANDS := 4.35
const HAND := 4.9
const OTHER_HAND := 5.3
const PUSHES := [5.9, 6.6]
const SNAPS := [6.3, 7.0]
const THROUGH := 7.7
const RISES := 8.4
const SOUNDS := [[HANGS, "vent_crawl", 0.6], [1.6, "bones", 0.5], [LOOKS, "mimic_click", 0.6], [PULLS_UP, "vent_crawl", 0.7], [LANDS, "bang_metal", 1.0], [HAND, "mimic_click", 0.4],
	[OTHER_HAND, "bones", 0.4], [PUSHES[0], "grate", 0.9], [SNAPS[0], "tears", 0.7], [PUSHES[1], "grate", 1.0], [SNAPS[1], "tears", 0.7], [THROUGH, "lands", 0.7]]

var step := Step.NONE
var time := 0.0
## The floor where it goes in or comes out.
var at := TOP
## It knows that it gets through there, how long it has wanted to, and when it goes down again at the earliest.
var can := false
var wanted := 0.0
var next_at := 0.0
## The doors on 20 stand wide open and the tape is torn, from the first time on.
var has_come := false
var _then := -1.0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


static func hall(number: int) -> String:
	return Building.place(Building.SHAFT_AT[number][0])


static func door_x(number: int) -> float:
	return Building.SHAFT_AT[number][1]


func is_on() -> bool:
	return step != Step.NONE


## Nobody can see or hit it: it is somewhere in the shaft.
func is_hidden() -> bool:
	match step:
		Step.IN: return time >= BEHIND
		Step.CLIMBS: return true
		Step.OUT: return time < (LANDS if at == BOTTOM else 1.0)
	return false


## Whether the doors on that floor stand open for it. Those on 20 always do.
func opens(number: int) -> bool:
	return number == TOP and at == TOP and (step == Step.IN and time < IN - 0.3 or step == Step.OUT and time < OUT - 0.7)


## On 21, while it is in the doorway but behind the doors, and how far down it is there, from 0 to 1.
func is_behind() -> bool:
	return step == Step.IN and time >= BEHIND or step == Step.OUT and time >= 1.0 and time < BEFORE


func down() -> float:
	return smoothstep(BEHIND + 0.3, IN - 0.4, time) if step == Step.IN else 1.0 - smoothstep(1.0, BEFORE - 0.1, time)


# --- whether it thinks of it ----------------------------------------------------------------------------------------------

## Called now and then: does it take anybody to be down there? Only by what its senses told it.
func mind() -> void:
	var now := _game.traces.now()
	if not can and _then >= 0.0 and _game.clock.day >= DAYS and _wants_down():
		wanted += now - _then
		if wanted >= WANTS:
			can = true
			next_at = now
			_game.event_log.note("mimic", "The Mimic knows a way to floor 20: the elevator shaft", _it.place)
	_then = now


func _wants_down() -> bool:
	var building := _game.building
	if not Building.has_no_shaft(BOTTOM):
		return false
	return _it.hunt.rooms_in_mind().any(func(room: String) -> bool: return building.floor_of(Building.place(room)) == BOTTOM and _it.hunt.how_sure(room) >= SURE) \
		or _it.senses.knows.values().any(func(known: Dictionary) -> bool: return known.place != "" and building.floor_of(known.place) == BOTTOM and _game.traces.now() - known.at < Mimic.FORGETS_MEN)


## Whether that is a way for it now. The cabin must not stand in the way, and nobody hangs on a rope in there.
func is_way() -> bool:
	if not can or is_on() or _game.building.shaft_rope or _game.building.lift_at == TOP:
		return false
	return _game.building.floor_of(_it.place) == BOTTOM or _game.traces.now() >= next_at


## Off to floor 20, if it is time for that.
func sets_out() -> bool:
	if _game.building.floor_of(_it.place) == BOTTOM or not is_way() or not _wants_down() or randf() > LIKES:
		return false
	if _it._route(_it.place, _it.x, hall(BOTTOM), door_x(BOTTOM)).is_empty():
		return false
	_it._floor = BOTTOM
	_it._visit = maxf(_it._visit, Mimic.VISITS.y)
	_it._goal_in = hall(BOTTOM)
	_it._goal = door_x(BOTTOM) + 300.0
	return true


# --- on its way -----------------------------------------------------------------------------------------------------------

func begin() -> void:
	step = Step.IN
	time = 0.0
	at = _game.building.floor_of(_it.place)
	_it.x = door_x(at)
	if at == TOP:
		next_at = _game.traces.now() + EVERY


## In place of everything else it does. True as long as it takes.
func do(delta: float) -> bool:
	if not is_on():
		return false
	if _it.state == Mimic.State.AWAY or _it.place != hall(at): # it was put somewhere else
		_stop()
		return false
	var before := time
	time += delta
	match step:
		Step.IN:
			if before == 0.0:
				_sound("grate" if at == TOP else "vent_crawl", 0.8)
			if time >= IN:
				_goes_on(Step.CLIMBS)
		Step.CLIMBS:
			if before < CLIMBS * 0.4 and time >= CLIMBS * 0.4: # it is nearer to the other end by now
				_swap()
			if floorf(before / SCRAPES) != floorf(time / SCRAPES):
				_scrape()
			if time >= CLIMBS:
				_goes_on(Step.OUT)
				if at == BOTTOM:
					_game.event_log.note("mimic", "The Mimic comes out of the elevator shaft", _it.place)
		Step.OUT:
			if at == BOTTOM:
				for one: Array in SOUNDS:
					if before < one[0] and time >= one[0]:
						_sound(one[1], one[2])
				has_come = has_come or time >= SNAPS[1]
			elif before == 0.0:
				_sound("grate", 0.8)
			if time >= (OUT_BROKEN if at == BOTTOM else OUT):
				_stop()
				_it._look_round()
				return false
	_it._mind_wounds(delta)
	_show()
	return is_on()


func _goes_on(next: Step) -> void:
	step = next
	time = 0.0


func _swap() -> void:
	at = BOTTOM if at == TOP else TOP
	_it.place = hall(at)
	_it.x = door_x(at)
	_it._floor = at
	_it.facing = 1.0


func _stop() -> void:
	step = Step.NONE
	_it._way_for = []
	_it._play("walk")


func _sound(what: String, loud: float) -> void:
	_game.sounds.play_from(hall(at), what, _game, door_x(at), loud)
	_game.hint_from(hall(at), door_x(at), loud)


## Whoever is near on both floors hears that something is in there.
func _scrape() -> void:
	for number: int in [TOP, BOTTOM]:
		_game.sounds.play_from(hall(number), "vent_crawl", _game, door_x(number), 0.8 if number == at else 0.4)
	_game.hint_from(hall(at), door_x(at), LOUD)
	_game.alife.noise(hall(at), door_x(at), LOUD, _it, false, GrilleWatch.SOUND)
	if _game.level.scene_file_path == hall(at) and time < CLIMBS * 0.6:
		_game.say("Something is in the shaft.")


## In front of the doors it is shown like anywhere else, only crouching. Behind them BrokenLift and Lift show it, see ShaftBody.
func _show() -> void:
	var from := THROUGH if at == BOTTOM else BEFORE
	var share := -1.0 # how far up it is, or -1 while it is not in front
	if step == Step.IN and time < BEHIND:
		share = 1.0 - time / BEHIND
	elif step == Step.OUT and time >= from:
		var rises := RISES if at == BOTTOM else from + 0.5
		share = clampf((time - rises) / 0.6, 0.0, 1.0)
	_it._play("crouch")
	if share < 0.0:
		_it.visible = false
		return
	_it._show()
	_it.frame = Mimic.CLIPS.crouch[0] + clampi(roundi((1.0 - share) * 6.0), 0, 6)


func words() -> String:
	return "climbs through the elevator shaft" if is_on() else "knows the elevator shaft to 20" if can else "stays out of the elevator shaft"


func to_save() -> Dictionary:
	return {can = can, wanted = wanted, next_at = next_at, has_come = has_come, step = step, time = time, at = at}


func from_save(kept: Dictionary) -> void:
	can = kept.get("can", false)
	wanted = kept.get("wanted", 0.0)
	next_at = kept.get("next_at", 0.0)
	has_come = kept.get("has_come", false)
	step = kept.get("step", Step.NONE)
	time = kept.get("time", 0.0)
	at = kept.get("at", TOP)
	_then = -1.0
