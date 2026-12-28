class_name PaddedWall
extends Interactable
## The walls of a closet. Every sheet that hangs on them swallows more of what is loud in here, until nothing gets out.

## The closet, by its short name, and how many sheets its walls take.
@export var room := ""
@export var most := 3
@export var wide := 120.0

const TAKES := 1.6
const HIGH := 96.0
const TONES: Array[Color] = [Color("8b9097"), Color("9a9184"), Color("7f8b8c"), Color("948a93"), Color("8a9286")]


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func _hung() -> int:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game.building.padded.get(room, 0) if game else 0


func seen_as() -> String:
	var gets_out := roundi(100.0 * Building.gets_out_of(_hung(), most))
	return "The walls. " + ("Nothing is heard outside" if gets_out == 0 else "%d%% of a sound gets out" % gets_out)


func prompt() -> String:
	return "Hang a sheet on the wall (%d of %d)" % [_hung(), most] if _hung() < most else "Take a sheet down"


func second_prompt() -> String:
	return "Take a sheet down" if _hung() > 0 and _hung() < most else ""


func use(game: Game) -> void:
	if _hung() == most:
		second_use(game)
	elif not game.inventory.has("sheet"):
		game.say("A bed sheet on the wall would swallow some of the noise.")
	elif await _reach_up(game) and game.inventory.has("sheet"):
		game.inventory.use_up("sheet")
		game.building.padded[room] = _hung() + 1
		queue_redraw()
		if _hung() == most:
			game.say("Like cotton in the ears. Nobody hears me in here.")


func second_use(game: Game) -> void:
	if _hung() == 0 or not await _reach_up(game):
		return
	game.building.padded[room] = _hung() - 1
	var sheet: Array[Item] = [Item.new("sheet")]
	if not game.inventory.take(sheet, 0):
		Stash.drop(game.level, sheet[0], game.survivor.world_x)
	queue_redraw()


func _reach_up(game: Game) -> bool:
	if not game.survivor.is_free():
		return false
	game.sounds.play("soft", game, global_position.x, 0.4)
	await game.stand_facing(game.survivor.world_x, TAKES * game.needs.slowness())
	return not game.is_seized() and game.level == get_parent()


## Hung side by side from nails below the shelf, each with a few folds.
func _draw() -> void:
	var each := wide / most
	for i in _hung():
		var from := Vector2(roundf(-wide / 2.0 + i * each), -22.0)
		var tone := TONES[i % TONES.size()]
		var size := Vector2(roundf(each) - 2.0, HIGH - (i % 2) * 5.0)
		draw_rect(Rect2(from, size), tone)
		for x in range(5, int(size.x) - 2, 9):
			draw_rect(Rect2(from + Vector2(x, 3), Vector2(2, size.y - 3.0)), tone.darkened(0.14))
			draw_rect(Rect2(from + Vector2(x + 2, 5), Vector2(1, size.y - 7.0)), tone.lightened(0.08))
		draw_rect(Rect2(from + Vector2(0, size.y - 2.0), Vector2(size.x, 2)), tone.darkened(0.22))
		for x: float in [1.0, size.x - 3.0]:
			draw_rect(Rect2(from + Vector2(x, 0), Vector2(2, 2)), Color("2f343c"))
