class_name Flats
extends RefCounted
## Which flat stands behind which front door in this game. Places keep their names ("office_apartment" is always the
## survivor's own, "apt_2304" always that door), but the scene behind a name is dealt out once, when a game begins, and
## kept in the save. What the building knows about a flat, such as where its door and its vent are, comes from FlatTable
## for the flats of careers, and stands in Building for the others.

const HOME := "office_apartment"
## The survivor's own door in games that start on floor 21, 2103: far below the roof, and floor 20 right under it is sealed. The scenes and the
## tables of Building are still those of a home behind 2503, as it was before and as the map maker shows it. `lay_out` trades the names
## of the two doors: HOME then stands for the door 2103, and 2503 gets the name OLD_DOOR and somebody else behind it.
const HOME_DOOR := "apt_2103"
const OLD_DOOR := "apt_2503"
## Doors behind which somebody else may live in every game. The rest of the building never changes.
const SLOTS := ["apt_2504", "apt_2403", "apt_2404", "apt_2401",
	"apt_2301", "apt_2303", "apt_2304", "apt_2306", "apt_2308",
	"apt_2101", "apt_2102", "apt_2103", "apt_2104", "apt_2106", "apt_2107",
	"apt_2001", "apt_2002", "apt_2005", "apt_2006"]
## Those that had their people before. They always live somewhere.
const FIRST := ["apt_2504", "apt_2403", "apt_2404", "apt_2401"]
## How likely one of them has moved to one of the floors below, and somebody else lives there.
const MOVES := 0.4
## Flats of people without a career, and what the map maker calls them. There are more flats than doors: those of careers that
## can be picked always stand somewhere, of all others some are missing in every game.
const NEIGHBOURS := {"flat_family": "Family", "flat_pianist": "Pianist", "flat_students": "Students", "flat_painter": "Painter", "flat_seamstress": "Seamstress", "flat_collector": "Collector",
	"flat_hoarder": "Hoarder", "flat_gardener": "Gardener", "flat_renovation": "Renovation", "flat_rental": "Rented by the week", "flat_carer": "Carer", "flat_holdout": "Holdout"}
## The criminal's flat only stands somewhere in their own games. The others know it as the one that is rented by the week.
const THIEFS := "flat_criminal"
const RENTED := "flat_rental"
## The night guard always lives on this floor, see NightGuard.
const GUARDS := "flat_guard"
const GUARDS_FLOOR := 20
## The gamer lives there as well, unless they are the survivor. Their flat has the violet lights, see UvLamps.STARTS.
const GAMERS := "flat_gamer"
## The two robbers live on this floor, right above the police, both in the flat of the hacker. When the player is the hacker, the criminal lives in the one that is rented by the week. See Outlaw.
const HACKERS := "flat_hacker"
const ROBBERS_FLOOR := 21
## Behind this door somebody lives in every game who has no flat of her own among these: Livia Castellane, see texts/residents.txt. Not with robbers.
const TAKEN := "apt_2107"
## So much of what somebody owned is still there when nobody plays them.
const LEFT := 0.6
## Where the things of those who found no flat turn up.
const ELSEWHERE := [["storage_24", "Stash1"], ["storage_24", "Stash3"], ["laundry_23", "Stash1"], ["laundry_23", "Stash2"], ["laundry_23", "Stash3"], ["machine_room", "Stash1"], ["apt_2506", "Stash2"], ["apt_2508", "Stash5"]]

## Door: the scene that stands behind it.
static var where := {}
static var seed_now := 0
## Where a new game begins. The designer keeps the start on floor 25 for now; with HOME_DOOR it is floor 21, see dev/start21.
static var starts_at := OLD_DOOR
## The door that is the survivor's own in this game: OLD_DOOR, HOME_DOOR or the `door` of their career. Saved games keep theirs.
static var home_door := OLD_DOOR
static var _plain := {}


## The doors behind which others live in this game.
static func slots() -> Array:
	return SLOTS if not has_moved() else SLOTS.map(func(slot: String) -> String: return OLD_DOOR if slot == home_door else slot)


