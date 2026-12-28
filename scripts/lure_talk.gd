class_name LureTalk
extends RefCounted
## What converts and turned soldiers talk about to keep the survivor around, see Lure. They sound almost right. In each subject one thing
## cannot be true, for whoever looks at the watch, the floor signs or the list of residents, or listens: a wrong hour, a floor that is not
## there, a sister who becomes a brother. `_slip` marks those lines. Every question and every answer names what it is about, for whoever
## reads only that one.
##
## "That doesn't sound right." can be said to everybody, real people as well, in the same words, so that the question gives nothing away.

const DOUBT := "That doesn't sound right."
const DOUBTS := {"time": "The time you said.", "place": "The place you're talking about.", "who": "Who you say you are.", "story": "The story you're telling."}
## What a real person says to that.
const HONEST := {
	"time": ["What about it? Look at your own watch.", "I said nothing about the time. Are you all right?"],
	"place": ["I know where I am, thanks.", "What's wrong with it? I've been there."],
	"who": ["Who else would I be?", "I am who I say I am. Who are you?"],
	"story": ["I know what I saw.", "Believe it or don't. That's how it was."],
}
## What it says when it is something else that was wrong. It takes that as badly as a person.
const DENIES := {
	"time": ["The time? The time is fine.", "I don't have a watch. Nobody does."],
	"place": ["No. That is where it is.", "I was there. I know the place."],
	"who": ["You know who I am.", "Who else would I be?"],
	"story": ["That is what happened.", "Why would I make that up?"],
}
## About the blood on somebody. It has to be possible that it is their own.
const BLOOD := "Whose blood is that?"
const MINE := ["Mine. Most of it. It looks worse than it is.", "My own. I'm still standing."]
const NOT_ITS := ["Somebody was hurt. I tried to help, but I was too late.", "It's mine. I cut myself, but it doesn't hurt at all.", "Is it still there? I thought I had washed it off."]

const OUT := ["You listen very closely. Most people don't.", "You're right, that was wrong. I'll say it better next time.", "Oh. What should I have said?"]

const HOLDS := ["Don't go yet.", "Wait. One more thing.", "Stay a minute. It's better with two.", "It's quiet now. We can stay here.", "You don't want to be alone out there."]
const HOLDS_SOLDIER := ["Stay close to me.", "Hold here. We're not moving yet.", "Nobody walks alone.", "Wait. Backup is on the way.", "Stay where I can see you."]
const LOST := ["Hey. Where are you going?", "Wait for me.", "Hello? I'm coming with you."]
const LOST_SOLDIER := ["Hey. Come back here.", "Wait. You need an escort.", "Hold up. I'm coming with you."]
const LEAVES := "I have to go."
## To somebody who asks for help. It leads to the same as leaving.
const REFUSES := "No. I can't help you."
const PLEAS := ["sister", "officer"]
## While it leads the way: what it says, and what it says when the survivor still comes along. By what it told them before.
const LEADING := {
	"sister": ["I think my sister went this way. Are you still coming with me?", "Thank you. It's just a little further."],
	"officer": ["The dead man isn't far from here now. Are you still coming with me?", "Good. It's just a little further."],
	"food": ["The food isn't far from here now. Are you still coming with me?", "Good. It's just a little further."],
}
const NOT_YET := ["Please don't go yet. Somebody is on the way to help us.", "Don't go that way. I heard the monster there. Stay here with me.", "Please stay one more minute. I haven't talked to anybody in days."]
const NOT_YET_SOLDIER := ["Negative. You stay with me until my team is here.", "You don't go alone. Wait one minute, then I'll walk with you.", "Wait. My team is almost here."]


static func holds(one: Convert) -> Array:
	return HOLDS_SOLDIER if one is TurnedSoldier else HOLDS


static func lost(one: Convert) -> Array:
	return LOST_SOLDIER if one is TurnedSoldier else LOST


## What it can talk about right now.
static func subjects(one: Convert) -> Array:
	var is_cop := one._game.alife.holding.wears_badge()
	if one is TurnedSoldier:
		return (["officer"] if is_cop else ["cuffs"]) + ["hurt", "leaves", "hour"]
	return (["officer"] if is_cop else ["help"]) + ["food", "alone", "sister", "soldiers"]


## Everything that is wrong, next to what is right. The floors end at 27, and the soldiers came by helicopter.
static func words(one: Convert) -> Dictionary:
	var game := one._game
	var hour: float = game.clock.hour
	var is_early := hour < 12.0
	return {greets = "Good evening" if is_early else "Good morning", wrong_part = "tonight" if is_early else "this morning", wrong_hour = VoiceCall.hour_words(fposmod(hour + 7.0, 24.0)),
		no_floor = "31", ship = "USS Boston"}


