class_name LeftNotes
extends RefCounted
## Notes that people leave while the game runs (`game.left_notes`): where they have gone, for somebody who will look for them.
## They hang where they were put, a save keeps them, and reading one puts it into the phone like every other.
##
## `leave` hangs one up. For a flat take `beside_door`, for a hall any spot in it. `signed` puts the day and the hour above the
## words and the name below them, `room_words` and `hall_words` say exactly where. Who leaves one for the player is up to
## whoever calls this: `knows_player` is the rule for everybody.

## How high they hang, and how far left of the middle of a door: lock and number are on the right.
const HIGH := 192.0
const BESIDE := 48.0

## [{by, place, x, title, text, tells, leads_to}]
var all: Array = []
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Somebody who has spoken with the player and thinks well of them.
static func knows_player(one: Person) -> bool:
	return one.memory.get("met", false) and one.mind.opinions.of("player") > 0.0


## `by` is the id of whoever leaves it. An older one of theirs in the same spot comes down.
## `tells` is what others learn from it and `leads_to` the room it names, see Note.
func leave(by: String, place: String, x: float, title: String, text: String, tells: Array = [], leads_to := "") -> void:
	for i in range(all.size() - 1, -1, -1):
		if all[i].by == by and all[i].place == place and absf(all[i].x - x) < 30.0:
			_take_down(all[i])
			all.remove_at(i)
	while all.any(func(one: Dictionary) -> bool: return one.place == place and absf(one.x - x) < 9.0): # beside somebody else's
		x -= 12.0
	put({by = by, place = place, x = x, title = title, text = text, tells = tells.duplicate(), leads_to = leads_to})
	_game.sounds.play_from(place, "paper", _game, x, 0.3)


## Without a sound, for one that hangs there already when the game begins.
func put(one: Dictionary) -> void:
	all.append(one)
	if _game.is_loaded(one.place):
		_hang(_game.place_called(one.place), one)


## Those that somebody hung up in a place come down.
func take_down(by: String, place: String) -> void:
	for one: Dictionary in all.filter(func(it: Dictionary) -> bool: return it.by == by and it.place == place):
		_take_down(one)
		all.erase(one)


## The hall and the spot in it beside the front door of a flat.
static func beside_door(room: String) -> Array:
	return [Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2] - BESIDE]


func signed(words: String, called: String) -> String:
	return "Day %d, %02d:%02d\n\n%s\n\n%s" % [_game.clock.day, int(_game.clock.hour), int(fmod(_game.clock.hour, 1.0) * 60.0), words, called]


## "2404, floor 24, north hall"
func room_words(room: String) -> String:
	return "%s, %s" % [Building.ROOMS[room][0], hall_words(Building.place(Building.ROOMS[room][1]))]


## "floor 24, north hall"
func hall_words(hall: String) -> String:
	return "floor %d, %s" % [_game.building.floor_of(hall), _game.place_called(hall).place_name.to_lower()]


## Call for a place that was just made, after a save has filled it in.
func fit_out(level: Level, place: String) -> void:
	for one: Dictionary in all:
		if one.place == place:
			_hang(level, one)


func _hang(level: Level, one: Dictionary) -> void:
	var note := Note.new()
	note.kind = Note.Kind.LETTER
	note.title = one.title
	note.text = one.text
	note.tells = PackedStringArray(one.get("tells", []))
	note.leads_to = one.get("leads_to", "")
	note.position = Vector2(one.x, HIGH)
	note.set_meta("left", one)
	level.add_child(note)


func _take_down(one: Dictionary) -> void:
	if _game.is_loaded(one.place):
		for node in _game.place_called(one.place).get_children():
			if node is Note and node.has_meta("left") and is_same(node.get_meta("left"), one):
				node.free()
				return


func to_save() -> Array:
	return all.duplicate(true)


## The places that were visited are there already by then.
func from_save(kept: Array) -> void:
	for one: Dictionary in all:
		_take_down(one)
	all = kept.duplicate(true)
	for one: Dictionary in all:
		if _game.is_loaded(one.place):
			_hang(_game.place_called(one.place), one)
