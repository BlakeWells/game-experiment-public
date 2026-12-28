class_name BoardTalk
extends RefCounted
## All words of the message board. {where} and {when} are where and when it happened, {who} whom it is about, {room} and
## {floor} where the writer lives. Write like people who type fast and are afraid: short, and nothing that they cannot know.

const TITLES := {
	"it": "It was {where}", "death": "Somebody died {where}", "face": "{Who} is not human", "shots": "Shots, floor {number}", "body": "A body {where}", "drips": "Blood from the ceiling {where}",
	"tracks": "Tracks {where}", "soldiers": "Soldiers, floor {number}", "alive": "{Who} is alive", "door": "Broken door {where}", "hello": "Is anybody there?", "hive": "It sleeps on floor {number}", "water": "The water is gone",
	"way:police": "Police in the building", "way:evacuation": "They fly people out", "way:flare": "How to call the helicopter", "way:flares_on_roof": "Where a flare is", "way:flare_left": "A flare is hidden here",
}
const TEXTS := {
	"it": ["I saw it {where}, {when}. Don't go there.", "That thing was {where}, {when}. I got away. Keep your doors shut.", "I looked right at it {where}, {when}. I can't stop shaking."],
	"hive": ["I found out where that thing sleeps. It sleeps on floor {number}, {nest}. Stay off that floor.", "It sleeps on floor {number}, {nest}. Clothes and hair, all pressed flat. Don't go there.", "It sleeps on floor {number}, {nest}. I was there {when}. Tell everybody."],
	"death": ["{Who} is dead. It happened {where}, {when}. I saw it. I couldn't do anything.", "I saw {who} die {where}, {when}. Please stay inside."],
	"face": ["If {who} knocks, don't open. That's not a person any more. I saw what's under the face.", "I saw the face of {who} come open. Don't talk to them. Don't let them in."],
	"shots": ["Somebody is shooting around floor {number}. I heard it {when}.", "Gunshots, {when}. Floor {number}, I think. Did anybody else hear that?"],
	"body": ["There's a body {where}. I didn't get close.", "Somebody is lying dead {where}. I don't know since when."],
	"drips": ["Blood comes through the ceiling {where}. Somebody lies dead right above it. I'm not going up there.", "It drips from the ceiling {where}. It's not water."],
	"tracks": ["Something wet {where}. No shoes leave that.", "It has been {where}. It left tracks. Keep away from there."],
	"soldiers": ["Soldiers {where}, {when}. Real ones, with guns.", "I saw soldiers {where}, {when}. Have your ID ready."],
	"alive": ["I saw {who} {where}, {when}. Alive. We aren't the only ones.", "{Who} is still walking around. I saw them {where}, {when}."],
	"door": ["Somebody broke in a door {where}. Or something did.", "There's a broken door {where}. Be careful there."],
	"water": ["That explosion was in our street. Now the tap runs brown, and only a little. Fill everything you have.", "No pressure since the explosion. What comes out is brown. I think it's only what was left in the pipes."],
	"way:police": ["There are police in the building. They have a checkpoint on floor 20 and take people in.", "NYPD, floor 20. They hold the floor. I'm not making this up."],
	"way:evacuation": ["The Navy takes people out by helicopter. From the roof. You need an ID.", "They fly people out from the roof. Find your ID now, not when you stand in front of them."],
	"way:flare": ["A signal flare brings the helicopter. Has anybody seen one?", "Light a flare where they can see it, and they come. Does anybody have one?"],
	"way:flares_on_roof": ["There is one flare left. Red locker, on the roof. Whoever has a card for the door up there: we need you."],
	"way:flare_left": ["Somebody hid a signal flare in this building, below 25. I read a note about it.", "There is a hidden flare. People wrote down where. Read what lies around."],
	"hello": ["The wifi works again. Is anybody reading this?", "Hello? I'm still here. Who else is?", "If you can read this, write something. Anything."],
}
## In place of "face" for somebody whose name they do not know.
const STRANGER := ["One of the people walking around on floor {number} is not a person. I saw the face come open.", "If a stranger knocks, don't open. I saw what's under the face of one, {where}."]
const LESSONS := {
	"light": "Light hurts it. I've seen it. Leave your lamps on.", "holes": "It comes through vents and ceilings. A locked door is not enough.", "noise": "It comes to noise. Whisper. Take your shoes off.",
	"alone": "It takes people who are alone. Don't walk around by yourself.", "guns": "It can be hurt. Enough bullets and it runs.", "faces": "Not everybody out there is a person. Some only look like one.",
	"fed": "After it has eaten it's calm. Then it lets people be.", "turns": "The dead get up. That thing does something to them. Stay away from bodies.", "screech": "That screech is it. It does that when it has seen somebody.",
	"sleeps": "It sleeps. Same hours every day, I think.", "calls": "Don't pick up the intercom. It calls, and then it knows where you are.",
	"sun": "Sunlight hurts it more than any lamp. Open your blinds by day. I have watched it.", "uv": "UV light keeps it away. I saw it turn around at a violet lamp more than once. If you have one, use it.",
	"cocoons": "If you see a cocoon on the ceiling, don't shoot at it. The Mimic comes when somebody hurts one.",
}
const CONFIRMS := {
	"hive": ["I saw that nest too, {when}.", "It's true. I was there. Never again."], "it": ["I saw it there too, {when}.", "Same here. {When}. It's real."], "death": ["I was there too. I saw it.", "I saw it as well. I'm sorry."],
	"face": ["It's true. I saw that face too."], "shots": ["I heard that too.", "Heard it too. {When}."], "water": ["Same on my floor.", "Brown here too."], "alive": ["I saw them too, {where}, {when}."], "soldiers": ["Saw them too, {when}."],
	"": ["I saw that too.", "Yes. Saw it as well."],
}
const ANSWERS := {
	"hive": ["Then I don't go to that floor any more.", "Thank you. I would have walked right in.", "How do you know? Were you inside?"],
	"it": ["Thank you. I'm staying in.", "Did it see you?", "That's too close. Thank you for writing.", "Are you all right?"],
	"death": ["Oh no.", "I'm so sorry.", "I don't want to be next."],
	"face": ["Then I open for nobody.", "How did you find out?", "Thank you. I would have opened."],
	"shots": ["Then somebody still has a gun.", "As long as they shoot at that thing."],
	"soldiers": ["Do they take people with them?", "About time.", "Are they friendly?"],
	"tracks": ["How fresh?", "Thank you. Then I don't go there today."],
	"alive": ["Good. That's one more.", "I hope they are all right."],
	"drips": ["Who lives above that?", "Somebody should go up and look. Not me."],
	"body": ["Do you know who it was?", "Leave it there. Don't touch it."],
	"water": ["How much is left in the pipes?", "I still have two bottles. That's all.", "Then we need to share."],
	"hello": ["I'm here. Floor {floor}.", "Still alive. Floor {floor}. Good to read you.", "Yes. I thought I was the only one."],
	"way": ["Is that true?", "Who goes with me?", "How do I get there from floor {floor}?", "Thank you. That changes everything."],
	"learned": ["Good to know. Thank you.", "I'll remember that.", "Are you sure?"],
	"": ["Thank you. I'll be careful.", "Then I go the other way round."],
}
const KNEW := ["That's true. I found that out too.", "Same here. It's true."]
## For whoever knows more about it than the message says: where they noticed it themselves.
const ALSO := {"saw": ["I saw it {where}, {when}."], "heard": ["I heard it {where}, {when}."], "found": ["I found tracks of it {where}, {when}."]}
const SOMEBODY := "somebody"
## Above this somebody is too careful to write down where they live.
const TELLS_ROOM := 0.45


