class_name Trash
extends RefCounted
## What people leave on the floor, and what happens when they step on it: `game.trash`. Whoever eats or drinks holds on to the can or the
## bottle for some minutes (`memory.trash`) and then lets it fall where they are, or throws it into a bin if they live where there is
## one. Each piece is a Litter like those that lie there from the start. It is kept here, not with the place, so that people can drop
## something where nobody looks.
##
## Everybody who does not sneak sets off litter, glass, shards and wires, the Mimic too. The survivor's own feet are in Litter,
## BrokenGlass and Tripwire.

## What is left of a meal, by the id of the food. Soldiers count only rations.
const LEFT_OF := {"beans": "can", "open_beans": "can", "hot_beans": "can", "noodles": "cup", "hot_noodles": "cup", "mre": "bag", "rations": "bag", "water": "bottle"}
## Game minutes until somebody lets go of it (the designer: 5 to 20).
const HOLDS := Vector2(5.0, 20.0)
const MOST_CARRIED := 8
## No more dropped pieces than this in one place and in the whole building. The oldest goes first, where nobody looks.
const MOST_HERE := 14
const MOST := 160
## Game hours that they wait to get to the bin of their home, and from which on nobody knows any more where exactly it fell.
const WAITS_FOR_BIN := 3.0
const LONG_AGO := 0.5
## This careful, and nobody throws anything on their own floor.
const TIDY := 0.6
const APART := 13.0
const FALLS := 0.1
## Where the kitchen of the police has its bin, as long as the room has none of its own.
const BINS := {"checkpoint_20_up": 438.0}
const BIN_FOOT := 300.0
const IN_REACH := 44.0

const EVERY := 0.2
## Who gets further than this in between went through a door.
const JUMPS := 90.0
## How often a foot comes down on a piece on the way, at a walk and at a run.
const LANDS := Vector2(0.6, 0.85)
## So much less often for the most careful one, where they can see the floor.
const LOOKS_DOWN := 0.7
const SHARDS_LOUD := 0.22

## For each place: {kind, hour, by, at, steps, mark, trodden_at, trodden_side}, the oldest first.
var all := {}
var _was := {}
var _to_crack := {}
var _bins := {}
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Every frame, also while the survivor only watches.
func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var since := EVERY - _wait
	_wait = EVERY
	var now := {}
	for who: Object in Behavior.everybody(_game):
		var id := who.get_instance_id()
		var before: Array = _was.get(id, [])
		now[id] = [who.place, who.x]
		if before and before[0] == who.place and before[1] != who.x and absf(who.x - before[1]) < JUMPS and not Building.is_duct(who.place) and _game.is_loaded(who.place):
			_walks(who, before[1], absf(who.x - before[1]) / since)
		if who is Person and who.memory.get("trash", []):
			_minds(who)
	_was = now


# --- letting go of it -------------------------------------------------------------------------------------------------------

## They have eaten or drunk something.
func holds(one: Person, food: String) -> void:
	takes(one, LEFT_OF.get(food, "box"))


## `picked_up` for what they took off the floor: they never let that fall at home again.
func takes(one: Person, kind: String, picked_up := false) -> void:
	var carried: Array = one.memory.get_or_add("trash", [])
	carried.append([kind, _game.traces.now() + (0.0 if picked_up else randf_range(HOLDS.x, HOLDS.y) / 60.0), picked_up])
	if carried.size() > MOST_CARRIED:
		carried.pop_front()


## What they have on them and want to be rid of.
func due(one: Person) -> Array:
	return one.memory.get("trash", []).filter(func(piece: Array) -> bool: return piece[1] <= _game.traces.now())


func _minds(one: Person) -> void:
	var ready := due(one)
	if ready.is_empty() or one.place == "" or not _game.is_loaded(one.place) or Building.is_duct(one.place) or one is Soldier and one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN, Soldier.Does.ABOARD]:
		return
	if one is Civilian and _holds_on(one, ready[0]):
		return
	one.memory.trash.erase(ready[0])
	drop(one, ready[0][0], _game.traces.now() - ready[0][1])


## Nobody throws it on the floor right beside a bin, and the tidy ones do not do it at home at all.
func _holds_on(one: Civilian, piece: Array) -> bool:
	var life := one.living()
	if life == null or not life.is_at_home():
		return false
	if bin_of(life):
		return piece[2] or _game.traces.now() - piece[1] < WAITS_FOR_BIN
	return piece[2] or one.data.careful >= TIDY and one.memory.trash.size() < MOST_CARRIED


