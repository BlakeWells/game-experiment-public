class_name SoldierTalk
extends RefCounted
## What the two soldiers and the pilot talk about. See Dialogue for how to read it, and Soldier for the conditions and
## deeds.
##
## Task Force Bataan, the Joint Maritime Evacuation Command: what is left of the Atlantic Fleet lies in New York Harbor around
## the USS Bataan, LHD-5, which is command post, helicopter base and quarantine hospital at once. The checkpoints around
## Manhattan fell, and nobody sweeps the city any more. The ship watches the skyline for flares and sends one MH-60S
## Knighthawk with three people.
## LT Alma Reyes, Navy, callsign Valkyrie-Two, flies it, holds the searchlight and minds the time. HM1 James Rynn, Navy, the
## corpsman, leads on the ground. His Marine battalion died at the Hudson crossings. PFC Conner Wells, Marines, goes in
## first and is proud of it.
##
## How they talk: they are professionals. An order, a question or a fact in one to three short sentences, and that is it.
## No riddles, no life stories. Whoever listens knows afterwards what to do next. Rynn is exact and in charge, Wells blunt
## and sure of himself, Reyes calm, with an eye on fuel and time. Nobody speaks of himself by name.

## What each says before and after the name. Something that only sounds like them gets the second one wrong.
const RANK := {"Rynn": "HM1", "Wells": "PFC", "Reyes": "LT", "Hayes": "PVT", "Cole": "PVT"}
const SERVICE := {"Rynn": "Navy", "Wells": "Marines", "Reyes": "Navy", "Hayes": "Marines", "Cole": "Marines"}

## What they answer when they cannot stop: in a fight, on the way back, or with somebody on their shoulders.
const BUSY := {
	"james": ["Not now.", "Stand by.", "Keep clear."],
	"conner": ["Not now!", "Busy!", "Get back!"],
	"pilot": ["Not now.", "Stand by."],
}

