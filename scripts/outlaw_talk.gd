class_name OutlawTalk
extends RefCounted
## What the two robbers say, see Outlaw. Those they rob answer with the words of StopTalk.

const ORDERS := ["Don't move! On the floor! Now!", "This is a robbery. Down. Face down.", "Hands! Then the floor. Do it slow."]
const CUFFS := ["Hands behind your back. I've done this before.", "Hold still. They only pinch if you fight.", "Took these off a cop. Funny, right?"]
const ROBS := ["Let's see what you've got.", "Pockets first. Then the bag.", "Don't talk. I'm counting."]
const LEAVES_CUFFED := ["The cuffs stay on. Gives me a head start.", "Somebody will find you. Something will, anyway."]
const TOOK_ALL := ["Hold still, I need those back. Now count to a hundred.", "Pleasure. Cuffs come off, and you stay down until I'm gone."]
const TOOK_NOTHING := ["Nothing? A week, and you have nothing? Get out of here.", "Empty. You people are killing me."]
const GIVES := ["Take it. Take it all. Just don't shoot.", "That's all I have. Please."]
const HAS_NOTHING := ["I have nothing! Look at me! Nothing!", "Somebody was faster than you."]
const REFUSED := ["Then I take it off your body.", "Wrong answer!", "Your funeral!"]
const EMPTY := ["... Lucky. You're so damn lucky today. Get lost.", "Forget it. I have better things to do."]
const OFFICERS := ["Cops! Drop them!", "Badges! Shoot!", "I'm not going back inside!", "Cops! Take the left one!"]
## Once they know that faces lie: whoever comes round the corner.
const ANYBODY := ["That's no person! Shoot it!", "Nobody walks up to us! Nobody!", "Could be one of them. Shoot!", "Wrong face, friend!"]
## The one who covers, while the other one has his hands in the pockets, and what comes back.
const COVERS := [["Hurry up.", "Two minutes. He has deep pockets."], ["Hall's clear. Go on.", "Beans. I found beans."], ["Head down. I'm looking at you.", "Watch the hall, not the floor."], ["Anything good?", "Shut up and hold the gun."]]
const SOLDIERS := ["Army! Not today!", "I'm not going back inside!", "Uniforms! Eat this!"]
const MUMBLES := ["Three locks a night. Best week of my life.", "Somebody up here is still eating.", "No sirens. A whole week, no sirens.", "Rich people. And not one can of beans."]
const ANSWERS := ["What.", "Who wants to know?", "Careful how you walk up to people."]
const HELLO := ["You see a gun and you walk up to it. Interesting.", "Keep your hands where they are and we're fine."]
const AGAIN := ["You again. Got anything new?", "Still breathing. Good for business."]
## What those say who are found in his handcuffs, or helped out of them.
const HELPS_OUT := ["Hold still. Who did that to you?", "Where did somebody get handcuffs? Give me your hands."]
const IS_HELPED := ["The robbers from 21. They had guns. They took everything.", "Thank you. They're still in the building. With guns."]

## While they dress each other's wounds, see Medics.SAYS.
const PATCHES := {begins = ["You're leaking. Sit down.", "Hold still, partner. It's only a hole.", "Give me your arm. No crying."], ends = ["There. Good as stolen.", "You owe me a bandage.", "That holds. We go on."],
	bag = ["You're white as a wall. This goes in first."], none = "It's shut. You lost a lot, though. Eat something.", leaves = "I wasn't done.", alone = "Damn. They got me. Give me a minute."}

const FACE := {start = "hello", nodes = {
	"hello": {says = "{hello}", answers = [
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "Did you see that thing?", "to": "thing"},
		{"say": "Let the girl go.", "police": "Police. The girl comes with me.", "to": "girl", "if": "has_girl_here"},
		{"say": "I'm leaving."},
	]},
	"girl": {says = ["The kid's fine. Her father pays, she walks. That's the deal.", "She sits, she complains, she eats my beans. Pay for her, or go."], answers = [
		{"say": "Food and water. For her.", "police": "I'll pay you with food and water. Then I take her home.", "do": "is_paid_for_girl", "to": "frees", "if": "can_buy_off"},
		{"say": "Her father has men with guns. They're coming here.", "police": "Every officer in this building is looking for her. They're coming here.", "do": "is_talked_into_it", "if": "listens_about_girl"},
		{"say": "Forget it.", "police": "We're not done here."},
	]},
	"frees": {says = ["Fine. Kid! You're going home.", "Take her. She talks too much anyway."], ends = true, answers = []},
	"keeps": {says = ["Let them come. No.", "Nice try. No money, no girl."], ends = true, answers = []},
	"who": {says = ["Nobody. I was never here. That's how it works.", "The guy with the gun. That's the short version."]},
	"thing": {says = ["Saw it once. Emptied half a magazine. It didn't care.", "I hear it, I leave. I shoot people. I don't shoot that."]},
}}

const HOLD_UP := {start = "stop", nodes = {
	"stop": {says = ["Stop right there. Gun, see it? On the floor. You give, I take, everybody lives.", "Evening. Down on the floor, hands on your back. I only want your things."], answers = [
		{"say": "Okay. Take it.", "do": "gets_me_down"},
		{"say": "Food and water. Take that and leave me the rest.", "do": "is_paid_off", "to": "paid", "if": "can_buy_off"},
		{"say": "One shot, and that thing is here. For both of us.", "do": "is_talked_to"},
		{"say": "No.", "to": "last"},
	]},
	"last": {says = ["I'll say it once more. The floor, or a bullet.", "You think I won't? Last chance. Down."], answers = [
		{"say": "Okay, okay. I'm getting down.", "do": "gets_me_down"},
		{"say": "Food and water. That's all you get.", "do": "is_paid_off", "to": "paid", "if": "can_buy_off"},
		{"say": "Then shoot.", "do": "is_refused"},
	]},
	"paid": {says = ["Smart. That's cheaper for both of us. Walk.", "Deal. You never saw me."], ends = true, answers = []},
	"talked": {says = ["... Yeah. Yeah, I heard it earlier. Forget it. Go.", "Damn it. You're right. Get lost, before I think about it."], ends = true, answers = []},
}}

# --- a daughter of the Vances, see Ransom -----------------------------------------------------------------------------------------

const TAKES_HER := ["You're a Vance, right? You come with us. Nobody gets hurt.", "Hey, kid. Your dad is rich. You're coming along."]
const WANTS_RANSOM := ["Vance? We have {girl}. Three meals, two bottles, by the stairs on 21. Then she walks.", "Your {girl} is with us. She's fine. Food for three, water for two, at the stairs on our floor."]
const FATHER_PAYS := ["You'll have it. If {girl} has one scratch, I will find you.", "Fine. It will be at the stairs. And then {girl} comes home."]
const FATHER_REFUSES := ["I don't negotiate. My men are on their way.", "You have no idea who you're talking to. Keep the door locked."]
const NOBODY_ANSWERS := ["Nobody picks up. Rich people.", "No answer. We try again later."]
const IS_PAID := ["It's all here. The kid can go.", "He paid. Told you. Let her out."]
const NOTHING_THERE := ["There's nothing here! He thinks we're stupid?", "Somebody took it. We ask him again."]
const LETS_HER_GO := ["Two days. Nobody pays. Go home, kid.", "Enough. She eats more than she's worth. Go."]
const PUTS_IT_DOWN := ["There. Now let her go.", "That's all of it. I hope they keep their word."]
