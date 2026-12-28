class_name OrdersTalk
extends RefCounted
## All words for Orders, and for asking a friend to come along.

## In the list: what it is called, and what comes with it.
const LIST := {
	"follow": ["Follow me", "whatever they are at"], "power": ["Get the power working", "finds parts if needed"],
	"food": ["Find food", "in the rooms around here"], "water": ["Find water", "in the rooms around here"], "bandages": ["Find something for wounds", "in the rooms around here"],
	"parts": ["Find plugs and scrap", "in the rooms around here"], "batteries": ["Find batteries", "in the rooms around here"],
	"stay": ["Stay here and keep watch", "they shout when they see it"], "home": ["Stop following me", "they go home"],
	"stairs": ["Clear the stairs", "takes hours, and is loud"], "board": ["Board up this door", "loud"],
	"uv": ["Put a UV light here", "right where I stand, takes an hour"],
	"breach": ["Breach this door", "shotgun, very loud"],
	"supplies": ["Find anything useful", ""], "engine": ["Fix the generator", ""], "guard": ["Guard a place", ""], "patrol": ["Patrol", ""], "return": ["Come back", ""],
	"scout": ["Scout a floor", ""], "bodies": ["Clear the bodies", ""],
}
## Said aloud.
const SAYS := {
	"follow": "Leave it. Come with me.", "power": "See if you can get the power working.",
	"food": "Look around for food.", "water": "Look around for water.", "bandages": "Look for bandages or medicine.",
	"parts": "Look for spark plugs and scrap.", "batteries": "Look for batteries.",
	"stay": "Stay here and keep watch.", "home": "Stop following me. Go home.",
	"stairs": "Clear this furniture away.", "board": "Board up this door.",
	"uv": "Put a UV light here.",
	"breach": "Shoot the lock out of this door.",
	"supplies": "Look around for anything useful.", "engine": "Get the generator running.", "guard": "Guard this place.", "patrol": "Walk the halls and keep watch.", "return": "Come back.", "scout": "Scout that floor.", "bodies": "Clear the bodies away.",
}
## To those who are at nothing else.
const FOLLOW_ME := "Follow me."
## Leads to OrderScreen.
const JOB := "I have a job for you."
const BACK := ["What do you need?", "All right. What else?"]

# --- coming along ---

const COMES := ["All right. You go first. I stay behind you.", "Okay. Two pairs of eyes. Let's go.", "With you? Yes. Anything but sitting here."]
const COMES_NOT := ["Not today. I can't.", "I like you. But I'm not going out there.", "No. Ask me again later."]
const COMES_NOT_ALONE := ["And leave the others here? No.", "Not without the others. We stay together."]
const COMES_AFRAID := ["Now? With that thing out there? No.", "I can't feel my legs. Not now."]
const LOST_ME := ["Hello? Where did you go? I'm going home.", "I can't find them. I'm not staying out here."]

# --- what they say to an order ---

const GOES := ["On it.", "Okay. I'll be back.", "All right. Don't go far.", "I'll have a look."]
const FIXES := ["I'll take a look at it.", "Okay. I'll see what's wrong with it.", "Power. Right. Give me some time."]
const GUARDS := ["Got it. Nothing gets past me.", "Okay. I'll keep my eyes open.", "I'm on it."]
const BREACHES := ["Okay. I shoot the lock out. Stand back.", "One shot at the lock, then another. Cover your ears."]
const BREACH_NOT := {"no shotgun": ["I'd need a shotgun for that door."], "it is open": ["That door is open already."], "hurt": ["Not like this. I'm hurt."], "": ["I can't shoot that door open.", "That door won't work. Not with this."]}
const BREACH_SHELLS := "I need %d shells for that door, and I don't have them."
const TOO_FAR := ["That far, alone? No.", "Not that long. Not out there by myself.", "Give me something closer. Please."]
const STAYS := ["Okay. I stay right here.", "I'll shout if I see anything."]
const FOLLOWS := ["Coming.", "Right behind you.", "Okay. I'm with you."]
const GOES_HOME := ["Okay. Be careful out there.", "All right. You know where to find me."]
const AFRAID := ["Alone? No. Not with that thing around.", "I'm staying with you. I'm not going out there alone."]
const HURT := ["I'm bleeding. I can't.", "Look at me. I need a bandage first."]

