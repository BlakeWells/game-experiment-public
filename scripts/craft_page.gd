class_name CraftPage
extends RefCounted
## What can be made by hand: a list, and beside it what the chosen thing takes. Things in the hands, the pockets,
## the bag and in the open drawer or heap count. Recipes are in Item.CRAFTS.

const SIZE := Vector2(240, 200)
const LIST := 104.0
const ROW := 16.0
const CASE := Color("17191e")
const RIM := Color("3a4049")
const CARD := Color("20252c")

var frame := Rect2(Vector2.ZERO, SIZE)
var chosen := 0
var _bag: BagScreen


func _init(bag: BagScreen) -> void:
	_bag = bag
	for i in Item.CRAFTS.size(): # the first that can be made right now
		if can_make(i):
			chosen = i
			break


func _row(i: int) -> Rect2:
	return Rect2(frame.position + Vector2(6, 20 + i * ROW), Vector2(LIST, ROW - 1.0))


func _button() -> Rect2:
	return Rect2(frame.position + Vector2(LIST + 14.0, SIZE.y - 22.0), Vector2(SIZE.x - LIST - 20.0, 15))


func _cross() -> Rect2:
	return Rect2(frame.position + Vector2(SIZE.x - 17.0, 4), Vector2(12, 12))


## Every list that things are taken from, the carried ones first.
func _places() -> Array:
	var all := [_bag.inventory.pockets] + _bag.inventory.pouches() + [_bag.inventory.in_bag(), _bag.inventory.hands]
	if not _bag._only_carried and is_instance_valid(_bag._here):
		all.append(_bag._here.items)
	return all


func count(id: String) -> int:
	var many := 0
	for place: Array in _places():
		for item: Item in place:
			if item and item.id == id:
				many += item.count
	return many


func can_make(i: int) -> bool:
	var needs: Dictionary = Item.CRAFTS[i][1]
	return _has_bench(i) and needs.keys().all(func(id: String) -> bool: return count(id) >= needs[id])


## Some things take vices and files.
func _has_bench(i: int) -> bool:
	return Item.CRAFTS[i].size() < 5 or _bench() <= Hauling.BENCHES[Item.CRAFTS[i][4]]


func make(i: int) -> void:
	if not can_make(i): # something was put away meanwhile
		return
	var recipe: Array = Item.CRAFTS[i]
	for id: String in recipe[1]:
		for n in recipe[1][id]:
			_use_one(id)
	var game := _bag.get_parent() as Game
	Stats.practise(game, "craft")
	for n in recipe[2]:
		var made := [Item.new(recipe[0])]
		if not _bag.inventory.take(made, 0):
			Stash.drop(game.level, made[0], _bag.survivor.world_x)
	if is_instance_valid(_bag._here):
		_bag._here.redraw()
	var soft: bool = recipe[1].has("cloth") or recipe[0] == "cloth"
	game.sounds.play("cloth" if soft else "pin_sets", game, _bag.survivor.world_x, 0.4)
	_bag._message = "%s. Done." % Item.ALL[recipe[0]].name


func _use_one(id: String) -> void:
	for place: Array in _places():
		for i in place.size():
			if place[i] and place[i].id == id:
				_bag.inventory._one_less(place, i)
				return


## True when it is put away.
func click(at: Vector2) -> bool:
	if _cross().has_point(at):
		return true
	for i in Item.CRAFTS.size():
		if _row(i).has_point(at):
			chosen = i
	if _button().has_point(at) and can_make(chosen):
		_bag._start(Item.CRAFTS[chosen][3] * _bench() * Careers.much("craft"), make.bind(chosen), Item.work_noise(Item.CRAFTS[chosen][1].keys()))
	return false


func _bench() -> float:
	return Hauling.bench_at((_bag.get_parent() as Game).level, _bag.survivor.world_x)


func draw(on: BagScreen, _game: Game) -> void:
	on.draw_rect(frame, RIM)
	on.draw_rect(frame.grow(-1), CASE)
	on._write(frame.position + Vector2(8, 14), "Make something" + (", quicker at the table" if _bench() < 1.0 else ""), BagScreen.INK)
	on._write(_cross().position + Vector2(3, 10), "x", BagScreen.INK if _cross().has_point(on.pointer) else BagScreen.DIM)
	for i in Item.CRAFTS.size():
		var row := _row(i)
		var ready := can_make(i)
		if i == chosen or row.has_point(on.pointer):
			on.draw_rect(row, CARD.lightened(0.1 if i == chosen else 0.0))
		on.draw_rect(Rect2(row.position + Vector2(4, 6), Vector2(3, 3)), BagScreen.GOOD if ready else BagScreen.LINE)
		on._write(row.position + Vector2(11, 11), _called(i), BagScreen.INK if ready else BagScreen.DIM)
	var recipe: Array = Item.CRAFTS[chosen]
	var card := Rect2(frame.position + Vector2(LIST + 10.0, 20), Vector2(SIZE.x - LIST - 16.0, SIZE.y - 26.0))
	on.draw_rect(card, CARD)
	var icon := Item.new(recipe[0]).icon()
	on.draw_texture(icon, (card.position + Vector2(card.size.x / 2.0, 24) - icon.get_size() / 2.0).floor())
	on.draw_multiline_string(BagScreen.FONT, card.position + Vector2(6, 54), Item.ALL[recipe[0]].note, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 12.0, 10, 3, BagScreen.DIM)
	var y := 96.0
	for id: String in recipe[1]:
		var have := count(id)
		var wanted: int = recipe[1][id]
		on._write(card.position + Vector2(6, y), Item.ALL[id].name, BagScreen.INK if have >= wanted else BagScreen.DIM)
		var much := "%d/%d" % [have, wanted]
		on._write(card.position + Vector2(card.size.x - 6.0 - PhonePage._wide(much), y), much, BagScreen.GOOD if have >= wanted else Color("d58a6e"))
		y += 13.0
	var button := _button()
	var ready := can_make(chosen) and not on.is_busy()
	on.draw_rect(button, BagScreen.LINE if ready and button.has_point(on.pointer) else CASE)
	on.draw_rect(button, BagScreen.INK if ready else BagScreen.LINE, false, 1.0)
	var words := "Working..." if on.is_busy() else ("Make it" if ready else ("Something is missing" if _has_bench(chosen) else "Needs a workbench"))
	on._write(button.position + Vector2(floorf((button.size.x - PhonePage._wide(words)) / 2.0), 11), words, BagScreen.INK if ready else BagScreen.DIM)


func _called(i: int) -> String:
	var recipe: Array = Item.CRAFTS[i]
	return "Cloth: " + Item.ALL[recipe[1].keys()[0]].name.to_lower() if recipe[0] == "cloth" else Item.ALL[recipe[0]].name
