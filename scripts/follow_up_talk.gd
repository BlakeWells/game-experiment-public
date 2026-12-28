class_name FollowUpTalk
extends RefCounted
## The words for FollowUp: the survivor comes back to what somebody said aloud. Every question says what it is about, for
## whoever only half heard it.

const HOW := {
	"saw": ["I saw the face of {who} come open. I was right there.", "I saw it with my own eyes. There was no face under that face."],
	"told": ["Somebody who saw it told me. I didn't see it myself.", "I heard it from somebody I trust. I wasn't there."],
	"yelled": ["Somebody was yelling it in the hall. I don't know if it's true.", "I only heard it said. Maybe it's wrong."],
	"mad": ["I look at {who} and I know. The eyes are wrong.", "{Who} never sleeps. I listened at the wall. All night."],
	"": ["I can't prove it. It's a feeling.", "I don't know it. I only think so."],
}
const HOW_CONVERT := ["I was close to {who}. There was nobody in there.", "I know it. Believe me, you can trust me."]
const SEEN_NEVER := ["I don't know where {who} is now.", "I haven't seen {who} for a while."]
const ALONE_KNOWS := ["You're the first one I told.", "Nobody that I know of. Only you."]
const HALL_KNOWS := ["Everybody who was in the hall. They all heard it.", "Whoever heard the yelling. So half the floor."]
const WARNED := ["Good. Tell everybody you meet.", "Do that. They won't open the door if they know."]
const WARNED_MAD := ["Yes! Tell them! Tell all of them!", "They won't believe you. They never do."]
const DEALS := ["Then don't go alone, and don't go with only a knife.", "You? All right. But be careful with {who}."]
const DEALS_MAD := ["Do it today. Before {who} comes for me.", "Yes. Good. Finally somebody listens."]
const DOUBTED := ["Fine. Then at least don't open your door for {who}.", "I hope you're right. I don't think you are."]
const DOUBTED_MAD := ["Then {who} got to you as well.", "You'll see. You'll all see."]
const IT_WARNED := ["Good. The more people know, the better.", "Thank you. Not everybody dares to go out and tell."]
const IT_THANKS := ["Do that. And be quiet on the way.", "Good. I'm not going back there either."]
const DEATH_TOLD := ["Please do. I can't say it again.", "Yes. They should know."]


static func answers(game: Game, one: Person, it: Dictionary) -> Array:
	match it.what:
		"face": return _face(game, one, it)
		"death": return _death(game, one, it)
		"it": return _it(game, one)
		"sound": return [{say = "You heard something. What was it?", police = "You reported a noise. Describe it.", do = func() -> String: return game.hearsay.answer(one)}]
	return needs(game, one, it.what)


static func _face(game: Game, one: Person, it: Dictionary) -> Array:
	var who: String = it.name if it.name else "that person"
	var is_mad := FollowUp.how_known(one, it.who) == "mad"
	var with := {who = who, Who = who.left(1).to_upper() + who.substr(1)}
	var pick := func(lines: Array) -> String: return (lines.pick_random() as String).format(with)
	var said: String = it.name if it.name else "somebody"
	return [
		{say = "You said %s isn't human. How do you know?" % said, police = "You reported that %s isn't human. What's your proof?" % said, do = func() -> String:
			return pick.call(HOW_CONVERT if one is Convert else HOW[FollowUp.how_known(one, it.who)])},
		{say = "Where did you see %s last?" % who, police = "When and where did you last see %s?" % who, do = func() -> String:
			var known := one.mind.senses.last_known(it.who)
			return "I saw %s %s, %s." % [who, BoardTalk.where(game, known.place), BoardTalk.when(game.board, known.at)] if known and known.how != "told" else ("Somebody saw %s %s." % [who, BoardTalk.where(game, known.place)] if known else pick.call(SEEN_NEVER))},
		{say = "Who else knows about %s?" % who, police = "Who else can confirm that about %s?" % who, do = func() -> String:
			var others := FollowUp.who_else(game, one, it.who)
			return "%s knows it, too." % others[0].spoken_name() if others else pick.call(HALL_KNOWS if FollowUp.how_known(one, it.who) in ["yelled", "mad"] else ALONE_KNOWS)},
		{say = "I'll warn the others about %s." % who, police = "I'll put out a warning about %s." % who, "if" = func() -> bool: return not game.findings.cases.has(it.who), do = func() -> String:
			FollowUp.warns(game, one, it)
			return pick.call(WARNED_MAD if is_mad else WARNED)},
		{say = "I'll deal with %s." % who, police = "Leave %s to me. That's police work." % who, "if" = func() -> bool: return one.memory.get("counts_on", "") != it.who, do = func() -> String:
			one.memory.counts_on = it.who
			one.mind.opinions.remember("relief", "player")
			var known := one.mind.senses.last_known(it.who)
			Volunteer.put_note(game, "Promise: deal with %s" % who, "I told %s that I'll deal with %s, who may not be human.\n\n%s" % [Names.shown(one), who, "Last seen %s." % BoardTalk.where(game, known.place) if known else "Nobody knows where."])
			return pick.call(DEALS_MAD if is_mad else DEALS)},
		{say = "I don't believe that about %s." % who, police = "I need more than that about %s." % who, do = func() -> String: return pick.call(DOUBTED_MAD if is_mad else DOUBTED)},
	]


