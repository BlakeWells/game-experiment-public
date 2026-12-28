class_name CraftGuard
extends RefCounted
## The pilot and whoever comes near her helicopter without the others. First she yells, then she warns, and only then she
## shoots, with time to turn round before each. It is also possible to get at her: from behind, or asleep, with a crowbar
## or an axe, or with a gun. Without her nobody of them can fly it.
##
## The others only learn of it over the radio: when they hear her call, or when they call and she stays silent. Both take one
## of them within `Handsets.CLEAR` floors. Until then she is on her own against whoever attacked her.

enum Step {CALM, STOP, LAST, FIRE}

## How near is too near for each step, and seconds that somebody may stand there.
const YELLS := 540.0
const LAST_AT := 370.0
const FIRES_AT := 220.0
const STANDS := 9.0
const STANDS_LONGER := 8.0
## At least so many seconds between two steps, even for somebody who runs at her.
const THINKS := 2.6
## She calms down this long after the last look.
const FORGETS := 45.0
const UNSEEN := 4.0

## How far steps carry to somebody asleep: sneaking, walking, running.
const WAKES := Vector3(0.0, 180.0, 560.0)
const LIGHT_WAKES := 160.0
## What she can be hit with, and whether she survives it.
const WEAPONS := {"crowbar": true, "fire_axe": false}
## The chance to land the blow: she looks the other way or sleeps, she knows the face, she does not trust it.
const LANDS := Vector3(1.0, 0.7, 0.35)
const BEHIND := 0.0
## Hours until she comes round, and seconds until the others miss her. A shot they hear at once.
const OUT_FOR := 3.0
const MISSED := Vector2(60.0, 120.0)
const HEARD := 4.0

## Seconds between two calls that nobody hears.
const CALLS := Vector2(25.0, 50.0)
const NOBODY := ["Ground team, Valkyrie-Two. I'm under attack! Does anyone copy?", "Rynn, Wells, come in! Somebody attacked me!"]

var step := Step.CALM
## Somebody attacked her, and the others don't know it yet.
var is_alone_against := false
var _calls_in := 0.0
var _since := 0.0
var _seen := INF
var _wakes_at := 0.0
var _alarm := -1.0
var _awake_for := 0.0
## It was the thing that brought her down, and nobody else.
var _by_it := false
## Somebody gave her a repair kit, and hours that she has worked with it.
var has_kit := false
var repaired := 0.0
const REPAIR_TAKES := 1.5
const FLIES_AFTER := 6.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func start_over() -> void:
	step = Step.CALM
	_since = 0.0
	_seen = INF
	_awake_for = 0.0


func is_warning() -> bool:
	return step in [Step.STOP, Step.LAST]


## Nothing to stay up for.
func is_quiet() -> bool:
	return step == Step.CALM and _awake_for <= 0.0 and not _squad.is_wary()


## She stands there and looks at somebody.
func keeps_busy() -> bool:
	return step != Step.CALM and _seen < UNSEEN and _squad.pilot.is_awake()


func run(delta: float) -> void:
	_since += delta
	_seen += delta
	_awake_for = maxf(0.0, _awake_for - delta)
	_mind_alarm(delta)
	var pilot := _squad.pilot
	if pilot.does == Soldier.Does.DOWN and _game.traces.now() >= _wakes_at:
		_come_round()
	if pilot.does == Soldier.Does.SLEEPS:
		_listen()
	if is_alone_against and _defends_herself(delta):
		return
	if not pilot.is_awake() or _squad.outlaw or _squad.task in [Squad.Task.HOSTILE, Squad.Task.BOARD, Squad.Task.CHECK, Squad.Task.ESCORT, Squad.Task.DETAIN] or _game._dying:
		step = Step.CALM
		return
	if pilot.place != Squad.ROOF: # she took the key along
		step = Step.CALM
		return
	if _squad.is_cleared() and step != Step.FIRE or pilot.is_talking():
		step = Step.CALM if _squad.is_cleared() else step
		_since = 0.0
		return
	var far := absf(_game.survivor.world_x - pilot.x)
	if _squad._sees_survivor(pilot):
		_seen = 0.0
		if pilot.does != Soldier.Does.RELOADS:
			pilot.look_at_survivor()
	elif _seen > FORGETS:
		step = Step.CALM
	if _seen > 0.0:
		if step == Step.FIRE and _seen > UNSEEN:
			step = Step.LAST
			_since = 0.0
		return
	match step:
		Step.CALM:
			if far < YELLS:
				_go(Step.STOP, "\"Stop right there! Identify yourself!\"")
				pilot.start(Soldier.Does.STANDS)
		Step.STOP:
			if far > YELLS:
				_since = 0.0
			elif _since > THINKS and far < LAST_AT or _since > STANDS:
				_go(Step.LAST, "\"Last warning! Back away, or I shoot!\"")
				pilot.start(Soldier.Does.AIMS)
		Step.LAST:
			pilot.start(Soldier.Does.AIMS)
			if far > YELLS:
				_since = 0.0
			elif _since > THINKS and far < FIRES_AT or _since > STANDS_LONGER and far < YELLS - 60.0:
				_go(Step.FIRE, "\"Opening fire!\"")
		Step.FIRE:
			if far > YELLS + 60.0:
				_go(Step.LAST, "\"Stay back!\"")
			else:
				_fire(far)


