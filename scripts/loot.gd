class_name Loot
extends RefCounted
## What lies elsewhere in every game. Three things are dealt when a game begins, all from its seed, so that a place is
## the same however often it is made: what people with a career left in their flats, what somebody on floor 23 has on them,
## and a light shuffle of ordinary things. Nothing that a way out depends on is ever touched by it, and where the first
## gate could shut somebody in, what opens it is put there: see `needed`.

const KIN := [["beans", "noodles", "beans", "noodles", "water"], ["cloth", "sheet", "cloth", "bandage"],
	["matches", "lighter", "cigarettes", "batteries", "book", "mug", "photo", "alarm_clock", "can", "bottle"]]
## Now and then there is one more.
const MORE := ["cloth", "trash_bag", "trash_bag:2", "batteries", "matches", "can", "bottle", "noodles", "beans", "water", "photo", "book", "scrap_metal", "slat", "electric_scrap", "hand_torch", "penlight", "glow_blue", "glow_pink"]
const CHANGES := 0.2
const GONE := 0.1
const ONE_MORE := 0.2
## Where the building keeps cards for its staff. Two of these have one, and somebody on floor 23 may have a third.
const STAFF := [["laundry_23", "Stash2"], ["apt_2506", "Stash3"], ["storage_24", "Stash4"]]
## What a living resident of floor 23 carries besides their own, one of these.
const CARRIED := ["staff_card", "staff_card", "master_key", "lockpick", "bullets_45:3", "filter"]
## Under the worktop of a kitchen, as `Stash.what` calls it. One stash in every kitchen has one of these names.
const KITCHENS := ["kitchen cabinets", "cabinets"]
## What people behind a door of metal had to lose. So many of these lie in every such flat, and more on the rich floors.
const BEST := ["trauma_kit", "blood_bag", "goggles", "gas_mask", "filter", "p12_magazine:12", "silencer", "bullets_45:6", "shells_12:4", "body_armor", "spark_plug", "mre", "mre", "repair_kit", "power_driver",
	"painkillers", "beta_blockers", "lockpick", "crowbar", "batteries"]
const BEHIND_METAL := 3
const RICH := 5
const RICH_FLOORS := [22, 26]
## How often a kitchen has no knife left, and how often it has two. All others have one. A knife is good for one time.
const NO_KNIFE := 0.15
## How many flats and store rooms have candles in a drawer, and in how many flats one stands about.
const CANDLES := 0.45
const CANDLE_STANDS := 0.2
## Battery lights to set up: how many flats have one in a drawer and which, and the same for rooms for machines, stores and laundry.
const SET_LIGHTS := {"flat": 0.3, "room": 0.45}
const SET_LIGHTS_OF := {"flat": ["puck_light", "puck_light", "lantern", "led_strip_blue", "led_strip_pink", "led_strip_green"], "room": ["work_light", "warning_lamp", "lantern", "puck_light"]}
const TWO_KNIVES := 0.3
## Whoever cooks for a living has more, below the rack: the file of the flat, the stash, how many.
const CHEFS := ["flat_chef", "Stash4", 2]
## So many of the flats of people with a career still have a can opener. With the others in the building that makes one in
## every three or four apartments. At home nothing is missing.
const OPENERS := 0.35
## Where the violet glowsticks are that hurt the Mimic more than any lamp: two were for the party of the students, and one is
## where somebody looked for stains.
const PARTY := ["flat_students", "Stash4", 2]
const STAINS := [["laundry_22", "Stash2"], ["laundry_23", "Stash3"], ["storage_24", "Stash4"]]
## Broken spark plugs lie wherever things lie: how often in a room for machines, stores or laundry, in a flat, and in a hall.
## The same for electrical scrap, a handful at a time: every hall switch takes two pieces.
const BROKEN_IN := {"room": 0.8, "flat": 0.35, "hall": 0.5}
const SCRAP_IN := {"room": 0.7, "flat": 0.3, "hall": 0.4}
const HANDFUL := "electric_scrap:2"
## USB sticks are rare. One always lies somewhere on floor 24, in one of the first places. Where people keep tools there is one now and
## then. The hacker, the gamer and the criminal have their own, see FlatTable.
const STICK_SURE := [["storage_24", "Stash1"], ["storage_24", "Stash3"], ["machine_room", "Stash1"], ["machine_room", "Stash2"], ["apt_2408", "Stash2"]]
const STICK_MAYBE := [["machine_20", "Stash1"], ["machine_21", "Stash1"], ["machine_22", "Stash1"], ["machine_23", "Stash2"], ["machine_25", "Stash2"], ["machine_26", "Stash2"], ["maintenance_22", "Stash1"], ["maintenance_23", "Stash2"]]
const STICK_LUCK := 0.1
## Whose workbench had what opens the gate beside it, before somebody else lived there.
const NEXT_DOOR := "apt_2504"
## The same for a home on floor 21: that door stands open, broken.
const NEXT_DOOR_21 := "apt_2106"
## Everybody finds a pistol early, except for whoever begins with one: the full gun, a box of rounds and an empty magazine to press them into, together in one drawer. For most that
## is next door, whose keycard lies in the hall. Some careers begin elsewhere and have it near there. Nobody else in the building looks for
## guns or rounds, so it waits.
const SIDEARM := ["p12:12", "bullets_45:12", "p12_magazine:0"]
const SIDEARM_AT := {"hacker": ["laundry_23", "Stash1"]}
## Rounds that lie in drawers of each floor, every box behind another door. A convert takes 6 to 14 bullets or 3 to 8 shells, and most misses
## are lost, so this is enough for some of them and never for all.
const ROUNDS := {25: ["bullets_45:6"], 24: ["bullets_45:8", "bullets_45:6", "shells_12:4"], 23: ["bullets_45:8", "bullets_45:6", "shells_12:4"]}
## Not where every shelf is full already, nor in what is left of the Mimic's old nest.
const NO_ROUNDS := ["storage_24", "machine_room", "laundry_23", "apt_2406"]
## A grey uniform hangs in the closet of the soldier on leave in some games, also when that is home. Elsewhere there is none
## but on the soldiers themselves: the file of the flat, the clothes rack, the uniform, and in how many games.
const UNIFORM := ["flat_soldier", "InCloset1", "navy_grey", 0.25]