## Whether the survivor lives behind another door than the one where the scenes have it.
static func has_moved() -> bool:
	return home_door != OLD_DOOR


## Before the flats are dealt. Where a map leaves out one of the two doors, or is a building of its own, home stays where the map has it.
static func settle(door: String) -> void:
	home_door = door if door in SLOTS and not GameMap.is_own() and GameMap.has(HOME) and _first_rooms().has(door) else OLD_DOOR


static func _first_rooms() -> Dictionary:
	return _plain.rooms if _plain else Building.ROOMS


static func flat_of(career: String) -> String:
	return HOME if career == "office" else "flat_" + career


static func career_of(file: String) -> String:
	if file == THIEFS:
		return "criminal"
	var id := "office" if file == HOME else file.trim_prefix("flat_") if file.begins_with("flat_") else ""
	return id if id in Careers.ORDER else ""


static func neighbours() -> Array:
	return NEIGHBOURS.keys().filter(func(file: String) -> bool: return FlatTable.ALL.has(file))


## Those whose flat is finished.
static func ready_ones() -> Array:
	return Careers.ORDER.filter(func(id: String) -> bool: return id == "office" or FlatTable.ALL.has("flat_" + id))


## The building as it always was: with a new game of a test, and in games from before there were careers.
static func usual() -> Dictionary:
	var deal := {HOME: HOME}
	for slot in FIRST:
		deal[slot] = slot
	return filled(deal, 0)


## Whoever has no door yet gets one of those that nobody has: also in games from before there were floors below 23.
static func filled(deal: Dictionary, from: int) -> Dictionary:
	var full := deal.duplicate()
	var others := (ready_ones().map(flat_of) + neighbours() + FIRST).filter(func(file: String) -> bool: return not file in deal.values() and not (file == RENTED and THIEFS in deal.values()))
	if from != 0:
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([from, "below"])
		_shuffle(others, dice)
	others.sort_custom(func(a: String, b: String) -> bool: return _comes_first(a) and not _comes_first(b))
	for slot: String in slots():
		if not full.has(slot) and others:
			full[slot] = others.pop_front()
	return full


## Everybody where they always were, but for whoever is played.
static func at_home(career: String) -> Dictionary:
	var deal := usual()
	var other: Variant = deal.find_key(flat_of(career))
	deal[HOME] = flat_of(career)
	if other and other != HOME:
		deal[other] = HOME
	return deal


static func roll(from: int, career: String) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = from
	var deal := {HOME: flat_of(career)}
	var others := ready_ones().filter(func(id: String) -> bool: return id != career).map(flat_of) + neighbours().filter(func(file: String) -> bool: return file != RENTED or career != "criminal")
	_shuffle(others, dice)
	others = others.filter(func(file: String) -> bool: return not _comes_first(file)) + others.filter(_comes_first) # they are taken from the end
	var empty := slots().filter(func(slot: String) -> bool: return not slot in FIRST)
	_shuffle(empty, dice)
	for slot: String in FIRST:
		if dice.randf() < MOVES and empty and others:
			deal[empty.pop_back()] = slot
			deal[slot] = others.pop_back()
		else:
			deal[slot] = slot
	for slot: String in empty:
		deal[slot] = others.pop_back()
	var settled := []
	for one: Array in [[GUARDS, GUARDS_FLOOR], [GAMERS, GUARDS_FLOOR], [RENTED if career == Civilians.ROBBER else HACKERS, ROBBERS_FLOOR]]:
		if one[0] == flat_of(career): # nobody else has it then
			continue
		_brings_home(deal, from, one[0], one[1], settled)
		settled.append(one[0])
	return deal


