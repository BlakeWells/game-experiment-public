class_name MapCatalogue
extends RefCounted
## Everything that can be put into a place, with a name and a category: maps/pieces.json. A piece is one thing as a person
## sees it, such as a bed, and all the nodes that make it work. It is made by dev/harvest_pieces.gd out of the places of
## the game. The map maker takes its palette from here, and learns which nodes of an old place belong together.

const FILE := "res://maps/pieces.json"
## Pictures on these are no furniture: nothing belongs to them only because it is near.
const TRACES := ["hand_marks", "blood_pool", "hand_slide", "hand_prints_many", "hand_low", "blood_spray", "blood_burst", "blood_cast_off", "blood_slump", "blood_runs", "blood_claws", 
	"blood_pool_small", "blood_pools_joined", "blood_pool_dragged", "blood_heels", "blood_drops", "blood_soles", "blood_pool_old", "blood_hit_1", "blood_hit_2", "blood_hit_3", "blood_blown_1", "blood_blown_2", "blood_blown_3", "blood_fan_1", "blood_fan_2",
	"wall_arch", "posters_gig", "notes_sticky", "wall_crack", "stain_water", "wall_ghost", "rug_bands", "rug_round", "doormat", "stain_wine",
	"glass_shards", "loose_cables", "rubble", "rubble_few", "razor_wire", "plastic_sheet", "lamp"]
## Pictures that make one thing together where they touch.
const PAIRS := [["plant_stems", "plant_pot"], ["fig_leaves", "fig_pot"], ["vending", "vending_shine"], ["stair_door", "door_straps"], ["fridge", "fridge_open"], ["exit_sign", "exit_sign"], ["neon_sign", "neon_sign_lit"], ["neon_laundry", "neon_laundry_lit"], ["neon_snacks", "neon_snacks_lit"], ["neon_over", "neon_over_lit"], ["neon_moon", "neon_moon_lit"], ["neon_bolt", "neon_bolt_lit"], ["neon_cocktail", "neon_cocktail_lit"], ["neon_noodles", "neon_noodles_lit"], ["led_strip", "led_strip_lit"], ["exit_light", "exit_light_lit"], ["sign_voltage", "sign_voltage_lit"], ["beacon_amber", "beacon_amber_lit"], ["beacon_red", "beacon_red_lit"], ["emergency_light", "emergency_light_lit"], ["smoke_detector", "smoke_detector_lit"], ["led_board", "led_board_lit"], ["lift_door_l", "lift_door_r"]]
## What the parts of a thing are called after it.
const ENDINGS := ["Case", "Shine", "Tube", "Light", "Glow", "Lock", "LockGlow", "Gap", "Number", "Set", "Inside", "Screen", "Look", "Rail", "S"]
## Kinds that stand for themselves, whatever is behind them.
const ALONE := ["litter", "note", "outlet", "side_door", "bunker_door", "weak_wall", "low_gap", "hoarding", "floor_gap", "gate", "cell_door", "shutter", "security_gate", "stair_gate", "stair_heap", "blockade", "padded_wall", "wall_camera", "broken_glass", "junction_box", "tripwire", "loose_ceiling", "drying_pool", "safe", "laptop"]
## Ways to other places. The spot where one arrives goes with them.
const WAYS := ["room_door", "locked_door", "card_door", "exit_door", "floor_door", "roof_door", "wedged_door", "closet_exit", "vent", "escape_window", "lift", "shaft", "duct_riser", "high_vent", "army_rope", "inner_stairs", "weak_wall"]
## Heights that are measured in the place, not from the thing.
const HEIGHTS := {"window_blinds": ["glass_top", "glass_bottom"], "shower": ["head", "foot"], "faucet": ["counter_y"]}
## What only belongs to some pictures.
const ONLY_ON := {"balcony_door": ["balcony_rail"], "intercom": ["intercom", "intercom_broken"], "closet": ["closet_inside"], "computer_desk": ["desk"], "escape_window": ["escape_rail"],
	"room_door": ["door", "door_broken", "stair_door"], "locked_door": ["door", "door_broken", "stair_door"], "card_door": ["door", "block_door"]}
