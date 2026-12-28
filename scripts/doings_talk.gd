class_name DoingsTalk
extends RefCounted
## All words for "What are you doing?". See Doings for who says what.
## {to} is where they go ("to 2404", "home"), {in} where they are ("in 2404", "in here"), {who} somebody else's first name.

const ASKS := "What are you doing?"

## Deeds: on the way there, at it, and what they say to somebody they don't quite trust. A new Deed without a line here is
## only called busy, and dev/doings.tscn says so.
const DEEDS := {
	"search": ["Going {to}. There might be food.", "Looking for food {in}.", "Looking for food."],
	"pick_up": ["Going {to}. I saw something there I can use.", "Picking something up.", "Looking for things I can use."],
	"strip_body": ["There's somebody dead {in}. I want to see what they had on them.", "Going through their pockets. They don't need it any more.", "Looking for things I can use."],
	"bag_body": ["There's a body {in}. Somebody has to get it out of there.", "Putting them in a bag. It keeps the smell in.", "Getting rid of a body. Don't ask."],
	"drink": ["Getting water. {To}.", "Filling a bottle.", "Getting water."],
	"candle": ["Going {to} to light a candle.", "Lighting a candle. I can't sit in the dark.", "Lighting a candle."],
	"by_candle": ["Going to sit by my candle.", "Sitting by the candle. It's all the light I have.", "Staying near the light."],
	"lights_out": ["Turning the lights off before I sleep.", "Putting the lights out.", "Going to bed."],
	"set_light": ["Going {to}. I have a lamp that runs on batteries.", "Setting up a light. I want to see what comes.", "Seeing to my lights."],
	"take_light": ["Going {to}. I left a good lamp there.", "Taking my lamp with me. I need it.", "Getting a lamp of mine."],
	"mad_screams": ["I have to let it out.", "They have to hear me.", "I have to let it out."],
	"mad_stabs": ["I know what they are. All of them.", "Stay where I can see you.", "I know what they are."],
	"mad_bangs": ["It's in my head.", "One more. Then it stops.", "It's in my head."],
	"mad_writes": ["I have to write it down.", "Writing. If I stop I forget.", "I have to write it down."],
	"mad_worships": ["It's hungry. I'm bringing it something.", "Quiet. It listens.", "It came to save us."],
	"mad_accuses": ["I'm looking for one of them.", "One of us isn't who they say.", "One of us isn't who they say."],
	"mad_hoards": ["I need more light.", "Don't touch the candles. They're mine.", "I need more light."],
	"mad_whispers": ["Somebody is waiting for me.", "Shh. We're talking.", "Somebody is waiting for me."],
	"take_own": ["Getting something out of my drawer.", "Getting something I need."],
	"store": ["Taking food {to}.", "Putting food away.", "Going home."],
	"fetch": ["Going {to} to eat something.", "Getting something to eat.", "Going home."],
	"board_up": ["Going {to}. I want that door shut for good.", "Boarding up the door.", "Closing a door."],
	"scout": ["Having a look at another flat. {To}.", "Seeing if I could live here.", "Looking around."],
	"move": ["Moving. {To}.", "Packing. I'm moving out.", "Moving some things."],
	"bring": ["Going back {to} for my things.", "Packing the rest of my things.", "Moving some things."],
	"claim": ["Going {to}. Nobody uses that flat any more.", "Looking through this flat. Nobody uses it.", "Looking around."],
	"leave_word": ["Going {to}. I wanted to leave you a note.", "Leaving you a note. I live somewhere else now.", "Leaving a note."],
	"go_home": ["Going home. The soldiers told me to.", "I'm home. Like the soldiers said.", "Going home."],
	"call_out": ["Going {to}. I want to know if anybody is left there.", "Calling. Maybe somebody answers.", "Looking for people."],
	"lead_away": ["Walking somebody {to}. None of your business.", "Having a word with somebody.", "Walking around."],
	"guard_girl": ["Going {to}. Somebody waits there.", "Watching somebody. She is fine.", "Staying in."],
	"ask_ransom": ["Going {to}. I have to talk to a rich man.", "Talking business.", "Talking to a neighbor."],
	"fetch_ransom": ["Going {to}. Somebody left something for me.", "Picking up what is mine.", "Picking something up."],
	"pay_ransom": ["Carrying food {to}. They have the girl.", "Paying for the girl. That's all I can say.", "Bringing something to somebody."],
	"beg": ["Going {to}. I have to ask somebody for food.", "Asking for food.", "Looking for food."],
	"plead": ["Looking for somebody who has food or water left.", "Asking for something to eat or drink.", "Looking for food and water."],
	"ask_soldiers": ["Going to the soldiers. Maybe they have food.", "Asking the soldiers for help.", "Going to the soldiers."],
	"take_tag": ["One of ours is dead {in}. I'm going back for the dog tag.", "Taking the dog tag. It goes home.", "Going back for one of ours."],
	"tend": ["Going {to}. Somebody there is hurt.", "Looking for somebody who is hurt.", "Looking after somebody who is hurt."],
	"mourn": ["Somebody died {in}. I want to go there.", "Saying goodbye.", "Leave me alone for a moment."],
	"swap": ["Going {to}. I have something to trade.", "Trading.", "Trading."],
	"bin_trash": ["Taking my rubbish to the bin.", "Throwing some things away.", "Throwing some things away."],
	"tidy": ["Going to tidy up a bit.", "Tidying up. I still live here.", "Tidying up."],
	"mop": ["There's blood {in}. I want it gone.", "Mopping up blood. I can't look at it any more.", "Cleaning the floor."],
	"assign_cleaning": ["Going to ask somebody to clean up.", "Asking for a hand with the cleaning.", "Asking for a hand."],
	"clean_duty": ["Cleaning duty. I'm starting {in}.", "Cleaning duty. The Lieutenant asked me.", "Cleaning. For the police."],
	"guest": ["Coming to your place. You asked me to.", "Visiting you.", "Visiting you."],
	"visit": ["Going to see somebody. I can't sit alone all day.", "Looking for somebody to talk to.", "Going to see somebody."],
	"watch": ["Going {to}. I said I'd keep watch for you.", "Keeping watch. For you.", "Keeping watch."],
	"gear_for_police": ["Going {to}. I'm putting up a camera for the police.", "Putting this up for the police. Then they see the hall.", "Putting up a camera for the police."],
	"hold_up": ["Going {to}. Somebody there owes me.", "Business. Keep walking.", "Business. None of yours."],
	"look_for": ["Going {to}. I'm looking for that thing for you.", "Looking for something for you.", "Looking for something for you."],
	"look_around": ["Going {to}. I want to know what's out there.", "Having a look around.", "Looking around."],
	"board": ["Going to a computer. I want to read the message board.", "Reading the message board.", "Going to a computer."],
	"clear_way": ["Going to the furniture on the stairs. I want it gone.", "Getting this furniture off the stairs.", "Going to the stairs."],
	"light": ["Going {to}. I have to do something about the light.", "Seeing to the light.", "Seeing to the light."],
	"let_light_in": ["Letting some light in. I can't see a thing in here.", "Letting some light in.", "Letting some light in."],
	"power": ["Going to the hall switch. I want the power back.", "Trying to get the power back.", "Trying to get the power back."],
	"mains": ["Going up to the main power. It's broken.", "Repairing the main power.", "Trying to get the power back."],
	"gather_engine": ["Looking for somebody who comes to the generator with me.", "Asking the neighbors to come to the generator.", "Looking for company."],
	"engine": ["Going to the generator. I want light on this floor.", "Trying to get this generator to run.", "Trying to get the power back."],
	"find_plug": ["Going {to}. I need parts to get the power back.", "Looking for parts to get the power back.", "Looking for a spare part."],
	"open_to_engine": ["There's something in the way to the generator. I want it gone.", "Clearing the way to the generator.", "Trying to get the power back."],
	"take_plug": ["Going to a generator. I need its spark plug more than they do.", "Taking the spark plug out.", "Just looking at the generator."],
	"pick_door": ["Going to a locked door.", "Working on this lock.", "Trying a door."],
	"leave": ["Leaving. I was told to stay away from here.", "Staying away from there, like I was told.", "Leaving."],
	"pack": ["Going {to} to pack. I have to leave.", "Packing. I have to leave.", "Packing."],
	"look_for_way": ["Going {to}. I'm looking for a way out of this building.", "Looking for a way out of this building.", "Looking for a way out."],
	"scout_ahead": ["Going ahead {to}. I want to see if it's safe.", "Checking if it's safe here.", "Looking around."],
	"open_way": ["Going {to}. Something blocks the way.", "Getting this out of the way.", "Clearing the way."],
	"get_there": ["Going {to}. They say there's help.", "Waiting for help.", "Looking for a way out."],
	"light_flare": ["Going {to}. I have a flare.", "Lighting a flare.", "Looking for a way out."],
	"seek_flare": ["Going {to}. I need a signal flare.", "Looking for a signal flare.", "Looking for something."],
	"warn": ["Going home to the intercom. I saw it. The others have to know.", "Warning the others over the intercom.", "Going home."],
	"family_search": ["Going {to}. My daughter is out there.", "Looking for my daughter. What does it look like?", "Looking for my daughter."],
	"guard_near": ["Going to stay with the Vances.", "Watching over the Vances.", "Watching over the Vances."], "family_uv": ["Going to set up another lamp.", "Setting up a lamp. It gets too dark in here.", "Setting up a lamp."], "is_led": ["They won't let me go home!", "They won't let me go home!", "They won't let me go home!"],
	"guard_search": ["Going {to}. One of the Vance girls ran off.", "Looking for a girl in a school uniform. Have you seen her?", "Looking for the Vance girl."],
	"family_mend": ["Going to fix that intercom.", "Fixing the intercom.", "Fixing the intercom."], "family_call": ["Going to call for help.", "Calling for help. Quiet!", "Calling for help."],
	"family_shut": ["Going to shut that door for good.", "Nailing the door shut.", "Nailing the door shut."], "guard_family": ["Going back to my post outside 2202.", "Standing guard. Nobody goes in to the Vances.", "Standing guard outside 2202."],
	"guard_halls": ["Walking floor 22.", "Checking the halls of floor 22.", "Checking the halls."],
	"run_on": ["Going {to}! Come with me or don't!", "Looking for somebody who opens a door!", "Looking for a place to stay!"], "ask_shelter": ["Trying the next door!", "Knocking! What does it look like?", "Asking somebody to let me in!"],
	"hides_out": ["Staying here for a while.", "Staying here for a while. It's so boring!", "Staying here for a while."],
	"stand_watch": ["Going {to}. I'm on watch.", "Keeping watch. Nobody comes past me without a word.", "I'm on watch."],
	"guard_round": ["Walking my round.", "My round. Every door, every night.", "Walking my round."],
	"check_in": ["Going to check in with the officers.", "Checking in with the officers.", "Checking in with the police."],
	"police_job": ["Going {to}. The officers asked me to.", "A job for the officers.", "Something for the police."],
	"bring_to_police": ["Bringing something to the officers.", "Handing this over to the officers.", "Something for the police."],
	"breach": ["Going to shoot a lock out, like you asked.", "Shooting this lock out. Stand back.", "Opening a door the loud way."],
	"order_patrol": ["Going {to}. I'm walking the floor for you.", "Walking the floor for you. All quiet so far.", "Walking the floor for somebody."],
	"order_scout": ["Going {to}. You wanted to know what's there.", "Looking around for you. Quiet.", "Looking around for somebody."],
	"order_bag": ["Going to take that body away, like you asked.", "Taking this body away, like you asked.", "What you asked me to do."],
	"order_loot": ["Going {to}. You asked me to get something.", "Getting this for you.", "What you asked me to do."],
	"order_put_by": ["Bringing your things {to}.", "Putting your things away.", "What you asked me to do."],
	"order_sweep": ["Going {to}. I look who is in there.", "Looking who is in here. Stay behind me.", "What you asked me to do."],
	"order_stack": ["Going to that door, like you asked.", "Waiting until this door is open. Then we go in.", "What you asked me to do."],
	"order_knock": ["Going to knock at that door, like you asked.", "Knocking. Quiet for a second.", "What you asked me to do."],
	"order_find": ["Going {to}. You asked me to look.", "Looking through the drawers, like you asked.", "What you asked me to do."],
	"order_engine": ["Going to the generator, like you asked.", "Working on the generator.", "What you asked me to do."],
	"order_board": ["I'm about to board up that door, like you asked.", "Boarding up the door, like you asked.", "What you asked me to do."],
	"order_look": ["Looking why it's dark.", "Looking why it's dark.", "Looking why it's dark."],
	"order_switch": ["Getting the light.", "Getting the light.", "Getting the light."],
	"order_cell": ["I'm taking this one to a cell.", "Bringing a prisoner down for you.", "I brought your prisoner to the cells."],
	"order_uv": ["Getting the UV light, like you asked.", "Setting up the UV light, like you asked.", "What you asked me to do."],
	"order_back": ["Coming back to you.", "Waiting for you.", "Coming back to you."],
}
## The same for officers, where they would put it another way. The third is not needed: they say it, or refuse.
const POLICE_DEEDS := {
	"ask_family": ["Going {to} to ask about the Vances.", "Asking about the Vances.", "Looking for the Vances."],
	"check_family": ["Going {to} to look after the Vances.", "Looking after the Vances.", "Looking after the Vances."],
	"tend": ["Heading {to}. Somebody there is hurt.", "Looking after somebody who is hurt."],
	"search": ["Heading {to} for supplies.", "Searching for supplies."], "supply": ["Heading {to} for supplies.", "Searching for supplies."],
	"store": ["Taking supplies back.", "Stocking up."], "deposit": ["Taking supplies back to the locker.", "Stocking the locker."], "kit_up": ["Getting tools from the locker.", "Getting tools."],
	"escort": ["Taking somebody to our checkpoint.", "Making sure everybody is inside."], "collect": ["Picking somebody up {in}.", "Taking them to our checkpoint."],
	"report": ["Heading to the soldiers.", "Talking to the soldiers."], "assist": ["Heading to the soldiers. We work with them now.", "Backing up the soldiers."],
	"guard_flight": ["Heading up to the helicopter.", "Guarding the helicopter."], "await": ["Heading up. A helicopter should come.", "Waiting for the helicopter."],
	"secure": ["Heading to the hall switch. Part of the floor is dark.", "Fixing the power."], "start_engine": ["Heading to the generator.", "Working on the generator."], "mend_mains": ["Heading up to the main electrical room.", "Repairing the main power."],
	"base_light": ["We have power. I'm switching the lights on.", "Switching the lights on."], "set_uv": ["Moving one of our UV lights.", "Setting up a UV light. Takes an hour."], "set_gear": ["Putting up a camera, or a sensor. Whatever we have left.", "Setting this up. Then we see who walks by."], "pin_map": ["Going to the map. There is something to mark.", "Marking where it was seen."], "ask_gear": ["Going to ask somebody to put up a camera for us.", "Asking for a hand with a camera."], "watch_screens": ["Going to the control room. My turn at the screens.", "Watching the cameras."],
	"bin_trash": ["Taking the rubbish out. Kitchen.", "Throwing this out."], "tidy": ["Going to clear up a bit. It looks like a dump in here.", "Clearing up. Nobody else does."],
	"mop": ["There's blood on our floor. I'm getting the mop.", "Mopping up blood."], "assign_cleaning": ["Going to find somebody who can clean up in here.", "Asking somebody to clean up."],
	"toilet": ["Going to the bathroom. Upstairs.", "Give me a minute."],
	"wash": ["Going up for a shower. Three minutes.", "Taking a shower. Three minutes."],
	"weld": ["Going to weld a vent shut. That's where it comes from.", "Welding this vent shut."], "hang_note": ["Putting up a note, so people find us.", "Putting up a note, so people find us."],
	"guard_stairs": ["Going to the stairs. My turn to stand guard.", "Guarding the stairs."], "walk_floor": ["Walking a round of our floor.", "Walking a round of our floor."], "ask_help": ["Going to ask somebody to look for food for us.", "Asking for help with the food."],
	"sound_off": ["Heading {to}. Checking for survivors.", "Checking for survivors."], "knock": ["Going door to door {in}.", "Going door to door."], "check_doors": ["Checking every door before we go farther up.", "Checking this door. Then the next one."],
	"breach": ["Going to breach that door.", "Breaching this door. Stand back."],
	"clear_post": ["Heading to the furniture on the stairs.", "Clearing the stairs."], "clear_stairs": ["Heading to a locked gate.", "Opening this gate."],
	"signal": ["Heading {to} with a flare.", "Lighting a flare."],
	"scout_route": ["Scouting ahead. {To}.", "Checking the way up."], "move_up": ["We're moving up. {To}.", "Setting up here."], "catch_up": ["Catching up with the others.", "Setting up here."],
	"clear_radio_way": ["Heading to the stairs. We need a radio part from floor 23.", "Clearing the stairs to floor 23."], "force_store": ["Heading {to}. The part for our radio is behind a steel door.", "Forcing a steel door."], "fetch_part": ["Heading {to} for the radio part.", "Looking for the radio part."],
	"fit_part": ["Taking the part to our radio.", "Putting the part into our radio."], "repair_radio": ["Going to work on our radio.", "Repairing our radio."], "call_radio": ["Going to call the ship.", "Calling on the radio."], "hold_post": ["Going home. The soldiers are coming to us.", "Waiting for the soldiers."],
	"hang_rope": ["The stairs are down. I'm bringing a rope.", "Hanging a rope."], "open_roof": ["Heading to the roof door.", "Opening the roof door."],
	"look_around": ["On patrol. {To}.", "On patrol."],
}
## Leaving because of the gas of the dead, and not because somebody told them to.
const GAS := {"leave": "Getting away from that smell. You can't breathe there.", "pack": "Packing. I can't breathe in here any more."}
const BUSY := "Something I have to finish."
const HUNGER := {"starving": " I'm starving.", "hungry": " I'm hungry."}
const FOR_FOOD := ["search", "fetch", "beg", "plead", "ask_soldiers", "strip_body"]

