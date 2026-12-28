class_name Hauling
extends Node2D
## Carrying things from one place to another in both hands, and taking wooden furniture apart for its boards.
## Both work on whatever stands in a room, by its picture: see CARRY and WOOD. A quick right click picks up or puts
## down. What was carried off and what stands somewhere new is kept in `gone` and `stands`, also in a save.

## What can be carried, by its picture: its name, and how loud it lands when it is dropped.
const CARRY := {
	"microwave": ["microwave", 0.7], "radio": ["radio", 0.6], "record_player": ["record player", 0.8], "floor_lamp": ["lamp", 0.7],
	"guitar": ["guitar", 0.8], "dead_plant": ["plant", 0.6], "paintings": ["pictures", 0.6], "aquarium": ["aquarium", 0.9],
	"laundry_basket": ["laundry basket", 0.3], "suitcase": ["suitcase", 0.5], "plant_big": ["plant", 0.6], "lounge_chair": ["chair", 0.6], "plant_snake": ["plant", 0.6], "pouf": ["pouf", 0.15], "art_big": ["painting", 0.6], "art_tall": ["painting", 0.6], "iv_stand": ["drip stand", 0.7],
	"heater": ["heater", 0.8], "rubbish_bag": ["rubbish bag", 0.35], "portable_ac": ["air conditioner", 0.9],
	"lamp_night": ["lamp", 0.7], "lamp_globe": ["lamp", 0.7], "lamp_desk": ["lamp", 0.7], "lamp_child": ["lamp", 0.6], "lamp_radio": ["lamp", 0.7], "vase": ["vase", 0.9],
	"spy_desk": ["tracking device", 0.7], "laptop": ["laptop", 0.5], "workbench": ["workbench", 0.9],
}
## Lamps: where the bulb is in the picture, its color, how bright it is and how far it reaches.
const LAMPS := {
	"floor_lamp": [Vector2(19, 17), Color(1, 0.62, 0.3), 1.0, 70.0], "lamp_night": [Vector2(13, 12), Color(1, 0.7, 0.4), 0.9, 62.0], "lamp_globe": [Vector2(15, 12), Color(1, 0.74, 0.46), 0.9, 62.0],
	"lamp_desk": [Vector2(13, 11), Color(1, 0.76, 0.5), 0.9, 58.0], "lamp_child": [Vector2(7, 8), Color(1, 0.6, 0.32), 0.7, 44.0], "lamp_radio": [Vector2(8, 10), Color(1, 0.6, 0.3), 0.8, 50.0],
}
## These only stand on something with a top, never on the floor.
const ON_TOPS := ["lamp_night", "lamp_globe", "lamp_desk", "lamp_child", "lamp_radio", "vase"]
## These hang on the wall, with their upper edge here.
const HANGS := {"paintings": 158.0, "art_big": 140.0, "art_tall": 134.0}
## Wooden furniture, and how many boards it gives.
const WOOD := {
	"dining": 3, "dining_small": 2, "dresser": 3, "bookcase": 4, "coffee_table": 2, "child_desk": 2, "sewing_desk": 2,
	"sideboard_slats": 3, "table_side": 1, "dining_lux": 4, "desk_lux": 3, "wardrobe_lux": 5, "display_case": 3, "console": 1, "desk_student": 3, "workbench": 3, "crib": 2, "shoe_rack": 1, "easel": 2, "wardrobe_old": 4, "clothes_rack": 2, "clothes_rack_fine": 3,
}
## The strength it takes to get something apart, wood and machines. Whatever is not here asks for 1.
const HEAVY := {
	"sideboard_slats": 2, "dining_small": 2, "desk_student": 2, "dresser": 2, "display_case": 2, "clothes_rack_fine": 2, "sewing_desk": 2,
	"dining": 3, "bookcase": 3, "workbench": 3, "desk_lux": 3, "wardrobe_old": 3, "dining_lux": 4, "wardrobe_lux": 4,
	"tv_wall": 2, "tv_stand": 2, "wine_fridge": 2, "fuse_wall": 2, "check_desk": 2, "battle_desk": 2, "gaming_desk": 2, "guard_desk": 2, "test_bench": 2,
	"tv_lux": 3, "fridge": 3, "fridge_lux": 3, "washer": 3, "air_unit": 3, "server_rack": 3, "open_rack": 3, "screen_wall": 3, "barrier": 3, "treadmill": 4,
}
## Where small things can stand: how far below the upper edge of the picture the top is.
const TOPS := {
	"kitchen": 107.0, "kitchen_wood": 94.0, "kitchen_white": 93.0, "kitchen_green": 93.0, "dining": 24.0, "dining_small": 20.0,
	"kitchen_lux": 92.0, "island": 18.0, "table_lux": 10.0, "console": 60.0, "desk_lux": 36.0, "bar": 64.0, "dresser": 8.0, "coffee_table": 17.0, "record_player": 13.0, "washer": 9.0, "tv_stand": 30.0, "workbench": 74.0, "work_table": 14.0, "shoe_rack": 2.0, "desk_student": [37.0, 10.0], "nightstand": 39.0, "nightstand_lux": 38.0, "desk": 40.0, "child_desk": 28.0, "radio_desk": 34.0,
	"battle_desk": 50.0, "guard_desk": 42.0, "test_bench": 36.0, "radio_table": 34.0, "steel_counter": 30.0, "med_trolley": 8.0, "check_desk": 24.0, "footlocker": 4.0,
}
const SMALL := 45.0
## Making things next to one of these takes this part of the time.
const BENCHES := {"workbench": 0.5, "work_table": 0.7}
## What makes a laptop this one and no other. It is kept with it wherever it is carried.
const OF_LAPTOP := ["owner_name", "password", "hint", "mails", "files", "installed", "cameras", "camera_places", "needs_power", "battery", "_kept"]
## Where an open laptop is in front of the survivor, from their middle.
const IN_HAND := Vector2(17, -8)
## Where furniture meets the floor.
const FOOT := 301.0
const SLOWER := 0.72
const BLOWS := 4.0
## With a screwdriver it is only creaking.
const QUIETLY := {clip = "throw", pictures = [2, 3, 3, 5, 6, 6, 7], lands = 5, every = 0.75, noise = 0.18, arm = 30.0}
## How far away something can be put down.
const ARM := 64.0

