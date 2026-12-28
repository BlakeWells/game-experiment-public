class_name MapLinks
extends RefCounted
## What the building has to know about a place, read from the things that stand in it: where its doors are and where they
## lead, its stairs, vents and elevator. Whoever moves a door in the map maker moves the way through it, and nobody has to
## keep the tables of Building by hand.

## Things one goes through. A vent and a closet have more to say, see below.
const WAYS := ["room_door", "locked_door", "card_door", "exit_door", "floor_door", "roof_door", "high_vent", "army_rope", "escape_window", "inner_stairs", "closet_exit", "closet"]
## The survivor is on the next flight when they come so near to the end of one.
const END := 74.0
## Where one stands behind the door of a closet.
const IN_CLOSET := 76.0
const BLOWS := 7
## Drawn by the game itself, see Extras.
const LADDER := ["escape_26", "site_north"]


static func is_stairs(short: String) -> bool:
	return short.begins_with("stairs") or short.begins_with("escape") or short.begins_with("roof") or Building.is_site(short)


static func width_of(data: Dictionary) -> float:
	return data.level.get("width", MapCodec.defaults("level").width)


## Where something in a place leads to another one, or NAN.
static func door_to(data: Dictionary, there: String, kinds := WAYS) -> float:
	for node: Dictionary in data.nodes:
		if node.k in kinds and (MapCodec.leads(node) == there or node.k == "exit_door" and there == "stairs_low"):
			return MapCodec.place_of(node).x + beside(node)
	if Building.short(data.level.get("left_to", "")) == there:
		return END + data.level.get("start", 0.0)
	if Building.short(data.level.get("right_to", "")) == there:
		return width_of(data) - END
	return NAN


## Where one gets on is not always the middle of it: inner stairs begin at their first step, and below a grille one stands
## to its side.
static func beside(node: Dictionary) -> float:
	match node.k:
		"inner_stairs": return -88.0 if node.p.get("rise", 150.0) > 0.0 else -40.0
		"high_vent": return 44.0 if node.p.get("above", false) else 28.0
	return 0.0


static func lift_in(data: Dictionary) -> float:
	var found := MapCodec.of_kind(data, "lift")
	return MapCodec.place_of(found[0]).x if found else NAN


## The number on a door, as its node says: "To2503".
static func number_of(data: Dictionary, room: String, otherwise := "", about := {}) -> String:
	if about.get("number", ""):
		return about.number
	for node: Dictionary in data.nodes:
		if node.k in WAYS and MapCodec.leads(node) == room and node.n.begins_with("To") and (node.n.trim_prefix("To").is_valid_int() or otherwise == ""):
			return node.n.trim_prefix("To")
	return otherwise if otherwise else room.trim_prefix("apt_")


## Brings the tables in line with places that were changed. `all` has the data of those, by name. `has` says whether a
## place is there at all.
static func update(tables: Dictionary, all: Dictionary, has: Callable) -> void:
	for short: String in all:
		var data: Dictionary = all[short]
		if short.begins_with("flat_"):
			continue
		if short.ends_with("_closet"):
			tables.closet_widths[short] = width_of(data) + data.level.get("start", 0.0)
		else:
			tables.widths[short] = width_of(data)
	_halls(tables, all)
	_rooms(tables, all, has)
	_inside(tables, all, has)
	_stairs(tables, all, has)
	_vents(tables, all)


## Which halls have an elevator.
static func _halls(tables: Dictionary, all: Dictionary) -> void:
	for number: int in tables.halls:
		for hall: String in tables.halls[number]:
			if not all.has(hall):
				continue
			var x := lift_in(all[hall])
			if not is_nan(x):
				tables.shaft_at[number] = [hall, x]
			elif tables.shaft_at.has(number) and tables.shaft_at[number][0] == hall:
				tables.shaft_at.erase(number)


