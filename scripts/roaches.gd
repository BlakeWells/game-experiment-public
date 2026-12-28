class_name Roaches
extends Node2D
## Cockroaches. They come out in the dark where nobody cleans, most of all around food and the dead, and scatter for the nearest
## furniture as soon as there is light on them or somebody comes near. A shoe crushes them. They are
## silent (the designer wants no sound of insects), nobody minds them, and a room without any costs nothing.

## How many live in a place for each part of dust in its air (see SmallLife.PLACES), more at every meal or body lying about, and the
## most there ever are.
const FOR_DUST := 14.0
const FOR_FOOD := 3
const FOR_BODY := 5
const MOST := 32
## Seconds between two looks at where the food, the light and the people are.
const LOOKS := 0.35
## Above this much light they hide. The floor of a lit room has more, a glowing sign on the wall less.
const LIGHT := 0.4
const SHY := 34.0
const SHY_OF_RUNNING := 80.0
const DARTS := Vector2(34.0, 78.0)
const FLEES := 130.0
## Light that suddenly falls on one stuns it for a moment before it runs.
const STUNNED := Vector2(0.15, 0.9)
## A shoe comes down this near to it.
const SOLE := 4.0
const MOST_SPOTS := 12

const BODY := Color("2f1b13")
const BACK := Color("5c3722")
const LEGS := Color("1a0f0a")
const MESS := Color("8a7a50")

enum Does {HIDES, WAITS, DARTS, FLEES}


class Roach:
	var at := Vector2.ZERO
	var to := Vector2.ZERO
	var does := Does.HIDES
	var wait := 0.0
	var speed := 0.0
	var steps := 0.0
	var facing := 1.0
	var home := 0.0
	var stunned := -1.0 # seconds until it runs from the light, below 0 when there is none


var roaches: Array[Roach] = []
## Where some were crushed.
var spots: PackedVector2Array = []
## Where they can hide, and where there is something for them.
var _holes: PackedFloat32Array = []
var _meals: PackedFloat32Array = []
var _people: PackedFloat32Array = []
var _lit: PackedByteArray = [] # by roach
var _dust := 0.0
var _looks := 0.0
var _stamps := 0.0
var _shown := false
var _level: Level
var _game: Game


static func add_to(level: Level, name: String) -> void:
	var dust: float = SmallLife.of(name)[2]
	if level.outdoors or dust < 0.3 or name.begins_with("office_apartment"):
		return
	var all := Roaches.new()
	all.name = "Roaches"
	all._level = level
	all._dust = dust
	level.add_child(all)
	all.owner = level


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	z_index = 2 # in front of the bodies


func to_save() -> Dictionary:
	return {spots = Array(spots).map(func(at: Vector2) -> Array: return [at.x, at.y])}


func from_save(kept: Dictionary) -> void:
	for one: Array in kept.get("spots", []):
		spots.append(Vector2(one[0], one[1]))


func _enter_tree() -> void:
	_looks = 0.0
	for roach in roaches: # they had the room to themselves
		roach.does = Does.HIDES
		roach.wait = randf_range(0.0, 1.5)


func _process(delta: float) -> void:
	if _game == null:
		_game = get_tree().get_first_node_in_group("game") as Game
		if _game == null:
			return
	_looks -= delta
	if _looks <= 0.0:
		_looks = LOOKS
		_look_round()
	var shown := false
	for i in range(roaches.size() - 1, -1, -1):
		var roach := roaches[i]
		if roach.does == Does.HIDES and roach.wait > 0.0:
			roach.wait -= delta
			continue
		_mind(roach, _lit[i] == 1, delta)
		shown = shown or roach.does != Does.HIDES
	_stamp(delta)
	if shown or _shown:
		queue_redraw()
	_shown = shown


