class_name IdentityCheck
extends RefCounted
## Who is this? By voice: the room and the name, compared with the list. Face to face and at the door they demand an ID,
## which has all that on it, with a picture. Then something that only a person answers like a person. `step` is what a
## Conversation asks for. One slip is forgiven, unless it sounds like the thing.

signal passed
signal failed
## No ID in the pockets: they wait for it, or hold whoever has none.
signal has_none

## Through an intercom, held up to the peephole of a closed door, or in front of each other.
enum Way {VOICE, DOOR, FACE}

var room := ""
var called := ""
var is_done := false
## Whoever has no ID is held for it, see Detention.
var holds := false
## The talk that can follow right away, once they know who it is.
var and_then: Dialogue
var _follows := false
## How many questions of the second kind have to go well.
var questions_left := 1
var _game: Game
## What is said before the first question, and after it went well.
var _first := ""
var _last := ""
var _stage := ""
var _options := []
var _slips := 0
var _asked := []
var _way := Way.FACE
## The survivor holds their ID up, and whether that is the military one.
var _shown := false
var is_military := false
var _asked_back := false

const CARD := "the card"
const NO_CARD := "no card"
const OTHER_CARD := "somebody else's card"


func _init(game: Game, first: String, last: String, way := Way.FACE) -> void:
	_game = game
	_first = first
	_last = last
	_way = way
	questions_left += mini(game.factions.false_voices, 1)
	if game.needs.levels.sanity < 0.25 or game.needs.drink.drunk() > 0.3: # sounds less like a person
		questions_left += 1


## One of the two with the survivor's own face on it.
static func has_card(game: Game) -> bool:
	return game.inventory.has("id_card") or game.inventory.has("military_id")


func step(which: int) -> Dictionary:
	if _follows:
		return and_then.step(which)
	if is_done and which >= 0: # known by now
		if which > 0:
			return {}
		_follows = true
		and_then.whom.memory.met = true
		var got := and_then.first()
		return got
	if which < 0:
		return _ask_room(_first + " ") if _way == Way.VOICE else _demand_card(_first + " ")
	var answer: Array = _options[which]
	match _stage:
		"id":
			if is_same(answer[1], CARD):
				return _look_at_card()
			if answer[1] in [NO_CARD, OTHER_CARD]:
				is_done = true
				has_none.emit()
				var not_mine := "That's not your face. " if answer[1] == OTHER_CARD else ""
				if holds:
					return _with({says = (not_mine if not_mine else "No ID. ") + "Then don't move. Hands where I can see them."})
				if not_mine:
					return _with({says = not_mine + "Go and get your own. We'll wait, but not for long."})
				return _with({says = "Go and get it. We can't clear you by face or voice. We'll wait, but not for long."})
			return _demand_card("Task Force Bataan, off the USS Bataan. Time is %s. Now you. " % VoiceCall.hour_words(_game.clock.hour))
		"room":
			if answer[1] == "":
				return _slip("I need a room number. ")
			room = answer[1]
			return _ask_name()
		"name":
			called = answer[1]
			if Manifest.fits(room, called):
				return _ask_question("%s, %s. That matches the list. " % [room, called])
			return _slip("That doesn't match the list. ")
	if answer[1] <= -2:
		return _fail()
	questions_left -= 1 if answer[1] > 0 else 0
	if questions_left <= 0:
		is_done = true
		passed.emit()
		var got := _with({says = _last})
		if and_then:
			_options = [["Can I ask you something?", 0], ["Thank you.", 0]]
			got.answers = ["Can I ask you something?", "Thank you."]
		return got
	return _ask_question("Next question. ") if _asked.size() < 3 else _fail()


func _with(got: Dictionary) -> Dictionary:
	if _way == Way.FACE and room:
		got.tablet = [room] if _stage == "name" else [room, Manifest.fits(room, called)]
	if _shown:
		got.card = "military" if is_military else "civil"
	return got


func _offer(options: Array) -> Array:
	options.shuffle()
	_options = options
	return options.map(func(one: Array) -> String: return one[0])


