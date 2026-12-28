class_name StopTalk
extends RefCounted
## What is said when the police stop somebody, put them in handcuffs and ask them things, see Stops. What only looks like a
## person says the same as everybody else.

const ORDERS := ["NYPD! On the ground! Now!", "Police! Down! Face down! Hands where I see them!", "Don't move! Get down on the floor! Slowly!"]
const YIELDS := ["Okay! Okay! I'm getting down!", "Don't shoot! Please, don't shoot!", "I live here! I live here! I'm down!"]
const CUFFS := ["Don't move. Hands behind your back.", "Stay down. I'm putting cuffs on you.", "Cuffs first. Then we talk."]
## One question after the other: [the question, answers].
const QUESTIONS := [
	["Where are you coming from?", ["My flat. I needed food. That's all.", "Upstairs. It's bad up there.", "I don't know any more. I just walk."]],
	["Are you hurt? Did it touch you?", ["No. No. Look at me. No.", "It never got near me. I hid.", "I fell. On the stairs. That's only a bruise."]],
	["Who else is up there?", ["I heard somebody behind a wall. I didn't knock.", "Nobody opens any more.", "There were more of us. Last week."]],
	["Anybody you know who acts wrong?", ["Everybody acts wrong. Look at us.", "My neighbor said my name. My neighbor is dead.", "I don't talk to people. That's how I'm still here."]],
]
const LETS_GO := ["You're clean. Hold still, I'm taking them off.", "All right. You're a resident. Cuffs come off."]
const FREE := ["Can I go? I can go?", "My wrists. Thank you. I think.", "You could have just asked."]
## He was only frightened, and there is no court any more.
const SHOT_THEM := ["He moved. You saw that. You all saw that.", "I told them not to move. I told them.", "It could have been one of those things. It could have."]
const SHOT_THEM_WOMAN := ["She moved. You saw that. You all saw that.", "I told them not to move. I told them.", "It could have been one of those things. It could have."]
## A knife or a gun turns up while they search somebody. That one is not asked anything any more.
const FINDS_BLADE := ["Knife in the pocket. I'm taking that.", "You have a blade on you. That stays with me."]
const FINDS_GUN := ["Gun! There's a gun on this one!", "Weapon! Under the jacket!"]
const PLEADS := ["I never used it! Please!", "Everybody has something! Everybody in here!", "No. No, wait. I forgot I had it. Wait."]
const GIVES_BLADE := ["It's for cans. It's only for cans.", "Everybody in here has one.", "Take it. I forgot I had it."]
const SHOT_ARMED := ["Armed. You all saw it. Armed.", "That's how we lost people downstairs. A tenant with something in the pocket.", "We don't get to be wrong about weapons. Not twice."]
## Somebody with a knife in the hand is told first. The second time is the last.
const DROP_BLADE := ["NYPD! Drop the knife! Drop it!", "Knife! Put it down! Now!", "Drop the knife! Hands where I can see them!"]
const DROP_BLADE_AGAIN := ["Last time! Drop it!", "Put the knife down! Don't make me do this!"]
const DROPS_BLADE := ["Okay! It's down! It's down!", "I'm dropping it! Don't shoot!", "Look. It's on the floor. Please."]
const KEEPS_BLADE := ["Get away from me!", "No! Stay back!"]
const FIRES_AT_BLADE := ["I told you to drop it!", "Knife! Open fire!"]
## Somebody with a gun in their hands who is not from the police or the Army.
const SEES_GUN := ["Gun! Gun! Drop them!", "Armed! That's not one of ours! Fire!", "Gun in the hand! Open fire!"]
const SAW_IT := ["They were getting down. Jesus. They were getting down.", "What did you do? That was a tenant.", "Don't write that down. Just walk."]
const MISSED := ["Hold fire! Hold your fire!", "They're running! Let them run!"]
## Nothing left to eat or to drink.
const ROBS := ["We're out of food. You're not. I'm sorry.", "Your bag. We take half of nothing if we have to.", "Don't look at me like that. Three days without a meal. Where is it?"]
const GIVES := ["That's all I have. You're the police!", "Take it. Take it. God.", "I needed that. I needed that to live."]
const HAS_NOTHING := ["I have nothing. Look. Nothing.", "Somebody was faster than you."]
const LEAVES_CUFFED := ["Cuffs stay on. I don't want you behind us.", "Somebody will find you. Don't follow us."]
const LEFT_CUFFED := ["You can't leave me like this! Hey!", "The key! Leave me the key!", "How am I going to open a door? Hey!"]
const TOOK_ALL := ["Go home. We were never here.", "Get up. Go. Forget the badge."]
const CUFFS_OFF := ["There. Off. Finally.", "I got it. My thumb. I got it off."]
const HELPS_OUT := ["Hold still. Who did that to you?", "Those are police cuffs. Give me your hands."]
const IS_HELPED := ["The police. The police did that.", "Thank you. Thank you. They took everything."]
## Four are as many as they can feed and watch.
const FULL := ["We're full. I have beds up there, and nothing to put on the plates. You can't stay.", "No room. I have five people in there and barely enough for them. Go home and lock the door.", "I can't take you in. If somebody leaves, you're next. Come back tomorrow."]
const FULL_ANSWERS := ["There's a floor. I'd sleep on the floor.", "So what do I do? What do I do now?", "Full. Okay. I count as nothing. Okay."]
const FULL_ADVICE := ["Water in the tub, boards on the door. We come by again.", "Stay above the noise and below the roof. Don't open for voices."]
## Out for them, on empty floors.
const ASKS_HELP := ["Somebody has to go out for food, and we're too few. Would you go?", "You know this building better than we do. We need cans and water. Will you look?", "I won't order you. We're running low. Can you check a few flats for us?"]
const WILL_HELP := ["I'll go. I can't sit here anyway.", "Okay. But I come back when I hear something.", "You feed me, I carry for you. Fair."]
const WONT_HELP := ["Out there? No. No, I can't.", "Ask me anything else. Not that.", "I just got here. Please don't send me out."]
const THANKS := ["Quiet, and only open doors. Everything goes in the lockers.", "Thank you. If you see it, drop everything and run back."]
const NO_HARM := ["All right. Nobody makes you.", "Then sit down. I had to ask."]
const GOES_OUT := ["I'm going out for the police. Cans, water. That's all.", "Two flats. Then back. Two flats.", "They have guns and I have a bag. Good deal."]
const COMES_BACK := ["Here. For the lockers.", "That's what was left. It isn't much.", "I'm back. I'm back. Shut the door."]
const HAS_ENOUGH := ["I'm not going out there again. I'm sorry.", "I did my rounds. Let somebody else go."]
const HELPER := ["I collect for the police. They sleep, I carry.", "If I bring them food, I get a cot. That's how it works now.", "Don't take the good flats. I have four people and three cops to feed."]
## Something comes into the base.
const BEHIND_US := ["Get behind us! Everybody, back wall!", "Tenants down! Stay behind me!", "Behind me! Nobody runs!"]

