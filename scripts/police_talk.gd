class_name PoliceTalk
extends RefCounted
## What officers say: into halls, at doors, to those they bring in, to soldiers and to me. Short, and in the way they were
## taught. See Dialogue for how a tree works.

const CALLS := ["NYPD! Anybody on this floor, call out!", "Police! There is a checkpoint on floor 20! Come to us!", "NYPD! If you can walk, come out with your hands up!", "This is the police! You are not alone up here!"]
const KNOCKS := ["NYPD. Anybody inside?", "Police. Open the door. We have a safe floor.", "NYPD. Knock back if you can't talk."]
const KICKS := ["Police! Stand clear of the door!", "NYPD, coming in!", "Breaching. Watch the corner."]
const FINDS := ["Food. That goes in the locker.", "Got something.", "Bag it. We can use that."]
const COMES := ["NYPD! Stay where you are, we're coming to you!", "Police! I hear you! Keep talking!", "We're on our way! Don't move!"]
const EYES := ["Look into the light. Both eyes open. Good.", "Lamp on your face for a second. Don't turn away."]
const TAKES := ["NYPD. You hurt? No? Then stay behind me. We have a checkpoint on 20.", "Police. You're okay. We're walking to floor 20, you stay right behind me.", "You're coming with us. Checkpoint, floor 20. Light, food, a door that shuts."]
## On their own floor that is no question.
const BRINGS := ["Nobody walks around on this floor alone. You're coming with us. It's right down the hall.", "You can't stay out here. Base is down the hall. Stay behind me.", "Okay. You come with us now. There's food, and a door that shuts."]
const COMES_ALONG := ["The police. Oh, thank God. Yes. Yes.", "Okay. Okay. I'm right behind you.", "You're real? I'm coming. Don't walk so fast."]
## Nobody can tell these from the ones above.
const IT_COMES := ["Yes. Please. Take me with you.", "Okay. I'm right behind you.", "Thank you. I will come. Thank you.", "Police. Good. Where do we go?"]
## It works on a grille that was welded shut, see GrilleWatch.
const AT_THE_GRILLE := ["It's at the vent! It's coming through the weld! Guns up!", "The weld is going! On me, on the grille, now!"]
const READY_FOR_IT := ["On the grille. Nobody shoots until you see it.", "I have the grille. Stay back from it."]
## Whoever sits at the screens sees it on one of them.
const ON_CAMERA := ["It's on camera, {where}! {where}! Guns up!", "I have it on a screen. {where}. It's walking.", "Contact on the camera, {where}. Nobody goes there."]
const GONE_QUIET := ["It stopped. Keep your eyes on that vent.", "Quiet. It gave up. Or it wants us to think that."]
## At a door on floor 20 that they have the key for.
## Before they shoot a lock out. The gun is loud enough, so nobody shouts.
const BREACHES := ["Nobody answers. I'm breaching this door. Stand back.", "Breaching this door with the shotgun. Cover your ears.", "Shotgun on the lock. Stay behind me."]
const UNLOCKS := ["I have the key for this one.", "Super's keys. Quiet now.", "No kicking. It hears that."]
const REFUSES := ["No. I stay behind my own door.", "Everybody who went with somebody is dead. No."]
const LEAVES_THEM := ["Your choice. Floor 20, if you change your mind.", "Then lock it, and stay quiet. We'll come by again."]
const ARRIVES := ["Post, we have people. Coming in.", "Here we are. Sit down anywhere. You're safe.", "Checkpoint. Take a cot, drink something."]
const SETTLES := ["It's warm in here. It's really warm.", "Is that food? Can I?", "I'll just sit down. Just for a minute."]
const LOST_THEM := ["We lost one. Damn it. Keep moving.", "They're gone. Mark the hall."]
const DOUBTS := ["Hold it. You, stop right there. Say my name.", "Step away from us. Hands. Slowly. Show me your face."]
const SIGNALS := ["Flare is burning. Come on. Look this way.", "That's it. That's our signal. Somebody up there has to see it."]
const CLEARS := ["Desk is loose. Pull.", "Break the legs off, then it fits.", "Watch your hands.", "Take that end.", "Too loud. No other way.", "Next one. Keep going."]
const CLEARED := ["Stairs are clear. Weapons up.", "That was the last of it. We have a way up. So does everything else."]
## After a look into a room, and once every door of a floor is checked.
const DOOR_CLEAR := ["Nobody in here. Next one.", "Room's clear.", "Clear. Leave the door shut behind us.", "Nothing. On to the next door."]
const DOORS_DONE := ["That was the last door. Floor {floor} is checked.", "Every door on {floor} is checked. We know what's behind us now.", "Floor {floor} is done. Nobody comes at us from behind."]
const AT_STAIRS := ["Stairs are quiet.", "Nothing on the stairs. Holding.", "Post at the stairs. All quiet up there.", "If it walks down here, I'll see it first."]
const FLOOR_CLEAR := ["Floor is clear. Generator's running.", "Round's done. Lights are on, doors are shut.", "All four halls clear. Coming back in."]
const ENGINE_IS_OUT := ["Generator's out. We need it back up.", "Lost the generator. Everything else waits."]
const SCOUTS := ["Hall is clear. Marking it.", "Two exits. One dark corner. Got it.", "We could hold this one for a night."]
const MOVES_UP := ["Pack it up. We're moving. Two floors, then we dig in again.", "Post, patrol. We are moving up. Two floors. Stay on the radio."]
const SETS_UP := ["This will do. Two days. Nobody goes out alone.", "Post, patrol. New position. Come up to us, and come quietly."]
const NOTE := "We moved up. New position: {room}.\nWe stay there two days, then go on to the roof. Knock three times and say your name."
## On walls, for anybody who can read. The first ones hang there from before the furniture went onto the stairs.
const WALL_TITLE := "Notice from the police"
const FIRST_NOTE := "NYPD\n\nCome to {room}.\nOpen to everybody. Three officers, light, food, a door that shuts.\nTake the stairs down. Bring what you can eat. Come quietly.\n\nLt. N. Kowalski, NYPD"
const WALL_NOTES := ["NYPD. We are at {room}.\nIf you can walk, come to us. Light, food, a door that shuts.", "NYPD. We hold {room}.\nAnybody can come. Don't use the elevator. Don't shout. Knock three times.", "If you read this, you are not alone.\nPolice. We are at {room}. Bring food if you have some. Come anyway if you don't."]
const WALL_STAIRS := "The stairs down to us are free again."
const WALL_MOVES := "We move up every two days. Look for the next note."
const HANGS := ["Note is up. Somebody will read it.", "If anybody still walks here, they'll know where we are.", "Marked. Next hall."]
## Somebody stands in the checkpoint who came by themselves.
const WELCOMES := ["Hold it there. Hands where I see them. Okay. You're okay. Come in.", "NYPD. You came by yourself? Good. Door shut behind you.", "Slowly. Let me see your face. All right. You made it."]
const CAME := ["I read your note. On the wall. Is there still room?", "You're real. I didn't think you'd be real.", "I walked all the way. Please don't send me back up."]
const GIVES := ["There's room. Eat this. Sit down, stay away from the door.", "Here. Eat, drink. Then tell us what you saw up there."]
const HAS_NOTHING := ["There's room. We're out of food right now. We're looking.", "Sit down. No food today, but the door holds."]
const SENDS_AWAY := ["Not you. Turn around and walk.", "You don't come in here. Go."]
## The long gun is empty, and there is nothing left for it in their pockets.
const EMPTY := ["Shotgun's dry! Going to pistol!", "I'm out! Switching!", "No shells! Sidearm!"]
const TREATS := ["Patched up. I can walk.", "Kit. Hold this. Okay. Done.", "It's closed. Keep moving."]
const FOUND_IT := ["Here. Here! We have one!", "A flare. All that time it was up here."]
const BUSY := ["Not now! Get down!", "Clear the hall!", "Stay behind something!"]
const HAD_ENOUGH := ["Step back. I'm not asking twice.", "We're done talking. Move along."]
## They see me, know who I am, and come over.
const MEETS := ["Hey. I don't know you. Where do you live?", "Hold up. You're new to me. You from upstairs?"]
const MEETS_FOR := ["I want to know who is still up here. Which floor are you from?", "We keep a list of everybody who is left. Where do you live?"]
## The detective walks on while they come over. They try it again, see Greetings.FOR_DETECTIVE. What is called BOSS_ here and
## below is what the Lieutenant says, and the other one the troopers, see `by_rank`.
const IT_CAN_WAIT := ["Okay. Later, then, Detective.", "Sorry. I'll ask you later, Detective.", "It can wait. I think. Later, Detective."]
const BOSS_IT_CAN_WAIT := ["We're not done, Detective. I'll find you.", "Fine. But I need a word with you today, Detective.", "Go on, then. I'll catch you later, Detective."]
const ANSWERS := ["NYPD. Go ahead.", "Police. What do you need?"]
## The same to the detective.
const YES := ["Yes, Detective?", "Here, Detective."]
const BOSS_YES := ["What is it, Detective?", "Go ahead, Detective."]
## Somebody wrote down where a flare is, and they have just read it.
const READ_IT := ["Listen to this. One flare left, in the red locker on the roof.", "There is a flare on the roof. Red locker. And we have the card for that door."]
const MUMBLES := ["Central, this is the post on 20. Anybody copy?", "Post, patrol. Hall is clear.", "Floor plan says two more doors.", "One flare. There has to be one flare in this building.", "Eyes on the ceiling. Always the ceiling.", "Central, still holding. Still three of us."]
## A gun in my hands: at first, when it stays there, and when they know me. Then one that points at them, and once it does not any more.
const GUN_AWAY := ["Gun! Put it away. Slowly.", "Police. I see that gun. Put it away."]
const GUN_STILL := ["I said put it away.", "Last time I ask nicely. Put it away."]
const GUN_KNOWN := ["Keep that muzzle down around us.", "Finger off the trigger. Good."]
## One of their own with a gun in the hands, and what they say to somebody like that who aims at them.
const GUN_OF_COP := {
	"shotgun": ["A shotgun. Now you're overdressed.", "Is that a department shotgun? No. Don't tell me."],
	"mp5": ["Where did you get an MP5? They wouldn't give me one.", "That's nicer than what they gave us."],
	"p12": ["That's no service pistol. Does it shoot straight?", "Nice piece. Count your rounds."],
}
const JOKES := ["Detective? That's pointed at me.", "Is this a test, Detective? Please point it somewhere else.", "Please don't joke like that, Detective. I haven't slept."]
const BOSS_JOKES := ["Muzzle down, Detective. That's an order.", "Not funny, Detective. Point it somewhere else."]
const DROP_IT := ["Police! Lower the gun! Now!", "NYPD! Get that gun off us!"]
const DROP_IT_NOW := ["Lower it or I shoot!", "Last warning! Lower it!"]
const LOWERED := ["Good. Keep it down. Don't do that again.", "All right. Easy. Put it away."]
## While the furniture is still on the stairs.
const BLOCKED := ["A whole day of work on those stairs. Maybe less if everybody pulls.", "We won't make the roof. Not in time.", "We built it to keep them out. Good job, us.", "Central, stairs on 20 are blocked. We need a pickup from this floor."]
const SCARED := ["Something moved. Hold.", "Watch the vents.", "Quiet. Listen."]
const FEWER := ["Central, officer down. Anybody copy? Officer down.", "I'll get them out. I said I would.", "Post, this is patrol. Post? Come in."]

