class_name FloorGap
extends SideDoor
## A piece of the slab that was never poured. One steel beam goes across. The survivor gets over it crouched, with both hands
## free, or lays two boards down and then just walks. Everybody else takes the beam.

const BOARDS := 2
const BOARD := "slat"
const HALF := 42.0
const LAID := 1.6
const STEEL := [Color("6f7880"), Color("9aa2a8"), Color("3d454c")]
const WOOD := [Color("8a6146"), Color("a3765a"), Color("5b4030")]

var _busy := false


func _init() -> void:
	super()
	wall_width = HALF * 2.0
	grab = Vector2(44, 26)
	mark_at = Vector2(HALF, 312)
	label_at = Vector2(HALF, 240)
	reach = HALF + 40.0
	visibility_layer = PixelRenderer.ART


func is_over(x: float) -> bool:
	return absf(x - middle()) < HALF + 14.0


func is_blocking() -> bool:
	var game := _played()
	if is_open or game == null:
		return false # whoever is not the survivor walks over the beam
	return not is_over(game.survivor.world_x) and (not game.survivor.crouching or game.inventory.hands_full)


func hides() -> bool:
	return false


func _is_shoved() -> bool:
	return false


func _can_be_mended() -> bool:
	return false


func is_known() -> bool:
	return not is_open


func light_wall() -> Vector4:
	return Vector4(middle() - 1.0, middle() + 1.0, 340.0, 1.0)


func prompt() -> String:
	if is_open:
		return ""
	return "Lay two boards across" if _boards() >= BOARDS else "Look down"


func second_prompt() -> String:
	return ""


func seen_as() -> String:
	return "" if is_open else "A gap in the floor, and one beam across it"


func use(game: Game) -> void:
	if is_open or _busy:
		return
	if _boards() < BOARDS:
		game.say("One floor down, onto bare steel. Crouched I get over that beam. Two boards would be better.")
		return
	if not game.survivor.is_free():
		return
	_busy = true
	await game.stand_facing(game.survivor.world_x, LAID)
	_busy = false
	if game.is_seized() or game.level != get_parent() or _boards() < BOARDS:
		return
	for i in BOARDS:
		game.inventory.use_up(BOARD)
	is_open = true
	queue_redraw()
	game.sounds.play("hammer", game, middle(), 0.4)
	game.be_heard(game.survivor.position, 0.35)
	game.say("That holds. For anybody.")


func _boards() -> int:
	var game := _played()
	return game.inventory.count(BOARD) if game else 0


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


func _process(_delta: float) -> void:
	pass


func _draw() -> void:
	var wide := HALF * 2.0
	draw_rect(Rect2(0, 294, wide, 46), Color("07080a"))
	for i in 5: # the broken edge, and what sticks out of it
		draw_rect(Rect2(0, 296 + i * 9, 4 + (i * 5) % 7, 4), Color("565753"))
		draw_rect(Rect2(wide - 4 - (i * 3) % 7, 298 + i * 9, 4 + (i * 3) % 7, 4), Color("565753"))
		draw_rect(Rect2(4 + (i * 5) % 7, 298 + i * 9, 9, 1), Color("7a4b35"))
	draw_rect(Rect2(0, 294, wide, 2), Color("3a3c3c"))
	draw_rect(Rect2(-6, 312, wide + 12, 9), STEEL[0])
	draw_rect(Rect2(-6, 312, wide + 12, 1), STEEL[1])
	draw_rect(Rect2(-6, 318, wide + 12, 3), STEEL[2])
	if not is_open:
		return
	for i in 2:
		draw_rect(Rect2(-14 + i * 5, 303 + i * 14, wide + 22, 12), WOOD[0])
		draw_rect(Rect2(-14 + i * 5, 303 + i * 14, wide + 22, 1), WOOD[1])
		draw_rect(Rect2(-14 + i * 5, 314 + i * 14, wide + 22, 1), WOOD[2])
