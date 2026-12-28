class_name WallCamera
extends Interactable
## A camera high on the wall. A laptop with `cameras` shows what it sees. See CameraPicture.

## While somebody looks through it, a few times a second.
signal watched(camera: WallCamera, seconds: float)

const PICTURE := preload("res://art/wall_camera.png")
const FALLS := 0.7

@export var camera_name := "Camera"
@export var broken := false

## The Father takes no notice of it: neither of its light nor of who looks through it.
var ignored := false

var _light := GlowDots.new()


func _init() -> void:
	grab = Vector2(12, 12)
	visibility_layer = PixelRenderer.ART


func _enter_tree() -> void:
	super()
	add_to_group("wall_cameras")


func _ready() -> void:
	add_child(_light)
	_show_light()


func prompt() -> String:
	return "Look"


func seen_as() -> String:
	return "Torn off its bracket" if broken else "Camera. Its light is on."


func use(game: Game) -> void:
	game.say("Something pulled it off the wall." if broken else "The light is on. Is anyone watching?")


## Something tore it down.
func break_it(game: Game) -> void:
	if broken:
		return
	broken = true
	game.sounds.play_from(level().scene_file_path, "plug_out", game, place_in_level().x, FALLS)
	if is_inside_tree():
		game.noise.emit(global_position, FALLS)
	else:
		game.hint_from(level().scene_file_path, place_in_level().x, FALLS)
	_show_light()
	queue_redraw()


func level() -> Level:
	var node: Node = self
	while not node is Level:
		node = node.get_parent()
	return node


## Its place in the room, also while the room is not on screen.
func place_in_level() -> Vector2:
	return place_of(self, level())


static func place_of(node: Node2D, within: Node) -> Vector2:
	var at := Vector2.ZERO
	var one: Node = node
	while one != within and one != null:
		if one is Node2D:
			at = (one as Node2D).transform * at
		elif one is Control:
			at += (one as Control).position
		one = one.get_parent()
	return at


func _show_light() -> void:
	_light.put([] if broken else [[Rect2(-7, 1, 1, 1), Color("c4694f")]])


func _draw() -> void:
	var size := PICTURE.get_size()
	if not broken:
		draw_texture(PICTURE, -(size / 2.0).floor())
		return
	draw_rect(Rect2(3, -2, 4, 5), Color("4e555f")) # the bracket and a loose wire
	draw_rect(Rect2(4, 3, 1, 9), Color("23272e"))
	draw_rect(Rect2(3, 11, 1, 4), Color("8c3f36"))
	var foot := level().floor_top + 14.0 - place_in_level().y
	draw_set_transform(Vector2(6, foot), PI / 2.0)
	draw_texture(PICTURE, -Vector2(size.x, size.y / 2.0).floor())