const ENGINE_EMPTY := ["No plug in it. That comes first.", "Generator's fine. The plug is gone."]
const ENGINE_MAKES := ["No plug. Give me the scrap, I'll make one.", "I can build one out of this. Watch the door."]
const ENGINE_MENDS := ["This one's only cracked. I can fix that.", "Broken plug, bit of solder. Watch the door."]
const ENGINE_WRECKED := ["It tore the generator apart. Give me an hour.", "Look at that. All right. An hour, and it runs again."]
const ENGINE_LOST := ["Torn to pieces. I need electrical scrap and a plug for that.", "It took the whole thing apart. Not without parts."]
const ENGINE_STOOD := ["Plug is in. Somebody switched it off.", "It only stopped. Stand by, I'll pull it."]
const ENGINE_RUNS := ["Generator is running. We have power on this floor.", "There. Power's up. Now the rest."]
const SETS_LIGHT := ["UV goes here. Give me an hour.", "This is the spot. Nobody trips over the cable.", "Stand's out. Now the cable. An hour, about."]
const LIGHT_STANDS := ["UV is up. Let it come.", "That one burns. Next.", "Light's up. Stay on our side of it."]
const NO_FIRST_AID := ["I can't patch anybody up. We're out of first aid.", "No bandages, no kits. I need first aid in here."]
const LOST_ME := ["Lost my partner. Going back to post.", "Partner is gone. I'm heading back."]

