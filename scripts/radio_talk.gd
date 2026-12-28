class_name RadioTalk
extends RefCounted
## What is said over the radio of the police once it works, and what they say while they get it to work. See PoliceRadio.

const CALL := "Any station, any station. This is NYPD, floor 20. {count} of us, holding. Does anybody hear me?"
const SHIP := ["NYPD, this is the Bataan. We hear you. A team of four is with you within three hours. Hold your floor.", "NYPD, Bataan. Loud and clear. Sending four men. Three hours at most. Stay where you are."]
const SHIP_BUSY := "NYPD, Bataan. We hear you. A helicopter is already on its way to your roof."
## A team has just left, and the next one is not ready.
const SHIP_LATER := ["NYPD, Bataan. The team just got back. Nobody else is ready to fly. Hold on and call again tomorrow.", "NYPD, Bataan. We have nobody to send right now. Call us again in a day. Don't give up on us."]
const THANKS := ["Copy, Bataan. We'll be here.", "Copy. God, it's good to hear a voice."]
const HELLO := "Any unit in the building, this is NYPD on floor 20. {count} of us. Do you read?"
const ANSWERS := ["\"NYPD, this is Task Force Bataan. We read you. Stay where you are, we come to you.\"", "\"NYPD, Bataan team. Good to hear you. Hold your floor. We're on our way down.\""]
## Only two soldiers are here, and they want to know whether that is enough.
const ASKS := ["\"There's only two of us in here. How bad is it down there?\"", "\"We're a two-man team. Give it to me straight. How bad is it?\""]
const BAD := ["Bad. We've lost people, and it knows where we are.", "It's bad. We can't hold this floor much longer.", "Bad. It keeps coming back, and we're running out of everything."]
const FETCHES := ["\"Copy. Two of us won't fix that. We fly out what we have and come back with two more. Three hours. Hold.\"", "\"Understood. We lift now and get two more Marines. Back in three hours, then we come to you. Hold on.\""]
const BLOCKED := "The stairs up from 20 are blocked with furniture. We're still clearing them. We tell you when they're free."
const HOLDS := ["Copy. Checkpoint, north hall. We hold.", "Copy. We keep the door for you. Come quietly."]
const ARRIVED := "\"NYPD! Bataan team at your door! Don't shoot!\""
const NOBODY := "\"Nobody here. NYPD, where are you?\""
const QUIET := [["\"NYPD, Bataan. Status?\"", "All quiet on 20. Still holding."], ["\"NYPD, Bataan. Still with us?\"", "Still here. Watching the vents."]]
const COPY := ["\"Copy. We watch for it.\"", "\"Copy. Lights on, stay together.\""]
const COPY_US := ["Copy. Watch yourselves up there.", "Copy. Keep your lights on it."]

const FOUND := ["Here. RF power module, still in the bag. That's the one.", "Got it. This goes back to the post, whatever happens."]
const NOT_HERE := ["The box is empty. Somebody was here before us.", "It's not here. Damn it. It was the only one."]
const FORCES := ["Steel door. Give me the bar.", "This will be loud. Eyes on the hall."]
const CLEARS := ["Pull that one first.", "Eyes on the stairs. This is loud."]
const FITS := ["Module's in. Now the hard part. Five hours, if my hands stay steady.", "It fits. Get me light and five quiet hours."]
const SOLDERS := ["Hold the lamp still.", "One joint after the other.", "Receiver's fine. It was always fine.", "Don't rush this. We only have one."]
const DONE := ["That's it. That's a carrier. We can talk again.", "It sends. It really sends."]
const BROUGHT := "That's the module. That's the actual module. Do you know what you just did? Five hours of soldering and somebody out there hears us."

## To whoever asks while they sit at it: they put the part in, the start, the middle and the end of the work, and the call.
const PUTS_IN := ["I'm putting the new module in right now. That's the short part. After that it's five hours of soldering and tuning."]
const JUST_BEGUN := ["The module is in, but nothing talks to it yet. Every contact has to be cleaned and soldered again. About {left} hours.", "I've only just started. The old joints are burnt, so I redo them one by one. {left} hours, if nothing goes wrong."]
const HALF_WAY := ["Better than I thought. The module draws power and stays cool. About {left} hours left.", "It gets somewhere. Power is in, now the stage behind it. {left} hours, give or take."]
const NEARLY := ["Almost there. It puts out a signal, but it drifts. I only have to tune it. About {left} more.", "Close. I can hear it wander on the test meter. Tuning, and then we try it. About {left} more."]
const ON_AIR := ["Not now. I'm calling, and I want to hear it if somebody answers."]
const IS_TIRED := " My eyes are done, though. I've looked at the same spot for too long."
const STEPS := ["I heat the joint, let the solder run in, and leave it alone until it's hard. If one of them stays cold, the new module burns out like the old one.", "One joint after the other. Then I measure it. If it's bad, I do it again."]
const THEN := ["Then we call, and we keep calling until somebody answers. We've been listening for days. We know they're out there.", "We tell them where we are and how many of us are left. After that it's up to them."]
const LENDS := ["You know how to solder? Good. Sit down. Slow is fine. I'll stand right here.", "Please. Two hours would help. The iron is hot, so mind your fingers."]
const LEAVES := ["All right. I'll tell you when it talks.", "Good. Keep the noise down out there, if you can."]


## How it goes, by whoever sits at it.
static func how_it_goes(one: Officer, radio: PoliceRadio) -> String:
	if radio.needs_part():
		return PUTS_IN.pick_random()
	if radio.stage == PoliceRadio.Stage.WORKS:
		return ON_AIR.pick_random()
	var left := radio.hours_left()
	var lines: Array = JUST_BEGUN if radio.worked < 1.5 else (NEARLY if left <= 2 else HALF_WAY)
	if lines == NEARLY:
		return lines.pick_random().format({left = "an hour" if left == 1 else "%d hours" % left}) + _tired(one)
	return lines.pick_random().format({left = left}) + _tired(one)


static func _tired(one: Officer) -> String:
	return IS_TIRED if one.needs and one.needs.levels.rest < 0.35 else ""


static func count(many: int) -> String:
	return ["Nobody", "One", "Two", "Three", "Four"][clampi(many, 0, 4)]


## What they tell each other every few hours: where it was last seen, by whoever knows it better.
static func news(game: Game, one: Officer, man: Soldier) -> Array:
	var ours := one.mind.senses.last_known(Mind.IT)
	var theirs: Dictionary = man.mind.senses.last_known(Mind.IT)
	var fresh := func(it: Dictionary) -> bool: return not it.is_empty() and game.traces.now() - it.at < PoliceRadio.TALKS_EVERY
	if fresh.call(ours) and (not fresh.call(theirs) or ours.at >= theirs.at):
		return [[one, "Bataan, NYPD. It was on floor %d. Watch out." % game.building.floor_of(ours.place)], [man, COPY.pick_random()]]
	if fresh.call(theirs):
		return [[man, "\"NYPD, Bataan. Contact on floor %d. It may come your way.\"" % game.building.floor_of(theirs.place)], [one, COPY_US.pick_random()]]
	var quiet: Array = QUIET.pick_random()
	return [[man, quiet[0]], [one, quiet[1]]]
