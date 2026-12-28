class_name Radio
extends Appliance
## A voice that repeats when the helicopters fly. It covers quiet steps in the same room, and a little of it gets to the Mimic, see Game.radio_sounds. Static is only
## heard when it is turned on and around what is said. While it is on and a mimic is outside the door its dial turns red, and other
## things come through now and then, and into the voice, see Interference. Only the survivor hears that: it is a warning, and it wakes whoever
## sleeps in the same apartment. One that is off stays off. Most rooms have one, see RoomRadios.

const SOOTHES := 0.05
## How close to the front door a mimic is felt, and how many seconds after it is gone the radio goes quiet again.
const SENSES := 520.0
const GOES_QUIET := 5.0
## Hours after turning it off while it did that, in which a sleeper is found more easily and nothing wakes them.
const REGRET := 8.0
## The voice repeats its message after so many seconds, for whoever stands near.
const REPEATS := 45.0
const CLOSE := 200.0
## The window of its dial in art/radio.png, from the middle of the picture. It is lit while it is on.
const DIAL := Rect2(3, -0.5, 9, 3)

## Something is near, and it feels that.
var haunted := false
var _near := 0.0
## The day and hour, in hours, at which somebody silenced it while something was out there.
var silenced_at := -INF
var _gone := 0.0
var _speaks_in := 0.0
var _news_next := false
## How often the voice has spoken from this one: the message has several parts.
var _spoke := 0


func _init() -> void:
	super()
	grab = Vector2(14, 12)


func prompt() -> String:
	return "Turn off the radio" if on else "Turn on the radio"


func seen_as() -> String:
	return "Its dial is red" if haunted else "Radio"


func use(game: Game) -> void:
	game.sounds.play("switch", game, global_position.x)
	_speaks_in = 1.5
	if haunted:
		silenced_at = _hours(game)
		game.say("Quiet. Now it can't warn me either.")
	haunted = false
	_switch(not on)
	if on:
		game.sounds.air(2.0, game.level.scene_file_path, game, global_position.x)


## It runs on batteries.
func work(game: Game, place: String, seconds: float) -> void:
	_near = feels(game, place)
	_gone = 0.0 if _near > 0.0 else _gone + seconds
	if on and _near > 0.0:
		_set_haunted(true)
	elif haunted and _gone > GOES_QUIET:
		_set_haunted(false)
	if on:
		_speaks_in -= seconds
		if _speaks_in <= 0.0 and game.level.scene_file_path == place and absf(game.survivor.world_x - global_position.x) < CLOSE:
			_speaks_in = REPEATS
			var line := Evacuation.says(game.clock.day, game.clock.hour, _spoke)
			_news_next = not _news_next
			if _news_next and game.blackout.on_air(): # by turns with the flights
				line = game.blackout.on_air()
			elif line:
				_spoke += 1
			if line:
				game.speech.say_from(game.sounds.interference.over_the_air(game, line), place, global_position.x, Speech.TALK, Speech.How.RADIO, "Radio")
				game.radio_sounds(global_position.x, Handsets.SOUNDS)
			else:
				game.sounds.air(2.0, place, game, global_position.x)
				game.say("Only static. Nobody sends any more.")


func _set_haunted(to: bool) -> void:
	haunted = to
	queue_redraw()


## 0 when nothing is near, up to 1 for a mimic at the door or already inside.
func feels(game: Game, place: String) -> float:
	var mimic := game.mimic
	if mimic.state == Mimic.State.AWAY:
		return 0.0
	if mimic.place == place:
		return 1.0
	var room: Array = Building.ROOMS.get(Building.short(place), [])
	if room == [] or Building.short(mimic.place) != room[1]:
		return 0.0
	return clampf(1.0 - (absf(mimic.x - float(room[2])) - 60.0) / (SENSES - 60.0), 0.0, 1.0)


static func _hours(game: Game) -> float:
	return game.clock.day * 24.0 + game.clock.hour


func was_silenced(game: Game) -> bool:
	return _hours(game) - silenced_at < REGRET


## The one that a sleeper in this place would hear, or null. It has to be on.
static func that_wakes(game: Game) -> Radio:
	for node in game.level.get_children():
		if node is Radio and node.on and not node.is_queued_for_deletion():
			return node
	return null


## Somebody turned one off here while it warned them, not long ago.
static func silenced_here(game: Game) -> bool:
	return game.level.get_children().any(func(node: Node) -> bool: return node is Radio and node.was_silenced(game))


## Something is out there right now.
func warn() -> void:
	_gone = 0.0
	_set_haunted(true)


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if on and not haunted and _near <= 0.0 and game and absf(game.survivor.world_x - global_position.x) < 200.0:
		game.needs.soothing = maxf(game.needs.soothing, SOOTHES)


func masks() -> float:
	return 0.18 if on and not haunted else 0.0


func _draw() -> void:
	if own_look:
		draw_rect(Rect2(-10, -6, 20, 12), Color("3a3f38"))
		draw_rect(Rect2(-10, -6, 20, 1), Color("545b50"))
		draw_rect(Rect2(-8, -3, 8, 7), Color("22261f"))
		draw_rect(Rect2(8, -14, 1, 8), Color("7d858d"))
	elif on:
		draw_rect(DIAL, Color("c8483a") if haunted else Color("e6b45c"))
		draw_rect(Rect2(DIAL.position + Vector2(5, 0), Vector2(1, 3)), Color("212429"))
	if own_look:
		draw_rect(Rect2(2, -3, 6, 3), (Color("a5503f") if haunted else Color("a58a4a")) if on else Color("22241f"))