static func _rooms(tables: Dictionary, all: Dictionary, has: Callable) -> void:
	for room: String in tables.rooms.keys():
		var row: Array = tables.rooms[room]
		if all.has(row[1]):
			var x := door_to(all[row[1]], room, ["room_door", "locked_door", "card_door"])
			if is_nan(x):
				tables.rooms.erase(room)
				continue
			row[2] = x
			if all[row[1]].nodes.any(func(node: Dictionary) -> bool: return node.k in ["room_door", "locked_door", "card_door"] and MapCodec.leads(node) == room and node.p.get("metal", false)):
				tables.metal[room] = true
			row[0] = number_of(all[row[1]], room, row[0], all.get(room, {}))
		if all.has(room):
			var x := door_to(all[room], row[1], ["room_door", "locked_door", "card_door"])
			if not is_nan(x):
				row[3] = x
	for hall: String in all:
		if not is_hall(tables, hall):
			continue
		for node: Dictionary in all[hall].nodes:
			var room := MapCodec.leads(node)
			if not node.k in ["room_door", "locked_door", "card_door"] or room == "" or tables.rooms.has(room) or is_stairs(room) or is_hall(tables, room) or not has.call(room):
				continue
			var inside := door_to(all[room], hall) if all.has(room) else NAN
			tables.rooms[room] = [number_of(all[hall], room, "", all.get(room, {})), hall, MapCodec.place_of(node).x, 0.0 if is_nan(inside) else inside, all[room].get("blows", BLOWS) if all.has(room) else BLOWS]
			if node.p.get("metal", false):
				tables.metal[room] = true


static func is_hall(tables: Dictionary, short: String) -> bool:
	return tables.halls.values().any(func(ring: Array) -> bool: return short in ring)


## Closets and upper storeys.
static func _inside(tables: Dictionary, all: Dictionary, has: Callable) -> void:
	for short: String in all:
		for table: Dictionary in [tables.closets, tables.upstairs]:
			for behind: String in table.keys():
				if table[behind][0] == short and is_nan(door_to(all[short], behind)):
					table.erase(behind)
		for node: Dictionary in all[short].nodes:
			var there := MapCodec.leads(node)
			if there == "" or not has.call(there):
				continue
			if node.k == "closet" and not short.begins_with("flat_"):
				tables.closets[there] = [short, MapCodec.place_of(node).x, IN_CLOSET]
			elif node.k == "inner_stairs" and there.ends_with("_up"):
				var top := door_to(all[there], short) if all.has(there) else NAN
				tables.upstairs[there] = [short, MapCodec.place_of(node).x + beside(node), tables.upstairs.get(there, [0, 0, 232.0])[2] if is_nan(top) else top]
		if short.ends_with("_up") and tables.upstairs.has(short) and not is_nan(door_to(all[short], tables.upstairs[short][0])):
			tables.upstairs[short][2] = door_to(all[short], tables.upstairs[short][0])


static func _stairs(tables: Dictionary, all: Dictionary, has: Callable) -> void:
	var kept := []
	var known := {}
	for row: Array in tables.stairs:
		var good := true
		for i in [0, 2]:
			if not all.has(row[i]) or row[0] == LADDER[0] and row[2] == LADDER[1]:
				continue
			var x := door_to(all[row[i]], row[2 - i])
			if is_nan(x) and is_hall(tables, row[i]) and is_hall(tables, row[2 - i]):
				x = lift_in(all[row[i]])
			if is_nan(x):
				good = false
			else:
				row[i + 1] = x
		if good:
			kept.append(row)
			known[_both(row[0], row[2])] = true
	for short: String in all:
		var data: Dictionary = all[short]
		var ends := [Building.short(data.level.get("left_to", "")), Building.short(data.level.get("right_to", ""))] if is_stairs(short) else []
		for there: String in data.nodes.filter(func(node: Dictionary) -> bool: return node.k in WAYS and node.k != "escape_window").map(MapCodec.leads) + ends:
			if there == "" or known.has(_both(short, there)) or not (is_stairs(short) or is_stairs(there)) or not has.call(there):
				continue
			var back := door_to(all[there], short) if all.has(there) else NAN
			kept.append([short, door_to(data, there), there, END if is_nan(back) else back])
			known[_both(short, there)] = true
	# The elevator is a way too, once somebody has a rope in its shaft.
	var floors: Array = tables.shaft_at.keys()
	floors.sort()
	for i in floors.size() - 1:
		var low: Array = tables.shaft_at[floors[i]]
		var high: Array = tables.shaft_at[floors[i + 1]]
		if floors[i + 1] == floors[i] + 1 and not known.has(_both(low[0], high[0])):
			kept.append([high[0], high[1], low[0], low[1]])
	tables.stairs = kept


