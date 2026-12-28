class_name BehaviorCard
extends RefCounted
## What Behavior says about somebody, for watching them, looked up a few times a second. And how lines are folded.

const EVERY := 0.25

var _told := {}
var _who: Object
var _at := -INF


## See Behavior.of.
func about(game: Game, who: Object) -> Dictionary:
	var now := Time.get_ticks_msec() / 1000.0
	if who != _who or now - _at > EVERY:
		_who = who
		_at = now
		_told = Behavior.of(game, who)
	return _told


static func width(words: String) -> float:
	return BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


static func fold(words: String, room: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in words.split(" "):
		var longer := word if line == "" else line + " " + word
		if line and width(longer) > room:
			lines.append(line)
			line = word
		else:
			line = longer
	lines.append(line)
	return lines