func drop(one: Person, kind: String, late := 0.0) -> void:
	var level := _game.place_called(one.place)
	var x: float = one.x - one.facing * randf_range(8.0, 22.0)
	if late > LONG_AGO and one.place != _game.shown_place():
		x = randf_range(level.walk_from, level.walk_to)
	lay(one.place, _free_near(level, x), kind, one.id_of())
	var sound := "cans" if kind == "can" else "soft"
	_game.sounds.play_from(one.place, sound, _game, one.x, 0.2)
	_game.alife.noise(one.place, one.x, FALLS, one)


## One more piece on the floor there.
func lay(place: String, x: float, kind: String, by := "") -> void:
	var here: Array = all.get_or_add(place, [])
	var row := {kind = kind, hour = _game.traces.now(), by = by, at = roundf(x), steps = 0, mark = 0, trodden_at = 0.0, trodden_side = 0.0}
	here.append(row)
	if _game.is_loaded(place):
		_put(_game.place_called(place), row)
	if here.size() > MOST_HERE:
		_forgets(place, here[0] if place != _game.shown_place() else _furthest(here))
	if count() > MOST:
		var oldest := ""
		for other: String in all:
			if all[other] and other != _game.shown_place() and (oldest == "" or all[other][0].hour < all[oldest][0].hour):
				oldest = other
		if oldest:
			_forgets(oldest, all[oldest][0])


func count() -> int:
	var many := 0
	for place: String in all:
		many += all[place].size()
	return many


## Of those in the picture the one that is least likely to be missed.
func _furthest(here: Array) -> Dictionary:
	var x := _game.survivor.world_x
	return here.slice(0, -1).reduce(func(best: Dictionary, one: Dictionary) -> Dictionary: return one if absf(one.at - x) > absf(best.at - x) else best)


func _forgets(place: String, row: Dictionary) -> void:
	if _game.is_loaded(place):
		for piece: Node2D in _game.place_called(place).pieces().duplicate():
			if piece is Litter and is_same(piece.row, row):
				piece.vanish(_game, place)
				return
	lets_go(place, row)


## It lies there no longer.
func lets_go(place: String, row: Dictionary) -> void:
	if all.has(place):
		all[place] = all[place].filter(func(one: Dictionary) -> bool: return not is_same(one, row))


func _free_near(level: Level, x: float) -> float:
	x = level.to_stand(x)
	for i in 12:
		var at := level.to_stand(x + ceilf(i / 2.0) * APART * (1.0 if i % 2 else -1.0))
		if not level.pieces().any(func(piece: Node2D) -> bool: return piece is Litter and absf(piece.position.x - at) < APART):
			return at
	return x


func _put(level: Level, row: Dictionary) -> void:
	var piece := Litter.new()
	piece.kind = row.kind
	piece.position = Vector2(row.at, 306.0 + absi(hash([row.at, row.hour])) % 9 - level.height_at(row.at))
	piece.from_save(row)
	piece.row = row
	level.add_child(piece)


## Called for every place once it is built.
func fit_out(level: Level, place: String) -> void:
	for row: Dictionary in all.get(place, []):
		_put(level, row)


# --- bins -------------------------------------------------------------------------------------------------------------------

## Before a saved game fills the place in.
static func add_bin(level: Level, here: String) -> void:
	if not BINS.has(here) or level.get_children().any(func(node: Node) -> bool: return node is Bin):
		return
	var picture := Sprite2D.new()
	picture.name = "BinPic"
	picture.texture = load("res://art/bin.png")
	picture.visibility_layer = PixelRenderer.ART
	picture.position = Vector2(BINS[here], BIN_FOOT - picture.texture.get_height() / 2.0)
	var bin := Bin.new()
	bin.name = "Bin"
	bin.reach = 22.0
	bin.label_at = Vector2(0, -50)
	bin.position = Vector2(BINS[here], 270)
	for node: Node2D in [picture, bin]:
		level.add_child(node)
		node.owner = level


## The bin of their home, as [place, x], or []. Looked up again now and then, because rooms are only built once somebody goes there.
func bin_of(life: Living) -> Array:
	var home := life.home_path()
	if home == "":
		return []
	var known: Array = _bins.get(home, [-INF, []])
	if absf(_game.traces.now() - known[0]) > 0.1:
		known = [_game.traces.now(), []]
		for place: String in rooms_of(life):
			for node in _game.place_called(place).get_children():
				if node is Bin and known[1].is_empty():
					known[1] = [place, node.position.x]
		_bins[home] = known
	return known[1]