## One of them is near enough to hear her, or to notice that she does not answer. Without any of them there is nobody to tell.
func is_in_reach() -> bool:
	var pilot := _squad.pilot
	return _squad.men.is_empty() or _squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and man.is_out() and _game.handsets.reaches(man.place, pilot.place))


## She knows who did it. The others do as soon as they hear her.
func is_attacked(line: String) -> void:
	is_alone_against = not is_in_reach()
	_calls_in = randf_range(CALLS.x, CALLS.y)
	if not is_alone_against:
		_squad.turn_against("pilot")
	_squad._shout(line, _squad.pilot, "all")


## False when there is nothing left of it for her alone.
func _defends_herself(delta: float) -> bool:
	var pilot := _squad.pilot
	if _squad.outlaw or not pilot.is_out() or _game._dying:
		is_alone_against = false
		return false
	if not pilot.is_awake():
		return false
	if is_in_reach():
		is_attacked("\"I was attacked! Get up here!\"")
		return true
	_calls_in -= delta
	if _calls_in <= 0.0:
		_calls_in = randf_range(CALLS.x, CALLS.y)
		_squad._shout("\"%s\"" % NOBODY.pick_random(), pilot, "all")
	if not _squad._sees_survivor(pilot):
		step = Step.CALM
		return true
	_seen = 0.0
	step = Step.FIRE
	if pilot.does != Soldier.Does.RELOADS:
		pilot.look_at_survivor()
	_fire(absf(_game.survivor.world_x - pilot.x))
	return true


func _go(to: Step, line: String) -> void:
	step = to
	_since = 0.0
	_squad._say(line, _squad.pilot)


func _fire(far: float) -> void:
	var pilot := _squad.pilot
	if not pilot.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS]:
		pilot.start(Soldier.Does.AIMS)
	if pilot.does == Soldier.Does.AIMS and pilot._for < 0.6 or not pilot.is_ready() or not pilot.fire():
		return
	_squad._sound_shots(pilot, 1)
	_game.mimic.hear(pilot.place, pilot.x, Squad.SHOT_LOUD, true, pilot.id_of())
	_squad._aim_at_survivor(pilot)


## Asleep, with one ear on the gravel.
func _listen() -> void:
	var survivor := _game.survivor
	var pilot := _squad.pilot
	if _game.level.scene_file_path != pilot.place or _game.is_between_places():
		return
	var far := absf(survivor.world_x - pilot.x)
	var fast := absf(survivor.velocity)
	var heard := 0.0 if fast < 6.0 else (WAKES.x if survivor.crouching else (WAKES.z if survivor.sprinting else WAKES.y))
	var lit: bool = _game.flashlight.on and far < LIGHT_WAKES * _game.flashlight.far() and _game.flashlight.side(survivor) == signf(pilot.x - survivor.world_x)
	if far < heard or lit:
		wake()


func wake() -> void:
	var pilot := _squad.pilot
	if pilot.does == Soldier.Does.SLEEPS:
		pilot.start(Soldier.Does.STANDS)
		pilot.look_at_survivor()
	_awake_for = 60.0


# --- the other way ------------------------------------------------------------------------------------------------

## What the survivor could do it with, or "".
func weapon() -> String:
	for id: String in WEAPONS:
		if _game.inventory.at_hand(id):
			return id
	return ""


func _sees_it_coming() -> bool:
	var pilot := _squad.pilot
	return pilot.does != Soldier.Does.SLEEPS and (_game.survivor.world_x - pilot.x) * pilot.facing > BEHIND


func hit() -> void:
	var pilot := _squad.pilot
	var what := weapon()
	var survivor := _game.survivor
	if what == "" or survivor.is_acting() or survivor.is_hiding() or _game.is_between_places() or absf(survivor.world_x - pilot.x) > 60.0:
		return
	var chance := LANDS.x if not _sees_it_coming() else (LANDS.y if _squad.is_cleared() else LANDS.z)
	survivor.act([{clip = "chop", time = 0.55, x = pilot.x}])
	await _game.get_tree().create_timer(0.3).timeout
	if _game.is_seized() or pilot.is_down() or not pilot.is_out():
		return
	if randf() > chance:
		_game.sounds.play("soft", _game, pilot.x, 0.8)
		_game.needs.take({"health": -0.06})
		is_attacked("\"Back off! Now!\"")
		return
	_game.sounds.play("vest_hit" if WEAPONS[what] else "flesh_breaks", _game, pilot.x, 0.9)
	_game.be_heard(survivor.position, 0.5)
	if WEAPONS[what]:
		_knock_out()
	else:
		_game.event_log.hurt(pilot, "axe", survivor)
		_kill()
	_alarm = randf_range(MISSED.x, MISSED.y)


