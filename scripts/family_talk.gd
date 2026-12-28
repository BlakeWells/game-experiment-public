class_name FamilyTalk
extends RefCounted
## All words for the Vances of floor 22 and the men who guard them, see VanceFamily. Garret is used to people doing what he says, and
## talks to everybody like that. Alice is angry and never quiet, Kathrine talks when she is scared, and that is always. The
## men of the company are short. What the daughters say as something else is in TurnedDaughter.

const ALICE := "resident_alice_vance"
const KATHRINE := "resident_kathrine_vance"

# --- at home, before they run -------------------------------------------------------------------------------------------------

const QUARRELS := {
	ALICE: [
		[["g", "I can't sit in this apartment for another day!"], ["f", "You can, and you will. The company is sending a team."], ["g", "You said that on Monday! I'm going up, and I'm getting us help!"], ["f", "Alice! You stay where you are!"]],
		[["g", "Mom would have gone out and looked for help!"], ["f", "Don't you bring your mother into this."], ["g", "Somebody has to! I'm going to the roof!"], ["f", "Alice Vance! Get back here!"]],
	],
	KATHRINE: [
		[["g", "Dad, there are police downstairs. I heard them on the intercom! I'm going!"], ["f", "Nobody is going anywhere, Kathrine."], ["g", "It's two floors! I'll be right back!"], ["f", "Kathrine! Kathrine, not the stairs!"]],
		[["g", "I can't breathe in here! I want to go down to the police!"], ["f", "They come to us. We don't go to them. Do you know who I am to these people?"], ["g", "Nobody cares who you are, Dad!"], ["f", "Kathrine! Stay away from that door!"]],
	],
}
const ALONE := {
	ALICE: ["I'm going up! Nobody can stop me!", "If nobody gets us out of here, I will!"],
	KATHRINE: ["The police are two floors down. I can do two floors!", "I'm going down to the police! I'll be quick!"],
}

# --- on their way ----------------------------------------------------------------------------------------------------------------

const ON_THE_WAY := {
	ALICE: ["Hello? Is anybody alive on this floor?", "I know you're in there! I can hear you breathing!", "This is ridiculous! It's a building full of people!", "Hello! We need help on 22!", "Ow! Who leaves a chair in a hallway?"],
	KATHRINE: ["Hello? It's only me! Kathrine from 22!", "Why is it so dark? Why is it always so dark?", "Ow! Ow, my knee! Stupid table!", "Is somebody there? Please say something!", "Okay. Okay. It's just a hallway. It's just a hallway!"],
}
const SQUEEZES := {
	ALICE: ["Ugh! Who puts a wardrobe on a staircase?", "Come on, move! Move!", "I'm nearly through! Stupid thing!"],
	KATHRINE: ["I'm stuck! I'm stuck! No, wait. I'm not.", "Please don't fall on me, please don't fall on me!", "Ow! Something bit me! Oh. It's a chair."],
}
const THROUGH := {ALICE: ["Ha! I'm through!", "Finally! I'm through!"], KATHRINE: ["I'm through! I did it! Oh God, I did it!", "I made it! I'm on the other side!"]}

# --- at a door --------------------------------------------------------------------------------------------------------------------