## What everybody asks whoever has the needle.
const TEST := [
	{say = "Take the blood test.", to = "", "if" = "wants_blood", do = "draw_blood"},
	{say = "How long until my blood test?", to = "in_line", "if" = "waits_in_line"},
	{say = "Can you test me before the others?", to = "", "if" = "can_skip_line", do = "skip_line"},
	{say = "One of them in your line isn't human.", to = "", "if" = "knows_false_one", do = "warn_of_false_one"},
	{say = "Is my blood test done?", to = "", "if" = "has_result", do = "read_result"},
	{say = "I have the blood test kit.", to = "", "if" = "has_test_kit", do = "take_test_kit"},
	{say = "How long does the blood test take?", to = "way_out", "if" = "waits_for_result"},
	{say = "I'm ready. Let's go up.", to = "cuffs", "if" = "no_cuffs"},
]
const SUPPLIES := [
	{say = "I wore a uniform too. What happened to you?", to = "served", "if" = "is_military", once = true},
	{say = "I'm a civilian pilot. I can fly helicopters.", to = "pilot", "if" = "can_fly_too", once = true},
	{say = "Can you spare anything for one of yours?", to = "", "if" = "can_supply_own", do = "give_supplies"},
	{say = "Can you spare any gear?", to = "", "if" = "can_supply_other", do = "give_supplies"},
]
## For whoever wants to help, see Volunteer. And for a pilot, once Reyes is dead.
const HELP := [
	{say = "You're hurt. I'm a nurse. Let me dress that.", to = "", "if" = "can_dress", do = "dress"},
	{say = "Reyes is dead. I can fly us out.", to = "", "if" = "needs_me_to_fly", do = "offer_to_fly"},
	{say = "I want to help. What do you need?", to = "", "if" = "can_volunteer", do = "volunteer"},
	{say = "I have what you asked for.", to = "", "if" = "has_goods", do = "bring_goods"},
	{say = "What did you want me to do for you?", to = "errand", "if" = "has_errand"},
]
## After a death, see LastMan and LossTalk.
const LOSS := [
	{say = "When does the helicopter leave?", to = "evacuates", "if" = "evacuates"},
	{say = "What about everybody else in the building?", to = "others", "if" = "evacuates", once = true},
	{say = "Are you all right?", to = "grief", "if" = "mourns", once = true},
]
const CUFFS := [
	{say = "Fine. Put them on.", to = "", do = "put_on_cuffs"},
	{say = "No. Not with my hands tied.", to = "no_cuffs"},
]
const FOR_JAMES := LOSS + [{say = "I'm hurt. Can you look at my wound?", to = "", "if" = "can_treat_me", do = "treat_me"}] + TEST + HELP + [{say = "How do I get out of here?", to = "way_out"}] + SUPPLIES + [
	{say = "Do you have anything to eat?", to = "", do = "give_food"},
	{say = "Who are you people?", to = "who", once = true},
	{say = "Are you looking for anybody in here?", to = "vance", "if" = "looks_for_vance", once = true},
	{say = "What happens on the ship?", to = "ship", once = true},
	{say = "What is that thing?", to = "thing", once = true},
	{say = "What happened to the city?", to = "city", once = true},
	{say = "How do you get people up there?", to = "lift", once = true},
	{say = "Can't we just take the stairs?", to = "stairs", once = true},
	{say = "That's all.", to = ""},
]
const FOR_CONNER := LOSS + TEST + HELP + [{say = "How do I get out of here?", to = "way_out"}] + SUPPLIES + [
	{say = "Stay here for now.", to = "stays", "if" = "walks_with_me", do = "stay_here"},
	{say = "Come with me.", to = "comes", "if" = "was_told_to_stay", do = "come_along"},
	{say = "How do I know a voice is yours?", to = "voice", once = true},
	{say = "Who else have you found?", to = "found"},
	{say = "Are you looking for anybody in here?", to = "vance", "if" = "looks_for_vance", once = true},
	{say = "Who are you?", to = "who", once = true},
	{say = "You scout the lower floors alone?", to = "alone_below", once = true},
	{say = "Why don't we all climb down?", to = "gear", once = true},
	{say = "Aren't you afraid of that thing?", to = "afraid", once = true},
	{say = "What are you reading?", to = "book", once = true},
	{say = "That's all.", to = ""},
]
const FOR_REYES := LOSS + TEST + [
	{say = "I found a spotlight.", to = "", "if" = "has_light", do = "take_light"},
	{say = "Here is a repair kit.", to = "", "if" = "has_kit", do = "take_kit"},
	{say = "What is wrong with the helicopter?", to = "broken", "if" = "is_broken"},
	{say = "Do you need anything?", to = "", "if" = "has_job", do = "offer_job"},
	{say = "When do we leave?", to = "when"},
	{say = "What is left in the helicopter?", to = "stock"},
	{say = "Who are you?", to = "who", once = true},
	{say = "Do you have anything to eat?", to = "food"},
	{say = "Why do you stay on the roof?", to = "why", once = true},
	{say = "What does the city look like from the air?", to = "city", once = true},
	{say = "Doesn't she have a searchlight?", to = "nightsun", once = true},
	{say = "Is that a P12?", to = "gun", once = true},
	{say = "I can fly one of these.", to = "flies", "if" = "can_fly_too", once = true},
	{say = "That's all.", to = ""},
]
const JAMES := {
	start = [["is_wounded", "wounded"], ["is_in_danger", "danger"], ["is_the_last", "alone"], ["has_met", "again"], ["", "first"]],
	nodes = {
		"danger": {says = "Get behind me! Stay low!", ends = true},
		"wounded": {says = ["I'm hit. It's under control. Keep clear.", "Bleeding's controlled. I'll live. Keep your eyes on that door."], ends = true},
		"first": {says = "{name}. Navy corpsman, I'm in charge on the ground. I need a blood sample before you go near the helicopter. Keep your ID on you, keep your voice down, and don't touch anyone.", answers = FOR_JAMES},
		"again": {says = ["{name}. Go ahead.", "What do you need?", "Make it quick, {name}."], answers = FOR_JAMES},
		"alone": {says = ["I'm getting out whoever I can. What do you need?", "I'm down to one man. You do exactly what I say, when I say it.", "Stay close. I don't have anyone on point."],
			answers = [{say = "I'm sorry about Wells.", to = "sorry", once = true}] + FOR_JAMES},
		"sorry": {says = "He did his job. Let's make it count."},
		"evacuates": {says = "We evacuate. {hours} until we lift. Get a clean blood test before that and you're on board. If you don't, go home, lock the door and wait."},
		"others": {says = "I tell them to stay in their apartments. We come back with more people, but only for a signal flare."},
		"grief": {says = ["I'll deal with it on the ship. Right now I have work to do.", "I've lost people before. It doesn't get easier, but I know what comes next."]},
		"smokes": {says = "Thank you, {name}. The ship ran out days ago. I'll save them for the roof. Smoke carries in these halls."},
		"smokes_again": {says = "Another pack? Appreciated. Wells gets half."},
		"smokes_alone": {says = "Another pack? Appreciated. I'll make them last."},
		"smokes_cold": {says = "I'll take them. It doesn't make up for what you did, but it's a start."},
		"vance": {says = "{vance}"},
		"way_out": {says = "{way_out}"},
		"who": {says = "Task Force Bataan, off the USS Bataan in New York Harbor. I'm one of the last trauma medics she has. Wells clears the way, I screen survivors, Reyes flies us home."},
		"ship": {says = "You go through decontamination on the flight deck. Then three days in quarantine, with a check twice a day. If you stay clean, you get a bunk and a work detail."},
		"thing": {says = "We call them Mimics. They copy faces and voices, and light hurts them. The big one is a Prime. We call this one the Father. If it had its hands on you, you may be infected. That's what the blood test is for."},
		"city": {says = "The bridges and tunnels jammed the first night, and the checkpoints fell after that. I was at the Hudson crossing with a Marine battalion. There's no ground force left. The Bataan is what you've got."},
		"lift": {says = "A rope system in the elevator shaft. We rig it floor by floor, half an hour each. Once a floor is rigged we can pull anyone up, even if they can't climb."},
		"stairs": {says = "No. The last flight to the roof has collapsed. The rope at the window on 26 is the only way up right now."},
		"served": {says = "Then you know the drill. Blood sample first, one hour in the box. After that you're one of ours."},
		"pilot": {says = "Helicopters? Good. Reyes is our only pilot, so you're worth keeping alive. Blood sample first. Then stay near the team."},
		"fly_test": {says = "Then you're our way home. I still need one clean blood sample. After that you take the controls, no cuffs."},
		"fly_clean": {says = "You're clean. No cuffs, you need your hands. Get to the helicopter. We board when the engine runs."},
		"errand_dressings": {says = "I'm low on dressings. Bring me three bandages. Check bathrooms and medicine cabinets."},
		"errand_parts": {says = "The rope system needs parts. Two pieces of scrap metal and one of electrical scrap. That saves me half an hour."},
		"errand_batteries": {says = "The night vision is running flat. Bring me two packs of batteries."},
		"errand_watch": {says = "Take the watch for one hour, right here in this hall. Stay awake. If something comes, shout and get behind me."},
		"errand": {says = "Still the same. {errand}"},
		"errand_later": {says = "I appreciate it. One clean blood sample first, then I can use you."},
		"errand_none": {says = "Nothing from me right now. Ask the others."},
		"errand_done": {says = "That's exactly what we needed. Take these. You earned it."},
		"errand_trusted": {says = "That's twice you came through. If you need gear, ask me. I'll see what I can spare."},
		"supplies": {says = "Take this. It's all I can sign out to you."},
		"kit_back": {says = "Good work. That's the only one we have. Now I can test people again."},
		"needle": {says = "Roll up your sleeve. Keep the arm still.", ends = true},
		"needle_wound": {says = "Roll up your sleeve. Those marks on your arm, what did that? We'll see what the test says. Keep still.", ends = true},
		"needle_not_here": {says = "{needle_at}"},
		"in_line": {says = "{line}"},
		"skips_line": {says = "You've done a lot for us. You're next after the one in the box."},
		"no_skipping": {says = "No. Everyone waits their turn. That's what keeps this line calm."},
		"dressed": {says = "Go ahead. Tight, and mind the edges.", ends = true},
		"treats": {says = "Sit down and keep still. I can close it up. The rest you have to sleep off.", ends = true},
		"unclear": {says = "No reading. The sample's bad. I have to draw another one."},
		"clean": {says = "You're clean. Hands in front of you. Everyone flies in cuffs until decontamination is done. No exceptions.", answers = CUFFS},
		"cuffs": {says = "Hands in front of you. Nobody sits behind the pilot with free hands.", answers = CUFFS},
		"no_cuffs": {says = "Then you don't board. Come back when you're ready."},
		"cuffed": {says = "Good. I lead, Wells is behind you. Stay between us and don't run.", ends = true},
		"cuffed_alone": {says = "Good. You go first, I'm right behind you. Up the elevator shaft to 26, then the rope at the window. Don't run.", ends = true},
		"positive": {says = "{name}, stop. Stay where you are. Do not come closer.", ends = true},
		"gives": {says = "One ration, one bottle of water. Eat slowly."},
		"no_favors": {says = ["No. I've heard what you did.", "Not for you. We know what you did."]},
		"gave": {says = "That's all you get today. The rest has to last us."},
		"no_hands": {says = "You can't carry it. Free up some space first."},
		"none": {says = "I'm out. Ask Reyes on the roof, she has the ration box."},
	},
}
const CONNER := {
	start = [["is_wounded", "wounded"], ["is_in_danger", "danger"], ["is_the_last", "alone"], ["has_met", "again"], ["", "first"]],
	nodes = {
		"danger": {says = "Behind me! Move!", ends = true},
		"wounded": {says = ["I'm good. Doc's got it. Watch the hall.", "Took a hit. Still in the fight. Just give me a minute."], ends = true},
		"first": {says = "{name}, {room}. Marines. I clear the way, Doc does the medical. See him for your blood test.", answers = FOR_CONNER},
		"again": {says = ["{name}. What do you need?", "Go ahead.", "Make it fast, I'm on watch."], answers = FOR_CONNER},
		"alone": {says = ["I'm getting you out. What do you need?", "You still have a ride. Stay close to me.", "Still on mission. Talk to me."], answers = [
			{say = "Do you know how to do the test?", to = "learned", once = true},
			{say = "I'm sorry about Rynn.", to = "sorry", once = true}] + FOR_CONNER},
		"learned": {says = "Doc walked me through it. I can run it. It might take a second try."},
		"sorry": {says = "He was the best medic we had. Let's get you to the ship. That's what he'd want."},
		"evacuates": {says = "Evacuation. {hours} and we're gone. Blood test, clean, up to the roof. No test, no ride. Then you stay home until I'm back."},
		"others": {says = "They stay home and lock their doors. I'm coming back with more guns. Nobody gets left in here for good."},
		"grief": {says = ["I'm fine. I'll be better when I've got it in my sights.", "No. But I'm still on my feet, and you still need a ride."]},
		"who": {says = "PFC Conner Wells, United States Marine Corps. There's less than a squad of us left on the Bataan, so every helicopter gets one. I kick the doors, I take the first hit, and Doc gets home. Beats sitting on the flight deck."},
		"smokes": {says = "For real? Nobody on the ship has any left. Thanks, {name}. I won't forget it."},
		"smokes_again": {says = "Again? You're all right, {name}. I'll split these with Doc."},
		"smokes_alone": {says = "Again? You're all right, {name}."},
		"smokes_cold": {says = "Fine. I'll take them. We still know what you did."},
		"vance": {says = "{vance}"},
		"way_out": {says = "{way_out}"},
		"voice": {says = "Rank and name, branch, hour. Every time. Doc is Navy, I'm a Marine. If any of it is wrong, don't open. And we knock once. It knocks five times."},
		"found": {says = "{found}"},
		"alone_below": {says = "Yes. Doc is too valuable to lose, so he stays up top. If I make contact, I call it in, throw a flashbang and fall back to 26."},
		"gear": {says = "No gear. We lost the harnesses. One rope, so we go one at a time."},
		"stays": {says = "Roger. I'll be at our camp on {rests_at}. If you hear shooting, stay inside."},
		"comes": {says = "Roger. I'm on point. Stay behind me."},
		"afraid": {says = "No. Pointman's my job, and I'm good at it. Keep your light behind me and I'll clear the dark."},
		"book": {says = "A western. Found it on the ship. It kills time on watch."},
		"served": {says = "Outstanding. Then you know how this works. Blood first, then you ride with us."},
		"pilot": {says = "No kidding? The lieutenant's the only one who can fly that thing. Stay close to me, and get that blood test done."},
		"fly_test": {says = "Then you're our ride. You still need one clean blood sample. After that, the seat's yours. No cuffs."},
		"fly_clean": {says = "Green. No cuffs for you, you're flying. Get to the helicopter. We board when the engine runs."},
		"errand_dressings": {says = "We're low on dressings. Bring me three bandages. Try the bathrooms."},
		"errand_parts": {says = "The ropes in the shaft need parts. Two pieces of scrap metal, one of electrical scrap."},
		"errand_batteries": {says = "Night vision eats batteries. Bring me two packs and I can see in the dark again."},
		"errand_watch": {says = "Take the watch for one hour, right here in this hall. Stay awake. If something comes, yell and get behind me."},
		"errand": {says = "Same as before. {errand}"},
		"errand_later": {says = "Good attitude. Get one clean blood test first, then we talk."},
		"errand_none": {says = "I'm good for now. Ask the others."},
		"errand_done": {says = "Outstanding. Here, take these. Fair trade."},
		"errand_trusted": {says = "That's twice now. You're all right. Need gear? Ask me."},
		"supplies": {says = "Sure. Take it. Use it well."},
		"kit_back": {says = "Doc's kit. That's the only one we have. He showed me how it works. I can test you now."},
		"dressed": {says = "Do it. Make it quick.", ends = true},
		"needle": {says = "Sleeve up. Hold still.", ends = true},
		"needle_wound": {says = "Sleeve up. What did that to your arm? All right. Test first. Hold still.", ends = true},
		"needle_not_here": {says = "{needle_at}"},
		"in_line": {says = "{line}"},
		"skips_line": {says = "For you? Yeah. You're next after the one in the box."},
		"no_skipping": {says = "Can't do it. Same line for everyone."},
		"unclear": {says = "Bad sample. My fault. Give me the other arm."},
		"clean": {says = "Green. You're clean. Hands in front of you, I have to cuff you for the flight.", answers = CUFFS},
		"cuffs": {says = "Hands in front of you. It's the rule for everyone.", answers = CUFFS},
		"no_cuffs": {says = "No cuffs, no flight. Come see me when you change your mind."},
		"cuffed": {says = "All set. Stay between us. Don't run.", ends = true},
		"cuffed_alone": {says = "All set. You go first, I've got your back. Up the elevator shaft to 26, then the rope at the window. Don't run.", ends = true},
		"positive": {says = "{name}, stop right there! Don't move!", ends = true},
		"gives": {says = "Here, take mine. I'll eat on the ship."},
		"no_favors": {says = ["Not after what you did.", "Negative. We know about you."]},
		"gave": {says = "That was my last one for today."},
		"no_hands": {says = "Your hands are full. Make some room first."},
		"none": {says = "I'm out. Reyes has the ration box on the roof."},
	},
}
const PILOT := {
	start = [["is_in_danger", "danger"], ["has_met", "again"], ["", "first"]],
	nodes = {
		"danger": {says = "Get down! Stay down!", ends = true},
		"first": {says = "I'm the pilot. You're {name}? You can wait up here, but stay clear of the tail. You don't board without a clean blood test.", answers = FOR_REYES},
		"again": {says = ["Go ahead, {name}.", "Stay clear of the tail.", "You can wait by the fire. Keep your ID on you."], answers = FOR_REYES},
		"when": {says = "{way_out}"},
		"evacuates": {says = "We lift in {hours}. I don't wait longer, for anyone. Be up here with a clean test before that."},
		"others": {says = "They stay inside and wait. Somebody lights a flare up here, and a day later I'm back with new men."},
		"grief": {says = "I brought {dead} here. I'd like to bring the rest home. That's all I'm thinking about."},
		"who": {says = "LT Alma Reyes, callsign Valkyrie-Two. I fly this Knighthawk off the Bataan. I put those two on the roof, I keep the light on it, and I get them out before the fuel is gone."},
		"food": {says = "Rations are in the box by the fire. Take one."},
		"why": {says = "We don't leave an aircraft unattended. We lost one that way on day four. And somebody has to watch the people up here."},
		"city": {says = "Quiet by day. At night I see them on every street I put the light on. Bridges and tunnels are blocked. By air is the only way out."},
		"nightsun": {says = "She does. A Nightsun, on the nose. It drives them off a roof, but it needs the engine running, and I don't have the fuel for that. On the ground I need another light."},
		"gun": {says = "Yes. Twelve rounds. It's for anything that gets past those two."},
		"flies": {says = "A civilian pilot? I can use a backup. If I go down, you take the controls and get my people out. Until then, stay out of the cockpit."},
		"job": {says = "I need light up here. The searchlight needs the engine, and that burns fuel. Somebody in {hacker} had two film lamps in the window. Bring me one and I'll pay you in supplies."},
		"job_later": {says = "Yes, but I need you cleared first. Show your ID and give a blood sample. When it's clean, come back."},
		"light": {says = "Good work. That covers one side of the roof. Take these. I can use a second lamp for the other side."},
		"light_again": {says = "That covers both sides. Now people can sleep up here. Thank you. These are for you."},
		"broken": {says = "One of them got up here at night and tore the line to the tail. We're grounded until I have a repair kit. Check the supply cabinets, the storage room and the machine room."},
		"kit": {says = "That's the one. I need a few hours to fit it. Take these. You just got everyone up here a way out."},
		"smokes": {says = "Thank you, {name}. Not near the aircraft, there's fuel. I'll have one when we're back on the ship."},
		"smokes_again": {says = "That's generous. The deck crew will be glad to see these."},
		"smokes_cold": {says = "I'll take them. That doesn't clear your name with us."},
		"way_out": {says = "{way_out}"},
		"stock": {says = "Spares for the ground team: {stock}. I bring some down at eight in the morning and at twenty hundred."},
		"kit_back": {says = "Good. That's the only one we have. I can run the test up here."},
		"needle": {says = "Roll up your sleeve and keep still.", ends = true},
		"needle_wound": {says = "Roll up your sleeve. What did that to your arm? Keep still.", ends = true},
		"needle_not_here": {says = "{needle_at}"},
		"in_line": {says = "{line}"},
		"skips_line": {says = "You've earned it. You're next after the one in the box."},
		"no_skipping": {says = "Negative. Same line for everyone."},
		"unclear": {says = "No reading. I need another sample. Other arm."},
		"clean": {says = "Green. You're clean. Get in. We're leaving."},
		"cuffs": {says = "Get in. I'll skip the cuffs. We're leaving."},
		"no_cuffs": {says = "Get in. We're leaving."},
		"positive": {says = "It's red. Stay there. Don't come any closer.", ends = true},
	},
}


