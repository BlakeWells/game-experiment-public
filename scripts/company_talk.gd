class_name CompanyTalk
extends RefCounted
## The words for people who are lonely, who want to stay together, who beg, and who argue about a place with food. See
## Company, Quarrels and DeedsOfPeople.

## One friend asks the other. "{name}" is the other one's first name.
const ASKS := ["{name}, I can't do another night alone. Stay with me.", "We should stick together. Four ears hear more than two.", "Listen, {name}. One of us watches, one of us sleeps. What do you say?", "I don't want to be alone any more. Come with me?"]
const ASKS_HUNGRY := ["We could share what we find. Two pairs of hands. What do you say?", "Alone we both starve, {name}. Together we might not."]
const YES := ["Yes. God, yes.", "All right. Together, then.", "I hoped you would ask.", "Fine. But you keep your voice down."]
const NO := ["No. Two make twice the noise.", "I like you. That's why no. It would hear us both.", "Not yet. Ask me again tomorrow."]
const LEAVES := ["That's it. I'm better off alone.", "I can't listen to you one more night. I'm going.", "Keep the flat. I'm leaving."]
const PACKS := ["That's everything. Let's go home.", "My whole life in one bag. Come on."]

## Said to themselves by whoever has not talked to anybody for too long.
const LONELY := ["Good morning, wall. Good morning, door.", "Say something. Anything. I'll say it, then.", "What was my sister's voice like? What was it like?", "I talked to the coat again. It's a good listener.", "Somebody. Just one. Just to say hello."]

## At a door where somebody might be, and at one where a friend lives.
const KNOCKS := ["Is anybody in there? I only want to talk to somebody.", "Hello? I live up here too. Just say something. Please.", "You don't have to open. Just talk to me for a minute."]
const VISITS := ["{name}? It's me. Are you still there?", "{name}, it's only me. I needed to hear a voice."]
const NOBODY := ["Nobody. Of course nobody.", "All right. I'll come back. I'll come back."]
const THROUGH_DOOR := ["I'm here. Talk. I'm listening.", "You gave me a fright. Yes. I'm still here.", "Stay there a minute. It's good to hear somebody."]
const GO_AWAY := ["Go away. You're too loud.", "I don't know you. Leave me alone."]

## At the doors of their floor, because the generator stands still. The third answer is for people whom they dislike.
const TO_ENGINE := ["The generator is down. I don't want to go in there alone. Coming?", "I'm going to start the generator. Two of us would be safer.", "Anybody in there with some nerve? We could have light on this floor."]
const ENGINE_YES := ["All right. Together.", "I'm coming. Stay close.", "Better than sitting in the dark. Let's go."]
const ENGINE_AFRAID := ["Out there? No. I'm staying in.", "No. That thing hears the engine.", "I can't. I'm sorry. I can't."]
const ENGINE_NO := ["Not with you.", "We manage on our own."]

## Face to face, from people who have nothing and cannot get anywhere.
const PLEADS := ["Please. You look like you've eaten. Anything.", "I can't get into any of these flats. Do you have something? Please.", "I'm not proud any more. One tin. A bite.", "Wait. Please wait. Can you spare anything?"]
const PLEADS_WATER := ["Please. Do you have any water? A sip.", "Nothing comes out of my tap. Can you spare a bottle?", "Wait. Water. Please. I haven't had any since yesterday."]
const GIVES_WATER := ["Here. Small sips.", "Take it. I have another one."]
const REFUSES_WATER := ["I have no water for you.", "Everybody is thirsty. Go.", "Not today. I'm sorry."]
const GIVES := ["Here. Don't eat it all at once.", "Take it. I've been there.", "One. That's all I can do."]
const REFUSES := ["I have nothing for you.", "Everybody is hungry. Go.", "Not today. I'm sorry."]
const THANKS := ["Thank you. God, thank you.", "I won't forget this."]
const GIVES_UP := ["All right. I understand.", "Never mind. Forget I asked."]

## Two at the same cupboards. The first one is angry, the other one answers, and so on.
const LEAVE := ["Get out! I was here first!", "This is my spot! Find your own!", "Hands off! That's mine!", "You again! Leave some for the rest of us!"]
const MY_HOME := ["This is my home! Get out!", "Who let you in? Out! Out of my flat!"]
const MY_FLOOR := ["Hey! Off my floor! There's nothing here for you!", "I live here! Go and look on your own floor!", "I know what you're after! Leave! Now!"]
const TALKS_BACK_OUTSIDE := ["Your floor? Show me the lease!", "My floor is empty! What am I supposed to eat?", "The hall belongs to nobody!"]
const TALKS_BACK := ["Your spot? It's a dead man's kitchen!", "I haven't eaten in two days! I'm not leaving!", "Do you see your name on it?", "There's enough for both of us, you idiot!"]
const LOUDER := ["I said get out!", "Take one more step and see what happens!", "I will not say it again!", "You'll bring it down on both of us! Go!"]
const YIELDS := ["Fine! Keep it! I hope you choke on it!", "All right. All right. I'm going.", "Take it. It isn't worth dying for."]
const STAYS_ANGRY := ["This isn't over!", "I know where you sleep! Remember that!"]
const SHARES := [["You take the kitchen. I take the rest.", "Fair enough. Quietly."], ["Easy. There's enough for two in here.", "Then half each. No tricks."]]


static func asks(one: Civilian, other: Civilian) -> String:
	return named((ASKS_HUNGRY if one.living().meals() == 0 and randf() < 0.6 else ASKS).pick_random(), other)


static func named(line: String, other: Person) -> String:
	return line.format({name = other.spoken_name()})