# --- when they are back ---

const FOUND := ["Here. I found %s.", "Look. %s. That's all there was."]
const FOUND_NOTHING := ["Nothing. I looked everywhere I could.", "Empty. Somebody was there before me."]
const NO_WAY := ["Everything is locked around here. I couldn't get in anywhere.", "There's no room left here that I can get into."]
const SCARED := ["I saw it. I'm not going back out there.", "It's out there. I came right back. I'm sorry."]
const HURT_BACK := ["I got hurt. I had to turn around.", "I'm bleeding. I couldn't finish it."]
const BLOCKED := ["I couldn't get to %s. There's no way through.", "No way to reach %s. Everything's shut or blocked."]
const QUIET := ["It was quiet. Nothing to report.", "Nothing moved out there."]
const SAW_IT := ["I saw that thing. It was in %s.", "It was there. In %s. I kept my distance."]
const ENGINE_FIXED := ["The generator runs again.", "Got it running."]
const ENGINE_FINE := ["The generator was running already.", "It runs. There was nothing to fix."]
const BODY_DONE := ["That body is out of the way.", "The body is out on the landing."]
const BODY_NOT := ["I couldn't move that body.", "That body stays where it is. I tried."]
const NO_BODIES := ["No bodies on that floor.", "I walked the floor. No bodies."]
const EMPTY := ["It was empty.", "There was nothing in it."]
const LOCKED := ["The door to %s is locked. I didn't get in.", "I didn't get into %s. It's locked."]
const CANNOT_GET_THERE := ["I couldn't get to it."]
const STORED_BASE := ["In the storage: %s.", "It's in the storage now: %s."]
const STORED_HOME := ["In your apartment: %s.", "I left it in your apartment: %s."]
const NOT_STORED := ["I couldn't put it away. Here, you take it."]
const BREACHED := ["The door is open.", "That door won't stop anybody now."]
const BREACHED_NOT := ["The door didn't give.", "That door is still shut."]
const CLEAR := ["Clear. Nobody in %s.", "I went through %s. Nobody. Clear."]
const FOUGHT := ["Contact in %s. It's over. Hostile down.", "We had a hostile in %s. Not any more."]
const GOT_AWAY := ["Contact in %s. We lost sight of them.", "There was a hostile in %s. I don't know where it went."]
const NOT_ALL := ["I couldn't get to every corner of %s.", "Part of %s is shut off. I didn't see all of it."]
const FOUGHT_TOO := ["It's quiet in there now.", "Nothing moves in there any more."]
const CLEAR_TOO := ["Clear on my side too.", "Same for my side of the place."]
const SOMEBODY_IN := ["Somebody's in there. I heard them move.", "There's somebody behind that door. They didn't open."]
const NOBODY_IN := ["Nobody answered.", "I knocked. Nothing."]
const STAIRS_DONE := ["The stairs are clear.", "Done. We can get through now."]
const STAIRS_NOT := ["I need a break. There's still a lot of it left.", "It's not clear yet. My arms are done."]
const BOARDS_DONE := ["It's shut. Nothing comes through that quietly.", "Done. That should hold."]
const BOARDS_NOT := ["I couldn't get it to hold."]
const POWER_ON := ["Power's on. It runs.", "It works. We have power."]
const POWER_BOX := ["The generator runs, but the switch in this hall is broken. It takes two electrical scrap or a toolbox, and I found neither."]
const POWER_BOX_ONLY := ["The switch in this hall is broken. It takes two electrical scrap or a toolbox, and I found neither."]
const POWER_ENGINE := ["We have light, but the generator has no spark plug. I couldn't find one, or enough scrap to make one."]
const POWER_PLUG := ["It needs a spark plug. I looked everywhere, and I don't have enough scrap to make one.", "No spark plug anywhere. Two scrap metal and two electrical scrap would do, but I didn't find that either."]
const POWER_WRECKED := ["Something smashed the generator. It needs two electrical scrap and a spark plug, and I couldn't find all of it."]
const POWER_WIRE := ["There's a cable lying in water. I'm not turning that on. Somebody has to mop it up first."]
const POWER_FINE := ["There's nothing wrong with it. We have power here.", "The lights are on. I couldn't find anything wrong."]
const POWER_LOCKED := ["Nothing gets to this floor, and the machine room is locked. Get me in there and I'll look at the generator."]
const POWER_NO_WAY := ["Nothing gets to this floor. It could be the generator, but I can't get to it."]
const POWER_MAINS := ["The generator runs and the switch in this hall is on. That leaves the main electrical room, up on 26. I can't get up there."]
const POWER_MAINS_NOT := ["The generator runs, the switch is on, and I was up in the main room. I don't know what else it could be."]
const ENGINE_LOCKED := ["The machine room is locked. Get me in there and I'll look at it."]
const ENGINE_NO_WAY := ["I couldn't get to the generator."]
const POWER_NOT := ["I can't get it to work. I don't know what's wrong with it."]

