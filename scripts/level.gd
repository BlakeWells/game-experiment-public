class_name Level
extends Node2D
## One place the player can be in. The sizes tell the renderer where things sit in its picture.

## How far one walks into the dark at an end before the corner is turned.
const ROUND_CORNER := 90.0
## So far from the end of the picture one sees all of somebody.
const IN_SIGHT := 64.0

@export var width := 1680.0
## Where it begins, for places that grew to the left later. `width` is still where it ends.
@export var start := 0.0
## What it says beside the watch. Floor 0 says nothing.
@export var place_name := ""
@export var floor_number := 0
## The places round the corner at the left and right end, if one can walk on there.
@export_file("*.tscn") var left_to := ""
@export_file("*.tscn") var right_to := ""
## The hall whose switch feeds this place. Empty for the halls themselves.
@export_file("*.tscn") var section := ""
## How far the survivor can walk.
@export var walk_from := 24.0
@export var walk_to := 1656.0
@export var window_top := 103.0
@export var floor_top := 292.0
@export var floor_bottom := 342.0
@export var ceiling := 85.0
@export var feet_y := 316.0
## Height of the city outside the windows.
@export var city_y := 100.0
## Where this place is along the building, so every place looks out at the same city.
@export var city_x := 0.0
## Outside there is no glass in front of the city.
@export var outdoors := false
## Off where the windows have no panes yet.
@export var glazed := true
## Light that is left far away from any window. 0 is pitch black.
@export_range(0.0, 1.0) var gloom := 0.1
## How much of the daylight, and of the view, gets through the glass. This is only how it looks: people and the mimic see
## by the full light. Low where a large window would wash out everything in front of it.
@export_range(0.0, 1.0) var daylight := 1.0
## A duct: there is only room for whoever crouches.
@export var low := false
## Shine of the floor.
@export_range(0.0, 1.0) var reflection := 1.0
## Off for corridors with daylight, where lamps are drowned out by the sun.
@export var lamps_work_by_day := false
## Smoke drifting through the light. 0 is clean air.
@export_range(0.0, 2.0) var haze := 0.0
@export var power := true
## Stairs that one walks on: points of the floor, each its x and how high it lies there, from left to right. Flat when empty.
@export var steps: PackedVector2Array = []
## Dark shapes close to the camera, each as "name place": see foreground.gd.
@export var near_things: PackedStringArray = []


## The doors, gates and heaps of furniture in here, in their order. People ask for them many times in every frame, so they are
## only looked for again once something was added or taken away.
## How far from the glass the sun is still felt, see Game.DAYLIGHT.
const SUN_REACHES := 300.0
var _side_doors: Array[SideDoor] = []
var _knows_side_doors := false
var _stashes: Array[Stash] = []
var _knows_stashes := false
var _pieces: Array[Node2D] = []
var _knows_pieces := false
## By window: its blinds, or null.
var _windows := {}
var _knows_windows := false


func _init() -> void:
	child_order_changed.connect(func() -> void:
		_knows_side_doors = false
		_knows_stashes = false
		_knows_pieces = false
		_knows_windows = false)


func _ready() -> void:
	set_power(power)


func side_doors() -> Array[SideDoor]:
	if not _knows_side_doors:
		_side_doors.clear()
		for node in get_children():
			if node is SideDoor:
				_side_doors.append(node)
		_knows_side_doors = true
	return _side_doors


## Everything in here that can hold something, heaps on the floor and bodies as well.
func stashes() -> Array[Stash]:
	if not _knows_stashes:
		_stashes.clear()
		for node in get_children():
			if node is Stash:
				_stashes.append(node)
		_knows_stashes = true
	return _stashes


## Whatever lies on the floor in here and can be heard when somebody steps on it, see Trash.
func pieces() -> Array[Node2D]:
	if not _knows_pieces:
		_pieces.clear()
		for node in get_children():
			if node is Litter or node is BrokenGlass or node is Shards or node is Tripwire:
				_pieces.append(node)
		_knows_pieces = true
	return _pieces


## How much of the sun falls on a spot at noon, from 0 to 1: all of it outside, and inside only what comes through a window
## nearby, past its blinds.
func sun_at(x: float) -> float:
	if outdoors:
		return 1.0
	if not _knows_windows:
		_windows.clear()
		var blinds := get_children().filter(func(node: Node) -> bool: return node is WindowBlinds)
		for node in get_children():
			if node is WindowLight:
				_windows[node] = null
				for one: WindowBlinds in blinds:
					if one.get_node_or_null(one.window) == node:
						_windows[node] = one
		_knows_windows = true
	var most := 0.0
	for window: WindowLight in _windows:
		var away := maxf(maxf(window.position.x + window.panes[0].x - x, x - window.position.x - window.panes[-1].y), 0.0)
		most = maxf(most, (_windows[window].lets_in() if _windows[window] else window.open) * smoothstep(SUN_REACHES, 60.0, away))
	return most


## How much higher than usual the floor lies at `x`. Below 0 on the way down.
func height_at(x: float) -> float:
	if steps.is_empty():
		return 0.0
	if x <= steps[0].x:
		return steps[0].y
	for i in range(1, steps.size()):
		if x < steps[i].x:
			return remap(x, steps[i - 1].x, steps[i].x, steps[i - 1].y, steps[i].y)
	return steps[-1].y


## Whether the floor slopes there.
func is_on_stairs(x: float) -> bool:
	return not is_equal_approx(height_at(x - 2.0), height_at(x + 2.0))


## Also for a place that nobody is in at the moment.
func set_power(on: bool) -> void:
	power = on
	for node: Node in find_children("*", "", true, false):
		if node is PixelLight:
			node.powered = on
		elif node.is_in_group("needs_power"):
			node.visible = on


## Walking space around `x`: closed doors count as walls.
func space_around(x: float) -> Vector2:
	var space := Vector2(walk_from - (ROUND_CORNER if left_to else 0.0), walk_to + (ROUND_CORNER if right_to else 0.0))
	for door: SideDoor in _mine("side_doors"):
		if door.is_blocking():
			if door.middle() > x:
				space.y = minf(space.y, door.middle() - door.wall_width / 2.0 - SideDoor.CLEARANCE + 6.0)
			else:
				space.x = maxf(space.x, door.middle() + door.wall_width / 2.0 + SideDoor.CLEARANCE - 6.0)
	return space


## Where somebody can be: nobody walks on into the wall or out of the picture.
func within(x: float) -> float:
	return clampf(x, walk_from, walk_to)


## Where somebody can stay. A hall goes on right to its end, but whoever stands there is half outside of the picture.
func to_stand(x: float) -> float:
	return clampf(x, maxf(walk_from, IN_SIGHT), minf(walk_to, width - IN_SIGHT))


func _mine(group: String) -> Array[Node]:
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return is_ancestor_of(node))
