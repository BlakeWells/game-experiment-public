class_name Sight
extends RefCounted
## What the survivor can see. Behind their back the room is only a dim, grey memory, and whatever is alive
## there is not shown at all. Everything close to the body is noticed, and closed doors end the view.
## Things that should vanish out of sight are sprites in the group "alive".

## Always noticed this far around the body, and pixels over which the view fades.
const NEAR := 50.0
const FADES := 70.0
const FADES_AT_DOOR := 10.0
const FAR := 760.0
## Through the crack of a closet.
const FAR_IN_CLOSET := 170.0
## Seconds until the view has come round after turning, and until the other side is forgotten. Forgetting
## is slower, so turning back and forth never makes the picture flash.
const OPENS := 0.25
const FORGETS := 0.7
## How fast the view reaches through a door that opens, in pixels a second.
const THROUGH := 1500.0

## How open the view is to the left and to the right, from 0 to 1.
var open := Vector2.ZERO
var _x := 0.0
var _far := FAR
var _wall := Vector2(-INF, INF)
var _level: Level


func update(game: Game, delta: float) -> void:
	var survivor := game.survivor
	var side := survivor.look_side()
	var all := game.level.outdoors or game.is_seized() or game.is_looking_out()
	var wanted := Vector2(float(side < 0.0), float(side > 0.0))
	if all or survivor.is_hiding():
		wanted = Vector2.ONE
	var far := FAR_IN_CLOSET if survivor.is_hidden() else FAR
	var walls := walls_around(game.level, survivor.world_x)
	if _level != game.level or absf(survivor.world_x - _x) > 200.0: # somewhere else at once
		_level = game.level
		open = wanted
		_far = far
		_wall = walls
	_x = survivor.world_x
	open.x = move_toward(open.x, wanted.x, delta / (OPENS if wanted.x > open.x else FORGETS))
	open.y = move_toward(open.y, wanted.y, delta / (OPENS if wanted.y > open.y else FORGETS))
	_far = move_toward(_far, far, delta * THROUGH)
	_wall.x = move_toward(clampf(_wall.x, _x - FAR * 2.0, _x), walls.x, delta * THROUGH)
	_wall.y = move_toward(clampf(_wall.y, _x, _x + FAR * 2.0), walls.y, delta * THROUGH)
	var view := edges() # the same for all of them
	for thing: CanvasItem in game.get_tree().get_nodes_in_group("alive"):
		thing.self_modulate.a = _clear_at((thing as Node2D).global_position.x, view)


## The closed doors to both sides that nobody can see through.
func walls_around(level: Level, x: float) -> Vector2:
	var found := Vector2(x - FAR * 2.0, x + FAR * 2.0)
	for door in level.side_doors(): # the level is not in the tree while another one is watched, see Spectator
		if door.hides():
			if door.middle() < x:
				found.x = maxf(found.x, door.middle() - door.hides_from())
			else:
				found.y = minf(found.y, door.middle() + door.hides_from())
	return found


## Where the view ends in the room: gone and clear on the left, clear and gone on the right.
func edges() -> Vector4:
	var left := _x - lerpf(NEAR, _far, smoothstep(0.0, 1.0, open.x))
	var right := _x + lerpf(NEAR, _far, smoothstep(0.0, 1.0, open.y))
	var view := Vector4(left - FADES, left, right, right + FADES)
	if view.x < _wall.x:
		view.x = _wall.x
		view.y = maxf(view.y, _wall.x + FADES_AT_DOOR)
	if view.w > _wall.y:
		view.w = _wall.y
		view.z = minf(view.z, _wall.y - FADES_AT_DOOR)
	return view


## 1 where the survivor sees everything, 0 where nothing alive would be noticed.
func visible_at(x: float) -> float:
	return _clear_at(x, edges())


static func _clear_at(x: float, view: Vector4) -> float:
	return smoothstep(view.x, view.y, x) * (1.0 - smoothstep(view.z, view.w, x))