## Everything else that people can be at. Two lists where officers put it another way.
const FOLK := {
	"meets": ["I saw you. I wanted to talk."],
	"sleeps": ["Sleeping. Until you came."], "eats": ["Eating."], "drinks": ["Having some water."],
	"home": ["Staying in. It's safer.", "Resting. It's quiet right now."], "boarded": ["Staying behind this door. I'm not going out there."], "no_home": ["Resting for a moment."],
	"goes_home": ["Going home."], "roams": ["Walking around. I want to see who's still here."], "looks": ["I noticed something. I want to know what it was."],
	"loots": ["Looking for food."], "hunts": ["Looking for somebody."], "hides": ["Hiding. Keep your voice down."], "flees": ["Getting away from here. You should too."], "fights": ["What does it look like?"],
	"with": ["I'm with {who}. We stay together."], "chats": ["Talking to {who}."],
	"follows": ["Following you. You go first."], "waits": ["Waiting for you."], "keeps_watch": ["Keeping watch here, like you asked."],
	"escorted": ["Going up with the soldiers. Blood test first, then the helicopter."], "line": ["Waiting for my blood test."], "result": ["Waiting for my blood test. The result takes an hour."], "clean": ["My blood is clean. Now I wait for the helicopter."], "fire": ["Waiting for my flight out."],
	"locked_up": ["Sitting in a cell. I have no ID. They let me out in {hours}."], "looked_at": ["Sitting in a cell. New people have to. They let me out in {hours}, if my face stays like this."], "led_first": ["They're taking me to a cell. Only for a few hours, they say."], "led": ["They're taking me to a cell. I have no ID."], "listed": ["Waiting for the soldiers. They know where I live."],
	"custody": ["Going with {who}. There's a police checkpoint downstairs."], "thinks": ["Nothing right now. Thinking about what to do next."],
}
const POLICE := {
	"grille": ["Watching that vent. Something is coming through."], "asks_id": ["Checking your ID."], "cell": ["Going to look after somebody in the cells."],
	"home": ["Holding this floor."], "boarded": ["Holding this floor."], "no_home": ["Taking a short break."], "goes_home": ["Heading back to the others."],
	"roams": ["On patrol."], "looks": ["Checking something I noticed."], "with": ["Backing up {who}."], "thinks": ["Nothing right now. Waiting for the next job."],
	"sleeps": ["Sleeping. I was."], "loots": ["Searching for supplies."], "follows": ["Covering you. You go first."],
}
const TREATS := ["Treating {who}.", "Going to treat {who}."]
const TREATS_ME := "Looking after you. Hold still."
const TREATED := "Getting patched up by {who}."

