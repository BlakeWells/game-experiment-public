class_name SaveGame
extends RefCounted
## The one saved game: what it holds, and how it gets into a file and back.
##
## Places are kept thing by thing, found by their name in the scene, so new rooms and doors need nothing here.
## For a new kind of thing, add what changes about it to KEEPS. If that is not enough, give it
## `to_save() -> Dictionary` and `from_save(kept: Dictionary)`. Things are restored before they enter the tree,
## so before their _ready. What a save does not know, or what no longer exists, is left alone.

const VERSION := 3
const KEEPS := {
	"PixelLight": ["switched_on"],
	"LockedDoor": ["locked", "broken", "_kicked"],
	"SideDoor": ["locked", "bolted", "broken", "is_open", "_kicked"],
	"Gate": ["_shot_up"],
	"Blockade": ["done"],
	"WeakWall": ["done"],
	"Barricade": ["built", "left", "makeshift"],
	"JunctionBox": ["plug", "broken"],
	"Generator": ["has_plug", "running", "plug_id", "plug_hours", "by_others", "wrecked", "repaired", "loosened"],
	"WindowBlinds": ["raised"],
	"SlitWindow": ["is_open"],
	"BalconyDoor": ["opened", "broken"],
	"SwapProp": ["is_open"],
	"Laptop": ["battery"],
	"Safe": ["is_open"],
	"Bed": ["sheets"],
	"Appliance": ["on"],
	"Radio": ["haunted", "silenced_at"],
	"Corpse": ["covered", "left"],
	"Bin": ["bags", "thrown"],
	"Intercom": ["broken", "volume"],
	"Stove": ["food", "_cooked"],
	"Microwave": ["food", "left"],
	"WashingMachine": ["until"],
	"WallCamera": ["broken"],
	"BrokenMachine": ["_is_empty", "_saw_glass"],
	"Hazard": ["noticed", "spent"],
	"Hook": ["_seen"],
}
const INJURY := ["part", "kind", "hours", "done", "healed", "infected", "rag"]
const ITEM := ["room", "air", "charge", "opened", "notes", "bent", "sips", "alarm_at", "alarm_on", "count", "hot_until", "runs", "quiet", "rounds", "bare", "lasts", "whole", "tag", "glows_until", "about", "tuned", "turned", "silenced"]
const MIMIC := ["place", "x", "facing", "heard_x", "heard_in", "sure", "roused", "unrest", "cameras_found", "_floor", "_visit", "_unfinished", "_beaten", "_heals_here", "_broke_off", "_takes_home", "floor_noise", "_interrupted", "_round", "_away", "_trouble", "heat", "learned", "_followed", "_read_to", "_trail_of", "_remembers", "home_known", "home_vent", "home_vent_day", "met", "_after", "knows_food", "hunger_level", "blood_day", "vents_noted", "fury", "_nest_seen", "mood_kept", "meals_moved", "last_meal", "smelled_meal", "hungry_for", "goes_after", "gone_until", "knows", "abilities", "wounds", "wounds_bears", "hurt_until", "bodies_eaten", "escaped_from", "grew_on", "traps", "engines", "_told_about", "calls_kept", "sabotage_kept", "generators_kept", "hunt_kept", "_was_stunned", "_been", "_night", "nest", "has_moved", "_hit_in_hive", "lives_on", "migrates_from", "dens", "turned", "looks_like", "ruse", "ruse_until", "ruse_from", "lies", "glass_shut_until"]

## Tests write somewhere else.
static var file := "user://game.save"
## The game that starts next carries on from this. Empty starts a new one.
static var pending := {}
static var _begun := false


## The start of the program: what was carried over a restart for new files. The saved game is only read once somebody presses
## Continue, so the menu comes up whatever is in it.
static func begin() -> void:
	var carried := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--save="): # for tests
			file = argument.trim_prefix("--save=")
			Settings.file = file + ".cfg"
		elif argument.begins_with("--live="):
			Menu.shown = true
		elif argument.begins_with("--carried="):
			carried = argument.trim_prefix("--carried=")
	if pending or _begun:
		return
	_begun = true
	if carried:
		pending = read(carried)
		forget(carried)
	if pending.is_empty() and Menu.shown:
		pending = read()


