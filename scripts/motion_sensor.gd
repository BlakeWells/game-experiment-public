class_name MotionSensor
extends Interactable
## A motion sensor that was set up, on a wall, on a table or on the floor. What it felt is kept in Gadgets.

const BLINKS := 0.6

## See Gadgets: its row in Hauling.stands.
var kept: Array = []
var _picture: Texture2D
var _light := GlowDots.new()
var _lit := 0.0


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	reach = 30.0
	label_at = Vector2(0, -20)


func stand(one: Array) -> void:
	kept = one
	_picture = Gadgets.picture(one[4].id)
	var wide := _picture.get_size()
	position = Vector2(one[1], one[2]) + (wide / 2.0).floor()
	grab = wide / 2.0 + Vector2(4, 4)


func _ready() -> void:
	add_child(_light)


func prompt() -> String:
	return "Take the sensor down"


func seen_as() -> String:
	return Gadgets.name_of(kept)


## Doors and drawers come first.
func distance_from(x: float) -> float:
	return super(x) + 7.0


## New batteries go in as soon as the old ones are half empty.
func second_prompt() -> String:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return "Change the batteries" if game and game.inventory.has("batteries") and kept[4].get("runs_out", INF) - game.traces.now() < Gadgets.LASTS / 2.0 else ""


func second_use(game: Game) -> void:
	game.gadgets.change_batteries(kept)


func use(game: Game) -> void:
	game.gadgets.take_down(self, kept)


## One soft red light for a moment, no matter how much moves.
func blink() -> void:
	if _lit <= 0.0 and is_node_ready():
		_lit = BLINKS * 2.0
		_light.put([[Rect2(-1, -4, 2, 1), Color("c4694f")]])


func _process(delta: float) -> void:
	if _lit <= 0.0:
		return
	_lit -= delta
	if _lit <= BLINKS:
		_light.put([])


func _draw() -> void:
	draw_texture(_picture, -(_picture.get_size() / 2.0).floor())
