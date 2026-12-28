extends "res://dev/flats.gd"
## Development only: deals the building out 200 times, for every career in turn, and looks whether each game can be
## played: everybody lives behind one door at most, every door can be reached, every stash exists, there is a way
## through the first gate, and what a way out depends on lies somewhere. Nothing is drawn.

const GAMES := 200
## What must lie somewhere, and how many of it.
const MUST := {"p12": 1, "p12_magazine": 1, "bullets_45": 8, "spark_plug": 3, "crowbar": 1, "fire_axe": 1, "escape_key": 1, "key_card": 1, "staff_card": 2, "lockpick": 3, "screwdriver": 1,
	"scrap_metal": 4, "gas_mask": 1, "can_opener": 4, "welder": 1, "welding_mask": 1, "electric_scrap": 4, "beans": 8, "water": 10, "passcode": 1, "sheet": 3}

var _held := {}
var rates := []


func _ready() -> void:
	var met := {}
	var tools := {"lockpick": 0, "scrap_metal": 0}
	var pockets := {}
	var smith := 0
	for i in GAMES:
		var career: String = Careers.PLAYED[i % Careers.PLAYED.size()]
		var from := 1000 + i * 7919
		Careers.begin({chosen = career, seed = from})
		var files := Flats.where.values()
		var wrong := []
		for file: String in files:
			if files.count(file) > 1:
				wrong.append("%s twice" % file)
			met[file] = met.get(file, 0) + 1
		for slot: String in Flats.slots() + [Flats.HOME]:
			if not Flats.where.has(slot) or not ResourceLoader.exists(Flats.file_for(Building.place(slot))):
				wrong.append("nothing behind " + slot)
		for file: String in Flats.FIRST:
			if not file in files:
				wrong.append(file + " is gone")
		smith += int(Flats.where.apt_2504 == "apt_2504")
		var building := Building.new(null)
		var lie := _all_things(wrong)
		var near := {}
		for one: Array in lie:
			if one[0] in [Loot.next_door(), Loot.next_door() + "_closet", Flats.HOME]:
				near[one[2]] = near.get(one[2], 0) + 1
		if near.get("lockpick", 0) < 1 and near.get("scrap_metal", 0) < 2:
			wrong.append("nothing next door that opens a lock: %s" % near)
		tools["lockpick" if near.get("lockpick", 0) else "scrap_metal"] += 1
		var reached := _reach(building)
		var many := {}
		for one: Array in lie:
			if not reached.has(Building.place(one[0])):
				wrong.append("%s cannot be reached" % one[0])
			many[one[2]] = many.get(one[2], 0) + one[3]
		for id: String in MUST:
			if many.get(id, 0) < MUST[id]:
				wrong.append("only %d %s" % [many.get(id, 0), id])
		pockets[Loot.pockets()[0]] = true
		if wrong:
			check("game %d, %s: %s" % [from, career, ", ".join(wrong.slice(0, 6))], false)
	check("%d games can be played; next door a lockpick in %d and metal for one in %d" % [GAMES, tools.lockpick, tools.scrap_metal], bad == 0)
	check("every flat stood somewhere: %s" % [met.keys().size()], met.size() == Careers.ORDER.size() + Flats.FIRST.size() + Flats.neighbours().size() + 1) # and the criminal's
	check("2504 is not always the locksmith (%d of %d)" % [smith, GAMES], smith > 80 and smith < 160)
	check("somebody on floor 23 has something else each time", pockets.size() == 5) # as many different things as Loot.CARRIED has
	var part: float = rates.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / rates.size()
	check("of what somebody owned %d%% is left" % roundi(part * 100.0), part > 0.5 and part < 0.7)
	Careers.begin({chosen = "nurse", seed = 5})
	check("home is behind 2503", Building.ROOMS[Flats.HOME].slice(0, 2) == ["2503", "hallway"])
	Careers.begin({chosen = "nurse", seed = 5, home = Flats.HOME_DOOR})
	check("it can be behind 2103, and 2503 is a door like any other", Building.ROOMS[Flats.HOME].slice(0, 2) == ["2103", "hall_21_north"] and Building.ROOMS.apt_2503.slice(0, 2) == ["2503", "hallway"] and not Building.ROOMS.has("apt_2103"))
	Careers.begin({chosen = "nurse", seed = 5})
	var first := str(Flats.where) + str(Loot.everything())
	Careers.begin({chosen = "nurse", seed = 6})
	var second := str(Flats.where) + str(Loot.everything())
	Careers.begin({chosen = "nurse", seed = 5})
	check("the same seed deals the same, another does not", first == str(Flats.where) + str(Loot.everything()) and first != second)
	Careers.begin(Careers.to_save())
	check("and so does a save", first == str(Flats.where) + str(Loot.everything()))
	var old := Flats.where.duplicate()
	for slot: String in Flats.slots().slice(13):
		old.erase(slot)
	Careers.begin({chosen = "nurse", seed = 5, where = old})
	check("a game from before the lower floors gets people there", Flats.slots().all(func(slot: String) -> bool: return Flats.where.has(slot)) and Flats.where.values().all(func(file: String) -> bool: return Flats.where.values().count(file) == 1) and old.keys().all(func(slot: String) -> bool: return Flats.where[slot] == old[slot]))
	Careers.begin({})
	check("an old game keeps its building, and home behind 2503", Building.ROOMS[Flats.HOME][0] == "2503" and Building.ROOMS.apt_2103[0] == "2103" and not Building.ROOMS.has("apt_2503") and Flats.FIRST.all(func(one: String) -> bool: return Flats.where[one] == one) and Flats.where[Flats.HOME] == Flats.HOME)
	print("WRONG in total: ", bad)
	get_tree().quit()


