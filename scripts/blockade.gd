class_name Blockade
extends SideDoor
## Furniture piled up across a whole hallway. Only an axe gets through, and then it stays open.

const DUST := 6

@export var picture: Texture2D = preload("res://art/barricade.png")
## Game minutes of chopping.
@export var minutes := 10.0

## From 0 to 1.
var done := 0.0
var _work := Work.new()
var _game: Game
var _dust: Array = []
var _shake := 0.0


func _init() -> void:
	grab = Vector2(40, 60)
	mark_at = Vector2(6, 230)
	label_at = Vector2(6, 150)
	reach = 62.0
	visibility_layer = PixelRenderer.ART


func prompt() -> String:
	if broken:
		return ""
	var game := get_tree().get_first_node_in_group("game") as Game
	return "Hold to break through" if game and game.inventory.has("fire_axe") else "Push"


func use(game: Game) -> void:
	if broken:
		return
	if game.inventory.has("fire_axe"):
		_game = game
		_work.start(game, Vector2(middle(), 230), Work.CHOP, true)
	else:
		game.be_heard(game.survivor.position, 0.2)
		game.say("Wedged tight. It would take an axe.")


func _process(delta: float) -> void:
	super(delta)
	if broken and is_inside_tree():
		var walker := get_tree().get_first_node_in_group("game") as Game
		if walker and walker.level == get_parent() and absf(walker.survivor.world_x - middle()) < 40.0:
			walker.traces.step_in("dirt", 8)
	for bit: Array in _dust:
		bit[1].y += 220.0 * delta
		bit[0] += bit[1] * delta
	_dust = _dust.filter(func(bit: Array) -> bool: return bit[0].y < floor_top + 20.0)
	if _shake > 0.0 or _dust:
		_shake = maxf(0.0, _shake - delta * 5.0)
		queue_redraw()
	var worked := _work.update(delta)
	if worked == 0.0:
		return
	if _work.struck:
		be_struck()
	done = minf(1.0, done + worked / (minutes / 60.0 * _game.clock.seconds_per_hour))
	if done >= 1.0:
		break_open()
		_work.stop()
		_game.sounds.play("wall_falls", _game, middle())
		_game.say("That's enough to get through.")


## A blow from anybody.
func be_struck() -> void:
	_shake = 1.0
	for i in DUST:
		_dust.append([Vector2(wall_width / 2.0 + randf_range(-20, 20), randf_range(205, 250)), Vector2(randf_range(-40, 40), randf_range(-50, 0))])


## Some light gets past, so the heap is not lit on one half only.
func light_wall() -> Vector4:
	var wall := super()
	wall.w = maxf(wall.w, 0.4)
	return wall


## The whole heap can be seen, but nothing behind it.
func hides_from() -> float:
	return picture.get_width() / 2.0


func stops_mimics() -> bool:
	return true


func break_open() -> void:
	super()
	done = 1.0
	var game := _game if _game or not is_inside_tree() else get_tree().get_first_node_in_group("game") as Game
	if game:
		game.event_log.note("barricade", "The barricade across the hall is cleared", (get_parent() as Level).scene_file_path)
	queue_redraw()


func _draw() -> void:
	var size := picture.get_size()
	var left := floorf(wall_width / 2.0 - size.x / 2.0)
	var foot := floor_top + 12.0
	if broken:
		var rubble := preload("res://art/rubble.png")
		draw_texture(rubble, Vector2(floorf(wall_width / 2.0 - rubble.get_width() / 2.0), foot - rubble.get_height()))
		# What is left of it leans against the wall.
		draw_texture_rect_region(picture, Rect2(left - 14.0, foot - 44.0, size.x * 0.3, 34), Rect2(0, size.y - 34.0, size.x * 0.3, 34))
	else:
		# It sinks with every blow, and pieces of it are missing.
		var gone := floorf(done * 0.45 * size.y)
		var shift := roundf(1.5 * _shake * sin(_shake * TAU))
		for x in range(0, int(size.x), 4):
			var chipped := floorf(gone * (0.55 + 0.45 * absf(sin(x * 1.7))))
			draw_texture_rect_region(picture, Rect2(left + x + shift, foot - size.y + gone, 4, size.y - gone), Rect2(x, chipped, 4, size.y - gone))
	for bit: Array in _dust:
		draw_rect(Rect2((bit[0] as Vector2).floor(), Vector2.ONE), Color("a08a6c"))


func what() -> String:
	return "Pile of furniture"
