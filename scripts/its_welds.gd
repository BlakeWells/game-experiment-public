class_name ItsWelds
extends RefCounted
## Grilles that are welded shut (`mimic.hunt.welds`). They keep the Mimic out until it has seen somebody through one and has slept since.
## From then on it breaks any of them: that takes TAKES seconds and is so loud that whoever is in there can get ready for it.
##
## It looks through one when it takes somebody to be in there, and may look again as long as it saw nobody.

## Seconds that it looks through the bars, and how far it sees somebody in the light from there.
const LOOKS := 7.0
const FAR := 620.0
## It has to sleep for so many hours before it knows how, being hurt does not count.
const SLEEPS := 0.5
## Seconds it needs, how loud each blow is, and seconds in between.
const TAKES := 60.0
const LOUD := 1.4
const BLOWS := 1.5

## In hours, when it saw somebody through one, or -INF. For how long it has slept since. And whether it knows how to break them.
var saw_at := -INF
var slept := 0.0
var can := false
var broken := 0
var _then := -1.0
var _looks := 0.0
var _left := 0.0
var _beat := 0.0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


## It has seen somebody through one, and only has to sleep on it.
func waits() -> bool:
	return not can and saw_at > -INF


## Whether there is any use in going to a welded one: to look through it, or by now to break it.
func is_worth_it() -> bool:
	return not waits()


## Called all the time: it learns in its sleep.
func mind() -> void:
	var now := _game.traces.now()
	if waits() and _then >= 0.0 and _it.state == Mimic.State.SLEEP and not _it.is_hurt():
		_sleeps(now - _then)
	_then = now


## The same for hours that nobody looked at.
func pass_hours(hours: float) -> void:
	var bed := _it.rests()
	var began := _game.clock.hour - hours
	for day: int in [-1, 0]: # today's and the one before
		if waits():
			_sleeps(minf(_game.clock.hour, bed.y + 24.0 * day) - maxf(began, bed.x + 24.0 * day))
	_then = _game.traces.now()


func _sleeps(hours: float) -> void:
	slept += maxf(0.0, hours)
	if slept >= SLEEPS:
		can = true
		_game.event_log.note("mimic", "The Mimic knows how to break welded grilles", _it.place)


# --- at the grille -----------------------------------------------------------------------------------------------------

## Blows that it has struck there before still count.
func begin(room: String) -> void:
	_looks = LOOKS
	_left = _it.nosy.weld_left(room, TAKES)
	_beat = 0.0


## It is in the duct behind that grille. True once it is done with it: it is broken, or there was nothing more to see.
func work(room: String, at_x: float, delta: float) -> bool:
	if not can:
		_it._play("listen")
		_looks -= delta
		if not waits():
			_look_through(room, at_x)
		return _looks <= 0.0 or waits()
	_it._play("bang")
	_left -= delta
	_it.nosy.weld_is_at(room, _left)
	_beat -= delta
	if _beat <= 0.0:
		_beat = BLOWS
		_hits(room, at_x)
	if _left > 0.0:
		return false
	_breaks(room)
	return true


## Only what can be seen from there: people who move or have light on them, or stand close to it.
func _look_through(room: String, at_x: float) -> void:
	var path := Building.place(room)
	for one: Soldier in _game.alife.everybody():
		if not one.is_out() or one.place != path or _game.building.is_barred(path, at_x, one.x):
			continue
		if absf(one.x - at_x) < lerpf(Cast.of("father", "sees_men_in_dark"), FAR, 1.0 if one.gun_light_on else _game.squad.senses.light_at(path, one.x)):
			_it.senses.notice(one.id_of(), path, one.x, "saw")
			_has_seen(room)
			return
	var survivor := _game.survivor
	if _game.level.scene_file_path == path and not survivor.is_hidden() and not survivor.is_hiding() and not (_game.cover and _game.cover.hides()) and not _game.building.is_barred(path, at_x, survivor.world_x) \
			and absf(survivor.world_x - at_x) < lerpf(Cast.of("father", "sees_in_dark"), FAR, _game.exposure()):
		_it.senses.notice("player", path, survivor.world_x, "saw")
		_has_seen(room)


func _has_seen(room: String) -> void:
	saw_at = _game.traces.now()
	slept = 0.0
	_game.event_log.note("mimic", "The Mimic has seen somebody through a welded grille", Building.place(room))
	if _game.level.scene_file_path == Building.place(room):
		_game.say("Something is behind the grille. It looks at the welds.")


## Everybody on several floors hears that, and what kind of noise it is.
func _hits(room: String, at_x: float) -> void:
	var path := Building.place(room)
	_game.sounds.play_from(path, "bang_metal", _game, at_x, 1.0)
	_game.hint_from(path, at_x, LOUD)
	_game.alife.noise(path, at_x, LOUD, _it, false, "weld")
	_game.squad.hears_weld(path, at_x)
	if _game.level.scene_file_path == path:
		for node: Node in _game.level.get_children():
			if node is Vent and node.room == room:
				node._kick._shake = 1.0
		if _left > TAKES - BLOWS:
			_game.say("The grille. It is breaking the welds.")


func _breaks(room: String) -> void:
	broken += 1
	_game.building.break_weld(room)
	_game.sounds.play_from(Building.place(room), "vent_breaks", _game, Building.VENTS[room][1], 1.0)
	_game.event_log.note("mimic", "The Mimic has broken a welded grille", Building.place(room))


func words() -> String:
	return "breaks welded grilles" if can else ("has seen somebody through a welded grille, and has to sleep on it" if waits() else "welded grilles stop it")


func to_save() -> Dictionary:
	return {saw_at = maxf(saw_at, -999.0), slept = slept, can = can, broken = broken}


func from_save(kept: Dictionary) -> void:
	saw_at = kept.get("saw_at", -999.0)
	if saw_at <= -999.0:
		saw_at = -INF
	slept = kept.get("slept", 0.0)
	can = kept.get("can", false)
	broken = kept.get("broken", 0)