## Two of the three signal flares from the red locker on the roof were taken long ago. The last one is still up there in every game, and one of
## the two always lies somewhere on these floors: in a flat, or on one of these shelves. On every floor somebody wrote down where, see FlareClue.
const FLARE_FLOORS := [21, 22, 23, 24]
const SHELVES := [["storage_24", "Stash1"], ["laundry_23", "Stash4"], ["storage_22_east", "Stash2"], ["storage_22_north", "Stash5"], ["maintenance_22", "Stash2"], ["machine_21", "Stash1"], ["apt_2408", "Stash2"]]


static func _dice(what: String) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Flats.seed_now, what])
	return dice


## The flat near home that has what one needs first. Nobody else lives in it.
static func next_door() -> String:
	return NEXT_DOOR_21 if Flats.home_door == Flats.HOME_DOOR else NEXT_DOOR


## Everything that is put into places besides what their scenes hold: [place, stash, id].
static func everything() -> Array:
	# What matters comes first: the store rooms are so full of what has no other place that the last things find no room there.
	var found := needed() + sidearm() + flare() + Flats.strays() if GameMap.has_extras() else flare()
	for door: String in Flats.where:
		found.append_array(Flats.gear_in(door))
	var barracks := Flats.door_of(UNIFORM[0])
	if barracks and _dice("uniform").randf() < UNIFORM[3]:
		found.append([barracks + "_closet", UNIFORM[1], UNIFORM[2]])
	if GameMap.has_extras():
		var party := Flats.door_of(PARTY[0])
		for i in PARTY[2] if party else 0:
			found.append([party, PARTY[1], Glowstick.UV])
		found.append(STAINS[_dice("stains").randi_range(0, STAINS.size() - 1)] + [Glowstick.UV])
		var dice := _dice("sticks")
		found.append(STICK_SURE[dice.randi_range(0, STICK_SURE.size() - 1)] + [Item.STICK])
		for spot: Array in STICK_MAYBE:
			if dice.randf() < STICK_LUCK:
				found.append(spot + [Item.STICK])
	return found


## Where the hidden flare lies in this game, as [[place, stash, id]]. [] only in tests and on maps that somebody made.
static func flare() -> Array:
	var dice := _dice("flare")
	if Flats.seed_now == 0 or not GameMap.has_extras():
		return []
	var spots := SHELVES.duplicate()
	for door: String in Flats.where:
		if door != Flats.HOME and Building.ROOMS.has(door) and Building.ROOMS[door][1].get_slice("_", 1).to_int() in FLARE_FLOORS and FlatTable.ALL.has(Flats.where[door]):
			var gear: Array = FlatTable.ALL[Flats.where[door]].gear.filter(func(one: Array) -> bool: return one[0].begins_with("Stash"))
			if gear:
				spots.append([door, gear[dice.randi_range(0, gear.size() - 1)][0]])
	return [spots[dice.randi_range(0, spots.size() - 1)] + ["flare"]]


