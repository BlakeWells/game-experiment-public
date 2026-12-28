class_name HearsayTalk
extends RefCounted
## All words for what people have heard. Residents say what it sounded like to them, soldiers and police report it.
## See Hearsay for who tells what.

const ASKS := "Did you hear anything nearby?"

const SOUNDS := {
	"screech": "Something screamed", "shots": "Shots", "tears": "Something tore, like wet cloth", "weld": "Metal, being bent and torn, over and over", "yells": "Somebody yelling", "bang": "A bang",
	"knock": "Somebody knocking", "cans": "Cans on a wire, rattling", "voice": "Somebody talking", "call": "Somebody calling", "door": "A door", "noise": "Something moving", "steps": "Footsteps"}
const REPORTS := {
	"screech": "A screech", "shots": "Gunfire", "tears": "Something tearing", "weld": "Metal being torn open", "yells": "Somebody yelling", "bang": "A loud bang",
	"knock": "Knocking", "cans": "Cans rattling", "voice": "Voices", "call": "Somebody calling", "door": "A door", "noise": "Movement", "steps": "Footsteps"}
## For whoever knows what makes that sound: residents, and those with a job.
const ITS := {"screech": ["That thing, screeching", "The Prime, screeching"], "steps": ["That thing, walking", "The Prime, moving"]}
const MANY := {"shots": ["A lot of shots", "Heavy gunfire"], "knock": ["Somebody knocking, again and again", "Knocking, repeated"]}
const MANY_FROM := {"shots": 5, "knock": 6}

const NOTHING := ["No. It's been quiet.", "Nothing. Only you.", "No. And I've been listening."]
const NOTHING_TO_REPORT := ["Negative. All quiet.", "Nothing so far.", "No. Quiet on this floor."]
const REFUSES := ["Why would I tell you?", "Listen for yourself."]
const REFUSES_REPORT := ["That's not for you.", "Move along."]
## What only looks like a person.
const CONVERTS := ["Yes, somebody was crying, not far from here. We could go and look.", "No, it's been quiet all day.", "I only heard you. You were walking up and down."]
const TURNED := ["All quiet. Come with me.", "I only heard you."]
## Of somebody who wants the survivor to walk into something: when there was something, and when there was nothing.
const HIDES_IT := ["No. Dead quiet. Go wherever you like.", "Not a thing. It's safe out there."]
const MAKES_IT_UP := ["Shots, one floor up, just now. I'd stay away from there.", "That thing, walking, right outside. Just now."]


static func pick(from: Array, dice: int) -> String:
	return from[dice % from.size()]


static func _reports(one: Person) -> bool:
	return FindingsTalk._is_official(one)


static func nothing(one: Person) -> Array:
	return NOTHING_TO_REPORT if _reports(one) else NOTHING


static func refuses(one: Person) -> Array:
	return REFUSES_REPORT if _reports(one) else REFUSES


static func lie(there_was: bool, dice: int) -> String:
	return pick(HIDES_IT if there_was else MAKES_IT_UP, dice)


## "Shots, two floors down, about an hour ago."
static func told(game: Game, one: Person, it: Dictionary) -> String:
	var job := int(_reports(one))
	var what: String = (REPORTS if job else SOUNDS).get(it.what, "Something")
	if it.is_it and ITS.has(it.what):
		what = ITS[it.what][job]
	elif it.n >= MANY_FROM.get(it.what, INF):
		what = MANY[it.what][job]
	return "%s, %s, %s." % [what, where(game, one, it), when(game.traces.now() - it.at)]


## As seen from where they stand now. Left and right are those of the picture, they point there.
static func where(game: Game, one: Person, it: Dictionary) -> String:
	if it.place == one.place:
		var off: float = it.x - one.x
		if absf(off) < 90.0:
			return "right here"
		return ("%s on the %s" % ["far down" if absf(off) > 500.0 else "over there", "right" if off > 0.0 else "left"])
	var short := Building.short(it.place)
	var home := Building.home_of(short)
	var up := game.building.floor_of(it.place) - game.building.floor_of(one.place)
	var spot := ""
	if short.begins_with("duct"):
		spot = "in the vents"
	elif short.begins_with("stairs"):
		spot = "on the stairs"
	elif short.begins_with("escape"):
		spot = "on the fire escape"
	elif short.begins_with("roof"):
		return "on the roof"
	elif up == 0 and Building.ROOMS.has(home):
		var room: String = Building.ROOMS[home][0]
		spot = "in %s" % room if room.is_valid_int() else "in one of the rooms"
	elif up == 0:
		spot = "around the corner" if game.building.is_hall(one.place) else "out in the hall"
	if up == 0:
		return spot
	var floors: String = "%s %s %s" % [{1: "one", 2: "two", 3: "three"}.get(absi(up), str(absi(up))), "floor" if absi(up) == 1 else "floors", "up" if up > 0 else "down"]
	return spot + ", " + floors if spot else floors


static func when(hours: float) -> String:
	if hours < 0.1:
		return "just now"
	if hours < 0.6:
		return "a few minutes ago"
	if hours < 1.5:
		return "about an hour ago"
	return "%d hours ago" % roundi(hours)
