class_name GameMap
extends RefCounted
## The map that is being played. Without one it is the building as it comes with the game. A map from the map maker either
## changes places of that building ("base" is "original") or is a building of its own. It is one file of plain text:
## {format, id, name, base, rules, places = {name: see MapCodec}, gone = [names], pictures = {name: png}} and, for a building
## of its own, halls, live and below as in Building. Everything else that Building has to know is read from the places.

const FORMAT := 1
const FOLDER := "user://maps"
const END := ".map.json"
const USED := FOLDER + "/used.txt"
const HALL := "hallway"
## What a game on it does. The first value is what counts when a map says nothing.
const RULES := {
	"father": true, "converts": true, "soldiers": true, "home": "career", "homes_move": true, "shuffle": true, "extras": true, "day": 1, "hour": 7.0, "clothes": true,
}
## These are there on every map.
const ALWAYS := ["balcony"]

static var now := {}
## The map that the next new game is played on. See Settings and MapShelf.
static var next := {}
## The map maker tries something out: {place, x, day, hour}, and nothing of it goes into the saved game.
static var trying := {}
## A map that is played without being the usual one: its id. See `wanted`.
static var plays := ""
static var _asked := false
static var _first := {}
static var _pictures := {}
static var _walls := {}
static var _ducts := {}


static func is_own() -> bool:
	return not now.is_empty() and now.get("base", "") != "original"


static func rule(called: String) -> Variant:
	return now.get("rules", {}).get(called, RULES[called])


## At the start of every game, before the flats are dealt. A saved game brings its map along. When there is a newer one of
## the same name on the shelf, that is played: things are found by their names, so a map may grow while somebody lives in it.
static func begin(pending: Dictionary) -> void:
	if not _asked:
		_asked = true
		if next.is_empty():
			next = wanted()
	var map: Dictionary = pending.get("map", {}) if pending else next
	if pending and map:
		var newer := read(file_of(map.id))
		if newer.get("changed", 0.0) > map.get("changed", 0.0):
			map = newer
	use(map)


static func use(map: Dictionary) -> void:
	if map.is_empty() and now.is_empty() and _first.is_empty():
		return
	_remember_first()
	now = map
	_pictures.clear()
	_walls.clear()
	_ducts.clear()
	var tables := tables_of(map)
	_give(tables)
	_settle_father()
	_settle_power()
	Flats.start_over()


# --- the tables of Building ---

static func _remember_first() -> void:
	if _first.is_empty():
		_first = {halls = Building.HALLS, widths = Building.WIDTHS, rooms = Building.ROOMS, closets = Building.CLOSETS, closet_widths = Building.CLOSET_WIDTHS, upstairs = Building.UPSTAIRS,
			own_power = Building.OWN_POWER, vents = Building.VENTS, drops = Building.DROPS, stairs = Building.STAIRS, shaft_at = Building.SHAFT_AT, risers = Building.RISERS,
			windows = Building.WINDOWS, below = Building.BELOW, live = Building.LIVE, generators = Building.GENERATORS, bolted = Building.BOLTED, metal = Building.METAL}.merged(Flats.plain_tables(), true).duplicate(true)


## As they are in the game itself.
static func first_tables() -> Dictionary:
	_remember_first()
	return _first.duplicate(true)


static func _give(tables: Dictionary) -> void:
	Building.HALLS = tables.halls
	Building.WIDTHS = tables.widths
	Building.ROOMS = tables.rooms
	Building.CLOSETS = tables.closets
	Building.CLOSET_WIDTHS = tables.closet_widths
	Building.UPSTAIRS = tables.upstairs
	Building.OWN_POWER = tables.own_power
	Building.VENTS = tables.vents
	Building.DROPS = tables.drops
	Building.STAIRS = tables.stairs
	Building.SHAFT_AT = tables.shaft_at
	Building.RISERS = tables.risers
	Building.WINDOWS = tables.windows
	Building.BELOW = tables.below
	Building.LIVE = tables.live
	Building.GENERATORS = tables.generators
	Building.BOLTED = tables.bolted
	Building.METAL = tables.metal