const SYMBOL := 28

static var _all := {}
static var _by_id := {}
static var _by_art := {}
static var _pictures := {}
static var _images := {}


static func _read() -> Dictionary:
	if _all.is_empty():
		var text := FileAccess.get_file_as_string(FILE)
		_all = JSON.parse_string(text)
		_add_unlabelled(text)
		for one: Dictionary in _all.pieces:
			_by_id[one.id] = one
			var art := _main_art(one.nodes)
			if art and not _by_art.has(art):
				_by_art[art] = one.id
	return _all


## Art that was drawn after the list was written can be used at once, under its file name, until somebody gives it a label.
static func _add_unlabelled(text: String) -> void:
	var kinds: Array = _all.get("kinds", {}).values().map(func(one: Dictionary) -> String: return one.get("art", ""))
	var fresh := []
	for file in DirAccess.get_files_at("res://art"):
		var art := file.trim_suffix(".import").get_basename()
		if not file.ends_with(".png.import") or art in kinds or art.begins_with("litter_") or text.contains("res://art/%s.png" % art) or _all.left_out.keys().any(func(called: String) -> bool: return art.match(called)):
			continue
		var picture := load("res://art/%s.png" % art) as Texture2D
		if picture == null:
			continue
		var wide := picture.get_size()
		fresh.append({id = "new_" + art, label = sentence(art.replace("_", " ")), category = "new", tags = "", rests = "floor", y = 300.0, size = [wide.x, wide.y],
			nodes = [{n = art.to_pascal_case(), k = "Sprite2D", p = {position = {"xy": [-floorf(wide.x / 2.0), -wide.y]}, texture = {"art": "res://art/%s.png" % art}, centered = false}}]})
	if fresh:
		_all.pieces.append_array(fresh)
		_all.categories.append({id = "new", label = "New, without a label"})


static func categories() -> Array:
	return _read().categories


## All of a category, or all there are, that match every word of a search.
static func pieces(category := "", search := "") -> Array:
	var words := search.to_lower().split(" ", false)
	return _read().pieces.filter(func(one: Dictionary) -> bool:
		var text: String = ("%s %s %s" % [one.label, one.tags, one.id]).to_lower()
		return (category == "" or one.category == category) and Array(words).all(func(word: String) -> bool: return word in text))


static func piece(id: String) -> Dictionary:
	_read()
	if id.begins_with("own:"): # a picture that was brought into the map
		return {id = id, label = id.trim_prefix("own:"), category = "own", tags = "", rests = "wall", y = 230.0, size = [_size_of(id).x, _size_of(id).y], nodes = [{n = "Picture", k = "Sprite2D", p = {texture = {"art": id}}}]}
	return _by_id.get(id, {})


## Art files that are no piece, each with the reason.
static func left_out() -> Dictionary:
	return _read().left_out


# --- putting one down ---

## The nodes of a piece at a spot, ready for the data of a place. `taken` has the names that are in use there, and gets the
## new ones. A piece that rests somewhere is given the height of its natural line with `piece(id).y`.
static func make(id: String, at: Vector2, taken: Dictionary) -> Array:
	var from := piece(id)
	if from.is_empty():
		return []
	return copy(from.nodes, at, taken, id)


## The same for any nodes that belong together, such as something that is duplicated.
static func copy(nodes: Array, by: Vector2, taken: Dictionary, id := "") -> Array:
	var made: Array = nodes.duplicate(true)
	var names := {}
	for one: Dictionary in made:
		if not one.has("in"):
			var fresh := _free_name(one.n, taken)
			taken[fresh] = true
			names[one.n] = fresh
	for one: Dictionary in made:
		if one.has("in"):
			var under: String = one["in"]
			var top := under.get_slice("/", 0)
			one["in"] = names.get(top, top) + under.trim_prefix(top)
			continue
		one.n = names[one.n]
		_shift(one, by)
		for property: String in one.p:
			var kept: Variant = one.p[property]
			if kept is Dictionary and kept.has("to"):
				kept.to = _renamed(kept.to, names)
			elif kept is Dictionary and kept.has("tos"):
				kept.tos = kept.tos.map(func(path: String) -> String: return _renamed(path, names))
	if made:
		var main := main_of(made)
		for one: Dictionary in made:
			one.of = main.n
		if id:
			made[0].piece = id
	return made


