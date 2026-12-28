class_name Behavior
extends RefCounted
## In plain words what somebody is doing right now and why, what they know, and how they are: for the page NPCs of the test
## console and for watching them (Spectator). It only reads, so nobody does anything else because they are looked at.
## `Behavior.of(game, who)` takes the mimic or any Person and returns
## {name, kind, doing, why, levels: {need: 0 to 1}, rows: [[label, words], ...]}. "You" is always the survivor.
##
## States are looked up by the name of their enum entry. One without a line here is shown by that name, so a new State,
## Does or Wants never breaks this. To say more about it, give it a line in the table.

const IT_DOES := {
	"ROAM": "Walking its round", "LISTEN": "Standing still and listening", "GO": "Going to where it heard something", "SEARCH": "Searching for whoever was here",
	"HUNT": "Hunting you", "BANG": "Breaking down a door", "GRAB": "Holding you", "HURT": "Flinching", "LEAVE": "Going back to its own floor", "UNPLUG": "Breaking the hall switch to make it dark",
	"BLIND": "Tearing down a camera", "TRACK": "Following a trail, mark by mark", "STALK": "Stalking you from a distance", "LURK": "Waiting outside a door", "OPEN": "Opening a hiding place",
	"OFF": "Going away, it has had enough here", "LURE": "Going to look what made a noise", "SLEEP": "Resting in its nest", "FEED": "Eating", "WATCH": "Standing still and watching you",
	"CRAWL": "Crawling through the vent into your home", "DRAG": "Dragging a body to its nest", "PURSUE": "Hunting people", "KNOCK": "Knocking at a door and pretending to be a person", "SPY": "Watching through a gap or a grille",
	"WARN": "Telling you to leave", "FLEE": "Fleeing to the nearest hole", "CHARGE": "Charging in a straight line", "LASH": "Throwing a tentacle at somebody", "LAY": "Setting a trap", "WITHDRAW": "Crawling away through the vents",
	"WRECK": "Going to break the main electrical room",
	"CALL": "Calling rooms over the intercom", "VISIT": "Searching a room for whoever is in there", "WAITS_IN": "Waiting in the room it called for help from",
	"SLIPS": "Crawling through the vents to a room where it suspects somebody",
}
const CONVERT_DOES := {"GOES_ALONG": "Walking behind an officer to the checkpoint",
	"ROAMS": "Walking about like anybody else", "COMES": "Walking to your door", "KNOCKS": "Knocking at your door", "OUTSIDE": "Waiting outside your door", "WAITS": "Standing in line for a blood test", "BEGS": "Coming up to you to talk",
	"LEADS": "Leading you to a closet", "STAYS": "Staying close and watching you", "CALLS": "Calling for help, to lure somebody close", "OPENS_UP": "Opening its face", "HUNTS": "Hunting", "STUNNED": "Stunned by light", "KILLS": "Killing somebody",
	"RISES": "Getting up from the dead", "GOES": "Walking to the floor it belongs on",
	"FOLLOWS": "Walking after", "LOOKS_IN": "Looking for people in", "DRAGS": "Dragging a body to the nest of the Mimic", "HIDES": "Resting in the lair of the Mimic",
	"PROWLS": "Going from door to door with its face open", "BANGS": "Beating at a door", "FETCHES": "Going back for its gun", "SHUTS": "Turning into the soldier again", "FALLS": "Dying",
}
const PARASITE_DOES := {
	"COMES": "Crawling out of the nest", "ROAMS": "Looking for somebody", "WAITS": "Holding still and listening", "STALKS": "Going after %s", "WINDS_UP": "Getting ready to leap at %s", "LEAPS": "Leaping at %s",
	"LANDS": "Getting back on its legs", "HOLDS": "Holding on to the head of %s", "SLIPS": "Slipping through to the next place", "DODGES": "Jumping out of the way of a shot", "FLINCHES": "Flinching from a hit",
	"FLEES": "Running away", "WRAPS": "Wrapping up %s",
}
## What every human body can be busy with, whoever it is. These come before what they are up to.
const BODY_DOES := {
	"EATS": "Eating", "DRINKS": "Drinking", "READS": "Taking a break", "SLEEPS": "Sleeping", "KNOCKS": "Knocking at a door", "SHOOTS": "Shooting", "RELOADS": "Reloading", "THROWS": "Throwing a flashbang",
	"HELD": "In its grip", "CLIMBS": "Climbing", "LANDS": "Climbing down", "FALLS": "Falling", "FLINCHES": "Flinching from a hit", "TESTS": "Checking the blood test", "DRAWS": "Taking a blood sample",
}
const TASKS := {
	"POST": "Their base is the roof", "SEARCH": "They search the floors", "CHECK": "They found somebody and want to see an ID", "CONTACT": "They fight the Mimic", "FALL_BACK": "They run for safety",
	"HOLD": "They hold the helicopter", "BOARD": "They board the helicopter", "HOSTILE": "They shoot at you", "CAMP": "Their base is the camp on floor 26", "CHECKPOINT": "They run the checkpoint on floor 25",
	"ESCORT": "They take you up to the helicopter", "ALONE": "Only the pilot is left", "RESCUE": "One of them is wounded", "DETAIN": "They hold you, because you have no ID or are wanted",
}
## What somebody follows, and who left it, see Leads.
const LEADS := {
	"noise": "a noise", "seen": "something that moved", "foot": "the Mimic's footprints", "ooze": "the Mimic's slime", "smear": "drag marks", "drag": "drag marks", "blood": "your blood", "run": "your skid marks", "print": "your shoe prints",
	"bloody": "your bloody footprints", "wet": "your wet footprints", "dirt": "your dirty footprints", "litter": "litter you stepped on", "vent": "a grille that was kicked out", "hatch": "an open ceiling hatch", "door": "a door that was broken in",
}
## Deeds, first on the way there and then at it. `%s` is the place.
const DEEDS := {
	"search": ["Going to %s to look for food", "Searching %s for food"], "pick_up": ["Going to pick something up in %s", "Picking something up"],
	"strip_body": ["Going to a body in %s", "Going through the pockets of a body"], "bag_body": ["Going to a body in %s, to get it out of the way", "Putting a body in a bag"], "drink": ["Going to get water in %s", "Getting water from the tap"],
	"store": ["Carrying food to %s", "Putting food by"], "take_own": ["Going to get something of their own in %s", "Getting something they need out of a drawer"], "fetch": ["Going to get food from %s", "Taking food out of the drawer"], "board_up": ["Going to %s to board up the door", "Boarding up the door"],
	"scout": ["Going to look at %s, to live there", "Looking at another flat"], "move": ["Moving to %s", "Packing up to move"], "leave_word": ["Going back to %s to leave a note for you", "Leaving a note for you"], "go_home": ["Going home to %s, the soldiers sent them", "Back home"], "claim": ["Going to take over %s", "Taking over %s"], "call_out": ["Going to call for people in %s", "Calling out for people"],
	"beg": ["Going to ask a neighbor for food or water in %s", "Asking for food or water at a door"], "rob": ["Going after somebody to rob them in %s", "Robbing somebody"], "hold_up": ["Going after somebody to hold them up in %s", "Holding somebody up"],
	"lead_away": ["Taking a daughter of the Vances along to %s", "Making a daughter of the Vances come along"], "guard_girl": ["Going back to %s, to the girl they hold there", "Watching the girl they hold"], "ask_ransom": ["Going to %s, to ask Garret Vance for a ransom", "Asking Garret Vance for a ransom"], "fetch_ransom": ["Going to %s to get the ransom", "Picking up the ransom"], "pay_ransom": ["Carrying the ransom to %s", "Seeing to the ransom"],
	 "ask_soldiers": ["Going to the soldiers in %s", "Asking the soldiers for help"],
	"tend": ["Going to somebody who is hurt in %s", "Looking for somebody who is hurt"], "mourn": ["Going to somebody dead in %s", "Mourning"], "swap": ["Going to trade in %s", "Trading"],
	"guest": ["Going to %s, because you asked them over", "Visiting you"],
	"plead": ["Going to ask somebody for food or water in %s", "Asking somebody for food or water"], "visit": ["Going to talk to somebody in %s", "Looking for somebody to talk to"], "bring": ["Going back to %s for the things they left", "Packing things to take along"],
	"watch": ["Going to keep watch in %s, for you", "Keeping watch for you"], "look_for": ["Going to %s to look for something for you", "Looking for something for you"],
	"look_around": ["Going to have a look around in %s", "Having a look around"],
	"warn": ["Going to the intercom at home, to warn the others", "Warning the other rooms over the intercom"],
	"board": ["Going to a computer in %s, to write on the message board", "Writing on the message board"],
	"clear_way": ["Going to the furniture in %s", "Taking furniture off the stairs"],
	"look_for_way": ["Going to %s to look for a way out", "Looking for a way out"], "scout_ahead": ["Going to scout %s before they move there", "Scouting the next stop"], "open_way": ["Going to what blocks the way in %s", "Getting it out of the way"],
	"get_there": ["Going to %s, where help is", "Waiting for help"], "light_flare": ["Going to %s to signal for help", "Signalling for help"], "seek_flare": ["Going to %s to look for a flare", "Searching %s for a flare"],
	"leave": ["Leaving for %s", "Has left"], "pack": ["Going to %s to pack", "Packing everything they can carry"],
	"light": ["Going to see to the light in %s", "Seeing to the light"], "let_light_in": ["Going to let some light into %s", "Letting some light in"], "power": ["Going to the hall switch in %s to get the power on", "Working on the hall switch"],
	"gather_engine": ["Going to ask a neighbor in %s to come to the generator", "Asking a neighbor to come to the generator"],
	"engine": ["Going to the generator in %s", "Working on the generator"], "find_plug": ["Going to look for parts for the power in %s", "Looking for parts for the power"], "open_to_engine": ["Going to what blocks the way in %s", "Opening the way to a generator"], "take_plug": ["Going to steal the spark plug in %s", "Taking the plug out of a generator"],
	"mains": ["Going to %s to get the power back", "Repairing a main cabinet"],
	"take_tag": ["Going back to a dead colleague in %s", "Taking the dog tag"], "escort": ["Bringing somebody to %s", "Waits until everybody is inside"], "report": ["Going to the soldiers in %s", "Reporting to the soldiers"], "collect": ["Going to get somebody in %s", "Asking somebody to come along"],
	"signal": ["Going to %s to light a flare", "Lighting a flare"], "supply": ["Going to %s to look for a flare, plugs and scrap", "Searching %s for a flare, plugs and scrap"], "kit_up": ["Going to %s to get tools", "Taking tools out of the locker"],
	"deposit": ["Carrying supplies to %s", "Putting supplies into the locker"], "secure": ["Going to the hall switch in %s", "Working on the hall switch"], "weld": ["Going to %s to weld a grille shut", "Welding a grille shut"],
	"sound_off": ["Going to call for people in %s", "Calling for people"], "knock": ["Going to knock at a door in %s", "Knocking at a door"], "check_doors": ["Going to check the doors in %s", "Checking every door of the floor"],
	"scout_route": ["Going to scout %s", "Scouting %s"], "move_up": ["Moving up to %s with everybody", "Setting up in %s"], "catch_up": ["Following the others to %s", "Setting up in %s"], "clear_stairs": ["Going to a locked gate in %s", "Breaking a gate open"],
	"start_engine": ["Going to the generator in %s", "Working on the generator"], "base_light": ["Going to the light switch in %s", "Switching the lights on"], "set_uv": ["Taking care of a UV light in %s", "Working on a UV light"], "set_gear": ["Going to %s with a camera or a sensor", "Setting up a camera or a sensor"], "pin_map": ["Going to the map in %s", "Marking sightings on the map"], "ask_gear": ["Going to ask somebody in %s to set up a camera", "Asking somebody to set up a camera"], "gear_for_police": ["Taking a camera or a sensor to %s", "Setting up a camera or a sensor for the police"], "mend_mains": ["Going up to the main electrical room", "Repairing the main power"],
	"breach": ["Going to a locked door in %s with the shotgun", "Shooting a door open"],
	"guard_stairs": ["Going to stand guard in %s", "Guarding the stairs"], "walk_floor": ["Walking a round of the floor, to %s", "Looks and listens on a round of the floor"],
	"ask_help": ["Going to ask somebody in %s to look for food", "Asking somebody to look for food for them"],
	"order_scout": ["Scouting for you, on the way to %s", "Scouting for you"], "order_bag": ["Going to a body in %s", "Taking a body away for you"], "order_loot": ["Going to %s to get something for you", "Taking something for you"], "order_put_by": ["Carrying things for you to %s", "Putting things away for you"], "order_sweep": ["Going to look for hostiles in %s", "Looking for hostiles for you"], "order_stack": ["Going to a door in %s", "Waiting beside a door until it is open"], "order_knock": ["Going to knock at a door in %s", "Knocking at a door"],
	"order_find": ["Going to search %s for you", "Searching the drawers for you"], "order_engine": ["Going to the generator in %s", "Working on the generator"], "order_board": ["Going to board up the door", "Boarding up the door"], "order_look": ["Going to see why it is dark", "Looking why it is dark"], "order_switch": ["Going to the light switch", "Switching the light on"], "order_back": ["Coming back to you", "Back where you sent them off"],
	"hang_note": ["Going to hang up a note in %s", "Hanging up a note"],
	"wash": ["Going to %s for a shower", "Taking a shower"], "toilet": ["Going to the toilet in %s", "On the toilet"],
	"bin_trash": ["Going to the bin in %s", "Throwing cans and wrappers away"], "tidy": ["Going to tidy up in %s", "Picking rubbish up from the floor"], "mop": ["Going to mop up blood in %s", "Mopping up blood"],
	"assign_cleaning": ["Going to ask somebody in %s to clean up", "Asking somebody to clean up"], "clean_duty": ["On cleaning duty, going to %s", "On cleaning duty for the police"],
	"watch_screens": ["Going to the screens in %s", "Watching the cameras"],
	"pick_door": ["Going to the locked door in %s", "Picking a lock"],
	"clear_post": ["Going to the furniture in %s", "Taking the furniture on the stairs apart"],
	"clear_radio_way": ["Going to the furniture in %s, on the way to a part for the radio", "Clearing the stairs to floor 23"], "force_store": ["Going to the main maintenance room, %s", "Breaking the steel door open"], "fetch_part": ["Going to %s for the part for the radio", "Searching %s for the part for the radio"],
	"fit_part": ["Bringing the part for the radio to %s", "Putting the part into the radio"], "repair_radio": ["Going to the radio in %s", "Repairing the radio with the part from floor 23"], "call_radio": ["Going to the radio in %s to call for help", "Calling over the radio"], "hold_post": ["Going back to %s to wait for the soldiers", "Waiting for the soldiers"],
	"hang_rope": ["Going to the fallen stairs in %s", "Hanging a rope"], "open_roof": ["Going to the roof door in %s", "Opening the roof door"], "await": ["Going to wait on %s", "Waiting for the helicopter"],
	"candle": ["Going to a candle in %s", "Lighting a candle"], "by_candle": ["Going to a candle in %s", "Sitting by a candle until it is light"], "lights_out": ["Going to put the lights out in %s", "Putting the lights out before they sleep"],
	"set_light": ["Going to set up or switch a battery light in %s", "Seeing to a battery light"], "take_light": ["Going to %s for a battery light of theirs", "Taking their battery light down"],
	"mad_screams": ["Insane: running into %s", "Insane: screaming"], "mad_stabs": ["Insane: looking for somebody to stab in %s", "Insane: looking for somebody to stab"], "mad_bangs": ["Insane: going to a wall in %s", "Insane: banging against the wall"],
	"mad_writes": ["Insane: going to write in %s", "Insane: writing notes, one after the other"], "mad_worships": ["Insane: going to %s for the Mimic", "Insane: worshipping the Mimic"], "mad_accuses": ["Insane: going after a neighbor in %s", "Insane: accusing a neighbor"],
	"mad_hoards": ["Insane: collecting light in %s", "Insane: hoarding light"], "mad_whispers": ["Insane: going to a body in %s", "Insane: whispering to a body"],
	"family_search": ["Looking for a daughter, on the way to %s", "Shouting for a daughter"], "guard_near": ["Going to stay close to one of the Vances", "Stays close to one of the Vances"], "family_uv": ["Going to set up a UV light", "Setting up a UV light"], "is_led": ["Has to come along to %s", "Has to come along"], "guard_search": ["Sent by Garret Vance to look for a daughter, on the way to %s", "Shouting for a daughter of the Vances"], "family_mend": ["Going to repair the intercom", "Repairing the intercom"], "family_call": ["Going to the intercom to call for help", "Calling the police or the military"],
	"family_shut": ["Going to nail the door shut, everybody is home", "Nailing the door shut"], "guard_family": ["Going to stand outside 2202", "Standing guard outside 2202"], "guard_halls": ["Walking a round of floor 22, to %s", "Looks and listens on a round of floor 22"],
	"run_on": ["Running on to %s", "Looking around"], "ask_shelter": ["Running to a door in %s", "Knocking, and asking to be let in"], "hides_out": ["Staying with somebody in %s", "Staying with somebody who let her in"],
	"order_patrol": ["Walking the floor for you, to %s", "Walking the floor for you"], "order_cell": ["Taking somebody to a cell in %s, as you asked", "Putting somebody into a cell, as you asked"], "order_uv": ["Going to %s with a UV light, as you asked", "Setting up a UV light, as you asked"],
	"ask_family": ["Going to %s to ask about the Vances", "Asking about the Vances"], "check_family": ["Going to look after the Vances in %s", "Looking after the Vances"],
	"stand_watch": ["Going to stand guard in %s", "Standing guard"], "guard_round": ["Walking a round of floor 20, to %s", "Looks and listens on a round of floor 20"], "check_in": ["Going to check in with the police in %s", "Checking in with the police"],
	"police_job": ["Going to %s, a job for the police", "Doing a job for the police"], "bring_to_police": ["Bringing what he found to %s", "Putting it into the locker of the police"],
	"assist": ["Going to the soldiers in %s", "Helping the soldiers"], "guard_flight": ["Going to the helicopter on %s", "Guarding the helicopter"],
}
const WAYS := {"holds": "Guards their home", "roams": "Walks the halls", "loots": "Searches flat after flat", "hunts": "Hunts enemies"}
const LEARNED := {"light": "light hurts it", "holes": "it uses vents", "noise": "it comes to noise", "alone": "it takes people who are alone", "guns": "bullets drive it off", "faces": "faces can lie", "fed": "it is calmer once it has eaten", "calls": "it calls over the intercom", "sun": "sunlight hurts it more", "uv": "UV light keeps it away", "cocoons": "shooting a cocoon brings it"}
const HOW := {"saw": "Saw", "heard": "Heard", "found": "Found traces of", "told": "Was told of", "went": "Saw the way taken by", "track": "Found tracks of"}
const LATEST := {"it": "saw the Mimic", "death": "saw somebody die", "vent": "found an open grille", "hatch": "found an open hatch", "door": "found a broken door", "body": "found a body", "blood": "found blood", "drips": "saw blood come through the ceiling", "brass": "found spent bullets",
	"run": "found skid marks", "print": "found shoe prints", "bloody": "found bloody footprints", "wet": "found wet footprints", "dirt": "found dirty footprints", "litter": "found litter somebody stepped on", "hive": "found the nest of the Mimic", "cold_hive": "found an old, cold nest"}
