class_name MainBoard
extends Interactable
## The board in the main electrical room: one lamp for each floor, lit while the
## generator there runs. Up close it is a GeneratorPanel, which also shows what gets through the cabinets.

const PICTURE := preload("res://art/main_board.png")
const FLOORS := [26, 25, 24, 23, 22, 21, 20]
const ON := Color("86ab8c")
const OFF := Color("4a3330")
## The lamps stand in two rows, from the middle of the picture.
const LAMPS_AT := Vector2(-27, -16)
const APART := Vector2(15, 16)

var _shown := []
var _glow := GlowDots.new()


func _init() -> void:
	grab = Vector2(38, 26)
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	add_child(_glow)


func _find_game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


func prompt() -> String:
	return "Read the board"


func seen_as() -> String:
	return "The generators of all floors"


## A floor on a map of its own that needs no generator counts as one that runs.
static func runs(game: Game, number: int) -> bool:
	return game.building.is_engine_on(number) or not Building.GENERATORS.has(number) and game.building.live.get(number, false)


func use(game: Game) -> void:
	GeneratorPanel.open(game, self)


func _process(_delta: float) -> void:
	var game := _find_game()
	if game == null:
		return
	var now := FLOORS.map(func(number: int) -> bool: return runs(game, number))
	if now == _shown:
		return
	_shown = now
	queue_redraw()
	var dots := []
	for i in FLOORS.size():
		if now[i]:
			dots.append([Rect2(_lamp(i), Vector2(3, 3)), ON])
	_glow.put(dots)


static func _lamp(i: int) -> Vector2:
	return LAMPS_AT + Vector2(i % 4, i / 4) * APART


func _draw() -> void:
	draw_texture(PICTURE, -(PICTURE.get_size() / 2.0).floor())
	for i in FLOORS.size():
		draw_rect(Rect2(_lamp(i), Vector2(3, 3)), OFF)
		_digits(str(FLOORS[i]), _lamp(i) + Vector2(-2, 5))


func _digits(words: String, at: Vector2) -> void:
	for i in words.length():
		var glyph: String = PixelText.GLYPHS[words[i]]
		for k in glyph.length():
			if glyph[k] == "1":
				draw_rect(Rect2(at + Vector2(i * 4 + k % 3, k / 3), Vector2.ONE), Color("9ea4a8"))