static func tree(one: Convert, what: String) -> Dictionary:
	var is_soldier := one is TurnedSoldier
	one.memory.story = what
	if what in ["help", "cuffs"]:
		if is_soldier:
			one.lure.slips.who = true # the branch
		return _first(TurnedTalk.FACE if is_soldier else ConvertTalk.FACE)
	var asks := _subject(one, what)
	var held := [false]
	asks.answers = asks.answers + [{say = REFUSES if what in PLEAS else LEAVES, do = func() -> Variant:
		if held[0]:
			var to := one.is_refused()
			return to if to else "no"
		held[0] = true
		return {says = NOT_YET_SOLDIER if is_soldier else NOT_YET}}]
	return _first({start = "asks", nodes = {
		"asks": asks,
		"come": ConvertTalk.FACE.nodes.come,
		"opens": {says = "...", ends = true},
		"no": {says = "I'm staying right behind you, then." if is_soldier else "Then I'll walk with you for a while.", ends = true}}})


## All that it can be answered stands first, and the yes with it, see Topic.
static func _first(all: Dictionary) -> Dictionary:
	return all.merged({nodes = all.nodes.merged({asks = all.nodes.asks.merged({answers = Topic.to_that(all.nodes.asks.answers)}, true)}, true)}, true)


static func leads(one: Convert) -> Dictionary:
	var words_: Array = LEADING.get(one.memory.get("story", ""), [])
	if words_.is_empty():
		return ConvertTalk.LEADS
	var nodes: Dictionary = ConvertTalk.LEADS.nodes
	return {start = "asks", nodes = nodes.merged({asks = nodes.asks.merged({says = words_[0]}, true), come = nodes.come.merged({says = words_[1]}, true)}, true)}


## The yes to somebody who only wants the survivor to stay.
static func _stays(words_: String, police: String, says: String) -> Dictionary:
	return {say = words_, police = police, do = func() -> Dictionary: return {says = says, ends = true, answers = []}}


## An answer, and what it says to that. `slip` is what is wrong with it.
static func _to(one: Convert, words_: String, says: Variant, slip := "") -> Dictionary:
	return {say = words_, once = Dialogue.NOW, do = func() -> Dictionary:
		if slip:
			one.lure.slips[slip] = true
		return {says = says}}


static func _slip(one: Convert, kind: String, says: Variant) -> Variant:
	one.lure.slips[kind] = true
	return says


