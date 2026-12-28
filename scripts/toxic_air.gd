class_name ToxicAir
extends RefCounted
## Air that nobody should breathe: from the map, from a cloud of gas (GasCloud), and from bodies (CorpseGas). It takes health and
## sanity. A mask keeps it out for a while: `air` in Item.ALL is how much and for how many seconds. A gas mask takes new
## filters. This is about the survivor; Breathing does the same for everybody else.
##
## It has three levels. Any cloth over the mouth is enough for level 1. In level 2 each mask is as good as its `air` says.
## In level 3 only a gas mask helps.

## How bad it is, by place.
const PLACES := {"apt_2408": 1.0}
## Lost each second without a mask.
const HEALTH := 0.008
## So many times that, by level.
const SEVERITY := [0.0, 0.1, 1.0, 2.0]
## Level 1 makes weak and does not kill: health stops here. Neither does air that got worse while one slept.
const SPARES := 0.4
const SPARES_SLEEPER := 0.15
## How fast a mask is used up, by level, compared to its seconds.
const WEARS := [0.0, 0.1, 1.0, 1.5]
## In level 3: what is left of any other mask.
const LEAKS := 0.35
const SANITY := 0.005
const HAZE := 1.5
## Smoke in the light, by level.
const HAZES := [0.0, 0.7, 1.3, 2.0]
const COUGHS := Vector2(5.0, 9.0)
const COUGH_LOUD := 0.4
## An open wound that nobody cleaned: so many hours pass for it with every second in there.
const SICKENS := 0.2
const FIRST_WORDS := ["", "That smell. Somebody has been dead for a while.", "The air in here burns.", "I can't breathe this. Not without a gas mask."]
const MASKED_WORDS := ["", "I can smell it through the mask.", "I can smell it through the mask.", "It comes right through. This takes a gas mask."]

var gas := CorpseGas.new()
var breathing := Breathing.new()

var _was := ""
var _to_cough := 3.0
var _warned := false
## The worst level that they have said something about here.
var _told := 0


static func at(path: String) -> float:
	return GameMap.air(Building.short(path))


func setup(game: Game) -> void:
	gas.setup(game)
	breathing.setup(game, self)


## The level in the whole of a place.
func level_in(path: String) -> int:
	return maxi(gas.level_in(path), ceili(at(path) * 2.0 - 0.001))


func level_at(level: Level, x: float) -> int:
	var cloud := level.get_node_or_null("GasCloud") as GasCloud
	return maxi(level_in(level.scene_file_path), 2 if cloud and cloud.at(x) > 0.0 else 0)


## How bad the air is there right now, with everything that happened since the game began: 1 is level 2 at its worst.
func now_at(level: Level, x: float) -> float:
	var thick: float = gas.thick.get(level.scene_file_path, 0.0)
	var bad := maxf(at(level.scene_file_path), lerpf(SEVERITY[int(thick)], SEVERITY[mini(int(thick) + 1, 3)], fposmod(thick, 1.0)))
	var cloud := level.get_node_or_null("GasCloud") as GasCloud
	return maxf(bad, cloud.at(x)) if cloud else bad


## Everywhere, and for everybody but the survivor. Alife calls it, seen or not.
func run(game: Game, delta: float) -> void:
	gas.run(game.traces.now())
	breathing.run(delta)


func pass_hours(game: Game, hours: float) -> void:
	gas.run(game.traces.now() - game.board.behind + hours)
	breathing.pass_hours(hours)


func to_save() -> Dictionary:
	return gas.to_save().merged({breathing = breathing.to_save()})


func from_save(kept: Dictionary) -> void:
	breathing.from_save(kept.get("breathing", {}))
	gas.from_save(kept)


## The share that a mask keeps out in air of that level. `mask` is an id of Item.ALL, or "" for a bare face.
static func keeps_out(mask: String, level: int) -> float:
	var air: Array = Item.ALL.get(mask, {}).get("air", [])
	if air.is_empty():
		return 0.0
	if level <= 1:
		return 1.0
	return air[0] if level == 2 or takes_filters(mask) else air[0] * LEAKS