## What the console calls those who belong to the Mimic.
const ITS_SIDE := "Mimic faction, convert"
const NEEDS := ["health", "blood", "food", "water", "rest", "sanity"]
const MEDIC := ["Medic", "Heals others up to 70%"]
## Below this a need is a reason for what they do.
const LOW := 0.55
## Because of a gun, by Gunpoint.Way.
const AT_GUN := {"NONE": "Looking at your gun", "HANDS_UP": "Standing with their hands up", "BEGS": "Begging for their life", "CALLS": "Running from your gun and yelling for help", "BACKS": "Backing away from your gun", "RUNS": "Running from your gun", "YELLS": "Yelling at you", "STANDS": "Standing their ground", "DRAWS": "Going for their own weapon"}
## What an officer does with somebody he has stopped, by Stops.Step.
const AT_STOP := {Stops.Step.ORDERS: "Ordering somebody to the ground", Stops.Step.SHOOTS: "Shooting somebody with their hands up", Stops.Step.CUFFS: "Putting handcuffs on somebody", Stops.Step.ASKS: "Questioning somebody in handcuffs", Stops.Step.ROBS: "Going through somebody's bag for food", Stops.Step.DECIDES: "Deciding what to do with somebody", Stops.Step.FREES: "Taking somebody's handcuffs off", Stops.Step.SEARCHES: "Searching somebody for the detective"}
const NEWS := 3
const NEAR := 40.0


