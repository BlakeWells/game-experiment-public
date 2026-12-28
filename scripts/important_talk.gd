class_name ImportantTalk
extends RefCounted
## What soldiers and police say about the family of Garret Vance and to it, see Important. He is the CFO of Vanguard Security
## Inc., and both have his name on a list. In {}: see Important.fill. Whatever comes out of an intercom has to make sense to
## somebody who only hears that one line.

## The first words over the intercom, and what they say when nobody picks up or the line is dead.
const ASKS := {
	"military": ["\"Garret Vance, this is {me}, Task Force Bataan. Are you and your family alive?\"", "\"This is {me} for Garret Vance in {room}. We have orders to find your family. Is anybody there?\""],
	"police": ["Mr. Vance, this is {me}, NYPD, floor 20. Is your family alive?", "NYPD for Garret Vance in {room}. Mr. Vance, are you and your daughters all right?"]}
const NOBODY := {
	"military": ["\"No answer from the Vance apartment. I try again later.\"", "\"Vance doesn't pick up. Keep him on the list.\""],
	"police": ["Nobody picks up at the Vance place. I'll try again later.", "No answer from Garret Vance. I don't like that."]}
const DEAD_LINE := {
	"military": ["\"The intercom in {room} is dead. We have to knock at Vance's door ourselves.\""],
	"police": ["The intercom at the Vance place is dead. Somebody has to go up there."]}

## Whoever of the family picks up or calls. Their own names come first, because nobody sees them.
const ALIVE := {
	"father": "This is Garret Vance. We are alive. {Count} in the apartment.",
	"daughter": "This is {Me}. Garret Vance is my father. {Count} in the apartment.",
	"guard": "{Me}, Vanguard Security. I protect Mr. Vance. {Count} in the apartment."}
const CALLS := {
	"father": ["This is Garret Vance in {room}, CFO of Vanguard Security. My family is alive and we need help. Get us out of here!", "Garret Vance, {room}. I run the money at Vanguard Security. I want somebody at my door, and I want it now!"],
	"daughter": ["Hello? This is {Me} in {room}. My father is Garret Vance. Please send somebody!"],
	"guard": ["{Me}, Vanguard Security, apartment {room}. I have Garret Vance here. We need a way out."]}
const MISSES := {"father": "My daughter {missing} is gone. She ran out into the building. Please find her!", "daughter": "My sister {missing} ran out. She is still somewhere in the building!", "guard": "His daughter {missing} ran out into the building. We have to find her."}
const MISSES_BOTH := {"father": "Both my daughters are gone, Alice and Kathrine. They are out there in the building. Find them!", "daughter": "We both ran out. Tell my father we are sorry.", "guard": "Both his daughters ran out, Alice and Kathrine. We have to find them."}

const COMES := {
	"military": ["\"Copy, Mr. Vance. You're a priority for us. Lock the door. We come to {room} and bring all of you up.\"", "\"Good to hear you. Your name is at the top of our list. Stay inside, we come to your door and take you up.\""],
	"police": ["Good. Stay inside, Mr. Vance. We come up and check on you.", "Copy, Mr. Vance. Lock the door. Two of us come to you."]}
const COMES_LATER := {
	"military": ["\"Copy, Mr. Vance. Our checkpoint on 26 comes first. Then we come to {room}. Lock the door and stay inside.\""],
	"police": ["Copy, Mr. Vance. We can't get up to you yet. The stairs are blocked. As soon as they're free, we come."]}
const LOOKS_FOR := {
	"military": ["\"Copy. We look for {missing} on every floor we search.\""],
	"police": ["We look for {missing}. Everybody down here gets the name."]}
const KNOWS := {
	"military": ["\"We have you, Mr. Vance. We're coming to {room}. Stay inside.\""],
	"police": ["We know, Mr. Vance. We're coming to you. Keep that door locked."]}
const SOLDIERS_COME := "Mr. Vance, the soldiers know about you. They come to your door and take you to the helicopter. Stay inside."
const STRANGER := "I'm not Vance. I found this apartment empty. There's nobody else here."
const COPY_STRANGER := {"military": "\"Copy. Go home and stay there. We're looking for Garret Vance.\"", "police": "Then get out of there and go home. We're looking for Garret Vance."}
## One of its own picks up. Each has one small thing that is off.
const CONVERT := ["Yes, this is the Vance apartment. We are all fine. You don't need to bring any guns.", "Yes, everybody is here. We are all in one room. The door is open for you."]
const NOT_THEM := {"military": "\"That's not Vance. Hang up. Whatever that is, it's in his apartment.\"", "police": "That's not him. Hang up. Something is in the Vance apartment."}

