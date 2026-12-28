class_name WelcomeTalk
extends RefCounted
## What people say when they see the survivor again after a while, and to a name. See Welcomes.

const CIVILIAN := {
	"good": {
		true: ["Hey, {name}.", "{name}! You're all right.", "There you are, {name}.", "Hey, {name}. Good to see you.", "{name}. I was hoping it's you.", "Look who's still here. Hey, {name}."],
		false: ["Hey. It's you. Good.", "You again! I'm glad.", "There you are. You made it.", "Oh, thank God. It's only you.", "Hey, you. Still in one piece?"],
	},
	"plain": {
		true: ["Hey, {name}.", "{name}. Still alive, then.", "Oh. {name}. It's you.", "{name}, right?", "Hey. {name}. Quiet out here?"],
		false: ["You again.", "Oh. It's you again.", "I know you. You're still alive.", "Still walking around, huh?", "You. We've seen each other before."],
	},
	"bad": {
		true: ["{name}. Great.", "Not you again, {name}.", "Keep walking, {name}.", "{name}. I haven't forgotten."],
		false: ["You again. Stay over there.", "Oh no. Not you.", "I remember you. Keep walking.", "You. Don't come any closer."],
	},
}
const MILITARY := {
	"good": {
		true: ["{name}. Good to see you up.", "Hey, {name}. Still with us.", "{name}! All good?", "There's {name}."],
		false: ["Hey. It's you. Good.", "Still on your feet. Good.", "You made it. Outstanding."],
	},
	"plain": {
		true: ["{name}.", "Hey, {name}. You good?", "{name}. Stay close to the walls.", "Evening, {name}. Or whatever it is."],
		false: ["You again.", "I know you. You're good.", "You're still up here?", "It's you. Watch yourself."],
	},
	"bad": {
		true: ["{name}. I've got my eye on you.", "{name}. Keep your hands where I can see them.", "You again, {name}."],
		false: ["You again. Hands where I can see them.", "I remember you. Don't try anything.", "You. Move along."],
	},
}
const POLICE := {
	"good": {
		true: ["Hey, {name}. Good to see you.", "{name}! You okay?", "There you are, {name}. We were worried."],
		false: ["Hey. You made it.", "Good. It's you.", "There you are. You okay?"],
	},
	"plain": {
		true: ["Hey, {name}. All good?", "{name}. Still in one piece.", "Hey, {name}. Stay safe out here."],
		false: ["You again. You okay?", "Hey. I know you. All good?", "Still up and about? Be careful."],
	},
	"bad": {
		true: ["{name}. I'm watching you.", "You again, {name}. Behave.", "{name}. Don't make this hard."],
		false: ["You again. I'm watching you.", "I know your face. Keep it clean.", "Not you again."],
	},
}

## On the way past, to somebody they saw not long ago or do not know. By tone, and whether they know the name.
const HI := {
	"good": {true: ["Hey, {name}.", "Hi, {name}.", "{name}. You good?", "Oh, hey. {name}."], false: ["Hey, you.", "Oh, hi. Good.", "Hi. You all right?", "Hey. Take care, okay?"]},
	"plain": {true: ["Hey, {name}.", "{name}.", "Hi, {name}.", "Hey. {name}, right?"], false: ["Hey.", "Hi.", "Oh. Hi.", "Hello.", "Hey. Careful out here."]},
}
const HI_MILITARY := {true: ["{name}.", "Hey, {name}.", "{name}. Stay safe."], false: ["Hey.", "Stay safe.", "Eyes open."]}
const HI_POLICE := {true: ["Hey, {name}.", "{name}. All good?", "Hi, {name}."], false: ["Hey there.", "Hi. All good?", "Stay safe.", "Hey. Watch yourself."]}

const BACK := ["What else?", "Okay. Go on."]
## To the survivor's name.
const NAMED := ["{name}. Okay. I'm {mine}.", "{mine}. Hi, {name}.", "{name}. I'll try to remember that. I'm {mine}.", "Good to know somebody's name again. {mine}."]
const NAMED_BAD := ["{name}. Now I know who to blame.", "I didn't ask."]
const NAMED_MILITARY := ["{name}. Got it.", "Copy. {name}.", "All right, {name}."]
const NAMED_POLICE := ["{name}. Okay. I'll remember.", "Good to meet you, {name}. Wish it was another week."]
const NAMED_ITS := ["{name}. I'll remember that.", "{name}. That's a good name."]

static func lines(one: Person, tone: String, knows_name: bool) -> Array:
	var all := POLICE if one is Officer else (MILITARY if one is TurnedSoldier or one is Soldier and one is not Folk else CIVILIAN)
	return all[tone][knows_name]


static func hi(one: Person, tone: String, knows_name: bool) -> Array:
	if one is Officer:
		return HI_POLICE[knows_name]
	if one is TurnedSoldier or one is Soldier and one is not Folk:
		return HI_MILITARY[knows_name]
	return HI["good" if tone == "good" else "plain"][knows_name]


static func nice_to_meet(one: Person) -> String:
	if one is Convert:
		return NAMED_ITS.pick_random()
	if one.mind.opinions.of("player") <= Opinions.DISLIKES:
		return NAMED_BAD.pick_random()
	return (NAMED_POLICE if one is Officer else (NAMED if one is Folk else NAMED_MILITARY)).pick_random()