## Both by the path of the place: names of the pictures that are gone, and [what, x, y, whether it runs] for each.
var gone := {}
var stands := {}
## For heaters and coolers that were never moved, see Electric: "place|name" and 0, 1 or 2.
var plugs := {}
## What is in the hands, by its picture, or "".
var carried := ""
## Books that were taken off their shelf: "place|title".
var books_out := []

var _game: Game
var _picture := Sprite2D.new()
var placing := Placing.new()
## Where it would stand if that were possible.
var _wanted := Vector2.ZERO
var _running := false
var _work := Work.new()
var _taking: Fitting
var _done := 0.0


func setup(game: Game) -> void:
	_game = game
	_picture.centered = false
	_picture.visible = false
	add_child(_picture)
	placing.setup(game)
	add_child(placing)
	_picture.visibility_layer = PixelRenderer.ART | PixelRenderer.ACTOR
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN | PixelRenderer.ACTOR


static func picture_of(sprite: Sprite2D) -> String:
	return sprite.texture.resource_path.get_file().get_basename() if sprite.texture else ""


## Call for every place that was just made.
func fit_out(level: Level, path: String) -> void:
	_lay_out(level)
	for called: String in gone.get(path, []):
		var there := level.get_node_or_null(called)
		if there is Sprite2D:
			_clear_away(level, there)
		elif there is Laptop and not there is DesktopPc:
			_take_laptop(there)
	for one: Array in stands.get(path, []):
		_set_down(level, one)
	for node in level.get_children():
		if node is Sprite2D and node.visible and not node.is_queued_for_deletion() and not node.has_meta("stands"):
			if node.has_meta("loose"):
				_make_loose(level, node, node.get_meta("loose"))
				continue
			if LAMPS.has(picture_of(node)) and node.has_meta("laid"):
				_light_up(level, node, true)
			if picture_of(node) == Camp.BAG: # somebody left theirs here
				_make_bed_of(level, node)
			_electrify(level, node)
			_make_fitting(level, node)


## Everything that stands on the furniture from the start, each as a thing of its own, named after what it stands on.
func _lay_out(level: Level) -> void:
	for node in level.get_children():
		if not node is Sprite2D or not node.visible or node.centered:
			continue
		var on := picture_of(node)
		var next := node.get_index() + 1
		for i in Loose.ON.get(on, []).size():
			var one: Array = Loose.ON[on][i]
			var sprite := Sprite2D.new()
			sprite.texture = load("res://art/%s.png" % one[3])
			sprite.centered = false
			sprite.position = node.position + Vector2(one[1], one[2])
			sprite.visibility_layer = node.visibility_layer
			sprite.name = "%s_%d" % [node.name, i + 1]
			sprite.set_meta("laid", true)
			if (one[0] as String).begins_with("item:"):
				var id := (one[0] as String).trim_prefix("item:")
				sprite.set_meta("loose", Item.new("book:" + Loose.title_for(level.scene_file_path, sprite.name) if id == "book" else id))
			level.add_child(sprite)
			level.move_child(sprite, next + i)
		if on == "bookcase":
			_fill_shelves(level, node)