const HELLO := ["NYPD. Hands where I can see them. All right. You can put them down.", "Police. You live here? You hurt?"]
const AGAIN := ["You again. Good. Anything to report?", "Still on your feet. Good."]
const FRIEND := ["There you are. Good to see you.", "Look who it is. You need anything, you ask."]
const ONE_OF_US := ["Don't shoot. It's the detective.", "The detective's back.", "Detective. I'm glad you're here."]
const BOSS_ONE_OF_US := ["Guns down. That's our detective.", "You're back, Detective. Good."]
## A survivor from the police is an experienced detective: above the troopers, and below the Lieutenant.
const TO_DETECTIVE := ["Detective.", "Yes, Detective?", "Detective. What do we do now?", "Ready when you are, Detective.", "Detective. Just tell me what to do."]
const BOSS_TO_DETECTIVE := ["Detective.", "What is it, Detective?", "Talk to me, Detective.", "Detective. I hope you have good news."]
## What a trooper says to an order.
const ORDERED := {
	"goes": ["On it, Detective.", "Yes, Detective. I can do that.", "Okay. I've got this, Detective."],
	"fixes": ["I'll try, Detective.", "I've seen somebody do that. Give me some time, Detective."],
	"guards": ["Yes, Detective. Eyes open.", "I'll watch it, Detective. Nothing gets past me."],
	"stays": ["I stay right here, Detective.", "Okay. If I see it, I yell. Right, Detective?"],
	"follows": ["Coming, Detective.", "Right behind you, Detective."],
	"breaches": ["Breaching it, Detective. Step back from the door.", "I'll take the lock off, Detective. It'll be loud."],
	"uv": ["Right there. Got it, Detective. Takes an hour.", "On that spot, Detective. About an hour, I think."],
}
## To themselves. They have not been on the job for long.
const TROOPER_MUMBLES := ["Safety on. Safety off. On. Okay.", "They showed us none of this at the academy.", "Check the corner. Breathe. Check the corner.", "Don't mess this up. Don't mess this up.", "It's only a hall. It's only a dark hall."]
const BOSS_STAYS := ["I run this base, Detective. I don't walk behind you. Take a trooper.", "My place is here, Detective. If you need a hand, take one of the troopers."]
const BOSS_STAYS_ALONE := "There's nobody left to hold this base but me, Detective. I'm staying."

