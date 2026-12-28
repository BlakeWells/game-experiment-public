class_name FindingsTalk
extends RefCounted
## All words for what the survivor finds out about the monster: what they think, how they tell it, and what others say to that.
## Soldiers and other groups with a job answer short, see SoldierTalk. Residents answer like people who are afraid.

const THOUGHTS := {
	"light": "The light hurts it. I saw that. Others should know.", "holes": "It fits through the vents. No room is really closed.",
	"noise": "I was loud, and it came. That's how it finds us.", "alone": "It waited until they were alone.",
	"guns": "It bleeds, and it backs off. Enough bullets do that.", "faces": "That was a person a moment ago. It wears them.",
	"fed": "It has eaten, and now it doesn't care about anybody.", "turns": "They were dead. I saw them get up. I have to tell somebody.",
	"screech": "It screeches when it has seen somebody.", "sleeps": "It sleeps. The same hours, probably every day.",
	"calls": "I picked up, and it came here. It uses the intercom.",
	"sun": "The sun burns it. That is worse for it than any lamp.", "uv": "It turns around at that UV light every time. It won't go through.",
	"cocoons": "I shot at that cocoon, and it came. It feels it when somebody hurts them.",
}
const TITLES := {
	"light": "Light hurts it", "holes": "Vents and ceilings", "noise": "It follows noise", "alone": "It takes the lonely", "guns": "Bullets drive it off",
	"faces": "False faces", "fed": "Calm after a meal", "turns": "The dead get up", "screech": "The screech", "sleeps": "When it sleeps", "calls": "It calls rooms",
	"sun": "The sun burns it", "uv": "UV light keeps it away", "cocoons": "It guards its cocoons",
}
## What it changes for whoever knows, for the phone.
const HELPS := {
	"light": "They will put a light on it.", "holes": "They won't hide below a vent.", "noise": "They will walk quietly and stop shouting.",
	"alone": "They will think twice before they face it alone.", "guns": "Whoever has a gun will dare to use it.", "faces": "They won't run to every voice that begs.",
	"fed": "They will let it pass when it has eaten.", "turns": "They will stay away from bodies and strangers.", "screech": "They will know what that sound is, and where.",
	"sleeps": "They will go out while it sleeps.", "calls": "They will stop picking up the intercom.",
	"sun": "They will keep their blinds open by day.", "uv": "They will look for UV lights and set them up.",
	"cocoons": "They will stop shooting at cocoons.",
}
## The survivor, to somebody else.
const SAYS := {
	"light": "Light hurts it. Keep it on.", "holes": "It uses vents and ceilings.", "noise": "It follows noise. Stay quiet.", "alone": "It picks those who are alone.",
	"guns": "Shoot it enough and it backs off.", "faces": "Some of them look like people.", "fed": "Once it has eaten, it lets you be.", "turns": "It makes the dead get up.",
	"screech": "It screeches when it sees you.", "sleeps": "It sleeps, at the same hours.", "calls": "It calls rooms. Don't pick up.",
	"sun": "Sunlight hurts it more than lamps. Open the blinds.", "uv": "UV light keeps it away. It won't walk through it.",
	"cocoons": "Don't shoot at a cocoon. It comes when one is hurt.",
}

const ASKS := ["About that thing? Tell me. Quietly.", "What is it? Is it bad?", "Go on. I'd rather know."]
const ENDS := ["All right. Anything else?", "Thank you for telling me."]
const REPLIES := {
	"knew": ["I know. I wish I didn't.", "I found that out already.", "Yes. I've seen that too."],
	"doubts": ["Why should I believe you, of all people?", "You say a lot of things."],
	"full": ["Stop. My head is full. Tell me tomorrow.", "Not more. Not today. Let me get used to the rest first."],
	"it": ["That close? Then I stay where I am.", "Thank you. I'll go the other way."],
	"hive": ["It sleeps in this building? Then I stay off that floor.", "There? I walked past that door. Never again."],
	"case": ["I talked to... God. I won't open for that one.", "Dead? And walking around with that face? I'll remember it."],
	"light": ["Light. I have a lamp. That's something.", "Then I'll leave every lamp on."],
	"holes": ["There's a vent right over my bed.", "The vents. I slept under one. Not any more."],
	"noise": ["And I have been calling into the hall for days.", "Then I'll take my shoes off."],
	"alone": ["I am alone.", "Then it has plenty to choose from in here."],
	"guns": ["So it can be hurt. Good.", "I don't have a gun. But it's good that it bleeds."],
	"faces": ["Then how do I know about you? No. Don't answer that.", "Somebody begged at my door last night. I felt so bad."],
	"fed": ["So when it's slow, it's full. I don't want to think of what.", "Then I stand still and let it go by. I'll try."],
	"turns": ["The dead ones? There's one lying in the hall. I walk past it every day.", "Then I don't go near them. Not even to close their eyes."],
	"screech": ["I heard that. I thought it was the pipes.", "So when I hear it, somebody is in trouble. And I know where."],
	"sleeps": ["It sleeps? Then that's when I go out.", "The same hours? I'll write that on the wall."],
	"calls": ["It rang here last night. I almost picked up.", "Then I let it ring. Whoever it is."],
	"sun": ["The sun? And I have been sitting here with my blinds shut.", "Then the days are ours. I'll open the blinds."],
	"uv": ["UV light? Like those violet party lamps?", "Then we should find one of those lamps, and quickly."],
	"cocoons": ["Those things on the ceiling? Then I leave them alone.", "So it knows when somebody hurts a cocoon. I won't go near them."],
}