func _fill_shelves(level: Level, sprite: Sprite2D) -> void:
	var box := box_of(sprite)
	if level.get_children().any(func(node: Node) -> bool: return node is Books and box.has_point(node.position)):
		return
	var books := Books.new()
	books.own_look = false
	for i in 5:
		var title := Loose.title_for(level.scene_file_path, "%s %d" % [sprite.name, i])
		if i == 0:
			books.titles.clear()
		if not title in books.titles:
			books.titles.append(title)
	_add_part(level, books, box.position + Vector2(box.size.x * 0.3, 40.0), Vector2(18, 24))


func _make_loose(level: Level, sprite: Sprite2D, item: Item) -> void:
	var loose := Loose.new()
	loose.sprite = sprite
	loose.item = item
	loose.reach = 30.0
	var wide := sprite.texture.get_size()
	_add_part(level, loose, sprite.position + wide / 2.0, (wide / 2.0).max(Vector2(6, 6)))
	loose.by_mouse_only = true


## Somebody took it.
func lift(loose: Loose) -> void:
	loose.remove_from_group("interactables")
	loose.queue_free()
	_take_off(_game.level, loose.sprite)


## Every spot in this room where it can stand on something, as [from, to, y of the top]: the middle of it goes anywhere
## between the two.
func spots_for(item: Item) -> Array:
	var level := _game.level
	var wide := item.floor_picture().get_size()
	var room := level.space_around(_game.survivor.world_x)
	var found := []
	for node in level.get_children():
		var sprite := node as Sprite2D
		if sprite == null or not sprite.visible or sprite.is_queued_for_deletion() or not TOPS.has(picture_of(sprite)):
			continue
		var tops: Variant = TOPS[picture_of(sprite)]
		for top: float in tops if tops is Array else [tops]:
			var y := sprite.position.y + top
			var from := INF
			var last := INF
			for x in range(int(sprite.position.x), int(sprite.position.x + sprite.texture.get_width()) + 1, 2):
				var fits := x > room.x - 20.0 and x < room.y + 20.0 and _holds(sprite, x - wide.x / 2.0 - sprite.position.x, wide, top) and _is_free(level, Rect2(x - wide.x / 2.0, y - wide.y, wide.x, wide.y))
				if fits:
					from = minf(from, x)
					last = x
				if from != INF and (not fits or x + 2 > sprite.position.x + sprite.texture.get_width()):
					found.append([from, last, y])
					from = INF
	return found


## Puts something carried on a table, or on the floor when `y` is INF. The middle of it goes to `x`.
func stand(item: Item, x: float, y := INF) -> void:
	for place: Array in _game.inventory.places():
		var i := place.find(item)
		if i < 0:
			continue
		var wide := item.floor_picture().get_size()
		if item.id == Item.LAPTOP: # opened, ready to be used
			var one := ["laptop", roundf(x - wide.x / 2.0), (Stash.FLOOR - _game.level.height_at(x) if y == INF else y) - wide.y, false, item.about]
			(stands.get_or_add(_game.level.scene_file_path, []) as Array).append(one)
			_set_down(_game.level, one)
		elif y == INF:
			Stash.drop(_game.level, item, x - wide.x / 2.0 + Stash.FIRST, 6.0) # just where it was put
		else:
			var one := ["item", roundf(x - wide.x / 2.0), y - wide.y, false, SaveGame.items_of([item])]
			(stands.get_or_add(_game.level.scene_file_path, []) as Array).append(one)
			_set_down(_game.level, one)
		place[i] = null
		_game.inventory.clothes_changed.emit()
		_game.sounds.play("soft", _game, x, 0.2)
		_game.be_heard(_game.survivor.position, 0.08)
		return


## The height of a top that something this wide can stand on at `x`, the one nearest to `y`, or INF. What counts is the
## picture: there has to be board under nearly all of it, and room above.
func _top_at(level: Level, x: float, wide: Vector2, y: float) -> float:
	var best := INF
	for node in level.get_children():
		if not node is Sprite2D or not node.visible or node.is_queued_for_deletion() or not TOPS.has(picture_of(node)):
			continue
		var tops: Variant = TOPS[picture_of(node)]
		for top: float in tops if tops is Array else [tops]:
			var from: float = x - wide.x / 2.0 - node.position.x
			if _holds(node, from, wide, top) and (best == INF or absf(node.position.y + top - y) < absf(best - y)):
				best = node.position.y + top
	return best


static var _images := {}


