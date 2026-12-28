class_name GearTalk
extends RefCounted
## What is said about the cameras and sensors of the police, see WatchGear. Short.

const SETS_UP := ["Eyes go here.", "One more thing that doesn't sleep. Good.", "If it walks past this, we know."]
const ASKS := ["I have a camera and nobody free. You take it down the hall, set it on its legs, come back. Yes?", "One small thing goes up in the hall today. Two minutes of work. Would you do it?", "We need eyes out there. You put it up, I watch the screen while you do."]
const WILL := ["Two minutes. Okay.", "Fine. If you watch the whole time.", "I can do that. Which way does it look?"]
const WONT := ["In the hall? Alone? No.", "Not today. Ask me tomorrow.", "I'd drop it. Sorry."]
const THANKS := ["Straight there, straight back.", "Good. If you hear anything, leave it and run."]
const NO_HARM := ["All right. I'll find somebody.", "Then not. Sit down."]
const STANDS := ["There. It stands.", "Done. Going back now.", "The little light is on. That's good, right?"]
const BRINGS_BACK := ["Here. I couldn't do it.", "I brought it back. Sorry."]
## Whoever sits at the screens, when a sensor felt something. {where} is one of WatchGear.SPOTS.
const MOVED := ["Movement {where}. Is that one of you?", "Sensor {where}. Nobody answers for it.", "Something moved {where}. Not one of ours."]
const GONE_DARK := ["Camera {where} just went black. That was no power cut.", "We lost the camera {where}. Something hit it.", "No picture {where} any more. It knows what they are."]
const NEW_BATTERIES := ["New batteries. It blinks again.", "That one runs again. Three days."]
const PINS := ["One more pin.", "There. And there. It has its ways, too.", "Here it was. I want to know why."]
const SEES_SOMEBODY := ["Somebody on camera, {where}. Looks like a resident.", "I have a person {where}. On their own."]

const NO_PICTURE := "Nothing without power. Ask me when the generator runs."
const ALL_QUIET := "Halls. Empty halls. That's the good kind."
const HAS_IT := ["I had it on a screen {where}, {when}."]
const HAS_MOVE := ["A sensor went off {where}, {when}. That was none of us."]
const HAS_PEOPLE := ["Somebody walked by {where}, {when}. A {who}."]
const HABIT := "Most of it {where}, between {from} and {to}. That's no accident."


static func hours_ago(hours: float) -> String:
	return "just now" if hours < 0.35 else "within the hour" if hours < 1.0 else "an hour ago" if hours < 1.75 else "%d hours ago" % roundi(hours) if hours < 30.0 else "%d days ago" % roundi(hours / 24.0)


## What the screens have shown lately, in the words of whoever watches them.
static func report(game: Game) -> String:
	var gear := game.alife.watch_gear
	if not game.building.has_power(WatchGear.room()):
		return NO_PICTURE
	var says := []
	if gear.seen:
		says.append(_line(game, HAS_IT, gear.seen[-1]))
	if gear.moves:
		says.append(_line(game, HAS_MOVE, gear.moves[-1]))
	if gear.people:
		var last: Dictionary = gear.people.values().reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a.at > b.at else b)
		says.append(_line(game, HAS_PEOPLE, last))
	var habit := gear.habit()
	if habit:
		says.append(HABIT.format({where = WatchGear.where(game, habit.place), from = "%02d:00" % habit.from, to = "%02d:00" % habit.to}))
	return " ".join(says) if says else ALL_QUIET


static func _line(game: Game, lines: Array, what: Dictionary) -> String:
	return (lines.pick_random() as String).format({where = WatchGear.where(game, what.place), when = hours_ago(game.traces.now() - what.at), who = "woman" if what.get("woman", false) else "man"})
