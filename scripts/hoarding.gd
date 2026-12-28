class_name Hoarding
extends SideDoor
## A partition of plywood that somebody nailed across the construction site, seen from its edge. The survivor pries it off
## with a crowbar, loudly, or kicks until it gives, more loudly. Whoever else comes along just pushes it over.

const PLY := [Color("8e6c4a"), Color("b08a62"), Color("5d4431")]
const DOWN := preload("res://art/site_ply_down.png")
const BLOWS := 7

## How far each batten has come off, from 0 to 1. See PryWork.
var pried := [0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	super()
	doorway_top = 96.0
	sturdy = BLOWS
	pins = 0
	mark_at = Vector2(6, 210)
	label_at = Vector2(6, 140)
	reach = 50.0
	visibility_layer = PixelRenderer.ART


func prompt() -> String:
	if is_open:
		return ""
	return "Pry the boards off" if _has_bar() else "Look"


func seen_as() -> String:
	return "" if is_open else "Plywood, nailed across the site"


func second_prompt() -> String:
	return "" if is_open else "Kick"


func second_use(game: Game) -> void:
	if not is_open:
		_with = game
		_kick.start(game, Vector2(middle(), 226))


func is_known() -> bool:
	return not is_open


func use(game: Game) -> void:
	if is_open:
		return
	if not _has_bar():
		game.say("Nailed shut, from floor to ceiling. A crowbar would be quick. A boot would be loud.")
		return
	var work := PryWork.new()
	work.at = Vector2(middle(), 200)
	work.off = pried
	work.wooden = true
	work.on_done = func() -> void:
		break_open()
		game.say("That's off. Not quietly.")
	if not Handwork.start(game, work, [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]):
		work.free()


## Running into it hurts more than it helps.
func _is_shoved() -> bool:
	return false


## What came down stays down.
func _can_be_mended() -> bool:
	return false


func _has_bar() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game != null and game.inventory.has("crowbar")


func _draw() -> void:
	if amount > 0.6: # it lies on the floor behind
		draw_rect(Rect2(3, doorway_top, 6, 8), PLY[2])
		draw_texture(DOWN, Vector2(16, 298))
		return
	var shift := _kick.shaken
	draw_rect(Rect2(3 + shift, doorway_top, 5, 246), PLY[0])
	draw_rect(Rect2(3 + shift, doorway_top, 1, 246), PLY[1])
	draw_rect(Rect2(8 + shift, doorway_top, 1, 246), PLY[2])
	for i in 4: # the battens over its edge
		if pried[i] < 1.0:
			draw_rect(Rect2(shift - roundf(pried[i] * 4.0), 120 + i * 48, 12, 7), PLY[1])
			draw_rect(Rect2(shift - roundf(pried[i] * 4.0), 126 + i * 48, 12, 1), PLY[2])


func to_save() -> Dictionary:
	return super().merged({pried = pried.duplicate()})


func from_save(kept: Dictionary) -> void:
	pried = kept.get("pried", pried)