static func _subject(one: Convert, what: String) -> Dictionary:
	if one is TurnedSoldier:
		match what:
			"officer":
				return {says = ["Officer, I need a second gun to hold this hall. Stay here with me until my team is back.", "You're NYPD? Good. Help me guard this hall until my team is back."], answers = [
					_to(one, "Who sent you to this floor?", "Your police captain sent me. He's downstairs with twenty officers, and all of them are alive.", "story"),
					_to(one, "Where is your team?", "My team is right behind me. They'll be here in two minutes, so don't leave this hall."),
					_to(one, "Why do we have to guard this hall?", "My team needs a safe way through. I'll tell you when they're here."),
					_stays("Yes, I'll guard this hall with you.", "Copy. I'll hold this hall with you.", "Good. Stay close to me and watch that end of the hall.")]}
			"hurt":
				return {says = ["Stop there. I have to check if the monster hurt you. Come closer.", "Wait. Did the monster touch you? Come here, I have to check you for wounds."], answers = [
					_to(one, "The monster didn't hurt me.", "Good, then you're healthy. Stay here with me until the helicopter comes."),
					_to(one, "How many soldiers are you?", "Twelve soldiers landed on the roof, and all twelve are still alive.", "story"),
					_to(one, "Don't you have to test my blood?", "I don't need a blood test. I can smell that you're healthy."),
					_stays("All right. Check me for wounds.", "Go ahead, check me. Make it quick.", "Good. Hold still. You look healthy. Stay close to me.")]}
			"leaves":
				return {says = ["You're on the list of people we take out. Wait here with me until {other} comes.", "I'm here to take you out of the building. We only have to wait here for {other}."], answers = [
					_to(one, "How do you get me out of the building?", "We take you out by boat. The boat is tied up at the front door.", "place"),
					_to(one, "Which ship are you from?", "I'm from the {ship}. That ship is waiting for us in the harbor.", "place"),
					_to(one, "Why don't we leave right now?", "We only leave together with {other}. I'm not allowed to take you out alone."),
					_stays("Yes, I'll wait here with you.", "Understood. I'll wait here with you.", "Good. Stay close to me. It won't be long.")]}
		return {says = _slip(one, "time", ["It's {wrong_hour} now. The helicopter leaves in ten minutes, so wait here with me.", "It's {wrong_hour}, so we're on time for the helicopter. Wait here with me for my team."]), answers = [
			_to(one, "Where does the helicopter take me?", "The helicopter takes you to our ship. You'll be safe there."),
			_to(one, "Is the monster close to us?", "No, the monster is far away from here. I always know where it is."),
			_to(one, "Where is {other}?", "{other} is on the way to us. We wait here until then."),
			_stays("Yes, I'll wait here with you.", "Understood. I'll wait here with you.", "Good. Stay close to me. It won't be long.")]}
	match what:
		"officer":
			return {says = ["Officer, there's a dead man in front of my door. Can you come and look at him?", "You're a police officer? Please help me. There's a dead man in front of my door."], answers = [
				_to(one, "Who is the dead man?", "The dead man is my neighbor. He told me his name just before I came to get you.", "story"),
				_to(one, "Where is the dead man?", "He's lying in front of my door, at apartment {wrong}.", "place"),
				{say = "Yes, I'll come and look at him.", police = "Yes. Take me to him, and walk in front.", to = "come", do = "goes_along"}]}
		"food":
			return {says = ["Are you hungry? I have more food at home than I can eat. You can have some.", "You look hungry. I have enough food at home for both of us."], answers = [
				_to(one, "What kind of food do you have?", "I have fresh bread. I bought it {wrong_part} in the bakery downstairs.", "story"),
				_to(one, "Which apartment is the food in?", "The food is in apartment {wrong}. I live there, and I never lock the door.", "place"),
				_to(one, "Why would you give me your food?", "I don't get hungry any more, so you can have my food."),
				{say = "Yes, show me the food.", police = "Yes. Show me where that food is.", to = "come", do = "goes_along"}]}
		"alone":
			return {says = _slip(one, "time", ["{greets}. I didn't think I'd meet anybody in this hall. Are you here alone?", "{greets}. It's dangerous to walk around alone. Is anybody with you?"]), answers = [
				_to(one, "Yes, I'm alone.", "I'm alone, too. We should stay here together. It's safer with two people."),
				_to(one, "No, my friends are right behind me.", "I don't hear your friends. I only hear your heart. Let's wait here for them."),
				_to(one, "Who are you?", "I'm {name}, your neighbor. We talked in the elevator once. Don't you remember me?")]}
		"sister":
			return {says = ["I'm looking for my sister. She has long red hair. Did you see her on this floor?", "My sister is missing. She's tall and has red hair. Did you see her?"], answers = [
				_to(one, "What's your sister's name?", "My sister's name is Daniel. He always answers when I call him.", "story"),
				_to(one, "When did you last see your sister?", "I saw my sister a minute ago, right here. Can you wait here with me until she comes back?"),
				{say = "Yes, I'll help you look for her.", police = "Yes, I'll help you search for her. Lead the way.", to = "come", do = "goes_along"},
				_to(one, "I haven't seen your sister.", "Then help me wait for my sister. She has to come back through this hall.")]}
	return {says = _slip(one, "place", ["The soldiers fly people out of the building. Their camp is on floor {no_floor}. I'm waiting here for them.", "Soldiers are here to rescue us. They have a camp on floor {no_floor}. They told me to wait for them here."]), answers = [
		_to(one, "How many seats does the helicopter have?", "The soldiers said the helicopter has room for everybody in the building."),
		_to(one, "Why wait here for the soldiers?", "The soldiers come through this hall on their way to the roof. They'll take both of us along."),
		_stays("Yes, I'll wait here with you.", "All right. I'll wait here with you.", "Good. It's safer with two people."),
		_to(one, "I'll go and look for the soldiers.", "Don't go, or you'll miss the soldiers. It's better if we wait for them here together.")]}


## Puts the doubt into the conversation with anybody, behind everything that can be asked.
static func doubts(one: Person, of_tree: Dictionary) -> Dictionary:
	if of_tree.is_empty() or one is Civilian and one.lies_to_me():
		return of_tree
	var ways: Array = [of_tree.start] if of_tree.start is String else of_tree.start.map(func(way: Array) -> String: return way[1])
	var nodes: Dictionary = of_tree.nodes.duplicate()
	var asked := [false]
	for hub: String in ways:
		var node: Dictionary = nodes[hub]
		if node.get("ends", false) or node.get("answers", []).size() < 3 or not hub in ["asks", "hello", "again", "first"]:
			continue
		node = node.duplicate()
		node.answers = node.answers.duplicate()
		node.answers.insert(node.answers.size() - 1, {say = DOUBT, topic = "Ask", "if" = func() -> bool: return not asked[0], do = func() -> Dictionary:
			asked[0] = true
			return {says = "What doesn't sound right?", answers = Lure.KINDS.map(func(kind: String) -> Dictionary: return {say = DOUBTS[kind], do = _is_doubted.bind(one, kind, hub)})}})
		if one.get("stains"):
			node.answers.insert(node.answers.size() - 1, {say = BLOOD, topic = "Ask", once = Dialogue.NOW, to = hub + "_blood"})
			nodes[hub + "_blood"] = {says = (NOT_ITS if one is Convert else MINE).pick_random(), answers_of = hub}
		nodes[hub] = node
	return of_tree.merged({nodes = nodes}, true)


static func _is_doubted(one: Person, kind: String, hub: String) -> Dictionary:
	if one is Convert:
		if one.lure.is_doubted(kind):
			return {says = OUT, ends = true}
		return {says = DENIES[kind], answers_of = hub}
	return {says = HONEST[kind], answers_of = hub}
