class_name FavorsTalk
extends RefCounted
## All words for Favors. Below, ITS has what comes back from something that only looks like a person.

const LOUD := 0.8

const BACK := ["What else?", "All right. What else?"]
const LIES := ["What about it? Did you see it?", "Where? Where is it?"]
const WHAT := ["What do you need?", "I can keep my eyes open. For what?"]

const THINGS := {"food": "Something to eat.", "water": "Water.", "bandages": "Something for wounds.", "batteries": "Batteries.", "parts": "Anything to fix the power."}

# --- with anybody ---

const SORRY_YES := ["All right. It's this place. It does that to people.", "Okay. We all did things this week.", "I won't forget it. But okay."]
const SORRY_NO := ["Sorry doesn't fix that.", "Keep it. I don't want to hear it."]
const SORRY_ARMED := ["You say sorry with that in your hand?", "Put that away first. Then say it again."]
const CALM_YES := ["Okay. Okay. I'm breathing. Thank you.", "You're right. In. Out. It's not here.", "Don't go yet. Okay. It's better now."]
const CALM_NO := ["Don't tell me to calm down!", "Breathe? It can hear me breathe!", "Look around you! How are you calm?!"]
const PROMISE := ["You mean that? I'll wait for you.", "Don't say it if you don't mean it. Okay. Thank you.", "Tomorrow is fine. I can last until tomorrow."]
const PROMISE_AGAIN := ["You said that last time.", "Sure. I'll believe it when I see it."]
const ACCUSED := ["What? No! Look at me! I'm a person!", "Are you crazy? You want them to kill me?", "Stop it! I bleed like you! Stop saying that!"]
const WITNESS_BELIEVES := ["Stay back. Stay away from me.", "I knew it. I knew something was wrong with that one.", "Don't come any closer. I mean it."]
const WITNESS_NOT := ["That's %s. Leave them alone.", "I know %s. You're scaring everybody.", "It's only %s. Keep your voice down."]

const LIE_HERE := ["Here? Oh God. I'm going. I'm going.", "On this floor? Okay. Okay. Run. Yes."]
const LIE_THERE := ["Then I stay away from there. Thank you.", "I wanted to go there today. God. Thank you."]
const LIE_GONE := ["Gone? Really gone? Then I can go out.", "You saw it leave? I could cry."]
const LIE_NO := ["Did you see it yourself? I don't think so.", "People say a lot of things.", "I'll believe my own ears."]
const LIE_SEES := ["I can see it! It's right there!", "What are you talking about? Look!"]
const LIE_NO_FLOOR := ["There's nothing there. What are you talking about?"]

# --- with friends ---

const NEEDS_FIRST := ["I can hardly stand. I need something for myself first.", "Look at me. I can't help anybody right now."]
const TOO_AFRAID := ["Out there, now? I can't. I'm sorry.", "Ask me tomorrow. My hands are still shaking."]
const WATCH_YES := ["I'll stay right here. If something comes, you'll hear me.", "Go. I've got the hall.", "Okay. I'll shout. You run."]
const WATCH_NO := ["Alone in the hall? No.", "And who watches me? No."]
const WATCH_OVER := ["That's it for me. Nothing came.", "It stayed quiet. I need to sit down."]
const WARNS := ["It's here! It's here! Run!", "It's coming! Get out of there!", "Here! It's here!"]
const LOOK_YES := ["I'll look. We split what I find.", "Okay. Half for you, half for me. I'll bring it to your door.", "I know a few drawers. Give me some time."]
const LOOK_NO := ["Not for somebody else. Not today.", "I look for myself all day already."]
const FOUND := ["Here. %s. The rest is mine.", "I kept my half. This is yours: %s."]
const FOUND_NOTHING := ["Not yet. I'm still looking.", "Nothing so far. Other people were faster."]
const AT_DOOR := ["It's me. I found something. I'll put it down here.", "Half for you. It's in front of your door."]
const FOUND_NONE := ["I looked. There was nothing. I'm sorry.", "Empty. All of it. I tried."]
const HOST_YES := ["%s. Knock and I'll open. It's not much, but it has a door.", "Come to %s. I sleep better when somebody else is there."]
const HOST_NO := ["Not tonight. I don't sleep with somebody in the room.", "I like you. But no. My door stays shut at night."]
const HOST_WHERE := ["What place? I sleep in corners.", "I don't have one. I wish I did."]
const HOST_LEAVING := ["I'm not staying there myself. It's not safe any more."]
const MOVE_YES := ["With you? Yes. Yes. I'll get my things.", "You mean it? I'll be there. Don't change your mind.", "I snore. Just so you know. Yes."]
const MOVE_NO := ["That's kind. But I know my own door.", "Two in one place make twice the noise. Not yet.", "Let me think about it. Ask me again."]
const MOVE_FULL := ["It's full at yours already. Somebody would sleep in the tub."]
const MOVE_OUT := ["You ask me to come and then you throw me out?", "And where do I go now? Fine. Fine."]