static func of(game: Game, who: Object) -> Dictionary:
	if who is Mimic:
		return _of_mimic(game, who)
	if who is Parasite:
		return _of_parasite(game, who)
	if who is Convert:
		return _of_convert(game, who)
	if who is Refugee:
		return _of_refugee(game, who)
	return _of_folk(game, who) if who is Folk else _of_soldier(game, who)


## Everybody who lives and is somewhere in the building now, always in the same order: the mimic, the soldiers and their
## pilot, people, refugees, converts, parasites.
static func everybody(game: Game) -> Array:
	return ([game.mimic] + game.squad.everybody() + game.alife.people + game.squad.guests.all + game.converts.alive() + game.parasites.alive()).filter(is_there)


static func is_there(who: Object) -> bool:
	if who is Mimic:
		return who.state != Mimic.State.AWAY
	if who is Parasite:
		return is_instance_valid(who) and who.is_out()
	return is_instance_valid(who) and who.is_out() and who.place != "" and who.does != (Convert.Does.DEAD if who is Convert else Soldier.Does.DEAD)


static func name_of(who: Object) -> String:
	return "The Mimic" if who is Mimic else (who.title() if who is Parasite else who.called)


# --- the mimic -----------------------------------------------------------------------------------------------------------

static func _of_mimic(game: Game, it: Mimic) -> Dictionary:
	var state := _key(Mimic.State, it.state)
	var after_people: bool = _peek(it, "_angry_at_men", 0.0) > 0.0
	var doing: String = IT_DOES.get(state, _plain(state))
	match state:
		"ROAM":
			doing = "Going to a body" if _peek(it, "_to_blood", false) else doing
		"SEARCH":
			doing += ", in " + _place(game, it.place)
		"HURT":
			doing = "Stunned" if it.is_stunned() else doing
		"BANG", "LURK":
			var room: String = _peek(it, "_outside", "")
			if room != "" and Building.ROOMS.has(room):
				doing += ": " + _place(game, Building.place(room))
		"LURE", "SPY":
			doing = {"LURE": "Going to where people made noise", "SPY": "Watching people through a gap or a grille"}[state] if _peek(it, "_after_men", false) else doing
		"LAY":
			doing = "Turning a body into one of its own" if game.converts.turning.is_working() else doing
		"FEED":
			doing += " a body"
		"HUNT", "STALK", "WATCH", "CHARGE", "LASH":
			doing = "Hunting people" if after_people and not state in ["CHARGE", "LASH"] else doing
	if it.revenge.is_on() and state != "GRAB":
		doing = "Coming for whoever killed one of its converts"
	if state == "BLIND" and it.hunt.smashing.is_on():
		doing = "Smashing a light that somebody set up"
	if it.screech.is_on():
		doing = "Screaming for a convert that was killed" if it.revenge.is_on() else "Screeching at whoever it saw"
	elif it.ruse == "stroll" and it.looks_human():
		doing = "Walking about disguised as a person"
	var why := ""
	if it.is_hurt():
		why = "It is badly hurt and heals in its nest" if state != "SLEEP" else "It heard somebody near its nest, and gets up as soon as it can" if it.woken_by else "It is hurt, and up again in %d minutes" % ceili((it.hurt_until - it._game.traces.now()) * 60.0)
	elif it.woken_by:
		why = "It heard somebody near its nest"
	elif it.revenge.is_on():
		why = "It feels when one of its own dies"
	elif it.fury > 0.0:
		why = "It is furious"
	elif state == "SLEEP":
		why = "It rests at this hour"
	elif state in ["FEED", "DRAG"] or doing == "Going to a body":
		why = "It is " + it.hunger.words()
	elif after_people:
		why = "It knows that people are near, or they hurt it"
	elif state == "WRECK":
		why = "Without that room the whole building is dark"
		if it.place == MainPower.path():
			doing = "Breaking the cabinets of the main electrical room"
	elif state == "UNPLUG":
		why = "Light hurts it"
	elif state in ["OFF", "LEAVE"]:
		why = "Nothing more to find here"
	elif it.sure > 0.05:
		why = "It heard or noticed something %s" % _towards(game, it, it.heard_in, it.heard_x)
	elif state == "ROAM":
		why = "It has no trace of anybody"
	var bears := it.bears_now()
	var rows := [["Place", _here(game, it.place) + (", in a duct" if Building.is_duct(it.place) else "")],
		["Believes", "Somebody is %s, %d%% sure" % [_towards(game, it, it.heard_in, it.heard_x), it.sure * 100.0] if it.sure > 0.05 else "Nobody is near"],
		["Mood", "%s, %d%% roused%s" % [_first(it.mood.words()), it.roused * 100.0, ", furious" if it.fury > 0.0 or it.revenge.is_on() else ""]],
		["Hunger", _first(it.hunger.words()) + (", more so because it is hurt" if it.health_left() < 0.7 else "")],
		["Heals", _its_healing(it)],
		["Your home", "It knows where you live" if it.home_known >= Mimic.HOME_KNOWN else "%d%% of the way to knowing" % (it.home_known / Mimic.HOME_KNOWN * 100.0)],
		["Can do", _list(it.abilities.keys().map(func(id: String) -> String: return id.replace("_", " ")), "Nothing special yet")],
		["Hunts", "Desperate, no converts and no bodies" if it.hunt.is_desperate() else "Leaves most of it to its converts" if it.hunt.is_passive() else "Has enough for now" if it.hunt.is_sated() else "Looks for somebody"],
		["Looks into", _first(it.nosy.words())],
		["Avenges its converts on", _first(it.revenge.words())],
		["Sent one after", _first(it.hunt.envoys.words())],
		["Convert", _first(game.converts.turning.words())],
		["Main power", _first(it.sabotage.words())],
		["Generators", _first(it.generators.words())],
		["Stats", "Intelligence %d" % it.intelligence()]]
	rows.append_array(_mind_rows(game, it, _peek(it, "mind", null)))
	return _told("The Mimic", "the Father", doing, why, {"health": clampf(bears.x / maxf(bears.y, 0.01), 0.0, 1.0), "food": 1.0 - it.hunger.level}, rows)


## How fast the Mimic heals, in percent of its health for a minute of the clock.
static func _its_healing(it: Mimic) -> String:
	if it.wounds <= 0.0:
		return "It is whole"
	if it._beaten:
		return "Not before it is in its nest"
	var much := it.heals_now()
	var why := "it fights" if it._is_fighting() else "it is not in its nest" if it.place != it.nest else "it eats in its nest" if it.state == Mimic.State.FEED else "in its nest, fed" if it.hunger.is_fed() else "in its nest"
	return "%s hp a minute, %s" % [("%.1f" if much < 1.0 else "%.0f") % much, why]


# --- converts -------------------------------------------------------------------------------------------------------------