const KNOCKS := {
	ALICE: ["Open up! I'm Alice Vance from 22, and I need to come in!", "Hello! I can hear you! Let me in, it's not safe out here!", "Please open! I just need to stay for a while!"],
	KATHRINE: ["Please! Please let me in! It's Kathrine from 22!", "Hello? Can I stay with you? I don't take up much room!", "Something is out here! Please open the door!"],
}
const NOBODY := {ALICE: ["Fine! Nobody home! Great!", "Hello? No? Unbelievable!"], KATHRINE: ["Nobody? Really nobody?", "Hello? Okay. Next door. Next door!"]}
## What people answer who do not open.
const DENIES := ["Go away! That thing sounds just like you!", "I don't know you. Whatever you are, go away from my door!", "No. I heard a girl beg last night, and that was no girl.", "Quiet! You'll bring it to my door! Go!", "I can't let you in. I'm sorry. I can't.", "Go home to your father, kid. I'm not opening.", "How do I know you're human? No. I'm sorry."]
const DENIES_VANCE := ["Vance? Your father can open a door for once.", "The Vances from 22? You have a palace up there. Go home."]
const IS_DENIED := {
	ALICE: ["Are you serious? I'm seventeen, not a monster!", "Thanks for nothing! I'll remember your number!", "You're going to feel really bad about this!"],
	KATHRINE: ["But I'm not one of them! I'm not!", "Please! I'll be so quiet! Please!", "Okay. Okay! Then I'll ask somebody nice!"],
}
const ACCEPTS := ["Get in. Quick. And keep your voice down.", "You're just a kid. Come in, come in.", "All right. A few hours. Not a sound, you hear me?", "In here. Now. Before it hears you."]
const IS_ACCEPTED := {
	ALICE: ["Thank you! Finally, a normal person!", "Thank you! I'll be quiet! I promise!"],
	KATHRINE: ["Thank you! Thank you, thank you, thank you!", "Oh thank God! Do you have anything to eat?"],
}
const STAYS := {
	ALICE: ["Do you have anything to do in here? It's so quiet!", "My dad has a whole company for this, and look at us.", "How can you just sit here all day?"],
	KATHRINE: ["Sorry! I dropped it. I'll pick it up. Sorry!", "Did you hear that? Was that the door?", "Is there more to eat? I'm just asking!"],
}
const MOVES_ON := {
	ALICE: ["I can't sit around here. I have to find help. Thanks!", "Thanks for the couch! I'm off!"],
	KATHRINE: ["I should go on. Thank you for letting me stay!", "I have to get to the police. Thank you! Really!"],
}
const LETS_HER_GO := ["Be quiet out there. Please.", "Don't go. All right. Don't run. And don't shout.", "Good luck, kid."]
const AT_POLICE := ["It's me! I'm fine! I got here all by myself!", "I'm okay! Tell my dad I'm okay!"]
const REACHES_POLICE := {ALICE: ["Police! Finally! My father is Garret Vance, on 22! You have to get him!"], KATHRINE: ["Hello? Police? I'm Kathrine! I made it! I actually made it!"]}

# --- something is after them -------------------------------------------------------------------------------------------------------

const SCREAMS := ["Help! Somebody help me!", "No! No, no, no! Get away!", "Dad! Dad!"]
const DUCKS := ["Stop! Don't shoot! I'm a kid!", "Are you crazy? Don't shoot at me!"]

# --- Garret looks for them, and what they say to him ----------------------------------------------------------------------------

const CALLS_HER := ["{girl}! {girl}, answer me!", "{girl}! This is your father! You come home right now!", "{girl}! I'm not angry! Just answer me!"]
const HEARS_HER := ["{girl}? {girl}! I'm coming!", "That's {girl}! Stay where you are, I'm coming!"]
const NO_ANSWER := ["She has to be somewhere. She can't just be gone.", "I'll have every camera in this building checked.", "I'll try again later. I have to be at the intercom."]
const CLEARS := ["Who built this? Move it! My daughter is on the other side!", "I pay people to do this."]
const FINDS_HER := ["{girl}! Thank God. You're coming home with me. Now.", "There you are, {girl}! Home. This minute."]
const COMES_ALONG := {ALICE: ["Fine. Fine! But you never listen to me!", "Okay, Dad. Okay. I'm sorry."], KATHRINE: ["Dad! I'm so sorry! I want to go home!", "Dad! Please don't be mad!"]}
const WONT_COME := {ALICE: ["No! I'm not going to sit there and wait to die!"], KATHRINE: ["No! I'm nearly there! Let me go, Dad!"]}

# --- he sends his men, and what they say on the way ------------------------------------------------------------------------------