static func room_of(one: Civilian) -> String:
	var home := one.living().band.home if one.living() else ""
	return Building.ROOMS[home][0] if home and one.data.careful < TELLS_ROOM else ""


## [title, text]
static func message(board: Board, one: Civilian, it: Dictionary) -> Array:
	var about := _about(board, it, one)
	if it.what.begins_with("learned:"):
		var lesson: String = it.what.trim_prefix("learned:")
		return [FindingsTalk.TITLES[lesson], LESSONS[lesson]]
	if it.what == "death" and it.get("death", {}):
		return [(TITLES.death as String).format(about), DeathTalk.tells(board._game, one, it.death, true, false)]
	var texts: Array = STRANGER if it.what == "face" and about.who == SOMEBODY else TEXTS[it.what]
	return [(TITLES[it.what] as String).format(about), (texts.pick_random() as String).format(about)]


static func confirms(board: Board, it: Dictionary) -> String:
	return (CONFIRMS.get(it.what, CONFIRMS[""]).pick_random() as String).format(_about(board, it))


## `mine` is what they last noticed of the monster themselves, or {}, and `knew` the lessons they knew before they read it.
static func answers(board: Board, one: Civilian, post: Dictionary, mine: Dictionary, knew: Array) -> String:
	var kind: String = post.what.get_slice(":", 0)
	if kind == "it" and ALSO.has(mine.get("how", "")):
		return (ALSO[mine.how].pick_random() as String).format(_about(board, {what = "it", who = "", place = mine.place, at = mine.at}))
	if kind == "learned" and post.what.trim_prefix("learned:") in knew:
		return KNEW.pick_random()
	return (ANSWERS.get(kind, ANSWERS[""]).pick_random() as String).format({floor = board._game.building.floor_of(one.living().home_path() if one.living().band.home else one.place)})