static func _of_convert(game: Game, one: Convert) -> Dictionary:
	var does := _key(Convert.Does, one.does)
	var prey: Object = _peek(one, "_prey", null)
	var doing: String = CONVERT_DOES.get(does, _plain(does))
	if does == "HUNTS" and _peek(one, "_pants", 0.0) > 0.0:
		doing = "Catching its breath after a charge"
	elif does == "FOLLOWS" and one.own._errand == "screams":
		doing = "Running to another convert that screamed"
	elif does == "FOLLOWS" and one.own._errand == "cocoon":
		doing = "Running to a cocoon that somebody hurts"
	elif does in ["GOES", "ROAMS"] and one.own.guards:
		doing = "Guarding the cocoon in %s" % _place(game, one.own.guards.place)
	elif does == "FOLLOWS" and one.own._errand:
		doing = "Going to put out a UV light for the Mimic" if one.own._errand == "lamp" else "Going to where shots fell" if one.own._errand == "shots" else "Going after somebody the Mimic has sent it to"
	elif does in ["GOES", "ROAMS"] and one.own.is_called_to():
		doing = "Going to where the Mimic was hurt" if one.own.called_to.first else "Looking around where the Mimic was hurt"
	elif does == "HUNTS":
		doing += " " + (prey.called if prey is Person and is_instance_valid(prey) else "you")
	elif does == "FOLLOWS":
		var whom := one.own.whom()
		doing += " %s, and calling for help" % (whom.called if whom else "somebody")
	elif does == "LOOKS_IN":
		doing += " " + _place(game, Building.place(one.own._room))
	if one.own.is_crawling() and not one.is_open():
		doing = "Crawling through a vent. " + doing if not does in ["GOES", "ROAMS"] else "Crawling through a vent to get to floor %d" % game.converts.floor_for(one)
	if one.is_talking():
		doing = "Talking to you"
	elif game.alife.stops.is_stopped(one):
		doing = "%s, like a person would be" % ("Being robbed" if game.alife.stops.is_robbed(one) else "Stopped by the police")
	elif game.alife.shouts.words_of(one):
		doing = game.alife.shouts.words_of(one) + ", like a person would"
	elif game.alife.gunpoint.holds(one):
		doing = AT_GUN[Gunpoint.Way.keys()[game.alife.gunpoint.way_of(one)]] + ", like a person would"
	var why := ""
	if does == "DRAGS":
		why = "The Mimic eats it, or makes another one of its own out of it"
	elif does == "HIDES":
		why = "It has killed somebody today. Only the Mimic can call it out, to scare you"
	elif one.is_open():
		why = "Its cover is gone"
	elif does == "FOLLOWS" and one.own._errand == "cocoon":
		why = "All of them feel it when a cocoon is hurt"
	elif does in ["GOES", "ROAMS"] and one.own.guards:
		why = "It had nothing else to do, and what grows in there is one of its own"
	elif does == "FOLLOWS" and one.own._errand:
		why = "It wants to see who is there"
	elif does == "FOLLOWS":
		why = "It acts like somebody in need until it is close enough to attack"
	elif does == "LOOKS_IN":
		why = "It and the Mimic suspect somebody in there"
	elif does == "CALLS":
		why = "It lures whoever comes to help"
	elif does == "GOES_ALONG":
		why = "They lock it up like anybody, until its face opens or they let it out" if game.alife.holding.has(one) else "They take it to where the others are"
	elif does == "BEGS" and one._met_here:
		why = "It keeps you here, and has called the Mimic without a word"
	elif does in ["COMES", "KNOCKS", "OUTSIDE", "BEGS", "LEADS", "STAYS"]:
		why = "It pretends to be a soldier, to get you out and into handcuffs" if one is TurnedSoldier else "It pretends to be a person to get you alone"
	elif does in ["GOES", "ROAMS"] and one.own.is_called_to():
		why = "The Mimic has called it, without a word"
	elif does == "ROAMS":
		var left: float = one.asks_from - game.traces.now()
		why = "It waits until it may ask you for help again, in %s" % _hours(left) if left > 0.0 and one.memory.get("known", false) else "It looks for somebody to trick"
	var rooms := one.own.rooms_in_mind()
	var rows := [["Faction", ITS_SIDE],
		["Place", _here(game, one.place)],
		["Suspects", _list(rooms.slice(0, NEWS).map(func(room: String) -> String: return "%s %d%%" % [_place(game, Building.place(room)), 100.0 * minf(1.0, game.mimic.hunt.how_sure(room))]), "No room")],
		["Disguise", "Gone, everybody sees what it is" if one.is_open() else ("You know what it is" if one.memory.get("known", false) else "You do not know what it is")],
		["Suspicion", one.guilt.words()],
		["You", "You have met" if one.memory.get("met", false) else "You never met"],
		["Bullets", "Hit %d times, dies at %d" % [one.hits, one.bears()]]]
	rows.append_array(_mind_rows(game, one, one.mind))
	rows.append(["One mind", "The Mimic knows everything that it sees and hears, and they share the rooms they suspect"])
	return _told(one.called, ITS_SIDE, doing, why, {"health": clampf(1.0 - one.hits / float(one.bears()), 0.0, 1.0)}, rows)


# --- the small ones -----------------------------------------------------------------------------------------------------------

static func _of_parasite(game: Game, one: Parasite) -> Dictionary:
	var them := game.parasites
	var does := _key(Parasite.Does, one.does)
	var now := game.traces.now()
	var rests := now < one.rests_until
	var whom := _called(game, one.prey)
	if one.holds and is_instance_valid(one.holds):
		whom = _called(game, Alife.id_of(one.holds))
	elif one.does == Parasite.Does.WRAPS and is_instance_valid(one._wraps):
		whom = _called(game, Alife.id_of(one._wraps.who))
	var doing: String = PARASITE_DOES.get(does, _plain(does))
	doing = doing % whom if "%s" in doing else doing
	var why := ""
	var fight := them.struggle_of(one.holds) if one.holds and is_instance_valid(one.holds) else null
	if fight:
		why = "They pull at it with both hands" if fight.phase == HeadStruggle.Phase.FIGHTS else "They lie there unconscious. After an hour it wraps them up" if fight.phase == HeadStruggle.Phase.LIES else "They fall"
		if fight.is_masked:
			why = "It finds no hold on the mask"
	elif does == "WRAPS":
		why = "What grows in there will be a convert"
	elif does == "FLEES":
		why = "Somebody hurt it" if one.hits else "It is done here"
	elif rests:
		doing = "Keeping out of the way" if does == "ROAMS" else doing
		why = "It rests, for another %s" % _hours(one.rests_until - now)
	elif does == "ROAMS" and one._goal:
		why = "On its way %s" % _towards(game, one, one._goal[0], one._goal[1])
	elif does in ["STALKS", "WINDS_UP", "LEAPS"]:
		why = "It sees them" if one.senses.has(one.prey) else "It knows where they were"
	var victims := them.struggles.filter(func(it: HeadStruggle) -> bool: return it.has_it() and not it.is_masked).map(func(it: HeadStruggle) -> String: return _called(game, Alife.id_of(it.who)))
	var hang := them.cocoons.map(func(it: Cocoon) -> String: return "%s, %s, hatches in %s%s" % [_called(game, Alife.id_of(it.who)), _place(game, it.place), _hours(maxf(0.0, it.ripe_at - now)), ", guarded by " + it.guard.called if is_instance_valid(it.guard) else ""])
	var rows := [["Faction", "Mimic faction, parasite"],
		["Place", _here(game, one.place)],
		["Shots", "Hit %d times, dies at %d" % [one.hits, int(Cast.of("father", "parasite_bears"))]],
		["On somebody's head", _list(victims, "Nobody has one on the head")],
		["Cocoons", _list(hang, "None")],
		["Webs", "%d in the building" % them.webs.all.size()],
		["Others", "%d alive, at most %d%s" % [them.alive().size(), them.most(), ", the next one in " + _hours(maxf(0.0, them.due[0] - now)) if them.due else ""]]]
	return _told(one.title(), "parasite", doing, why, {"health": one.health_left()}, rows)


# --- soldiers and the pilot ---------------------------------------------------------------------------------------------------

static func _of_soldier(game: Game, man: Soldier) -> Dictionary:
	var squad := game.squad
	var said := _soldier_does(game, man)
	var rows := [["Place", _here(game, man.place)]]
	if man != squad.pilot:
		var task := _key(Squad.Task, squad.task)
		rows.append(["Team", TASKS.get(task, _plain(task)) + (", floor %d" % squad.sweep.floor_now if task == "SEARCH" and squad.sweep.floor_now else "")])
	rows.append_array(_mind_rows(game, man, man.mind))
	rows.append(["Your name", "%s with them, %+d" % [Social.word(game.alife.social.name_with("military")), roundi(game.alife.social.name_with("military"))]])
	rows.append(["Trusts you", "Yes, you showed an ID" if squad.is_cleared() else ("No, they shoot at you" if squad.outlaw else ("No, you have no ID and were sent home" if squad.detention.is_sent() else "Not yet, wants to see an ID"))])
	if squad.screening.stage != Screening.Stage.NONE:
		var stage := _key(Screening.Stage, squad.screening.stage)
		rows.append(["Blood test", {"DUE": "They want your blood", "WAITS": "Running, ready in %s" % _hours(squad.screening.left()), "AGAIN": "They want another sample", "CLEAN": "You are clean", "POSITIVE": "You are infected"}.get(stage, _plain(stage))])
	rows.append(["Carries", "%d rounds, %d magazines, %d flashbangs, %d meals, %d water" % [man.kit.get("rounds", 0), man.kit.get("magazines", 0), man.kit.get("flashbangs", 0), man.kit.get("rations", 0), man.kit.get("water", 0)]])
	if Medics.is_medic(man):
		rows.append(MEDIC)
		rows.append(["Dressings", "%d bandages, %d disinfectant" % [man.kit.get("bandages", 0), man.kit.get("disinfectant", 0)]])
	if man == squad.pilot:
		rows.append(["Asked to bring", squad.supplies.in_words(squad.supplies.order) if squad.supplies.order else "Nothing extra"])
	else:
		rows.append(["Stats", "Intelligence %d" % int(Cast.of(man.look, "intelligence"))])
	return _told(man.called, "pilot" if man == squad.pilot else "soldier", said[0], said[1], man.needs.levels, rows)