static func _death(game: Game, one: Person, it: Dictionary) -> Array:
	var death: Dictionary = one.mind.deaths.of(it.who)
	if death.is_empty():
		return []
	var who := DeathTalk.name_of(game, one, it.who)
	who = ("that woman" if death.get("she", false) else "that man") if who == BoardTalk.SOMEBODY else who
	return [
		{say = "You talked about %s. What happened?" % who, police = "You mentioned %s. Tell me what happened." % who, once = DeathTalk.key(death), do = func() -> String: return DeathTalk.tells(game, one, death)},
	] + DeathTalk.answers(game, one, death).map(func(answer: Dictionary) -> Dictionary: return answer.merged({do = func() -> String: return _words_of(answer)}, true)) + [
		{say = "Who else knows that %s is dead?" % who, police = "Who else have you told about %s?" % who, do = func() -> String:
			var band := game.alife.band_of(one as Folk) if one is Folk else null
			var others := band.members.filter(func(other: Folk) -> bool: return other != one and other.is_out() and other.mind.deaths.of(it.who)) if band else []
			return "%s knows it, too." % others[0].spoken_name() if others else ALONE_KNOWS.pick_random()}]


static func _words_of(answer: Dictionary) -> String:
	var got: Dictionary = answer.do.call()
	return got.says.pick_random() if got.says is Array else got.says


static func _it(game: Game, one: Person) -> Array:
	return [
		{say = "You talked about that thing. Where was it?", police = "You reported that thing. Where was it exactly?", do = func() -> String:
			return FolkTalk.told(game, one.mind.senses.last_known(Mind.IT), one.place)},
		{say = "When was that thing there?", police = "What time was that sighting?", do = func() -> String:
			var known := one.mind.senses.last_known(Mind.IT)
			return "That was %s." % BoardTalk.when(game.board, known.at) if known else "I don't know any more."},
		{say = "I'll warn the others about that thing.", police = "I'll pass on where that thing was.", do = func() -> String:
			game.findings.is_told_where(one.mind.senses.last_known(Mind.IT))
			return IT_WARNED.pick_random()},
		{say = "I'll stay away from there.", police = "I'll keep everybody out of there.", do = func() -> String: return IT_THANKS.pick_random()},
	]


# --- somebody needs something -------------------------------------------------------------------------------------------

const YES := {
	"food": ["Yes, I'll help you. I'll find you something to eat.", "Yes, I'll help. The police will get you food."],
	"water": ["Yes, I'll help you. I'll bring you water.", "Yes, I'll help. I'll get water to you."],
	"bandage": ["Yes, I'll help you. I'll bring you a bandage.", "Yes, I'll help. I'll get you a bandage."],
}
const HERE := {
	"food": ["Here. Eat something.", "Take this food. That's an order."], "water": ["Here is some water.", "Take this water. Drink it slowly."],
	"bandage": ["Here, take this bandage.", "Take this bandage. Wrap it tight."],
}


## The yes that is a promise, see Favors. Not a second time while it is still open.
static func yes(game: Game, one: Person, what: String) -> Dictionary:
	return {say = YES[what][0], police = YES[what][1], "if" = func() -> bool: return not game.favors.has_promise(one, what), do = func() -> Dictionary:
		return {says = game.favors.promise(one, what)[0]}}


## Giving it now, if I have some. What only looks like a person has no use for it.
static func gives(one: Person, what: String) -> Dictionary:
	return {say = HERE[what][0], police = HERE[what][1], "if" = func() -> bool: return _has(one, what), do = func() -> Dictionary:
		if one is Convert:
			return {says = "Keep it. I don't need it any more."}
		one.call("take_" + what)
		return {says = "Thank you. I won't forget that."}}


static func _has(one: Person, what: String) -> bool:
	return Civilian.FOOD.any(one._game.inventory.has) if what == "food" else one._game.inventory.has(what)


## Giving it now, promising it, and a no.
static func needs(game: Game, one: Person, what: String) -> Array:
	var all := [yes(game, one, what), {say = "No. I can't help you.", police = "I can't help you right now.", do = func() -> String:
		one.mind.opinions.remember("slight", "player")
		return "No. All right. I understand."}]
	all.push_front(gives(one, what))
	return all
