class_name Cast
## Those whom the game itself brings: the three of the helicopter, the Father and its converts, and the residents who are alive. What each of them can do is
## a constant in the script that uses it, and stays the original. Here is only which of those can be seen and changed on
## the page People of the map maker, and what the map that is played says instead.
##
## A map keeps no more than what differs, under "cast": {"james": {"aim": 1.2}}. Ask `Cast.of("james", "aim")` where the value
## is used. To make another one changeable, add a line to `_soldier`, `_father`, `_convert` or `_civilian` and ask for it there.

## In the order of the list, and the group where each is shown.
const WHO := {"pilot": "military", "james": "military", "conner": "military", "father": "mimics", "convert": "mimics", "civilian": "survivors"}
const CREATURES := {"father": "The Father", "convert": "Its converts", "civilian": "Residents still alive"}
## So many pixels are one meter: people are 140 tall.
const METER := 80.0

const READS := "How well they read tracks. 1: only blood. 2: about how old. 3: exactly how old, and a guess which way. 4: which way. 5: also what was wiped away"

## By whom: [[title, [{key, words, first, kind, by, from, to, tip}]]]. `first` is the original. The kinds are "share" (shown in
## percent), "m" (kept in pixels), "s", "h", "times", "switch", "lines", "knows" and "learned".
static var _all := {}
static var _firsts := {}


## What counts now for one of them.
static func of(who: String, key: String) -> Variant:
	who = Soldier.wears(who)
	var changed: Dictionary = GameMap.now.get("cast", {}).get(who, {})
	return changed[key] if changed.has(key) else first(who, key)


static func has(who: String, key: String) -> bool:
	who = Soldier.wears(who)
	return WHO.has(who) and (_firsts.has(who) and _firsts[who].has(key) or about(who).any(func(part: Array) -> bool: return part[1].any(func(one: Dictionary) -> bool: return one.key == key)))


static func first(who: String, key: String) -> Variant:
	who = Soldier.wears(who)
	if not _firsts.has(who):
		_firsts[who] = {}
		for part: Array in about(who):
			for one: Dictionary in part[1]:
				_firsts[who][one.key] = one.first
	return _firsts[who][key]


## How brave somebody is compared to the original, for what they do together.
static func braver(who: Array) -> float:
	var now := 0.0
	var before := 0.0
	for one: String in who:
		now += of(one, "brave")
		before += first(one, "brave")
	return now / before if before > 0.0 else 1.0


static func about(who: String) -> Array:
	if not _all.has(who):
		_all[who] = {"father": _father, "convert": _convert, "civilian": _civilian}.get(who, _soldier.bind(who)).call()
	return _all[who]


static func _one(key: String, words: String, original: Variant, kind: String, by := 0.0, from := 0.0, to := 0.0, tip := "") -> Dictionary:
	return {key = key, words = words, first = original, kind = kind, by = by, from = from, to = to, tip = tip}


## Their entry in maps/factions.json: name, what they are and how brave.
static func roster(who: String) -> Dictionary:
	for one: Dictionary in Factions.read({}).factions.military.roster:
		if one.id == who:
			return one
	return {}


static func called(who: String) -> String:
	return CREATURES[who] if CREATURES.has(who) else roster(who).name


