class_name DoorBreach
extends RefCounted
## One door that is being shot open: BreachLook shows who does it, and this does it to the door, second by second. The survivor
## and everybody of Folk use the same one. Whoever does it asks `is_over` and calls `live` in every frame, seen or not.

## Shells for a door of wood and one of metal.
const SHELLS := [2, 4]
## Where the lock is in the picture of a door.
const LOCK := Vector2(51, 79)
const WOOD := Color("8a6a48")
const STEEL := Color("aeb8c0")
const SPARK := Color("ffd08a")
const SMOKE := Color(0.72, 0.72, 0.75)
## The door jumps in its frame by so many pixels, and rests again so fast.
const JUMPS := 3.0
const RESTS := 9.0
## A door that was kicked open stands open for so many seconds.
const STANDS_OPEN := 1.6

## So far from the end of a hall somebody still has room for it.
const EDGE := 14.0

var time := 0.0
var shots := 2
var metal := false
var room := ""
var side := -1.0
var place := ""
var _game: Game
var _door: Sprite2D
var _since := INF
var _air: Air
var _pumped := 0


func _init(game: Game, of_room: String, looks_to: float) -> void:
	_game = game
	room = of_room
	side = looks_to
	place = hall_of(room)
	metal = Building.is_metal(room)
	shots = shells(room)
	_door = DoorPass.door_to(_game.place_called(place), Building.place(room), Building.ROOMS[room][2])


# --- which doors, and from where ----------------------------------------------------------------------------------------------

static func hall_of(room: String) -> String:
	return Building.place(Building.ROOMS[room][1])


static func shells(room: String) -> int:
	return SHELLS[int(Building.is_metal(room))]


## Why the lock of this room cannot be shot out now, or "". Only front doors of flats, and only from the hall.
static func trouble(game: Game, room: String) -> String:
	if not Building.ROOMS.has(room) or not Building.is_apartment(room) or not Flats.exists(Building.place(room)):
		return "not a front door"
	if game.building.is_shut_in(Building.place(room)):
		return "boards in front of it"
	if not game.is_locked(room):
		return "it is open"
	return ""


## [where to stand, which way to look]: beside the lock, or on the other side of the door where a wall is too near.
static func stand(game: Game, room: String) -> Array:
	var level := game.place_called(hall_of(room))
	var lock: float = Building.ROOMS[room][2] - 29.0 + LOCK.x
	var x := lock + BreachLook.STANDS
	if x < level.walk_to - EDGE and is_equal_approx(level.to_stand(x), x):
		return [x, -1.0]
	return [lock - BreachLook.STANDS, 1.0]


## The front door that somebody at `x` means, or "".
static func door_near(game: Game, place: String, x: float, reach := 150.0) -> String:
	var best := ""
	for one: String in Building.ROOMS:
		var far := absf(Building.ROOMS[one][2] - x)
		if far < reach and hall_of(one) == place and trouble(game, one) == "":
			reach = far
			best = one
	return best


# --- doing it -----------------------------------------------------------------------------------------------------------------

func is_over() -> bool:
	return time >= BreachLook.lasts(shots)


## Where whoever did it stands at the end.
func ends_at(from: float) -> float:
	return from + side * BreachLook.STEPS_IN


## Gives back what happened just now: "shot", "pump", "open", or "".
func live(delta: float) -> String:
	var before := time
	time += delta
	_since += delta
	var what := ""
	for i in shots:
		if before < BreachLook.shot_at(i) and time >= BreachLook.shot_at(i):
			_hit(i)
			what = "shot"
	if _pumped < shots and time >= BreachLook.shot_at(_pumped) + Guns.ALL.shotgun.cycle.after:
		_pumped += 1
		what = "pump"
	if before < BreachLook.lands_at(shots) and time >= BreachLook.lands_at(shots):
		_open()
		what = "open"
	if is_instance_valid(_door):
		_door.offset.x = roundf(sin(_since * 60.0) * JUMPS * exp(-_since * RESTS)) if _since < 0.6 else 0.0
	return what


## They were stopped in the middle of it. What they did to the door stays until somebody opens it.
func drop() -> void:
	if is_instance_valid(_door):
		_door.offset.x = 0.0


## The lock is gone for good, and what was nailed behind it comes down. Seen or not.
static func open_for_good(game: Game, room: String) -> void:
	var path := Building.place(room)
	game.building.doors[path] = 0
	game.building.bolted.erase(room)
	game.building.shot_out[room] = true
	game.unlock_broken(path)
	var boards := game.place_called(path).get_node_or_null("ToHallway/Barricade") as Barricade
	if boards and boards.is_up():
		boards._fall(1)
	game.mimic._dress_doors()


