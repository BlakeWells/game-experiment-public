class_name FlareClue
extends RefCounted
## One signal flare is hidden somewhere on floors 21 to 24, see Loot.flare, and on every floor somebody wrote down where it went:
## in a file on a computer that anybody can open, or else on a sheet of paper on the floor. All of it is dealt from the seed.
##
## Residents who read one know it as well (Escape.FACTS, "flare_left") and may go and look there. They leave it where it is.

const FLOORS := [20, 21, 22, 23, 24, 25, 26]
const TELLS := "flare_left"
## Nobody but the police gets in there.
const NOT_IN := ["checkpoint_20", "cells_20", "cctv_20", "security_26"]
## What a room is called in a sentence, by the start of its name.
const CALLED := {"storage": "the storage room", "laundry": "the laundry", "maintenance_22": "the workshop", "maintenance_23": "main maintenance", "machine": "the machine room", "vending": "the snack room", "mailroom": "the mailroom"}
## [title, text] for paper and for files. {where} is where it went.
const WORDS := [
	["If I don't come back", "I took one of the signal flares\nwhen the case was open.\nI hid it in {where}.\nUse it. I couldn't."],
	["For Marta", "The flare is in {where}.\nNot here. They search\nthe flats up here first.\nTake it when it's quiet."],
	["List", "water\ncandles\ntape\nget the signal flare back out of\n{where}"],
	["He took it", "I saw him with one of the\nsignal flares under his coat.\nHe went into {where}\nand came out without it."],
	["Read this", "They only come for a flare.\nThere's one in {where}.\nI can't make the walk any more.\nPlease, somebody."],
	["Trade", "I gave a signal flare away for\nsix cans. It went to {where}.\nWorst trade of my life."],
	["Don't tell the others", "One flare. {where}.\nIf everybody knows, somebody\nlights it out of a window for fun."],
]


## Where the clue of that floor is, or "" when there is none.
static func room_on(number: int) -> String:
	var lies := Loot.flare()
	if lies.is_empty() or not number in FLOORS:
		return ""
	var hides := Building.home_of(lies[0][0])
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool:
		return room != hides and room != Flats.HOME and not room in NOT_IN and Building.ROOMS[room][1] in Building.HALLS.get(number, []) and Flats.exists(Building.place(room)))
	rooms.sort()
	return rooms[Loot._dice("clue %d" % number).randi_range(0, rooms.size() - 1)] if rooms else ""


static func add_to(level: Level, here: String) -> void:
	if not Building.ROOMS.has(here):
		return
	for number: int in FLOORS:
		if room_on(number) == here:
			_put(level, number)


static func _put(level: Level, number: int) -> void:
	var hides := Building.home_of(Loot.flare()[0][0])
	var order := range(WORDS.size())
	var dice := Loot._dice("words")
	for i in range(order.size() - 1, 0, -1):
		var other := dice.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[other]
		order[other] = kept
	var words: Array = WORDS[order[FLOORS.find(number)]]
	var text: String = words[1].format({where = called(hides)})
	for node in level.get_children():
		if node is Laptop and node.password == "":
			node.files = node.files + PackedStringArray(["%s|%s" % [words[0], text.replace("\n", " ")]])
			node.set_meta(TELLS, hides)
			return
	var note := Note.new()
	note.name = "FlareClue"
	note.kind = Note.Kind.LETTER
	note.title = words[0]
	note.text = text
	note.pinned = false
	note.tells = PackedStringArray([TELLS])
	note.leads_to = hides
	note.position = Vector2(_free_spot(level), 312.0)
	level.add_child(note)
	note.owner = level


## As far as possible from everything else that one can use.
static func _free_spot(level: Level) -> float:
	var taken := level.get_children().filter(func(node: Node) -> bool: return node is Interactable).map(func(node: Node2D) -> float: return node.position.x)
	var best := 0.0
	var room := -1.0
	for i in 12:
		var x := lerpf(120.0, level.width - 120.0, i / 11.0)
		var near: float = taken.reduce(func(least: float, other: float) -> float: return minf(least, absf(other - x)), INF)
		if near > room:
			room = near
			best = x
	return best


## "2204" or "the laundry on 23".
static func called(room: String) -> String:
	for start: String in CALLED:
		if room.begins_with(start):
			var hall: String = Building.ROOMS[room][1]
			return "%s on %s%s" % [CALLED[start], hall.get_slice("_", 1), ", %s hall" % hall.get_slice("_", 2) if start == "storage" else ""]
	return Building.ROOMS[room][0]


## The room that the computer of a place names, or "".
static func on_computer(game: Game, place: String) -> String:
	for node in game.place_called(place).get_children():
		if node is Laptop and node.has_meta(TELLS) and node.battery > 0.0:
			return node.get_meta(TELLS)
	return ""
