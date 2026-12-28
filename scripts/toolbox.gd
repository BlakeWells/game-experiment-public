class_name Toolbox
extends RefCounted
## Tools that are good for a few jobs and then used up: a hall switch repaired without scrap (JunctionBox), or something forced
## open that stays shut without a key, be it a door, a steel one too, a gate or a shutter. Soldiers count the jobs in their kit,
## everybody else has the thing itself in their bag, written as "toolbox:2" once it was used.

const BOX := "toolbox"
## The small one of soldiers.
const KIT := "field_kit"
## The big one last, since it is worth more to whoever finds it.
const ITEMS := [KIT, BOX]
const USES := 3
## Toolboxes that a team of soldiers has among them.
const TEAM_HAS := 2
## Seconds for somebody to break something open with it, and how loud that is. A kick is 0.8 and more, each of several.
const FORCES_FOR := 9.0
const FORCES_LOUD := 0.45
const CREAKS_EVERY := 1.8
const PROMPT := "Break it open with the tools"


static func code_of(id: String, left: int) -> String:
	return id if left >= USES else "%s:%d" % [id, left]


static func left_in(code: String) -> int:
	return code.get_slice(":", 1).to_int() if ":" in code else USES


## Everything of that kind that somebody carries, the first one to use first.
static func _carried(who: Civilian) -> Array:
	var all := []
	for id: String in ITEMS:
		all += who.pack.filter(func(code: String) -> bool: return code.get_slice(":", 0) == id)
	return all


## How somebody writes a thing down that they pick up: only of tools it matters how much is left in them.
static func as_kept(item: Item) -> String:
	return item.code() if item.id in ITEMS else item.id


## How many jobs are left in what somebody carries.
static func uses(who: Person) -> int:
	if who is Civilian:
		return _carried(who).reduce(func(sum: int, code: String) -> int: return sum + left_in(code), 0)
	return ITEMS.reduce(func(sum: int, id: String) -> int: return sum + int(who.kit.get(id, 0)), 0)


## Who has tools: they themselves, or one of those who go with them and stand in the same place. Null when nobody does.
static func beside(who: Person) -> Person:
	if uses(who) > 0:
		return who
	var others: Array = []
	if who is Folk:
		var band := who._game.alife.band_of(who)
		others = band.fit() if band else []
	elif who is Soldier:
		others = who._game.squad.men
	for other: Person in others:
		if other.place == who.place and uses(other) > 0:
			return other
	return null


## One job done. False when there is nothing left to do it with.
static func spend(who: Person) -> bool:
	if who is Civilian:
		for code: String in _carried(who):
			who.loses(code)
			if left_in(code) > 1:
				who.gets(code_of(code.get_slice(":", 0), left_in(code) - 1))
			return true
		return false
	for id: String in ITEMS:
		if who.kit.get(id, 0) > 0:
			who.kit[id] -= 1
			return true
	return false


## What a soldier leaves behind, as items.
static func of_kit(kit: Dictionary) -> Array:
	return ITEMS.filter(func(id: String) -> bool: return kit.get(id, 0) > 0).map(func(id: String) -> String: return code_of(id, kit[id]))


## A team from the ship: a field kit for each of them, and a toolbox for the first TEAM_HAS. `full` is what they come back with.
static func deal(men: Array) -> void:
	for i in men.size():
		for all: Dictionary in [men[i].kit, men[i].full]:
			all[KIT] = USES
			all[BOX] = USES if i < TEAM_HAS else 0


static func uses_of(men: Array) -> int:
	return men.reduce(func(sum: int, man: Person) -> int: return sum + uses(man), 0)


## Whatever kept that room shut is gone, for everybody and for good.
static func open_door(game: Game, room: String) -> void:
	var path := Building.place(room)
	if game.building.doors.get(path, 0) > 0:
		game.building.doors[path] = 0
		game.mimic._dress_doors()
	game.building.bolted.erase(room)
	if Building.CARD_DOORS.has(room):
		game.building.forced[room] = true
	for node: Node in game.place_called(Building.place(Building.ROOMS[room][1])).get_children():
		if node is LockedDoor and node.leads_to == path:
			node.locked = false


# --- the survivor ---

static func mine(game: Game) -> String:
	for id: String in ITEMS:
		if game and game.inventory.has(id):
			return id
	return ""


static func use_mine(game: Game) -> bool:
	var id := mine(game)
	if id == "":
		return false
	game.inventory.use_up(id)
	return true
