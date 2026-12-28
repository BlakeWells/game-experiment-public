class_name CleaningTalk
extends RefCounted
## All words about cleaning up at the base of the police, see DeedsOfCleaning.

const ASKS := ["Could you clean up in here? There's a mop in the washroom.", "This place is a mess. Can you take care of it?", "I need somebody to mop. My people are on duty. Would you?"]
const WILL := ["Sure. It gives me something to do.", "Okay. Where's the mop?", "I can do that. You feed me, after all."]
const WONT := ["Not that. I can't look at blood right now.", "Please ask somebody else.", "I'm too tired. Sorry."]
const THANKS := ["Thank you. Rubbish goes in the bin in the kitchen.", "Good. Tell me if it's too much.", "Thanks. Keep it quiet if you can."]
const NO_HARM := ["Fine. I'll find somebody else.", "All right. Get some rest."]
const IS_DONE := ["Done. It's as clean as it gets.", "That's all of it. I need to wash my hands.", "The floor is clean again."]

const MY_ASK := "Somebody should clean up in here."
const MY_ASK_AS_COP := "Lieutenant, can somebody clean this place up?"
## With the first name of whoever does it.
const SENDS := ["You're right. I'll have %s do it.", "%s can do it. I'll tell them now."]
const OURSELVES := ["Nobody is free for that. One of my officers will do it.", "You're right. We'll do it ourselves."]
const ALREADY := "%s is already on it."