static func takes_filters(mask: String) -> bool:
	return mask == "gas_mask" or Item.ALL.get(mask, {}).get("whole_outfit", false)


## The share that the mask on the face keeps out right now.
static func kept_out(inventory: Inventory, level := 2) -> float:
	var mask := inventory.wearing("face")
	return keeps_out(mask.id, level) if mask and mask.air > 0.0 else 0.0


func update(game: Game, delta: float) -> void:
	var path := game.level.scene_file_path
	var bad := now_at(game.level, game.survivor.world_x)
	var level := level_at(game.level, game.survivor.world_x)
	GasHaze.show_in(game, gas.thick.get(path, 0.0))
	if path != _was:
		_was = path
		_to_cough = 2.5
		_warned = false
		_told = 0
	if bad > 0.04 and level > _told and not game.is_between_places():
		_told = level
		if game.level.has_node("GasCloud") and level_in(path) < 2:
			game.say(GasCloud.WORDS)
		else:
			game.say(FIRST_WORDS[level] if kept_out(game.inventory, level) == 0.0 else ("The filter holds." if level == 3 and kept_out(game.inventory, 3) > 0.8 else MASKED_WORDS[level]))
	if bad <= 0.0 or game.is_between_places():
		return
	var mask := game.inventory.wearing("face")
	if mask and mask.air > 0.0:
		mask.air = maxf(0.0, mask.air - WEARS[level] * delta / float(Item.ALL[mask.id].air[1]))
		if mask.air < 0.2 and not _warned:
			_warned = true
			game.say("The filter is nearly full." if mask.id == "gas_mask" or mask.is_outfit() else "It is coming through the mask.")
		if mask.air == 0.0:
			_change_filter(game, mask)
	var gets_in := bad * (1.0 - kept_out(game.inventory, level))
	if gets_in <= 0.0:
		return
	_take(game, gets_in * delta, SPARES if level == 1 else 0.0)
	for injury: Body.Injury in game.needs.body.injuries:
		if not injury.is_treated():
			injury.hours += SICKENS * gets_in * delta
	_to_cough -= delta * gets_in
	if _to_cough <= 0.0:
		_to_cough = randf_range(COUGHS.x, COUGHS.y)
		game.sounds.play("cough" if game.sounds.has_sound("cough") else "breath_out", game, game.survivor.world_x, 0.6)
		game.be_heard(game.survivor.position, COUGH_LOUD)


func _take(game: Game, much: float, spares: float) -> void:
	var health := minf(HEALTH * much, maxf(0.0, game.needs.levels.health - spares))
	game.needs.bloodless += health
	if health > 0.0 and game.needs.levels.health - health <= Needs.VERY_LOW: # what they die of, if they do
		game.event_log.hurt(game.survivor, "gas")
	game.needs.take({"health": -health, "sanity": -SANITY * much})


## Hours of sleep in bad air, with whatever was over the mouth.
func sleep(game: Game, hours: float) -> void:
	var level := level_at(game.level, game.survivor.world_x)
	if level == 0:
		return
	var seconds := hours * game.clock.seconds_per_hour
	var mask := game.inventory.wearing("face")
	var without := seconds
	if mask and Item.ALL[mask.id].has("air") and mask.air > 0.0:
		var lasts: float = mask.air * Item.ALL[mask.id].air[1] / WEARS[level]
		without = seconds - minf(seconds, lasts) * keeps_out(mask.id, level)
		mask.air = maxf(0.0, mask.air - seconds / lasts * mask.air)
	if without > 1.0:
		_take(game, SEVERITY[level] * without, SPARES if level == 1 else SPARES_SLEEPER)
		game.say("My throat burns. I have been breathing this all night.")


func _change_filter(game: Game, mask: Item) -> void:
	var takes := takes_filters(mask.id)
	if takes and game.inventory.has("filter"):
		game.inventory.use_up("filter")
		mask.air = 1.0
		_warned = false
		game.sounds.play("pin_sets", game, game.survivor.world_x, 0.4)
		game.say("A fresh filter.")
	else:
		game.say("That was the last filter." if takes else "This mask does nothing any more.")