## The next game is a new one, whatever is saved.
static func start_new() -> void:
	_begun = true
	pending = {}


static func exists() -> bool:
	return not read().is_empty()


## The new one only takes the place of the old one once it is complete.
static func write(game: Game, to := file) -> bool:
	if game.trading.with: # what lies between the two would belong to nobody
		game.bag_screen.close()
	var out := FileAccess.open(to + ".new", FileAccess.WRITE)
	if out == null:
		return false
	out.store_var(collect(game))
	var fine := out.get_error() == OK
	out.close()
	if not fine or _open(to + ".new").is_empty():
		return false
	if not _open(to).is_empty():
		DirAccess.rename_absolute(to, to + ".old")
	return DirAccess.rename_absolute(to + ".new", to) == OK


## Empty when there is none. If the newest is damaged, the one before it.
static func read(from := file) -> Dictionary:
	var kept := _open(from)
	return kept if kept else _open(from + ".old")


## Before a new game takes its place, the old one is kept under another name, in case it was a mistake.
static func set_aside() -> void:
	if FileAccess.file_exists(file):
		DirAccess.copy_absolute(file, file + ".before")


## Older games and those that were saved by hand, beside the one that is being played.
static func shelf() -> String:
	return file.get_basename() + "_saves"


## Puts a copy of the game that is being played there. The same moment is only kept once.
static func shelve() -> bool:
	var now := read()
	if now.is_empty():
		return false
	for one: Dictionary in shelved():
		if one.day == now.day and is_equal_approx(one.hour, now.hour):
			return true
	DirAccess.make_dir_recursive_absolute(shelf())
	var to := "%s/%s" % [shelf(), Time.get_datetime_string_from_system().replace(":", "-")]
	while FileAccess.file_exists(to + ".save"):
		to += "b"
	return DirAccess.copy_absolute(file if _open(file) else file + ".old", to + ".save") == OK


## The newest first: file, day, hour, place and since when it is there.
static func shelved(most := 99) -> Array:
	var all := []
	if not DirAccess.dir_exists_absolute(shelf()):
		return all
	var names := Array(DirAccess.get_files_at(shelf())).filter(func(called: String) -> bool: return called.ends_with(".save"))
	names.sort()
	names.reverse()
	for called: String in names:
		var from := shelf() + "/" + called
		var kept := _open(from)
		if kept:
			all.append({file = from, day = kept.day, hour = kept.hour, place = kept.place, since = called.left(10) + "  " + called.substr(11, 5).replace("-", ":")})
		if all.size() >= most:
			break
	return all


static func forget(which: String) -> void:
	for end: String in ["", ".old", ".new"]:
		if FileAccess.file_exists(which + end):
			DirAccess.remove_absolute(which + end)