## At their door.
const TAKEN := {"military": ["\"Mr. Vance, all of you stay right behind me. We go up to our checkpoint. Blood test, then the helicopter.\""], "police": ["You can't stay up here, Mr. Vance. We take all of you down to our base on 20.", "Mr. Vance, our base on 20 has light, food and three guns. All of you, right behind me."]}
const GOES := ["Finally. Do you know how long we've been waiting? Everybody, we're leaving.", "Good. My company will remember this. Come on, everybody, stay close."]
## Out into the halls, for whoever of them is not at the door.
const CALLS_OWN := ["Everybody to me! We're leaving!", "All of you, come here! They're taking us out!"]
const IS_OUT := {"daughter": "Dad is out there somewhere. We don't go without him!", "guard": "Mr. Vance is out on the floor. Nobody leaves without him."}
const COMES_BACK := ["Copy. We come back in an hour. Keep this door locked.", "Understood. Tell him to stay here. We'll be back in an hour."]
const TAKES_HER := ["\"{name} Vance? We're here for all of you. Stay right behind me.\"", "\"{name}? U.S. Navy. You're safe with us. Stay close and keep quiet.\""]
const STAYS := ["I'm not going anywhere without {missing}. Bring my daughter back, then we talk.", "No. {missing} is still out there. If she comes home, I have to be here."]
const STAYS_BOTH := "No. My daughters are out there, both of them. I don't leave without them."
const PROMISES := ["Then keep this door locked, Mr. Vance. We look for {missing}.", "Understood. Stay inside and stay quiet. If we find {missing}, you hear from us first."]
const OPENS_LATE := {"military": "\"Nobody opens at the Vance apartment. We move on.\"", "police": "Nobody opens. Either they left, or we're too late."}

## A daughter who ran off, and one of them has her in front of him.
const FOUND := {"military": ["\"You're {name} Vance, right? Your father is looking for you. Come here and stay behind me.\"", "\"{name} Vance? We've been looking for you. You come with us now.\""], "police": ["You're {name} Vance. Your father is worried sick. Stay right behind me.", "{name}? NYPD. Your father sent us. You're coming with me."]}
const IS_FOUND := ["Is my dad okay? I want to go home.", "Okay. I'm sorry. I just wanted to get out of there."]
const TELLS := {"military": "\"Mr. Vance, this is {me}. We have {name}. She's alive and she's with us.\"", "police": "Mr. Vance, NYPD. We have {name}. She's alive and she's at our base."}
const IS_TOLD := ["Thank God. Tell {name} I'm not angry. No. Tell her I'm very angry.", "She's alive? Keep her there. Don't let her out of your sight!"]
const FETCHES_THEM := "Then we go to her. All of us. Send somebody to our door."

## The police and the soldiers tell each other, over the radio.
const OVER_RADIO := {
	"asks": [["\"NYPD, Bataan. We're looking for a Garret Vance, apartment 2202. Do you have him?\"", "Bataan, NYPD. We have the same name on our list. We don't know if he's alive."], ["\"NYPD, Bataan. Any word from the Vance family on 22?\"", "Nothing yet. He's CFO of Vanguard Security. City Hall wanted him out first."]],
	"alive": ["Bataan, NYPD. Garret Vance and his family are alive. Apartment 2202.", "\"Good copy. We come for them and bring them up.\""],
	"here": ["Bataan, NYPD. We have Garret Vance and his family here at our base.", "\"Good copy. Keep them there. They fly with us.\""],
	"theirs": ["\"NYPD, Bataan. Garret Vance is alive, apartment 2202. We bring the family up.\"", "Copy, Bataan. He's yours."]}

## When the survivor asks whom they are looking for.
const TO_SURVIVOR := {
	"looks": {"military": "Garret Vance and his two daughters, apartment 2202. He's CFO of Vanguard Security, and somebody high up wants him on the ship. If you see them, tell us.", "police": "Garret Vance, apartment 2202. CFO of Vanguard Security. City Hall wanted him and his daughters out first. We don't know if they're alive."},
	"silent": "Garret Vance and his daughters, apartment 2202. We called his intercom and nobody answered. If you're on 22, listen at his door.",
	"alive": "Garret Vance and his family, apartment 2202. They're alive. We go and get them.",
	"misses": "{missing} Vance. She ran away from her father, somewhere in this building. If you see her, send her to us.",
	"safe": "We were. Garret Vance and his family. We have them now."}