## What a map makes of them. The ducts come last: they follow from where the vents are.
static func tables_of(map: Dictionary) -> Dictionary:
	var tables := first_tables()
	if map.is_empty():
		return tables
	var own: bool = map.get("base", "") != "original"
	var places: Dictionary = map.get("places", {})
	if own:
		for called: String in tables:
			tables[called].clear()
		for number: Variant in map.get("halls", {}):
			tables.halls[int(number)] = Array(map.halls[number])
			tables.live[int(number)] = true
		tables.bolted["office_apartment"] = true
		tables.own_power.assign(map.get("own_power", []))
	for gone: String in map.get("gone", []):
		_take_out(tables, gone)
	if not own: # floors that were added to it
		for number: Variant in map.get("halls", {}):
			tables.halls[int(number)] = Array(map.halls[number])
			tables.live[int(number)] = tables.live.get(int(number), true)
	for number: Variant in map.get("live", {}):
		tables.live[int(number)] = map.live[number]
	tables.drops.append_array(map.get("drops", []).duplicate(true))
	tables.risers.append_array(map.get("risers", []).duplicate(true))
	tables.below.merge(map.get("below", {}), true)
	MapLinks.update(tables, places, func(short: String) -> bool: return is_in(map, short))
	for room: String in map.get("blows", {}):
		if tables.rooms.has(room):
			tables.rooms[room][4] = int(map.blows[room])
	for pair: Array in tables.below.keys().filter(func(above: String) -> bool: return not tables.rooms.has(above) or not tables.rooms.has(tables.below[above])).map(func(above: String) -> Array: return [above]):
		tables.below.erase(pair[0])
	_lay_ducts(tables)
	return tables


static func _take_out(tables: Dictionary, gone: String) -> void:
	for called: String in ["widths", "rooms", "closets", "closet_widths", "upstairs", "vents", "below", "bolted", "metal"]:
		tables[called].erase(gone)
	for behind: String in tables.closets.keys():
		if tables.closets[behind][0] == gone:
			tables.closets.erase(behind)
			tables.closet_widths.erase(behind)
	for called: String in ["stairs", "windows", "risers", "drops"]:
		tables[called] = tables[called].filter(func(row: Array) -> bool: return not gone in row)
	for number: int in tables.halls.keys():
		tables.halls[number].erase(gone)
		if tables.halls[number].is_empty():
			tables.halls.erase(number)
			tables.live.erase(number)
	for number: int in tables.shaft_at.keys():
		if tables.shaft_at[number][0] == gone:
			tables.shaft_at.erase(number)


## A duct is as long as what it runs behind, and a new vent opens where its room is.
static func _lay_ducts(tables: Dictionary) -> void:
	var before := {rooms = Building.ROOMS, widths = Building.WIDTHS, halls = Building.HALLS, vents = Building.VENTS, drops = Building.DROPS, risers = Building.RISERS}
	Building.ROOMS = tables.rooms
	Building.WIDTHS = tables.widths
	Building.HALLS = tables.halls
	Building.VENTS = tables.vents
	Building.DROPS = tables.drops
	Building.RISERS = tables.risers
	for number: int in tables.halls:
		for hall: String in tables.halls[number]:
			var duct := Building.duct_by(hall)
			var is_new: bool = not tables.widths.has(duct)
			for room: String in tables.vents:
				if (room == hall or tables.rooms.get(room, ["", ""])[1] == hall) and is_nan(tables.vents[room][2]):
					tables.vents[room][2] = DuctMaker.duct_x(hall, tables.vents[room][1] if room == hall else tables.rooms[room][2], room)
					is_new = true
			if is_new:
				tables.widths[duct] = DuctMaker.width_for(hall)
	Building.ROOMS = before.rooms
	Building.WIDTHS = before.widths
	Building.HALLS = before.halls
	Building.VENTS = before.vents
	Building.DROPS = before.drops
	Building.RISERS = before.risers


static var _father := {}