## All rooms of their home that anybody has been in.
func rooms_of(life: Living) -> Array:
	var home := life.home_path()
	if home == "":
		return []
	return Building.storeys(Building.short(home)).map(func(room: String) -> String: return Building.place(room)).filter(_game.is_loaded)


func throw_in(one: Person, place: String, x: float) -> int:
	var pieces: Array = one.memory.get("trash", [])
	var many := pieces.size()
	one.memory.erase("trash")
	for node in _game.place_called(place).get_children():
		if node is Bin and absf(node.position.x - x) < IN_REACH:
			node.thrown += many
			break
	return many


# --- stepping on it ---------------------------------------------------------------------------------------------------------

func _walks(who: Object, from: float, speed: float) -> void:
	var level := _game.place_called(who.place)
	if level.pieces().is_empty():
		return
	var sneaks: bool = who is Folk and who._sneaks
	var runs := speed > (Person.HURRIES + Person.RUNS) / 2.0
	var side := signf(who.x - from)
	for piece: Node2D in level.pieces().duplicate():
		var at := piece.position.x
		if piece is BrokenGlass:
			if absf(who.x - at) < piece.half:
				_on_glass(who, absf(who.x - from), sneaks, runs)
			continue
		if sneaks or (at - from) * (at - who.x) > 0.0 or at == from:
			continue
		if piece is Tripwire:
			if not piece.spent and not _steps_over(who, piece, runs):
				piece.trips(_game, who.place, who)
			continue
		if piece is Litter and piece.is_flat() or randf() > (LANDS.y if runs else LANDS.x) * (1.0 - _looks_down(who, at, runs)):
			continue
		if piece is Shards:
			_is_heard(who, at, "crunch", SHARDS_LOUD)
			continue
		var loud: float = Litter.KINDS[piece.kind][1] * (1.4 if runs else 1.0)
		piece.step_on(_game, who.place, side, Litter.SPRINTS if runs else 1, who.id_of() if who is Person and not who is Convert else "")
		if loud > 0.0:
			_is_heard(who, at, "cans" if piece.kind in Litter.CLATTERS else "soft", loud)
			if loud > 0.2 and not piece.is_flat():
				piece.rolls(side)


func _on_glass(who: Object, by: float, sneaks: bool, runs: bool) -> void:
	var id := who.get_instance_id()
	_to_crack[id] = _to_crack.get(id, 0.0) - by
	if _to_crack[id] > 0.0:
		return
	_to_crack[id] = BrokenGlass.EVERY
	if sneaks or _looks_down(who, who.x, runs) > TIDY * LOOKS_DOWN:
		_is_heard(who, who.x, "crunch", BrokenGlass.CAREFUL)
	else:
		_is_heard(who, who.x, "glass", BrokenGlass.LOUD)


## From 0 to LOOKS_DOWN: how much somebody minds their feet. Nobody does who runs or cannot see the floor.
func _looks_down(who: Object, x: float, runs: bool) -> float:
	if runs or not who is Folk or _game.brightness.still(who.place, x) < Brightness.DIM and who.light_on(x) <= 0.0:
		return 0.0
	return who.data.careful * LOOKS_DOWN


## Whoever lives on that floor knows where the wire is, and the others see it where there is light.
func _steps_over(who: Object, wire: Tripwire, runs: bool) -> bool:
	if who is Civilian and who.living() and who.living().home_path() and _game.building.floor_of(who.living().home_path()) == _game.building.floor_of(who.place):
		return true
	if runs or who is Convert or not who is Person:
		return false
	return _game.brightness.still(who.place, wire.position.x) >= Brightness.DIM or who is Folk and who.light_on(wire.position.x) > 0.0


## Everybody around hears that somebody is there, and the monster too, unless it was its own foot.
func _is_heard(who: Object, x: float, sound: String, loud: float) -> void:
	_game.sounds.play_from(who.place, sound, _game, x, clampf(loud, 0.15, 0.8))
	_game.hint_from(who.place, x, loud)
	if who is Person and who._is_heard_by_mimic():
		_game.mimic.hear_people(who.place, x, loud, who.id_of())
	_game.alife.noise(who.place, x, loud, who)


# --- keeping it -------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return all.duplicate(true)


func from_save(kept: Dictionary) -> void:
	all = kept.duplicate(true)