static func _soldier(who: String) -> Array:
	var is_pilot := who == "pilot"
	var gun: Dictionary = Pilot.GUN if is_pilot else {burst = Soldier.BURST, burst_every = Soldier.BURST_EVERY, reloads_for = Soldier.RELOADS_FOR}
	var full: Dictionary = Pilot.CARRIES if is_pilot else Soldier.FULL
	var body := [
		_one("health", "Health", 1.0, "share", 0.1, 0.2, 5.0, "At 200 percent every hit takes half as much"),
		_one("pace", "How fast they walk and run", 1.0, "share", 0.05, 0.5, 2.0)]
	if not is_pilot:
		body.append(_one("killed", "Its grip kills them, at first", Squad.KILLS.x, "share", 0.02, 0.0, 1.0, "How often. Twice as often when nobody is there to help"))
		body.append(_one("killed_later", "and once it can charge or stand bullets", Squad.KILLS.y, "share", 0.05, 0.0, 1.0))
	var has := [
		_one("magazines", "Magazines" if not is_pilot else "Reloads", full.magazines, "times", 1.0, 0.0, 20.0, "Besides the one in the gun"),
		_one("rounds", "Rounds in each", full.rounds, "times", 1.0, 1.0, 60.0)]
	if not is_pilot:
		has.append(_one("flashbangs", "Flashbangs", full.flashbangs, "times", 1.0, 0.0, 9.0))
		has.append(_one("goggles", "Their night vision lasts", Soldier.GOGGLES_LAST, "h", 1.0, 0.0, 24.0))
	has.append(_one("rations", "Meals", full.rations, "times", 1.0, 0.0, 12.0))
	has.append(_one("water", "Bottles of water", full.water, "times", 1.0, 0.0, 12.0))
	var like := ([] if is_pilot else [_one("medic", "Medic, heals others", who == "james", "switch", 0.0, 0.0, 0.0, "Back to %d percent health. The rest takes sleep" % roundi(Needs.HEALS_AWAKE * 100.0))]) + [
		_one("intelligence", "Intelligence", Soldier.INTELLIGENCE, "times", 1.0, 1.0, 5.0, READS),
		_one("loud", "How loud they talk", Soldier.VOICES.get(who, 0.5), "share", 0.05, 0.0, 1.0, "The less sanity they have left, the more they yell. Quiet people much less"),
		_one("brave", "Courage", roster(who).brave, "share", 0.1, 0.1, 1.0, "How long they stand and fight before they run. At 100 percent no place scares them"),
		_one("knows", "They know from the start", [], "knows", 0.0, 0.0, 0.0, "Besides what their whole group knows"),
		_one("lines", "What they say", ["Nobody boards without a clean blood test."] if is_pilot else Squad.OWN_LINES[who], "lines", 0.0, 0.0, 0.0,
			"One line each. What everybody on guard says and the long talks stay as they are." if not is_pilot else "One line each. The long talk with her stays as it is.")]
	return [
		["Body", body],
		["Eyes and ears", [
			_one("far", "Sees the monster, with light on it", 640.0, "m", 40.0, 80.0, 1600.0),
			_one("far_person", "Sees people, with light on them", SoldierSenses.FAR_PERSON, "m", 40.0, 80.0, 1600.0),
			_one("far_in_dark", "Sees in the dark", Senses.IN_DARK, "m", 10.0, 0.0, 800.0),
			_one("far_with_goggles", "Sees with night vision", 380.0, "m", 20.0, 0.0, 1200.0)].filter(func(one: Dictionary) -> bool: return not is_pilot or one.key != "far_with_goggles") + [
			_one("takes", "Needs so long to be sure what it is", 0.5, "s", 0.1, 0.1, 4.0),
			_one("hearing", "Hearing", 1.0, "share", 0.1, 0.0, 4.0, "The monster hears about two and a half times as well as they do")]],
		["Shooting", [
			_one("aim", "Aim", 1.0, "share", 0.05, 0.2, 4.0),
			_one("burst", "Shots at a time", gun.burst, "times", 1.0, 1.0, 10.0),
			_one("burst_every", "Time between two bursts" if not is_pilot else "Time between two shots", gun.burst_every, "s", 0.05, 0.2, 5.0),
			_one("reloads_for", "Reloading takes", gun.reloads_for, "s", 0.1, 0.4, 10.0)]],
		["What they carry", has],
		["What they are like", like]]


