class_name ShoutTalk
## What the survivor yells at somebody, and what they say to it, see Shouts. Converts say the same as residents.

const MINE := {
	"STOP": ["Stop! Stop right there!", "Hey! You! Don't move!", "Stop! Stay where you are!"],
	"DOWN": ["Get down! On the ground! Now!", "On the ground! Do it!", "Get down! Hands where I can see them!"],
	"HOME": ["Get up! Run back to your apartment! Go!", "Go home! Run! And stay in there!", "Up! Back to your apartment! Now!"],
	"AWAY": ["Go away! Back to your apartment! Now!", "Get out of here! Go home!", "Go home! Get away from here!"],
}
const POLICE := {
	"STOP": ["Police! Stop right there!", "NYPD! Don't move!"],
	"DOWN": ["Police! Get on the ground! Now!", "NYPD! Down on the ground! Do it!"],
	"HOME": ["Get up! Back to your apartment! Go!", "Go home and lock the door! Run!"],
	"AWAY": ["Police! Clear this area! Go home!", "NYPD! Go back to your apartment! Now!"],
}

const STOPS := ["Okay. I stopped. What?", "What? What is it?", "All right. I'm standing. What do you want?"]
const STOPS_SCARED := ["I'm not moving! I'm not moving!", "Okay! Okay! Please don't yell.", "I stopped! See? I stopped!"]
const STOPS_FRIEND := ["What? Did you see something?", "Okay, okay. It's me. What is it?", "I'm here. Why are you yelling?"]
const WALKS_ON := ["You don't tell me what to do.", "Leave me alone.", "Keep yelling. It hears you, not me.", "No."]
const LIES := ["Okay! I'm down! I'm down!", "I'm on the ground! Don't shoot!", "Yes! Yes! I'm going down!"]
const STAYS_UP := ["No! I'm not getting on that floor!", "You want me on my knees? No!", "Are you crazy? Do you see what's on that floor?"]
const STAYS_UP_ARMED := ["You get down. I have one too.", "No. Lower yours first."]
const GOES := ["Okay! I'm going! I'm going home!", "Thank you. Thank you. I'm gone.", "I'm running! Don't shoot!"]
const GOES_ON_FOOT := ["Okay. I'm going home. No need to yell.", "All right! I'm leaving. I'm leaving."]
const STAYS_HERE := ["I'm not going anywhere. You go.", "No. You don't own this place.", "And who are you to send me home?"]
const LAUGHS_AT_IT := ["Down on the floor? Because you said so? No.", "With what, your finger? I'm not lying down."]
const IS_HOME := ["This is my home. I'm staying in. Okay? I'm staying in.", "I am home! Please just go!"]
const TAKEN := ["I'm with them. Ask them.", "They told me what to do. Not you."]

const POLICE_STOP := ["We give the orders here. What do you want?", "NYPD. You don't stop us. Keep your voice down."]
const POLICE_DOWN := ["You get down! Drop the gun!", "Not happening! Put that gun down!"]
const COLLEAGUE_AWAY := ["I'm on duty here. I can't just leave.", "Negative. I'm needed here."]
const POLICE_AWAY := ["This is our floor. You go home.", "NYPD. We're not leaving. Go home and lock the door."]
const COLLEAGUE := ["Holding. What is it?", "Stopping. What have you got?"]
const SOLDIER_STOP := ["\"I don't take orders from you. Keep your voice down.\"", "\"Negative. State your business. Quietly.\""]
const SOLDIER_AWAY := ["\"We're not going anywhere. Clear the hallway.\"", "\"Negative. You go home. Lock your door.\""]
const SOLDIER_DOWN := ["\"Point that somewhere else. Now.\"", "\"Not happening. Muzzle down.\""]
