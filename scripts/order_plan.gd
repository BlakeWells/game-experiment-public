class_name OrderPlan
extends RefCounted
## One order put together from its parts, as OrderScreen builds it and Orders carries it out:
## {what, floor, place (short, or "" for the whole floor), x (NAN: anywhere in it), hours (0: until it is done), after}.
## This says what goes together, and puts it into words.

## What can be asked for, in the order of the screen: the heading, and what is below it.
const GROUPS := [
	["", ["follow"]],
	["Search", ["food", "water", "supplies", "bandages", "batteries", "parts"]],
	["Work", ["engine", "power", "stairs", "board", "uv", "bodies"]],
	["Watch", ["guard", "patrol", "scout"]],
	["", ["home"]],
]
const SEARCHES := ["food", "water", "supplies", "bandages", "batteries", "parts"]
## About one thing that I point at, see OrderTargets. `called`, `thing`, `body` or `room` in the plan say which.
const THINGS := ["loot", "take_home", "breach", "knock", "clear"]
const NAMES := {
	"food": "Food", "water": "Water", "supplies": "Anything useful", "bandages": "Bandages, medicine", "batteries": "Batteries", "parts": "Plugs and scrap",
	"engine": "Fix the generator", "power": "Get the power on", "stairs": "Clear the stairs", "board": "Board up a door", "uv": "UV light, right here",
	"guard": "Guard a place", "patrol": "Patrol", "bodies": "Clear the bodies", "scout": "Scout", "follow": "Follow me", "home": "Stop following me",
}
const FOR_WHAT := {"food": "food", "water": "water", "supplies": "anything useful", "bandages": "bandages and medicine", "batteries": "batteries", "parts": "plugs and scrap"}
## Where it can be: "floor" as a whole, any "hall", any "room". Whatever is not in here has no place of its own.
const WHERE := {
	"food": ["floor", "hall", "room"], "water": ["floor", "hall", "room"], "supplies": ["floor", "hall", "room"], "bandages": ["floor", "hall", "room"],
	"batteries": ["floor", "hall", "room"], "parts": ["floor", "hall", "room"],
	"engine": ["floor"], "power": ["hall"], "stairs": ["floor"], "board": ["room"], "guard": ["hall", "room"], "patrol": ["floor", "hall"],
	"scout": ["floor", "hall"], "bodies": ["floor", "hall"],
}
const HOURS := [0, 1, 2, 3, 5, 8]
## What they do afterwards.
const AFTER := {"me": "Come back to me", "base": "Back to base", "flat": "Go to my apartment", "there": "Stay there"}
const THEN := {"me": "then come back to me", "base": "then come back to base", "flat": "then wait at my apartment", "there": "then stay there"}
const BASE := "checkpoint_20"


static func has_place(what: String) -> bool:
	return WHERE.has(what) or what in THINGS


static func has_time(what: String) -> bool:
	return has_place(what) and what != "board"


# --- what the survivor knows ----------------------------------------------------------------------------------------------------

static func hall_of(room: String) -> String:
	return Building.ROOMS[room][1] if Building.ROOMS.has(room) else ""


## A hall they were in or heard about, or behind whose doors they were.
static func knows_hall(game: Game, hall: String) -> bool:
	return game.visited.has(hall) or game.alife.orders.scouted.has(hall) or Building.ROOMS.keys().any(func(room: String) -> bool: return hall_of(room) == hall and game.visited.has(room))


## Whoever was in a hall has seen its doors.
static func knows(game: Game, short: String) -> bool:
	return knows_hall(game, hall_of(short) if Building.ROOMS.has(short) else short)


static func kind(plan: Dictionary) -> String:
	return "floor" if plan.place == "" else ("room" if Building.ROOMS.has(plan.place) else "hall")


## The nearest thing to `short` that the order can be about: a click on a room is also one on its hall and its floor.
static func fits(what: String, short: String) -> String:
	var all: Array = WHERE.get(what, [])
	if Building.ROOMS.has(short):
		return short if "room" in all else (hall_of(short) if "hall" in all else "")
	return short if short and "hall" in all else ""


## Why it can't be asked for like this, or "".
static func trouble(game: Game, plan: Dictionary) -> String:
	if not has_place(plan.what):
		return ""
	match plan.what:
		"stairs":
			if not Building.BARRICADE_AT.keys().any(func(stairs: String) -> bool: return stairs == "stairs_%d" % plan.floor):
				return "Nothing blocks the stairs there that I know of."
			if not game.building.barricade_shut and game.visited.has("stairs_%d" % plan.floor):
				return "Those stairs are clear."
		"board":
			if plan.place == "":
				return "Which door? Click a room."
			var boards := game.alife.orders.boards(Building.place(plan.place))
			if boards == null or boards.is_up() and game.visited.has(plan.place):
				return "That door can't be boarded up." if boards == null else "It is boarded up already."
		"guard", "power":
			if plan.place == "":
				return "Where? Click a hall%s." % (" or a room" if plan.what == "guard" else "")
		"engine":
			if Sweep.engine_at(plan.floor).is_empty():
				return "There is no generator on that floor."
	return ""