static func _free_name(wanted: String, taken: Dictionary) -> String:
	if not taken.has(wanted):
		return wanted
	var bare := wanted.rstrip("0123456789")
	var i := 1 if bare != wanted else 2
	while taken.has(bare + str(i)):
		i += 1
	return bare + str(i)


static func _renamed(path: String, names: Dictionary) -> String:
	var called := path.trim_prefix("../")
	return "../" + names[called] if names.has(called) else path


static func _shift(one: Dictionary, by: Vector2) -> void:
	var p: Dictionary = one.p
	if one.k == "ColorRect":
		for side: String in ["offset_left", "offset_right"]:
			p[side] = p.get(side, 0.0) + by.x
		for side: String in ["offset_top", "offset_bottom"]:
			p[side] = p.get(side, 0.0) + by.y
		return
	if one.k == "window_light" and not p.has("position"): # its panes say where it is
		var panes: Array = p.get("panes", {"points": [[111.0, 159.0], [162.0, 209.0]]}).points
		p.panes = {"points": panes.map(func(pane: Array) -> Array: return [pane[0] + by.x, pane[1] + by.x])}
		return
	if by.y:
		for edge: String in HEIGHTS.get(one.k, []):
			p[edge] = p.get(edge, MapCodec.defaults(one.k)[edge]) + by.y
	var at := MapCodec.place_of(one) + by
	p.position = {"xy": [at.x, at.y]}


# --- what belongs together ---

## Gives every node of a place an `of`: the name of the thing that it is a part of. What has one already keeps it.
static func group(data: Dictionary) -> void:
	var nodes: Array = data.nodes
	var tops := nodes.filter(func(one: Dictionary) -> bool: return not one.has("in"))
	var to := {}
	var by_name := {}
	for one: Dictionary in tops:
		to[one.n] = one.n
		by_name[one.n] = one
	_join_named(tops, by_name, to)
	_join_near(tops, to)
	var sets := {}
	for one: Dictionary in tops:
		(sets.get_or_add(_root(to, one.n), []) as Array).append(one)
	for all: Array in sets.values():
		var main := main_of(all)
		for one: Dictionary in all:
			if not one.has("of"):
				one.of = main.n
	for one: Dictionary in nodes:
		if one.has("in"):
			var top: Dictionary = by_name.get((one["in"] as String).get_slice("/", 0), {})
			one.of = top.get("of", one.n)


static func _root(to: Dictionary, called: String) -> String:
	while to[called] != called:
		called = to[called]
	return called


static func _join(to: Dictionary, a: String, b: String) -> void:
	to[_root(to, b)] = _root(to, a)


static func _join_named(tops: Array, by_name: Dictionary, to: Dictionary) -> void:
	for one: Dictionary in tops:
		for property: String in one.p:
			if one.k == "light_switch" and property == "lights" and one.p.get("on_wall", true) or one.k == "army_rope":
				continue # a switch on the wall and its lamps hang where they like
			var kept: Variant = one.p[property]
			if kept is Dictionary:
				for path: String in [kept.to] if kept.has("to") else kept.get("tos", []):
					var other := path.trim_prefix("../")
					if by_name.has(other) and _near(one, by_name[other], 90.0):
						_join(to, one.n, other)
		for ending: String in ENDINGS:
			var bare := (one.n as String).trim_suffix(ending)
			if bare != one.n and by_name.has(bare) and _near(one, by_name[bare], 60.0):
				_join(to, bare, one.n)


static func _near(a: Dictionary, b: Dictionary, within: float) -> bool:
	return a.k == "window_light" or b.k == "window_light" or box_of(a).grow(within).intersects(box_of(b))