static func _open(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	var source := FileAccess.open(from, FileAccess.READ)
	if source == null or source.get_length() < 8 or source.get_32() != source.get_length() - 4: # cut short, or something else
		return {}
	source.seek(0)
	var kept: Variant = source.get_var()
	if kept is Dictionary and kept.get("version", 0) in [1, 2]:
		_move_in(kept)
	return kept if kept is Dictionary and kept.get("version", 0) == VERSION else {}


## Saves from before the apartments and spark boxes changed keep the survivor and the day, but not what the rooms were like.
static func _move_in(kept: Dictionary) -> void:
	kept.merge({version = VERSION, places = {}, plugs = {}, live = {}, doors = {}, mimic = {away = false}, place = Game.APARTMENT, x = 1290.0}, true)


static func collect(game: Game) -> Dictionary:
	var dangers := game.dangers.to_save()
	var places: Dictionary = game.kept_places.duplicate()
	for path: String in game._places:
		places[path] = keep_place(game._places[path])
	var needs := game.needs
	var walls := game.building
	return {
		version = VERSION, map = GameMap.now, career = Careers.to_save(), day = game.clock.day, hour = game.clock.hour,
		place = game.level.scene_file_path, x = game.survivor.world_x, facing = game.survivor.facing, stains = game.survivor.stains.duplicate(),
		breath = game.survivor.breath, flashlight = game.flashlight.on, water_works = game.water_works, colt = true, blackout = game.blackout.to_save(), mains = game.mains.to_save(),
		levels = needs.levels.duplicate(), bloodless = needs.bloodless, drink = _take(needs.drink, ["blood", "hangover", "_was_drunk"]),
		vitals = _take(needs.vitals, ["eaten", "fatigue", "steps", "run_for"]),
		injuries = needs.body.injuries.map(func(one: Body.Injury) -> Dictionary: return _take(one, INJURY)),
		worn = items_of(game.inventory.worn), hands = items_of(game.inventory.hands), pockets = items_of(game.inventory.pockets),
		knows_picking = Lockpick._knows, no_bodies = not Extras.has_bodies(), cards = true, wallet = true, rang = game.alarms.rang.duplicate(), drowsy = needs.drowsy,
		knows_breath = game.knows_breath, balcony_of = game.balcony_of, ropes = walls.ropes.duplicate(), lift_at = walls.lift_at, chained = walls.chained, escape_shut = walls.escape_shut, exit_shut = walls.exit_shut, floor_22_shut = walls.floor_22_shut, forced = walls.forced.duplicate(), post_shut = walls.post_shut, post_work = walls.post_work, barricade_shut = walls.barricade_shut, barricade_work = walls.barricade_work, worked = walls.worked.duplicate(), hook_up = walls.hook_up, army_rope = walls.army_rope, shaft_rope = walls.shaft_rope, shaft_low = walls.shaft_low, lift_work = walls.lift_work, rope_work = walls.rope_work, camp = walls.camp, checkpoint = walls.checkpoint, ladder_down = walls.ladder_down, hatches = walls.hatches.duplicate(), roof_open = walls.roof_open, signals = game.signals_seen.duplicate(),
		plugs = walls.plugs.duplicate(), live = walls.live.duplicate(), doors = walls.doors.duplicate(), bolted = walls.bolted.duplicate(), shot_out = walls.shot_out.duplicate(), screws = walls.screws.duplicate(true), vents_open = walls.vents_open.duplicate(), vents_sealed = walls.vents_sealed.duplicate(), shafts = walls.shafts.duplicate(), duct_ropes = walls.duct_ropes.duplicate(), padded = walls.padded.duplicate(), known_vents = walls.known_vents.duplicate(), known_shut = walls.known_shut.duplicate(),
		mimic = _take(game.mimic, MIMIC).merged({away = game.mimic.state == Mimic.State.AWAY}),
		squad = game.squad.to_save(), scars = game.bullets.scars.to_save(), converts = game.converts.to_save(), parasites = game.parasites.to_save(), factions = game.factions.to_save(), room_calls = game.room_calls.to_save(), handsets = game.handsets.to_save(), alife = game.alife.to_save(), findings = game.findings.to_save(), events = game.event_log.to_save(), records = game.records.to_save(), board = game.board.to_save(), dangers = dangers, flight = game.flight.to_save(), places = places, carrion = game.carrion.to_save(), foul = game.toxic_air.to_save(), traces = game.traces.to_save(), hauling = game.hauling.to_save(), gadgets = game.gadgets.to_save(), uv_lamps = game.uv_lamps.to_save(), computer = game.computer._desk.to_save(), actions = game.actions.to_save(), said = game.said.duplicate(), heard = game.speech.to_save(), last_slept = game.last_slept.duplicate(), warmth = game.needs.warmth, climate = game.climate.to_save(), numb_for = game.body.numb_for, titles_read = game.titles_read.duplicate(), known_names = game.known_names.duplicate(), visited = game.visited.duplicate(), tried = game.tried.duplicate(), left_notes = game.left_notes.to_save(), pamphlets = game.pamphlets.to_save(), trash = game.trash.to_save(),
	}


## Into a game that has just started and has no places yet.
static func apply(game: Game, kept: Dictionary) -> void:
	game.clock.day = kept.day
	game.clock.hour = kept.hour
	game.story.setup(game.clock) # explosions before this moment are over
	game.water_works = kept.water_works
	game.blackout.from_save(kept.get("blackout", {}))
	game.mains.from_save(kept.get("mains", {}))
	var needs := game.needs
	_fill(needs.levels, kept.levels)
	needs.bloodless = kept.get("bloodless", 0.0)
	_give(needs.drink, kept.drink)
	_give(needs.vitals, kept.vitals)
	needs.body.injuries.clear()
	for one: Dictionary in kept.injuries:
		if Body.KINDS.has(one.kind):
			_give(needs.body.hurt(one.part, one.kind), one)
	game.inventory.worn = items_from(kept.worn, game.inventory.worn.size())
	game.inventory.fasten()
	game.inventory.hands = items_from(kept.hands, game.inventory.hands.size())
	game.inventory.pockets = items_from(kept.pockets, game.inventory.pockets.size())
	game.inventory.clothes_changed.emit()
	Lockpick._knows = kept.knows_picking
	game.knows_breath = kept.get("knows_breath", false) # younger than the first saves
	var walls := game.building
	_fill(walls.live, kept.live)
	_fill(walls.doors, kept.doors)
	# In a game from before, whoever is up there already got there somehow.
	var was_up := Building.short(kept.place) == "roof"
	walls.hook_up = kept.get("hook_up", was_up)
	walls.army_rope = kept.get("army_rope", false)
	walls.shaft_rope = kept.get("shaft_rope", false)
	walls.shaft_low = kept.get("shaft_low", 25)
	walls.lift_work = kept.get("lift_work", 0.0)
	walls.rope_work = kept.get("rope_work", 0.0)
	walls.camp = kept.get("camp", false)
	walls.checkpoint = kept.get("checkpoint", false)
	walls.ladder_down = kept.get("ladder_down", false)
	walls.hatches = kept.get("hatches", {}).duplicate()
	walls.roof_open = kept.get("roof_open", was_up) or walls.is_lift_done() # the elevator used to end on the roof itself
	game.signals_seen = kept.get("signals", {}).duplicate()
	walls.bolted = kept.get("bolted", walls.bolted).duplicate()
	walls.shot_out = kept.get("shot_out", {}).duplicate()
	walls.vents_open.merge(kept.get("vents_open", {}))
	walls.screws.merge(kept.get("screws", {}), true)
	walls.vents_sealed = kept.get("vents_sealed", {}).duplicate()
	walls.padded = kept.get("padded", {}).duplicate()
	walls.shafts = kept.get("shafts", {}).duplicate()
	walls.duct_ropes = kept.get("duct_ropes", {}).duplicate()
	walls.known_vents = kept.get("known_vents", {}).duplicate()
	walls.known_shut = kept.get("known_shut", {}).duplicate()
	walls.ropes = kept.get("ropes", {}).duplicate()
	game.balcony_of = kept.get("balcony_of", game.balcony_of)
	walls.lift_at = kept.get("lift_at", walls.lift_at)
	walls.chained = kept.get("chained", true)
	walls.escape_shut = kept.get("escape_shut", true)
	walls.exit_shut = kept.get("exit_shut", true)
	walls.floor_22_shut = kept.get("floor_22_shut", true)
	walls.forced = kept.get("forced", {}).duplicate()
	walls.post_shut = kept.get("post_shut", false) # the way was free in games from before
	walls.post_work = kept.get("post_work", 0.0)
	walls.barricade_shut = kept.get("barricade_shut", false)
	walls.barricade_work = kept.get("barricade_work", 0.0)
	walls.worked = kept.get("worked", {}).duplicate()
	game.bullets.scars.from_save(kept.get("scars", {}))
	game.kept_places = kept.places
	game.hauling.from_save(kept.get("hauling", {}))
	game.gadgets.from_save(kept.get("gadgets", {}))
	game.set_lights.from_save()
	game.uv_lamps.from_save(kept.get("uv_lamps", {}))
	game.computer._desk.from_save(kept.get("computer", {}))
	game.actions.from_save(kept.get("actions", {}))
	for path: String in kept.places:
		if Flats.exists(path):
			game.place_called(path)
	game.blackout.settle()
	game.alarms.rang = kept.get("rang", {}).duplicate()
	needs.drowsy = kept.get("drowsy", 0.0)
	if not kept.has("cards"):
		Extras.add_late(game)
	if not kept.has("wallet"): # from before there was one
		game.inventory.gather_cards()
	if not kept.has("colt"):
		Pistol.lay_late(game)
	_fill(walls.plugs, kept.plugs)
	for path: String in game._places.keys():
		for node: Node in game._places[path].get_children():
			if node is WeakWall and node.is_open():
				node.opened.emit() # the mimic can use it too
			elif node is Generator:
				node.carry_on(game, path)
	if Flats.exists(kept.place):
		game.resume(kept.place, kept.x)
	else:
		game._enter(Game.APARTMENT, "StartHere")
	game.survivor.facing = kept.facing
	game.survivor.breath = kept.breath
	game.survivor.stains.assign(kept.get("stains", []))
	game.flashlight.on = kept.flashlight
	if kept.has("traces"):
		game.traces.from_save(kept.traces)
		game.said = kept.said.duplicate()
		game.last_slept = kept.get("last_slept", {}).duplicate()
		game.needs.warmth = kept.get("warmth", Needs.FINE)
		game.climate.from_save(kept.get("climate", {}))
		game.body.numb_for = kept.get("numb_for", 0.0)
		game.titles_read = kept.titles_read.duplicate()
	game.known_names = kept.get("known_names", {}).duplicate()
	game.visited.merge(kept.get("visited", {}))
	game.tried.merge(kept.get("tried", {}))
	var bodies: Dictionary = kept.get("carrion", {})
	if bodies.is_empty() and kept.mimic.get("body_in", ""): # younger than the first bodies that it dragged along
		bodies = {"apt_2408:Corpse": {left = 1.0, covered = false, place = kept.mimic.body_in, x = kept.mimic.body_x, pockets = kept.mimic.get("body_kept", {})}}
	game.carrion.from_save(bodies)
	game.toxic_air.from_save(kept.get("foul", {}))
	_wake(game, kept.mimic)
	if kept.has("flight"):
		game.flight.from_save(kept.flight)
	game.squad.from_save(kept.get("squad", {}))
	game.converts.from_save(kept.get("converts", {}))
	game.factions.from_save(kept.get("factions", {}))
	game.room_calls.from_save(kept.get("room_calls", {}))
	game.handsets.from_save(kept.get("handsets", {}))
	game.alife.from_save(kept.get("alife", {}))
	game.parasites.from_save(kept.get("parasites", {})) # some of the people hang in there
	game.findings.from_save(kept.get("findings", {}))
	game.board.from_save(kept.get("board", {}))
	game.dangers.from_save(kept.get("dangers", {}))
	game.left_notes.from_save(kept.get("left_notes", []))
	game.pamphlets.from_save(kept.get("pamphlets", {}))
	game.trash.from_save(kept.get("trash", {}))
	game.speech.from_save(kept.get("heard", []))
	game.event_log.from_save(kept.get("events", {}))
	game.records.from_save(kept.get("records", {}))


## It is where it was, but nobody wakes up in its arms or with it at their heels.
static func _wake(game: Game, kept: Dictionary) -> void:
	var mimic := game.mimic
	var home := {place = mimic.place, x = mimic.x, _floor = mimic._floor}
	_give(mimic, kept)
	if not kept.has("lives_on") and kept.get("nest", ""): # from before it could move to another floor
		mimic.lives_on = game.building.floor_of(mimic.nest)
	if not Flats.exists(mimic.place) or not game.building.knows(mimic.place):
		_give(mimic, home)
	if kept.away:
		return
	mimic.roused = minf(mimic.roused, 0.5)
	mimic._next_walk()
	game._make_room()


static func keep_place(place: Level) -> Dictionary:
	var things := {}
	var heaps := []
	var glass := []
	var here := {}
	var passing := []
	for node in _all(place):
		if node is Closet and node.peek:
			passing.append(node.get_node_or_null(node.peek)) # only on while somebody hides there
	for node in _all(place):
		if node.owner == place:
			var called := str(place.get_path_to(node))
			here[called] = true
			var kept := _keep(node)
			if kept and not node in passing:
				things[called] = kept
		elif node is Stash and node.is_in_group("heaps") and node.get_parent() == place and not node.is_queued_for_deletion():
			heaps.append([node.position.x, node.to_save()])
		elif node is Thrown and node.item: # it will have landed
			if node.item.breaks():
				glass.append(node._to.x)
			else:
				heaps.append([node._to.x, {items = items_of([node.item])}])
		elif node is Shards:
			glass.append(node.position.x)
	return {things = things, heaps = heaps, glass = glass, gone = place.get_meta("names", []).filter(func(called: String) -> bool: return not here.has(called))}


## Call for every place that was just made, before anything listens to it. Without `kept` it stays new.
static func restore_place(place: Level, kept: Dictionary) -> void:
	place.set_meta("names", _all(place).filter(func(node: Node) -> bool: return node is Interactable and (node.owner == place or not node.is_in_group("heaps"))).map(func(node: Node) -> String: return str(place.get_path_to(node))))
	if kept.is_empty():
		return
	for called: String in kept.gone:
		var node := place.get_node_or_null(called)
		if node is Hook and node.picture:
			(node.get_node(node.picture) as CanvasItem).visible = false
		if node:
			node.free()
	for called: String in kept.things:
		var node := place.get_node_or_null(called)
		if node:
			_give(node, kept.things[called])
			if node.has_method("from_save"):
				node.from_save(kept.things[called])
	for node in place.get_children(): # what lay there at the start is among those that were kept, if it still lies there
		if node.is_in_group("heaps") and node.owner != place:
			node.free()
	for heap: Array in kept.heaps:
		Stash.heap_at(place, heap[0], 0.0).from_save(heap[1])
	for x: float in kept.glass:
		var shards := Shards.new()
		shards.position = Vector2(x, Stash.FLOOR - (place as Level).height_at(x))
		place.add_child(shards)


static func _all(place: Level) -> Array[Node]:
	return place.find_children("*", "Node", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


static func _keep(node: Node) -> Dictionary:
	if node is PixelLight and node.kind == PixelLight.Kind.DOOR_GAP: # it follows from the lamps behind the door
		return {}
	var kept := {}
	var script := node.get_script() as Script
	while script:
		kept.merge(_take(node, KEEPS.get(script.get_global_name(), [])))
		script = script.get_base_script()
	if node.has_method("to_save"):
		kept.merge(node.to_save())
	return kept


static func _take(from: Object, names: Array) -> Dictionary:
	var kept := {}
	for called: String in names:
		var value: Variant = from.get(called)
		kept[called] = value.duplicate(true) if value is Array or value is Dictionary else value
	return kept


## Only what the thing still has, and only if it is still the same kind of value.
static func _give(to: Object, kept: Dictionary) -> void:
	for called: String in kept:
		var now: Variant = to.get(called)
		if now is Array and kept[called] is Array:
			now.assign(kept[called])
		elif typeof(now) == typeof(kept[called]):
			to.set(called, kept[called])


static func _fill(to: Dictionary, kept: Dictionary) -> void:
	for called: Variant in kept:
		if to.has(called):
			to[called] = kept[called]


static func items_of(list: Array) -> Array:
	return list.map(func(item: Item) -> Variant:
		return null if item == null else _take(item, ITEM).merged({id = item.id, inside = items_of(item.inside)}))


static func items_from(kept: Array, spots: int) -> Array:
	var list := []
	list.resize(spots)
	for i in mini(kept.size(), spots):
		if kept[i] and Item.ALL.has(str(Item.NOW.get(kept[i].id, kept[i].id)).get_slice(":", 0)):
			var item := Item.new(kept[i].id)
			_give(item, kept[i].merged({id = item.id, inside = items_from(kept[i].inside, maxi(kept[i].inside.size(), item.inside.size()))}, true))
			if item.charge < 0.0: # guns had no lights once
				item.charge = Item.ALL[item.id].get("charge", -1.0)
			list[i] = item
	return list