## What changes slowly: food and bodies, whoever is here, and which of them sit in the light.
func _look_round() -> void:
	_meals.clear()
	var many := int(_dust * FOR_DUST)
	for node in _level.get_children():
		if node is Litter and node.kind in SmallLife.ROTS and not node.is_queued_for_deletion():
			_meals.append(node.position.x)
			many += FOR_FOOD
	for one: Carrion.Remains in _game.carrion.all():
		if one.body.get_parent() == _level and not one.is_fresh():
			_meals.append(one.x + one.beside * 0.5)
			many += FOR_BODY
	many = mini(many, MOST)
	if _holes.is_empty():
		_find_holes()
	while roaches.size() < many:
		var fresh := Roach.new()
		fresh.home = _holes[randi() % _holes.size()]
		fresh.wait = randf_range(0.0, 4.0)
		roaches.append(fresh)
	if roaches.size() > many: # the food is gone
		roaches.resize(maxi(many, 0))
	_people.clear()
	for node in get_tree().get_nodes_in_group("interactables"):
		if node is Person and node.get_parent() == _level:
			_people.append(node.position.x)
	if _game.mimic.state != Mimic.State.AWAY and _game.mimic.place == _level.scene_file_path:
		_people.append(_game.mimic.x)
	_lit.resize(roaches.size())
	for i in roaches.size():
		var x := roaches[i].home if roaches[i].does == Does.HIDES else roaches[i].at.x
		_lit[i] = 1 if _is_lit(x) else 0


## Under whatever stands on the floor, and in the corners.
func _find_holes() -> void:
	for x: float in [_level.walk_from, _level.walk_to]:
		_holes.append(x)
	for node in _level.get_children():
		var sprite := node as Sprite2D
		if sprite == null or not sprite.visible or sprite.centered or sprite.texture == null or sprite.name == "Wall":
			continue
		var box := Hauling.box_of(sprite)
		if box.size.x > 34.0 and box.size.x < 260.0 and box.size.y > 20.0 and absf(box.end.y - _level.floor_top) < 24.0:
			_holes.append(box.position.x + box.size.x * 0.3)
			_holes.append(box.position.x + box.size.x * 0.7)


func _is_lit(x: float) -> bool:
	if _game.brightness.at(_level.scene_file_path, x) > LIGHT:
		return true
	if not _game.flashlight.on:
		return false
	var away := Vector2(x, _level.floor_top + 12.0) - _game.flashlight.at
	return away.length() < 300.0 * _game.flashlight.far() and away.normalized().dot(_game.flashlight.direction()) > 0.88


func _mind(roach: Roach, lit: bool, delta: float) -> void:
	var from := _too_near(roach.at.x if roach.does != Does.HIDES else roach.home)
	if roach.does == Does.HIDES:
		if lit or from != INF:
			roach.wait = randf_range(1.0, 5.0)
			return
		roach.at = Vector2(roach.home, _back())
		_go_on(roach)
		return
	if roach.does != Does.FLEES:
		if from != INF:
			_flee(roach, from)
		elif not lit:
			roach.stunned = -1.0
		elif roach.stunned < 0.0:
			roach.stunned = randf_range(STUNNED.x, STUNNED.y)
		else:
			roach.stunned -= delta
			if roach.stunned > 0.0:
				return
			_flee(roach, from)
	match roach.does:
		Does.WAITS:
			roach.wait -= delta
			if roach.wait <= 0.0:
				_go_on(roach)
		Does.DARTS, Does.FLEES:
			var far := roach.speed * delta
			roach.at = roach.at.move_toward(roach.to, far)
			roach.steps += far
			if roach.at.distance_squared_to(roach.to) > 0.5:
				return
			if roach.does == Does.FLEES:
				roach.does = Does.HIDES
				roach.wait = randf_range(5.0, 20.0)
			elif absf(roach.at.x - roach.home) < 3.0 and randf() < 0.18:
				roach.does = Does.HIDES
				roach.wait = randf_range(1.0, 7.0)
			else:
				roach.does = Does.WAITS
				roach.wait = randf_range(0.15, 0.5) if randf() < 0.6 else randf_range(0.8, 3.5)


## Short straight dashes, now and then towards something to eat.
func _go_on(roach: Roach) -> void:
	var room := _level.space_around(roach.at.x)
	var to := roach.at.x + randf_range(-46.0, 46.0)
	if _meals and randf() < 0.55:
		var meal := _meals[randi() % _meals.size()]
		if meal > room.x and meal < room.y and absf(meal - roach.at.x) < 420.0:
			to = roach.at.x + clampf(meal + randf_range(-16.0, 16.0) - roach.at.x, -70.0, 70.0)
	elif randf() < 0.2:
		to = roach.home
	roach.to = Vector2(clampf(to, maxf(room.x, _level.walk_from) - 8.0, minf(room.y, _level.walk_to) + 8.0), _back() + randf_range(0.0, _deep()))
	roach.speed = randf_range(DARTS.x, DARTS.y)
	roach.facing = signf(roach.to.x - roach.at.x)
	roach.does = Does.DARTS


