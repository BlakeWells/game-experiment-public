class_name WayArrows
extends Control
## The name of the next hall and a small arrow, faint, at the ends of a hall where it goes on round the corner. They fade in
## as the survivor comes near that end.

const INK := Color("d9d6c6")
const FAINT := 0.38
## How near to the end they begin to show, and where they are as clear as they get.
const NEAR := Vector2(420, 180)
## How high over the floor, at the left and the right end. The left one keeps below the list of sounds, see HeardSounds.
const ABOVE := [158.0, 200.0]
const EDGE := 14.0
## How often they breathe in a second. Never a flash.
const PULSE := 0.45

var _game: Game
var _time := 0.0


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_time += delta
	visible = _game.level != null and _game.building.is_hall(_game.level.scene_file_path) and not (_game.computer.visible or _game.is_at_start() or _game.watching_someone() or _game._is_looking_after_things())
	queue_redraw()


## How clear the arrow at one end is, from 0 to 1.
func ink_at(side: float) -> float:
	var level := _game.level
	if not (level.left_to if side < 0.0 else level.right_to):
		return 0.0
	return smoothstep(NEAR.x, NEAR.y, absf((level.walk_from if side < 0.0 else level.walk_to) - _game.survivor.world_x))


## What the hall behind one end is called. It is not loaded for this: that takes long, and changes what is in it.
func name_at(side: float) -> String:
	var path := _game.level.left_to if side < 0.0 else _game.level.right_to
	if _game.is_loaded(path):
		return _game.place_called(path).place_name
	var hall := Building.short(path)
	return GameMap.data(hall).get("level", {}).get("place_name", MapPage.hall_name(_game.building.floor_of(path), hall))


func _draw() -> void:
	var zoom := BagScreen.zoom_for(_game.size)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * zoom)
	var room := (_game.size / zoom).floor()
	for side: float in [-1.0, 1.0]:
		var ink := ink_at(side) * FAINT
		if ink <= 0.0:
			continue
		var end := _game.level.walk_from if side < 0.0 else _game.level.walk_to
		var at := (_game.screen.to_screen(Vector2(end, Stash.FLOOR - ABOVE[int(side > 0.0)])) / zoom).floor()
		at.x = clampf(at.x, EDGE, room.x - EDGE)
		_arrow(at + Vector2(-side * 5.0, 0), side, ink * (0.65 + 0.35 * cos(_time * PULSE * TAU)))
		var words := name_at(side)
		_write(Vector2(at.x - 10.0 - Words.width(words) if side > 0.0 else at.x + 11.0, at.y + 4.0), words, ink * 1.15)


func _arrow(at: Vector2, side: float, ink: float) -> void:
	for y in range(-4, 5):
		var box := Rect2(at + Vector2(side * (4 - absi(y)) - (1.0 if side < 0.0 else 0.0), y), Vector2(2, 1))
		draw_rect(Rect2(box.position + Vector2.ONE, box.size), Color(0, 0, 0, ink * 0.6))
		draw_rect(box, Color(INK, ink))


func _write(at: Vector2, words: String, ink: float) -> void:
	draw_string(BagScreen.FONT, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, ink * 0.7))
	draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK, ink))
