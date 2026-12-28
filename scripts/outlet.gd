class_name Outlet
extends Node2D
## Two sockets low on the wall. What needs one has to stand near enough for its cord. Draws the cords, so that they
## run behind the furniture.

## How far a cord reaches along the floor, and what has one, by its picture.
const CORD := 96.0
const CORDS := ["floor_lamp", "lamp_night", "lamp_globe", "lamp_desk", "lamp_child", "lamp_radio", "lamp_arc", "microwave", "record_player", "heater", "portable_ac", "spy_desk"]
## Furniture with an outlet behind it, because something on it had a cord all along.
const WIRED := ["desk", "desk_lux", "nightstand", "nightstand_lux", "child_desk", "radio_desk", "gaming_desk", "hacker_desk", "desk_standing"]
const PLATE := Color("b9b8b0")
const EDGE := Color("83888a")
const HOLE := Color("2a2d31")
const CABLE := Color("17191c")
const LOOKS_EVERY := 0.4

## How far from here each cord in it starts, across and down.
var _cords: Array[Vector2] = []
var _wait := 0.0


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func _enter_tree() -> void:
	add_to_group("outlets")


## The nearest one that a cord from `x` reaches, not through a wall. Null if there is none.
static func near(level: Level, x: float) -> Outlet:
	var best: Outlet = null
	for node in level.get_children():
		if node is Outlet and absf(node.position.x - x) < (absf(best.position.x - x) if best else CORD) and _is_same_room(level, x, node.position.x):
			best = node
	return best


## Whether a cord finds a socket from here at all, seen or behind a desk.
static func reaches(level: Level, x: float) -> bool:
	return near(level, x) != null or level.get_children().any(func(node: Node) -> bool:
		return node is Sprite2D and node.visible and Hauling.picture_of(node) in WIRED and Hauling.box_of(node).grow(6.0).has_point(Vector2(x, node.position.y + 1.0)))


static func _is_same_room(level: Level, a: float, b: float) -> bool:
	for node in level.get_children():
		if node is SideDoor and node.middle() > minf(a, b) and node.middle() < maxf(a, b):
			return false
	return true


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	var found: Array[Vector2] = []
	var level := get_parent() as Level
	for node in level.get_children():
		var sprite := node as Sprite2D
		if sprite == null or not sprite.visible or not Hauling.picture_of(sprite) in CORDS or not Electric.is_in(level, sprite):
			continue
		var box := Hauling.box_of(sprite)
		if Outlet.near(level, box.get_center().x) == self:
			found.append(Vector2(box.get_center().x + clampf(position.x - box.get_center().x, -box.size.x * 0.4, box.size.x * 0.4), box.end.y - 3.0) - position)
	if found != _cords:
		_cords = found
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-4, -6, 8, 12), EDGE)
	draw_rect(Rect2(-4, -6, 7, 11), PLATE)
	for i in 2:
		for x: int in [-2, 1]:
			draw_rect(Rect2(x, -4 + i * 5, 1, 2), HOLE)
	for i in _cords.size(): # down from the plug, along the foot of the wall, up to the thing
		var to := _cords[i].round()
		var socket := Vector2(-3, -4 + mini(i, 1) * 5)
		draw_rect(Rect2(socket, Vector2(6, 3)), CABLE)
		var low := maxf(to.y, 15.0) + i
		draw_rect(Rect2(0, socket.y + 3, 1, low - socket.y - 3), CABLE)
		draw_rect(Rect2(minf(0, to.x), low, absf(to.x) + 1, 1), CABLE)
		draw_rect(Rect2(to.x, minf(to.y, low), 1, absf(low - to.y) + 1), CABLE)
