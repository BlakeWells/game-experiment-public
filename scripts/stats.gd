class_name Stats
## The four things that somebody is good or bad at, each from 1 to 5. What the survivor has comes from the career, see
## Careers.ALL, and is asked for with `mine`. Everybody else has only intelligence, which decides how well they read what
## was left behind: `Cast.of("father", "intelligence")`, or `data.intelligence` of a Folk. All that a level does is here.

const MOST := 5
## What an ordinary person has.
const USUAL := 2
const ALL := {
	"intelligence": ["Intelligence", "Reads tracks better and faster, and leaves less behind"],
	"agility": ["Agility", "Faster, and may step over noise traps in time"],
	"strength": ["Strength", "Climbs ropes, more room in a bag, a calmer heart, longer breath"],
	"perception": ["Perception", "Sees further and finds things sooner when looking closely. At 5, knows who left a trace"],
}

## For each level, by the designer's numbers: how often tracks are read right, how much less the survivor leaves behind,
const ACCURACY := 0.2
const LEAVES_LESS := 0.05
## how often a wire is noticed by the foot before it rattles, how much faster one is on foot,
const SPARES_TRAP := 0.1
const QUICKER := 0.05
## how many more things a bag takes, and how much further one sees when looking closely.
const BAG_ROOM := 1
const SEES_FURTHER := 0.1
## How much wider the round spot is that one searches when looking closely: a quarter more at 5 than at 0.
const SEES_WIDER := 0.05
## For each level, chosen to go with those: how much faster marks are wiped away and things are made out, how much faster a
## sprint is, how much longer the breath lasts, how much later one tires, and how much calmer the heart is.
const WIPES_FASTER := 0.1
const FINDS_FASTER := 0.3
const SPRINTS_FASTER := 0.03
const BREATHES_LONGER := 0.05
const TIRES_LESS := 0.05
## and how much more room a pin leaves.
const FEELS_PINS := 0.04
const HEART_CALMER := 0.06
const HEART_RESTS := 2.0
## Seconds that reading a mark takes at the first level. At the second it is half of that, and so on.
const READS_FOR := 2.0

## From these levels on: how old a mark is, roughly and exactly; which way they went, as a guess and for certain; and what
## was wiped away.
const ESTIMATES_AGE := 2
const KNOWS_AGE := 3
const GUESSES_WAY := 3
const KNOWS_WAY := 4
const SEES_COVERED := 5
## From this level of perception on: exactly who left a mark. The Mimic always knows, whatever its level.
const KNOWS_WHO := 5
## Hours in which a trace is recent. Until then it tells everything to everybody who looks at it, whatever their level: who, when
## and which way. After that it takes the levels above.
const RECENT := 0.5
## What even those notice who do not see tracks.
const PLAIN := ["blood", "bloody", "drag", "smear"]
## An estimate is off by this much at worst, down and up.
const OFF := Vector2(0.7, 1.35)
## How many of the wiped marks can still be found.
const COVERED_FOUND := 0.6

## Levels rise with practice and with reading. So many points take somebody from the first level to the second, and so on.
const NEEDS := [80.0, 150.0, 250.0, 400.0]
## Practice only teaches so much in a day. A handbook gives points at once, and for so many hours practice counts double.
const PRACTICE_A_DAY := 60.0
const HANDBOOK := 60.0
const NOVEL := 15.0
const LEARNS_FOR := 24.0
const LEARNS := 2.0
const TELLS_AFTER := 3.0
## What a handbook teaches. Every other title is a novel, which only trains the head a little.
const BOOKS := {
	"Reading Tracks": "intelligence", "How Radios Work": "intelligence", "Small Repairs": "intelligence",
	"Light on Your Feet": "agility", "Knots and Ropes": "agility", "Balance in Ten Weeks": "agility",
	"Strong at Home": "strength", "The Carrier's Back": "strength", "Lifting Without Pain": "strength",
	"Locks and Latches": "perception", "The Patient Eye": "perception", "A Field Guide to Moths": "perception", "What Birds Hear": "perception",
}
## Points for each thing that is practice, and which stat it trains.
const PRACTICE := {
	"mark": ["intelligence", 3.0], "craft": ["intelligence", 4.0], "parts": ["intelligence", 4.0],
	"sprint": ["agility", 0.12], "sneak": ["agility", 0.05], "wire": ["agility", 10.0], "train": ["agility", 6.0], "climb": ["agility", 0.5],
	"blow": ["strength", 1.0], "kick": ["strength", 3.0], "push": ["strength", 3.0], "lift": ["strength", 6.0], "pull": ["strength", 0.5],
	"notice": ["perception", 1.0], "danger": ["perception", 6.0], "pin": ["perception", 4.0], "lock": ["perception", 8.0],
}
const GROWN := {
	"intelligence": "Things add up faster than they used to.", "agility": "My feet know where to go now.",
	"strength": "I'm getting stronger.", "perception": "I notice more than I used to.",
}
## With one of these somebody can take apart what asks for one level more.
const LEVERS := ["crowbar", "fire_axe"]

