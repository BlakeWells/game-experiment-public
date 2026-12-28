class_name GasCloud
extends Node2D
## A cloud of bad air that hangs in one stretch of a hall and drifts a little. One can run through it, hold on to a mask, or
## take another way. ToxicAir asks it how bad the air is.

const WIDE := 120.0
const TALL := 170.0
const TINT := Color(0.4, 0.45, 0.2, 0.75)
## Which halls can have one, at the pipes behind the wall. One for each floor in a game.
const CAN_BE := {23: ["hall_23_east", "hall_23_south", "hall_23_north"], 24: ["hall_24_east", "hall_24_west"],
	21: ["hall_21_north", "hall_21_east", "hall_21_west"]}
const WORDS := "Gas. It comes out from behind the pipes."


static var _white: Texture2D


## Puts one into a hall that was just made, if it is its turn in this game.
static func add_to(level: Level, here: String) -> void:
	if Flats.seed_now == 0:
		return
	for number: int in CAN_BE:
		var halls: Array = CAN_BE[number]
		if halls[posmod(hash([Flats.seed_now, "gas", number]), halls.size())] != here:
			continue
		var pipes := level.get_node_or_null("Niche1") as Node2D
		if pipes == null:
			return
		var cloud := GasCloud.new()
		cloud.name = "GasCloud"
		cloud.position = Vector2(pipes.position.x, 0.0)
		level.add_child(cloud)


func _init() -> void:
	visibility_layer = PixelRenderer.SCREEN # it catches what little light there is, or nobody would see it in time
	z_index = 1
	if _white == null:
		var image := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	var air := ShaderMaterial.new()
	air.shader = load("res://shaders/gas.gdshader")
	air.set_shader_parameter("size", Vector2(WIDE * 2.0, TALL))
	material = air


## From 1 in the middle to 0 at its edge.
func at(x: float) -> float:
	return clampf(1.4 - 1.4 * absf(x - position.x) / WIDE, 0.0, 1.0)


func _draw() -> void:
	draw_texture_rect(_white, Rect2(-WIDE, 140.0, WIDE * 2.0, TALL), false, TINT)
