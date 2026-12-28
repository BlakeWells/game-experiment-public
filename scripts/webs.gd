class_name Webs
extends Node
## Where the dark webs hang that the parasites spin, and what they do (`game.parasites.webs`): everybody who goes through one is so much
## slower, but not the Mimic, its converts and the parasites, and whoever shakes it tells the parasites near by where they are.
## Anybody can tear one down. There are never more than PER_FLOOR of those that hang across the way.

const PER_FLOOR := 3
const SLOWS := 0.42
## So near to its middle one is in it.
const HALF := 40.0
const APART := 420.0
## How far the shaking of a thread carries: only on the same floor.
const TELLS_EVERY := 1.5
## Seconds to tear one down, and with a blade.
const TEAR := 5.0
const TEAR_BLADE := 2.5
## How often one of them spins when it stops somewhere, and seconds until it is whole.
const SPINS := 0.22
const GROWS := 6.0

## {place, x, high, kind, seed, whole, node}. `high` is how high above the floor its middle is, for round ones.
var all: Array[Dictionary] = []
var _tells := {}
var _all: Parasites
var _game: Game


func setup(game: Game, them: Parasites) -> void:
	_game = game
	_all = them


## One more there. False when there is no room for it.
func spin(place: String, x: float, kind := "curtain", high := 0.0) -> bool:
	if not _game.building.knows(place):
		return false
	var level := _game.place_called(place)
	if level.low or level.outdoors or level.is_on_stairs(x):
		return false
	if kind == "curtain":
		var number := _game.building.floor_of(place)
		if all.filter(func(web: Dictionary) -> bool: return web.kind == kind and _game.building.floor_of(web.place) == number).size() >= PER_FLOOR:
			return false
	if all.any(func(web: Dictionary) -> bool: return web.place == place and web.kind == kind and absf(web.x - x) < (APART if kind == "curtain" else 60.0)):
		return false
	all.append({place = place, x = x, high = high, kind = kind, seed = randi() % 100000, whole = 0.0, node = null})
	return true


## One of them has stopped here and has nothing better to do: beside a door, at a corner of the hall, or around a grille.
func may_spin(one: Parasite) -> void:
	if Building.is_duct(one.place) or randf() > SPINS or one.is_shown():
		return
	var ways := _game.building.ways(one.place)
	if ways.is_empty():
		return
	var way: Array = ways.pick_random()
	if way[3] == Building.Way.VENT:
		spin(one.place, way[1], "round", one._grille(way[0]))
		return
	var width := _game.building.width(one.place)
	spin(one.place, clampf(way[1] + (95.0 if way[1] < width / 2.0 else -95.0), 110.0, width - 110.0))


func run(delta: float) -> void:
	for web in all:
		web.whole = minf(1.0, web.whole + delta / GROWS)
		if web.place != _game.shown_place():
			continue
		var level := _game.level
		if not is_instance_valid(web.node) or web.node.get_parent() != level:
			var node := DarkWeb.new(int(web.seed), Stash.FLOOR - level.ceiling, web.kind)
			var up: float = web.high if web.high > 0.0 or web.kind == "curtain" else Stash.FLOOR - level.ceiling - 6.0
			node.position = Vector2(web.x, Stash.FLOOR - level.height_at(web.x) - up)
			node.web = web
			level.add_child(node)
			web.node = node
		web.node.whole = web.whole
		web.node.caught_at = INF
		if web.kind == "curtain":
			for who: Object in _all._people_in(web.place) + _game.converts.alive().filter(func(one: Convert) -> bool: return one.place == web.place):
				var gap: float = Alife.x_of(who) - web.x
				if absf(gap) < HALF + 14.0 and absf(gap) < absf(web.node.caught_at):
					web.node.caught_at = gap
		web.node.live(delta)
	for who: Object in _game.alife.everybody() + [_game.survivor]:
		if not who is Survivor and not who.is_out():
			continue
		var moves: bool = absf(who.velocity) > 6.0 if who is Survivor else who.does == Soldier.Does.WALKS
		if moves and _in(_game.alife.place_of(who), Alife.x_of(who)):
			_shakes(who, delta)


func _in(place: String, x: float) -> Dictionary:
	for web in all:
		if web.kind == "curtain" and web.place == place and web.whole > 0.3 and absf(web.x - x) < HALF:
			return web
	return {}


## How fast somebody still is there, 1 being as ever.
func slows(who: Object, place: String, x: float) -> float:
	return 1.0 if all.is_empty() or who is Convert or who is Mimic or _in(place, x).is_empty() else SLOWS


func _shakes(who: Object, delta: float) -> void:
	var id := Alife.id_of(who)
	_tells[id] = _tells.get(id, 0.0) - delta
	if _tells[id] > 0.0:
		return
	_tells[id] = TELLS_EVERY
	var place := _game.alife.place_of(who)
	var x := Alife.x_of(who)
	_game.sounds.play_from(place, "cloth", _game, x, 0.3)
	for one: Parasite in _all.alive():
		if _game.building.floor_of(one.place) == _game.building.floor_of(place) and _all.is_prey(who):
			one.senses.notice(id, place, x, "felt")


func remove(web: Dictionary) -> void:
	all.erase(web)
	if is_instance_valid(web.node):
		web.node.queue_free()


func to_save() -> Array:
	return all.map(func(web: Dictionary) -> Dictionary: return {place = web.place, x = web.x, high = web.high, kind = web.kind, seed = web.seed, whole = web.whole})


func from_save(kept: Variant) -> void:
	for web in all.duplicate():
		remove(web)
	if kept is Array:
		for web: Dictionary in kept:
			all.append(web.merged({node = null}))
