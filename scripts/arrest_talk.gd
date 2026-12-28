class_name ArrestTalk
## What is said when the detective has somebody detained, searched and brought to a cell, see Arrests. The officers who do it are
## troopers, young and without much experience.

## What I yell, by what it is about. {name} is the officer.
const YELLS := {
	"detain": ["{name}, detain {them}! Cuffs on!", "{name}! Put {them} in handcuffs!"],
	"search": ["{name}, search {them}! Check for ID!", "{name}! Go through {their} pockets!"],
	"uncuff": ["{name}, take the cuffs off {them}!", "{name}! Uncuff {them}! We're done here!"],
	"cell": ["{name}, take {them} to a cell!", "{name}! Lock {them} up downstairs!"],
	"base": ["Go to the police! Floor 20! You can rest there!", "Police headquarters, floor 20! Go there! You'll be safe!"],
}

const DOES := {
	"detain": ["Yes, Detective. Hands behind your back!", "On it. Sir, don't move, okay?", "Copy. Cuffs. Okay. Got it."],
	"search": ["Searching now. Don't move.", "Yes, Detective. Checking the pockets.", "Copy. Anything sharp in there?"],
	"uncuff": ["Copy. Taking them off.", "Yes, Detective. Hold still for me."],
	"cell": ["Yes, Detective. You, walk with me.", "Copy. Taking this one to the cells."],
}
const CUFFED := ["Ow. That's too tight.", "Okay! They're on! I'm not doing anything!", "What did I do? Tell me what I did."]
const TO_CELL := ["A cell? For what?", "Where are you taking me?", "Okay. I'm walking. I'm walking."]
const IN_CUFFS := ["How? I'm in handcuffs!", "I can't go anywhere with these on!"]

const WEAPON := ["Weapon! There's a {weapon}. I put it on the floor.", "Got a {weapon} here! It's on the floor now."]
const CARRIES := ["In the pockets: {things}.", "That's {things}. Nothing else."]
const CARRIES_NOTHING := ["The pockets are empty, Detective.", "Nothing else in the pockets."]
const ID := ["There's an ID. The name is {name}.", "ID says {name}. The photo matches."]
const ID_FLAT := ["There's an ID. {name}, apartment {flat}.", "ID says {name}. Lives in {flat}. The photo matches."]
const NO_ID := ["No ID on this one.", "I can't find an ID, Detective."]
const COLD := ["There's nothing in here. Why is the skin so cold?", "Detective? These aren't pockets. This isn't cloth."]

## The Lieutenant, whatever I yell.
const OUTRANKS := ["Detective. I give the orders here, not you.", "Lower your voice. You work for me, Detective.", "You're giving me orders now? Try again, Detective."]

const NO_WAY := ["Detective, I can't get to the cells from here.", "There's no way down to the cells right now."]
const IS_IN := {
	"cell": ["Detective, the prisoner is in the cell. Door's locked.", "The cell is locked, Detective. All good here."],
	"lost": ["Detective, I lost the prisoner on the way. I'm sorry.", "The prisoner got away from me. That's my fault, Detective."],
}
const WHAT_NEXT := ["Do I regroup with you, or go back to my own tasks?", "Should I come back to you, or get on with my own work?"]
const ASKS_AGAIN := ["Detective, do you copy? Regroup, or my own tasks?", "Still waiting for your word, Detective."]
const NO_ANSWER := ["No answer. I'm heading back to where I left you.", "I can't hear you, Detective. I'm coming back up."]
const REGROUPS := ["Copy. On my way to you.", "Copy that, Detective. Regrouping."]
const OWN_WORK := ["Copy. Going back to my own tasks.", "Copy, Detective. I'll be around if you need me."]
## What I say to that, near him or by radio.
const WITH_ME := "Regroup with me."
const COME := "Regroup with me. I'm {here}."
const OWN := "Go back to your own tasks."

# --- resting at the police ---

const REST := "You can rest at the police headquarters. It's on floor 20."
const GOES_THERE := ["Floor 20? Okay. I'm going there now.", "The police? Yes. Please. I'm on my way.", "A place with a door that locks. Thank you."]
const STAYS_AWAY := ["No. I'm staying where I know the doors.", "To the police? With all those people? No.", "Not out there. Not that far."]
const CANNOT_GET_THERE := ["I'd go there. But I can't get to floor 20 from here.", "There's no way down to floor 20. I've tried."]
const NO_BED := ["I heard they're full down there. Where would I sleep?", "Is there even a bed left on floor 20? I don't think so."]
const NOBODY_THERE := ["Is anybody still down there? I don't think so."]


## "a knife, 2 x canned beans and a bottle of water", whatever the codes in a pack say besides the name.
static func things(ids: Array) -> String:
	var kinds := {}
	for id: String in ids:
		var called := Item.new(id).title().to_lower()
		kinds[called] = kinds.get(called, 0) + 1
	var all := kinds.keys().map(func(called: String) -> String: return called if kinds[called] == 1 else "%d x %s" % [kinds[called], called])
	return all[0] if all.size() == 1 else (", ".join(all.slice(0, -1)) + " and " + all[-1] if all else "")
