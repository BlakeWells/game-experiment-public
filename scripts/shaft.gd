class_name Shaft
extends Interactable
## The hole in the ceiling that comes down from the ducts of the floor above. It is only a way down until a short rope
## hangs in it: tied from above (see Vent) or thrown up from here. Whatever finds the rope can use it too.

const CLIMBS := 3.2
const NOISE := 0.18
const HANGS := 118.0

var _busy := false


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func room() -> String:
	return Building.short((get_parent() as Level).scene_file_path)


func has_rope() -> bool:
	var game := _played()
	return game != null and game.building.shafts.has(room())


func prompt() -> String:
	if has_rope():
		return "Climb the shaft" + RopeStrength.note(false)
	var game := _played()
	return "Throw a short rope up" if game and game.inventory.has("short_rope") else "Look at the shaft"


func seen_as() -> String:
	return "A shaft with a rope in it" if has_rope() else "A shaft up into the ducts"


func use(game: Game) -> void:
	if has_rope():
		_climb(game)
	elif game.inventory.has("short_rope"):
		_throw(game)
	else:
		game.say("It goes up into the ducts. Smooth tin, and too high. With a short rope in it, maybe.")


func _throw(game: Game) -> void:
	if _busy or not game.survivor.is_free():
		return
	_busy = true
	await game.stand_facing(position.x, 2.4 * game.needs.slowness())
	_busy = false
	if game.is_seized() or not game.inventory.has("short_rope"):
		return
	game.inventory.use_up("short_rope")
	game.building.shafts[room()] = true
	game.sounds.play("grate", game, global_position.x, 0.5)
	game.noise.emit(global_position, 0.3)
	game.say("It caught on something up there. It holds.")
	queue_redraw()


func _climb(game: Game) -> void:
	if _busy or not game.survivor.is_free():
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
		return
	if not RopeStrength.tries(game, false):
		return
	_busy = true
	game.noise.emit(global_position, NOISE)
	game.sounds.play("vent_crawl", game, global_position.x, 0.4)
	await game.stand_facing(position.x, CLIMBS * game.needs.slowness())
	_busy = false
	if game.is_seized() or game.level != get_parent():
		return
	game.noise.emit(global_position, NOISE)
	game.travel(Building.place(game.building.duct_above(room())), "Top_" + room(), false)


## Two strips of cloth with knots.
func _draw() -> void:
	if not has_rope():
		return
	for i in int(HANGS):
		var x := roundf(sin(i * 0.05) * 1.4)
		draw_rect(Rect2(x - 1.0, i, 3, 1), Color("8d8574") if i % 7 < 5 else Color("6d6659"))
	for y: float in [34.0, 62.0, 90.0, HANGS - 4.0]:
		draw_rect(Rect2(roundf(sin(y * 0.05) * 1.4) - 2.0, y, 5, 4), Color("a39a86"))


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