const SENDS := {
	ALICE: ["{name}! Alice ran off, up the stairs. Go and get her. I stay at the intercom.", "{name}, find Alice. She's up there somewhere. Don't come back without her."],
	KATHRINE: ["{name}! Kathrine ran down to the police. Bring her back. I stay here.", "{name}, get Kathrine. She went down the stairs. Go!"],
}
const IS_SENT := ["Yes, Mr. Vance. I'm on it.", "On my way, sir. Lock the door behind me.", "Understood. I'll bring her back."]
const SENDS_AGAIN := ["Then look again! What do I pay you for?", "Nothing? Go back out there. She's my daughter!"]
const CALLS_THEM_OFF := ["{girl} is home. You can stop looking for her.", "We have {girl} back. Stay at the door now."]
const HAS_HER_AGAIN := ["{girl}! Thank God. Sit down. You stay in here.", "{girl}! Do you know what you did to me? Come here."]
const GUARD_RELIEVED := ["Good. That's good to hear, sir.", "Glad she's home, Mr. Vance."]
const GUARD_REPORTS := ["No sign of {girl}, sir. I checked the stairs and the halls.", "I couldn't find {girl}, Mr. Vance. Nobody has seen her."]
const GUARD_HAS_HER := ["I found {girl}, sir. She's on her way home.", "{girl} is fine, Mr. Vance. She's coming home."]
const IS_TOLD := ["Good man. Stay at the door until she's in.", "Finally. You'll get a raise for that."]
const GUARD_CALLS_HER := ["{girl}! Your father sent me! Come out!", "{girl}? It's Vanguard! You're not in trouble!", "Miss Vance! {girl}! Say something!"]
const GUARD_NO_ANSWER := ["No sign of the girl here.", "The girl isn't here. Next floor.", "Too quiet for a Vance. She isn't here."]
const GUARD_CLEARS := ["The girl got through this? All right. Move it.", "He doesn't pay me enough to carry furniture."]
const GUARD_FINDS_HER := ["{girl}. Easy. Your father sent me. I'm taking you home.", "Found you, {girl}. Come on. Quietly, please."]
const COMES_WITH_GUARD := {ALICE: ["Of course he sends you. Fine. I'm coming.", "Okay. But I'm not going to walk behind you!"], KATHRINE: ["Oh, thank God, it's you! Take me home!", "Is Dad mad at me? Okay. I'm coming."]}
const WONT_COME_WITH_GUARD := {ALICE: ["You work for my dad, not for me! I'm not coming!"], KATHRINE: ["No! I'm nearly there! Tell Dad I'm fine!"]}

# --- people who saw her ------------------------------------------------------------------------------------------------------

const ASKS_AROUND := ["Excuse me. Have you seen {girl} Vance? School uniform. You would have heard her.", "I'm looking for {girl} Vance. Did she come by here?"]
const SAW_HER := {
	"room": ["{girl}? The loud one? Somebody let her in, over in {number}.", "{girl} Vance went into {number}. I heard every word through the door."],
	"here": ["{girl} is right here with me. She's fine. She's loud, but she's fine.", "{girl} stays with me for now. Tell her father."],
	"floor": ["{girl}? I saw her on floor {floor}. She was running.", "{girl} was on floor {floor}. You could hear her from here."],
}
const SAW_NOTHING := ["{girl} Vance? No. I haven't seen her.", "No. I'd remember {girl}. She never stops talking."]
const GUARD_AT_DOOR := ["Vanguard Security! I'm here for {girl} Vance. Open the door, please.", "{girl}? It's me! Your father wants you home!"]
const GUARD_IS_REFUSED := ["Open this door! Mr. Vance won't forget this!", "They have the girl in there. I'm not leaving."]
const STANDS_TALL := ["Something is out there. Let it come.", "I heard it too. We don't hide in our own home.", "Stay calm. This floor is ours."]
const BESIDE_THEM := ["I'm right here, sir.", "Nobody comes through that door.", "All quiet in here."]
const LAMP_UP := ["There. More light. Ugly color, though.", "Purple. Who buys a purple lamp? At least it's bright."]
const HIDES := {ALICE: ["Ow! Who puts a chair there?", "I am being quiet! Mostly!"], KATHRINE: ["Shh, Kathrine. Shh! Oh no, I'm doing it again!", "I'm hiding! Nobody look!"]}
const IS_TAKEN_ALONG := {ALICE: ["Let go! I can walk by myself! My dad is going to be so mad at you!"], KATHRINE: ["Where are we going? I don't want to! I want my dad!"]}
const IS_FREE := {ALICE: ["Finally! Worst people ever. I'm going home!"], KATHRINE: ["I can go? Really? I'm going home! I'm going home!"]}