# --- a violet light where I stand ---

const UV_GOES := ["Right there. Got it. Takes an hour.", "Copy. On that spot, an hour.", "You got it. I'll bring one over."]
const UV_WHICH := "They're all in use. Which one do I move?"
const UV_LOW := "It can't stand up in here."
const UV_OUTSIDE := "There's no outlet out here."
const UV_STAIRS := "It would fall down the stairs."
const UV_THERE := "There's one right there already."
const UV_NO_ENGINE := "There's no generator on this floor. It would stay dark."
const UV_ENGINE_OFF := "The generator on this floor is out. It would stay dark."
const UV_NONE := "We have none left."
const UV_DONE := ["The UV light stands where you wanted it.", "UV is up, right on your spot."]
const UV_NOT := ["I couldn't get a UV light over there."]

# --- when they have to go ---

const LEAVES_HUNGRY := ["I have to find something to eat. I'm sorry. I'm going.", "I can't go on. I need food. I'm going."]
const LEAVES_TIRED := ["I can't keep my eyes open. I'm going home.", "I have to sleep. I'm sorry."]
const LEAVES_ANGRY := ["I've had enough. You're on your own.", "That's it. I'm not walking behind you any more."]


## What they found out about it, in one sentence.
static func power(order: Dictionary, has_part: bool) -> String:
	var box: String = order.saw.get("box", "")
	var engine: String = order.saw.get("engine", "")
	if box == "wire":
		return POWER_WIRE.pick_random()
	if order.saw.get("light", "") == "on":
		return (POWER_ENGINE if engine == "no plug" else (POWER_ON if order.get("fixed", false) else POWER_FINE)).pick_random()
	if engine in ["locked", "no way"]:
		return (POWER_LOCKED if engine == "locked" else POWER_NO_WAY).pick_random()
	if not has_part and engine == "wrecked":
		return POWER_WRECKED.pick_random()
	if not has_part and engine == "no plug":
		return POWER_PLUG.pick_random()
	if not has_part and box == "broken":
		return (POWER_BOX if engine == "runs" else POWER_BOX_ONLY).pick_random()
	if order.saw.has("mains"):
		return (POWER_MAINS if order.saw.mains == "no way" else POWER_MAINS_NOT).pick_random()
	return POWER_NOT.pick_random()


## The same for the generator alone.
static func engine(order: Dictionary, has_part: bool) -> String:
	if order.saw.get("engine", "") == "runs":
		return (ENGINE_FIXED if order.get("fixed", false) else ENGINE_FINE).pick_random()
	return ENGINE_LOCKED.pick_random() if order.saw.get("engine", "") == "locked" else (ENGINE_NO_WAY.pick_random() if order.saw.get("engine", "") == "no way" else power(order, has_part))