static func _join_near(tops: Array, to: Dictionary) -> void:
	var pictures := tops.filter(func(one: Dictionary) -> bool: return one.k == "Sprite2D" and _is_furniture(one))
	var ways := tops.filter(func(one: Dictionary) -> bool: return one.k in WAYS)
	var by_art := {}
	for kind: String in ONLY_ON:
		by_art[kind] = pictures.filter(func(one: Dictionary) -> bool: return art_of(one) in ONLY_ON[kind])
	var doors := pictures.filter(func(one: Dictionary) -> bool: return art_of(one) in ["door", "door_broken", "stair_door", "closet_door", "vent", "vent_open", "vent_blocked"])
	for i in pictures.size():
		for k in range(i + 1, pictures.size()):
			var both := [art_of(pictures[i]), art_of(pictures[k])]
			if PAIRS.any(func(pair: Array) -> bool: return pair == both or pair == [both[1], both[0]]) and box_of(pictures[i]).grow(4.0).intersects(box_of(pictures[k])):
				_join(to, pictures[i].n, pictures[k].n)
	for one: Dictionary in tops:
		if one.k == "Sprite2D" or one.k in ALONE:
			continue
		if one.k == "Marker2D":
			_join_marker(one, ways, to)
		elif one.k in ["pixel_text", "ColorRect"] or one.k == "pixel_light" and one.p.get("kind", 0) == 2:
			_join_to_smallest(one, doors, to, 34.0)
			_join_to_lift(one, ways, to)
		elif one.k == "pixel_light":
			var glows: bool = one.p.get("kind", 0) == 1
			_join_to_smallest(one, pictures.filter(func(other: Dictionary) -> bool: return glows or "lamp" in art_of(other) or "light" in art_of(other)), to, 8.0)
			_join_to_smallest(one, doors.filter(func(other: Dictionary) -> bool: return not "vent" in art_of(other)), to, 22.0)
			_join_to_smallest(one, tops.filter(func(other: Dictionary) -> bool: return other.k == "live_water"), to, 40.0)
			_join_to_lift(one, ways, to)
		elif one.k == "corpse":
			_join_to_smallest(one, pictures.filter(func(other: Dictionary) -> bool: return "corpse" in art_of(other) or "dead" in art_of(other)), to, 30.0)
		elif not (one.k == "stash" and one.p.get("on_floor", false)) and not (one.k == "light_switch" and one.p.get("on_wall", true)):
			_join_to_smallest(one, by_art.get(one.k, pictures.filter(func(other: Dictionary) -> bool: return one.k != "stove" or not "micro" in art_of(other))), to, 6.0)


static func _is_furniture(one: Dictionary) -> bool:
	return not art_of(one) in TRACES and not art_of(one).begins_with("wall_") and not art_of(one) in ["apartment_wall", "hallway_wall", "balcony"] and not art_of(one).begins_with("front_") and box_of(one).size.x < 330.0


static func _alone(one: Dictionary, to: Dictionary) -> bool:
	return to.keys().all(func(other: String) -> bool: return other == one.n or _root(to, other) != _root(to, one.n))


static func _join_to_smallest(one: Dictionary, pictures: Array, to: Dictionary, within: float) -> void:
	if not _alone(one, to) and not one.k in WAYS and not MapCodec.defaults(one.k).has("reach"):
		return
	var at := MapCodec.place_of(one)
	var spots := [at, at + _pair(one, "mark_at"), at + _pair(one, "grab_at")]
	if one.k == "ColorRect":
		spots = [box_of(one).get_center()]
	var best := {}
	for other: Dictionary in pictures:
		var box := box_of(other).grow(within)
		if spots.any(func(spot: Vector2) -> bool: return box.has_point(spot)) and (best.is_empty() or box.get_area() < box_of(best).grow(within).get_area()):
			best = other
	if best:
		_join(to, best.n, one.n)