## [[place, stash, id]] of the pistol that everybody finds early. [] in tests with the usual building and on maps that somebody made.
static func sidearm() -> Array:
	if Flats.seed_now == 0 or not GameMap.has_extras() or Careers.ALL[Careers.chosen].get("pockets", []).any(func(id: String) -> bool: return Guns.ALL.has(id.get_slice(":", 0))):
		return []
	var spot: Array = SIDEARM_AT.get(Careers.chosen, [])
	if spot.is_empty():
		var door := next_door()
		var file: String = Flats.where.get(door, door)
		var spots := [_nightstand(file)]
		if FlatTable.ALL.has(file):
			spots = FlatTable.ALL[file].gear.map(func(one: Array) -> String: return one[0]).filter(func(called: String) -> bool: return called.begins_with("Stash"))
		spot = [door, spots[_dice("sidearm").randi_range(0, spots.size() - 1)]]
	return SIDEARM.map(func(id: String) -> Array: return spot + [id])


## In the flat that is there in most games it is the nightstand.
static func _nightstand(file: String) -> String:
	return "Stash2" if file == NEXT_DOOR else ("KitchenCabinets" if file == Flats.HOME else "Stash1")


## What must be there. Next door is a lockpick or metal for one, on this side of the first gate, and something for the
## intercom at home.
static func needed() -> Array:
	var found := []
	var door := next_door()
	var file: String = Flats.where.get(door, door)
	if file != NEXT_DOOR: # that one has it all on its workbench
		var dice := _dice("next door")
		var spots: Array = FlatTable.ALL[file].gear.map(func(one: Array) -> String: return one[0]).filter(func(called: String) -> bool: return called.begins_with("Stash")) if FlatTable.ALL.has(file) else ["KitchenCabinets"] if file == Flats.HOME else ["Stash1", "Stash2"]
		var spot := func() -> String: return spots[dice.randi_range(0, spots.size() - 1)]
		if dice.randf() < 0.6:
			found.append([door, spot.call(), "lockpick"])
		else:
			found.append_array([[door, spot.call(), "scrap_metal"], [door, spot.call(), "scrap_metal"]])
		found.append_array([[door, spot.call(), "electric_scrap"], [door, spot.call(), "screwdriver"]])
	var without := _dice("staff").randi_range(0, STAFF.size() - 1)
	for i in STAFF.size():
		if i != without:
			found.append(STAFF[i] + ["staff_card"])
	return found


## What somebody on floor 23 has on them, see Civilians.
static func pockets() -> Array:
	var dice := _dice("body")
	var kin: Array = KIN[2]
	return [CARRIED[dice.randi_range(0, CARRIED.size() - 1)], kin[dice.randi_range(0, 3)]]


## Call for a place that was just made, before a save fills it in.
static func lay(level: Level, here: String) -> void:
	if Flats.seed_now != 0 and GameMap.rule("shuffle") and Building.home_of(here) != Flats.HOME:
		_shuffle(level, here)
	for one: Array in everything():
		if one[0] == here:
			Extras.hide(level, one[1], one[2])
	if Building.home_of(here) != Flats.HOME and Flats.file_of(here).begins_with("flat_") and _dice("opener " + here).randf() > OPENERS:
		for node in level.get_children():
			if node is Stash and "can_opener" in node.holds:
				node.holds = PackedStringArray(Array(node.holds).filter(func(id: String) -> bool: return id != "can_opener"))
	if GameMap.has_extras():
		_lay_knives(level, here)
		_lay_candles(level, here)
		_lay_set_lights(level, here)
		_lay_best(level, here)
		_lay_parts(level, here)
		_lay_rounds(level, here)


static func _shuffle(level: Level, here: String) -> void:
	for node in level.get_children():
		var stash := node as Stash
		if stash == null or stash is Corpse or stash.on_floor:
			continue
		var dice := _dice("%s %s" % [Flats.file_of(here), stash.name])
		var now := PackedStringArray()
		for id in stash.holds:
			if id == "book":
				id = titled(dice)
			var luck := dice.randf()
			var kin := _kin_of("book" if id.begins_with("book:") else id)
			if kin.is_empty() or luck > CHANGES + GONE:
				now.append(id)
			elif luck < CHANGES:
				now.append(_named(kin[dice.randi_range(0, kin.size() - 1)], dice))
		if dice.randf() < ONE_MORE:
			now.append(_named(MORE[dice.randi_range(0, MORE.size() - 1)], dice))
		stash.holds = now


## In drawers and cupboards, never in the open, and no two of the same kind but food.
static func _lay_best(level: Level, here: String) -> void:
	if Flats.seed_now == 0 or here == Flats.HOME or not Building.is_apartment(here) or not Building.is_metal(here):
		return
	var spots := level.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and node.holds.size() < Stash.SPOTS)
	if spots.is_empty():
		return
	var dice := _dice("best " + here)
	var left := BEST.duplicate()
	for i in RICH if int(level.floor_number) in RICH_FLOORS else BEHIND_METAL:
		Extras.hide(level, spots[dice.randi_range(0, spots.size() - 1)].name, left.pop_at(dice.randi_range(0, left.size() - 1)))