static func of(look: String) -> Dictionary:
	if look.begins_with("private_"):
		return _private(look)
	return JAMES if look == "james" else CONNER


static var _privates := {}


## They came later, and talk like Wells about everything else.
static func _private(look: String) -> Dictionary:
	if not _privates.has(look):
		var who: String = Squad.PRIVATES.filter(func(one: Array) -> bool: return one[1] == look)[0][0]
		var tree := CONNER.duplicate(true)
		for what: Array in [["first", "{name}, {room}. Marines. No blood test, no ride."],
				["who", "%s, United States Marine Corps. I go where they send me. This time it's here." % who],
				["wounded", ["I'm good. Watch the hall.", "Took a hit. Still in the fight."]],
				["alone", ["I'm the only one left. I'm getting you out. What do you need?", "Still on mission. Talk to me."]],
				["grief", ["I'm okay. I think I'm okay. Keep your voice down.", "Ask me on the ship."]],
				["others", "They stay home and wait. That's the order. We come back with more people."],
				["learned", "They showed us on the ship. I can run it. It might take a second try."],
				["sorry", "Appreciate it. Let's get you to the ship."],
				["smokes_again", "Again? You're all right, {name}."],
				["alone_below", "Yes. Somebody has to look at the next floor. If I make contact, I call it in and fall back to 26."]]:
			tree.nodes[what[0]].says = what[1]
		tree.nodes.alone.answers = tree.nodes.alone.answers.filter(func(one: Dictionary) -> bool: return one.to != "sorry")
		_privates[look] = tree
	return _privates[look]


## "HM1 Rynn, Navy", the way they say it at a door. Something else may get the name or the `service` wrong.
static func hails(surname: String, service := "", said := "") -> String:
	return ("%s %s, %s" % [RANK.get(surname, ""), said if said else surname, service if service else SERVICE.get(surname, "Navy")]).strip_edges()
