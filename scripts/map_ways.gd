class_name MapWays
extends RefCounted
## Asks where a door, a vent or a flight of stairs should lead when it is put down or changed in the map maker, and wires up both
## ends.

const FURNISHED := ["office_apartment", "apt_2501", "apt_2502", "apt_2504", "apt_2506", "apt_2507", "apt_2508", "apt_2401", "apt_2403", "apt_2404", "apt_2406", "apt_2408", "apt_2601", "apt_2602", "apt_2603", "apt_2606",
	"flat_unemployed", "flat_police", "flat_firefighter", "flat_nurse", "flat_maintenance", "flat_guard", "flat_chef", "flat_gamer", "flat_hacker", "flat_retired", "flat_pilot", "flat_soldier", "flat_pest", "flat_courier", "flat_electrician",
	"flat_family", "flat_pianist", "flat_students", "flat_painter", "flat_seamstress", "flat_collector", "flat_hoarder", "flat_gardener", "flat_renovation", "flat_rental", "flat_carer", "flat_criminal", "flat_holdout",
	"machine_room", "machine_26", "machine_25", "machine_23", "machine_22", "machine_21", "machine_20", "storage_24", "laundry_23", "maintenance_23", "storage_22_north", "storage_22_east", "laundry_22", "maintenance_22", "vending_22", "mailroom_20", "checkpoint_20", "cells_20", "cctv_20", "ready_20", "morgue_20", "barracks_20", "guests_20", "wash_20", "security_26"]

var editor: MapEditor


func _init(whose: MapEditor) -> void:
	editor = whose


func _here() -> Dictionary:
	return editor.map.places[editor.place]


func _is_hall(short := editor.place) -> bool:
	return MapLinks.is_hall(GameMap.tables_of(editor.map), short)


## The hall of a place, by its section.
func _hall_of(short: String) -> String:
	var data: Dictionary = editor.map.places.get(short, {})
	if _is_hall(short):
		return short
	for i in 4:
		var up := Building.short(data.get("level", {}).get("section", ""))
		if up == "" or _is_hall(up):
			return up
		data = editor.map.places.get(up, GameMap.original(up) if ResourceLoader.exists(Building.place(up)) else {})
	return ""


## Something was just put down. Returns a line to say, or "".
func settle(nodes: Array) -> String:
	for node: Dictionary in nodes:
		match node.k:
			"room_door", "locked_door", "card_door", "wedged_door":
				if _is_hall():
					if node.n.begins_with("ToStairs"):
						return _stairs_door(nodes)
					ask_door(nodes)
				else:
					return _front_door(nodes)
			"vent":
				return _vent(node)
			"light_switch":
				_find_lamps(node)
			"closet":
				if not node.p.get("bare", false):
					_ask_closet(node)
			"inner_stairs":
				return _storey(node)
			"weak_wall":
				ask_wall(node)
			"escape_window", "army_rope", "high_vent", "roof_door", "exit_door", "floor_door", "duct_riser":
				return "This only works where the building of the game has it."
			"shaft":
				return _shaft(node)
			"lift":
				return "It goes to the other floors with an elevator."
			"generator":
				MapBuilder.rename(_here(), node, "Generator")
			"junction_box":
				MapBuilder.rename(_here(), node, "JunctionBox")
				node.p.plug = true
	return ""