static func _about(board: Board, it: Dictionary, one: Civilian = null) -> Dictionary:
	var who := name_of(board._game, it.get("who", ""), one)
	var time := when(board, it.at)
	return {where = where(board._game, it.place), nest = HiveNews.room_words(it.place), when = time, When = _big(time), who = who, Who = _big(who), number = board._game.building.floor_of(it.place)}


static func _big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## A face they know by name, or only somebody. Neighbours of one floor know each other.
static func name_of(game: Game, id: String, one: Civilian = null) -> String:
	if id == "player":
		return "the one from " + Manifest.HOME
	var who := game.alife.who_is(id) as Person if id else null
	if who == null:
		who = game.alife.person(id)
	if who == null or one == null:
		return SOMEBODY
	if who is Convert or one.mind.opinions.has_any(id) or who is Civilian and who.data.get("room", "").left(2) == one.data.get("room", "-").left(2):
		return who.called
	return SOMEBODY


## "in 2404", "on floor 24, north hall"
static func where(game: Game, place: String) -> String:
	var room := Building.home_of(Building.short(place))
	if Building.is_apartment(room):
		return "in " + Building.ROOMS[room][0]
	if game.building.is_hall(place) and game.is_loaded(place):
		return "on " + game.left_notes.hall_words(place)
	return "on floor %d" % game.building.floor_of(place)


static func clock(at: float) -> String:
	return "%02d:%02d" % [int(fposmod(at, 24.0)), int(fposmod(at, 1.0) * 60.0)]


## When something happened, as somebody writes it who writes now.
static func when(board: Board, at: float) -> String:
	if board.now() - at < 0.2:
		return "just now"
	var days := int(board.now() / 24.0) - int(at / 24.0)
	if days > 1:
		return "on day %d" % int(at / 24.0)
	return ("yesterday " if days == 1 else "") + "at " + clock(at)


## Beside a message: the hour for today, or the day.
static func stamp(at: float, today: int) -> String:
	return clock(at) if int(at / 24.0) == today else "Day %d" % int(at / 24.0)