static func _both(a: String, b: String) -> String:
	return a + " " + b if a < b else b + " " + a


static func _vents(tables: Dictionary, all: Dictionary) -> void:
	for short: String in all:
		var data: Dictionary = all[short]
		if short.begins_with("flat_") or short.begins_with("duct") or short.ends_with("_closet"):
			continue
		var found := MapCodec.of_kind(data, "vent").filter(func(node: Dictionary) -> bool: return node.p.get("kind", "loose") != "drop")
		if found.is_empty():
			tables.vents.erase(short)
		else:
			var x := MapCodec.place_of(found[0]).x
			var old: Array = tables.vents.get(short, ["", NAN, NAN])
			tables.vents[short] = [found[0].p.get("kind", "loose"), x, old[2] if old[1] == x or not is_hall(tables, short) else NAN]
		var holes := MapCodec.of_kind(data, "shaft")
		tables.drops = tables.drops.filter(func(drop: Array) -> bool: return drop[0] != short or not holes.is_empty())
		for drop: Array in tables.drops:
			if drop[0] == short:
				drop[2] = MapCodec.place_of(holes[0]).x
		var windows := MapCodec.of_kind(data, "escape_window").filter(func(node: Dictionary) -> bool: return is_stairs(MapCodec.leads(node)))
		if not is_stairs(short):
			tables.windows = tables.windows.filter(func(window: Array) -> bool: return window[0] != short)
			for window: Dictionary in windows:
				var there := MapCodec.leads(window)
				var back := door_to(all[there], short) if all.has(there) else NAN
				tables.windows.append([short, MapCodec.place_of(window).x, there, 484.0 if is_nan(back) else back])
		var hatch := MapCodec.of_kind(data, "ceiling_hatch")
		tables.risers = tables.risers.filter(func(riser: Array) -> bool: return riser[0] != short or not hatch.is_empty())
		for riser: Array in tables.risers:
			if riser[0] == short:
				riser[1] = MapCodec.place_of(hatch[0]).x


## What Flats wants to know about a flat that may stand behind any door: see Flats.facts.
static func facts(data: Dictionary, closet: Dictionary) -> Dictionary:
	var about := {width = width_of(data), door = 0.0, vent = 0.0, closet = [], shaft = 0.0, escape = 0.0}
	for node: Dictionary in data.nodes:
		var x := MapCodec.place_of(node).x
		match node.k:
			"room_door", "locked_door", "card_door":
				if node.n == "ToHallway":
					about.door = x
			"vent":
				if node.p.get("kind", "") != "drop":
					about.vent = x
			"closet":
				if MapCodec.leads(node) and closet:
					about.closet = [x, width_of(closet) + closet.level.get("start", 0.0)]
	about.shaft = clampf(about.vent + 220.0 if about.vent < about.width / 2.0 else about.vent - 220.0, 80.0, about.width - 80.0)
	for node: Dictionary in MapCodec.of_kind(data, "window_light"):
		var panes: Array = node.p.get("panes", {}).get("points", [])
		if panes.size() == 2 and panes[1][0] - panes[0][1] >= 3.0 and about.escape == 0.0:
			about.escape = (panes[0][0] + panes[1][1]) / 2.0
	return about