# --- words --------------------------------------------------------------------------------------------------------------------------

## "the laundry", "apartment 2204", "the north hall".
static func called(number: int, short: String) -> String:
	if short == "":
		return "floor %d" % number
	if Building.ROOMS.has(short):
		var door: String = Building.ROOMS[short][0]
		if short == Flats.HOME:
			return "my apartment"
		if short == BASE:
			return "the base"
		return "the " + MapPage.NAMES[door][1].to_lower() if MapPage.NAMES.has(door) else ("apartment " + door if door.is_valid_int() else "the " + door)
	if not short in Building.HALLS.get(number, []):
		return "the stairs" if short.begins_with("stairs") else "that place"
	return "the " + MapPage.hall_name(number, short).to_lower()


## The same with its floor, unless the number of the room says it.
static func full_name(number: int, short: String) -> String:
	var words := called(number, short)
	return words if short == "" or words.begins_with("apartment") or words in ["my apartment", "the base"] else "%s on floor %d" % [words, number]


static func _capital(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func hours_words(hours: float) -> String:
	return "until it's done" if hours <= 0.0 else ("for an hour" if hours == 1.0 else "for %d hours" % roundi(hours))


## What is said aloud, and what the screen shows while it is put together.
static func sentence(plan: Dictionary) -> String:
	if plan.get("who", "") and plan.what != "clear": # for all of them
		var alone := plan.duplicate()
		alone.erase("who")
		var words := sentence(alone)
		return "%s, %s" % [plan.who, words.left(1).to_lower() + words.substr(1)]
	if not has_place(plan.what):
		return OrdersTalk.SAYS[plan.what]
	if plan.what in THINGS or plan.has("body") or plan.has("here"):
		return _about_thing(plan)
	var where := full_name(plan.floor, plan.place)
	var words := ""
	match plan.what:
		"engine": words = "Fix the generator on floor %d" % plan.floor
		"power": words = "Get the power working in " + where
		"stairs": words = "Clear the furniture off the stairs on floor %d" % plan.floor
		"board": words = "Board up the door of " + where
		"guard": words = "Guard " + where
		"patrol": words = "Patrol " + where
		"scout": words = "Scout " + where
		"bodies": words = "Clear the bodies off floor %d" % plan.floor if plan.place == "" else "Clear the bodies out of " + where
		_: words = "Search %s for %s" % [where, FOR_WHAT[plan.what]]
	if plan.hours > 0.0:
		words += " " + hours_words(plan.hours)
	elif plan.what in ["guard", "patrol"]:
		return words + " until I say otherwise."
	return "%s, %s." % [words, THEN[plan.after]]


static func _about_thing(plan: Dictionary) -> String:
	match plan.what:
		"guard": return "Guard %s until I say otherwise." % plan.here
		"bodies": return "Take that body away."
		"breach": return "Breach the door of %s." % plan.called
		"clear": return "%s in there. Search %s for hostiles." % [plan.get("who", "You go"), plan.called]
		"knock": return "Knock at %s." % plan.called
		"loot": return "Pick that up for me." if plan.get("on_floor", false) else "Go through %s. Bring me what you find." % plan.called
	return "Take that %s." % _home() if plan.get("on_floor", false) else "Take what's in %s %s." % [plan.called, _home()] if not plan.has("body") else "Take what that body has on it %s." % _home()


static func _home() -> String:
	return "back to base" if CopTalk.is_on() else "to my apartment"


## In a few words, for the list of those who are out.
static func brief(plan: Dictionary) -> String:
	if not has_place(plan.what):
		return NAMES[plan.what]
	if plan.what in THINGS:
		return {"loot": "Loots something", "take_home": "Carries things", "breach": "Breaches a door", "knock": "Knocks", "clear": "Clears a room"}[plan.what] + ", %d" % plan.floor
	var where := "floor %d" % plan.floor
	if Building.ROOMS.has(plan.place):
		where = called(plan.floor, plan.place).trim_prefix("the ").replace("apartment ", "")
	elif plan.place:
		where = "%s, %d" % [called(plan.floor, plan.place).trim_prefix("the "), plan.floor]
	var does: String = {"engine": "Generator", "power": "Power", "stairs": "Stairs", "board": "Boards", "guard": "Guards", "patrol": "Patrols", "scout": "Scouts", "bodies": "Bodies", "supplies": "Supplies", "bandages": "Bandages", "parts": "Scrap"}.get(plan.what, NAMES[plan.what])
	return does + ", " + where