## Where the Father lives. In a building of its own that is the floor below the survivor, or theirs when there is none.
static func _settle_father() -> void:
	if _father.is_empty():
		_father = {home = Mimic.HOME, starts = Mimic.STARTS, nest = Mimic.NEST, down = Mimic.WAY_DOWN, down_at = Mimic.WAY_DOWN_AT, log = Mimic.LOG_IN, nests = Mimic.NESTS, mains = Blackout.MAINS}
	Mimic.HOME = _father.home
	Mimic.STARTS = _father.starts
	Mimic.NEST = _father.nest
	Mimic.WAY_DOWN = _father.down
	Mimic.WAY_DOWN_AT = _father.down_at
	Mimic.LOG_IN = _father.log
	Mimic.NESTS = _father.nests
	if is_own():
		Mimic.HOME = 24 if Building.HALLS.has(24) else 25
		Mimic.LOG_IN = ""
		var halls: Array = Building.HALLS[Mimic.HOME]
		Mimic.STARTS = Building.place(halls[halls.size() / 2])
		var way: Array = Building.STAIRS.filter(func(row: Array) -> bool: return row[2] == "stairs_%d" % Mimic.HOME)
		Mimic.WAY_DOWN = Building.place(way[0][2]) if way else Mimic.STARTS
		Mimic.WAY_DOWN_AT = way[0][3] if way else Building.WIDTHS[halls[halls.size() / 2]] / 2.0
	var flats := Building.ROOMS.keys().filter(func(room: String) -> bool: return room != Flats.HOME and Building.ROOMS[room][1] in Building.HALLS.get(Mimic.HOME, []))
	if is_own():
		Mimic.NESTS = flats.map(func(room: String) -> Array: return [room, Building.WIDTHS.get(room, 900.0) * 0.3, Building.WIDTHS.get(room, 900.0) * 0.5])
	else:
		Mimic.NESTS = Mimic.NESTS.filter(func(one: Array) -> bool: return one[0] in flats)
	if not has(Building.short(Mimic.NEST)) or is_own():
		Mimic.NEST = Building.place(flats[0]) if flats else Mimic.STARTS
	if not has(Building.short(Mimic.STARTS)) and Building.HALLS.has(Mimic.HOME):
		Mimic.STARTS = Building.place(Building.HALLS[Mimic.HOME][0])


static func _settle_power() -> void:
	Blackout.MAINS = _father.mains
	if now:
		Blackout.MAINS = Building.LIVE.keys().filter(func(number: int) -> bool: return Building.LIVE[number])


# --- places ---

## Whether a map has a place, by its short name or the name of its scene.
static func is_in(map: Dictionary, short: String) -> bool:
	if map.is_empty():
		return ResourceLoader.exists(Building.place(short))
	if map.get("places", {}).has(short) or short in ALWAYS:
		return true
	if short in map.get("gone", []):
		return false
	if map.get("base", "") == "original":
		return ResourceLoader.exists(Building.place(short))
	return short.begins_with("flat_") and ResourceLoader.exists(Building.place(short)) or short.begins_with("duct") and _halls_of(map).any(func(hall: String) -> bool: return Building.duct_by(hall) == short)


static func _halls_of(map: Dictionary) -> Array:
	var all := []
	for number: Variant in map.get("halls", {}):
		all.append_array(map.halls[number])
	return all


static func has(short: String) -> bool:
	return is_in(now, short)


static func data(short: String) -> Dictionary:
	return now.get("places", {}).get(short, {})


## The place behind a name, new.
static func make(short: String) -> Level:
	var about := data(short)
	if about.is_empty() and short.begins_with("duct") and now and _is_new_duct(short):
		about = _ducts[short]
	if about:
		if about.has("wall") and not _walls.has(short):
			_walls[short] = ImageTexture.create_from_image(WallPainter.paint(about))
		return MapCodec.build(about, _walls.get(short))
	if has(short):
		return (load(Building.place(short)) as PackedScene).instantiate() as Level
	push_warning("There is no place called %s on this map." % short)
	var nowhere := Level.new()
	nowhere.width = 800.0
	return nowhere


## The game has a scene for most ducts. When its vents are somewhere else now, or there is none, it is made.
static func _is_new_duct(duct: String) -> bool:
	if _ducts.has(duct):
		return not _ducts[duct].is_empty()
	_ducts[duct] = {}
	for number: int in Building.HALLS:
		for hall: String in Building.HALLS[number]:
			if Building.duct_by(hall) == duct and (is_own() or not ResourceLoader.exists(Building.place(duct)) or _reads_otherwise(hall)):
				_ducts[duct] = DuctMaker.make(hall)
	return not _ducts[duct].is_empty()


