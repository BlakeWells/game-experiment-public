class_name Foreground
extends Control
## Dark shapes close to the camera. They slide past faster than the room, which gives it depth.
## Each place lists its own in `near_things` (level.gd): a name from SHAPES and where the middle of the
## picture is when the shape is in the middle too. Keep them few, and 400 apart. dev/depth checks that
## they stay clear of doors and of whatever the survivor stands at.

## How much faster than the room they move.
const FASTER := 1.6
## `top` is the height in the room of the upper edge.
const SHAPES := {
	"cable": {size = Vector2i(150, 48), top = 82.0},
	"pipe": {size = Vector2i(190, 30), top = 86.0},
	"frame_left": {size = Vector2i(40, 300), top = 80.0},
	"frame_right": {size = Vector2i(40, 300), top = 80.0},
	"leaves": {size = Vector2i(170, 76), top = 306.0},
}
const COLOR := Color(0.016, 0.018, 0.024)
## How wide the soft edge is: they are too close to be sharp.
const SOFT := 3.5
const ORDER := [0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34]

static var _pictures := {}

var _screen: PixelRenderer
## Each is a name and its place.
var _things: Array = []
var _level: Level


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_near(screen: PixelRenderer, level: Level, clear: bool, looking: float, delta: float) -> void:
	_screen = screen
	if level != _level:
		_level = level
		_things.clear()
		for line in level.near_things:
			_things.append([line.get_slice(" ", 0), line.get_slice(" ", 1).to_float()])
	# Away while the eyes are on something.
	modulate.a = minf(move_toward(modulate.a, 0.0 if clear else 1.0, delta * 3.0), 1.0 - looking)
	visible = modulate.a > 0.0 and not _things.is_empty()
	queue_redraw()


## Where each shape is right now, measured in the room at the depth of the wall.
func covers() -> Array[Rect2]:
	var all: Array[Rect2] = []
	var middle := _screen.to_room(_screen.position + _screen.size / 2.0).x
	for thing: Array in _things:
		var shape: Dictionary = SHAPES[thing[0]]
		var wide := Vector2(shape.size)
		all.append(Rect2(Vector2(middle + (thing[1] - middle) * FASTER - wide.x / 2.0, shape.top), wide))
	return all


func _draw() -> void:
	if _screen == null:
		return
	var window := get_viewport_rect()
	var places := covers()
	for i in places.size():
		var from := _screen.to_screen(places[i].position).round()
		var box := Rect2(from, _screen.to_screen(places[i].end).round() - from)
		if box.intersects(window):
			draw_texture_rect(_picture(_things[i][0]), box, false)


static func _picture(id: String) -> Texture2D:
	if _pictures.has(id):
		return _pictures[id]
	var wide: Vector2i = SHAPES[id].size
	var image := Image.create_empty(wide.x, wide.y, false, Image.FORMAT_RGBA8)
	for y in wide.y:
		for x in wide.x:
			# From inside to outside in four steps, dithered like the rest of the room.
			var part := clampf(0.5 - _outside(id, Vector2(x + 0.5, y + 0.5), Vector2(wide)) / SOFT, 0.0, 1.0)
			image.set_pixel(x, y, Color(COLOR, minf(floorf(part * 4.0 + ORDER[(y & 3) * 4 + (x & 3)]) / 4.0, 1.0)))
	_pictures[id] = ImageTexture.create_from_image(image)
	return _pictures[id]


## Distance from the edge of a shape: below 0 is inside.
static func _outside(id: String, at: Vector2, wide: Vector2) -> float:
	match id:
		"cable": # two loops that hang from the ceiling, one lower than the other
			var part := at.x / wide.x * 2.0 - 1.0
			var one := _loop(at.y, part, 38.0, wide.x) - 2.6
			return minf(one, _loop(at.y, part * 1.25 + 0.2, 23.0, wide.x) - 1.8)
		"pipe": # with a joint and a bracket, and bent up into the ceiling at both ends
			var tube := absf(at.y - 16.0) - 6.0
			var joint := maxf(absf(at.x - 122.0) - 5.0, absf(at.y - 16.0) - 9.0)
			var bracket := maxf(absf(at.x - 58.0) - 2.5, at.y - 15.0)
			var ends := maxf(absf(absf(at.x - wide.x / 2.0) - wide.x / 2.0 + 12.0) - 6.0, at.y - 16.0)
			tube = maxf(tube, absf(at.x - wide.x / 2.0) - wide.x / 2.0 + 6.0)
			return minf(minf(tube, ends), minf(joint, bracket))
		"frame_left": return minf(at.x - 25.0, maxf(at.x - 32.0, absf(at.y - 150.0) - 5.0))
		"frame_right": return minf(15.0 - at.x, maxf(8.0 - at.x, absf(at.y - 150.0) - 5.0))
		"leaves":
			var least := 99.0
			for i in 11:
				var root := Vector2(48.0 + i * 7.0, wide.y + 4.0)
				var tip := Vector2(6.0 + i * 15.5, 8.0 + absf(i - 5.0) * 3.5 + (i % 3) * 8.0)
				var along := clampf((at - root).dot(tip - root) / root.distance_squared_to(tip), 0.0, 1.0)
				var bend := Vector2(0, -7.0 * sin(PI * along)) # the leaf curves over
				least = minf(least, at.distance_to(root.lerp(tip, along) + bend) - 7.5 * sin(PI * clampf(along * 0.85 + 0.12, 0.0, 1.0)))
			return least
	return 99.0


static func _loop(y: float, part: float, deep: float, wide: float) -> float:
	if absf(part) > 1.0:
		return 99.0
	var slope := 2.0 * deep * part / (wide / 2.0)
	return absf(y - deep * (1.0 - part * part)) / sqrt(1.0 + slope * slope)
