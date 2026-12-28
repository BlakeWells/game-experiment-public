class_name Hook
extends LookAt
## Something hanging on the wall. Once its lines have been read, it can be taken. With a `stash` it has pockets: those come
## first, as long as there is anything in them.

## An id from item.gd.
@export var item := ""
## The picture that disappears with it.
@export var picture: NodePath

var _seen := 0


func _is_empty() -> bool:
	return searchable() == null or searchable().items.all(func(one: Item) -> bool: return one == null)


func _look_words() -> String:
	return verb if _seen < lines.size() else "Take %s" % Item.new(item).title().to_lower()


## Read to the end, it can still be taken.
func is_done() -> bool:
	return false


func prompt() -> String:
	return _look_words() if _is_empty() else "Search the pockets"


func use(game: Game) -> void:
	if _is_empty():
		_look_or_take(game)
	else:
		BagScreen.search(game, searchable())


func second_prompt() -> String:
	return "" if _is_empty() else _look_words()


func second_use(game: Game) -> void:
	_look_or_take(game)


func _look_or_take(game: Game) -> void:
	if _seen < lines.size():
		_seen += 1
		super.use(game)
	elif game.inventory.take([Item.new(item)], 0):
		if searchable(): # what is still in there comes along, or falls out
			var inside := searchable().items
			for i in inside.size():
				if inside[i] and not game.inventory.take(inside, i):
					Stash.drop(game.level, inside[i], global_position.x)
			searchable().queue_free()
		(get_node(picture) as CanvasItem).visible = false
		queue_free()
	else:
		game.say("I can't carry any more.")