static func _father() -> Array:
	var temper: Dictionary = Mimic.TEMPERS.dumb
	return [
		["Body", [
			_one("bears", "Bullets until it runs, on day 1", Mimic.BEARS.x, "times", 1.0, 1.0, 200.0),
			_one("bears_later", "and from day %d on" % int(Mimic.GROWN_UP), Mimic.BEARS.y, "times", 1.0, 1.0, 300.0),
			_one("in_light", "Health while it stands in light", Mimic.BEARS_IN_LIGHT, "share", 0.05, 0.1, 1.0),
			_one("heals", "Bullets that heal in an hour", Mimic.HEALS, "times", 0.5, 0.0, 40.0),
			_one("pace", "How fast it moves", 1.0, "share", 0.05, 0.4, 2.0)]],
		["Eyes, ears and nose", [
			_one("hearing", "Hearing", 1.0, "share", 0.1, 0.0, 3.0),
			_one("sees", "Sees me in light", Mimic.SEES, "m", 20.0, 0.0, 1200.0),
			_one("sees_in_dark", "Sees me in the dark", Mimic.SEES_IN_DARK, "m", 10.0, 0.0, 600.0),
			_one("sees_men", "Sees soldiers through a grille", Mimic.SEES_MEN, "m", 40.0, 0.0, 1600.0),
			_one("sees_men_in_dark", "Sees people in the dark", Mimic.SEES_MEN_IN_DARK, "m", 20.0, 0.0, 1000.0),
			_one("intelligence", "Intelligence, at first", Mimic.INTELLIGENCE, "times", 1.0, 1.0, 5.0, READS + ". One more for every %d things it learns" % Mimic.CLEVERER_EVERY),
			_one("scent", "Smells people", Mimic.SCENT, "m", 80.0, 80.0, 4000.0)]],
		["Light", [
			_one("light_slows", "Light slows it by", temper.light_slows, "share", 0.05, 0.0, 0.9),
			_one("sun", "Sunlight on it, a flashlight is 1", Mimic.SUN, "times", 0.1, 0.0, 2.5),
			_one("dazzled", "A beam in its face stops it for", Mimic.DAZZLED, "s", 0.1, 0.0, 8.0, "Less each time")]],
		["In a fight", [
			_one("staggers", "A burst makes it stagger", Mimic.STAGGERS, "share", 0.02, 0.0, 1.0, "How often"),
			_one("breaks_off", "Hurt, it slips away to come again", Mimic.BREAKS_OFF, "share", 0.02, 0.0, 1.0, "How often, for each bullet"),
			_one("grip", "Time I have to fight it off", Mimic.GRIP, "s", 0.1, 0.5, 8.0),
			_one("dares_in", "Follows me until it dares to attack", temper.dares_in, "s", 5.0, 5.0, 300.0)]],
		["What it is like", [
			_one("horror", "Sanity lost each second it is in view", ItsSight.TAKES, "share", 0.01, 0.0, 0.2, "By everybody who sees it, except its own kind. Not while it looks like a person"),
			_one("migrates", "Moves to another floor each week", Mimic.MIGRATES, "share", 0.05, 0.0, 1.0, "How often it does when a week is over: to 22, 23 or 25, two floors at most"),
			_one("tricks", "Plays a person to trick me", 1.0, "share", 0.1, 0.0, 4.0, "How often. Without a plan it always looks like what it is")]],
		["The small ones, its parasites", [
			_one("parasites_first", "There from the start of day 1", 1, "times", 1.0, 0.0, 4.0, "So many. 0 and there are none"),
			_one("parasites", "At the same time", Parasites.MOST, "times", 1.0, 0.0, 12.0, "For each that dies two come back after %d hours, up to this" % int(Parasites.COMES_BACK)),
			_one("parasite_bears", "Shots that kill one", Parasite.BEARS, "times", 1.0, 1.0, 20.0),
			_one("parasite_dodges", "Shots of others that it dodges", Parasite.DODGES, "share", 0.05, 0.0, 1.0, "Whether mine hit is up to my aim"),
			_one("parasite_rests", "Rests after each victim, on day 1", Parasite.RESTS, "h", 0.5, 0.0, 48.0, "Down to %d h on day %d, so there are more and more cocoons" % [int(Parasite.RESTS_LATER), int(Parasite.EAGER_AFTER) + 1]),
			_one("cocoon_ripe", "A cocoon hatches after at least", Cocoon.RIPE.x, "h", 0.5, 0.0, 48.0),
			_one("cocoon_ripe_most", "and at most", Cocoon.RIPE.y, "h", 0.5, 0.0, 72.0, "Later when there are as many converts as there may be"),
			_one("cocoon_bears", "Pistol shots that blow one up", Cocoon.BEARS, "times", 1.0, 1.0, 40.0, "Or one shell")]],
		["What it has learned", [
			_one("abilities", "It can do from the start", [], "learned"),
			_one("grows", "Learns more as it eats and gets hurt", true, "switch")]]]