const SOLDIER_ASKS := ["Go ahead. What have you got?", "About the Prime? Report.", "Make it short."]
const SOLDIER_ENDS := ["Copy. Anything else?", "Good work. What else?"]
const SOLDIER_REPLIES := {
	"knew": ["We know. Good that you do too.", "That matches what we have."],
	"doubts": ["Not from you. We've heard what you did.", "I can't act on your word."],
	"full": ["That's enough for today. We have to work with what you gave us first.", "Hold the rest. We brief on this first. Come back tomorrow."],
	"it": ["Copy. We'll move with that in mind.", "Copy. Good spot. Stay away from it."],
	"hive": ["Good find. If it's next to our outpost, we clear it out.", "Copy. We mark that floor. You stay off it."],
	"case": ["Copy. If it comes near us, we shoot.", "Understood. Nobody opens for that one."],
	"light": ["Copy. Beam on it, and hold it there."],
	"holes": ["Vents and ceilings. Copy. We check above us from now on."],
	"noise": ["Copy. Slow steps, no shouting."],
	"alone": ["Understood. Nobody goes off alone."],
	"guns": ["Good. Then we hold our ground and keep firing."],
	"faces": ["Copy. Nobody gets close without a check."],
	"fed": ["So it breaks off after a meal. That buys us time. Copy."],
	"turns": ["It raises the dead? Copy. We don't turn our backs on a body."],
	"screech": ["Then a screech means contact. Copy. We'll move on it."],
	"sleeps": ["It keeps a schedule. That's the best intel we've had. We'll plan around it."],
	"calls": ["It's on the intercom? Copy. Nobody gives a position on it."],
	"sun": ["Copy. Then we move by day and keep the blinds up."],
	"uv": ["UV light stops it? Copy. We take every UV lamp that we can find."],
	"cocoons": ["Copy. Nobody fires at a cocoon. We go around them."],
}

## Those who only look like people.
const ITS_ASKS := ["What did you find out? Tell me."]
const ITS_REPLIES := ["That's good to know. Thank you.", "I didn't know that. Did you tell anybody else?", "You watched it very closely, didn't you?"]


static func _is_official(one: Person) -> bool:
	return one is Soldier and one is not Folk or Social.has_name(one.faction) and one is not Civilian


static func asks(one: Person) -> Array:
	return ITS_ASKS if one is Convert else (SOLDIER_ASKS if _is_official(one) else ASKS)


static func ends(one: Person) -> Array:
	return ITS_REPLIES if one is Convert else (SOLDIER_ENDS if _is_official(one) else ENDS)


static func replies(one: Person, what: String) -> Array:
	return ITS_REPLIES if one is Convert else (SOLDIER_REPLIES if _is_official(one) else REPLIES)[what]


## The survivor's own words. What is only hearsay they say as that.
static func says(of: Findings, key: String) -> String:
	if key == "it":
		var hours: float = of._game.traces.now() - of.it.at
		return "%s that thing on floor %d, %s." % ["Somebody saw" if of.it.get("how", "") == "told" else "I saw", of._game.building.floor_of(of.it.place), "just now" if hours < 0.3 else "a while ago"]
	if key.begins_with("hive:"):
		return "%s sleeps on floor %d, %s." % ["They say it" if of.hive.how == "told" else "It", of._game.building.floor_of(of.hive.place), HiveNews.room_words(of.hive.place)]
	if key.begins_with("case:"):
		var one: Dictionary = of.cases[key.trim_prefix("case:")]
		if one.how == "told":
			return "They say %s isn't human." % _low(one)
		return "%s %s." % [who(one), "got up from the dead" if one.rose else "isn't human. I saw it"]
	return ("They say: " if of.how.get(key, {}).get("how", "") == "told" else "") + SAYS[key]


## The same from a police officer.
static func says_as_police(of: Findings, key: String) -> String:
	if key == "it":
		return "Confirmed sighting on floor %d, %s." % [of._game.building.floor_of(of.it.place), "just now" if of._game.traces.now() - of.it.at < 0.3 else "a while ago"]
	if key.begins_with("hive:"):
		return "%s sleeps on floor %d, %s. Stay out of there." % ["Going by reports, it" if of.hive.how == "told" else "It", of._game.building.floor_of(of.hive.place), HiveNews.room_words(of.hive.place)]
	if key.begins_with("case:"):
		var one: Dictionary = of.cases[key.trim_prefix("case:")]
		if one.how == "told":
			return "Going by a report, %s isn't human." % _low(one)
		return "%s %s." % [who(one), "was dead and got up again" if one.rose else "is not human. I'm a witness"]
	return ("Going by reports: " if of.how.get(key, {}).get("how", "") == "told" else "") + CopTalk.FINDINGS[key]


static func _low(one: Dictionary) -> String:
	return one.called if one.called else "a" + who(one).substr(1)


static func who(one: Dictionary) -> String:
	return one.called if one.called else "A %s on floor %d" % ["woman" if one.woman else "man", one.floor]


## What one soldier radios to the others.
static func reports(of: Findings, key: String) -> String:
	if key.begins_with("case:"):
		if of.cases[key.trim_prefix("case:")].how == "told":
			return "All stations. A resident says %s is not human. Be careful with them." % _low(of.cases[key.trim_prefix("case:")])
		return "All stations. %s is a Convert. Do not let them close." % who(of.cases[key.trim_prefix("case:")])
	if key.begins_with("hive:"):
		var place := key.trim_prefix("hive:")
		return "All stations, new intel from a resident. The Prime sleeps on floor %d, %s." % [of._game.building.floor_of(place), HiveNews.room_words(place)]
	return "All stations, new intel from a resident. " + Mind.LESSONS[key]