## The survivor's own levels.
static var levels := {}
## Points towards the next level, by stat.
static var points := {}
## Hours since the first day until which practice counts double, by stat.
static var learns_until := {}
## What practice has given today, by stat, and which day that is.
static var today := {}
static var day := -1
## What teaches only once and did so already.
static var known := {}


static func mine(what: String) -> int:
	return clampi(int(levels.get(what, USUAL)), 1, MOST)


## `grown` is empty in a new game, and in one from before levels could rise.
static func begin(kept: Dictionary, grown := {}) -> void:
	levels = kept.duplicate()
	points = grown.get("points", {}).duplicate()
	learns_until = grown.get("learns_until", {}).duplicate()
	today = grown.get("today", {}).duplicate()
	day = int(grown.get("day", -1))
	known = grown.get("known", {}).duplicate()


static func to_save() -> Dictionary:
	return {points = points.duplicate(), learns_until = learns_until.duplicate(), today = today.duplicate(), day = day, known = known.duplicate()}


# --- getting better -----------------------------------------------------------------------------------------------------

## Something was done that teaches. `times` is for what goes on for a while, in seconds. With `once` it counts only the
## first time for that thing.
static func practise(game: Game, what: String, times := 1.0, once := "") -> void:
	if once and known.has(once):
		return
	if game.clock.day != day:
		day = game.clock.day
		today.clear()
	var stat: String = PRACTICE[what][0]
	var left: float = PRACTICE_A_DAY - today.get(stat, 0.0)
	var plain := clampf(PRACTICE[what][1] * times, 0.0, maxf(left, 0.0))
	if plain > 0.0:
		if once:
			known[once] = true
		today[stat] = today.get(stat, 0.0) + plain
		_gain(game, stat, plain * (LEARNS if game.traces.now() < learns_until.get(stat, -INF) else 1.0))


## A book was read to the end. Returns what the survivor thinks of it.
static func study(game: Game, title: String) -> String:
	if not BOOKS.has(title):
		_gain(game, "intelligence", NOVEL)
		return "For a while I was somewhere else."
	var stat: String = BOOKS[title]
	learns_until[stat] = game.traces.now() + LEARNS_FOR
	_gain(game, stat, HANDBOOK)
	return "Good to know. Now I have to practise it."


## A new level is told a moment later, when whatever was done has been talked about.
static func _gain(game: Game, stat: String, much_more: float) -> void:
	if mine(stat) >= MOST:
		return
	points[stat] = points.get(stat, 0.0) + much_more
	if points[stat] < NEEDS[mine(stat) - 1]:
		return
	points[stat] -= NEEDS[mine(stat) - 1]
	levels[stat] = mine(stat) + 1
	game.get_tree().create_timer(TELLS_AFTER).timeout.connect(game.say.bind("%s %s %d." % [GROWN[stat], ALL[stat][0], levels[stat]]))


## How far it is to the next level, from 0 to 1.
static func progress(stat: String) -> float:
	return 0.0 if mine(stat) >= MOST else clampf(points.get(stat, 0.0) / NEEDS[mine(stat) - 1], 0.0, 1.0)


# --- what asks for a level ------------------------------------------------------------------------------------------------

## Whether the survivor is strong enough to take something apart that asks for `level`. A lever helps.
static func can_lift(game: Game, level: int) -> bool:
	return mine("strength") + int(LEVERS.any(func(id: String) -> bool: return game.inventory.has(id))) >= level


## "" when it can be done.
static func lacks_strength(game: Game, level: int) -> String:
	if can_lift(game, level):
		return ""
	return "needs strength %d" % level + (", or %d and a crowbar" % (level - 1) if mine("strength") == level - 1 else "")


## The perception that a lock with so many pins asks for. What cannot be kicked in never asks for more than usual.
static func for_lock(pins: int, can_be_kicked: bool) -> int:
	return mini(maxi(pins - 1, 1), 3 if can_be_kicked else USUAL)