static func _holds(sprite: Sprite2D, from: float, wide: Vector2, top: float) -> bool:
	var file := sprite.texture.resource_path
	if not _images.has(file):
		_images[file] = sprite.texture.get_image()
	var image: Image = _images[file]
	var on_wall := picture_of(sprite).begins_with("kitchen") # with the tiles behind it
	var under := 0
	for i in int(wide.x):
		var x := int(from) + i
		if x < 0 or x >= image.get_width():
			continue
		if image.get_pixel(x, mini(int(top) + 1, image.get_height() - 1)).a > 0.5:
			under += 1
		for up: int in [3, 7, 12]:
			if not on_wall and up < wide.y and top - up >= 0.0 and image.get_pixel(x, int(top) - up).a > 0.5:
				return false
	return under >= wide.x * 0.85


## Nothing else stands there.
func _is_free(level: Level, mine: Rect2) -> bool:
	return not level.get_children().any(func(node: Node) -> bool:
		if node.is_queued_for_deletion():
			return false
		if node is Laptop or node is Television:
			return mine.grow(-1.0).intersects(Rect2(node.position - Vector2(14, 14), Vector2(28, 26)))
		return node is Sprite2D and node.visible and (node.has_meta("loose") or CARRY.has(picture_of(node))) and box_of(node).grow(-1.0).intersects(mine))


## What part of its time making something takes at this spot.
static func bench_at(level: Level, x: float) -> float:
	var best := 1.0
	for node in level.get_children():
		if node is Sprite2D and node.visible and BENCHES.has(picture_of(node)) and box_of(node).grow(24.0).has_point(Vector2(x, node.position.y)):
			best = minf(best, BENCHES[picture_of(node)])
	return best


func _make_fitting(level: Level, sprite: Sprite2D) -> void:
	var id := picture_of(sprite)
	if not CARRY.has(id) and not WOOD.has(id):
		return
	var fitting := Fitting.new()
	fitting.sprite = sprite
	fitting.id = id
	fitting.position = sprite.position + sprite.texture.get_size() / 2.0
	fitting.grab = sprite.texture.get_size() / 2.0
	fitting.reach = fitting.grab.x + 22.0
	level.add_child(fitting)


static func box_of(sprite: Sprite2D) -> Rect2:
	return Rect2(sprite.position, sprite.texture.get_size())


## The parts of a thing that do something: its lamp, its switch, its drawers.
func _parts(level: Level, sprite: Sprite2D) -> Array[Node]:
	var box := box_of(sprite)
	var found: Array[Node] = []
	for node in level.get_children():
		if node is Node2D and not node.is_queued_for_deletion() and box.has_point(node.position):
			if node is Microwave or node is Radio or node is Electric or node is Fitting and node.sprite == sprite or node is LookAt:
				found.append(node)
			elif node is PixelLight and node.kind == PixelLight.Kind.GLOW:
				found.append(node)
			elif node is LightSwitch and not node.on_wall:
				found.append(node)
			elif node is Stash and not node.on_floor and WOOD.has(picture_of(sprite)):
				found.append(node)
	return found


## Something on top of it, other than its own parts.
func burden(level: Level, sprite: Sprite2D) -> String:
	var box := box_of(sprite).grow_individual(-4.0, 12.0, -4.0, 0.0)
	for node in level.get_children():
		if node == sprite or node.is_queued_for_deletion():
			continue
		if node is Laptop and box.has_point(node.position) and node.position.y < box.end.y - 12.0:
			return "laptop"
		if node is Television and box.has_point(node.position):
			return "television"
		if node is Sprite2D and node.visible and CARRY.has(picture_of(node)) and not HANGS.has(picture_of(node)):
			var other := box_of(node)
			if absf(other.get_center().x - box.get_center().x) < box.size.x / 2.0 and other.end.y < box.end.y - 8.0 and other.end.y > box.position.y:
				return CARRY[picture_of(node)][0]
	return ""


func _clear_away(level: Level, sprite: Sprite2D) -> void:
	for part in _parts(level, sprite):
		if part is Stash:
			for item: Item in part.items:
				if item:
					Stash.drop(level, item, part.position.x)
		for group in part.get_groups():
			part.remove_from_group(group)
		part.queue_free()
	_shed(level, sprite)
	sprite.visible = false
	sprite.queue_free()


## Small things that stood on it fall to the floor.
func _shed(level: Level, sprite: Sprite2D) -> void:
	if not WOOD.has(picture_of(sprite)) or level != _game.level:
		return
	for node in level.get_children():
		if node is Loose and node.sprite != sprite and node.sprite.has_meta("loose") and not node.is_queued_for_deletion() and box_of(sprite).grow(1.0).intersects(box_of(node.sprite)):
			Stash.drop(level, node.item, node.position.x)
			lift(node)


