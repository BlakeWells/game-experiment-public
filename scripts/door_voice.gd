class_name DoorVoice
extends Interactable
## Somebody who has knocked and waits outside the front door for an answer. It is gone when they are.

var call: VoiceCall
var _left := 0.0
var _game: Game


## At the front door of the apartment that is shown, or null when there is none.
static func at_door(game: Game, new_call: VoiceCall, seconds: float) -> DoorVoice:
	var room := Building.short(game.level.scene_file_path)
	if not Building.ROOMS.has(room):
		return null
	var it := DoorVoice.new()
	it.call = new_call
	it._left = seconds
	it._game = game
	it.position = Vector2(Building.ROOMS[room][3], 220.0)
	it.reach = 70.0
	it.grab = Vector2(30, 74)
	it.label_at = Vector2(0, -96)
	it.mark_at = Vector2(0, -40)
	game.level.add_child(it)
	return it


func prompt() -> String:
	return "Answer through the door"


func seen_as() -> String:
	return "Somebody at the door"


## Before the door itself, which opens it, also for somebody who stands exactly in front of it.
func distance_from(x: float) -> float:
	return super(x) * 0.4 - 10.0


func use(_for_game: Game) -> void:
	call.answer.call(self)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and Conversation.current(_game) == null:
		queue_free()


func _exit_tree() -> void:
	queue_free()


## Words from the other side of the front door of a room, by whoever is out there. It is only a voice: no name, no face.
static func speak(game: Game, room: String, line: String, loud := Speech.SHOUT) -> void:
	var one: Array = Building.ROOMS[room]
	game.speech.say_from(line, Building.place(one[1]), one[2], loud, Speech.How.DOOR)


## When each knock begins in the recordings, in seconds, as source_art/knocks/cut.py prints it.
const BEGINS := {
	"knock_wood": [0.001, 0.375, 0.689, 1.014, 1.323, 1.632], "knock_fast": [0.001, 0.206, 0.405, 0.595, 0.779, 0.989, 1.183],
	"knock_metal": [0.001, 0.325, 0.57, 0.894, 1.213], "knock_fast_metal": [0.001, 0.206, 0.405, 0.595, 0.779, 0.989, 1.183],
}


## The sound of knuckles: wood or metal, and calm or in a panic. Metal always sounds like metal, whoever knocks.
static func sound_of(metal: bool, panicked: bool) -> String:
	return ("knock_fast_metal" if metal else "knock_fast") if panicked else ("knock_metal" if metal else "knock_wood")


## Where in the recording to begin so that only the last `times` of its knocks are heard, with all that rings after them.
static func begins(what: String, times: int) -> float:
	var all: Array = BEGINS[what]
	return all[clampi(all.size() - times, 0, all.size() - 1)]


## Seconds from the first knock to the last one.
static func lasts(what: String, times: int) -> float:
	return BEGINS[what][-1] - begins(what, times)


## The survivor only hears knocks at the door of where they are, all storeys of it, and in a hall those in that same hall
## (the designer's rule). How far others hear one is `Alife.noise`, and has nothing to do with this.
static func is_heard(game: Game, room: String) -> bool:
	var here := Building.short(game.level.scene_file_path)
	return here == Building.ROOMS[room][1] or Building.home_of(here) == room


## Knuckles on the front door of a room, heard from both sides of it and from the door itself. In a panic it is always the
## whole recording. Returns the seconds until the last knock.
static func knock(game: Game, room: String, loud: float, times := 3, panicked := false) -> float:
	var one: Array = Building.ROOMS[room]
	var hall := Building.place(one[1])
	var what := sound_of(Building.is_metal(room), panicked)
	if panicked:
		times = BEGINS[what].size()
	if not is_heard(game, room):
		return lasts(what, times)
	var inside := game.level.scene_file_path == Building.place(room)
	game.sounds.play_from(hall, what, game, one[2], loud, begins(what, times), inside)
	game.hint_from(hall, one[2], loud)
	if inside:
		game.show_sound(Vector2(one[3], 220.0), loud)
	return lasts(what, times)