const WAS := [
	"{work}I had a plan for every hour. Now I count doors.",
	"{work}I hated Mondays. I'd give a hand for a Monday.",
	"{work}I sang in a choir on Sundays. I haven't made a sound since.",
	"{work}I was saving for a boat. A small one. I can't even swim.",
	"{work}Nobody noticed me much. That helps now.",
	"{work}I ran every morning. I thought that was for my health.",
	"{work}I had moved in two months ago. I never got to unpack.",
	"{work}I fed the cats on the roof. I hope they got out.",
	"{work}I wrote letters to the owner about the elevator. Every week.",
	"{work}I was going to quit that Friday. Then there was no Friday.",
]
const LOST := [
	"My sister. She went down for water. I still listen for her keys.",
	"My husband was at work when it started. I tell myself he still is.",
	"My neighbor. I heard it through the wall. I turned the radio up.",
	"I don't know. That's the worst part. The phone just stopped.",
	"My dog. Go on, laugh. He heard it before I did.",
	"Not yet. I had nobody left to lose. Lucky me.",
	"My mother lives across the river. On clear days I look for her window.",
	"My roommate. He opened the door because it had my voice.",
	"A friend. We were going to leave together. I overslept.",
	"My son is with his father, up north. They're safe. They have to be.",
]

const HELLO_BROKE := ["You made me a promise. I waited.", "Oh, it's you. You never brought me what you promised."]
const HELLO_PROMISED := {"food": ["Did you bring something to eat? You said you would.", "There you are. Did you find any food?"], "water": ["Did you bring the water? You said you would."], "bandage": ["Did you find a bandage? You said you would."]}
const HELLO_FOUND := ["Good that you're here. I found something.", "I was just coming to you. I have something."]
const HELLO_HOST := ["Come in. Shoes off. Just kidding.", "Make yourself at home. Quietly."]
const HELLO_ROOMMATE := ["Home already? Anything out there?", "I kept it quiet while you were gone.", "Hey. Close the door."]

## What only looks like a person says yes to nearly everything, in whole sentences. One small thing may be off.
const ITS := {
	"back": ["What else do you want to know?", "Go on, I'm listening."],
	"lies": ["What about it? Did you see it?", "I haven't seen it today. Have you?"],
	"things": ["Sure, I can look for something. What do you need?", "I have time. What should I look for?"],
	"sorry": ["It's all right. I had forgotten about it.", "Don't worry. I'm not angry with you."],
	"calm": ["I am calm. Are you?", "You're right. I'm breathing. Thank you."],
	"promise": ["That's kind of you. I don't eat much any more.", "Thank you. I'll be waiting for you here."],
	"accused": ["That isn't funny. Please don't say that about me.", "Why would you tell them that?"],
	"witness": ["They look like a person to me.", "Leave them alone. They didn't do anything."],
	"lied": ["That's strange. I thought it was somewhere else.", "Are you sure? I didn't hear anything."],
	"watch": ["Sure. I'll watch your door while you sleep.", "I can do that. I don't get tired."],
	"look": ["All right. I'll bring it to your door when I find it.", "I'll look for it. Where do you live?"],
	"found": ["Not yet. I'm still looking.", "I think I know where it is. Come with me and I'll show you."],
	"come": ["Sure. But let me show you something first.", "All right. You go first, I'll be right behind you."],
	"host": ["Of course. Come over tonight, and come alone.", "You can stay with me. My door is never locked."],
	"move_in": ["I'd like that. I'll come to your door tonight.", "Really? I've wanted to live with somebody again."],
	"was": ["I went to work every day. I don't miss it.", "I had a normal life. I don't think about it much."],
	"lost": ["Yes, my whole family. It's all right, I see them often.", "A good friend. I was with them when it happened."],
}


static func of(one: Person, what: String) -> String:
	return (ITS[what] if one is Convert else {"back": BACK, "lies": LIES, "things": WHAT}[what]).pick_random()