## A sleeping bag on the floor: one can sleep in it, or roll it up and take it along.
func _make_bed_of(level: Level, sprite: Sprite2D) -> void:
	var bed := Bed.new()
	bed.sheets = 0
	bed.quality = 0.5
	bed.portable = true
	bed.reach = 46.0
	bed.set_meta("sprite", sprite)
	_add_part(level, bed, Vector2(sprite.position.x + 64.0, 280.0), Vector2(62, 24))
	bed.label_at = Vector2(0, -46)


## Remembers that it is not where it was.
func _take_off(level: Level, sprite: Sprite2D) -> void:
	var path := level.scene_file_path
	_game.bullets.scars.soaked.leaves(level, sprite)
	if sprite.has_meta("stands"):
		(stands[path] as Array).erase(sprite.get_meta("stands"))
	else:
		(gone.get_or_add(path, []) as Array).append(str(sprite.name))
	_clear_away(level, sprite)


## Both hands have to be free.
func pick_up(fitting: Fitting) -> void:
	var game := _game
	if game.inventory.hands != [null, null]:
		game.say("I need both hands for that.")
		return
	var above := burden(game.level, fitting.sprite)
	if above:
		game.say("There is a %s on it." % above)
		return
	for part in _parts(game.level, fitting.sprite):
		if part is Microwave and part.food:
			game.say("There is still something in it.")
			return
	carried = fitting.id
	_running = _parts(game.level, fitting.sprite).any(func(part: Node) -> bool: return part is Radio and part.on)
	var stains := game.bullets.scars.soaked.leaves(game.level, fitting.sprite)
	_take_off(game.level, fitting.sprite)
	game.bullets.scars.soaked.in_hands = stains
	game.inventory.hands_full = true
	game.sounds.play("soft", game, game.survivor.world_x, 0.5)
	game.be_heard(game.survivor.position, 0.15)
	_picture.texture = load("res://art/%s.png" % carried)
	game.bullets.scars.soaked.carry(_picture)


## A laptop is no picture but a thing of its own, with somebody's life in it. It goes into the bag or a hand.
func pick_up_laptop(laptop: Laptop) -> void:
	var game := _game
	var item := Item.new(Item.LAPTOP)
	item.about = _of(laptop)
	if not game.inventory.take([item], 0):
		game.say("No room. It takes a hand, or a place in the bag.")
		return
	var path := game.level.scene_file_path
	if laptop.has_meta("stands"):
		(stands[path] as Array).erase(laptop.get_meta("stands"))
	else:
		(gone.get_or_add(path, []) as Array).append(str(laptop.name))
	_take_laptop(laptop)
	game.sounds.play("soft", game, game.survivor.world_x, 0.3)


## The one in the hands, right where the survivor stands. What happens on it is kept in the item.
func use_laptop(item: Item) -> void:
	var game := _game
	if not game.survivor.is_free() or game.computer.visible:
		return
	var level := game.level
	var laptop := Laptop.new()
	laptop.in_hand = true
	for what: String in item.about:
		laptop.set(what, item.about[what])
	laptop.plugged = Outlet.reaches(level, game.survivor.world_x)
	laptop.position = game.survivor.position + Vector2(IN_HAND.x * game.survivor.body_side(), IN_HAND.y)
	level.add_child(laptop)
	laptop.remove_from_group("interactables")
	laptop.use(game)
	if game.computer.visible:
		await game.computer.closed
	if is_instance_valid(laptop):
		item.about = _of(laptop)
		laptop.queue_free()


func _take_laptop(laptop: Laptop) -> void:
	laptop.remove_from_group("interactables")
	laptop.queue_free()


static func _of(laptop: Laptop) -> Dictionary:
	var kept := {}
	for one: String in OF_LAPTOP:
		kept[one] = laptop.get(one)
	if laptop.screen:
		kept._kept = laptop.screen.to_save()
	return kept


func _set_down_laptop(level: Level, one: Array) -> void:
	var laptop := Laptop.new()
	for what: String in one[4]:
		laptop.set(what, one[4][what])
	laptop.set_meta("stands", one)
	laptop.plugged = Outlet.reaches(level, one[1] + 13.0)
	laptop.position = Vector2(one[1] + 13.0, one[2] + 11.0)
	laptop.label_at = Vector2(0, -30)
	level.add_child(laptop, true)


## They carry a radio that is on.
func carries_sound() -> bool:
	return carried == "radio" and _running


func is_hauling() -> bool:
	return carried != "" or _game.undertaking.tows != null


## Doors, switches and the like still work with an elbow.
func allows(thing: Interactable) -> bool:
	return not is_hauling() or thing is RoomDoor and not thing is Vent or thing is SideDoor or thing is LightSwitch or thing is Lift or thing is LookAt or thing is Note


