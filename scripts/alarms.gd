class_name Alarms
extends RefCounted
## The alarms of the expensive apartments on floor 26. A lock or a window that is broken from outside sets one off, and
## so does its panel. It rings through the building, whether anyone is there or not, and everything comes to look.

const FLOOR := 26
const RINGS := 40.0
const EVERY := 1.0
const LOUD := 1.6
## Hours until its battery is full again.
const RECHARGES := 6.0

## By apartment: seconds that it still rings, and when it last began, in hours.
var ringing := {}
var rang := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


static func has_one(room: String) -> bool:
	return Building.is_apartment(room) and GameMap.has_extras() and Building.ROOMS[room][0].begins_with(str(FLOOR))


func can_ring(room: String) -> bool:
	return has_one(room) and not ringing.has(room) and _game.traces.now() - rang.get(room, -INF) >= RECHARGES


## Somebody broke in there.
func forced(room: String) -> void:
	if can_ring(room):
		set_off(room)
		_game.say("An alarm. Of course they have an alarm.")


func set_off(room: String) -> void:
	ringing[room] = RINGS
	rang[room] = _game.traces.now()
	_game.mimic.alarm(Building.place(room))


func silence(room: String) -> void:
	ringing.erase(room)


func update(delta: float) -> void:
	for room: String in ringing.keys():
		var before := ceilf(ringing[room] / EVERY)
		ringing[room] -= delta
		if ringing[room] <= 0.0:
			ringing.erase(room)
		elif ceilf(ringing[room] / EVERY) < before:
			_sound(room)


func _sound(room: String) -> void:
	var path := Building.place(room)
	var x: float = Building.ROOMS[room][3]
	_game.sounds.play_from(path, "siren" if _game.sounds.has_sound("siren") else "clock_rings", _game, x, 0.9)
	if path == _game.level.scene_file_path:
		_game.noise.emit(Vector2(x, 210), LOUD)
	else:
		_game.mimic.hear(path, x, LOUD, true)