## [what, why]. In the order in which Squad decides, from what cannot wait to what fills the day.
static func _soldier_does(game: Game, man: Soldier) -> Array:
	var squad := game.squad
	var does := _key(Soldier.Does, man.does)
	var levels := man.needs.levels
	var task := _key(Squad.Task, squad.task)
	if does == "DOWN":
		return ["Lying unconscious", "Wakes up by themselves" if man.comes_to > 0.0 or man == squad.pilot else ("Wounded and rests by the fire" if man.place == Squad.ROOF else "Wounded and cannot walk")]
	if man.is_carried:
		return ["Being dragged to safety", "Wounded and cannot walk"]
	if man.carries:
		return ["Dragging %s to safety" % man.carries.surname(), "%s is wounded and cannot walk" % man.carries.surname()]
	if man.is_talking():
		return ["Talking to you", ""]
	var heals := _heals(game, man)
	if heals:
		return heals
	if game.work_lights.words(man):
		return [game.work_lights.words(man), "It is too dark to work"]
	if does == "SLEEPS":
		return ["Sleeping", "It is their time to sleep" + (", until %s" % _clock(_end_of(_sleep_of(game, man), game.clock.hour)))]
	if does == "EATS":
		return ["Drinking a coffee and eating" if man == squad.pilot else "Eating", "Hungry"]
	if does == "DRINKS":
		return ["Drinking", "Thirsty"]
	if squad.vanguard.has(man):
		return squad.vanguard.words(man)
	if task in ["CONTACT", "FALL_BACK", "HOLD"]:
		var fights: String = {"CONTACT": "Fighting the Mimic", "FALL_BACK": "Falling back", "HOLD": "Holding the helicopter"}[task]
		return ["%s: %s" % [fights, BODY_DOES[does].to_lower()] if does in ["SHOOTS", "RELOADS", "THROWS", "HELD", "FLINCHES", "FALLS"] else fights, "The Mimic is here" if task == "CONTACT" else "The Mimic is too strong here"]
	if task == "HOSTILE" and man != squad.pilot:
		return ["Shooting at you" if does in ["AIMS", "SHOOTS"] else "Coming after you", {"infected": "Your blood test was positive", "runaway": "You ran from them", "pilot": "You hurt the pilot", "reputation": "You are known for killing people", "no_id": "You have no ID and left your apartment", "armed": "You have a gun in your hands"}.get(squad.outlaw, "")]
	if does in ["SHOOTS", "RELOADS", "HELD", "FLINCHES", "FALLS"]:
		return [BODY_DOES[does], ""]
	if does == "WORKS":
		return _soldier_works(game, man)
	if man == squad.pilot:
		return _pilot_does(game, man, does, task)
	if squad.casualty.wounded() and squad.casualty.wounded() != man:
		return ["Looking after %s" % squad.casualty.wounded().surname() if task == "RESCUE" else "Covering %s" % squad.casualty.wounded().surname(), "%s is wounded" % squad.casualty.wounded().surname()]
	if squad.leads.is_on() and man == squad.leads.follower():
		var now := squad.leads.now
		var what: String = LEADS.get(now.kind, now.kind)
		return ["%s %s %s" % ["Checking" if now.get("who", "") == "" or now.kind in ["noise", "seen"] else "Following", what, _towards(game, man, now.place, now.x, now.get("side", 0.0))], "Wants to know who or what that was"]
	if squad.is_wary() and does == "AIMS":
		return ["Aiming and waiting", "Heard the Mimic, or expects it"]
	if squad.sweep.is_with_you() and man == squad.called("conner"):
		return ["Walking with you", "Protects you now that they know you"]
	if task == "CHECK":
		return ["Checking who you are", "They want to see an ID"]
	if task == "ESCORT":
		return ["Taking you up to the helicopter", "Your blood test was clean"]
	if task == "BOARD":
		return ["Boarding the helicopter", "It leaves now"]
	if does in ["CLIMBS", "LANDS"]:
		return ["Climbing the rope", TASKS.get(task, "")]
	if task == "SEARCH" and not (squad.sweep.solo and man != squad.leader()):
		return _searches(game, man, does)
	if task == "CHECKPOINT" and not game.building.checkpoint:
		return ["Setting up the checkpoint" if does == "LISTENS" else "Going to the elevator on floor 25", "You have to give blood there before you may fly"]
	return _off_duty(game, man, does, levels)


## [what, why] for a medic at work and for whoever is looked after, or [].
static func _heals(game: Game, who: Soldier) -> Array:
	var whom := game.medics.patient_of(who)
	if whom:
		var called: String = "their own wound" if whom == who else ("you" if whom is Survivor else whom.called)
		var health: float = (game.needs if whom is Survivor else whom.needs).levels.health
		return [_so_far("Treating " + called, game.medics.done(who)) if who.does == Soldier.Does.WORKS else "Going to treat " + called, "Health is at %d%%, a medic can bring it up to 70%%" % (health * 100.0)]
	if game.medics.holds(who):
		return ["Being treated by " + game.medics.medic_of(who).called, _hurt(who.needs)]
	return []


static func _soldier_works(game: Game, man: Soldier) -> Array:
	var squad := game.squad
	if man == squad.pilot:
		if squad.supplies.is_out():
			return _brings(squad)
		if squad.craft_guard.can_repair():
			return [_so_far("Repairing the helicopter", squad.craft_guard.repaired / CraftGuard.REPAIR_TAKES), "It is broken, and somebody brought a repair kit"]
		if (man as Pilot).is_tending():
			return ["Checking the helicopter", "Nothing is near, and it has to fly"]
		return ["Lighting the fire", "It gets dark"]
	if squad.casualty.wounded():
		return [_so_far("Treating %s" % squad.casualty.wounded().surname(), man._for / Casualty.TREATS_FOR), "%s is bleeding" % squad.casualty.wounded().surname()]
	if squad.sweep.is_at_ropes(man):
		return [_so_far("Rigging the ropes", squad.sweep.rope_done()) + ", %d minutes to go" % ceili(squad.sweep.rope_left() * 60.0), "Everybody from this floor goes up on them"]
	if Building.GENERATORS.values().any(func(at: Array) -> bool: return man.place == Building.place(at[0])):
		var number := game.building.floor_of(man.place)
		return [_so_far("Repairing the generator", squad.sweep.engine_work.get(number, 0.0) / Sweep.ENGINE_TAKES), "The floor has no power"]
	if squad.breach.is_at_it():
		return [_so_far("Breaking through what blocks the hall", squad.breach.done()), "There is no other way"]
	return [_so_far("Repairing the hall switch", (game.dangers.chores[man.id_of()].for_ if game.dangers.chores.has(man.id_of()) else man._for) / Sweep.MENDS_FOR), "This hall is dark"]


## Reyes on one of her two trips a day.
static func _brings(squad: Squad) -> Array:
	var goods := squad.supplies
	match goods.step:
		Supplies.Step.LOADS: return ["Packing supplies", "%s are left in the helicopter" % goods.in_words(goods.stock)]
		Supplies.Step.DOWN: return ["Bringing supplies to floor %d" % squad.rests_on(), "Carries " + goods.in_words(goods.cargo)]
		Supplies.Step.THERE: return ["Staying at the checkpoint for %d more minutes" % ceilf(goods.hours_left() * 60.0), "She brings supplies twice a day"]
	return ["Going back up to the helicopter", "Nobody guards it while she is away"]


static func _pilot_does(game: Game, man: Soldier, does: String, task: String) -> Array:
	if game.squad.supplies.is_out():
		return _brings(game.squad)
	var guard := game.squad.craft_guard
	if guard.step != CraftGuard.Step.CALM:
		return [{"STOP": "Telling you to stop", "LAST": "Warning you for the last time", "FIRE": "Shooting at you"}.get(_key(CraftGuard.Step, guard.step), "Watching you"), "You came too close to the helicopter alone"]
	if does == "READS":
		return ["Taking a break", "Nothing is near"]
	if task == "ALONE":
		return ["Waiting for the others", "Nobody has come back"]
	if does == "WALKS":
		return ["Walking around the helicopter", "Guards it"]
	return ["Guarding the helicopter", "They cannot leave without it"]