func words() -> String:
	return "Put it down" if carried else "Let go of it"


## Where it would stand now: on something with a top, on the wall, or on the floor. INF where it can't.
func _spot() -> Vector2:
	var level := _game.level
	var survivor := _game.survivor
	var wide := _picture.texture.get_size()
	var space := level.space_around(survivor.world_x)
	var x := survivor.world_x + clampf(_game.aim.x - survivor.world_x, -ARM, ARM)
	_wanted = Vector2(roundf(x - wide.x / 2.0), HANGS.get(carried, FOOT - wide.y))
	if x < space.x + wide.x / 2.0 or x > space.y - wide.x / 2.0 or level.low or level.outdoors or level.height_at(x) != 0.0:
		return Vector2.INF
	var at := Vector2(roundf(x - wide.x / 2.0), FOOT - wide.y)
	if HANGS.has(carried):
		at.y = HANGS[carried]
	elif wide.y < SMALL:
		var top := _top_at(level, x, wide, _game.aim.y)
		if top != INF:
			at.y = top - wide.y
		elif carried in ON_TOPS:
			return Vector2.INF
	var mine := Rect2(at, wide)
	for node in level.get_children():
		if (node is RoomDoor and not node is Vent and not (node is WeakWall and not node.is_open()) or node is Lift) and mine.grow_individual(14.0, 90.0, 14.0, 90.0).has_point(node.position):
			return Vector2.INF
		if node is Sprite2D and node.visible and (CARRY.has(picture_of(node)) or node.has_meta("loose")) and box_of(node).grow(-3.0).intersects(mine):
			return Vector2.INF
	return at


## Puts something down that was not carried in both hands: the sleeping bag.
func leave(id: String, at: Vector2) -> void:
	var one := [id, at.x, at.y, false]
	(stands.get_or_add(_game.level.scene_file_path, []) as Array).append(one)
	_set_down(_game.level, one)


func take_back(bed: Bed) -> void:
	var sprite := bed.get_meta("sprite") as Sprite2D
	_take_off(_game.level, sprite)
	bed.remove_from_group("interactables")
	bed.queue_free()


func put_down() -> void:
	if carried == "":
		_game.undertaking.let_go()
		return
	var at := _spot()
	if at == Vector2.INF:
		_game.say("That belongs on a table." if carried in ON_TOPS else "Not there.")
		return
	_leave_at(at)
	_game.sounds.play("soft", _game, _game.survivor.world_x, 0.6)
	_game.be_heard(_game.survivor.position, 0.2)


## Lets go of it right here, loudly.
func let_fall() -> void:
	if carried == "":
		_game.undertaking.let_go()
		return
	var loud: float = CARRY[carried][1]
	var wide := _picture.texture.get_size()
	_leave_at(Vector2(roundf(_game.survivor.world_x - wide.x / 2.0), FOOT - wide.y))
	_game.sounds.play("bang", _game, _game.survivor.world_x, loud)
	_game.noise.emit(_game.survivor.position, loud)


func _leave_at(at: Vector2) -> void:
	var one := [carried, at.x, at.y, _running]
	(stands.get_or_add(_game.level.scene_file_path, []) as Array).append(one)
	_set_down(_game.level, one)
	_game.bullets.scars.soaked.set_down(_game.level, one)
	carried = ""
	_running = false
	_game.inventory.hands_full = false
	if one[0] in Outlet.CORDS:
		var reaches := Outlet.reaches(_game.level, at.x + _picture.texture.get_size().x / 2.0)
		_game.say("Plugged in." if reaches else "No outlet near enough for the cord.")


## A glowstick on a table, until it is spent.
func _let_glow(lies: Sprite2D, stick: Item, one: Array) -> void:
	var glow := Glowstick.new(stick.id, stick.glows_until)
	glow.position = lies.texture.get_size() / 2.0 - Vector2(0, 3)
	lies.visibility_layer |= PixelRenderer.SCREEN
	lies.add_child(glow)
	glow.went_dark.connect(func() -> void:
		stick.glows_until = -1.0
		stick.id = Glowstick.SPENT
		one[4] = SaveGame.items_of([stick])
		lies.texture = stick.floor_picture()
		lies.visibility_layer = PixelRenderer.ART)


