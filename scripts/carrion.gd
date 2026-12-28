class_name Carrion
extends RefCounted
## Every body in the building, wherever it lies and however many there are. Creatures find their food here, carry it
## about, and a save knows where each one ended up. A body is a Corpse with, if there is one, a picture beside it that is
## called the same with "Body" in place of "Corpse".

## Places that come with a body, besides all the halls. One that is not in here is only known once somebody was there.
const LIE_IN := ["apt_2408"]

## Eaten this far, no body bleeds any more.
const BLEEDS := 0.7


class Remains:
	var id := ""
	var body: Corpse
	var picture: Node2D
	## How far the picture is from the spot one looks at.
	var beside := 0.0
	var bleeds := true
	var moved := false
	## For one that was not there when the game began: the file of its picture.
	var look := ""
	var made := false
	var place: String:
		get: return body.get_parent().scene_file_path
	var x: float:
		get: return body.position.x

	func is_food() -> bool:
		return body.left > 0.0 and not body.changes # nobody eats what is about to get up

	func is_fresh() -> bool:
		return bleeds and body.left > BLEEDS and body.bagged == ""


var _game: Game
var _all: Array[Remains] = []
var _seen := {}


func _init(game: Game) -> void:
	_game = game


func all() -> Array[Remains]:
	for short: String in LIE_IN if Extras.has_bodies() else []:
		_look_in(short)
	for halls: Array in Building.HALLS.values():
		for short: String in halls:
			_look_in(short)
	for i in range(_all.size() - 1, -1, -1):
		if not is_instance_valid(_all[i].body) or _all[i].body.get_parent() == null:
			_all.remove_at(i)
	return _all


func food() -> Array[Remains]:
	return all().filter(func(one: Remains) -> bool: return one.is_food())


func called(id: String) -> Remains:
	for one in all():
		if one.id == id:
			return one
	return null


## The nearest one within reach, or null.
func near(place: String, x: float, reach: float, to_eat := false) -> Remains:
	var best: Remains = null
	for one in all():
		if one.place == place and (one.is_food() or not to_eat) and absf(one.x - x) < reach and (best == null or absf(one.x - x) < absf(best.x - x)):
			best = one
	return best


## Bodies that lie in a place from the beginning. Call it again when one was put there.
func look_again(short: String) -> void:
	_seen.erase(short)
	_look_in(short)


func _look_in(short: String) -> void:
	if _seen.has(short) or not Flats.exists(Building.place(short)):
		return
	_seen[short] = true
	var level := _game.place_called(Building.place(short))
	for node in level.get_children():
		if node is Corpse and not _all.any(func(one: Remains) -> bool: return one.body == node):
			node.lie_down(node.picture()) # nobody was there yet, so it has not done that itself
			_add("%s:%s" % [short, node.name], node, level.get_node_or_null(str(node.name).replace("Corpse", "Body")), node.fresh)


func _add(id: String, body: Corpse, picture: Node2D, bleeds: bool) -> Remains:
	var one := Remains.new()
	one.id = id
	one.body = body
	one.picture = picture
	body.shown = picture as Sprite2D
	one.beside = picture.position.x - body.position.x if picture else 0.0
	one.bleeds = bleeds
	_all.append(one)
	return one


## Somebody dies while the game runs. `look` is the file of a picture of them lying there.
func leave(where: String, x: float, look: String, id := "") -> Remains:
	all()
	if id == "":
		id = "made:%d" % roundi(_game.traces.now() * 3600.0) # never one that was gone before: people still remember where that lay
		while called(id):
			id += "b"
	var level := _game.place_called(where)
	var body := Corpse.new()
	body.position = Vector2(x, level.feet_y)
	body.fresh = true
	body.set_meta("stranger", true)
	body.was_convert = id.begins_with("convert:")
	if look.begins_with(Folk.LOOK):
		body.killed_so = Tumble.kind_of(ShotLook.read(look).pose)
	var picture: Sprite2D = null
	if look:
		picture = Sprite2D.new()
		picture.texture = load(look) if not look.begins_with(Folk.LOOK) else Folk.lying(look)
		picture.position = Vector2(x, level.feet_y - picture.texture.get_height() / 2.0)
		picture.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
		level.add_child(picture)
	level.add_child(body)
	body.lie_down(picture)
	var one := _add(id, body, picture, true)
	one.look = look
	one.made = true
	return one


func put(one: Remains, where: String, at_x: float) -> void:
	var there := _game.place_called(where)
	var was := one.body.get_parent()
	if was != there:
		if was.has_meta("names"): # it is not gone, only elsewhere
			was.set_meta("names", was.get_meta("names").filter(func(called_so: String) -> bool: return called_so != str(one.body.name)))
		for node: Node2D in [one.picture, one.body]:
			if node:
				node.owner = null
				was.remove_child(node)
				there.add_child(node)
	if was != there or absf(one.body.position.x - at_x) > 60.0: # dragged off
		one.body.raised = 0.0
	one.body.position.x = at_x
	if one.picture:
		one.picture.position.x = roundf(at_x + one.beside)
	one.body.lie_down(one.picture as Sprite2D)
	one.moved = true


func to_save() -> Dictionary:
	var kept := {}
	for one in all():
		kept[one.id] = {left = one.body.left, covered = one.body.covered, bag = [one.body.bagged, one.body.wrapped, one.body.wraps_in, one.body.torn]}
		if one.body.raised > 0.0:
			kept[one.id].raised = one.body.raised
		if one.moved or one.made:
			kept[one.id].merge({place = one.place, x = one.x, pockets = one.body.to_save(), made = one.made, look = one.look, mirrored = one.picture is Sprite2D and (one.picture as Sprite2D).flip_h})
	return kept


func from_save(kept: Dictionary) -> void:
	all()
	for id: String in kept:
		var one := called(id)
		var saved: Dictionary = kept[id]
		if id.begins_with("convert:") and str(saved.get("look", "")).begins_with(Folk.LOOK): # some were saved looking like people
			saved = saved.merged({look = ShotLook.key_of(ShotLook.read(saved.look).about, ShotLook.read(saved.look).pose, true)}, true)
		if one == null and saved.get("made", false) and Flats.exists(saved.place):
			one = leave(saved.place, saved.x, saved.look if saved.look.begins_with(Folk.LOOK) or ResourceLoader.exists(saved.look) else "", id)
		if one == null:
			continue
		if one.made and one.picture is Sprite2D:
			(one.picture as Sprite2D).flip_h = saved.get("mirrored", false)
		one.body.left = saved.left
		one.body.covered = saved.covered
		var bag: Array = saved.get("bag", ["", 0.0, "", ""])
		one.body.bagged = bag[0]
		one.body.wrapped = bag[1]
		one.body.wraps_in = bag[2]
		one.body.torn = bag[3]
		one.body.show_bag()
		if saved.has("place"):
			one.body.from_save(saved.pockets)
			var soldier := Fallen.look_of(id)
			if soldier:
				one.body.who = soldier
				if not saved.pockets.has("outfit"): # from before uniforms could be taken
					Fallen.dress(one.body, soldier, false)
			if Flats.exists(saved.place):
				put(one, saved.place, saved.x)
				one.body.raised = saved.get("raised", 0.0)
				if one.body.raised > 0.0:
					one.body.lie_down(one.picture as Sprite2D)