static func _reads_otherwise(hall: String) -> bool:
	var before := _about(_first, hall)
	var after := _about({halls = Building.HALLS, rooms = Building.ROOMS, vents = Building.VENTS, drops = Building.DROPS, risers = Building.RISERS}, hall)
	return before != after


static func _about(tables: Dictionary, hall: String) -> Array:
	var duct := Building.duct_by(hall)
	var all := [tables.drops.filter(func(row: Array) -> bool: return row[3] == duct).map(func(row: Array) -> Array: return [row[0], row[1]]), tables.risers.filter(func(row: Array) -> bool: return duct in row and not row[0].begins_with("hall"))]
	for number: int in tables.halls:
		if hall in tables.halls[number]:
			all.append(tables.halls[number])
	var rooms: Array = tables.vents.keys().filter(func(room: String) -> bool: return room == hall or tables.rooms.get(room, ["", ""])[1] == hall)
	rooms.sort()
	for room: String in rooms:
		all.append([room, tables.vents[room][2], tables.vents[room][0] == "blocked"])
	return all


## What Flats wants to know about a flat that was changed, or {}.
static func facts(file: String) -> Dictionary:
	return MapLinks.facts(data(file), data(file + "_closet") if data(file + "_closet") or not has(file + "_closet") else MapCodec.take(_scene(file + "_closet"))) if data(file) else {}


static func _scene(short: String) -> Level:
	return (load(Building.place(short)) as PackedScene).instantiate() as Level


## A place as data, whether the map has changed it or not. What the game itself adds to a hall comes along, so that it
## can be moved too.
static func open(map: Dictionary, short: String) -> Dictionary:
	if map.get("places", {}).has(short):
		return map.places[short]
	if not ResourceLoader.exists(Building.place(short)):
		return {}
	var level := _scene(short)
	_remember_first()
	if _first.vents.has(short) and (short.begins_with("hall") or short.begins_with("stairs")):
		Flats.add_low_vent(level, short, _first.vents[short])
	for riser: Array in _first.risers:
		if riser[0] == short:
			Extras.add_hatch(level, riser[1])
	for node in level.get_children(): # the building knows better how each grille is closed
		if node is Vent and node.kind != "drop" and _first.vents.has(node.room) and not node.room.begins_with("flat_"):
			node.kind = _first.vents[node.room][0]
	var about := MapCodec.take(level)
	level.free()
	about.wall = WallPainter.recipe_of(about)
	return about


# --- its own pictures ---

static func own_picture(called: String) -> Texture2D:
	if not _pictures.has(called):
		_pictures[called] = picture_from(now.get("pictures", {}).get(called, ""), called)
	return _pictures[called]


static func picture_from(text: String, called: String) -> Texture2D:
	if text == "":
		return null
	var image := Image.new()
	if image.load_png_from_buffer(Marshalls.base64_to_raw(text)) != OK:
		return null
	var picture := ImageTexture.create_from_image(image)
	picture.take_over_path("own:" + called)
	return picture


# --- what the rest of the game asks ---

## Whether the Father walks here. It needs the floor of the survivor to go to.
static func has_father() -> bool:
	return rule("father")


static func has_converts() -> bool:
	return rule("converts") and Building.HALLS.size() > 2


## The soldiers know their way: the roof, the rope to the window of floor 26, the elevator and the engine. When one of
## those is gone or was moved, they do not come.
static func has_soldiers() -> bool:
	if now.is_empty():
		return true
	return rule("soldiers") and missing_for_soldiers(now).is_empty()


static func missing_for_soldiers(map: Dictionary) -> Array:
	if map.is_empty():
		return []
	if map.get("base", "") != "original":
		return ["the original building"]
	var missing := []
	var anchors := [[Squad.WINDOW[0], "WindowRope", Squad.WINDOW[1]], ["roof", "RoofRope", Squad.WINDOW[2]], [Squad.SHAFT[0], "", Squad.SHAFT[1]], [Squad.SHAFT[2], "", Squad.SHAFT[3]], [Building.GENERATORS[26][0], "Generator", NAN], [Building.GENERATORS[24][0], "Generator", NAN]]
	for anchor: Array in anchors:
		if not is_in(map, anchor[0]):
			missing.append("the place %s" % anchor[0])
		elif map.places.has(anchor[0]):
			var about: Dictionary = map.places[anchor[0]]
			var x := MapLinks.lift_in(about)
			if anchor[1]:
				var node := MapCodec.called(about, anchor[1])
				x = MapCodec.place_of(node).x if node else NAN
			var wanted: float = anchor[2]
			if is_nan(wanted):
				var node := MapCodec.called(original(anchor[0]), anchor[1])
				wanted = MapCodec.place_of(node).x if node else x
			if is_nan(x) or absf(x - wanted) > 4.0:
				missing.append({"WindowRope": "the window with the rope on floor 26", "RoofRope": "the rope on the roof", "Generator": "a generator where it was"}.get(anchor[1], "the elevator on floor %d where it was" % about.level.get("floor_number", 25)))
	return missing