func _set_down(level: Level, one: Array) -> void:
	if one[0] == Gadgets.KIND:
		Gadgets.put_up(level, one)
		return
	if one[0] == SetLights.KIND:
		SetLights.put_up(level, one)
		return
	if one[0] == CanWires.KIND:
		CanWires.put_up(level, one)
		return
	if one[0] == "item":
		var item: Item = SaveGame.items_from(one[4], 1)[0]
		if item == null:
			return
		var lies := Sprite2D.new()
		lies.texture = item.floor_picture()
		lies.centered = false
		lies.position = Vector2(one[1], one[2])
		lies.visibility_layer = PixelRenderer.ART
		lies.set_meta("stands", one)
		lies.set_meta("loose", item)
		if item.glows_until >= 0.0:
			_let_glow(lies, item, one)
		level.add_child(lies)
		_make_loose(level, lies, item)
		return
	if not CARRY.has(one[0]) and one[0] != Camp.BAG:
		return
	if one[0] == "laptop":
		_set_down_laptop(level, one)
		return
	var sprite := Sprite2D.new()
	sprite.texture = load("res://art/%s.png" % one[0])
	sprite.centered = false
	sprite.position = Vector2(one[1], one[2])
	sprite.visibility_layer = PixelRenderer.ART
	sprite.set_meta("stands", one)
	level.add_child(sprite)
	var has_outlet := Outlet.reaches(level, one[1] + sprite.texture.get_size().x / 2.0)
	if Electric.ALL.has(one[0]):
		if one[3] is bool: # just put down
			one[3] = 1 if has_outlet else 0
		_electrify(level, sprite)
	match one[0]:
		Camp.BAG: _make_bed_of(level, sprite)
		"workbench":
			var drawers := Stash.new()
			drawers.what = "workbench"
			drawers.reach = 34.0
			drawers.set_meta("stands", one)
			if one.size() > 4:
				drawers.from_save({items = one[4]})
			_add_part(level, drawers, Vector2(one[1] + 40.0, 250.0), Vector2(36, 20))
		"microwave":
			var light := _add_light(level, sprite.position + Vector2(14, 14), Color(1, 0.85, 0.5), 0.7, 22.0)
			var works := Microwave.new()
			works.own_look = false
			works.light = NodePath("../" + light.name)
			works.reach = 20.0
			works.plugged = has_outlet
			_add_part(level, works, sprite.position + Vector2(19, 13), Vector2(20, 14))
		"radio":
			var works := Radio.new()
			works.own_look = false
			works.reach = 22.0
			works.on = one[3]
			_add_part(level, works, sprite.position + sprite.texture.get_size() / 2.0, Vector2(18, 15))
	if LAMPS.has(one[0]):
		_light_up(level, sprite, has_outlet)
	_make_fitting(level, sprite)


## Its bulb and its switch, unless the room has made them already.
func _light_up(level: Level, sprite: Sprite2D, plugged: bool) -> void:
	var box := box_of(sprite)
	if level.get_children().any(func(node: Node) -> bool: return node is LightSwitch and not node.on_wall and not node.is_queued_for_deletion() and box.has_point(node.position)):
		return
	var lamp: Array = LAMPS[picture_of(sprite)]
	var light := _add_light(level, sprite.position + lamp[0], lamp[1], lamp[2], lamp[3])
	var works := LightSwitch.new()
	works.what = "lamp"
	works.plugged = plugged
	works.on_wall = false
	works.lights = [NodePath("../" + light.name)] as Array[NodePath]
	works.reach = 24.0
	_add_part(level, works, sprite.position + lamp[0] + Vector2(0, 4), Vector2(box.size.x / 2.0, box.size.y / 2.0))


## Heaters and coolers work wherever they stand.
func _electrify(level: Level, sprite: Sprite2D) -> void:
	var id := picture_of(sprite)
	if not Electric.ALL.has(id):
		return
	var works: Electric = Tracker.new() if id == "spy_desk" else Electric.new()
	works.sprite = sprite
	works.id = id
	works.name = str(sprite.name) + "Works"
	works.reach = 26.0
	var state := int((sprite.get_meta("stands") as Array)[3]) if sprite.has_meta("stands") else int(plugs.get("%s|%s" % [level.scene_file_path, sprite.name], 1))
	works.on = state == 2
	_add_part(level, works, sprite.position + sprite.texture.get_size() / 2.0, sprite.texture.get_size() / 2.0)


func _add_part(level: Level, part: Interactable, at: Vector2, grab: Vector2) -> void:
	part.position = at
	part.grab = grab
	part.label_at = Vector2(0, -30)
	level.add_child(part, true)


func _add_light(level: Level, at: Vector2, color: Color, energy: float, reach: float) -> PixelLight:
	var light := PixelLight.new()
	light.kind = PixelLight.Kind.GLOW
	light.color = color
	light.energy = energy
	light.reach = reach
	light.switched_on = false
	light.powered = level.power
	light.position = at
	light.visibility_layer = PixelRenderer.ART
	level.add_child(light, true)
	return light