static func _join_to_lift(one: Dictionary, ways: Array, to: Dictionary) -> void:
	if ["Lift", "Call", "Display"].any(func(start: String) -> bool: return (one.n as String).begins_with(start)):
		for lift: Dictionary in ways:
			if lift.k == "lift" and absf(MapCodec.place_of(lift).x - box_of(one).get_center().x) < 90.0:
				_join(to, lift.n, one.n)


static func _join_marker(one: Dictionary, ways: Array, to: Dictionary) -> void:
	if (one.n as String).begins_with("StartHere"):
		return
	var best := {}
	var x := MapCodec.place_of(one).x
	for way: Dictionary in ways:
		var off := absf(MapCodec.place_of(way).x - x)
		if off < 16.0 and (best.is_empty() or off < absf(MapCodec.place_of(best).x - x)):
			best = way
	if best:
		_join(to, best.n, one.n)


static func _pair(one: Dictionary, called: String) -> Vector2:
	var kept: Variant = one.p.get(called)
	if kept:
		return MapCodec.to_value(kept)
	var usual: Variant = MapCodec.defaults(one.k).get(called)
	return usual if usual is Vector2 else Vector2.ZERO


## The name of its picture in art/, or "".
static func art_of(one: Dictionary) -> String:
	var kept: Variant = one.p.get("texture")
	return (kept.art as String).get_file().get_basename() if kept is Dictionary and kept.has("art") else ""


## The part that says what a thing is: the biggest picture, or else what one can use, or else what comes first.
static func main_of(nodes: Array) -> Dictionary:
	var best: Dictionary = nodes[0]
	var most := -1.0
	for one: Dictionary in nodes:
		if one.has("in"):
			continue
		var counts := 0.0
		if art_of(one):
			counts = 10.0 + box_of(one).get_area()
		elif one.k == "pixel_light" or one.k == "window_light":
			counts = 2.0
		elif MapCodec.defaults(one.k).has("reach"):
			counts = 3.0 + (1.0 if one.k in WAYS else 0.0)
		elif one.k != "ColorRect" and one.k != "Marker2D":
			counts = 1.0
		if counts > most:
			most = counts
			best = one
	return best


static func _main_art(nodes: Array) -> String:
	return art_of(main_of(nodes))


## How much room it takes in the picture of its place. For what has no picture, where the mouse would find it.
static func box_of(one: Dictionary) -> Rect2:
	var at := MapCodec.place_of(one)
	var p: Dictionary = one.p
	if art_of(one):
		var size := _size_of(p.texture.art)
		if p.has("scale"):
			size *= (MapCodec.to_value(p.scale) as Vector2).abs()
		return Rect2(at - (size / 2.0 if p.get("centered", true) else Vector2.ZERO), size)
	match one.k:
		"ColorRect":
			return Rect2(at.x, at.y, p.get("offset_right", 0.0) - at.x, p.get("offset_bottom", 0.0) - at.y)
		"Marker2D": return Rect2(at.x - 6.0, at.y - 24.0, 12.0, 24.0)
		"pixel_light": return Rect2(at.x - 7.0, at.y - 7.0, 14.0, 14.0)
		"litter": return Rect2(at.x - 11.0, at.y - 10.0, 22.0, 12.0)
		"outlet": return Rect2(at.x - 5.0, at.y - 5.0, 10.0, 10.0)
		"pixel_text":
			var tall: float = p.get("pixel_size", 1.0)
			return Rect2(at, Vector2(maxf(4.0 * str(p.get("text", "25")).length(), 6.0), 6.0) * tall)
		"side_door", "bunker_door", "low_gap", "hoarding", "floor_gap", "gate", "cell_door", "shutter", "security_gate", "stair_gate", "stair_heap":
			return Rect2(at.x - 4.0, at.y + p.get("doorway_top", MapCodec.defaults(one.k).get("doorway_top", 148.0)), 20.0, 292.0 - p.get("doorway_top", MapCodec.defaults(one.k).get("doorway_top", 148.0)))
		"blockade": return Rect2(at.x - 38.0, at.y + 172.0, 88.0, 120.0)
		"weak_wall": return Rect2(at.x - 36.0, at.y - 56.0, 72.0, 112.0)
		"live_water", "broken_glass":
			var half: float = p.get("half", MapCodec.defaults(one.k).half)
			return Rect2(at.x - half, at.y - 8.0, half * 2.0, 14.0)
		"generator": return Rect2(at.x - 44.0, at.y - 52.0, 88.0, 79.0)
		"helicopter": return Rect2(at.x - 230.0, at.y - 210.0, 460.0, 210.0)
		"window_light":
			var panes: Array = p.get("panes", {"points": [[111.0, 159.0], [162.0, 209.0]]}).points
			var from: float = panes.map(func(pane: Array) -> float: return pane[0]).min()
			var last: float = panes.map(func(pane: Array) -> float: return pane[1]).max()
			return Rect2(at.x + from, at.y + 139.0, last - from, 90.0)
		"window_blinds":
			var top: float = p.get("glass_top", MapCodec.defaults(one.k).glass_top)
			return Rect2(at.x - 55.0, top, 110.0, p.get("glass_bottom", MapCodec.defaults(one.k).glass_bottom) - top)
	if one.k == "stash" and p.get("on_floor", false):
		return Rect2(at.x - 13.0, at.y - 16.0, 30.0, 17.0)
	if MapCodec.defaults(one.k).has("grab"):
		var half := _pair(one, "grab")
		return Rect2(at + _pair(one, "mark_at") + _pair(one, "grab_at") - half, half * 2.0)
	return Rect2(at.x - 8.0, at.y - 8.0, 16.0, 16.0)


