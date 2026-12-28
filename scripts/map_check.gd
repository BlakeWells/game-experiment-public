class_name MapCheck
extends RefCounted
## Reads a map and says what would not work in the game. Each line is {bad, words, place, x}: bad ones break something, the
## others are worth a look.

const IN_THE_WAY := 26.0
## Half a grille and half a door with its frame, side by side.
const GRILLE_AND_DOOR := 66.0


static func run(map: Dictionary) -> Array:
	var found := []
	var tables := GameMap.tables_of(map)
	var own: bool = map.get("base", "") != "original"
	if own:
		if not map.places.has("office_apartment"):
			_say(found, true, "The survivor has no home. Add a flat in the north hall of floor 25.", "", 0.0)
		if not 25 in tables.halls or not GameMap.HALL in tables.halls[25]:
			_say(found, true, "Floor 25 needs its north hall. The home is there.", "", 0.0)
	for short: String in map.places:
		_look_at(found, map, tables, short, map.places[short])
	if own:
		_look_at_ways(found, map, tables)
	for words: String in MapPeople.problems(map):
		_say(found, false, words, "", 0.0)
	var missing := GameMap.missing_for_soldiers(map) if not own and map.get("rules", {}).get("soldiers", true) else []
	if missing:
		_say(found, false, "The soldiers will not come. Missing: " + ", ".join(missing) + ".", "", 0.0)
	if map.get("rules", {}).get("converts", true) and not (tables.halls.has(25) and tables.halls.has(23)):
		_say(found, false, "Nobody follows the Father on this map. That needs floors 25 and 23.", "", 0.0)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.bad and not b.bad)
	return found


static func _say(found: Array, bad: bool, words: String, place: String, x: float) -> void:
	found.append({bad = bad, words = words, place = place, x = x})


static func _look_at(found: Array, map: Dictionary, tables: Dictionary, short: String, data: Dictionary) -> void:
	var called := MapPlan.name_of(short, data)
	var is_flat: bool = tables.rooms.has(short) or short.begins_with("apt_") or short == "office_apartment"
	var names := {}
	var lit := 0
	var vents := 0
	for node: Dictionary in data.nodes:
		var x := MapCodec.place_of(node).x
		if not node.has("in"):
			if names.has(node.n):
				_say(found, true, "%s: two things are called %s." % [called, node.n], short, x)
			names[node.n] = true
			if x < data.level.get("start", 0.0) - 40.0 or x > MapLinks.width_of(data) + 40.0:
				_say(found, false, "%s: %s is outside of the walls." % [called, MapCatalogue.label_of(data, node.get("of", node.n))], short, x)
		if not MapCodec.is_kind(node.k):
			_say(found, true, "%s: this version does not know %s." % [called, node.k], short, x)
		var art: Variant = node.p.get("texture")
		if art is Dictionary and art.has("art"):
			var there: bool = map.pictures.has(art.art.trim_prefix("own:")) if art.art.begins_with("own:") else ResourceLoader.exists(art.art)
			if not there:
				_say(found, true, "%s: the picture %s is missing." % [called, art.art.get_file()], short, x)
		if node.k == "pixel_light" and node.p.get("kind", 0) == PixelLight.Kind.LAMP:
			lit += 1
		if node.k == "vent" and node.p.get("kind", "") != "drop":
			vents += 1
		var there := MapCodec.leads(node)
		if node.k in MapLinks.WAYS or node.k in ["wedged_door", "vent"]:
			if there == "" and node.k != "closet":
				_say(found, true, "%s: %s leads nowhere." % [called, MapCatalogue.label_of(data, node.get("of", node.n))], short, x)
			elif there and not GameMap.is_in(map, there):
				_say(found, true, "%s: %s leads to %s, which is gone." % [called, MapCatalogue.label_of(data, node.get("of", node.n)), there], short, x)
			elif there and not node.k in ["vent", "closet"]:
				var spot: String = node.p.get("arrive_at", "")
				var other: Dictionary = map.places.get(there, {})
				if other and not spot in ["FromLadder"] and MapCodec.called(other, spot).is_empty():
					_say(found, true, "%s: nobody can arrive through %s, the spot %s is missing in %s." % [called, MapCatalogue.label_of(data, node.get("of", node.n)), spot, MapPlan.name_of(there, other)], short, x)
		if node.k == "light_switch" and not node.p.get("lights", {}).get("tos", []):
			_say(found, false, "%s: a light switch without lamps." % called, short, x)
		if node.k == "light_switch":
			for lamp: String in node.p.get("lights", {}).get("tos", []):
				if MapCodec.called(data, lamp.trim_prefix("../")).is_empty():
					_say(found, true, "%s: a light switch for a lamp that is gone." % called, short, x)
		if node.k == "weak_wall" and not node.p.get("twin_place", ""):
			_say(found, true, "%s: a thin wall with nothing behind it." % called, short, x)
	_look_at_vents(found, tables, called, short, data)
	if vents > 1:
		_say(found, true, "%s has %d vents. Only one can work." % [called, vents], short, 0.0)
	if is_flat and not short.ends_with("_up"):
		if MapCodec.called(data, "ToHallway").is_empty() and not short.begins_with("flat_"):
			_say(found, true, "%s has no front door inside." % called, short, 0.0)
		if MapCodec.called(data, "WayIn").is_empty():
			_say(found, true, "%s has no spot behind the front door." % called, short, 0.0)
	if tables.rooms.has(short) and tables.rooms[short][3] == 0.0 and MapCodec.called(data, "ToHallway"):
		_say(found, false, "%s: the front door does not lead to its own hall." % called, short, 0.0)
	if short.begins_with("apt_") and not tables.rooms.has(MapPlan.home_of(tables, short)):
		_say(found, true, "%s has no door in any hall." % called, short, 0.0)
	if short == "office_apartment" and MapCodec.called(data, "StartHere").is_empty():
		_say(found, true, "The home has no spot where the game begins.", short, 0.0)
	if lit == 0 and not MapLinks.is_stairs(short) and not short.ends_with("_closet") and not short.begins_with("duct"):
		_say(found, false, "%s has no lamp." % called, short, 0.0)
	if MapLinks.is_hall(tables, short) and MapCodec.called(data, "JunctionBox").is_empty():
		_say(found, false, "%s has no hall switch, so it can never lose its power." % called, short, 0.0)


