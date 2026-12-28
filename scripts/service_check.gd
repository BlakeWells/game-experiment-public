class_name ServiceCheck
extends RefCounted
## Somebody on the intercom who says that they are military, or fly for them. They read the number off their military ID,
## and it has to be the right one: the ship has it on file. Without the card in the pockets there is nothing to read. `step`
## is what a Conversation asks for. Then the soldiers rush to that room, see Callers.

const WRONG := 2

var is_on := false
var _room := ""
var _slips := 0
var _options := []
var _is_over := false
var _game: Game


func _init(game: Game, room: String) -> void:
	_game = game
	_room = room


static func first_words() -> String:
	return "I fly for you. I have a military ID." if Careers.can_fly() else "I'm Army. I have my military ID."


func step(which: int) -> Dictionary:
	if which < 0:
		is_on = true
		return _asks("Copy. ")
	if _is_over:
		return {}
	match _options[which][1]:
		"right":
			_is_over = true
			_game.squad.callers.rushes_to(_room)
			return {says = "Stand by. %s, %s. The ship confirms you. Stay in %s with the door locked. We're coming to get you out, right now. Keep that ID in your hand." % [Careers.short_name(), Careers.service_words(), RoomCalls.number_of(_room)]}
		"none":
			_is_over = true
			return {says = "Then find it and call again. Without it you wait like everybody else."}
	_slips += 1
	if _slips >= WRONG:
		_is_over = true
		_game.squad.distrusts_until = _game.traces.now() + 0.5
		return {says = "That's not a number we have either. This channel is closed for now."}
	return _asks("Negative. Nobody has that number. Once more. ")


func _asks(before: String) -> Dictionary:
	_options = []
	if _game.inventory.has("military_id"):
		var right := Careers.service_number()
		_options.append([_spoken(right), "right"])
		while _options.size() < 3: # two digits read wrong
			var other := right
			for i in 2:
				var at := randi_range(1, right.length() - 1)
				other[at] = str((other[at].to_int() + randi_range(1, 8)) % 10)
			if other != right and _options.all(func(one: Array) -> bool: return one[0] != _spoken(other)):
				_options.append([_spoken(other), "wrong"])
		_options.shuffle()
	_options.append(["I don't have it on me.", "none"])
	return {says = before + "Read me the ten digits on your military ID.", answers = _options.map(func(one: Array) -> String: return one[0])}


static func _spoken(number: String) -> String:
	return "%s %s %s." % [number.left(3), number.substr(3, 3), number.right(4)]