static func box_of_all(nodes: Array) -> Rect2:
	var box := Rect2()
	for one: Dictionary in nodes:
		if not one.has("in") and one.p.get("visible", true):
			box = box_of(one) if not box.has_area() else box.merge(box_of(one))
	return box


static func parts_of(data: Dictionary, of: String) -> Array:
	return data.nodes.filter(func(one: Dictionary) -> bool: return one.get("of", one.n) == of)


static func label_of(data: Dictionary, of: String) -> String:
	var parts := parts_of(data, of)
	if parts.is_empty():
		return sentence(of.capitalize())
	var known := _known(parts)
	for one: Dictionary in parts: # doors say where they lead, papers what is on them
		if one.k in WAYS and one.p.get("leads_to", ""):
			var there: String = MapCodec.leads(one)
			var number: String = Building.ROOMS[there][0] if Building.ROOMS.has(there) else there.trim_prefix("apt_").replace("_", " ")
			return "%s, to %s" % [known.get("label", "Way"), number]
		if one.k == "note" and one.p.get("title", ""):
			return "Note: %s" % one.p.title
		if one.k == "stash" and one.p.get("on_floor", false) and one.p.get("holds", {}).get("list", []):
			return " and ".join(one.p.holds.list.map(func(id: String) -> String: return Item.new(id).title()))
		if one.k == "litter":
			return sentence(Litter.KINDS.get(one.p.get("kind", "paper"), ["rubbish"])[0])
		if one.k == "Marker2D" and parts.size() == 1:
			return "Spot: " + (one.n as String).capitalize().to_lower()
	return known.get("label", sentence((main_of(parts).n as String).capitalize()))


static func sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1).to_lower()


static func category_of(data: Dictionary, of: String) -> String:
	var parts := parts_of(data, of)
	return _known(parts).get("category", "") if parts else ""


## What the catalogue says about a thing that came from an old place: by the piece it was, its picture or its kind.
static func _known(parts: Array) -> Dictionary:
	_read()
	for one: Dictionary in parts:
		if one.has("piece") and _by_id.has(one.piece):
			return _by_id[one.piece]
	var main := main_of(parts)
	if _by_art.has(art_of(main)):
		return _by_id[_by_art[art_of(main)]]
	return _all.kinds.get(main.k, {})


# --- the words for what can be changed ---