const ASKS := [
	{"say": "I'm hurt. Can you look at my wound?", "do": "looks_at_me", "to": "treats", "if": "may_look_at_me", "topic": "Ask"},
	{"say": "I found a signal flare. It's yours.", "do": "take_flare", "to": "flare_again", "if": "has_flare_for_us"},
	{"say": "How is the radio coming along?", "to": "repair", "if": "is_at_radio"},
	{"say": "I have the part for your radio.", "do": "take_radio_part", "to": "radio_part", "if": "has_radio_part_for_us"},
	{"say": "The person behind you is not human.", "do": "is_warned", "to": "warned_laughs", "if": "is_with_somebody"},
	{"say": "I have a part for you. For the lights.", "do": "take_part", "to": "part", "if": "has_part_for_us"},
	{"say": "Come with me.", "do": "comes_along", "to": "comes", "if": "may_come"},
	{"say": "Could you come with me, Lieutenant?", "police": "Could you come with me, Lieutenant?", "to": "boss_stays", "if": "is_my_superior", "once": true},
	{"say": "Go back to your post.", "do": "goes_back", "to": "goes_back", "if": "comes_with_me"},
	{"say": "Who are you?", "to": "who", "if": "!is_player_police", "once": true},
	{"say": "Are you looking for anybody in here?", "to": "vance", "if": "looks_for_vance", "once": true},
	{"say": "What do you need?", "to": "need", "if": "!has_flare_for_us"},
	{"say": "Have you seen that thing anywhere?", "to": "news"},
	{"say": "Is it safe at your checkpoint?", "to": "safe", "if": "!is_player_police", "once": true},
	{"say": "What are the violet lamps for?", "to": "lamps", "if": "knows_violet_lamps", "once": true},
	{"say": "About the UV lights.", "do": "about_lights", "to": "lamps", "if": "may_place_lights", "topic": "Tell"},
	{"say": "Is anybody coming to rescue us?", "to": "coming", "once": true},
	{"say": "Does your radio work?", "to": "radio", "if": "!is_at_radio"},
	{"say": "How do I get onto the roof?", "to": "roof", "once": true},
	{"say": "Why are the stairs blocked?", "to": "stairs", "if": "is_cut_off"},
	{"say": "Where do you take your people next?", "to": "plan", "if": "is_moving_up", "once": true},
	{"say": "Carry on.", "to": "", "if": "is_player_police"},
	{"say": "Stay safe, officer.", "to": "", "if": "!is_player_police"},
]

