class_name SupplyBox
extends Stash
## One of the boxes at a checkpoint of the soldiers, with what Reyes brought down: see Supplies. Everything in it is
## real. They live on it, and so could the survivor, but they do not like to see that. What is still in there when they
## leave stays behind.

var picture: Texture2D
## On the table, where it is part of its picture. Only without the table it is drawn, on the floor.
var on_table := false
var _lay := 0
var _shown := false
var _had_table := false


## What stands for one of them as an item: magazines are full.
static func id_of(id: String) -> String:
	return "%s:%d" % [id, Guns.holds(id)] if Guns.holds(id) else id


static func build(level: Level, called: String, words: String, look: Texture2D, at: Vector2, stands_on_table := false) -> void:
	var it := SupplyBox.new()
	it.name = called
	it.what = words
	it.picture = look
	it.on_table = stands_on_table
	it.position = at - Vector2(0, look.get_height() / 2.0)
	it.grab = look.get_size() / 2.0
	it.label_at = Vector2(0, -look.get_height() / 2.0 - 14.0)
	it.reach = 0.0
	it.visibility_layer = PixelRenderer.ART
	level.add_child(it)
	it.owner = level


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null:
		return
	var has_table := Checkpoint.is_there(game, (get_parent() as Level).floor_number)
	var there := has_table or items.count(null) < items.size()
	if there != _shown or has_table != _had_table:
		_had_table = has_table
		_shown = there
		reach = 26.0 if there else 0.0
		queue_redraw()


func is_known() -> bool:
	return _shown


func _draw() -> void:
	if _shown and on_table:
		if not Checkpoint.is_there(get_tree().get_first_node_in_group("game") as Game, (get_parent() as Level).floor_number):
			draw_texture(picture, Vector2(-picture.get_width() / 2.0, Checkpoint.FLOOR + 5.0 - position.y - picture.get_height()).round())
	elif _shown:
		draw_texture(picture, Vector2(-picture.get_width() / 2.0, -picture.get_height() / 2.0).round())


func count_of(id: String) -> int:
	return items.filter(func(item: Item) -> bool: return item != null and item.id == id).size()


func take_one(id: String) -> bool:
	for i in items.size():
		if items[i] and items[i].id == id and (not Guns.holds(id) or items[i].rounds > 0):
			items[i] = null
			return true
	return false


func put_one(id: String) -> bool:
	var free := items.find(null)
	if free < 0 or not Item.ALL.has(id):
		return false
	items[free] = Item.new(id_of(id))
	return true


func use(game: Game) -> void:
	_lay = items.size() - items.count(null)
	super(game)


## The survivor is done with it. Whoever of them saw something go says so.
func changed() -> void:
	super()
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	var lies := items.size() - items.count(null)
	if game and lies < _lay:
		game.squad.sees_theft(_lay - lies)
	_lay = lies