## A door whose lock is gone. The card reader goes with it.
static func dress(door: Sprite2D, is_metal: bool) -> void:
	door.texture = load("res://art/door%s_shot.png" % ("_metal" if is_metal else ""))
	var leaf := Rect2(door.position, door.texture.get_size())
	for node: Node in door.get_parent().get_children():
		if node is ColorRect and leaf.encloses(node.get_rect()):
			node.visible = false
		elif node is PixelLight and node.kind == PixelLight.Kind.GLOW and leaf.has_point(node.position):
			node.energy = 0.0


func _is_seen() -> bool:
	return is_instance_valid(_door) and _game.shown_place() == place


func _spot() -> Vector2:
	return _door.position + LOCK


func _hit(number: int) -> void:
	_since = 0.0
	if not is_instance_valid(_door):
		return
	var scars := _game.bullets.scars
	scars.casing(place, _spot().x - side * 90.0, -side)
	if number == shots - 1:
		dress(_door, metal)
	else:
		_door.texture = load("res://art/door%s_hit.png" % ("_metal" if metal else ""))
	if not _is_seen():
		return
	scars.puff(place, _spot(), -side, STEEL if metal else WOOD, 12)
	scars.puff(place, _spot(), -side, SPARK if metal else SMOKE, 6 if metal else 3)
	_smoke(7)
	var pump: Dictionary = Guns.ALL.shotgun.cycle
	_air.cases.append([_spot() - Vector2(side * 40.0, 6.0), Vector2(-side * randf_range(20, 45), -95.0), -pump.after - pump.back])


func _open() -> void:
	_since = INF
	open_for_good(_game, room)
	if not _is_seen():
		return
	_door.offset.x = 0.0
	DoorPass.throw_open(_game, _game.place_called(place), _door, Building.place(room), STANDS_OPEN)
	_game.bullets.scars.puff(place, _spot(), side, STEEL if metal else WOOD, 10)


func _smoke(many: int) -> void:
	if not is_instance_valid(_air):
		_air = Air.new()
		_door.get_parent().add_child(_air)
	for i in many:
		_air.puffs.append([_spot() + Vector2(randf_range(-3, 3), randf_range(-3, 3)), Vector2(-side * randf_range(4, 20), randf_range(-16, -5)), -0.05 * i])


class Air:
	extends Node2D
	## Powder smoke at the lock. Each puff is where, how fast, and how old.
	const LASTS := 1.5
	var puffs := []
	## Spent shells in the air, the same way.
	var cases := []

	func _init() -> void:
		visibility_layer = PixelRenderer.ART

	func _process(delta: float) -> void:
		for puff: Array in puffs:
			puff[0] += puff[1] * delta
			puff[1] *= exp(-delta * 1.5)
			puff[2] += delta
		puffs = puffs.filter(func(puff: Array) -> bool: return puff[2] < LASTS)
		for case: Array in cases:
			case[2] += delta
			if case[2] > 0.0:
				case[1].y += 420.0 * delta
				case[0] += case[1] * delta
		cases = cases.filter(func(case: Array) -> bool: return case[0].y < Stash.FLOOR)
		queue_redraw()
		if puffs.is_empty() and cases.is_empty():
			queue_free()

	func _draw() -> void:
		for case: Array in cases:
			if case[2] > 0.0:
				var long := int(case[2] * 14.0) % 2 == 0
				draw_rect(Rect2((case[0] as Vector2).floor(), Vector2(4, 2) if long else Vector2(2, 4)), Guns.ALL.shotgun.case_ink)
				draw_rect(Rect2((case[0] as Vector2).floor(), Vector2(1, 2) if long else Vector2(2, 1)), Color(0.8, 0.62, 0.3))
		for puff: Array in puffs:
			if puff[2] > 0.0:
				var wide := 3.0 + floorf(puff[2] * 12.0)
				var at: Vector2 = (puff[0] as Vector2).floor() - Vector2.ONE * floorf(wide / 2.0)
				var color := Color(SMOKE, 0.5 * (1.0 - puff[2] / LASTS))
				draw_rect(Rect2(at + Vector2(1, 0), Vector2(wide - 2.0, wide)), color)
				draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, wide - 2.0)), color)
				draw_rect(Rect2(at + Vector2(wide - 1.0, 1), Vector2(1, wide - 2.0)), color)
