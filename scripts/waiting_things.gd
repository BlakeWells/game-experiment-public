class_name WaitingThings
extends Node2D
## What the soldiers put down for those who wait: crates, cots, blankets and packs, one for every place that needs it, see
## WaitingPlaces. They stand there as long as the camp does, or up at the fire as long as the helicopter is there.

## For each way to wait: [picture, its left edge from the middle of whoever sits there and faces right].
const UNDER := {
	"crate": [[preload("res://art/waiting_crate.png"), -24.0]],
	"cot": [[preload("res://art/field_bed.png"), -66.0]],
	"blanket": [[preload("res://art/waiting_blanket.png"), -68.0]],
	"wall": [[preload("res://art/waiting_pack.png"), -36.0]],
}
const COVER := preload("res://art/waiting_cover.png")
## They stand so much further back than people do.
const HIGHER := -2.0
## On these they lie down to sleep: how high that is.
const LIES := {"cot": 40.0, "blanket": 4.0}
const FLOOR := 303.0

## The hall or the roof that this is in.
var place := ""
var _shown := []


static func add_to(level: Level, where: String, before: Node = null) -> void:
	var it := WaitingThings.new()
	it.name = "WaitingThings"
	it.place = where
	it.visibility_layer = PixelRenderer.ART
	level.add_child(it)
	if before:
		level.move_child(it, before.get_index())


## How somebody lies there, see Folk._lie_in_bed: on the back, the head on the pillow, below a wool blanket. `at` is where they are.
static func bed(how: String, at: Vector2, side: float) -> Dictionary:
	var top: float = -LIES[how]
	return {at = at + Vector2(0, top - 11.0), facing = side, blanket = COVER, flip = side < 0.0,
		corner = at + Vector2(-32.0 if side > 0.0 else 32.0 - COVER.get_width(), top - 38.0)}


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or game.squad == null:
		return
	var stands: bool = game.squad.is_out() if place == Squad.ROOF else game.squad.is_out() and game.building.camp and game.squad.camp().place == place
	var now: Array = game.squad.rescue.places.slots(place).slice(0, WaitingPlaces.ENOUGH) if stands else []
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var level := get_parent() as Level
	for slot: Dictionary in _shown:
		var ground := (RoofCamp.FLOOR if place == Squad.ROOF else FLOOR) + 2.0 - level.height_at(slot.x)
		for thing: Array in UNDER.get(slot.how, []):
			var picture: Texture2D = thing[0]
			draw_set_transform(Vector2(slot.x, ground), 0.0, Vector2(slot.side, 1.0))
			draw_texture(picture, Vector2(thing[1], -picture.get_height()))
	draw_set_transform(Vector2.ZERO)