# --- his intercom -----------------------------------------------------------------------------------------------------------------------

const MENDS := ["Cheap wiring. I signed the bill for this thing myself.", "Red to red. How hard can it be?"]
const MENDED := ["There. It works. Now somebody is going to listen to me.", "It has a light again. Good."]
const NEEDS_SCRAP := ["The intercom is dead. I need wire. Anything with copper in it.", "One burnt wire, and I'm cut off from everybody. I need electrical scrap."]
const CALLS := {
	"police": {
		"girls": ["Police, this is Garret Vance in 2202. My daughter is out there. {girls}. Find her, and I'll make it worth your while!", "This is Vance on 22! {girls} ran off, and I want every officer you have looking for her!"],
		"home": ["Police, this is Garret Vance, Vanguard Security. I want an officer outside my door on 22.", "This is Garret Vance in 2202. How long do we have to wait for you people?"],
	},
	"army": {
		"girls": ["This is Garret Vance, chief financial officer of Vanguard Security. My daughter is missing. {girls}. Send your men down to 22!", "Vance, Vanguard Security, floor 22! You know my company! Find {girls} and get us out!"],
		"home": ["This is Garret Vance, Vanguard Security, floor 22, apartment 2202. We are alive. I expect to be picked up.", "Vance, Vanguard Security. Your command has my number. We are on 22, and we are waiting."],
	},
}
const ANSWERS := {
	"police": {
		"girls": ["Copy, Mr. Vance. If we see {girls}, we bring her in. Stay inside, and please stop shouting.", "We hear you, sir. {girls}, school uniform. We'll keep our eyes open. Lock your door."],
		"home": ["Copy, Mr. Vance. We're three people. Lock your door and stay quiet.", "We know who you are, sir. Nobody can stand outside your door. Stay inside."],
	},
	"army": {
		"girls": ["Copy, Mr. Vance. We have {girls} on the list. Stay in your apartment.", "Understood, sir. We'll look for {girls} on our way. Do not go out yourself."],
		"home": ["Copy, Mr. Vance. Command told us about you. Stay where you are.", "Good to hear your voice, sir. You're on our list. Stay inside."],
	},
}
const IS_HERE := ["Mr. Vance? {girl} is here with us. She's fine.", "Sir, we have {girl}. She's sitting right here."]
const NOBODY_THERE := ["Hello? Hello! Somebody pick up!", "Nobody. Of course. Nobody ever picks up."]

# --- all of them are back ------------------------------------------------------------------------------------------------------------------

const SHUTS := ["Both of you are home. That door stays shut now. Nobody goes out again.", "That's it. Everybody is here. I'm nailing it shut."]

const MUMBLES := {
	"father": ["I know people. I know a colonel. I'll call them again.", "Eleven years with that company, and not one of them calls back.", "Somebody is going to answer for this.", "This door cost forty thousand dollars. It had better hold."],
	"guard": ["Door, hall, stairs. Nothing.", "Double pay, he said. For a week like this.", "The girls are too loud. I told him.", "Nobody gets past me."],
}
const POST := ["Private floor. State your business.", "Mr. Vance's door is covered."]
const ROUND := ["Hall's clear.", "North side is quiet."]

# --- talking to the survivor ---------------------------------------------------------------------------------------------------------------

