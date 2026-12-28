class_name Books
extends Interactable
## A row of books. Each title does the mind good once. Reading takes a while.

@export var titles: PackedStringArray = ["A book"]
@export var own_look := true

const HOURS := 0.4
const DOES_GOOD := 0.09
const SPINES := [Color("6b3a34"), Color("36506b"), Color("7a6a3e"), Color("3f5a48"), Color("554a63")]


func _init() -> void:
	grab = Vector2(16, 12)
	visibility_layer = PixelRenderer.ART


func _next(game: Game) -> String:
	for title in _left(game):
		if not title in game.titles_read:
			return title
	return ""


## Those that nobody has carried off.
func _left(game: Game) -> Array:
	return Array(titles).filter(func(title: String) -> bool: return not _spot(title) in game.hauling.books_out)


func _spot(title: String) -> String:
	return "%s|%s" % [(get_parent() as Level).scene_file_path, title]


func prompt() -> String:
	var game := get_tree().get_first_node_in_group("game") as Game
	var title := _next(game) if game else ""
	return "Read \"%s\"" % title if title else "Books"


func seen_as() -> String:
	return "Books"


## A book that was not read yet, otherwise any.
func second_prompt() -> String:
	var game := get_tree().get_first_node_in_group("game") as Game
	return "Take a book" if game and _left(game) else ""


func second_use(game: Game) -> void:
	var left := _left(game)
	if left.is_empty():
		return
	var title: String = _next(game) if _next(game) else left[0]
	var one: Array[Item] = [Item.new("book:" + title)]
	if not game.inventory.take(one, 0):
		game.say("No room for it.")
		return
	game.hauling.books_out.append(_spot(title))
	game.sounds.play("paper", game, global_position.x, 0.25)
	game.say("\"%s.\"" % title)
	queue_redraw()


func use(game: Game) -> void:
	var title := _next(game)
	if title == "":
		game.say("I know them all.")
	else:
		await read(game, title, global_position)


static func read(game: Game, title: String, at: Vector2) -> void:
	if title in game.titles_read:
		game.say("I know how it ends.")
	elif not game.is_lit_at(at):
		game.say("Too dark to read.")
	elif game.mimic.gap() < 500.0:
		game.say("Not now.")
	else:
		await game.pass_quietly(HOURS)
		game.titles_read.append(title)
		game.needs.take({"sanity": DOES_GOOD})
		game.say(Stats.study(game, title))


func _draw() -> void:
	if own_look:
		var game := get_tree().get_first_node_in_group("game") as Game
		for i in mini((_left(game).size() if game else titles.size()) + 3, 7):
			var tall := 9 + (i * 5) % 4
			draw_rect(Rect2(-12 + i * 3, 6 - tall, 2, tall), SPINES[i % SPINES.size()])