static func _convert() -> Array:
	return [
		["How many", [
			_one("most", "At the same time", Converts.MOST, "times", 1.0, 0.0, 12.0, "0 and there are none"),
			_one("out", "Of those at least so many are never hiding", Converts.OUT, "times", 1.0, 0.0, 12.0),
			_one("starts", "There when a game begins", Converts.STARTS_WITH, "times", 1.0, 0.0, 6.0, "0 and the Father has to make the first one"),
			_one("calls_again", "The hurt Father calls them at most every", Converts.CALLS_AGAIN, "h", 0.5, 0.0, 48.0, "All that have nothing to do, to where it was hurt"),
			_one("roams_there", "They stay around there for", Converts.STAYS_THERE, "h", 0.25, 0.25, 12.0),
			_one("changes", "A body gets up so long after the Father was at it", Turning.CHANGES, "h", 0.5, 0.0, 48.0, "Until then it can be stopped")]],
		["Body", [
			_one("bears", "Bullets that kill it", Convert.BEARS, "times", 1.0, 1.0, 60.0, "Or %d to %d shells" % [Convert.SHELLS.x, Convert.SHELLS.y]),
			_one("headshot", "A bullet into its head counts", Convert.HEADSHOT, "times", 0.5, 1.0, 10.0),
			_one("grows", "And after each kill so many more", Convert.GROWS, "times", 1.0, 0.0, 10.0, "Up to %d" % Convert.MOST_BEARS),
			_one("runs", "How fast it runs", 1.0, "share", 0.05, 0.4, 2.0),
			_one("charges", "How fast it charges, next to that", Convert.CHARGE, "share", 0.05, 1.0, 2.5),
			_one("charges_for", "It charges for", Convert.CHARGES_FOR, "s", 0.1, 0.2, 10.0),
			_one("pants", "And then has to catch its breath for", Convert.PANTS, "s", 0.1, 0.0, 10.0),
			_one("dazed", "A beam in its face stops it for", Convert.DAZED, "s", 0.1, 0.0, 10.0),
			_one("pellet_staggers", "Each of the eight pellets of a shell makes it reel", Convert.PELLET_STAGGERS, "share", 0.02, 0.0, 1.0),
			_one("loose", "Charges in loose pieces, 0 for fixed pictures", 1.0, "", 1.0, 0.0, 1.0),
			_one("ragdoll", "The dead fall like ragdolls, people too. 0 for the fixed falls", 1.0, "", 1.0, 0.0, 1.0)]],
		["Eyes", [
			_one("sees", "Sees people in light", Convert.NOTICES.x, "m", 40.0, 0.0, 1600.0),
			_one("sees_in_dark", "Sees people in the dark", Convert.NOTICES.y, "m", 20.0, 0.0, 1000.0),
			_one("hearing", "How well it hears", 1.0, "share", 0.1, 0.0, 4.0),
			_one("seen_through", "Soldiers know at once what it is", true, "switch", 0.0, 0.0, 0.0, "By their goggles: it is as cold as the room. The police have to learn it"),
			_one("intelligence", "Intelligence", Convert.INTELLIGENCE, "times", 1.0, 1.0, 5.0, READS)]],
		["What it is like", [
			_one("opens", "Its face needs so long to open", Convert.OPENS, "s", 0.1, 0.2, 8.0),
			_one("screams", "How loud it screams when it goes for somebody", Convert.SCREAM_LOUD, "share", 0.05, 0.0, 1.9),
			_one("suspicion", "Each kill makes it more suspicious", Guilt.PER_KILL, "share", 0.05, 0.0, 1.0, "With blood on it. Wears off after a day"),
			_one("rolls", "That is rolled every", Guilt.EVERY, "h", 0.5, 0.5, 24.0, "When it hits, whoever sees it knows what it is"),
			_one("has_enough", "Hides in the lair after a kill, at least", ConvertHunt.HAS_ENOUGH, "h", 1.0, 0.0, 200.0, "And until the next morning. 0 and it goes on"),
			_one("patience", "Waits for an answer", Convert.PATIENCE, "s", 5.0, 5.0, 300.0),
			_one("forgets", "Looks for me when I am out of sight", Convert.FORGETS, "s", 1.0, 1.0, 120.0),
			_one("knocks", "What it says at a door", ConvertTalk.KNOCKS, "lines", 0.0, 0.0, 0.0, "One line each."),
			_one("pleads", "What it calls to lure people", ConvertTalk.PLEADS, "lines", 0.0, 0.0, 0.0, "One line each."),
			_one("calls", "What it calls after me", ConvertTalk.CALLS, "lines", 0.0, 0.0, 0.0, "One line each.")]]]


