class_name Plugs
extends RefCounted
## Spark plugs in the hands of anybody but the survivor: what fits a generator, what can be made to fit, and what one still
## has to find for it.

## Everything that fits, the best first. All of them wear out while the generator runs (Item.PLUG_LASTS).
const FIT := ["spark_plug", "repaired_plug", "makeshift_plug"]
const BROKEN := "broken_plug"
## What it takes to repair a broken one, to make one out of nothing, and to put a generator right that the Mimic wrecked.
const MENDS := {"broken_plug": 1, "electric_scrap": 1}
const MAKES := {"scrap_metal": 2, "electric_scrap": 2}
const WRECK := {"electric_scrap": 2}
## Everything of that kind, for those who look for it.
const PARTS := ["spark_plug", "repaired_plug", "makeshift_plug", "broken_plug", "scrap_metal", "electric_scrap"]


static func fits(item: Item) -> bool:
	return item != null and item.id in FIT


## The one that would go in next, or "".
static func own(one: Civilian) -> String:
	for id: String in FIT:
		if id in one.pack:
			return id
	return ""


static func _has(one: Civilian, what: Dictionary) -> bool:
	return what.keys().all(func(id: String) -> bool: return one.pack.count(id) >= what[id])


## Where they get one from: "own", "mends", "makes", or "" when they cannot. `wrecked`: beside what the generator itself needs.
static func source(one: Civilian, wrecked := false) -> String:
	var parts := one.pack.count("electric_scrap") - (WRECK.electric_scrap if wrecked else 0)
	if parts < 0:
		return ""
	if own(one):
		return "own"
	if one.pack.has(BROKEN) and parts >= MENDS.electric_scrap:
		return "mends"
	return "makes" if one.pack.count("scrap_metal") >= MAKES.scrap_metal and parts >= MAKES.electric_scrap else ""


static func _pay(one: Civilian, what: Dictionary) -> void:
	for id: String in what:
		for i: int in what[id]:
			one.loses(id)


## Takes it out of their bag, or what it is made of. Null when there is none after all.
static func spend(one: Civilian, from: String) -> Item:
	match from:
		"own":
			var id := own(one)
			return Item.new(id) if id and one.loses(id) else null
		"mends", "makes":
			var needs: Dictionary = MENDS if from == "mends" else MAKES
			if not _has(one, needs):
				return null
			_pay(one, needs)
			return Item.new("repaired_plug" if from == "mends" else "makeshift_plug")
	return null


## What a wrecked generator takes. False when they do not have it.
static func pay_for_wreck(one: Civilian) -> bool:
	if not _has(one, WRECK):
		return false
	_pay(one, WRECK)
	return true


## Whether somebody who needs one has a use for this thing, on top of what they have. `scrap`: what they need of it besides.
static func wants(one: Civilian, id: String, wrecked := false, more := 0, scrap := 0) -> bool:
	if not id in PARTS:
		return false
	var many := one.pack.count(id) + more
	var has_one := own(one) != ""
	match id:
		"electric_scrap": return many < scrap + (WRECK.electric_scrap if wrecked else 0) + (0 if has_one else (MENDS.electric_scrap if BROKEN in one.pack else MAKES.electric_scrap))
		"scrap_metal": return not has_one and not BROKEN in one.pack and many < MAKES.scrap_metal
	return not has_one and many < 1


## The loudness of a running generator that is left somewhere in the building. Above 0 one hears it there.
static func hum_at(game: Game, number: int, place: String, x: float, ears := 1.0) -> float:
	return reach_of(game, number, place, x, ears) if game.building.is_engine_on(number) else 0.0


## The same, whether it runs or not.
static func reach_of(game: Game, number: int, place: String, x: float, ears := 1.0) -> float:
	var at: Array = Building.GENERATORS.get(number, [])
	return game.building.carry(Building.place(at[0]), at[1], Generator.DRONES, place, x, ears)[0] if at else 0.0
