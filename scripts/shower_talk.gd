class_name ShowerTalk
extends RefCounted
## What people remark when the survivor takes a shower right beside them. Only for the fun of it: awkward and dry, never crude,
## and each line is plain about what it means. {wash} is "shower" or "bath", {washing} "showering" or "taking a bath". See Bystanders.

const NEIGHBORS := [
	"Are you {washing}? I'm standing right here.",
	"People are dying out there, and you take a {wash}.",
	"I'll just look at this wall until you're done with your {wash}.",
	"A {wash}. Now. With me in the room. Sure.",
	"I came here to survive, not to watch you take a {wash}.",
	"You could have asked me to leave before you took a {wash}.",
	"Don't mind me. I only stand here while you take a {wash}.",
	"Of all the things I expected today, your {wash} wasn't one.",
	"I'm not looking. I want you to know that I'm not looking.",
]
const FRIENDS := [
	"We're close, but I didn't know we were take-a-{wash}-in-front-of-me close.",
	"Finally. I didn't know how to tell you about the smell.",
	"Leave me some hot water, will you?",
	"I'd hand you a towel, but then I'd have to turn around.",
	"If that thing comes in now, you fight it like that. I'm not waiting for you to get dressed.",
	"Take your time in there. I'll guard the door and my dignity.",
	"You sing in the {wash}, don't you? Please don't start now.",
]
const FOES := [
	"Great. First I have to put up with you, and now with your {wash}.",
	"That {wash} won't make me like you.",
	"You can wash all day. I still don't trust you.",
	"I hope the water turns cold on you.",
	"I already couldn't stand you. The {wash} doesn't help.",
]
## It is their own bathroom.
const OWNERS := [
	"That's my {wash}. You know that's my {wash}, right?",
	"Make yourself at home. Apparently you already have.",
	"Please tell me you didn't use my good towel.",
	"I was saving that hot water.",
	"Clean the drain when you're done. I mean it.",
]
const POLICE := [
	"In all my time on the force, nobody ever took a {wash} in front of me.",
	"I'll leave this {wash} out of my report.",
	"There's probably a law against this. I'm too tired to look it up.",
	"Stay in there until I've turned around. That's an order.",
	"I've guarded banks and I've guarded judges. Now I guard your {wash}.",
	"You're not under arrest. You're just very strange.",
]
## The troopers and the Lieutenant, when the survivor is their detective.
const DETECTIVE := [
	"I'll be facing the wall, Detective.",
	"Detective, should I guard that {wash}?",
	"I never saw you take a {wash}, Detective. None of us did.",
	"All due respect, Detective, your {wash} could have waited until I was on patrol.",
	"They didn't cover this at the academy, Detective.",
]
const LIEUTENANT := [
	"I run a police base, Detective. Not a spa.",
	"Make that {wash} a short one, Detective. That's an order.",
	"I'm putting that {wash} in the report, Detective.",
]
const MILITARY := [
	"Two minutes. That's how long a {wash} takes on a ship.",
	"I've seen worse on deployment. Not by much.",
	"Eyes on the door. Only on the door.",
	"They don't train us for this one.",
	"That {wash} is not going in my report.",
	"You know we can all hear you {washing}, right?",
	"Clean is good. A warning first would be better.",
]
const INSANE := [
	"The water knows your name now.",
	"Wash behind the ears. That's where it listens.",
	"You wash and wash, but it still smells you.",
	"Don't let the drain see your feet!",
	"I took a {wash} once. Somebody else came out.",
	"It's raining indoors. I told them it would rain indoors.",
]
## Nearly what a person would say.
const CONVERTS := [
	"Take your time. I'll just wait here.",
	"I haven't had a {wash} since it began. I don't miss it.",
	"Don't mind me. I like the sound of the water.",
	"You should be careful. It's hard to hear anybody coming in there.",
	"I can leave if you want. I'd rather stay, though.",
	"You smelled better before. I'm joking.",
]
## They only hear the water.
const HEARS := [
	"Is somebody {washing}? Now?",
	"Who takes a {wash} at a time like this?",
	"I can hear the water run. Somebody has nerves.",
	"Somebody in here is {washing}. The world ends, and somebody is {washing}.",
]

## Afterwards, while the survivor still drips.
const DRIPS := [
	"You're dripping on the floor.",
	"You missed a towel. The whole towel.",
	"You're still wet. Did you even dry off?",
	"Watch your step. You made a puddle.",
	"Your hair is still dripping. You'll catch a cold. That would be a stupid way to go.",
	"You smell like soap. It's the nicest thing I've smelled in a week.",
]
const DRIPS_FOES := ["You're dripping all over the place. Go and drip somewhere else.", "Clean clothes, wet hair, same person. Too bad."]
const DRIPS_POLICE := ["You're leaving a trail of water. Easiest case I ever had.", "You're dripping on my crime scene. Everything here is a crime scene."]
const DRIPS_DETECTIVE := ["You're still dripping, Detective.", "There's soap in your ear, Detective."]
const DRIPS_LIEUTENANT := ["You're dripping on my floor, Detective.", "Dry off, Detective. That's an order."]
const DRIPS_MILITARY := ["You're dripping. Dry your feet, or your boots will hate you.", "Towels exist. Just so you know."]
const DRIPS_INSANE := ["You brought the water with you. It follows you.", "Drip. Drip. Drip. It's counting."]
const DRIPS_CONVERTS := ["You're dripping. Now everybody can see where you go.", "You're still wet. You'll catch a cold, and then you'll cough all night."]