static func _searches(game: Game, man: Soldier, does: String) -> Array:
	var squad := game.squad
	var sweep := squad.sweep
	var why := "They clear floor %d: halls, then power, then doors" % sweep.floor_now if sweep.floor_now else "They are on their way back"
	var door: String = _peek(squad, "_door", "")
	var target: Array = _peek(squad, "_target", [])
	if _peek(squad, "_packs", false):
		return ["Going up to the helicopter", "It leaves soon"]
	if sweep.brings:
		return ["Bringing %s to safety" % sweep.brings.called, "Found them behind a door"]
	if man != squad.leader() and not (squad.breach.is_at_it() and does == "WORKS"):
		return ["Covering the back" if does != "WALKS" else "Following %s" % squad.leader().surname(), why]
	if squad.breach.is_at_it() and does == "WORKS":
		return [_so_far("Breaking through what blocks the hall", squad.breach.done()), "There is no other way"]
	if _peek(squad, "_inside", false):
		return ["Searching %s" % _place(game, man.place), "The door was open"]
	if _peek(squad, "_lamps_left", 0) > 0:
		return ["Setting up lamps and sandbags" if does == "LISTENS" else "Preparing the camp on floor 26", "They need a safe place first"]
	if target and squad.for_police:
		return ["Going to the police %s" % _towards(game, man, target[0], target[1]), "The police called over the radio"]
	if target:
		return ["Checking a flare or a noise %s" % _towards(game, man, target[0], target[1]), "Somebody may need help there"]
	if sweep.stacks():
		return ["Setting up the checkpoint at the elevator", "Everybody meets here if they get split up"]
	if squad.raid.is_on():
		return ["Going for the nest of the Mimic", "It sleeps on the floor of their outpost"]
	if sweep.is_scouting():
		return ["Scouting the halls of " + Sweep._in_words(sweep._looks_at_floors), "They want to know the way before they move"]
	if door:
		var room := _place(game, Building.place(door))
		if squad.rescue.expects(door):
			why = "Somebody on their list lives there"
		if does == "KNOCKS":
			return ["Knocking at %s" % room, why]
		return ["Waiting for an answer at %s" % room if does == "LISTENS" else "Going to knock at %s" % room, "You called them there" if _peek(squad, "_visits", "") == door else why]
	if sweep.floor_now and not sweep.floor_now in sweep.floors:
		return ["Looking round" if does == "GUARDS" else "Walking through the halls of floor %d" % sweep.floor_now, why]
	return ["Going back to the camp" if game.building.camp else "Going back to the roof", "This floor is done"]


static func _hurt(needs: Needs) -> String:
	if needs.levels.health >= Medics.HEALS_TO - Medics.SCRATCH and needs.levels.blood < Medics.THIN:
		return "Lost blood, %d%% is left" % (needs.levels.blood * 100.0)
	return "Hurt, health is at %d%%" % (needs.levels.health * 100.0)


static func _off_duty(game: Game, man: Soldier, does: String, levels: Dictionary) -> Array:
	var squad := game.squad
	var which := squad.men.find(man)
	var hour := game.clock.hour
	var guards: bool = which >= 0 and Squad.GUARD[which].any(func(span: Array) -> bool: return Person.is_in(span, hour))
	if does == "READS":
		return ["Reading a book", "Off duty, it calms them down"]
	if does == "GUARDS" or guards and not does in ["WALKS", "STANDS"]:
		return ["On guard", "Their shift, until %s" % _clock(_end_of(Squad.GUARD[which], hour)) if guards else "Keeps an eye on the hall"]
	if does == "WALKS":
		if levels.food < (0.3 if guards else Person.EATS_BELOW):
			return ["Going to eat", "Hungry"]
		if which >= 0 and Person.is_in(Squad.SLEEP[which], hour):
			return ["Going to sleep", "It is their time to sleep"]
		if guards:
			return ["Walking to the other end of the post", "On guard until %s" % _clock(_end_of(Squad.GUARD[which], hour))]
		return ["Stretching their legs", "Off duty"]
	return ["Standing around", "On guard" if guards else "Off duty"]


static func _sleep_of(game: Game, man: Soldier) -> Array:
	if man == game.squad.pilot:
		return [Pilot.SLEEPS]
	if man is Folk:
		return [man.schedule[0]] if man.schedule else []
	var which := game.squad.men.find(man)
	return [Squad.SLEEP[which]] if which >= 0 else []


# --- people who live here ------------------------------------------------------------------------------------------------------

static func _of_folk(game: Game, one: Folk) -> Dictionary:
	var band := game.alife.band_of(one)
	var said := _folk_does(game, one, band)
	var group: Faction = game.factions.of(one.faction)
	var rows := [["Place", _here(game, one.place)], ["Group", group.called if group and group.called else one.faction]]
	var together := game.alife.groups.of(band)
	if together:
		rows[1][1] = together.called
		rows.append(["Goal", "%s, %d%%" % [Groups.GOALS[together.goal].words, roundi(game.alife.groups.progress(together) * 100.0)] if together.goal else "None yet"])
	rows.append_array(_tenant(one))
	if one is Civilian and one.is_awake():
		var you := Regard.in_words(game, one)
		rows.append(["You", you[0] + (": " + you[1].to_lower() if you[1] else "")])
		var why := Openers.choose(game, one)
		rows.append(["For you", "Wants to talk %s" % Openers.WORDS[why.what] if why and Regard.comes_for(game, one, why.kind) else "Nothing to tell you"])
	if band:
		rows.append(["Home", (_here(game, Building.place(band.home)) if band.home else "None") + (", boarded up" if band.living and band.living.is_boarded() else "")])
		var way: String = Living.WAYS[band.living.way].name if band.living else WAYS.get(band.does, band.does)
		rows.append(["Way of life", way + (", %d of %d meals put by" % [band.living.meals(), band.living.enough] if band.living else "")])
	if one is Civilian and band and band.living:
		var since: float = game.traces.now() - one.talked_at
		rows.append(["Anxiety", "%d%%, %s" % [one.anxiety * 100.0, "has not talked to anybody yet" if since > 900.0 else ("talked just now" if since < 1.0 else "last talked %d hours ago" % int(since))]])
		var others: Array = band.living.own().filter(func(other: Civilian) -> bool: return other != one).map(func(other: Civilian) -> String: return other.called)
		rows.append(["Lives with", ", ".join(others) if others else "Nobody"])
		rows.append(["Doors", "Picks locks, %d left" % one.pack.count("lockpick") if one.data.picks else ("Kicks them in" if band.living.breaks_in() else "Cannot open locked ones")])
	rows.append_array(_mind_rows(game, one, one.mind))
	rows.append(["You", "Would attack you" if game.alife.is_hostile(one, game.survivor) else "%s%s" % [Opinions.word(one.mind.opinions.of("player")), "" if one.memory.get("met", false) else ", never talked to you"]])
	rows.append(["Carries", "%d meals, %d water%s" % [one.kit.get("rations", 0), one.kit.get("water", 0), ", a gun with %d rounds" % one.kit.get("rounds", 0) if one.has_gun() else (", a blade" if one is Civilian and one.has_blade() else ", no weapon")]])
	if Medics.is_medic(one):
		rows.append(MEDIC)
	rows.append(["Stats", "Intelligence %d, courage %d%%" % [int(one.data.intelligence), one.mind.nerve() * 100.0]])
	return _told(one.called, "police" if one is Officer else ("civilian" if one is Civilian else "resident"), said[0], said[1], one.needs.levels, rows)


## Who they are in the building's list, and whether they have an ID to show the soldiers. Nothing for anybody else.
static func _tenant(one: Folk) -> Array:
	var listed := Residents.called(one.called)
	if listed.get("about", "") == "":
		return []
	return [["Who", "%s, %s, moved in %s" % [listed.work, listed.age, listed.since]], ["Story", listed.about], ["ID", "Has one" if Residents.has_id(one.data) else "None"]]


