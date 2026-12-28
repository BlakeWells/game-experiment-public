class_name Vision
extends Interactable
## What an exhausted mind makes up: a knock, a shadow at a door, something useful on the floor.
## It never hurts and nobody else hears it. Each has a flaw: the knock comes from a wall without a door,
## the shadow has no light behind it, and the thing on the floor hangs just above it.
## Looking closely, or reaching for it, makes it go away.

enum Kind { NONE, KNOCK, SHADOW, THING }
const KNOCKS := 3

## Seconds between two of them.
const WAIT := Vector2(45.0, 100.0)
const LASTS := 22.0
const THINGS := ["water", "beans", "batteries", "bandage"]
## How far above the floor the thing hangs.
const HANGS := 4.0
## How far away the next door is from a knock, at least.
const NO_DOOR := 110.0

var kind := Kind.NONE
## Seconds until the next one. Only runs while the mind is that far gone.
var wait := WAIT.x
var _left := 0.0
var _knocks := 0
var _to_knock := 0.0
var _picture: Texture2D
var _where: Level


## It only counts as a thing while it is there.
func _enter_tree() -> void:
	pass


func _ready() -> void:
	visibility_layer = PixelRenderer.ART
	reach = 26.0
	grab = Vector2(12, 14)
	modulate.a = 0.0


func prompt() -> String:
	return "Pick up"


## Only the thing on the floor can be reached for.
func is_known() -> bool:
	return kind == Kind.THING


func seen_as() -> String:
	return "" if kind == Kind.NONE else "..."


func on_noticed() -> void:
	_end()
	_game().say("Nothing there.")


func use(_g: Game) -> void:
	on_noticed()


func _game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game


func _end() -> void:
	kind = Kind.NONE
	wait = randf_range(WAIT.x, WAIT.y)


func _process(delta: float) -> void:
	var game := _game()
	if game == null:
		return
	if kind == Kind.NONE:
		modulate.a = move_toward(modulate.a, 0.0, delta * 1.5)
		if modulate.a == 0.0:
			remove_from_group("interactables")
		if game.needs.is_unreal() and _is_calm(game):
			wait -= delta
			if wait <= 0.0:
				var kinds := [Kind.KNOCK, Kind.SHADOW, Kind.THING]
				kinds.shuffle()
				for one: Kind in kinds:
					if appear(one):
						break
				if kind == Kind.NONE: # no good spot here
					wait = 5.0
		return
	modulate.a = move_toward(modulate.a, 1.0, delta * 1.5)
	_left -= delta
	if _where != game.level:
		modulate.a = 0.0
		_end()
	elif _left <= 0.0 or not game.needs.is_unreal() or (kind == Kind.SHADOW and absf(global_position.x - game.survivor.world_x) < 30.0):
		_end()
	elif kind == Kind.KNOCK and _knocks > 0:
		_to_knock -= delta
		if _to_knock <= 0.0:
			if _knocks == KNOCKS: # it sounds like any other, but nothing in the building hears it, and there is no door
				game.sounds.play("knock_wood", game, global_position.x, 0.5, DoorVoice.begins("knock_wood", KNOCKS))
			_to_knock = 0.31
			_knocks -= 1
			game.show_sound(global_position, 0.5)


func _is_calm(game: Game) -> bool:
	return game.survivor.is_free() and not (game._travelling or game._looking or game.computer.visible or game.bag_screen.visible or game.body_screen.visible or game.attention.amount > 0.0)


## Makes one up near the survivor. False when there is no fitting spot.
func appear(wanted: Kind) -> bool:
	var game := _game()
	var x := game.survivor.world_x
	var spots: Array[Vector2] = []
	match wanted:
		Kind.SHADOW:
			for door in _doors():
				var spot := Vector2(door, game.level.floor_top)
				if absf(door - x) > 60.0 and absf(door - x) < 280.0 and game.is_lit_at(spot) and not _has_light_under(door):
					spots.append(spot)
		_:
			for away: float in [-210.0, -170.0, -130.0, 130.0, 170.0, 210.0]:
				var to := x + away
				if to < game.survivor.space.x + 20.0 or to > game.survivor.space.y - 20.0:
					continue
				if wanted == Kind.THING:
					if get_tree().get_nodes_in_group("heaps").all(func(heap: Node2D) -> bool: return absf(heap.global_position.x - to) > 50.0):
						spots.append(Vector2(to, 320.0 - HANGS))
				elif _doors().all(func(door: float) -> bool: return absf(door - to) > NO_DOOR):
					spots.append(Vector2(to, 220.0))
	if spots.is_empty():
		return false
	position = spots.pick_random()
	kind = wanted
	add_to_group("interactables")
	_where = game.level
	_left = LASTS
	_knocks = KNOCKS
	_to_knock = 0.0
	mark_at = Vector2(0, -5) if kind == Kind.THING else Vector2.ZERO
	if kind == Kind.THING:
		_picture = Item.new(THINGS.pick_random()).floor_picture()
	queue_redraw()
	return true


## Where the doors of this place are, along the wall.
func _doors() -> Array[float]:
	var found: Array[float] = []
	for thing in get_tree().get_nodes_in_group("interactables"):
		if thing is RoomDoor or thing is SideDoor:
			found.append((thing as Node2D).global_position.x)
	for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		if light.kind == PixelLight.Kind.DOOR_GAP:
			found.append(light.global_position.x)
	return found


func _has_light_under(x: float) -> bool:
	return get_tree().get_nodes_in_group("pixel_lights").any(func(light: PixelLight) -> bool:
		return light.kind == PixelLight.Kind.DOOR_GAP and light.current_energy() > 0.0 and absf(light.global_position.x - x) < 40.0)


func _draw() -> void:
	match kind if kind != Kind.NONE else Kind.THING:
		Kind.SHADOW: # two feet, and the shadow they throw into the room
			for side: float in [-9.0, 5.0]:
				for y in 9:
					draw_rect(Rect2(side - floorf(y / 3.0) + (2.0 if side > 0.0 else 0.0) * floorf(y / 3.0), y, 6, 1), Color(0, 0, 0, 0.75 - y * 0.06))
		Kind.THING:
			if _picture:
				draw_texture(_picture, Vector2(-floorf(_picture.get_width() / 2.0), -_picture.get_height()))
