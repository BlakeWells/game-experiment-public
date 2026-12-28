class_name CameraWall
extends Node2D
## A wall of small screens in a security room. Each shows what one camera of `net` really sees, and they get a new picture one
## after the other. They run on the power of the room. It is only a view: to look closely one uses the computer below it.

const COLUMNS := 3
const ROWS := 2
const TILE := Vector2i(66, 36)
const GAP := 5
## Seconds until the next one of them gets a new picture.
const EVERY := 0.9
const FRAME := Color("14171b")
const EDGE := Color("3d434c")
const DEAD := Color("0a0c0f")
const NOTHING := Color("1a2024")
const SHINES := 0.5

@export var net := "cctv_20"

var glow := PixelLight.new()
## By screen: the picture that it got last, or null without a signal.
var pictures: Array = []
var _feed: CameraPicture
var _next := 0.0
var _turn := 0
## Pictures until the camera has drawn the one that was asked for. -1 while none was.
var _waits := -1
var _frames := Node2D.new()
var _lit := Node2D.new()


func _init() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	pictures.resize(COLUMNS * ROWS)
	glow.kind = PixelLight.Kind.GLOW
	glow.color = Color(0.55, 0.78, 0.8)
	glow.energy = SHINES
	glow.reach = 120.0


func _ready() -> void:
	_frames.visibility_layer = PixelRenderer.ART
	_frames.draw.connect(_draw_frames)
	add_child(_frames)
	_lit.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	_lit.draw.connect(_draw_lit)
	add_child(_lit)
	add_child(glow)


func is_running() -> bool:
	return glow.current_energy() > 0.02


## The place of one screen, measured from the middle of the wall.
static func tile(i: int) -> Rect2:
	var step := Vector2(TILE) + Vector2(GAP, GAP)
	var all := step * Vector2(COLUMNS, ROWS) - Vector2(GAP, GAP)
	return Rect2((Vector2(i % COLUMNS, i / COLUMNS) * step - all / 2.0).floor(), TILE)


func _process(delta: float) -> void:
	_lit.visible = is_running()
	var game := get_tree().get_first_node_in_group("game") as Game
	if not _lit.visible or game == null or game.level != get_parent():
		return
	if _feed == null:
		_feed = CameraPicture.new()
		_feed.is_seen = false
		_feed.setup(game, null, [], Cctv.places_of(net))
		add_child(_feed)
	if _feed.is_looking_for_them():
		_feed.look(0.0)
		return
	if _feed.cameras.is_empty():
		return
	if _waits > 0:
		_waits -= 1
		if _waits == 0:
			_take()
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	_turn = (_turn + 1) % _feed.cameras.size()
	_feed.index = _turn
	_feed.turn_to(0)
	if _feed.gets_picture():
		_feed.look(CameraPicture.EVERY)
		_waits = 3
	else:
		pictures[_turn % pictures.size()] = null
		_lit.queue_redraw()


func _take() -> void:
	var image := _feed.picture().get_image()
	if image == null or image.is_empty(): # without a screen, in checks
		return
	image.resize(TILE.x - 4, TILE.y - 4, Image.INTERPOLATE_TRILINEAR)
	pictures[_turn % pictures.size()] = ImageTexture.create_from_image(image)
	_lit.queue_redraw()


func _draw_frames() -> void:
	for i in pictures.size():
		var box := tile(i)
		_frames.draw_rect(box, FRAME)
		_frames.draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), EDGE)
		_frames.draw_rect(box.grow(-2), DEAD)


func _draw_lit() -> void:
	for i in pictures.size():
		var box := tile(i).grow(-2)
		if pictures[i]:
			_lit.draw_texture(pictures[i], box.position)
		else:
			_lit.draw_rect(box, NOTHING)
