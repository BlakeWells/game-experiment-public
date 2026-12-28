class_name Toilet
extends Interactable
## Flushes as long as there is water in the pipes.

## It stands in a stall, and people who live there use it with the door shut. See DeedsOfWashing.
@export var has_door := false
## The door, measured from this node, and its colors: the sheet, light, shade, and what is painted on it.
const DOOR := Rect2(-36, -89, 61, 135)
const STEEL := [Color("566f86"), Color("7b93a8"), Color("33475a"), Color("c0503f")]

var _is_shut := false


func _process(_delta: float) -> void:
	if not has_door:
		return
	var game := get_tree().get_first_node_in_group("game") as Game
	var shut := game != null and who_is_in(game) != null
	if shut != _is_shut:
		_is_shut = shut
		queue_redraw()


func _draw() -> void:
	if not _is_shut:
		return
	draw_rect(DOOR, STEEL[0])
	draw_rect(Rect2(DOOR.position, Vector2(DOOR.size.x, 1)), STEEL[1])
	draw_rect(Rect2(DOOR.position, Vector2(1, DOOR.size.y)), STEEL[1])
	draw_rect(Rect2(DOOR.end - Vector2(1, DOOR.size.y), Vector2(1, DOOR.size.y)), STEEL[2])
	draw_rect(Rect2(DOOR.position + Vector2(0, DOOR.size.y - 2), Vector2(DOOR.size.x, 2)), STEEL[2])
	draw_rect(Rect2(DOOR.position + Vector2(50, 68), Vector2(5, 8)), STEEL[2])
	draw_rect(Rect2(DOOR.position + Vector2(51, 70), Vector2(3, 3)), STEEL[3]) # taken


## Whoever is in this stall, or null.
func who_is_in(game: Game) -> Folk:
	var here := (owner as Level).scene_file_path if owner is Level else ""
	for one: Folk in game.alife.people:
		if one.place == here and DeedsOfWashing.stall_of(one) == str(name):
			return one
	return null


func prompt() -> String:
	return "Flush"


func use(game: Game) -> void:
	if _is_shut:
		game.say("Somebody is in there.")
		return
	await game.stand_facing(global_position.x, 0.9)
	game.say("At least that still works." if game.has_water() else "It doesn't flush any more.")