## Which doors of a floor have some is dealt for all of them at once.
static func _lay_rounds(level: Level, here: String) -> void:
	var number := int(level.floor_number)
	if Flats.seed_now == 0 or not ROUNDS.has(number) or not Building.ROOMS.has(here) or here == Flats.HOME:
		return
	var doors := Building.ROOMS.keys().filter(func(room: String) -> bool: return room != Flats.HOME and not room in NO_ROUNDS and Building.ROOMS[room][1] in Building.HALLS[number])
	doors.sort()
	var dice := _dice("rounds %d" % number)
	for id: String in ROUNDS[number]:
		var door: String = doors.pop_at(dice.randi_range(0, doors.size() - 1))
		if door != here:
			continue
		var spots := level.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and node.holds.size() < Stash.SPOTS and not ("cabinet" in node.what and Camp.is_bathroom(level, node.position.x))) # those are filled anew
		if spots:
			Extras.hide(level, spots[_dice("rounds " + here).randi_range(0, spots.size() - 1)].name, id)


static func _lay_parts(level: Level, here: String) -> void:
	if Flats.seed_now == 0 or here == Flats.HOME or here.ends_with("_closet"):
		return
	_lay_part(level, here, "broken ", BROKEN_IN, Plugs.BROKEN)
	_lay_part(level, here, "handful ", SCRAP_IN, HANDFUL)


static func _lay_part(level: Level, here: String, name_of: String, how_often: Dictionary, what: String) -> void:
	var dice := _dice(name_of + here)
	if dice.randf() >= how_often["hall" if here.begins_with("hall") else ("flat" if Building.is_apartment(here) else "room")]:
		return
	var spots := level.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and node.holds.size() < Stash.SPOTS)
	if spots:
		Extras.hide(level, spots[dice.randi_range(0, spots.size() - 1)].name, what)


## Knives in the kitchen. At home there is always one.
## In drawers of some flats and store rooms, and now and then one that somebody left standing on the floor.
static func _lay_candles(level: Level, here: String) -> void:
	if here == Flats.HOME or here.ends_with("_up") or Building.is_duct(Building.place(here)) or here.begins_with("stairs") or here.begins_with("hall") or here.begins_with("roof"):
		return
	var dice := _dice("candles " + here)
	var drawers := level.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and node.holds.size() < Stash.SPOTS)
	if drawers and dice.randf() < CANDLES:
		for i in dice.randi_range(1, 2):
			var drawer: Stash = drawers[dice.randi_range(0, drawers.size() - 1)]
			if drawer.holds.size() < Stash.SPOTS:
				drawer.holds.append(Candle.ID)
	if Building.is_apartment(here) and dice.randf() < CANDLE_STANDS:
		Stash.drop(level, Item.new("%s:%.1f" % [Candle.ID, dice.randf_range(6.0, 20.0)]), dice.randf_range(level.walk_from + 120.0, level.walk_to - 120.0))


## How full its batteries are is luck.
static func _lay_set_lights(level: Level, here: String) -> void:
	if here.ends_with("_up") or Building.is_duct(Building.place(here)) or here.begins_with("stairs") or here.begins_with("hall") or here.begins_with("roof"):
		return
	var dice := _dice("set lights " + here)
	var sort := "flat" if Building.is_apartment(here) else "room"
	if here == Flats.HOME or dice.randf() >= SET_LIGHTS[sort]:
		return
	var drawers := level.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and node.holds.size() < Stash.SPOTS)
	if drawers:
		var which: Array = SET_LIGHTS_OF[sort]
		(drawers[dice.randi_range(0, drawers.size() - 1)] as Stash).holds.append("%s:%.2f" % [which[dice.randi_range(0, which.size() - 1)], dice.randf_range(0.3, 1.0)])


static func _lay_knives(level: Level, here: String) -> void:
	for node in level.get_children():
		var stash := node as Stash
		if stash and stash.what in KITCHENS:
			var luck := _dice("knives " + Flats.file_of(here)).randf()
			var many := 2 if luck < TWO_KNIVES else (0 if luck > 1.0 - NO_KNIFE and here != Flats.HOME else 1)
			for i in many:
				Extras.hide(level, stash.name, "kitchen_knife")
	if Flats.file_of(here) == CHEFS[0]:
		for i: int in CHEFS[2]:
			Extras.hide(level, CHEFS[1], "kitchen_knife")


## Whoever kept a book in a drawer wanted to look something up in it.
static func titled(dice: RandomNumberGenerator) -> String:
	return "book:" + Stats.BOOKS.keys()[dice.randi_range(0, Stats.BOOKS.size() - 1)]


static func _named(id: String, dice: RandomNumberGenerator) -> String:
	return titled(dice) if id == "book" else id


static func _kin_of(id: String) -> Array:
	for kin: Array in KIN:
		if id in kin:
			return kin
	return []