const FACE := {start = [["wants_me_in", "cell"], ["asks_about_gun", "gun"], ["finds_weapon", "weapon"], ["orders_me_down", "ground"], ["robs_me", "robs_me"], ["questions_me", "asks_me"], ["wants_papers", "papers"], ["", "hello"]], nodes = {
	"hello": {says = "{hello}", answers = ASKS},
	"who": {says = "{who}"},
	"treats": {says = ["Sit down. Let me see it.", "Show me. Sit."], ends = true, answers = []},
	"treats_not": {says = "Not you."},
	"treats_later": {says = "Not now. Stay behind me."},
	"treats_there": {says = "Nothing on me. Meet me at the storage."},
	"treats_nothing": {says = "I would. We're out of first aid. Bring me some, and I close it up."},
	"comes": {says = ["Yes, Detective. You lead, I cover.", "Right behind you, Detective.", "Okay. With you, Detective. Just tell me what to do."], ends = true, answers = []},
	"comes_later": {says = ["Not now. I have people behind me. Ask me once they're inside."]},
	"goes_back": {says = ["Yes, Detective. I'll be on the radio.", "Okay. Back to the base. Be careful, Detective."], ends = true, answers = []},
	"boss_stays": {says = "{boss_stays}"},
	"need": {says = "{need}"},
	"vance": {says = "{vance}"},
	"news": {says = "{news}"},
	"safe": {says = "{safe}"},
	"lamps": {says = "{lamps}"},
	"roof": {says = "{roof}"},
	"plan": {says = "{plan}"},
	"stairs": {says = "{stairs}"},
	"coming": {says = "{coming}"},
	"part": {says = "{part}"},
	"radio": {says = "{radio}"},
	"repair": {says = "{repair}", answers = [
		{"say": "Let me take over for a while.", "do": "lends_radio", "if": "may_lend_radio"},
		{"say": "What are you doing there?", "to": "repair_steps", "if": "is_soldering"},
		{"say": "What happens when it works?", "to": "repair_then", "if": "is_soldering", "once": true},
		{"say": "Something else.", "to": "repair_back"},
		{"say": "I'll leave you to it.", "to": "repair_leaves"},
	]},
	"repair_steps": {says = RadioTalk.STEPS},
	"repair_then": {says = RadioTalk.THEN},
	"repair_back": {says = ["Go ahead. I can listen while I work.", "Sure. What is it?"], answers_of = "hello"},
	"repair_leaves": {says = RadioTalk.LEAVES, ends = true, answers = []},
	"radio_part": {says = RadioTalk.BROUGHT},
	"flare_gun": {says = "Is that... Where did you find that? Do you know how long we've been looking? Do you know what you just did? No, wait. Don't go. The checkpoint has a shotgun and nobody to carry it. {gun} It's yours. You earned it."},
	"flare_again": {says = ["Another one? You're better at this than we are. Thank you.", "Two chances instead of one. I won't forget it."]},
	"warned_laughs": {says = ["They're in shock. You would be too. Leave them alone.", "I've heard that about eleven people this week. Ten of them were just scared.", "Look at them. They can hardly walk. Step aside, please."]},
	"warned_believes": {says = "You're sure? Get behind me. Now.", ends = true, answers = []},
	"warned_gone": {says = "Who? There is nobody behind me."},
}}