static var _originals := {}


## How a place looks in the game itself.
static func original(short: String) -> Dictionary:
	if not _originals.has(short):
		_originals[short] = open({}, short)
	return _originals[short]


## Whether the building's own notes, cards, camps and bodies are laid out.
static func has_extras() -> bool:
	return not is_own()


## Whether anything of a kind stands anywhere on the map, with a property set to a value.
static func has_kind(kind: String, property := "", value: Variant = null) -> bool:
	return now.get("places", {}).values().any(func(about: Dictionary) -> bool: return about.nodes.any(func(node: Dictionary) -> bool: return node.k == kind and (property == "" or node.p.get(property, MapCodec.defaults(kind).get(property)) == value)))


static func air(short: String) -> float:
	var about := data(short)
	return about.get("air", 0.0 if is_own() else ToxicAir.PLACES.get(short, 0.0)) if about else ToxicAir.PLACES.get(short, 0.0) if not is_own() else 0.0


# --- files ---

static func file_of(id: String) -> String:
	return "%s/%s%s" % [FOLDER, id.validate_filename(), END]


static func read(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	return from_text(FileAccess.get_file_as_string(from))


## Only what is a map. Whatever this version cannot read is refused as a whole.
static func from_text(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var map: Dictionary = json.data
	if not map.get("format") is float or map.format > FORMAT or not map.get("places") is Dictionary or not map.get("id") is String or not map.get("name") is String:
		return {}
	for short: Variant in map.places:
		var about: Variant = map.places[short]
		if not str(short).is_valid_identifier() or not about is Dictionary or not about.get("nodes") is Array or not about.get("level") is Dictionary:
			return {}
		for node: Variant in about.nodes:
			if not node is Dictionary or not node.get("k") is String or not node.get("n") is String:
				return {}
	return map


## The new one only takes the place of the old one once it is complete.
static func write(map: Dictionary, to := "") -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var path := to if to else file_of(map.id)
	map.changed = Time.get_unix_time_from_system()
	var out := FileAccess.open(path + ".new", FileAccess.WRITE)
	if out == null:
		return false
	out.store_string(JSON.stringify(map, "", false, true))
	var fine := out.get_error() == OK
	out.close()
	if not fine:
		return false
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".old")
	return DirAccess.rename_absolute(path + ".new", path) == OK


## All maps on the shelf: [{id, name, changed, base, file}], the newest first.
static func shelf() -> Array:
	var all := []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return all
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(END):
			var map := read(FOLDER + "/" + file)
			if map:
				all.append({id = map.id, name = map.name, changed = map.get("changed", 0.0), base = map.get("base", ""), file = FOLDER + "/" + file, places = map.places.size()})
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.changed > b.changed)
	return all


static func new_id() -> String:
	return "map_%d_%03d" % [int(Time.get_unix_time_from_system()), randi() % 1000]


## The map that new games are played on, or "" for the usual building.
static func used_id() -> String:
	var id := FileAccess.get_file_as_string(USED).strip_edges() if FileAccess.file_exists(USED) else ""
	return id if id and FileAccess.file_exists(file_of(id)) else ""


## The map of the next new game.
static func wanted() -> Dictionary:
	var id := plays if plays and FileAccess.file_exists(file_of(plays)) else used_id()
	return read(file_of(id)) if id else {}


static func use_for_new_games(id: String) -> void:
	plays = ""
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var out := FileAccess.open(USED, FileAccess.WRITE)
	if out:
		out.store_string(id)
		out.close()
	next = wanted()