const NODES := {
	"ground": {says = ["NYPD! On the ground. Face down, hands behind your back. Nobody gets hurt.", "Police! Get down on the floor. Slowly. I need to see your hands."], answers = [
		{"say": "Okay. I'm getting down.", "do": "gets_me_down"},
		{"say": "I live here. I'm not lying down for anybody.", "to": "forced"},
	]},
	"forced": {says = ["Down! Now! I'm not asking!", "On the floor! Last time I say it!"], answers = [
		{"say": "Okay, okay. I'm getting down.", "do": "gets_me_down"},
		{"say": "No.", "do": "leaves_me_standing", "to": "stands"},
	]},
	"stands": {says = ["... Fine. Stay on your feet. I won't forget that. And I still need an ID.", "Jesus. Okay. Hands where I see them, then. You just made my list."], ends = true, answers = []},
	"robs_not": {says = ["... Yeah. We were. Go. Go, before I change my mind.", "Don't say that. Keep it, then. Get out of here."], ends = true, answers = []},
	"asks_me": {says = ["Don't get up. First question. Did you see it?", "Stay on your knees. Did you see that thing?"], answers = [
		{"say": "It comes out of the vents.", "do": "is_told_vents", "to": "asks_more"},
		{"say": "I saw it. I ran.", "to": "asks_more"},
		{"say": "No. I only hear it.", "to": "asks_more"},
		{"say": "Take these off first.", "to": "asks_cuffs"},
	]},
	"asks_cuffs": {says = ["They come off when I know who you are.", "In a minute. If I like what I hear."], answers_of = "asks_more"},
	"asks_more": {says = ["And people? Anybody who acts wrong?", "What about the others in here? Anybody with a wrong face?"], answers = [
		{"say": "Some of them only look like people.", "to": "papers"},
		{"say": "I keep away from everybody.", "to": "papers"},
		{"say": "Only you, so far.", "to": "papers"},
	]},
	"gun": {says = ["Gun! Stop right there! One reason. Give me one reason.", "NYPD! That's a gun. Talk fast, and don't move your hands."], answers = [
		{"say": "It's for that thing. Not for you.", "do": "talks_out_of_gun", "to": "gun_fine"},
		{"say": "Then who shoots at it when you're not here?", "do": "talks_out_of_gun", "to": "gun_fine"},
		{"say": "I live here. I'm scared. That's all it is.", "do": "talks_out_of_gun", "to": "gun_scared"},
		{"say": "Take it easy. It points at the floor and it stays there.", "do": "talks_out_of_gun", "to": "gun_fine"},
	]},
	"gun_fine": {says = ["... All right. Muzzle down. It comes up once, and I don't ask.", "Fine. For now. The next cop might not ask first."], ends = true, answers = []},
	"gun_scared": {says = ["Yeah. Us too. Muzzle down, finger off. Go on.", "Scared people shoot cops. Keep it pointed at the floor."], ends = true, answers = []},
	"weapon": {says = ["You have a {found} on you. I've shot people for less this week. Explain it.", "What's this? A {found}. Say something good."], answers = [
		{"say": "Everybody in here has one by now.", "do": "talks_out_of_find", "to": "asks_me"},
		{"say": "It's for that thing. I know it won't help.", "do": "talks_out_of_find", "to": "asks_me"},
		{"say": "You found it because I let you search me.", "do": "talks_out_of_find", "to": "asks_me"},
		{"say": "Keep it.", "do": "gives_up_find", "to": "asks_me"},
	]},
	"robs_me": {says = ["We're out of food. I'm sorry. Get down on the floor.", "I don't like this either. On the ground. We need what you have in that bag."], answers = [
		{"say": "Okay. Take it.", "do": "gets_me_down"},
		{"say": "No. You're supposed to be the police.", "do": "leaves_me_standing", "to": "robs_not"},
	]},
}


## A resident at work for the police says so now and then.
static func helper() -> String:
	return HELPER.pick_random()