## Through a door, without seeing each other.
const DOOR := {start = "hello", nodes = {
	"hello": {says = ["NYPD. You all right in there? We hold floor {floor}. There is room.", "Police. We're bringing people to floor {floor}. Do you want to come?"], answers = [
		{"say": "How do I know you're the police?", "to": "proof", "once": true},
		{"say": "What do you need out there?", "to": "need"},
		{"say": "Have you seen that thing anywhere?", "to": "news"},
		{"say": "I'm staying here.", "to": "stays"},
	]},
	"proof": {says = ["You don't. Look through the peephole when we walk off.", "Shield 4471. You can't check that either. Fair enough."]},
	"need": {says = "{need}"},
	"news": {says = "{news}"},
	"stays": {says = ["Understood. Keep it locked. Floor {floor}, if that changes.", "All right. Don't open for anybody. Not even for us."], ends = true, answers = []},
}}


## What a trooper says, or what the Lieutenant says in the same place.
static func by_rank(one: Person, trooper: Array, boss: Array) -> Array:
	return boss if CopTalk.is_boss(one) else trooper


static func mumbles(one: Officer) -> String:
	if one.mind.sure_of(Mind.IT) > 0.15 or one.mind.fears(one.place) > 0.3:
		return SCARED.pick_random()
	if one._game.alife.people.any(func(other: Folk) -> bool: return other is Officer and not other.is_out() and one.mind.found.has("body folk:" + other.data.id)):
		return FEWER.pick_random()
	var duty := one.living() as Duty
	if duty and duty.is_cut_off() and randf() < 0.4:
		return BLOCKED.pick_random()
	if not CopTalk.is_boss(one) and randf() < 0.35:
		return TROOPER_MUMBLES.pick_random()
	var line: String = MUMBLES.pick_random()
	if one._game.alife.ascent.knows_locker and "flare" in line:
		line = "One flare. Red locker, on the roof. That is a lot of stairs."
	if one._game.alife.police_radio.stage == PoliceRadio.Stage.WORKS and line.begins_with("Central"):
		line = "Radio check. Loud and clear. Say that again: loud and clear."
	return at_home(one._game, line)


static func battle_cry(foe: Object) -> String:
	if foe is Mimic:
		return ["Contact! Light it up!", "There! On the wall! Fire!", "Contact front! Shoot it!"].pick_random()
	if foe is Parasite:
		return ["On the floor! Shoot it!", "Small and fast! Keep it off your face!"].pick_random()
	if foe is Convert:
		return ["Its face! Shoot it! Shoot it!", "That's not a person! Fire!"].pick_random()
	if foe is Folk and foe.shows_gun():
		return StopTalk.SEES_GUN.pick_random()
	return ["Police! Drop it!", "NYPD! Get on the ground!"].pick_random()


