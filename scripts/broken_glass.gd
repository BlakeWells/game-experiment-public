class_name BrokenGlass
extends Interactable
## A stretch of floor covered in glass. Every normal step on it can be heard; sneaking takes the edge off.
## It gives everybody else away as well, the mimic too: see Trash.

const LOUD := 0.72
const CAREFUL := 0.16
const EVERY := 24.0

## Half its width.
@export var half := 52.0

var _to_step := 0.0
var _before := INF
var _warned := false
var _bits: Array = []
var _was_seen := false


func _init() -> void:
	grab = Vector2(44, 10)
	label_at = Vector2(0, -60)
	by_mouse_only = true
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	reach = half + 20.0
	var dice := RandomNumberGenerator.new()
	dice.seed = int(position.x)
	for i in int(half * 1.5):
		var at := Vector2(roundf(dice.randf_range(-half, half)), roundf(dice.randf_range(-16, 14)))
		var long := dice.randi_range(1, 5)
		_bits.append([Rect2(at, Vector2(long, 1 if long < 4 else 2)), [Color("5d7a80"), Color("9fb9bd"), Color("3d5055"), Color("c9d8d8")][dice.randi_range(0, 3)]])


func prompt() -> String:
	return "Look at the glass"


func seen_as() -> String:
	return "Glass, all over the floor"


func use(game: Game) -> void:
	game.say("If I go slowly it won't crack.")
	_was_seen = true


func is_done() -> bool:
	return _was_seen


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or game.level != get_parent():
		_before = INF
		return
	var x := game.survivor.world_x
	if _before != INF and absf(x - global_position.x) < half and absf(x - _before) < 60.0:
		_to_step -= absf(x - _before)
		if _to_step <= 0.0:
			_to_step = EVERY
			_crack(game)
	_before = x


func _crack(game: Game) -> void:
	var loud := CAREFUL if game.survivor.crouching else LOUD
	if loud == LOUD:
		game.sounds.play("glass", game, game.survivor.world_x, loud * 0.7)
	else: # it only gives a little under the shoe
		game.sounds.play("crunch", game, game.survivor.world_x, 0.3)
	game.noise_meter.add(loud)
	game.noise.emit(game.survivor.position, loud)
	if loud == LOUD:
		if game.inventory.wearing("shoes") == null:
			game.body.hurt("left_leg" if randf() < 0.5 else "right_leg", "cut")
			game.say("My foot.")
		elif not _warned:
			_warned = true
			game.say("Glass. Slower.")


func _draw() -> void:
	for bit: Array in _bits:
		draw_rect(bit[0], bit[1])
