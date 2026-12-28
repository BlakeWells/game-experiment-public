class_name Shards
extends Interactable
## What is left of a bottle: a few bits of glass on the floor.

var _bits: Array = []


func _init() -> void:
	reach = 22.0
	grab = Vector2(12, 8)


func prompt() -> String:
	return "Take a shard"


func seen_as() -> String:
	return "Broken glass"


func use(game: Game) -> void:
	if game.inventory.take([Item.new("glass_shard")], 0):
		queue_free()
	else:
		game.say("I can't carry any more.")


func _ready() -> void:
	visibility_layer = PixelRenderer.ART
	for i in 13:
		var off := Vector2(roundf(randfn(0.0, 6.0)), roundf(randf_range(-4.0, 3.0)))
		_bits.append([Rect2(off, Vector2(randi_range(1, 3), randi_range(1, 2))), [Color("5d7a70"), Color("8fb0a4"), Color("3d534c")].pick_random()])


func _draw() -> void:
	for bit: Array in _bits:
		draw_rect(bit[0], bit[1])
