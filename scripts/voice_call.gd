class_name VoiceCall
extends RefCounted
## A voice in an intercom, for as long as it calls. `answer` is called when the survivor presses the button.

## Of the army, or of something that only sounds like it: then the small light is red, as whenever it is in there.
var is_false := false
var answer: Callable


func _init(false_one: bool, on_answer: Callable) -> void:
	is_false = false_one
	answer = on_answer


## The intercom that can speak in the place where the survivor is, or null.
static func near(game: Game) -> Intercom:
	for node in game.level.get_children():
		if node is Intercom and node.can_speak(game) and node.name != "DoorIntercom":
			return node
	return null


## "0900", the way soldiers say it. They are never wrong about it.
static func hour_words(hour: float) -> String:
	return "%02d00" % (int(hour) % 24)