const MILITARY := {
	"eats": "Eating.", "drinks": "Drinking.", "reads": "Off shift. Reading.", "sleeps": "Sleeping. I was.", "tests": "Checking a blood test.",
	"wounded": "Looking after {who}. Stay back.", "covers_wounded": "{who} is wounded. I'm covering.",
	"ropes": "Rigging the ropes. That's how we get people up.", "engine": "Getting the generator running.", "box": "Repairing the hall switch.",
	"trail": "Following tracks. I want to know who made them.", "noise": "Checking a noise.", "with_you": "Covering you. Keep moving.",
	"check": "Checking who you are.", "escort": "Taking you to the helicopter.", "boards": "Getting on the helicopter. We leave now.", "holds_you": "Holding you here until we know who you are.",
	"packs": "Heading up. The helicopter leaves soon.", "brings": "Taking {who} up to the helicopter.", "covers": "Covering {who}.", "breaks": "Getting through what blocks the hall.",
	"to_police": "NYPD on 20 called for help. We're going down to them.", "with_police": "Holding this floor with NYPD.", "to_others": "Going back up to my team.", "brings_police": "Bringing NYPD up to the helicopter.",
	"sets_up": "Setting up our camp.", "stacks": "Setting up the checkpoint.", "scouts": "Scouting. We want to know the way before we move.", "door": "Checking that door for survivors.",
	"hive": "Clearing the nest on this floor. Stay back.", "searches": "Searching floor {floor} for survivors.", "back": "Heading back. This floor is done.",
	"tests_people": "Blood tests. One at a time.", "guards": "On guard until {until}.", "off": "Off shift. Resting.", "bed": "Off shift. About to get some sleep.",
}
const PILOT := {
	"loads": "Packing supplies for the others.", "down": "Bringing supplies down.", "there": "Handing out supplies. Then I go back up.", "up": "Going back up to my helicopter.",
	"repairs": "Repairing the helicopter. Without it nobody leaves.", "fire": "Lighting the fire.", "checks": "Checking the helicopter.",
	"alone": "Waiting for my team.", "reads": "Taking a break.", "guards": "Guarding the helicopter. Without it nobody leaves.",
}

const REFUSES := ["What's it to you?", "None of your business."]
const REFUSES_OFFICIAL := ["That's not your concern.", "Our job. Move along."]
## Of somebody who is up to something, or wants the survivor to know nothing.
const LIES := ["Nothing. Going home.", "Just stretching my legs.", "Looking for a neighbor. Nothing else."]
## What only looks like a person, by what it is at.
const CONVERTS := {
	"": ["I'm just walking home.", "Nothing much. What are you doing out here?", "I'm looking for something to eat."],
	"BEGS": ["I'm looking for help. A woman is hurt."], "COMES": ["I was looking for somebody to help me."], "KNOCKS": ["I'm knocking on doors. Nobody else opens."], "OUTSIDE": ["I'm waiting for you to come out."],
	"LEADS": ["I'm showing you where she is. It isn't far."], "STAYS": ["I'm keeping you company. It's safer with two people."], "WAITS": ["I'm waiting for my blood test."], "GOES_ALONG": ["They asked me to come along, so I'm going with them."],
}
const TURNED := ["We're taking people out of the building. You can come with me.", "I'm looking for people who are still in here."]