static func _folk_does(game: Game, one: Folk, band: Band) -> Array:
	var does := _key(Soldier.Does, one.does)
	if does == "DOWN":
		if one.dying:
			return ["Bleeding to death", "Stabbed. %.1f hours left, only a bandage helps" % (BleedingOut.LASTS - one.dying.hours)]
		return ["Lying on the floor, badly hurt", "May bleed out if nobody helps"]
	if one.is_talking():
		return ["Talking to you", ""]
	if game.alife.gun_orders.holds(one):
		return ["Aiming at you", "You point a gun at the police"] if game.alife.gun_orders.is_aimed_at(one) else ["Watching your hands", "They see that you have a gun"]
	if game.alife.shouts.words_of(one):
		return [game.alife.shouts.words_of(one), "You yelled at them"]
	if game.alife.gunpoint.holds(one):
		return [AT_GUN[Gunpoint.Way.keys()[game.alife.gunpoint.way_of(one)]], "You point a gun at them" if game.alife.gunpoint.way_of(one) != Gunpoint.Way.NONE else "They see that you have a gun"]
	if game.work_lights.words(one):
		return [game.work_lights.words(one), "It is too dark to work"]
	var heals := _heals(game, one)
	if heals:
		return heals
	if one.is_chatting() and game.alife.quarrels.is_in(one) and game.alife.social.partner(one):
		return ["Arguing with %s" % game.alife.social.partner(one).called, "Both want what is in there"]
	if game.alife.greetings.waits_for_me(one):
		return ["Coming over to talk to you", "They saw you, or you called them"]
	if game.alife.greetings.stands_around(one):
		return ["Looking at you", "Only for a second, somebody talks to you"]
	if game.alife.greetings.holds(one):
		var with := game.alife.greetings.partner(one)
		return ["Stopping to talk to %s" % (with.called if with is Folk else "somebody"), "They saw each other and have time"]
	if one.is_chatting():
		return ["Talking to %s" % game.alife.social.partner(one).called, "They met, and there is time"]
	if does == "SLEEPS":
		return ["Sleeping", "It is their time to sleep, until %s" % _clock(_end_of(_sleep_of(game, one), game.clock.hour))]
	if does == "EATS":
		return ["Eating", "Hungry"]
	if does == "DRINKS":
		return ["Drinking", "Thirsty"]
	var rescue := game.squad.rescue
	if rescue.keeps(one):
		var about: Dictionary = rescue.with.get(one.id_of(), {})
		if one.pose in ["hands_up", "gives_arm"]:
			return ["Giving blood" if one.pose == "gives_arm" else "Standing still for the soldiers", "They want to see an ID and to know that nobody is infected"]
		if rescue.is_up(one):
			return ["Waiting at the fire on the roof", "Clean, and flies out with the soldiers"]
		if about.get("escorted", false):
			return game.alife.withdrawal.words()
		if about.get("wanders", 0.0) > 0.0:
			return ["Wandering off", "The soldiers call them back"]
		if rescue.waits(one) and game.building.camp:
			return ["Waiting at the soldiers' camp" if about.get("there", false) else "Going to the soldiers' camp", "Clean, and flies out with them" if about.get("clean", false) else "Nobody goes up to the helicopter without a clean blood test"]
		if about.get("sampled", false) and not about.get("clean", false):
			return [_so_far("Waiting for the blood test", 1.0 - (about.result_at - game.traces.now()) / Rescue.TAKES), "Nobody flies out before the result is there"]
		return ["Staying with the soldiers", "Wants to fly out with them" if about.get("clean", false) else "Waits for the blood test, then flies out with them"]
	if rescue.listed.has(one.id_of()) and rescue.must_stay_in(one) and (rescue._is_home(one) or band and band.living and band.living.job.get("deed", "") == "go_home"):
		return ["Waiting at home for the soldiers" if rescue._is_home(one) else "Going home", "The soldiers know the apartment and come when it is the turn of this floor"]
	if band == null:
		return [BODY_DOES.get(does, _plain(does)), ""]
	if game.alife.grille_watch.holds(one):
		return ["Aiming at a grille" if one.does == Soldier.Does.AIMS else "Running to a grille", "Something is breaking through the weld"]
	if game.alife.briefing.holds(one):
		return ["Lining up in front of you", "They want to know what to do next"]
	if game.alife.arrests.has(one):
		return ["In handcuffs, on their knees", "The detective had them detained"]
	if game.alife.stops.is_stopped(one):
		return ["Stopped by the police", "On the ground, in handcuffs, and they ask questions"] if not game.alife.stops.is_robbed(one) else ["Being robbed", "On the ground, with a gun in their back"]
	if game.alife.stops.holds(one):
		return [AT_STOP[game.alife.stops.scenes[one.id_of()].step], "Takes what others have" if one is Outlaw else "They stop everybody they do not know" if not game.alife.stops.is_desperate(one) else "They have nothing left to eat or drink"]
	if game.alife.holding.has(one):
		return ["Locked up by the police", "%s. They let them out in %d hours" % ["They want to see whether the face stays shut" if game.alife.holding.inside[one.id_of()].get("look", false) else "No ID", ceili(game.alife.holding.hours_left(one))]]
	if game.alife.holding.asks(one):
		return ["Asking you for an ID", "They ask everybody once"]
	if game.alife.holding.sends(one):
		return ["Going to a cell", "Somebody in there has to eat, or can go"]
	if game.alife.custody.is_held(one):
		return ["Following %s to a cell" % game.alife.custody.escort_of(one).called, "They know that faces lie, so everybody sits in a cell first" if game.alife.custody.with[one.id_of()].get("look", false) else "No ID, so the police lock them up for a day"]
	if game.alife.custody.keeps(one):
		return ["Following %s to the checkpoint" % game.alife.custody.escort_of(one).called, "The police said it is safe there"]
	if game.alife.partners.keeps(one):
		if game.alife.orders.order_of(one):
			return ["Staying where you told them to, keeping watch", "You asked"]
		return ["Following you", "You are police too, and you asked" if one is Officer or one is NightGuard and game.alife.holding.is_colleague() else "You are friends, and you asked"] if game.alife.partners.with[one.id_of()].waits <= 0.0 else ["Waiting for you", "Lost sight of you"]
	var wants := _key(Band.Wants, band.wants)
	var foe := _called(game, _peek(band, "_foe", ""))
	var to := _place(game, band.goal[0]) if band.goal else ""
	if does in ["SHOOTS", "RELOADS", "HELD", "FLINCHES", "FALLS"]:
		return [BODY_DOES[does], "In a fight with %s" % foe if wants == "FIGHT" else ""]
	if one != band.leader() and wants == "DO" and band.living and band.living.job.get("there", false) and one.place == band.living.job.place:
		if does == "WORKS":
			return _at_job(game, one, band)
		if does == "GUARDS":
			return [_so_far("Keeping watch while %s works" % ("the other one" if band.leader().does == Soldier.Does.GUARDS else band.leader().called), Deeds.of(band.living.job.deed).done(band.living, one, band.living.job)), "There is only room for one at it"]
	if one != band.leader() and wants in ["ROAM", "LOOT", "HUNT", "LOOK", "DO"]:
		return ["Following %s" % band.leader().called, "They stay together"]
	match wants:
		"FIGHT": return ["Fighting %s" % foe, "Thinks they can win"]
		"FLEE": return ["Running from %s%s" % [foe, " to %s" % to if to else ""], "Has no ID, and the soldiers shoot" if rescue.wanted.has(one.id_of()) else "Too dangerous to fight"]
		"HIDE": return ["Hiding, low and quiet", "Afraid that something is near"]
		"LOOK": return ["Checking what is %s" % _towards(game, one, band.goal[0], band.goal[1]) if band.goal else "Looking round", "Noticed something there"]
		"HUNT": return ["Looking for enemies in %s" % to if to else "Looking for enemies", "Hates them"]
		"LOOT": return ["Searching %s for food" % to if one.place == (band.goal[0] if band.goal else "") else "Going to search %s" % to, _hungry(one)]
		"ROAM": return ["Walking to %s" % to if to else "Walking about", "Has not been there for a while"]
		"DO":
			var job: Dictionary = band.living.job if band.living else {}
			if job.is_empty():
				return ["Thinking about what to do next", ""]
			return _at_job(game, one, band)
		"REST":
			if band.home and one.place != Building.place(band.home):
				return ["Walking home to %s" % _place(game, Building.place(band.home)), "Wants to rest"]
			return ["Resting at home" if band.home else "Resting", "Nothing urgent" if not band.living or not band.living.is_shut_in() else "Boarded up and afraid to go out" if band.living.is_afraid() else "Boarded up"]
	return [_plain(wants), ""]


## [what, why] about the job of their group, and how much of it is done.
static func _at_job(game: Game, one: Folk, band: Band) -> Array:
	var job: Dictionary = band.living.job
	var deed := Deeds.of(job.deed)
	var says := deed.says(band.living, one, job)
	if says:
		return [says, _why_deed(one, band, job.deed)]
	var words: Array = DEEDS.get(job.deed, ["Going to %s: " + deed.words, _first(deed.words)])
	var line: String = words[1 if job.get("there", false) or one.place == job.place else 0]
	line = line % _place(game, job.place) if line.contains("%s") else line
	return [_so_far(line, deed.done(band.living, one, job)) if job.get("there", false) else line, _why_deed(one, band, job.deed)]


## "Repairing the radio, 34%". Below 0 there is nothing to count.
static func _so_far(words: String, part: float) -> String:
	return words if part < 0.0 else "%s, %d%%" % [words, mini(99, floori(part * 100.0))]


