class_name ThoughtsTalk
extends RefCounted
## What people say when something goes through their head, see Thoughts. Everything here has to be true for whoever says it, and
## none of it tells what they cannot know. Short, and never a story.
##
## {name} is who died, {killer} who did it, {who} somebody they think of.

## Somebody died before their eyes. First how they stood to each other: "close" lived with them or was a friend, "known" is
## anybody they had something to do with, "foe" somebody they disliked, "stranger" has no name for them. Then how they are:
## "sad", "angry", "scared" or "calm". What is under "any" fits everybody. "fresh" is the same day, "later" the days after it.
const LOSS := {
	"close": {
		"fresh": {
			"any": ["{name} is dead. I was right there.", "I saw {name} die. I just stood there."],
			"sad": ["{name}. No. Not {name}.", "I can't stop shaking. {name} is dead."],
			"angry": ["Somebody has to pay for {name}.", "{name} is dead, and I'm still standing here."],
			"scared": ["{name} is dead. I could be next.", "I don't want to die like {name}."],
			"calm": ["{name} is gone. Keep going. One thing at a time.", "Not now. I'll think about {name} later."],
		},
		"later": {
			"any": ["I keep thinking about {name}.", "{name} should still be here."],
			"sad": ["I miss {name}.", "I still see {name} when I close my eyes."],
			"angry": ["I haven't forgotten what happened to {name}.", "{name} deserved better than that."],
			"scared": ["First {name}. Who's next?", "I don't want to end like {name}."],
			"calm": ["I could use {name} right now.", "One day at a time. Even without {name}."],
		},
	},
	"known": {
		"fresh": {
			"any": ["{name} is dead. I saw it.", "I knew {name}. Not well. Now I never will."],
			"sad": ["Poor {name}.", "{name} didn't deserve that."],
			"angry": ["{name} is dead, and nobody did anything."],
			"scared": ["That could have been me instead of {name}."],
			"calm": ["{name} is dead. I have to be more careful."],
		},
		"later": {
			"any": ["I was just thinking about {name}.", "It's strange without {name} around."],
			"sad": ["I should have talked to {name} more."],
			"angry": ["What happened to {name} makes me sick."],
			"scared": ["I keep seeing what happened to {name}."],
			"calm": ["Be careful. Think of {name}."],
		},
	},
	"foe": {
		"fresh": {
			"any": ["I never liked {name}. But not like that.", "{name} is dead. I don't know what I feel."],
			"angry": ["I won't cry for {name}."],
			"calm": ["{name} is dead. That's one problem less. God, listen to me."],
		},
		"later": {
			"any": ["I still think about {name}. We never got along.", "I was angry at {name}. It doesn't matter now."],
			"angry": ["{name} is dead, and I'm still angry."],
		},
	},
	"stranger": {
		"fresh": {
			"any": ["I saw somebody die. I don't even know who it was.", "Somebody died, right in front of me."],
			"scared": ["That was a person. A minute ago that was a person."],
		},
		"later": {
			"any": ["I never found out who that was.", "Somebody died in front of me, and I don't know the name."],
		},
	},
}
## Besides those, when they saw who did it: the monster or one of its own, a person, or the survivor who stands before them.
const BY_IT := ["That thing killed {name}. I saw it.", "It took {name}. Just like that.", "I saw what it did to {name}."]
const BY_SOMEBODY := ["{Killer} killed {name}. I saw it.", "I won't turn my back on {killer}. Not after {name}."]
## They did it themselves, in uniform or not, or one of their own did.
const DID_IT := {"uniform": ["I shot {name}. I have to live with that.", "I pulled the trigger. That was me."], "": ["I killed somebody. I really did that.", "It was me or {name}. That's what I tell myself."]}
const DID_STRANGER := {"uniform": ["I never even asked for a name.", "I shot somebody today. A person."], "": ["I killed somebody. I really did that."]}
const OURS_DID := ["{Killer} shot {name}. That was one of us.", "We did that. Not that thing. We did."]
const TO_KILLER := ["You killed {name}. I saw it.", "I know what you did to {name}."]
## Somebody told them.
const TOLD := ["They told me about {name}. I can't believe it.", "So {name} is dead. I didn't even see it."]

## They only came upon the body.
const FOUND := ["I found {name}. I came too late.", "{name} is dead. I found the body.", "{name} was just lying there."]

const POLICE_LOSS := {
	"colleague": {"fresh": ["{name} is gone. We keep going.", "I was right there. I couldn't help {name}."], "later": ["I still look round for {name}.", "{name} was a good cop.", "We do this for {name} too."]},
	"civilian": {"fresh": ["{name} is dead. We were too late.", "I couldn't protect {name}."], "later": ["We should have brought {name} in sooner.", "I keep thinking about {name}. I was right there."]},
	"stranger": {"fresh": ["Another civilian. Right in front of me."], "later": ["I never got a name for that one."]},
	"soldier": {"fresh": ["We just lost {name}. A soldier, with all that gear."], "later": ["I still think about {name}. All that gear."]},
}
const MILITARY_LOSS := {
	"civilian": {"fresh": ["{name}. We were too late.", "We lost {name}. Nobody else today."], "later": ["{name} was on me.", "We were too slow for {name}. Not again."]},
	"stranger": {"fresh": ["Civilian down. I saw it.", "We lost a civilian. No name."], "later": ["That civilian had a name. I don't know it."]},
}
## What residents say about a dead soldier.
const SOLDIER_BY_IT := ["It killed a soldier. If they can't stop it, who can?"]
const SOLDIER_LOSS := {"fresh": ["{name} is dead. And {name} had a gun."], "later": ["I saw a soldier die. I thought they would get us out.", "Even {name}. With all those weapons."]}

