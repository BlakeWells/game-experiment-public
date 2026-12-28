class_name Stocks
extends RefCounted
## What each faction has, and how that went over time (`game.records.stocks`), for the page Factions of the test console.
## All of it is counted from the real things: what lies in the drawers of their homes, in the boxes at a checkpoint, in the
## helicopter and the gun safe, and what each of them carries. Nothing is made up, and looking changes nothing.
##
## Nobody in the game may ever read any of this, see Records.
##
## A thing that is not in KINDS is not counted, such as clothes and mugs. A new store of a faction needs a line in `of`.

## A curve has this where the faction was not in the building, or nobody of it is alive.
const NONE := -1
const FACTIONS := ["survivors", "military", "police", "bandits"]
const KINDS := {
	"food": ["noodles", "beans", "open_beans", "hot_beans", "hot_noodles", "mre", "burnt_food"],
	"water": ["water"],
	"medical": ["medkit", "trauma_kit", "bandage", "disinfectant", "blood_bag", "painkillers", "splint", "beta_blockers"],
	"rounds": ["shells_12", "bullets_45", "bullets_9mm"],
	"power": ["spark_plug", "repaired_plug", "makeshift_plug", "broken_plug", "electric_scrap", "toolbox", "field_kit", "batteries"],
	"gear": ["shotgun", "mp5", "p12", "silencer", "flashbang", "flare", "body_armor", "police_vest", "gas_mask", "n95", "face_mask", "filter", "goggles", "flashlight", "hand_torch", "heavy_torch", "penlight",
		"glow_green", "glow_orange", "glow_blue", "glow_pink", "glow_uv", "crowbar", "fire_axe", "kitchen_knife", "shiv", "lockpick", "screwdriver", "power_driver", "card_breaker", "master_key", "roof_card",
		"scrap_metal", "rf_module", "slat", "repair_kit", "welder", "receiver", "police_radio", "army_radio", "can_opener", "cigarettes", "matches", "lighter", "motion_sensor", "tripod_camera",
		"puck_light", "led_strip_blue", "led_strip_pink", "led_strip_green", "lantern", "work_light", "warning_lamp", "can_wire"],
}
const CARRIED := "carried"

## By faction and kind: PackedInt32Array, with one value for each point in Records.times.
var curves := {}
## By id, which kind it is.
static var _kinds := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


static func kind_of(id: String) -> String:
	if _kinds.is_empty():
		for kind: String in KINDS:
			for one: String in KINDS[kind]:
				_kinds[one] = kind
	return _kinds.get(id, "")


# --- what they have right now -----------------------------------------------------------------------------------------------------

## Whoever of them lives and is in the building.
func people(faction: String) -> Array:
	return (_game.squad.everybody() + _game.alife.people + _game.squad.guests.all).filter(func(one: Person) -> bool: return one.faction == faction and Behavior.is_there(one))


## {id: {where: how many}}, or nothing when none of them is there. Rounds are counted one by one, also those in magazines and guns.
func of(faction: String) -> Dictionary:
	var all := {}
	var those := people(faction)
	if those.is_empty():
		return all
	for one: Person in those:
		_add_carried(all, one)
	for path: String in _homes(faction):
		for node in _game.place_called(path).get_children():
			if node is Stash and not node is Corpse and not node.on_floor and not node.is_queued_for_deletion():
				_add_stash(all, node, "storage" if faction == Police.SIDE else "at home")
	if faction == "military":
		_add_army(all)
	elif faction == Police.SIDE and _game.alife.get("armory"): # comes with their base
		var safe: Dictionary = _game.alife.get("armory").left
		for gun: String in safe:
			_add(all, Guns.ALL[gun].bullets, safe[gun], "gun safe")
	return all


## By kind, how many of all of it.
func totals(faction: String) -> Dictionary:
	var sums := {}
	for kind: String in KINDS:
		sums[kind] = 0
	var all := of(faction)
	for id: String in all:
		sums[kind_of(id)] += many(all[id])
	return sums


static func many(where: Dictionary) -> int:
	return where.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0)


## Days until they have used up so much food or water, if each of them only takes what a body needs.
func days(faction: String, kind: String, amount: int) -> float:
	var in_an_hour := 0.0
	for one: Person in people(faction):
		in_an_hour += one.needs.wears.get(kind, 1.0) / Needs.ALL[kind].lasts / (Person.RATION if kind == "food" else Person.BOTTLE)
	return amount / in_an_hour / 24.0 if in_an_hour > 0.0 else INF


## Each once, although several groups may live in one, and only those that were ever built.
func _homes(faction: String) -> Array:
	var all := []
	for band: Band in _game.alife.bands:
		var path := band.living.home_path() if band.living else ""
		if path and not path in all and _game.is_loaded(path) and band.members.any(func(one: Folk) -> bool: return one.faction == faction and Behavior.is_there(one)):
			all.append(path)
	return all


static func _add(all: Dictionary, id: String, amount: int, where: String) -> void:
	if amount > 0 and kind_of(id):
		var spots: Dictionary = all.get_or_add(id, {})
		spots[where] = spots.get(where, 0) + amount