static func bodies(many: int, found: int) -> String:
	if found == 0:
		return NO_BODIES.pick_random()
	if many == 0:
		return "I found %s, but I couldn't move %s." % ["a body" if found == 1 else "%d bodies" % found, "it" if found == 1 else "them"]
	return "%s. Out on the landing now." % ("One body" if many == 1 else "%d bodies" % many) + (" I had to leave %d." % (found - many) if found > many else "")


## "Man in a green hoodie" inside a sentence.
static func somebody(described: String) -> String:
	return ("an " if described[0] in "AEIOU" else "a ") + described[0].to_lower() + described.substr(1)


## The light, the dead, the living, that thing, and where they could not get in. All of it only as far as they saw it themselves.
static func scouted(one: Civilian, order: Dictionary) -> String:
	var number: int = order.plan.floor
	var saw: Dictionary = order.saw
	var lit := saw.values().count(true)
	var words := "%s is %s." % [OrderPlan._capital(OrderPlan.full_name(number, order.plan.place)), "dark" if lit == 0 else ("lit" if lit == saw.size() else "half dark")]
	var bodies := one.mind.bodies.keys().filter(func(key: String) -> bool: return not key.begins_with(Undertaking.IN_BAG) and Building.short(one.mind.bodies[key][0]) in saw)
	if bodies:
		words += " One body in %s." % OrderPlan.called(number, Building.short(one.mind.bodies[bodies[0]][0])) if bodies.size() == 1 else " %d bodies." % bodies.size()
	var met: Array = order.get("met", {}).values()
	if order.has("saw_it"):
		words += " " + SAW_IT.pick_random() % order.saw_it
	elif met.is_empty():
		words += " I saw nobody."
	if met:
		words += " I saw %s%s." % [met[0], "" if met.size() == 1 else (" and " + met[1] if met.size() == 2 else " and %d others" % (met.size() - 1))]
	var shut: Array = order.get("shut", {}).keys().filter(func(hall: String) -> bool: return not saw.has(hall))
	if shut:
		words += " I couldn't get into %s." % (OrderPlan.called(number, shut[0]) if shut.size() == 1 else "%d of the halls" % shut.size())
	return words


## Who was in the room that they went through, as they looked. Nobody says that somebody is harmless.
static func cleared(one: Civilian, order: Dictionary) -> String:
	var called: String = order.plan.called
	var words := ""
	var met: Array = order.get("met", {}).values()
	var shared: Dictionary = order.get("shared", {})
	var bodies := one.mind.bodies.keys().filter(func(key: String) -> bool: return Building.home_of(Building.short(one.mind.bodies[key][0])) == order.room)
	if order.has("saw_it"):
		words = SAW_IT.pick_random() % order.saw_it
	elif shared.has("fought"):
		words = (FOUGHT if bodies else GOT_AWAY).pick_random() % called
	elif shared.has("missed"):
		words = NOT_ALL.pick_random() % called
	elif met.is_empty():
		words = CLEAR.pick_random() % called
	if met:
		words = ("%s There's %s in %s." % [words, met[0] if met.size() == 1 else (met[0] + " and " + met[1] if met.size() == 2 else "%s and %d others" % [met[0], met.size() - 1]), called]).strip_edges()
	if bodies and not shared.has("fought"):
		words += " One body." if bodies.size() == 1 else " %d bodies." % bodies.size()
	if shared.has("missed") and shared.has("fought"):
		words += " I didn't get to all of it."
	return words


## "2 beans and a bottle of water": every kind once.
static func things(ids: Array) -> String:
	var kinds := []
	for id: String in ids:
		if not id in kinds:
			kinds.append(id)
	return " and ".join(kinds.map(func(id: String) -> String: return ("%d x " % ids.count(id) if ids.count(id) > 1 else "") + Item.new(id).title().to_lower()))
