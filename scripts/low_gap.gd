class_name LowGap
extends SideDoor
## The ceiling has come down across the hallway. Whoever gets down gets through below it: the survivor by crouching, everybody
## else and the Mimic as Crawl says. It costs all of them time.

## Half the stretch in which nobody can stand up.
const UNDER := 48.0
## The drawing is made around x 6; this puts it in the middle.
const SHIFT := 26.0

## Every one there is, in all places: people ask for the nearest one with each step.
static var _all: Array[LowGap] = []

var _slab := Node2D.new()


func _init() -> void:
	_all.append(self)
	wall_width = 64.0
	grab = Vector2(40, 70)
	doorway_top = 85.0
	mark_at = Vector2(32, 262)
	label_at = Vector2(32, 170)
	reach = 96.0
	visibility_layer = PixelRenderer.ART


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_all.erase(self)


## The one within so many pixels of a spot, or null.
static func near(game: Game, place: String, x: float, reach_of: float) -> LowGap:
	for gap in _all:
		if absf(gap.middle() - x) <= reach_of and gap._is_in(game, place):
			return gap
	return null


## The first one on the way from one spot to another, or null.
static func between(game: Game, place: String, from: float, to: float) -> LowGap:
	var first: LowGap = null
	for gap in _all:
		if (gap.middle() - from) * (gap.middle() - to) < 0.0 and gap._is_in(game, place) and (first == null or absf(gap.middle() - from) < absf(first.middle() - from)):
			first = gap
	return first


## What crawling adds to that way, in pixels.
static func costs(game: Game, place: String, from: float, to: float) -> float:
	return Crawl.COSTS if between(game, place, from, to) else 0.0


func _is_in(game: Game, place: String) -> bool:
	return game.is_loaded(place) and get_parent() == game.place_called(place)


func _ready() -> void:
	super()
	_slab.visibility_layer = PixelRenderer.ART
	_slab.position.x = SHIFT
	_slab.z_index = 1 # the survivor crawls behind it
	_slab.draw.connect(_draw_slab)
	add_child(_slab)


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game and game.level == get_parent() and is_over(game.survivor.world_x):
		game.traces.step_in("dirt", 8)


## Only for the survivor, who has to crouch. The others get down by themselves.
func is_blocking() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game == null or not (game.survivor.crouching or is_over(game.survivor.world_x))


func is_over(x: float) -> bool:
	return absf(x - middle()) < UNDER


## Running into it does not open it.
func _is_shoved() -> bool:
	return false


func hides() -> bool:
	return false


func light_wall() -> Vector4:
	var wall := Vector4(middle() - 6.0, middle() + 6.0, doorway_top, 0.45)
	return wall


func prompt() -> String:
	return "Look"


func second_prompt() -> String:
	return ""


func seen_as() -> String:
	return "The ceiling came down. There is a gap below it."


func use(game: Game) -> void:
	game.say("I'd fit through if I crouch. So would anything else.")


func _draw() -> void:
	draw_set_transform(Vector2(SHIFT, 0))
	# What broke away above, and the rubble at the back wall.
	draw_colored_polygon([Vector2(-52, 85), Vector2(66, 85), Vector2(50, 93), Vector2(24, 90), Vector2(2, 97), Vector2(-30, 91)], Color("0d0e11"))
	_rubble([[-58, 288, 16, 6], [-48, 283, 14, 9], [48, 285, 18, 8], [60, 289, 12, 5], [40, 280, 11, 7]])


func _rubble(stones: Array) -> void:
	for stone: Array in stones:
		draw_rect(Rect2(stone[0], stone[1], stone[2], stone[3]), Color("6b6a63"))
		draw_rect(Rect2(stone[0], stone[1], stone[2], 1), Color("8d8b80"))
		draw_rect(Rect2(stone[0] + stone[2] - 3, stone[1] + 1, 3, stone[3] - 1), Color("4a4a46"))


func _draw_slab() -> void:
	var face := Color("7c7b72")
	# Two slabs lean against each other; their lower edges leave a gap as high as a crouching person.
	_slab.draw_colored_polygon([Vector2(-46, 92), Vector2(-14, 86), Vector2(20, 238), Vector2(-10, 244)], face)
	_slab.draw_colored_polygon([Vector2(-14, 86), Vector2(-6, 88), Vector2(27, 236), Vector2(20, 238)], Color("55544e"))
	_slab.draw_colored_polygon([Vector2(60, 90), Vector2(34, 86), Vector2(-6, 224), Vector2(24, 236)], Color("69685f"))
	_slab.draw_colored_polygon([Vector2(34, 86), Vector2(28, 90), Vector2(-12, 222), Vector2(-6, 224)], Color("4a4a46"))
	for bar: Array in [[-8, 243, 9, 13], [2, 240, -4, 16], [14, 238, 5, 12], [22, 236, 10, 9]]: # bent steel
		var from := Vector2(bar[0], bar[1])
		_slab.draw_line(from, from + Vector2(bar[2], bar[3]), Color("6d4636"), 1.0)
	for crack: Array in [[-30, 110, -18, 150], [-18, 150, -20, 176], [-20, 176, -6, 204], [40, 112, 30, 150], [30, 150, 22, 196]]:
		_slab.draw_line(Vector2(crack[0], crack[1]), Vector2(crack[2], crack[3]), Color("4a4a46"), 1.0)
	_slab.draw_line(Vector2(-46, 92), Vector2(-14, 86), Color("9a988c"), 1.0)