func _ask_room(before: String) -> Dictionary:
	_stage = "room"
	var others := Manifest.rooms().filter(func(one: String) -> bool: return one != Manifest.HOME)
	others.shuffle()
	# A flat that the survivor has been in comes to mind first.
	others.sort_custom(func(a: String, b: String) -> bool: return _was_in(a) and not _was_in(b))
	var options := [[Manifest.HOME + ".", Manifest.HOME], [others[0] + ".", others[0]], [others[1] + ".", others[1]], ["Room. This room.", ""]]
	return _with({says = before + "What room are you in?", answers = _offer(options)})


func _demand_card(before: String) -> Dictionary:
	_stage = "id"
	var options := []
	if has_card(_game):
		is_military = _game.inventory.has("military_id")
		options.append([("Here is my military ID. (Show it)" if is_military else "Here is my ID. (Show it)") if _way == Way.FACE else "Here. (Hold it up to the peephole)", CARD])
	elif holds:
		options.append(["I don't have one. I live in %s." % Manifest.HOME, NO_CARD])
	if not holds:
		options.append(["I don't have it on me.", NO_CARD])
	var other := _game.inventory.find("other_id")
	if other and not has_card(_game):
		options.append(["Here. (Show the ID of %s)" % other.room, OTHER_CARD])
	if not _asked_back:
		_asked_back = true
		options.append(["And who are you?", "who"])
	_options = options
	return _with({says = before + "Show me your ID.", answers = options.map(func(one: Array) -> String: return one[0])})


## It has the picture, the name and the room on it. What talks like a person is still left to find out, but only once.
func _look_at_card() -> Dictionary:
	_shown = true
	room = Manifest.HOME
	called = Manifest.ME
	questions_left = 1
	return _ask_question(("Hold it up next to your face. %s, %s. Photo matches. One question. " if _way == Way.FACE else "Hold it closer. %s, %s. ID checks out. One question. ") % [Careers.short_name(), room])


func _was_in(number: String) -> bool:
	for short: String in Building.ROOMS:
		if Building.ROOMS[short][0] == number:
			return _game.is_loaded(Building.place(short))
	return false


func _ask_name() -> Dictionary:
	_stage = "name"
	var names := [Manifest.ME]
	var here: Array = Manifest.RESIDENTS[room]
	if here and not here[0] in names:
		names.append(here[0])
	var others := []
	for one: Array in Manifest.RESIDENTS.values():
		others.append_array(one)
	others.shuffle()
	for one: String in others:
		if names.size() < 3 and not one in names and not one in here:
			names.append(one)
	var options := names.map(func(one: String) -> Array: return [Manifest.spoken(one), one])
	options.append(["I don't know.", ""])
	called = ""
	return _with({says = "%s. Copy. And your name?" % room, answers = _offer(options)})


## What only repeats or orders sounds like the thing. [words, how good that is]
static func questions(clock: DayClock) -> Array:
	var hour := (int(clock.hour) + 11) % 12 + 1
	return [
		{ask = "How many days since the outbreak?", answers = [["This is day %d." % clock.day, 2], ["This is day %d." % (clock.day + 3), -1], ["Today. It is today.", -2]]},
		{ask = "What time is it?", answers = [["About %d." % hour, 2], ["About %d." % ((hour + 4) % 12 + 1), -1], ["It is time. Come here.", -3]]},
		{ask = "Are you hurt?", answers = [["Nothing serious. Tired and hungry.", 2], ["I am a person.", -1], ["Hurt. Are you hurt?", -3]]},
		{ask = "What did you eat last?", answers = [["Cold beans, out of the can.", 2], ["I am not hungry any more.", -2], ["Why does that matter?", 1]]},
		{ask = "How many people are with you?", answers = [["Only me.", 2], ["All of us.", -3], ["Enough.", -1]]},
	]


func _ask_question(before: String) -> Dictionary:
	_stage = "question"
	var one: Dictionary = questions(_game.clock).filter(func(each: Dictionary) -> bool: return not each.ask in _asked).pick_random()
	_asked.append(one.ask)
	return _with({says = before + one.ask, answers = _offer(one.answers)})


func _slip(words: String) -> Dictionary:
	_slips += 1
	if _slips > 1:
		return _fail()
	var got := _ask_room(words + "Say again.")
	return got


func _fail() -> Dictionary:
	is_done = true
	failed.emit()
	return _with({says = "Negative. You failed the check. Stay where you are, do not come closer."})
