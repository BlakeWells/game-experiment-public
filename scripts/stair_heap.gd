class_name StairHeap
extends SideDoor
## Furniture that somebody threw down the stairs, seen from above or from below: a whole storey of it between floor 21 and floor 20,
## or a small heap between floor 23 and floor 22. Both sides are one heap: the hours of work count for both, and so do those of
## everybody else (Building.clear_post, Building.clear_barricade).
## The survivor pulls it apart by hand, or twice as fast with an axe, some hours at a time. It is loud and makes tired.

const WITH_AXE := 2.0
## Hours at a time, and what one of them costs.
const SHIFT := 2.0
const COSTS := {"rest": -0.02, "food": -0.012, "water": -0.012}
const TOO_TIRED := 0.12
const LOUD := 0.8
const PIECES := [ # what, how far in, how high above the steps, and how it lies: in quarters of a turn
	["shelf", 112, 0, 0], ["wardrobe_old", 68, 0, 0], ["fridge", 128, 0, 0], ["sofa", 84, 40, 1], ["desk_student", 26, 44, 2], ["mattress", 96, 120, 0],
	["armchair", 46, 120, 0], ["bed", 40, 104, 0], ["wardrobe", 6, 0, 1], ["chair", 20, 98, 2], ["washer", -4, 0, 0], ["coffee_table", -8, 88, 1], ["suitcase", -34, 0, 0]]
const FEW := [["shelf", 74, 0, 0], ["wardrobe_old", 34, 0, 0], ["desk_student", 8, 0, 0], ["armchair", 40, 92, 0], ["mattress", 6, 60, 0], ["chair", -26, 0, 2]]
## So steep are the flights.
const SLOPE := 140.0 / 196.0
const FOOT := 334.0

## It lies on the flight up, at the left end. Otherwise on the one down, at the right end.
@export var above := false
## The heap between floor 23 and floor 22.
@export var is_small := false

var _shown := -1
var _pictures := {}


func _init() -> void:
	grab = Vector2(50, 70)
	mark_at = Vector2(6, 230)
	label_at = Vector2(6, 130)
	reach = 70.0
	visibility_layer = PixelRenderer.ART
	for piece: Array in PIECES + FEW:
		_pictures[piece[0]] = load("res://art/%s.png" % piece[0])


func _played() -> Game:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("game") as Game


func _hours_left() -> int:
	return ceili(_takes() - _done())


func _takes() -> float:
	return Building.BARRICADE_TAKES if is_small else Building.POST_TAKES


func _done() -> float:
	return _played().building.barricade_work if is_small else _played().building.post_work


func _is_shut() -> bool:
	return _played().building.barricade_shut if is_small else _played().building.post_shut


func _pieces() -> Array:
	return FEW if is_small else PIECES


func prompt() -> String:
	return "" if is_open or _played() == null else "Work on it for %d hours" % SHIFT


func what() -> String:
	return "Furniture across the stairs" if is_small else "A whole storey of furniture"


func seen_as() -> String:
	return "" if is_open or _played() == null else "%s, %d hours of work left" % [what(), _hours_left()]


func second_prompt() -> String:
	return "" if is_open else "Look"


func second_use(game: Game) -> void:
	if is_open:
		return
	var others := " Two could do it in half of that." if _hours_left() > 6 else ""
	var sight := "A few pieces, wedged between the walls. " if is_small else ("Wardrobes, beds, a fridge, all the way up. " if above else "Wardrobes, beds, a fridge, all the way down to 20. ")
	game.say(sight + "%d hours of work, for one.%s" % [_hours_left(), others])


func use(game: Game) -> void:
	if is_open or not game.survivor.is_free() or game.is_between_places():
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
	elif game.mimic.gap() < 500.0:
		game.say("Not now.")
	elif game.needs.levels.rest < TOO_TIRED:
		game.say("I can't lift anything any more. Sleep first.")
	else:
		await _work(game)


func _work(game: Game) -> void:
	for blow in 2:
		game.sounds.play("beat", game, middle(), 0.6)
		game.noise.emit(Vector2(middle(), 230.0), LOUD)
		await game.stand_facing(middle(), 0.7)
		if game.is_seized() or game.level != get_parent():
			return
	var axe := game.inventory.has("fire_axe")
	var hours: float = await game.work_for(SHIFT)
	for id: String in COSTS:
		game.needs.take({id: COSTS[id] * hours})
	var worth := hours * (WITH_AXE if axe else 1.0)
	if game.building.clear_barricade(worth) if is_small else game.building.clear_post(worth):
		game.say("That was the last of it.")
	elif hours >= SHIFT:
		game.say("%s. %d hours left." % [WatchPage.clock_words(game.clock.hour), _hours_left()])


func _process(delta: float) -> void:
	super(delta)
	var game := _played()
	if game == null:
		return
	if not _is_shut() and not is_open:
		is_open = true
	if _left() != _shown:
		_shown = _left()
		queue_redraw()


## How many pieces are still there. The one that wedges the others goes last.
func _left() -> int:
	return ceili(_pieces().size() * (1.0 - _done() / _takes())) if _is_shut() else 0


## Others walk through places that are not on the screen, where nothing opens it by itself.
func is_blocking() -> bool:
	return super() and (_played() == null or _is_shut())


func _is_shoved() -> bool:
	return false


func _can_be_mended() -> bool:
	return false


func stops_mimics() -> bool:
	return true


## Light finds its way over it.
func light_wall() -> Vector4:
	var wall := super()
	wall.w = 1.0
	return wall


func _draw() -> void:
	var side := -1.0 if above else 1.0
	for i in maxi(_shown, 0):
		var piece: Array = _pieces()[i]
		var picture: Texture2D = _pictures[piece[0]]
		var size := picture.get_size()
		var turned: bool = piece[3] % 2 == 1
		var high := size.x if turned else size.y
		var x: float = wall_width / 2.0 + side * (piece[1] + 24.0)
		var foot: float = FOOT - i % 3 * 4.0 - piece[2] - side * -1.0 * maxf(0.0, piece[1]) * SLOPE
		draw_set_transform(Vector2(x, foot - high / 2.0).floor(), piece[3] * PI / 2.0)
		draw_texture(picture, (-size / 2.0).floor())
	draw_set_transform(Vector2.ZERO)