## Whoever has to live on that floor trades with somebody who drew one of its doors, but not with those in `settled`. When they
## drew no door at all, somebody without a career stays away for them.
static func _brings_home(deal: Dictionary, from: int, file: String, number: int, settled: Array) -> void:
	var doors := slots().filter(func(slot: String) -> bool: return slot in deal and slot != TAKEN and not deal[slot] in settled and _first_rooms().has(slot) and _first_rooms()[slot][1] in Building.HALLS[number])
	var at: Variant = deal.find_key(file)
	if doors.is_empty() or at in doors or not FlatTable.ALL.has(file):
		return
	if at == null:
		at = deal.keys().filter(func(slot: String) -> bool: return slot != HOME and not _comes_first(deal[slot]) and not deal[slot] in settled).back()
	if at == null:
		return
	var door: String = at if at in doors else doors[posmod(hash([from, "guard" if file == GUARDS else file]), doors.size())]
	deal[at] = deal[door]
	deal[door] = file


## Flats that no game does without: of those who had their people before, and of careers that can be picked.
static func _comes_first(file: String) -> bool:
	return file in FIRST or career_of(file) in Careers.PLAYED


static func _shuffle(list: Array, dice: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := dice.randi_range(0, i)
		var one: Variant = list[i]
		list[i] = list[k]
		list[k] = one


## Another map is played: the tables of Building are new.
static func start_over() -> void:
	_plain = {}


## Only doors that are there, and nobody moves on a map of its own.
static func on_this_map(deal: Dictionary) -> Dictionary:
	var fits := {}
	for slot: String in deal:
		if (slot in slots() or slot == HOME) and (_first_rooms().has(slot) or slot == OLD_DOOR) and (slot == HOME or not GameMap.is_own()):
			fits[slot] = deal[slot]
	if fits.has(HOME) and GameMap.rule("home") == "map":
		fits[HOME] = HOME
	return fits


static func lay_out(deal: Dictionary, from: int) -> void:
	where = on_this_map(filled(deal, from))
	seed_now = from
	if _plain.is_empty():
		_plain = {widths = Building.WIDTHS, rooms = Building.ROOMS, vents = Building.VENTS, closets = Building.CLOSETS, closet_widths = Building.CLOSET_WIDTHS, drops = Building.DROPS,
			windows = Building.WINDOWS, below = Building.BELOW, bolted = Building.BOLTED, live = Building.LIVE}.duplicate(true)
	var now := _plain.duplicate(true)
	if has_moved():
		_trade_doors(now)
	Building.WIDTHS = now.widths
	Building.ROOMS = now.rooms
	Building.VENTS = now.vents
	Building.CLOSETS = now.closets
	Building.CLOSET_WIDTHS = now.closet_widths
	Building.DROPS = now.drops
	Building.WINDOWS = now.windows
	Building.BELOW = now.below
	Building.BOLTED = now.bolted
	Building.LIVE = now.live
	for slot: String in where:
		Building.CLOSETS.erase(slot + "_closet")
		Building.CLOSET_WIDTHS.erase(slot + "_closet")
	for slot: String in where:
		var about := facts(where[slot])
		Building.WIDTHS[slot] = about.width
		Building.ROOMS[slot][3] = about.door
		if Building.VENTS.has(slot):
			Building.VENTS[slot][1] = about.vent
		if about.closet:
			Building.CLOSETS[slot + "_closet"] = [slot, about.closet[0], 76.0]
			Building.CLOSET_WIDTHS[slot + "_closet"] = about.closet[1]
		for drop: Array in Building.DROPS:
			if drop[0] == slot:
				drop[2] = about.shaft
		for window: Array in Building.WINDOWS:
			if window[0] == slot:
				window[1] = about.escape


## The tables as they are while home is behind 2503, whatever is played: GameMap makes maps out of them.
static func plain_tables() -> Dictionary:
	return _plain


## What a place is called once home has moved.
static func _new_name(short: String) -> String:
	return {HOME: OLD_DOOR, home_door: HOME}.get(short, short)


## 2503 becomes a door like any other, and `home_door` the survivor's own: with the lock, the strong leaf and the tight grille that theirs has
## always had, and with light on that floor.
static func _trade_doors(tables: Dictionary) -> void:
	for called: String in ["widths", "rooms", "vents", "below"]:
		var table: Dictionary = tables[called]
		for one: Array in [[HOME, OLD_DOOR], [home_door, HOME]]:
			if table.has(one[0]):
				table[one[1]] = table[one[0]]
				table.erase(one[0])
	for above: String in tables.below:
		tables.below[above] = _new_name(tables.below[above])
	for called: String in ["drops", "windows"]:
		for one: Array in tables[called]:
			one[0] = _new_name(one[0])
	var mine: Array = tables.rooms[HOME]
	var old: Array = tables.rooms[OLD_DOOR]
	var strong: int = old[4]
	old[4] = mine[4]
	mine[4] = strong
	if tables.vents.has(HOME) and tables.vents.has(OLD_DOOR):
		var tight: String = tables.vents[OLD_DOOR][0]
		tables.vents[OLD_DOOR][0] = tables.vents[HOME][0]
		tables.vents[HOME][0] = tight
	tables.live[floor_of_door(home_door)] = true


static func floor_of_door(door: String) -> int:
	return (_first_rooms()[door][0] as String).left(2).to_int()


## What is where in a flat: width, door, vent, closet as [x, width] or [], shaft (a free spot below the ceiling) and
## escape (the middle of a window).
static func facts(file: String) -> Dictionary:
	var changed := GameMap.facts(file)
	if FlatTable.ALL.has(file):
		return FlatTable.ALL[file].merged({width = changed.width, door = changed.door, vent = changed.vent, closet = changed.closet}, true) if changed else FlatTable.ALL[file]
	if changed:
		return changed
	var closet: String = file + "_closet"
	var about := {width = _plain.widths[file], door = _plain.rooms[file][3], vent = _plain.vents[file][1], closet = [], shaft = FREE_AT[file][0], escape = FREE_AT[file][1]}
	if _plain.closets.has(closet):
		about.closet = [_plain.closets[closet][1], _plain.closet_widths[closet]]
	return about


## The same for flats from before: a free spot below the ceiling, and the middle of a window. 0 for none.
const FREE_AT := {"office_apartment": [1000.0, 1222.0], "apt_2504": [1040.0, 574.0], "apt_2403": [1410.0, 658.0], "apt_2404": [1150.0, 124.0], "apt_2401": [900.0, 0.0]}


## The scene behind a place, wherever it stands.
static func file_of(short: String) -> String:
	if where.has(short):
		return where[short]
	if short.ends_with("_closet") and where.has(short.trim_suffix("_closet")):
		return where[short.trim_suffix("_closet")] + "_closet"
	return short


static func file_for(path: String) -> String:
	return Building.place(file_of(Building.short(path)))


static func exists(path: String) -> bool:
	return GameMap.has(file_of(Building.short(path)))


## The door behind which a flat stands, or "".
static func door_of(file: String) -> String:
	var found: Variant = where.find_key(file)
	return found if found else ""


## Makes a place. Whatever scene it came from, it goes by its own name from then on.
static func make(path: String) -> Level:
	var place := GameMap.make(file_of(Building.short(path)))
	place.scene_file_path = path
	var here := Building.short(path)
	if has_moved():
		_trade_ways(place, here)
	if file_of(here) != here or here == HOME and has_moved():
		_fit(place, here)
	elif here == "apt_2502" and place.has_node("WallHole") and not FlatTable.ALL.get(where.get(_beside_2502(), HOME), {hole = float(where.get(_beside_2502(), HOME) == HOME)}).hole:
		place.get_node("WallHole").free() # nothing behind it
	if Building.has_low_vent(here) and not place.has_node("Vent1"):
		add_low_vent(place, here, Building.VENTS[here])
	if here.begins_with("duct"):
		_add_grilles(place, here)
	for node in place.get_children(): # how each grille is closed and which duct is behind it stand in Building alone
		if node is Vent and node.kind != "drop" and Building.VENTS.has(node.room):
			node.kind = Building.VENTS[node.room][0]
			if not place.low:
				node.leads_to = Building.place(Building.duct_of(node.room))
	_put_right(place)
	return place


## The name of the door 2503. The thin wall to 2502 belongs to whatever lies behind that one.
static func _beside_2502() -> String:
	return OLD_DOOR if has_moved() else HOME


## The doors, grilles and marks of a hall or a duct, and the thin wall of 2502, follow when home moves.
static func _trade_ways(place: Level, here: String) -> void:
	if not (Building.ROOMS[OLD_DOOR][1] == here or Building.ROOMS[HOME][1] == here or here.begins_with("duct") or here == "apt_2502"):
		return
	for door: String in [HOME, OLD_DOOR]: # a duct that DuctMaker has drawn anew knows already
		if Building.duct_of(door) == here and place.has_node("To_" + door):
			return
	var old := Building.place(HOME)
	var mine := Building.place(home_door)
	for pass_: Array in [[HOME, OLD_DOOR], [home_door, HOME]]: # in this order, or both get the same name
		for node in place.get_children():
			for part: String in ["Out_", "To_", "Grille_", "Number_"]:
				if node.name == part + pass_[0]:
					node.name = part + pass_[1]
	for node in place.get_children():
		if node is Vent and node.room in [HOME, home_door]:
			node.room = _new_name(node.room)
			node.grille = NodePath("../Grille_" + node.room)
		if node is RoomDoor and node.leads_to in [old, mine]:
			node.leads_to = Building.place(_new_name(Building.short(node.leads_to)))
			if node is WeakWall:
				node.twin_place = node.leads_to
	var number: String = Building.ROOMS[OLD_DOOR][0]
	for node in place.get_children():
		if node is Marker2D and node.name == &"OutsideMyDoor":
			node.name = "From" + number
		elif node is RoomDoor and not node is WeakWall and not node is Vent and Building.short(node.leads_to) == OLD_DOOR:
			_give_lock(node, number)
	for node in place.get_children():
		if node is Marker2D and node.name == StringName("From" + Building.ROOMS[HOME][0]):
			node.name = "OutsideMyDoor"
		elif node is LockedDoor and Building.short(node.leads_to) == HOME:
			node.locked = false
			node.where = "Go home"


## The door of 2503 was the survivor's own and never had one.
static func _give_lock(door: RoomDoor, number: String) -> void:
	var kept := {}
	for key: String in ["position", "leads_to", "arrive_at", "label_at", "grab", "visibility_layer"]:
		kept[key] = door.get(key)
	door.set_script(LockedDoor)
	for key: String in kept:
		door.set(key, kept[key])
	door.name = "To" + number
	door.set("where", "Go in")
	door.set("pins", 3)
	door.set("sturdy", 5)
	door.set("leaf", NodePath("../Door" + number))


## Notes and mails call people by their rooms. Whoever has moved is called by the new one. The manager's own papers are
## about the doors, which stay where they are.
static func _put_right(place: Level) -> void:
	if place.scene_file_path == Building.place("apt_2506"):
		return
	var marsh := door_of(HOME)
	for node in place.get_children():
		for key: String in ["text", "title"]:
			if key in node and node.get(key) is String:
				var words := Residents.with_rooms(node.get(key))
				if chosen_moved() and "Marshes, from 2503" in words:
					words = words.replace("Marshes, from 2503", "Marshes, from " + Building.ROOMS[marsh][0] if marsh else "Marshes, who moved out")
				elif has_moved(): # the flat of the Marshes is still home, but behind another door
					words = words.replace("Marshes, from 2503", "Marshes, from " + Building.ROOMS[HOME][0])
				if has_moved():
					words = words.replace("2503  later", "%s  later" % Building.ROOMS[HOME][0])
				if words != node.get(key):
					node.set(key, words)
		for key: String in ["mails", "files", "lines"]:
			if key in node and node.get(key) is PackedStringArray:
				var lines: PackedStringArray = node.get(key)
				var better := PackedStringArray(Array(lines).map(Residents.with_rooms))
				if better != lines:
					node.set(key, better)


static func chosen_moved() -> bool:
	return where.get(HOME, HOME) != HOME


static func _fit(place: Level, here: String) -> void:
	var room := here.trim_suffix("_closet")
	var hall: String = Building.ROOMS[room][1]
	var number: String = Building.ROOMS[room][0]
	place.section = Building.place(hall)
	place.floor_number = 25 if hall == "hallway" else hall.get_slice("_", 1).to_int()
	if here != room:
		for node in place.get_children():
			if node is RoomDoor:
				node.leads_to = Building.place(room)
			elif node is PaddedWall:
				node.room = here
		return
	place.place_name = "Apartment " + number
	place.power = Building.LIVE.get(place.floor_number, false) if here == HOME else place.floor_number > 24
	for node in place.get_children():
		if node is WeakWall:
			if here != _beside_2502():
				node.free()
		elif node is Vent:
			node.room = here
			node.kind = Building.VENTS.get(here, ["loose"])[0]
			node.leads_to = Building.place(Building.duct_of(here))
			node.arrive_at = "To_" + here
		elif node is EscapeWindow:
			pass
		elif node is Shaft or node.name == &"Shaft":
			node.free()
		elif node is Closet and node.leads_to:
			node.leads_to = Building.place(here + "_closet")
		elif node is BalconyDoor:
			node.pins = 0 if place.floor_number > 24 or here == HOME else 3
		elif node is RoomDoor and node.name == &"ToHallway":
			node.leads_to = Building.place(hall)
			node.arrive_at = "OutsideMyDoor" if here == HOME else "From" + number
	for drop: Array in Building.DROPS:
		if drop[0] == here:
			_add_shaft(place, drop[2])
	for window: Array in Building.WINDOWS:
		if window[0] == here:
			_add_way_out(place, window)


## An opening just above the floor of a hall, big enough to crawl into and wait.
static func add_low_vent(place: Level, hall: String, about: Array) -> void:
	var x: float = about[1]
	var hole := Sprite2D.new()
	hole.name = "VentGrille1"
	hole.texture = load("res://art/vent_open.png")
	hole.centered = false
	hole.position = Vector2(x - 30.0, 246.0)
	hole.visibility_layer = PixelRenderer.ART
	_give_to(place, hole)
	var wall := place.get_node_or_null("Wall")
	if wall: # some places draw theirs in another way
		place.move_child(hole, wall.get_index() + 1)
	var vent := Vent.new()
	vent.name = "Vent1"
	vent.room = hall
	vent.kind = about[0]
	vent.grille = NodePath("../VentGrille1")
	vent.arrive_at = "To_" + hall
	vent.position = Vector2(x, 264.0)
	vent.label_at = Vector2(0, -30)
	_give_to(place, vent)
	var spot := Marker2D.new()
	spot.name = "VentHere"
	spot.position = Vector2(x, place.feet_y)
	_give_to(place, spot)


## From inside, for whatever the scene of a duct does not have yet: like DuctMaker does it.
static func _add_grilles(place: Level, duct: String) -> void:
	for room: String in Building.VENTS:
		if not Building.has_low_vent(room) or Building.duct_of(room) != duct or place.has_node("Out_" + room):
			continue
		var x: float = Building.VENTS[room][2]
		var hole := Sprite2D.new()
		hole.name = "Grille_" + room
		hole.texture = load("res://art/vent.png")
		hole.centered = false
		hole.position = Vector2(x - 30.0, 244.0)
		hole.visibility_layer = PixelRenderer.ART
		_give_to(place, hole)
		place.move_child(hole, place.get_node("Wall").get_index() + 1)
		var sign_beside := PixelText.new()
		sign_beside.name = "Number_" + room
		sign_beside.text = "H" if room.begins_with("hall") else "S"
		sign_beside.color = Color(0.788, 0.698, 0.478)
		sign_beside.visibility_layer = PixelRenderer.ART
		sign_beside.position = Vector2(x + 36.0, 254.0)
		_give_to(place, sign_beside)
		var vent := Vent.new()
		vent.name = "Out_" + room
		vent.room = room
		vent.kind = Building.VENTS[room][0]
		vent.grille = NodePath("../Grille_" + room)
		vent.leads_to = Building.place(room)
		vent.arrive_at = "VentHere"
		vent.position = Vector2(x, 262.0)
		vent.label_at = Vector2(0, -30)
		_give_to(place, vent)
		var spot := Marker2D.new()
		spot.name = "To_" + room
		spot.position = Vector2(x, 316.0)
		_give_to(place, spot)


static func _add_shaft(place: Level, x: float) -> void:
	var hole := Sprite2D.new()
	hole.name = "Shaft"
	hole.texture = load("res://art/shaft.png")
	hole.centered = false
	hole.position = Vector2(x - 38.0, 112.0)
	hole.visibility_layer = PixelRenderer.ART
	var look := Shaft.new()
	look.name = "LookShaft"
	look.position = Vector2(x, 130.0)
	look.reach = 34.0
	look.grab = Vector2(34, 16)
	look.label_at = Vector2(0, 24)
	var spot := place.get_node_or_null("ShaftHere") as Marker2D
	if spot == null:
		spot = Marker2D.new()
		spot.name = "ShaftHere"
		_give_to(place, spot)
	spot.position = Vector2(x, 316.0)
	_give_to(place, hole)
	_give_to(place, look)


## One of its windows has the fire escape behind it: no blinds, and a way through.
static func _add_way_out(place: Level, window: Array) -> void:
	for node in place.get_children():
		if node is WindowBlinds and absf(node.position.x - window[1]) < 30.0:
			node.free()
		elif node is WindowLight and node.panes and absf(node.panes[0].x - window[1]) < 70.0:
			node.open = 1.0
	var rail := Sprite2D.new()
	rail.name = "EscapeRail"
	rail.texture = load("res://art/escape_rail.png")
	rail.centered = false
	rail.position = Vector2(window[1] - 54.0, 139.0)
	rail.visibility_layer = PixelRenderer.ART
	_give_to(place, rail)
	place.move_child(rail, place.get_node("Wall").get_index() + 1)
	var out := EscapeWindow.new()
	out.name = "ClimbOut"
	out.where = "Climb out onto the fire escape"
	out.leads_to = Building.place(window[2])
	out.arrive_at = "FromInside"
	out.position = Vector2(window[1], 190.0)
	out.grab = Vector2(56, 48)
	out.label_at = Vector2(0, -40)
	out.mark_at = Vector2(0, 30)
	_give_to(place, out)
	var spot := Marker2D.new()
	spot.name = "FromEscape"
	spot.position = Vector2(window[1], 316.0)
	_give_to(place, spot)


static func _give_to(place: Level, node: Node) -> void:
	place.add_child(node)
	node.owner = place


## What somebody owned and is still there: [place, stash, id] for each. At home it is all there except for what they have
## on them; anywhere else a part of both.
static func gear_in(door: String) -> Array:
	var file: String = where.get(door, "")
	var about: Dictionary = FlatTable.ALL.get(file, {})
	if about.is_empty():
		return []
	var left: Array = about.gear + ([[about.id, "id_card"]] if Careers.has_papers_at_home() else []) + ([[about.id, "military_id"]] if Careers.has_military_id() else []) if door == HOME else _left_of(file)
	return left.map(func(one: Array) -> Array: return [door + "_closet" if one[0] == "InCloset1" else door, one[0], one[1]])


static func _left_of(file: String) -> Array:
	var all: Array = FlatTable.ALL[file].gear + FlatTable.ALL[file].kit
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_now, file])
	return all.filter(func(_one: Array) -> bool: return dice.randf() < LEFT)


## The things of those who live nowhere in this game: [place, stash, id].
static func strays() -> Array:
	var found := []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_now, "strays"])
	for file: String in FlatTable.ALL:
		if door_of(file) == "" and file != THIEFS:
			for one: Array in _left_of(file):
				var spot: Array = ELSEWHERE[dice.randi_range(0, ELSEWHERE.size() - 1)]
				found.append([spot[0], spot[1], one[1]])
	return found
