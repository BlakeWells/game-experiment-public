class_name TurnedTalk
extends RefCounted
## What a dead soldier says whom the Father has turned. It has his voice, his name and the order of his words, and it knows
## what they do with people: ID, hands, handcuffs. What it does not know gives it away, to whoever has talked to the real ones:
## it knocks five times, it makes a Marine of the sailor and the other way round, it never asks for blood, it keeps its lamp
## off. It talks in whole sentences and says nothing twice. See SoldierTalk for how the real ones talk.

const KNOCKS := ["Come out. Hands where I can see them.", "Open the door. We're here to get you out."]
const PLEADS := ["Anyone inside? Come out, we're here to help!", "Evacuation! Come out to me, we have a helicopter!", "Is anybody there? It's safe now, you can come out!"]
const CALLS := ["Stop there. Hands where I can see them.", "You there, stop. Come here with your hands up."]
const BLINKS := ["Turn that light off.", "Get that light out of my face."]
const LOST := ["Come out. It's safe now.", "Where did you go? I'm not angry with you."]
## In the handcuffs. That is all it wanted.
const CUFFED := ["Good. Hold still.", "That's good. Now you stay here with me."]

const DOOR := {start = "asks", nodes = {
	"asks": {says = "{hails}. Time is {hour}. Come out with your hands up. You will be cuffed and flown out.", answers = [
		{"say": "Which branch did you say?", "to": "branch", "once": true},
		{"say": "Do I need my ID?", "to": "id", "once": true},
		{"say": "What about the blood test?", "to": "blood", "once": true},
		{"say": "I'm coming out.", "to": "good", "do": "waits_outside"},
		{"say": "{surname} is {right}. You're not {surname}.", "to": "caught", "do": "scratches", "keeps": true},
		{"say": "Go away.", "to": "away", "do": "is_sent_away"}]},
	"branch": {says = "I told you: {hails}. Now open the door."},
	"id": {says = "You don't need your ID. I only need to see your hands."},
	"blood": {says = "There's no blood test today. Come out."},
	"good": {says = "Good. Come out slowly, hands first.", ends = true},
	"caught": {says = "...", ends = true},
	"away": {says = "Then we'll come back for you later.", ends = true}}}

const FACE := {start = "asks", nodes = {
	"asks": {says = ["{hails}. The helicopter is here. I have to put handcuffs on you for the flight.", "{hails}. We fly you out now. You have to wear handcuffs in the helicopter."], answers = [
		{"say": "Fine. Put the handcuffs on.", "to": "cuffed", "do": "puts_on_cuffs"},
		{"say": "Where is {other}?", "to": "other", "once": true},
		{"say": "Don't you need my blood for the test?", "to": "blood", "once": true},
		{"say": "Why don't you use a flashlight?", "to": "light", "once": true},
		{"say": "{surname} is {right}. What are you?", "to": "caught", "do": "is_called_out", "keeps": true},
		{"say": "No. I'm staying here.", "to": "no", "do": "is_refused"}]},
	"other": {says = "{other} is waiting upstairs, at the helicopter."},
	"blood": {says = "I don't need a blood test. I can smell that you're healthy. Give me your hands."},
	"light": {says = "The monster sees the light, so I don't use one. Give me your hands."},
	"cuffed": {says = "Good. Hold still.", ends = true},
	"caught": {says = "...", ends = true},
	"opens": {says = "...", ends = true},
	"no": {says = "You have to come with me. That's an order.", ends = true}}}
