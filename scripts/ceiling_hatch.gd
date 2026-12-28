class_name CeilingHatch
extends Interactable
## A grille in the ceiling of a hall, a landing or the room below the roof, and the duct above it. Nobody gets up there. When it hangs open, something else has.
## See Building.RISERS.

var _was_open := false


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	by_mouse_only = true
	reach = 90.0
	grab = Vector2(26, 14)
	label_at = Vector2(0, 26)


func is_open() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game
	return game != null and game.building.hatches.has(Building.short((get_parent() as Level).scene_file_path))


func prompt() -> String:
	return "Look up"


func seen_as() -> String:
	return "A hole in the ceiling" if is_open() else "A grille in the ceiling"


func use(game: Game) -> void:
	game.say("It hangs by one screw, and the edges are bent. From the inside." if is_open() else "Shut, and far too high for me. The tin behind it goes straight up.")


func _process(_delta: float) -> void:
	if is_open() != _was_open:
		_was_open = is_open()
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-22, -4, 44, 8), Color("33383d"))
	draw_rect(Rect2(-20, -3, 40, 6), Color("08090b"))
	if not _was_open:
		for i in 7:
			draw_rect(Rect2(-18 + i * 6, -3, 2, 6), Color("4e555c"))
		draw_rect(Rect2(-22, 3, 44, 1), Color("5b636b"))
		return
	draw_rect(Rect2(17, 4, 5, 34), Color("3f464d")) # it hangs down from one side
	draw_rect(Rect2(17, 4, 1, 34), Color("5b636b"))
	for i in 5:
		draw_rect(Rect2(18, 8 + i * 6, 3, 2), Color("23282d"))