## The other one answers: they lost the same person, they like each other, they don't, or none of that.
const SHARES := {"fresh": ["I was there too.", "I know. I saw it too."], "later": ["I was there too. I still see it.", "I know. I think about {name} too."]}
const SHARES_FOUND := ["I know. I saw the body.", "I know. I can't believe it either."]
const COMFORTS := ["I'm sorry.", "I know. Sit down for a moment.", "You couldn't do anything.", "I'm here. All right?"]
const LISTENS := ["Everybody lost somebody.", "I'm sorry to hear that.", "That could be any of us."]
const COLD := ["We all have problems.", "Not my business."]
const HEARS_FIRST := ["What? {name} is dead?", "{name}? No. When?"]
const TELLS_WHEN := {"fresh": ["Today. I saw it.", "Just now. I saw it."], "later": ["A while ago. I saw it.", "Not today. I didn't know how to tell you."]}
const POLICE_LISTENS := ["I'm sorry. Stay close to us.", "I'm sorry. You did what you could."]
const MILITARY_LISTENS := ["Sorry. Stay behind us.", "Understood. I'm sorry."]

## Everything else that goes through their head, by what has to be true for it. See Thoughts.fits.
const OTHER := {
	"saw_it": ["I saw it. I really saw it.", "It was real. I'm not making that up.", "It moved so fast."],
	"hungry": ["I need to eat something.", "I can't think of anything but food."],
	"starving": ["I'm so hungry I feel sick.", "If I don't eat today I can't stand up tomorrow."],
	"thirsty": ["I need water.", "My mouth is dry."],
	"tired": ["I need to lie down.", "I can hardly keep my eyes open."],
	"hurt": ["This hurts. I have to look after it."],
	"dark": ["I hate this dark.", "I can't see a thing in here."],
	"noise": ["What was that noise earlier?", "I heard something. I know I did."],
	"holes": ["It comes out of the vents. I have to remember that.", "Stay away from the vents."],
	"light": ["Light hurts it. Good to know.", "I need more light."],
	"alone": ["Never alone. It takes you when you're alone."],
	"faces": ["How do I know who's still a person?", "Look at their faces. Always look at their faces."],
	"lonely": ["I should talk to somebody.", "I'm talking to myself again.", "It's too quiet with nobody around."],
	"fears_home": ["I don't want to go home. Not after what happened.", "Something happened back home. I can't sleep there."],
	"gas": ["That smell gets worse every day.", "The dead smell. I didn't know how much."],
	"grateful": ["{Who} helped me. I won't forget that.", "There are still good people. {Who}, for one."],
	"bitter": ["I haven't forgotten what {who} did.", "{Who} better stay away from me."],
	"shaken": ["Breathe. Just breathe.", "Get a hold of yourself."],
	"": ["What day is it?", "Quiet. Good.", "One more day.", "What do I do now?"],
}
const POLICE_OTHER := {
	"saw_it": ["I've seen a lot. Never anything like that.", "Shotgun first. Questions later."],
	"hungry": ["We need to eat something."], "starving": ["We need food. Now."], "thirsty": ["We need water."], "tired": ["I need an hour of sleep."], "hurt": ["I should get this looked at."],
	"dark": ["We need the lights back."], "noise": ["I heard something earlier."], "holes": ["Watch the vents."], "light": ["Keep a light on it."], "faces": ["Check everybody. Everybody."],
	"gas": ["We have to do something about the bodies."], "grateful": ["{Who} is all right."], "bitter": ["I'm keeping an eye on {who}."], "shaken": ["Get it together."],
	"": ["Quiet. I don't trust it.", "How many shells do we have left?", "Somebody has to hold this floor."],
}
const MILITARY_OTHER := {
	"saw_it": ["That's not in any manual."], "hungry": ["I need to eat."], "starving": ["I need food. Now."], "thirsty": ["Water. Soon."], "tired": ["I need rack time."], "hurt": ["That needs a dressing."],
	"dark": ["We need power on this floor."], "noise": ["I heard movement earlier."], "holes": ["Eyes on the vents."], "light": ["Lights work. Keep them on it."], "faces": ["Nobody boards without a test."],
	"gas": ["Masks. That air is bad."], "shaken": ["Slow breaths. Focus."], "": ["Quiet. Stay sharp.", "Check the magazines again."],
}
## What only looks like a person has heard how they do it.
const CONVERTS := ["Where did everybody go?", "I'm so hungry.", "It's nice and quiet now.", "I miss having people around."]