const FATHER := {start = [["owes_thanks", "thanks"], ["misses_two", "both"], ["misses_one", "one"], ["", "hello"]], nodes = {
	"hello": {says = ["{hello}"], answers = [
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "Are your daughters all right?", "to": "girls"},
		{"say": "What does Vanguard Security do?", "to": "company", "once": true},
		{"say": "Have you called anybody for help?", "to": "calls"},
		{"say": "Your intercom is broken. I have some scrap for it.", "to": "gets_scrap", "do": "gets_scrap", "if": "needs_my_scrap", "topic": "Trade"},
		{"say": "Have you seen that thing anywhere?", "to": "news"},
		{"say": "Keep your voices down in here.", "to": "loud", "once": true},
		{"say": "Come down to the police with me, all of you.", "to": "goes_down", "do": "moves_down", "if": "could_move_down", "topic": "Suggest"},
		{"say": "Take care."},
	]},
	"one": {says = ["{girl} is out there! She ran off, and nobody in this building lifts a finger!", "Have you seen my daughter? {girl}, in her school uniform. She ran off!"], answers = [
		{"say": "I'll look for {girl}.", "to": "looks", "topic": "Answer"},
		{"say": "What do I get if I bring {girl} back?", "to": "price", "topic": "Answer"},
		{"say": "Which way did {girl} go?", "to": "way"},
		{"say": "Have you called anybody for help?", "to": "calls"},
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "Your intercom is broken. I have some scrap for it.", "to": "gets_scrap", "do": "gets_scrap", "if": "needs_my_scrap", "topic": "Trade"},
		{"say": "Have you seen that thing anywhere?", "to": "news"},
		{"say": "That's not my problem.", "to": "cold", "do": "be_slighted", "once": true},
		{"say": "Take care."},
	]},
	"both": {says = ["Both of my girls are out there! Alice went up, Kathrine went down! Both of them!", "Alice and Kathrine ran off! In this building! With that thing in it!"], answers_of = "one"},
	"who": {says = "Garret Vance. Chief financial officer of Vanguard Security. The police know me, and the army knows me. Now you know me too."},
	"girls": {says = "{girls_are}"},
	"company": {says = "Guards, cameras, alarms. Half the banks in this city sleep well because of us. And I can't get one man up to floor 22."},
	"calls": {says = "{called}"},
	"news": {says = "{news}"},
	"loud": {says = "I talk how I talk. This is my home."},
	"looks": {says = "Good. Bring {girl} to this door, and you won't regret it."},
	"price": {says = "{offers}"},
	"way": {says = "{way}"},
	"cold": {says = "Not your problem. I'll remember that face.", ends = true, answers = []},
	"gets_scrap": {says = ["Finally somebody who is useful. Give it here.", "Copper. Good. I'll have it running in a minute."]},
	"thanks": {says = "{thanks}", answers = [
		{"say": "Come down to the police with me. Your daughters are safer there.", "to": "goes_down", "do": "moves_down", "if": "could_move_down", "topic": "Answer"},
		{"say": "Lock the door, and keep her inside.", "to": "stays_up", "do": "is_thanked", "if": "is_captain", "topic": "Answer"},
		{"say": "What did you say about a reward?", "to": "reward", "do": "gives_reward", "if": "!is_captain", "topic": "Answer"},
		{"say": "You don't owe me anything.", "to": "reward_anyway", "do": "gives_reward", "if": "!is_captain", "topic": "Answer"},
	]},
	"goes_down": {says = ["You brought her back. That's more than anybody else did for us. All right. We're coming with you.", "Your headquarters. Fine. Girls, get your things. We're moving."], ends = true, answers = []},
	"no_room": {says = "Your people have no room for us down there? Then we stay up here, behind a proper door."},
	"stays_down": {says = "I don't leave this apartment while one of my girls is out there. If she comes back, she comes back here."},
	"stays_up": {says = "She's not going anywhere. Thank you, Detective.", ends = true, answers = []},
	"reward": {says = "{reward}", ends = true, answers = []},
	"reward_anyway": {says = "Nonsense. A Vance pays. {reward}", ends = true, answers = []},
	"rewarded": {says = "{reward}", ends = true, answers = []},
}}
const FATHER_HELLO := ["Garret Vance. You know who I am.", "Yes? What is it? I'm waiting for a call.", "Not so close. And not so slow. What do you want?"]
const THANKS := ["{girl}! You brought me {girl}! I didn't think anybody in this building had it in them.", "You found {girl}. I have paid people a fortune for less than that."]
const REWARDS := ["This pistol belongs to the company. Forty rounds and two magazines. You've earned it.", "Take this. A pistol, two magazines, forty rounds. Use it on that thing."]
const REWARDS_AGAIN := ["Twice now. Take this. It's what I have left.", "Again. I'm in your debt. Take these."]
const OFFERS := ["A pistol. Forty rounds, two magazines. Company property, and nobody is going to ask.", "I have a pistol here, two magazines and forty rounds. Bring {girl} back, and it's yours."]
const OFFERS_COP := ["You're the police. It's your job. But bring {girl} home, and I'll do whatever you say. We'll even move in with you.", "Bring {girl} back, Detective, and we do this your way. All of us."]