static func strength_for(id: String) -> int:
	return HEAVY.get(id, 1)


## Or else it is said what is missing.
func is_strong_enough(id: String) -> bool:
	var lacks := Stats.lacks_strength(_game, strength_for(id))
	if lacks:
		_game.say("It won't budge. That %s." % lacks)
	return lacks == ""


## Blow by blow. What was in it lies on the floor afterwards, with the boards.
func take_apart(fitting: Fitting) -> void:
	var above := burden(_game.level, fitting.sprite)
	if above:
		_game.say("There is a %s on it." % above)
		return
	if _work.is_going() or not _game.survivor.is_free() or not is_strong_enough(fitting.id):
		return
	_taking = fitting
	_done = 0.0
	_work.start(_game, fitting.global_position, QUIETLY if _game.inventory.driver() != "" else Work.HAMMER, false)


func _process(delta: float) -> void:
	_mind_work(delta)
	if is_hauling() and (_game.is_seized() or _game.survivor.is_hiding()):
		let_fall()
	_picture.visible = carried != "" and not _game.is_busy_elsewhere()
	if carried == "":
		return
	var survivor := _game.survivor
	var wide := _picture.texture.get_size()
	var low := survivor.position.y + minf(16.0 + maxf(wide.y - SMALL, 0.0) * 0.45, 58.0) + (26.0 if survivor.crouching else 0.0)
	var bob := 1.0 if absf(survivor.velocity) > 6.0 and survivor.frame % 4 < 2 else 0.0
	_picture.position = Vector2(floorf(survivor.world_x) + survivor.body_side() * 13.0 - floorf(wide.x / 2.0), roundf(low - wide.y + bob))
	if absf(survivor.velocity) < 6.0 and _picture.visible:
		var at := _spot()
		placing.show_at(_picture.texture, at if at != Vector2.INF else _wanted, at != Vector2.INF)


func _mind_work(delta: float) -> void:
	if not _work.is_going():
		return
	if not is_instance_valid(_taking):
		_work.stop()
		return
	_done += _work.update(delta)
	if _work.struck:
		_taking.shake()
	if _done >= BLOWS * Work.HAMMER.every:
		_work.stop()
		var level := _game.level
		var x := _taking.global_position.x
		var boards: int = WOOD[_taking.id]
		Stats.practise(_game, "lift")
		_take_off(level, _taking.sprite)
		_game.sounds.play("wall_falls", _game, x, 0.35)
		for i in boards:
			Stash.drop(level, Item.new("slat"), x)
		_game.say("%d boards." % boards if boards > 1 else "One board.")


## What the right mouse button does at this spot, or null.
func fitting_at(at: Vector2) -> Fitting:
	var best: Fitting = null
	for node: Node in _game.level.get_children():
		if node is Fitting and not node.is_queued_for_deletion() and box_of(node.sprite).grow(2.0).has_point(at) and (best == null or node.grab.x < best.grab.x):
			if absf(node.position.x - _game.survivor.world_x) < 60.0 or _game.is_lit_at(node.position):
				best = node
	return best


func to_save() -> Dictionary:
	for path: String in stands: # whether a radio was left running
		if _game.is_loaded(path):
			for node: Node in _game.place_called(path).get_children():
				if node is Laptop and node.has_meta("stands"):
					(node.get_meta("stands") as Array)[4] = _of(node)
				if node is Stash and node.has_meta("stands"):
					var bench := node.get_meta("stands") as Array
					bench.resize(5)
					bench[4] = node.to_save().items
				if node is Radio:
					for one: Array in stands[path]:
						if one[0] == "radio" and absf(one[1] + 16.0 - node.position.x) < 3.0:
							one[3] = node.on
	return {gone = gone.duplicate(true), stands = stands.duplicate(true), plugs = plugs.duplicate(), books_out = books_out.duplicate(), carried = carried}


func from_save(kept: Dictionary) -> void:
	gone = kept.get("gone", {}).duplicate(true)
	stands = kept.get("stands", {}).duplicate(true)
	plugs = kept.get("plugs", {}).duplicate()
	books_out = kept.get("books_out", []).duplicate()
	carried = kept.get("carried", "")
	if carried == "laptop": # in both hands, in games from before it fitted into a bag
		var item := Item.new(Item.LAPTOP)
		item.about = kept.get("laptop", {}).duplicate(true)
		_game.inventory.hands[0] = item
	if not CARRY.has(carried) or carried == "laptop":
		carried = ""
	if carried:
		_picture.texture = load("res://art/%s.png" % carried)
		_game.bullets.scars.soaked.carry(_picture)
		_game.inventory.hands_full = true