## A bullet of the survivor's went into her. Whoever is near enough hears the shot.
func be_shot() -> void:
	_kill()
	_alarm = HEARD if is_in_reach() else randf_range(MISSED.x, MISSED.y)


## The thing had hold of her, or ran over her. She lives, but she lies there for hours.
func be_hurt_by_it() -> void:
	var pilot := _squad.pilot
	if not pilot.is_out() or pilot.is_down():
		return
	pilot.be_struck(_game.mimic.x, 2)
	pilot.be_hurt(0.3)
	_by_it = true
	_wakes_at = _game.traces.now() + OUT_FOR
	step = Step.CALM
	pilot.fall(func() -> void: pilot.start(Soldier.Does.DOWN))
	_squad._hold_craft(OUT_FOR * 60.0, false)


## It is broken, and there are tools for it.
func can_repair() -> bool:
	return _game.flight.broken and (has_kit or _squad.sweep.has_kit())


## While she works on it.
func pass_time(hours: float) -> void:
	if not can_repair():
		return
	repaired += hours
	if repaired < REPAIR_TAKES:
		return
	repaired = 0.0
	has_kit = false
	_squad.sweep.kit_at = 0.0
	_game.flight.broken = false
	_game.flight.stay(maxf(_game.flight.hours_left(), FLIES_AFTER))
	_squad._shout("\"Valkyrie-Two is repaired. We can fly.\"", _squad.pilot, "all")


func _knock_out() -> void:
	var pilot := _squad.pilot
	pilot.start(Soldier.Does.DOWN)
	pilot.be_hurt(0.3)
	_wakes_at = _game.traces.now() + OUT_FOR
	step = Step.CALM
	_game.needs.take({"sanity": -0.08})
	_game.say("She is down. She is still breathing.")
	_squad._hold_craft(OUT_FOR * 60.0, false)


func _kill() -> void:
	var pilot := _squad.pilot
	_squad.bury(pilot)
	step = Step.CALM
	_game.needs.take({"sanity": -0.2})
	_game.say("She is dead. I did that.")


func _come_round() -> void:
	var pilot := _squad.pilot
	pilot.start(Soldier.Does.STANDS)
	_awake_for = 300.0
	_alarm = -1.0
	if _by_it:
		_by_it = false
		_squad._shout("\"I'm up. Checking the aircraft for damage.\"", pilot)
		return
	is_attacked("\"%s! I was attacked! Someone's been at the aircraft!\"" % ", ".join(_squad.men.map(func(man: Soldier) -> String: return man.surname())) if _squad.men.size() > 1 else "\"I was attacked! Someone's been at the aircraft!\"")


## They call her on the radio, and nobody answers. From too far down they never get an answer, and think nothing of it.
func _mind_alarm(delta: float) -> void:
	if _alarm < 0.0:
		return
	_alarm = maxf(_alarm - delta, 0.0)
	if _alarm > 0.0 or not is_in_reach():
		return
	_alarm = -1.0
	if _squad.men:
		_squad.turn_against("pilot")
		if _game.level.scene_file_path == Squad.ROOF:
			_game.speech.say_from("Valkyrie-Two, respond. Reyes, do you copy? We're coming up.", Squad.ROOF, _squad.door_x(), Speech.SHOUT, Speech.How.RADIO, "Cockpit radio")


func skip(hours: float) -> void:
	start_over()
	if not _squad.pilot.is_down():
		pass_time(hours * 0.5)
	if _alarm >= 0.0:
		_alarm = 0.0
	if hours > 0.0 and _squad.pilot.does == Soldier.Does.DOWN and _game.traces.now() >= _wakes_at:
		_come_round()


func to_save() -> Dictionary:
	return {wakes_at = _wakes_at, down = _squad.pilot.does == Soldier.Does.DOWN, alarm = _alarm, by_it = _by_it, alone = is_alone_against, has_kit = has_kit, repaired = repaired}


func from_save(kept: Dictionary) -> void:
	start_over()
	_wakes_at = kept.get("wakes_at", 0.0)
	_alarm = kept.get("alarm", -1.0)
	is_alone_against = kept.get("alone", false)
	_by_it = kept.get("by_it", false)
	has_kit = kept.get("has_kit", false)
	repaired = kept.get("repaired", 0.0)
	if kept.get("down", false):
		_squad.pilot.start(Soldier.Does.DOWN)