## What stands for the words in {}, on top of what everybody can say.
static func words(one: Officer) -> Dictionary:
	var likes := one.mind.opinions.of("player")
	var hello: String = (AGAIN if one.memory.met else HELLO).pick_random()
	if likes <= Opinions.DISLIKES:
		hello = "Keep your distance. I know what you did."
	elif one.is_player_police():
		hello = by_rank(one, TO_DETECTIVE, BOSS_TO_DETECTIVE).pick_random()
	elif likes >= Opinions.LIKES:
		hello = FRIEND.pick_random()
	elif one._game.looks_like_soldier() and not one.memory.met:
		hello = "Navy? Where is the rest of you? Do they know we're here?"
	if one.memory.get("knows_you", ""):
		hello = one.memory.knows_you
	var duty := one.living() as Duty
	var stays := not one._game.alife.ascent.has_begun()
	var needs := []
	var knows: bool = one._game.alife.ascent.knows_locker
	var radio := one._game.alife.police_radio
	if duty and duty.total("flare") == 0:
		var asks := "A signal flare. One is left in the red locker on the roof, and that is a long way up." if knows else "A signal flare. Nobody lands here without one on the roof, and we don't have one."
		needs.append("%s %s%s" % [asks, "With one in our hands we go up. We have the card for that door." if stays else "Bring me one and I get everybody off this roof.", "" if one._game.alife.custody.gave_gun else " Our spare shotgun is yours for it."])
	if duty and duty.needs_part():
		needs.push_front("A spark plug. The generator on this floor stands still, and that comes first. Two pieces of scrap metal and two of electrical scrap do as well.")
	if radio.needs_part():
		needs.insert(1 if duty and duty.needs_part() else 0, "A part for our radio. An RF power module. It receives, but it can't send. The spare is on 23, in the main maintenance room." if not radio.is_gone else "An RF power module for our radio. The spare on 23 is gone. Somebody has it.")
	if duty and duty.dark and not duty.needs_part():
		needs.append("Electrical scrap. The switches in the halls are burnt out, and it takes two pieces for each.")
	needs.append("Scrap metal, for the vents. And people. If you find anybody, send them to {floor}.")
	var has: bool = duty != null and duty.total("flare") > 0
	var ascent := one._game.alife.ascent
	var floor_now := str(home_floor(one._game))
	var moved := ascent.base != ""
	return {
		hello = hello,
		boss_stays = BOSS_STAYS.pick_random() if one._game.alife.alive().any(func(other: Folk) -> bool: return other is Officer and other != one) else BOSS_STAYS_ALONE,
		part = ["That goes straight into the generator. Thank you.", "That's our first job done. Good work."].pick_random() if duty and duty.is_engine_down() else ["We can use that. Thank you.", "That helps us get the halls lit. Good work."].pick_random(),
		floor = floor_now,
		vance = one._game.alife.important.tells(Important.POLICE),
		safe = ("For two days, yes. Then we move on. Somebody is awake at all hours." if moved else ["It has a door, a generator and somebody awake at all hours. Safer than your flat.", "Safest room between here and the street. Come down to 20 whenever you want."].pick_random()),
		lamps = _lamps(one),
		roof = _roof(one),
		stairs = _stairs(one._game),
		plan = "Up. Two floors, then two days of rest and looking around, then the next two. Slow is how we stay alive. On the roof we light the flare.",
		who = "%s, NYPD. %s" % [one.called, _who(one) if not moved else "We held the checkpoint on 20. Now we are on %s, on the way to the roof." % floor_now],
		need = " ".join(needs.slice(0, 2)).format({floor = floor_now}),
		radio = radio.words(),
		repair = RadioTalk.how_it_goes(one, radio),
		coming = radio.words() if radio.stage != PoliceRadio.Stage.BROKEN else ("We have a flare. It only counts on the roof, so we go up, two floors at a time." if has else "Not by themselves. The military is pulling back. A flare on the roof, or nobody lands. %s" % ("One is up there, in the red locker." if knows else "We don't have one.")) if stays else "We have a flare. On the roof we light it, and they land." if has else "They land for a flare on the roof and for nothing else. %s" % ("One is up there, in the red locker." if knows else "So we look for one."),
		gun = "Eight shells in it, and a few more." if one._game.alife.custody.gave_gun else "",
	}


static func _who(one: Officer) -> String:
	var runs_it := one._game.alife.quartermaster
	if runs_it.is_head(one):
		return "I run this base. The storage, the cells, who sleeps where. You need something, or you want to help, you talk to me."
	return "Emergency Service. We go out and bring people in. %s runs the base. For anything out of the storage, ask there." % runs_it.head().called


## How much of the furniture is left, in the hours that one of them would need for it.
static func _stairs(game: Game) -> String:
	var left := Building.POST_TAKES - game.building.post_work
	var how_long := "About %d hours of work for one, less if we all pull." % ceili(left) if left > 3.0 else "A few hours, then it is open."
	return "We did that, on the first night. Desks, lockers, all of it. Now we take it apart again. %s It's loud, and we won't make the roof in time." % how_long


static func _lamps(one: Officer) -> String:
	var what := "That's UV light. That thing turns around when it gets to one. It won't walk through."
	if not one._game.uv_lamps.lights.any(func(it: UvLamps.Light) -> bool: return it.is_fed()):
		return what + " They hang on the generator. No generator, no light."
	return what + " They hang on our generator, so that keeps running."