const GUARD := {start = "hello", nodes = {
	"hello": {says = ["{hello}"], answers = [
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "Whom are you guarding?", "to": "whom", "once": true},
		{"say": "Where are the girls?", "to": "girls"},
		{"say": "Have you seen that thing anywhere?", "to": "news"},
		{"say": "Take care."},
	]},
	"who": {says = "{who}"},
	"whom": {says = "Mr. Vance and his daughters. Apartment 2202. Nobody goes in there without him saying so."},
	"girls": {says = "{girls_are}"},
	"news": {says = "{news}"},
}}
const GUARD_HELLO := ["Private security. Keep your hands where I can see them.", "This is a private floor. What do you want?", "Vanguard Security. Keep moving, please."]
const SEEN_AS := "Man in a black suit"
const GUARD_WHO := "%s. Vanguard Security. I look after the Vances."
const GUARD_SEARCHES := "I'm looking for %s right now. Mr. Vance sent me. If you see her, bring her to 2202."
const FATHER_SENT := "%s is out there. My men are looking for her, and I stay at the intercom. What are you doing to help?"
const GUARD_GIRLS := {"home": "Inside, both of them. You can hear them from here.", "out": "%s got past us. It won't happen twice."}
const GIRLS_ARE := {"home": "They're in here with me, and that's where they stay.", "out": "Would I be shouting at an intercom if they were all right? %s is out there!"}
const CALLED := {"never": "The intercom is dead. I can't call anybody. I need wire to fix it.", "soon": "I'm about to. They'll listen to me. They always do.", "nobody": "I called. Nobody picks up. Do you know what I pay in taxes?", "police": "The police answered. They told me to stay inside. That's all they ever say.", "army": "I had the army on the line. They know exactly who I am. We're on their list."}
const WAYS := {"up": "Up. She was shouting about the roof. My Alice never does anything halfway.", "down": "Down the stairs, to the police. That's what she said. Two floors, she said!", "both": "Alice went up to the roof. Kathrine went down to the police. I told them both to stay!"}