## What an exported property is called for people, or "" when it is nothing for them.
static func label_of_property(kind: String, property: String) -> String:
	return _about(kind, property).get("label", "")


## What it can be set to: [{value, label}], or [] when anything goes.
static func choices(kind: String, property: String) -> Array:
	var from: Variant = _about(kind, property).get("choices", [])
	if from is Array:
		return from.map(func(one: Dictionary) -> Dictionary: return {value = int(one.value) if one.value is float else one.value, label = one.label})
	match from:
		"items": # every item there is, by name
			var all := Item.ALL.keys().map(func(id: String) -> Dictionary: return {value = id, label = Item.ALL[id].name})
			all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.label < b.label)
			return all
		"items or none":
			return [{value = "", label = "Nothing"}] + choices("stash", "holds")
		"litter":
			return Litter.KINDS.keys().map(func(id: String) -> Dictionary: return {value = id, label = sentence(Litter.KINDS[id][0])})
	return []


## How it is best shown: "text", "long", "list", "items", "number", "yes", "color", "place", "spot", "lights" or "choice".
static func way_to_edit(kind: String, property: String) -> String:
	return _about(kind, property).get("shown", "")


static func _about(kind: String, property: String) -> Dictionary:
	var all: Dictionary = _read().properties
	return all.get(kind, {}).get(property, all.any.get(property, {}))


## All that is worth changing on a kind, in the order in which it is shown.
static func properties_of(kind: String) -> Array:
	var has := MapCodec.defaults(kind)
	var all: Dictionary = _read().properties
	return (all.get(kind, {}).keys() + all.any.keys()).filter(func(called: String) -> bool: return has.has(called) and label_of_property(kind, called) != "")


# --- pictures of the pieces ---

static func _image_of(path: String) -> Image:
	if not _images.has(path):
		var picture := MapCodec.picture(path)
		var image := picture.get_image() if picture else null
		if image:
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
		_images[path] = image
	return _images[path]


static func _size_of(path: String) -> Vector2:
	var image := _image_of(path)
	return Vector2(image.get_size()) if image else Vector2(16, 16)


## A picture of a piece in its real size, put together from its parts.
static func picture(id: String) -> Texture2D:
	if not _pictures.has(id):
		var from := piece(id)
		_pictures[id] = ImageTexture.create_from_image(image_of(from.nodes)) if from else null
	return _pictures[id]


## A picture of the map's own was changed or taken away.
static func forget_own() -> void:
	for all: Dictionary in [_pictures, _images]:
		for path: String in all.keys():
			if path.begins_with("own:"):
				all.erase(path)


static func image_of(nodes: Array) -> Image:
	var drawn := nodes.filter(func(one: Dictionary) -> bool: return art_of(one) and one.p.get("visible", true) and one.p.get("visibility_layer", 1.0) != 4.0)
	var box := Rect2()
	var spots := {}
	for one: Dictionary in drawn:
		var at := box_of(one)
		if one.has("in"): # measured from what it hangs under
			for above: Dictionary in nodes:
				if above.n == (one["in"] as String).get_slice("/", 0):
					at.position += MapCodec.place_of(above)
		spots[one] = at
		box = at if not box.has_area() else box.merge(at)
	if not box.has_area():
		return _symbol(nodes)
	var image := Image.create_empty(ceili(box.size.x), ceili(box.size.y), false, Image.FORMAT_RGBA8)
	for one: Dictionary in drawn:
		var part := _image_of(one.p.texture.art)
		if part:
			image.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i((spots[one].position - box.position).round()))
	return image


