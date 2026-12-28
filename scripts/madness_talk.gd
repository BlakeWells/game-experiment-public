class_name MadnessTalk
extends RefCounted
## What people say and write who have lost their mind. See Madness.

const BEGINS := {
	"screams": ["Stop it. Stop it. STOP IT!"], "stabs": ["You're all it. Every one of you."], "bangs": ["It's in my head. I have to get it out."],
	"writes": ["Paper. I need paper. I have to write it down."], "worships": ["I understand now. It came to save us."],
	"accuses": ["I know who it is. I know who it is!"], "hoards": ["More light. It isn't enough. More light."], "whispers": ["You're cold. I'll stay with you."],
}
const SCREAMS := ["GET OUT! GET OUT OF MY HEAD!", "I can hear you! I can HEAR you in there!", "Turn it on! Turn the lights ON!", "It's so dark! Why is it so DARK!", "LET ME OUT!", "Come and get me! Come ON!", "AAAAH!"]
const STABS := ["You're not real!", "I see you! I see what you are!", "Hold still!", "It wants you! Not me!"]
const BANGS := ["Out. Out. Out.", "Quiet. Please. Quiet.", "It's behind my eyes.", "One more. One more and it stops.", "Let go. Let go of my head.", "Did you hear that? In the wall?", "I can still hear it."]
const WRITES := ["Not enough paper.", "They have to know. They all have to know.", "Where was I? The third night.", "Write it down or it isn't true."]
const WORSHIPS := ["It hears us. It always heard us.", "Take this. I kept it for you.", "The door is open. Come in.", "Don't be afraid of it. It takes the fear away."]
const ACCUSES := ["{who} isn't {who} any more. I've seen it.", "Look at {who}'s eyes. That's not a person.", "{who} doesn't sleep. Ask yourself why.", "It's {who}! It was {who} all along!"]
const ATTACKS := ["I know what you are, {who}!", "Show me your face! Your real one!"]
const HOARDS := ["Mine. Nobody touches the light.", "One, two, three. One is missing.", "It can't come where it's bright.", "Stay out of my light!"]
const WHISPERS := ["They don't listen like you do.", "Are you cold? I'll warm your hands.", "I told them you're only sleeping.", "Remember the summer on the roof?", "Shh. Somebody's coming. Don't move.", "What did you say? Say it again."]
const COMES_BACK := ["What... what day is it?", "My hands. What did I do?", "I was somewhere else. I'm here now."]

const NONSENSE := ["The third step from the top is not a step.", "IT COUNTS US AT NIGHT. DON'T LET IT FINISH.", "There are 27 floors. I counted 28.", "My mother called. She has been dead for nine years. She asked which floor.",
	"The walls breathe in at four and out at five.", "Do not answer. Do not answer. Do not answer. Do not", "I saw me in the hall. I looked tired.", "If you can read this you are already inside.", "dark dark dark dark dark dark dark dark", "Teeth are only small doors."]

const ANSWERS := [
	{"say": "Listen to me. Breathe. You're not alone.", "do": "calm_down", "to": "calmed"},
	{"say": "What are you doing?", "to": "asked"},
	{"say": "I'm going now.", "to": "bye"},
]


static func tree(one: Civilian) -> Dictionary:
	return {start = "hello", nodes = {
		"hello": {says = lines(one), answers = ANSWERS},
		"asked": {says = BEGINS[one.mind.madness], answers = ANSWERS},
		"calmed": {says = ["Breathe. Yes. In. Out.", "You're real? Say something else. Keep talking.", "It's quieter when you talk."], ends = true, answers = []},
		"bye": {says = lines(one), ends = true, answers = []},
	}}


## What goes through their head now, with names filled in.
static func lines(one: Civilian) -> Array:
	var all: Array = {"screams": SCREAMS, "stabs": STABS, "bangs": BANGS, "writes": WRITES, "worships": WORSHIPS, "accuses": ACCUSES, "hoards": HOARDS, "whispers": WHISPERS}[one.mind.madness]
	return all.map(func(line: String) -> String: return line.replace("{who}", one.mind.mad.get("name", "that one")))


## One of many notes. About every third says something true, as far as they know it.
static func note(one: Civilian) -> String:
	var true_ones := _clues(one)
	if true_ones and randf() < 0.35:
		return "%s\n\n%s" % [true_ones.pick_random(), NONSENSE.pick_random()] if randf() < 0.5 else true_ones.pick_random()
	return NONSENSE.pick_random()


static func _clues(one: Civilian) -> Array:
	var building := one._game.building
	var all := []
	var it := one.mind.senses.last_known(Mind.IT)
	if it:
		all.append("It was on floor %d. I know what I know." % building.called_floor(it.place))
	var been: Array = one.mind.searched.own().filter(func(path: String) -> bool: return Searched.number(path) != "")
	if been:
		all.append("%s is empty. Empty. Empty. I looked in every drawer." % Searched.number(been.pick_random()))
	if one.mind.knows_that("light"):
		all.append("LIGHT HURTS IT. Light hurts it. Light hurts me too.")
	if one.mind.knows_that("noise"):
		all.append("It comes when you are loud. So why am I so loud?")
	if one.mind.knows_that("holes"):
		all.append("It is in the vents. Don't sleep under the vents.")
	if one.mind.believes("up"):
		all.append("The roof is the way out. The roof is the way down.")
	return all
