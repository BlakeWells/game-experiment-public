class_name RequestsTalk
extends RefCounted
## All words for Requests: where somebody stays, staying inside, coming over, and leaving when asked nicely.

const BACK := ["What else?", "All right. What else?"]

const HOME := ["%s. Knock and say your name, or I won't open.", "I'm in %s. Keep that to yourself.", "%s. Not that there's much to see."]
const HOME_FLOOR := ["On floor %d. That's all you get.", "Floor %d. I don't tell people the number. You understand."]
const HOME_REFUSED := ["So you can come by when I'm asleep? No.", "You don't need to know that."]
const NO_HOME := ["Nowhere. I sleep where it's quiet.", "I don't have one right now. A different floor every night."]

const INSIDE_YES := ["You're right. I'll lock the door and stay put.", "All right. I have enough for today. I'm going in.", "Yes. God, yes. I hate it out here."]
const INSIDE_AGREED := ["I know. I'm staying in. I promised.", "I'm on it. Door shut, lights off."]
const INSIDE_NO := ["If I sit in there I go crazy.", "And who gets me water? You?", "It isn't safe in there either."]
const INSIDE_HUNGRY := ["And eat what? I have to go out.", "My cupboards are empty. I can't."]
const INSIDE_WHERE := ["Inside where? I don't have a door that locks.", "Show me a place and I'll stay in it."]

const COMES := ["%s? All right. I'll be at your door.", "Your place? Yes. I'd like that. %s, right?", "%s. I'll knock three times, so you know it's me."]
const COMES_ALREADY := ["I'm on my way already.", "I said I'd come."]
const COMES_NOT := ["To your place? I don't know you.", "No. We can talk here.", "Not today."]
const TOO_AFRAID := ["Through the halls? Now? No.", "I'm not walking anywhere while it's out there."]
const WAS_THERE := ["I was just at yours. Another time."]
const NO_WAY := ["I can't get there. Everything is shut.", "How? There's no way through."]
const SEES_OUT := ["Of course. Thank you for having me.", "Sure. It's late anyway. Be careful."]

const LEAVES := ["All right. Since you ask nicely.", "Fine. There's nothing here for me anyway.", "Sure. I'll give you some room."]
const LEAVES_NOT := ["I need to be here. Sorry.", "It's everybody's building. I'm staying."]
const LEAVES_NOT_HOME := ["I live here. Where would I go?", "This is my floor too. No."]

## At my door, in my apartment, and when nobody opens. {name} is theirs.
const KNOCKS := ["It's me. {name}. You said I could come.", "{name} here. You invited me, remember?"]
const WAITS := ["I'm waiting. Don't leave me out here.", "Hello? I'm at your door."]
const NOBODY := ["Nobody home. Figures.", "Fine. I'm not standing out here all day."]
const COMES_IN := ["So this is where you live.", "You have it nice in here. It almost smells like before.", "Thank you. It's good to sit in a room with somebody."]
const GOES_HOME := ["I should go. Thank you for having me.", "I'd better get back. That helped. Really."]
const AT_MINE := ["Your place is quieter than mine.", "I forgot what it's like to visit somebody.", "What did you want to talk about?"]

## Through my door, before I let them in.
const GUEST := {start = "hello", nodes = {
	"hello": {says = "{knocks}", answers = [
		{"say": "Come in.", "to": "in", "do": "is_let_in", "if": "can_come_in"},
		{"say": "Wait. I'll unlock the door.", "to": "waits", "if": "!can_come_in"},
		{"say": "Which apartment are you from?", "to": "from", "once": true},
		{"say": "Not now. Go home.", "to": "away", "do": "is_turned_away"},
	]},
	"in": {says = "Thank you.", ends = true, answers = []},
	"waits": {says = "All right. Hurry.", ends = true, answers = []},
	"from": {says = "{from}"},
	"away": {says = ["You asked me to come. All right.", "I walked all the way for that? Fine."], ends = true, answers = []},
}}

## What only looks like a person.
const ITS := {
	"back": ["What else do you want to know?", "Go on, I'm listening."],
	"home": ["I live in {wrong}. You should come and visit me.", "In {wrong}. I never lock the door, so just come in."],
	"inside": ["You're right. You should stay inside too. Where do you live?", "I don't mind it out here. It's quiet."],
	"invited": ["I'd like that. I know which door is yours.", "Thank you. I'll come over to your apartment soon."],
	"leave": ["All right, I'll go. I can come back later.", "If you want me to. I'll go for a walk."],
}


static func of(one: Person, what: String) -> String:
	return (ITS[what] if one is Convert else {"back": BACK}[what]).pick_random()