## A magazine is what is in it, a gun is a gun and what is in it.
static func _add_item(all: Dictionary, item: Item, where: String) -> void:
	for gun: String in Guns.ALL:
		if item.id in [gun, Guns.ALL[gun].magazine]:
			_add(all, Guns.ALL[gun].bullets, item.rounds, where)
	_add(all, item.id, item.count, where)
	for one: Item in item.inside:
		if one:
			_add_item(all, one, where)


## The same for what is only written down, as in Item.code. No Item is made of it, because that may draw a random number.
static func _add_code(all: Dictionary, code: String, where: String) -> void:
	var id := code.get_slice(":", 0)
	var amount := code.get_slice(":", 1).to_int() if ":" in code else 0
	for gun: String in Guns.ALL:
		if id in [gun, Guns.ALL[gun].magazine]:
			_add(all, Guns.ALL[gun].bullets, amount, where)
	_add(all, id, maxi(1, amount) if Item.STACKS.has(id) else 1, where)


## A drawer that nobody has opened yet only knows what will be in it.
static func _add_stash(all: Dictionary, stash: Stash, where: String) -> void:
	for item: Item in stash.items:
		if item:
			_add_item(all, item, where)
	if not stash._filled:
		for code in stash.holds:
			_add_code(all, code, where)


static func _add_gun(all: Dictionary, gun: String, rounds: int) -> void:
	_add(all, gun, 1, CARRIED)
	_add(all, Guns.ALL[gun].bullets, rounds, CARRIED)


static func _add_carried(all: Dictionary, one: Person) -> void:
	var kit := one.kit
	var counted := []
	if one is Civilian: # real things, and what the kit says about food and water is only their number
		for id: String in one.pack:
			_add_code(all, id, CARRIED)
		counted = ["rations", "water"]
	for what: String in Supplies.ITEMS:
		if not what in counted and what != "magazines":
			_add(all, Supplies.ITEMS[what], kit.get(what, 0), CARRIED)
	for id: String in Toolbox.of_kit(kit):
		_add_code(all, id, CARRIED)
	if one is Folk:
		if one.has_gun():
			_add_gun(all, one.data.gun, kit.rounds + kit.magazines * Folk.GUNS[one.data.gun].holds + kit.get("loose", 0))
		var side: Variant = one.get("side") # the second gun of an officer
		if side is Dictionary and side:
			_add_gun(all, side.gun, side.rounds + side.magazines * Folk.GUNS[side.gun].holds + side.get("loose", 0))
	elif not one is Refugee:
		var gun := "p12" if one is Pilot else "mp5"
		_add_gun(all, gun, kit.rounds + kit.magazines * Guns.holds(gun))


func _add_army(all: Dictionary) -> void:
	var supplies := _game.squad.supplies
	for part: Array in [[supplies.stock, "helicopter"], [supplies.cargo, "Reyes's bag"], [supplies.baggage, "on the move"]]:
		for what: String in part[0]:
			_add_item_of(all, Supplies.ITEMS[what], part[0][what], part[1])
	var camp := Checkpoint.of(_game.squad.rests_on())
	if camp and _game.is_loaded(camp[0]):
		for node in _game.place_called(camp[0]).get_children():
			if node is SupplyBox:
				_add_stash(all, node, "camp")
	if _game.is_loaded(Squad.ROOF):
		var box := _game.place_called(Squad.ROOF).get_node_or_null("Rations") as Stash
		if box:
			_add_stash(all, box, "roof")


static func _add_item_of(all: Dictionary, id: String, amount: int, where: String) -> void:
	if id == Guns.ALL.mp5.magazine:
		_add(all, Guns.ALL.mp5.bullets, amount * Guns.ALL.mp5.holds, where)
	else:
		_add(all, id, amount, where)


# --- over time ---------------------------------------------------------------------------------------------------------------------

## Called by Records for each of its points: this one is number `at`.
func take_point(at: int) -> void:
	for faction: String in FACTIONS:
		var is_there := not people(faction).is_empty()
		var sums := totals(faction)
		var all: Dictionary = curves.get_or_add(faction, {})
		for kind: String in KINDS:
			var one: PackedInt32Array = all.get(kind, PackedInt32Array())
			while one.size() < at: # an older saved game
				one.append(NONE)
			one.append(sums[kind] if is_there else NONE)
			all[kind] = one


func thin_out() -> void:
	for faction: String in curves:
		for kind: String in curves[faction]:
			var fewer := PackedInt32Array()
			for i in range(0, curves[faction][kind].size(), 2):
				fewer.append(curves[faction][kind][i])
			curves[faction][kind] = fewer


## What came in and what went out between two points since that hour: [more, less].
func changes(faction: String, kind: String, from: float) -> Array:
	var times := _game.records.times
	var one: PackedInt32Array = curves.get(faction, {}).get(kind, PackedInt32Array())
	var more := 0
	var less := 0
	for i in range(1, mini(one.size(), times.size())):
		if times[i - 1] >= from and one[i] != NONE and one[i - 1] != NONE:
			more += maxi(0, one[i] - one[i - 1])
			less += maxi(0, one[i - 1] - one[i])
	return [more, less]