static func _why_deed(one: Folk, band: Band, deed: String) -> String:
	if band._game.alife.orders.is_at_work(one):
		var order := band._game.alife.orders.order_of(one)
		return "You told them: %s" % OrderPlan.sentence(order.plan) if order.has("plan") else "You told them to: %s" % (OrdersTalk.LIST[order.what][0].to_lower() if OrdersTalk.LIST.has(order.what) else "bring somebody to a cell")
	match deed:
		"visit": return "Has not talked to anybody for too long" if one.anxiety >= Company.SEEKS else "Looks in on a friend"
		"bring": return "Somebody moved in with somebody"
		"search", "pick_up", "strip_body", "beg", "plead", "rob", "hold_up", "ask_soldiers", "fetch":
			return "%s. Has %d of the %d meals they want" % [_hungry(one), band.living.meals(), band.living.enough]
		"lead_away", "guard_girl", "ask_ransom", "fetch_ransom": return "Her father has food and water, and pays for her"
		"pay_ransom": return "They hold a daughter of the Vances"
		"drink": return "Has %d bottles of water, %s" % [band.living.bottles(), "thirsty" if one.needs.levels.water < LOW else "wants more"]
		"store": return "Food is safer at home"
		"take_own": return "They know where it lies"
		"board_up": return "Afraid of what they saw or heard" if band.living.is_afraid() or not band._game.alife.groups.wants_door(band) else "Their group wants a door that holds"
		"leave_word": return "You know them, and they live somewhere else now"
		"scout", "move":
			return "Has no home" if band.home == "" else ("The Mimic sleeps on their floor" if one.mind.hive.is_neighbor() else "It came to them at home" if band.living.must_go else "Never stays in one flat for long")
		"claim": return "Wants more than one flat"
		"look_around": return "Wants to know what is out there"
		"look_for_way": return "Wants to get out of here and knows of no way yet"
		"scout_ahead", "open_way", "get_there", "light_flare", "seek_flare": return Escape.PLANS[band.living.escape.plan].words if band.living.escape.plan else ""
		"leave", "pack": return "The gas of the dead is too thick for them there" if one.mind.keep_out.gas.keys().any(one.mind.keep_out.chokes_in) else "The Mimic sleeps on that floor" if one.mind.hive.shuns(one.place) else "Somebody told them to stay away from there"
		"clear_way": return "The stairs between 22 and 23 are blocked"
		"light": return "Wants daylight in here" if band.living.game.clock.night() < 0.5 and not band.living.is_afraid() else ("Afraid of being seen" if band.living.is_afraid() else "It is dark outside")
		"let_light_in": return "Sees too little in there"
		"warn": return "Saw it, and wants the others to know"
		"board": return "Has something to tell the others" if not one.mind.untold.is_empty() else "Wants to know what others write"
		"power": return "Wants light at home and dares to try"
		"engine": return "The whole floor has no power"
		"gather_engine": return "The whole floor has no power, and they don't want to go in there alone"
		"find_plug": return "The generator lacks a spark plug" if band.living.needs_plug else "The switch of their hall is broken"
		"open_to_engine": return "Something is in the way to a generator"
		"take_plug": return "Found none anywhere, and heard a generator run there"
		"mains": return "Knows why it is dark at home, and dares to go up there"
		"call_out": return "Hopes that somebody answers"
		"escort", "collect": return "Nobody is left behind"
		"tend": return "Knows how to treat wounds"
		"take_tag": return "It goes home, even if the one who wore it does not"
		"report": return "They have a helicopter"
		"start_engine": return "Power comes first on every floor"
		"mend_mains": return "The generator runs, and the floor is still dark"
		"watch_screens": return "Somebody has to keep an eye on the floor"
		"hang_note": return "Others should know where the police are"
		"pick_door": return "Floor 22 is locked from the stairs"
		"clear_radio_way", "force_store", "fetch_part": return "Their radio receives, but it cannot send without a new part"
		"breach": return "Somebody told them to open it"
		"check_doors": return "They secure the floors around their base before they go for the part for the radio"
		"repair_radio": return band._game.alife.police_radio.how_it_came()
		"fit_part": return "With a radio that works they reach the soldiers"
		"call_radio": return "The radio works again"
		"hold_post": return "The soldiers said over the radio that they come"
		"clear_post": return "The stairs up from their floor are blocked"
		"signal": return "Helicopters answer a flare"
		"scout_route": return "Plans the way to the next stop"
		"move_up": return "Rested and scouted long enough here, and the roof is where help lands"
		"catch_up": return "The others moved up and said so over the radio"
		"clear_stairs", "hang_rope", "open_roof": return "It is in the way to the roof"
		"await": return "Their flare is burning"
		"assist", "guard_flight": return "Works with the soldiers now"
		"supply": return "They need a flare, plugs for the light and scrap for the vents" if band.living is Duty and band.living.total("flare") == 0 else "They need plugs for the light and scrap for the vents"
		"kit_up", "deposit": return "Everything goes through the locker"
		"secure": return "Part of their floor is dark"
		"weld": return "It comes out of the vents"
		"base_light": return "There is power, and it is still dark at home"
		"set_uv": return "The generator runs, and those lights burn on nothing else"
		"set_gear", "ask_gear": return "Three cameras and three sensors watch where nobody stands"
		"pin_map": return "Everybody should know where it was seen"
		"gear_for_police": return "The police asked for it"
		"sound_off", "knock": return "Looks for people who are still alive"
	return ""


static func _hungry(one: Person) -> String:
	return "Starving" if one.needs.levels.food < 0.2 else ("Hungry" if one.needs.levels.food < LOW else "Not hungry yet")


static func _of_refugee(game: Game, one: Refugee) -> Dictionary:
	var follows := one == game.squad.sweep.brings
	var doing := "Following the soldiers to the roof" if follows else ("Sitting by the fire" if one.does == Soldier.Does.READS else "Walking to the fire")
	return _told(one.called, "refugee", "Talking to you" if one.is_talking() else doing, "The soldiers found them" if follows else "Waits for a seat in the helicopter", {}, [["Place", _here(game, one.place)], ["You", "You have met" if one.memory.get("met", false) else "You never met"]])


# --- what goes on in a head ------------------------------------------------------------------------------------------------------

static func _mind_rows(game: Game, who: Object, mind: Variant) -> Array:
	if not mind is Mind:
		return []
	var rows := []
	var seen := []
	var hints := []
	for id: String in mind.senses.knows:
		if mind.senses.has(id):
			seen.append(_called(game, id))
		elif mind.senses.suspects(id):
			hints.append("something %s" % _towards(game, who, mind.senses.knows[id].place, mind.senses.knows[id].x) if mind.senses.knows[id].place else "something that moves")
	rows.append(["Sees", _list(seen + hints, "Nobody")])
	var known := []
	for one: Dictionary in mind.news():
		if not mind.senses.has(one.who) and known.size() < NEWS:
			known.append("%s %s %s, %s, %d%% sure" % [HOW.get(one.how, _first(one.how)), _called(game, one.who), _towards(game, who, one.place, one.x), _ago(game, one.at), one.sure * 100.0])
	for i in known.size():
		rows.append(["Knows" if i == 0 else "", known[i]])
	if known.is_empty():
		rows.append(["Knows", "Has not noticed anybody else"])
	if mind.latest and not str(mind.latest.what).begins_with("learned:"):
		rows.append(["Last found", "%s %s, %s" % [_first(LATEST.get(mind.latest.what, "found traces of the Mimic")), _towards(game, who, mind.latest.place, mind.latest.x), _ago(game, mind.latest.at)]])
	var thinks := []
	for id: String in mind.opinions.everybody().slice(0, NEWS):
		var why: Array = mind.opinions.reasons(id)
		thinks.append("%s %+d: %s" % [_called(game, id), roundi(mind.opinions.of(id)), mind.opinions.why(why[0][0]).to_lower() if why else "forgotten"])
	for i in thinks.size():
		rows.append(["Thinks of" if i == 0 else "", thinks[i]])
	if mind.is_its_own(): # nothing about the Mimic to learn, and nothing to fear
		return rows
	if mind.trauma.all:
		var worst: Dictionary = mind.trauma.worst_first()[0]
		rows.append(["Trauma", "%s. %s, %d%%" % [mind.trauma.words(worst), Trauma.WAYS[mind.trauma.way()], roundi(mind.trauma.weight() * 100.0)]])
	var scared: float = mind.fears(who.place)
	rows.append(["Fear", "None, nothing scares them" if mind.brave >= 1.0 else ("Afraid of this place, %d%%" % (scared * 100.0) if scared > 0.05 else "Calm here")])
	var learned: Array = mind.lessons.keys().filter(mind.knows_that)
	rows.append(["Has learned", _list(learned.map(func(id: String) -> String: return LEARNED.get(id, id)), "Nothing about the Mimic")])
	return rows


# --- words -----------------------------------------------------------------------------------------------------------------------

static func _told(name: String, kind: String, doing: String, why: String, levels: Dictionary, rows: Array) -> Dictionary:
	return {name = name, kind = kind, doing = doing, why = why, levels = levels, rows = rows}


static func _key(all: Dictionary, value: int) -> String:
	var at := all.values().find(value)
	return all.keys()[at] if at >= 0 else ""


## A name out of an enum that has no words yet.
static func _plain(key: String) -> String:
	return _first(key.to_lower().replace("_", " "))


static func _first(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## What somebody keeps to themselves. When it is gone one day, this page says less instead of failing.
static func _peek(who: Object, what: String, otherwise: Variant) -> Variant:
	var found: Variant = who.get(what)
	return otherwise if found == null else found


static func _here(game: Game, path: String) -> String:
	return _first(_place(game, path))


static func _place(game: Game, path: String) -> String:
	var words: String = game.menu._place(path)
	return "flat " + words if words.left(1).is_valid_int() else words


## Where that is for somebody: to a side when they are in the same place. `side` is the way that a trail leads.
static func _towards(game: Game, who: Object, place: String, x: float, side := 0.0) -> String:
	if place != who.place:
		return "in " + _place(game, place)
	if side == 0.0 and absf(x - who.x) < NEAR:
		return "right here"
	return "to the left" if (side if side else x - who.x) < 0.0 else "to the right"


static func _called(game: Game, id: String) -> String:
	match id:
		"": return "somebody"
		"player": return "you"
		Mind.IT: return "the Mimic"
		Alife.SOMEBODY: return "somebody"
		Alife.SHOTS: return "shots"
	var one := game.alife.who_is(id)
	return one.called if one is Person else ("a parasite" if one is Parasite else "somebody")


static func _list(all: Array, otherwise: String) -> String:
	return _first(", ".join(all)) if all else otherwise


static func _ago(game: Game, at: float) -> String:
	var hours := game.traces.now() - at
	return "just now" if hours < 0.05 else _hours(hours) + " ago"


static func _hours(hours: float) -> String:
	return "%d min" % maxi(1, roundi(hours * 60.0)) if hours < 0.99 else "%.1f h" % hours


static func _clock(hour: float) -> String:
	return "%d:%02d" % [int(hour), roundi(fmod(hour, 1.0) * 60.0)]


## When the span ends that this hour is in.
static func _end_of(spans: Array, hour: float) -> float:
	for span: Array in spans:
		if Person.is_in(span, hour):
			return span[1]
	return hour