## Under the nearest thing that is not where the feet are.
func _flee(roach: Roach, from: float) -> void:
	var room := _level.space_around(roach.at.x)
	var best := INF
	for hole in _holes:
		var past := from != INF and signf(hole - roach.at.x) == signf(from - roach.at.x)
		var far := absf(hole - roach.at.x) + (200.0 if past else 0.0)
		if hole > room.x - 20.0 and hole < room.y + 20.0 and far < best:
			best = far
			roach.home = hole
	roach.to = Vector2(roach.home, _back())
	roach.speed = FLEES * randf_range(0.75, 1.15)
	roach.facing = signf(roach.to.x - roach.at.x)
	roach.does = Does.FLEES
	roach.stunned = -1.0


## Where the feet are that are too near, or INF.
func _too_near(x: float) -> float:
	var survivor := _game.survivor
	var moves := absf(survivor.velocity) > 6.0
	var shy := (SHY_OF_RUNNING if survivor.sprinting else SHY) if moves else SHY * 0.4
	if absf(survivor.world_x - x) < shy:
		return survivor.world_x
	for one in _people:
		if absf(one - x) < SHY:
			return one
	return INF


## The slow ones end under a shoe. Nobody else hears it.
func _stamp(delta: float) -> void:
	_stamps -= delta
	var survivor := _game.survivor
	if _stamps > 0.0 or absf(survivor.velocity) < 20.0 or survivor.crouching or _level.low:
		return
	for i in roaches.size():
		var roach := roaches[i]
		if roach.does == Does.HIDES or absf(roach.at.x - survivor.world_x) > SOLE or roach.at.y < _back() + _deep() * 0.35:
			continue
		_stamps = 0.4
		spots.append(roach.at.round())
		if spots.size() > MOST_SPOTS:
			spots.remove_at(0)
		roach.does = Does.HIDES
		roach.home = _holes[randi() % _holes.size()]
		roach.wait = randf_range(40.0, 120.0) # there is always another one
		_game.sounds.play("crunch", _game, roach.at.x, 0.1)
		queue_redraw()
		return


## Where the floor meets the wall, and how far it comes forward from there.
func _back() -> float:
	return _level.floor_top + (3.0 if _level.low else 8.0)


func _deep() -> float:
	return 7.0 if _level.low else 24.0


func _draw() -> void:
	for at in spots:
		draw_rect(Rect2(at + Vector2(-3, 0), Vector2(6, 1)), MESS.darkened(0.35))
		draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 1)), BODY)
		draw_rect(Rect2(at + Vector2(2, 1), Vector2(2, 1)), MESS)
	for roach in roaches:
		if roach.does != Does.HIDES:
			_draw_roach(roach)


func _draw_roach(roach: Roach) -> void:
	var at := roach.at.round() - Vector2(0, _level.height_at(roach.at.x))
	var f := roach.facing if roach.facing != 0.0 else 1.0
	var step := float(int(roach.steps / 3.0) % 2)
	for i in 3: # the legs of both sides, by turns
		draw_rect(Rect2(at + Vector2(-2.0 + i * 2.0 + (step if i % 2 else -step) * 0.5, 1).round(), Vector2.ONE), LEGS)
	draw_rect(Rect2(at + Vector2(-3, -1), Vector2(6, 2)), BODY)
	draw_rect(Rect2(at + Vector2(-2, -2), Vector2(4, 1)), BACK)
	draw_rect(Rect2(at + Vector2(3.0 if f > 0.0 else -4.0, 0), Vector2.ONE), LEGS)
	var feels := 1.0 if roach.does == Does.WAITS and fmod(roach.wait, 0.8) < 0.4 else 0.0 # the feelers go up and down
	draw_rect(Rect2(at + Vector2(4.0 if f > 0.0 else -5.0, -1.0 - feels), Vector2.ONE), LEGS)
	draw_rect(Rect2(at + Vector2(5.0 if f > 0.0 else -6.0, -2.0 - feels), Vector2.ONE), LEGS)