# --- reading tracks -----------------------------------------------------------------------------------------------------

static func accuracy(level: int) -> float:
	return clampf(level * ACCURACY, 0.0, 1.0)


static func is_recent(age: float) -> bool:
	return age <= RECENT


static func notices(level: int, kind: String, age := INF) -> bool:
	return is_recent(age) or level >= ESTIMATES_AGE or kind in PLAIN


## What somebody makes of a mark that is `age` hours old and points to `side`: {age, side, sure}. An age of -1 is no idea,
## a side of 0 as well. With `sure` the side is no guess. Always the same for one mark, which `seed_of` tells apart.
static func read(level: int, age: float, side: float, seed_of: float) -> Dictionary:
	if is_recent(age):
		return {age = age, side = side, sure = true}
	var told := {age = -1.0, side = 0.0, sure = level >= KNOWS_WAY}
	if level >= KNOWS_AGE:
		told.age = age
	elif level >= ESTIMATES_AGE:
		told.age = age * lerpf(OFF.x, OFF.y, _dice(seed_of))
	if level >= KNOWS_WAY:
		told.side = side
	elif level >= GUESSES_WAY:
		told.side = side if _dice(seed_of + 17.3) < accuracy(level) else -side
	return told


static func seed_of(mark: Dictionary) -> float:
	return mark.at * 91.7 + mark.x * 3.1


## Whether somebody who follows a trail sets off the right way.
static func finds_way(level: int, age := INF) -> bool:
	return is_recent(age) or level >= KNOWS_WAY or randf() < accuracy(level)


## Whether they can tell exactly whose a mark is.
static func knows_who(perception: int, age := INF) -> bool:
	return is_recent(age) or perception >= KNOWS_WHO


## Whether a mark that was wiped away still tells them something.
static func finds_covered(level: int, mark: Dictionary) -> bool:
	return level >= SEES_COVERED and _dice(seed_of(mark) + 5.9) < COVERED_FOUND


static func _dice(of: float) -> float:
	return fposmod(sin(of) * 43.0, 1.0)


# --- what the survivor's own do -----------------------------------------------------------------------------------------

## How much of the usual is left behind.
static func leaves() -> float:
	return 1.0 - LEAVES_LESS * mine("intelligence")


static func reads_for() -> float:
	return READS_FOR / mine("intelligence")


static func wipes() -> float:
	return 1.0 + WIPES_FASTER * mine("intelligence")


## Whether the foot feels a wire in time. Each time anew.
static func steps_over() -> bool:
	return randf() < SPARES_TRAP * mine("agility")


static func quickness() -> float:
	return 1.0 + QUICKER * mine("agility")


static func bag_room() -> int:
	return BAG_ROOM * mine("strength")


static func sees_far() -> float:
	return 1.0 + SEES_FURTHER * mine("perception")


static func sees_wide() -> float:
	return 1.0 + SEES_WIDER * mine("perception")


static func finds() -> float:
	return 1.0 + FINDS_FASTER * mine("perception")


## A heartbeat a minute, for somebody ordinary, as it is for the survivor.
static func heart(ordinary: float, at_rest: float) -> float:
	var strong := mine("strength")
	return at_rest - HEART_RESTS * strong + (ordinary - at_rest) * (1.0 - HEART_CALMER * strong)


## What strength does to the things that Careers.much is asked about.
static func much(kind: String) -> float:
	match kind:
		"sprint": return 1.0 + SPRINTS_FASTER * mine("strength")
		"wind": return 1.0 + BREATHES_LONGER * mine("strength")
		"picks": return 1.0 + FEELS_PINS * mine("perception")
		"tire": return 1.0 - TIRES_LESS * mine("strength")
	return 1.0


## Four lines of a name and five small boxes, on any page.
static func draw(on: CanvasItem, at: Vector2, of: Dictionary, ink: Color, dim: Color, with_progress := false) -> void:
	var y := at.y
	for what: String in ALL:
		on.draw_string(BagScreen.FONT, Vector2(at.x, y), ALL[what][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, dim)
		for i in MOST:
			on.draw_rect(Rect2(at.x + 72.0 + i * 9.0, y - 6.0, 6, 5), ink if i < of.get(what, USUAL) else Color(dim, 0.25))
			if with_progress and i == of.get(what, USUAL):
				on.draw_rect(Rect2(at.x + 72.0 + i * 9.0, y - 6.0, roundf(6.0 * progress(what)), 5), Color(ink, 0.45))
		y += 12.0
