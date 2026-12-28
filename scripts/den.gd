class_name Den
extends LookAt
## What shows where the Father sleeps: hair and clothes pressed flat on the floor, claws on the wall, and what it leaked. It
## is put up wherever it moves in, and stays behind when it leaves. Then it is cold.

const NEST := preload("res://art/nest.png")
const CLAWS := preload("res://art/blood_claws.png")
const NAME := "Den"


## Puts it up in a place, if it has ever slept there and nothing of the kind is there yet.
static func fit_out(level: Level, path: String, mimic: Mimic) -> void:
	if not mimic.dens.has(path) or level.has_node(NAME) or level.has_node("Nest1"):
		return
	var x: float = mimic.dens[path]
	var floor_y := level.feet_y - 9.0
	_picture(level, "DenClaws", CLAWS, Vector2(x - CLAWS.get_width() / 2.0 + 24.0, 170.0), PixelRenderer.ART)
	_picture(level, "DenNest", NEST, Vector2(x - NEST.get_width() / 2.0, floor_y - NEST.get_height()), PixelRenderer.ART | PixelRenderer.OCCLUDER)
	var den := Den.new()
	den.name = NAME
	den.lines = [""]
	den.position = Vector2(x, floor_y - 28.0)
	den.grab = Vector2(30, 24)
	den.reach = 26.0
	den.label_at = Vector2(0, -24)
	level.add_child(den)


static func _picture(level: Level, called: String, look: Texture2D, at: Vector2, layers: int) -> void:
	var sprite := Sprite2D.new()
	sprite.name = called
	sprite.texture = look
	sprite.centered = false
	sprite.position = at.floor()
	sprite.visibility_layer = layers
	level.add_child(sprite)
	var wall := level.get_node_or_null("Wall")
	if wall and layers == PixelRenderer.ART:
		level.move_child(sprite, wall.get_index() + 1)


func use(game: Game) -> void:
	var path := (get_parent() as Level).scene_file_path
	lines = ["Hair. Clothes. Pressed flat in the middle, still warm." if game.mimic.nest == path else "Hair and clothes, pressed flat. Cold. It doesn't sleep here any more."]
	super(game)