## Those of the residents who are alive when a game begins, all alike. See Civilians.
static func _civilian() -> Array:
	return [
		["How many", [
			_one("everybody", "Everybody is alive, nobody lies dead", Civilians.EVERYBODY, "switch", 0.0, 0.0, 0.0, "A stress test. While it is on, the numbers below do not count"),
			_one("least", "On each floor, at least", 1, "times", 1.0, 0.0, 4.0, "As long as somebody could live there"),
			_one("most", "On each floor, at the most", 1, "times", 1.0, 0.0, 4.0, "Not on 26"),
			_one("all_on_top", "Everybody on floor 26 is alive", true, "switch"),
			_one("bodies", "Somebody lies dead on a floor", 0.5, "share", 0.05, 0.0, 1.0, "How likely, for each floor. One at the most"),
			_one("chance", "One more than at least", 0.5, "share", 0.05, 0.0, 1.0, "How likely, for each one up to the most. Drawn when a game begins"),
			_one("papers", "Have an ID to show the soldiers", 0.75, "share", 0.05, 0.0, 1.0, "The living and the dead. Without one half of them run from the soldiers and are shot, the others are sent home")]],
		["What they are like", [
			_one("eats", "Meals and bottles a day", Person.A_DAY, "times", 0.1, 0.0, 4.0),
			_one("loud", "How loud they are", 0.65, "share", 0.05, 0.0, 1.0, "They call out, talk to themselves and rummage")]]]


## How a value is shown.
static func words(one: Dictionary, value: Variant) -> String:
	match one.kind:
		"share": return "%d%%" % roundi(value * 100.0)
		"m": return "%s m" % _short(value / METER, 1)
		"s": return "%s s" % _short(value, 2)
		"h": return "%s h" % _short(value, 1)
		"switch": return "yes" if value else "no"
		"lines": return "; ".join(value)
		"knows": return ", ".join(value.map(func(what: String) -> String: return Mind.LESSONS.get(what, what).trim_suffix(".").to_lower()))
		"learned": return ", ".join(value.map(func(what: String) -> String: return Mimic.ABILITIES.get(what, what)))
	return _short(value, 1)


## Without a zero behind the point.
static func _short(value: float, digits: int) -> String:
	return String.num(snappedf(value, pow(0.1, digits)), digits).trim_suffix(".0")