## A grille never hangs behind a door. In the halls and stairwells they come out of the table and are not in the map itself.
static func _look_at_vents(found: Array, tables: Dictionary, called: String, short: String, data: Dictionary) -> void:
	var grilles: Array = data.nodes.filter(func(node: Dictionary) -> bool: return node.k == "vent" and not node.has("in")).map(func(node: Dictionary) -> float: return MapCodec.place_of(node).x)
	if grilles.is_empty() and tables.get("vents", {}).has(short) and Building.has_low_vent(short):
		grilles = [float(tables.vents[short][1])]
	for node: Dictionary in data.nodes:
		if node.has("in") or not node.k in ["room_door", "locked_door", "front_door", "card_door", "lift", "closet"]:
			continue
		var x := MapCodec.place_of(node).x
		if grilles.any(func(at: float) -> bool: return absf(at - x) < GRILLE_AND_DOOR):
			_say(found, true, "%s: the vent and %s are in the same spot. Move one of them." % [called, MapCatalogue.label_of(data, node.get("of", node.n))], short, x)


## Whether every flat can be reached from the home, and every floor.
static func _look_at_ways(found: Array, map: Dictionary, tables: Dictionary) -> void:
	var joined := {}
	var join := func(a: String, b: String) -> void:
		joined.get_or_add(a, []).append(b)
		joined.get_or_add(b, []).append(a)
	for number: int in tables.halls:
		var ring: Array = tables.halls[number]
		for i in ring.size() - 1:
			join.call(ring[i], ring[i + 1])
	for room: String in tables.rooms:
		join.call(room, tables.rooms[room][1])
	for row: Array in tables.stairs:
		if tables.shaft_at.values().filter(func(at: Array) -> bool: return at[0] in [row[0], row[2]]).size() < 2:
			join.call(row[0], row[2])
	var seen := {"office_apartment": true}
	var open := ["office_apartment"]
	while open:
		for next: String in joined.get(open.pop_back(), []):
			if not seen.has(next):
				seen[next] = true
				open.append(next)
	for number: int in tables.halls:
		if not tables.halls[number].any(func(hall: String) -> bool: return seen.has(hall)):
			_say(found, false, "Floor %d has no stairs to the home. Only an elevator or a rope gets there." % number, tables.halls[number][0], 0.0)