## With a daughter, face to face.
const GIRL := {start = [["is_back_home", "home"], ["comes_with_me", "along"], ["", "hello"]], nodes = {
	"hello": {says = ["{hello}"], answers = [
		{"say": "I'll take you home to your father.", "to": "comes", "do": "comes_home_with_me", "topic": "Answer"},
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "What are you doing out here?", "to": "why", "once": true},
		{"say": "Has anybody let you in?", "to": "doors"},
		{"say": "Have you seen that thing anywhere?", "to": "news"},
		{"say": "Keep your voice down!", "to": "loud"},
		{"say": "Here. Eat something.", "do": "take_food", "to": "thanks", "if": "player_has_food"},
		{"say": "Here is some water.", "do": "take_water", "to": "thanks", "if": "player_has_water"},
		{"say": "Be careful."},
	]},
	"along": {says = ["Are we there yet?", "Is it still far? I'm just asking!"], answers = [
		{"say": "Not far now. Stay behind me.", "to": "stays_behind"},
		{"say": "Quiet! It can hear us!", "to": "loud"},
		{"say": "You're on your own from here.", "to": "left", "do": "is_left_alone"},
	]},
	"home": {says = "{at_home}", answers = [
		{"say": "Stay inside this time.", "to": "stays_in"},
		{"say": "Have you seen that thing anywhere?", "to": "news"},
		{"say": "Take care."},
	]},
	"comes": {says = "{comes}", ends = true, answers = []},
	"comes_not": {says = "{comes_not}"},
	"stays_behind": {says = "Okay! I'm right behind you!", ends = true, answers = []},
	"left": {says = "What? You can't just leave me here!", ends = true, answers = []},
	"stays_in": {says = "{stays_in}", ends = true, answers = []},
	"who": {says = "{who}"},
	"why": {says = "{why}"},
	"doors": {says = "{doors}"},
	"news": {says = "{news}"},
	"loud": {says = "{loud}"},
	"thanks": {says = "{fed}"},
	"thanks_with": {says = "{fed}"},
}}
const HELLO := {
	ALICE: ["Finally! A person! Do you know how long I've been knocking?", "Hey! You! Do you live here? Can I come in?"],
	KATHRINE: ["Please don't be one of them. You're not one of them, right?", "Oh! Hi! You scared me! Can I stay with you?"],
}
const WHO := {ALICE: "Alice Vance. From 22. Yes, those Vances.", KATHRINE: "Kathrine. With a K, and no E in the middle. Kathrine Vance, from 22."}
const WHY := {ALICE: "Getting help! Somebody has to. My dad just yells at an intercom all day!", KATHRINE: "I want to go to the police. They're on 20. I thought it would be easy. It isn't easy."}
const DOORS := {"none": "Not one! I knocked at %d doors, and nobody lets me in!", "one": "I knocked at one door, and they told me to go away!", "some": "One did. The others think I'm that thing. Do I look like that thing?", "not_yet": "I've only just started knocking!"}
const LOUD := {ALICE: "I am quiet! This is me being quiet!", KATHRINE: "Sorry! Sorry. I talk when I'm scared. Sorry!"}
const COMES := {ALICE: ["Home? Ugh. Fine. But only because it's dark out here.", "Okay. You go first. And if Dad yells, you explain it."], KATHRINE: ["Really? You'd do that? Yes! Yes, please!", "Yes! Please! I want to go home!"]}
const COMES_NOT := {ALICE: "No way! I got this far, and I'm not turning around now!", KATHRINE: "But the police are so close! I can make it!"}
const HOME := {ALICE: "Yeah, yeah. I'm back. Say it.", KATHRINE: "I'm never going out there again. Never ever."}
const STAYS_IN := {ALICE: "No promises. Okay. Okay! I promise.", KATHRINE: "I will! I promise I will!"}
const FED := {ALICE: "For me? Okay. You're actually nice. Thanks.", KATHRINE: "Oh thank you! I'm so hungry I could eat a couch!"}
const HOME_AGAIN := {ALICE: ["Dad? I'm home! Don't yell!"], KATHRINE: ["Dad! Dad, I'm back! I'm back!"]}
const HAS_HER_BACK := ["{girl}! Oh, thank God. Come here. Are you hurt?", "{girl}! Never do that again. Never!"]
const LOSES_ME := {ALICE: ["Hello? Where did you go? Great. Just great!"], KATHRINE: ["Hello? Where are you? Don't leave me here!"]}

## Through the survivor's own door.
const DOOR := {start = "asks", nodes = {
	"asks": {says = "{knocks}", answers = [
		{"say": "Come in, quick. You can stay for a while.", "to": "comes_in", "do": "is_taken_in", "topic": "Answer"},
		{"say": "No. Go away.", "to": "denied", "do": "is_denied_here", "topic": "Answer"},
		{"say": "Who are you?", "to": "who"},
		{"say": "How do I know you're human?", "to": "human"},
		{"say": "Quiet! It can hear you!", "to": "loud"},
	]},
	"who": {says = "{who}"},
	"human": {says = "{human}"},
	"loud": {says = "{loud}"},
	"comes_in": {says = "{accepted}", ends = true, answers = []},
	"denied": {says = "{denied}", ends = true, answers = []},
}}
const HUMAN := {ALICE: "Because I'm Alice, and I'm cold, and I'm really annoyed! Would a monster be annoyed?", KATHRINE: "I don't know! How does anybody prove that? I have a library card!"}