## Every thing in every place: [place, stash, id, how many].
func _all_things(wrong: Array) -> Array:
	var all := []
	for file in DirAccess.get_files_at("res://scenes"):
		var name := file.get_basename()
		if not name.begins_with("apt_") and not name.begins_with("hall") and not name.begins_with("roof") and not name.begins_with("machine_") and not name.begins_with("site_") and not name in ["office_apartment", "storage_24", "maintenance_23", "laundry_23", "storage_22_north", "storage_22_east", "laundry_22", "maintenance_22", "vending_22", "mailroom_20", "checkpoint_20", "cells_20", "cctv_20", "security_26"] or name == "balcony":
			continue
		if name.begins_with("apt_23") or name.begins_with("flat_"):
			continue
		if Flats.where.has(name) or name.ends_with("_closet") and Flats.where.has(name.trim_suffix("_closet")):
			continue
		_add(all, name, name)
	for slot: String in Flats.where:
		_add(all, slot, Flats.where[slot])
		if ResourceLoader.exists(Building.place(Flats.where[slot] + "_closet")):
			_add(all, slot + "_closet", Flats.where[slot] + "_closet")
	for one: Array in Extras.MASKS + Extras.TIDY + Pistol.LIES:
		var door := Flats.door_of(one[0])
		all.append([door if door else one[0], one[1], one[2].get_slice(":", 0), int(one[2].get_slice(":", 1)) if ":" in one[2] else 1])
	var held := []
	for one: Array in Loot.everything():
		var file := Flats.file_of(one[0])
		if not _in(file).has(one[1]):
			wrong.append("%s has no %s for %s" % [file, one[1], one[2]])
		all.append([one[0], one[1], one[2].get_slice(":", 0), int(one[2].get_slice(":", 1)) if ":" in one[2] else 1])
		held.append(one)
	for slot: String in Flats.slots():
		var about: Dictionary = FlatTable.ALL.get(Flats.where[slot], {})
		if about:
			rates.append(float(Flats.gear_in(slot).size()) / (about.gear.size() + about.kit.size()))
	if Flats.door_of("office_apartment"):
		all.append([Flats.door_of("office_apartment"), "JacketPockets", "passcode", 1])
	else: # its computer is not there either
		all.append(["hallway", "", "passcode", 1])
	return all


func _add(all: Array, place: String, file: String) -> void:
	for stash: String in _in(file):
		for id: String in _in(file)[stash]:
			all.append([place, stash, id, 1])


## What the scene itself holds, by stash. A light shuffle changes only what is in Loot.KIN.
func _in(file: String) -> Dictionary:
	if not _held.has(file):
		var found := {}
		var state := (load(Building.place(file)) as PackedScene).get_state()
		for i in state.get_node_count():
			found[str(state.get_node_name(i))] = []
			for k in state.get_node_property_count(i):
				if state.get_node_property_name(i, k) == &"holds":
					found[str(state.get_node_name(i))] = Array(state.get_node_property_value(i, k))
		_held[file] = found
	return _held[file]


func _reach(building: Building) -> Dictionary:
	var done := {Building.place(Flats.HOME): true}
	var open := [Building.place(Flats.HOME)]
	while open:
		for way: Array in building.ways(open.pop_back()):
			if not done.has(way[0]):
				done[way[0]] = true
				open.append(way[0])
	return done