## A door in a hall: whose is it?
func ask_door(door: Array) -> void:
	var map := editor.map
	var hall := editor.place
	var lonely := []
	var tables := GameMap.tables_of(map)
	for short: String in map.places:
		if (short.begins_with("apt_") or short == "office_apartment") and not short.ends_with("_up") and not short.ends_with("_closet") and not tables.rooms.has(short):
			lonely.append({label = MapPlan.name_of(short, map.places[short]), value = ["there", short], note = "on this map, has no door yet"})
	var from := [{label = "A new empty flat", value = ["new", ""]}] + lonely + [{label = "Nothing yet", value = []}]
	for like: String in FURNISHED:
		from.append({label = "Like: " + MapPlan.name_of(like), value = ["new", like], note = "copied from the game"})
	for short: String in map.places:
		if tables.rooms.has(short) and not short in FURNISHED:
			from.append({label = "Like: " + MapPlan.name_of(short, map.places[short]), value = ["mine", short], note = "copied from this map"})
	var door_name: String = MapBuilder.one_of(door, ["room_door", "locked_door", "card_door", "wedged_door"]).n
	editor.asks.pick("What is behind this door?", from, func(what: Array) -> void:
		if what.is_empty():
			return
		editor.remember()
		var data: Dictionary = editor.map.places[hall]
		var node := MapCodec.called(data, door_name)
		if node.is_empty():
			return
		var group := MapBuilder.whole_group(data, node)
		if what[0] == "there":
			var about: Dictionary = editor.map.places[what[1]]
			about.number = about.get("number", what[1].trim_prefix("apt_"))
			MapBuilder.name_door(data, group, what[1], about.number)
			MapBuilder.move_in(editor.map, what[1], hall)
		else:
			var x := MapCodec.place_of(node).x
			MapBuilder.take_out(data, group)
			var made := MapBuilder.add_flat(editor.map, hall, what[1], x, what[0] == "new")
			MapBuilder.keep_door(data, group, made)
		editor.changed(true))


## Inside of a flat: out into its hall.
func _front_door(nodes: Array) -> String:
	var data := _here()
	var hall := _hall_of(editor.place)
	var there: Array = data.nodes.filter(func(node: Dictionary) -> bool: return node.n == "ToHallway" and not node in nodes)
	if there:
		return "There is a front door already. One is all that works."
	for node: Dictionary in nodes:
		if node.k in ["room_door", "locked_door", "card_door", "wedged_door"]:
			MapBuilder.rename(data, node, "ToHallway")
		elif node.k == "Marker2D":
			MapBuilder.rename(data, node, "WayIn")
		elif node.k == "Sprite2D" and MapCatalogue.box_of(node).size.x > 50.0:
			MapBuilder.rename(data, node, "FrontDoor")
	if hall == "":
		return "Put a door for this flat into a hall."
	MapBuilder.move_in(editor.map, editor.place, hall)
	return ""


func _stairs_door(nodes: Array) -> String:
	var number := MapBuilder.number_of(editor.place)
	var short := "stairs_%d" % number
	if GameMap.is_in(editor.map, short):
		if editor.map.places.has(short) and MapLinks.door_to(editor.map.places[short], editor.place) == MapLinks.door_to(editor.map.places[short], editor.place):
			var others: Array = _here().nodes.filter(func(node: Dictionary) -> bool: return MapCodec.leads(node) == short)
			if others:
				return "This floor has its stairs already."
		var data := MapBuilder.edit(editor.map, short)
		for node: Dictionary in nodes:
			if node.k == "room_door":
				node.p.leads_to = Building.place(short)
				node.p.arrive_at = "WayIn"
				for back: Dictionary in data.nodes:
					if back.n == "ToHallway":
						back.p.leads_to = Building.place(editor.place)
						back.p.arrive_at = MapBuilder.one_of(nodes, ["Marker2D"]).n
		return "The stairs of this floor now come out here."
	var x := MapCodec.place_of(MapBuilder.one_of(nodes, ["room_door"])).x
	MapBuilder.take_out(_here(), nodes)
	MapBuilder.add_stairs(editor.map, number, editor.place, x)
	return "New stairs. They join those of the floors above and below."


func _vent(vent: Dictionary) -> String:
	var data := _here()
	var others: Array = data.nodes.filter(func(node: Dictionary) -> bool: return node.k == "vent" and node != vent and node.p.get("kind", "") != "drop")
	var hall := _hall_of(editor.place)
	if others:
		MapBuilder.take_out(data, MapBuilder.whole_group(data, vent))
		return "Each place can only have one vent. Move the one that is there."
	if hall == "" or editor.place.ends_with("_closet") or editor.place.ends_with("_up"):
		MapBuilder.take_out(data, MapBuilder.whole_group(data, vent))
		return "No duct runs behind this place."
	MapBuilder.wire_vent(editor.place, hall, vent)
	return "It opens into the duct behind the hall."