## With one of their own: where they stand, and where they should. The survivor can also do all of it.
static func lights(one: Officer) -> Dictionary:
	var uv := one._game.uv_lamps
	var back := func(line: String) -> Dictionary: return {says = line, answers_of = "hello"}
	var here := {say = "Put one here.", to = "", "if" = func() -> bool: return one._game.alife.orders.takes_orders(one) or one._game.alife.partners.has(one), do = light_here.bind(one)}
	if uv.by_me:
		return {says = "Those are yours. You put them up, we stay out of it.", answers = [
			here,
			{say = "You place them again.", to = "", do = func() -> Dictionary:
				uv.give_back()
				return back.call("Copy. We'll take it from here.")},
			{say = "Good.", to = "hello"}]}
	var up := []
	var answers := [here]
	for spot: String in UvLamps.SPOTS:
		var where: String = UvLamps.SPOTS[spot][3]
		if uv.light_at(spot):
			up.append(where)
		elif not spot in uv.asked:
			answers.append({say = "Put one %s." % where, police = "Set one up %s." % where, boss = "I'd put one %s, Lieutenant." % where, to = "", do = func() -> Dictionary:
				uv.suggest(spot)
				return back.call(["Good call. Takes an hour, then it burns.", "Makes sense. One of us moves it."].pick_random() if (one.living() as Duty).engine == "runs" else "Good call. As soon as the generator runs.")})
	answers.append({say = "I'll place all three myself.", to = "", do = func() -> Dictionary:
		uv.by_me = true
		return back.call("All yours. An hour each, and mind the cable. What isn't up lies in the storage.")})
	answers.append({say = "Leave them where they are.", to = "hello"})
	return {says = ("Right now: %s. You want one somewhere else?" % ", ".join(up)) if up else "None of them is up yet. Where would you put them?", answers = answers}


## Right where the survivor stands. When all of them are in use, they ask which one moves.
static func light_here(one: Officer) -> Dictionary:
	var uv := one._game.uv_lamps
	var orders := one._game.alife.orders
	var trouble := uv.trouble_here()
	if trouble:
		return {says = trouble, answers_of = "hello"}
	var goes := func(light: UvLamps.Light) -> Dictionary: return {says = orders.take(one, "uv", light), ends = true, answers = []}
	var those := uv.to_choose([one])
	if those.is_empty():
		return goes.call(null)
	return {says = OrdersTalk.UV_WHICH, answers = those.map(func(light: UvLamps.Light) -> Dictionary:
		return {say = "The one %s." % uv.where(light), police = "Take the one %s." % uv.where(light), to = "", do = goes.bind(light)}) + [{say = "None of them.", to = "hello"}]}


## The door up there reads a card, and one of them has it.
static func _roof(one: Officer) -> String:
	var game := one._game
	if game.building.roof_open:
		return "The door is open. We left it that way. Go."
	var has_flare: bool = one.living() is Duty and (one.living() as Duty).total("flare") > 0
	var next := "Not that anybody gets up there from here. Not before the stairs are clear." if one.is_cut_off() else "When we go up, that door stays open behind us." if has_flare else "Find us a flare, and we open it for everybody."
	if one.pack.has(Ascent.CARD):
		return "With a keycard. I carry the only one, and it stays on me. %s" % next
	for other: Folk in game.alife.alive():
		if other is Officer and other.pack.has(Ascent.CARD):
			return "With a keycard. %s carries the only one. %s" % [other.called, next]
	return "With a keycard. We had one. Whoever had it is lying somewhere in this building."


static func home_floor(game: Game) -> int:
	return game.building.floor_of(Building.place(game.alife.ascent.home())) if game.alife.ascent.home() else 20


## Lines that name the floor where they are, wherever that is by now.
static func at_home(game: Game, line: String) -> String:
	var number := home_floor(game)
	return line if number == 20 else line.replace("There is a checkpoint on floor 20", "We are on floor 20").replace("We have a checkpoint on 20", "We have a safe room on 20").replace("Checkpoint, floor 20.", "Floor 20.").replace("20", str(number))


## An officer and a soldier.
static func with_soldier(game: Game, one: Civilian, man: Soldier) -> Array:
	var others: Array = game.alife.alive().filter(func(who: Folk) -> bool: return who is Officer and who.mind.senses.since(one.id_of()) < INF or who == one)
	var known := one.mind.senses.last_known(Mind.IT)
	var all := [[one, "NYPD! Friendly, friendly! We hold floor %d." % home_floor(game)], [man, ["\"Navy. Good to see you. How many are you?\"", "\"Task Force Bataan. What is your strength?\""].pick_random()],
		[one, "%s. And whoever we find." % ["Just me", "Two of us", "Three of us"][clampi(others.size() - 1, 0, 2)]]]
	if known:
		all.append([man, "\"Any contact?\""])
		all.append([one, FolkTalk.told(game, known, one.place)])
		all.append([man, "\"Copy. Keep a light on it. It does not like that.\""])
	else:
		all.append([man, "\"Copy. Keep them quiet and keep them together. We take your people out with us.\""])
	return all