## For what has no picture of its own: a small sign for each kind, in the color of its light if it has one.
static func _symbol(nodes: Array) -> Image:
	var main := main_of(nodes)
	var known: Dictionary = _read().kinds.get(main.k, {})
	if main.k == "stash" and main.p.get("on_floor", false):
		for id: String in main.p.get("holds", {}).get("list", []):
			var lies := Item.new(id).floor_picture()
			if lies:
				return lies.get_image()
	if main.k == "litter":
		return _image_of("res://art/litter_%s.png" % main.p.get("kind", "paper"))
	if known.get("art", ""):
		return _image_of("res://art/%s.png" % known.art)
	var image := Image.create_empty(SYMBOL, SYMBOL, false, Image.FORMAT_RGBA8)
	var ink := Color("9fb0b6")
	if main.p.has("color"):
		ink = MapCodec.to_value(main.p.color)
	match known.get("symbol", "dot"):
		"lamp": # light that falls down
			image.fill_rect(Rect2i(9, 3, 10, 3), Color("cdcfcd"))
			for y in range(7, 26):
				var half := 4 + (y - 7) / 2
				image.fill_rect(Rect2i(14 - half, y, half * 2, 1), Color(ink, 0.75 - 0.03 * (y - 7)))
		"glow":
			for ring in 4:
				var half := 13 - ring * 3
				image.fill_rect(Rect2i(14 - half, 14 - half / 2, half * 2, half), Color(ink, 0.2 + ring * 0.25))
				image.fill_rect(Rect2i(14 - half / 2, 14 - half, half, half * 2), Color(ink, 0.2 + ring * 0.25))
		"strip": image.fill_rect(Rect2i(2, 20, 24, 3), ink)
		"door":
			_frame(image, Rect2i(8, 2, 12, 24), ink)
			image.fill_rect(Rect2i(16, 14, 2, 2), ink)
		"way": # an arrow into something
			image.fill_rect(Rect2i(4, 12, 13, 4), ink)
			for i in 7:
				image.fill_rect(Rect2i(16 + i, 7 + i, 1, 14 - i * 2), ink)
		"spot": # somebody stands here
			image.fill_rect(Rect2i(12, 5, 4, 4), ink)
			image.fill_rect(Rect2i(11, 10, 6, 8), ink)
			image.fill_rect(Rect2i(6, 21, 16, 2), ink)
		"text":
			for y: int in [7, 12, 17]:
				image.fill_rect(Rect2i(5, y, 18 if y < 17 else 11, 2), ink)
		"window":
			_frame(image, Rect2i(3, 5, 22, 17), ink)
			image.fill_rect(Rect2i(13, 5, 2, 17), ink)
		"eye":
			image.fill_rect(Rect2i(6, 12, 16, 5), ink)
			image.fill_rect(Rect2i(9, 10, 10, 9), ink)
			image.fill_rect(Rect2i(12, 12, 4, 5), Color("1a1d22"))
		"box":
			_frame(image, Rect2i(4, 9, 20, 14), ink)
			image.fill_rect(Rect2i(12, 14, 4, 3), ink)
		"water":
			for y: int in [18, 22]:
				for x in range(3, 25):
					image.set_pixel(x, y + (x / 3) % 2, ink)
			image.fill_rect(Rect2i(13, 5, 2, 9), ink)
		"danger":
			for y in 16:
				image.fill_rect(Rect2i(14 - y * 11 / 16 - 1, 5 + y, 2 * (y * 11 / 16) + 2, 1), ink)
			image.fill_rect(Rect2i(13, 10, 2, 6), Color("1a1d22"))
			image.fill_rect(Rect2i(13, 18, 2, 2), Color("1a1d22"))
		"plate":
			_frame(image, Rect2i(9, 7, 10, 14), ink)
			image.fill_rect(Rect2i(13, 11, 2, 6), ink)
		_: image.fill_rect(Rect2i(10, 10, 8, 8), ink)
	return image


static func _frame(image: Image, box: Rect2i, ink: Color) -> void:
	image.fill_rect(Rect2i(box.position, Vector2i(box.size.x, 2)), ink)
	image.fill_rect(Rect2i(box.position + Vector2i(0, box.size.y - 2), Vector2i(box.size.x, 2)), ink)
	image.fill_rect(Rect2i(box.position, Vector2i(2, box.size.y)), ink)
	image.fill_rect(Rect2i(box.position + Vector2i(box.size.x - 2, 0), Vector2i(2, box.size.y)), ink)