func _shaft(_node: Dictionary) -> String:
	var hall := _hall_of(editor.place)
	var number := MapBuilder.number_of(hall) if hall else 0
	var above := MapBuilder.hall_name(number + 1, MapBuilder.side_of(hall)) if hall else ""
	var tables := GameMap.tables_of(editor.map)
	if above == "" or not MapLinks.is_hall(tables, above) or tables.drops.any(func(drop: Array) -> bool: return drop[0] == editor.place):
		return "" if above and MapLinks.is_hall(tables, above) else "There is no duct above this place."
	var x := MapCodec.place_of(_node).x
	var duct := Building.duct_by(above)
	editor.map.get_or_add("drops", []).append([editor.place, tables.widths.get(duct, 720.0) / 2.0, x, duct])
	return "It comes down from the duct of the floor above."


## The lamps of the same room.
func _find_lamps(switch: Dictionary) -> void:
	if switch.p.get("lights", {}).get("tos", []):
		return
	var data := _here()
	var from := -INF
	var to := INF
	var at := MapCodec.place_of(switch).x
	if data.has("wall") and WallPainter.room_at(data.wall, at) >= 0:
		var room: Dictionary = data.wall.rooms[WallPainter.room_at(data.wall, at)]
		from = room.from
		to = room.to
	var lamps: Array = data.nodes.filter(func(node: Dictionary) -> bool:
		var x := MapCodec.place_of(node).x
		return node.k == "pixel_light" and node.p.get("kind", 0) == PixelLight.Kind.LAMP and x >= from and x <= to)
	switch.p.lights = {tos = lamps.map(func(node: Dictionary) -> String: return "../" + node.n)}


func _ask_closet(closet: Dictionary) -> void:
	var called: String = closet.n
	var short := editor.place
	if short.ends_with("_closet") or GameMap.is_in(editor.map, short + "_closet") or _is_hall():
		return
	editor.asks.pick("What is behind these doors?", [{label = "Just room to hide", value = false}, {label = "A small room to walk into", value = true}], func(yes: bool) -> void:
		if yes:
			editor.remember()
			MapBuilder.add_closet_room(editor.map, short, MapCodec.called(editor.map.places[short], called))
			editor.changed(true))


func _storey(stairs: Dictionary) -> String:
	if editor.place.ends_with("_up"):
		stairs.p.leads_to = Building.place(editor.place.trim_suffix("_up"))
		return ""
	if _is_hall() or GameMap.is_in(editor.map, editor.place + "_up"):
		return "Only one storey fits above a flat, and none above a hall."
	return "A storey above, empty so far. It is in the building view." if MapBuilder.add_storey(editor.map, editor.place, stairs) else ""


## Where a thin wall leads: another flat, which gets the other side of it.
func ask_wall(wall: Dictionary) -> void:
	var called: String = wall.n
	var short := editor.place
	var tables := GameMap.tables_of(editor.map)
	var from := []
	for other: String in tables.rooms:
		if other != short and GameMap.is_in(editor.map, other) and (tables.rooms[other][1] == tables.rooms.get(short, ["", ""])[1] or not tables.rooms.has(short)):
			from.append({label = MapPlan.name_of(other, editor.map.places.get(other, {})), value = other})
	if from.is_empty():
		editor.say("There is no other flat along this hall.")
		return
	editor.asks.pick("Which flat is behind this wall?", from, func(other: String) -> void:
		editor.remember()
		var there := MapBuilder.edit(editor.map, other)
		var here: Dictionary = editor.map.places[short]
		var twin := MapBuilder.one_of(MapBuilder.put(there, "weak_wall", MapBuilder.free_spot(there, 76.0)), ["weak_wall"])
		MapBuilder.join_walls(short, MapCodec.called(here, called), other, twin)
		editor.changed(true)
		editor.say("The other side of it is in %s." % MapPlan.name_of(other, there)))
