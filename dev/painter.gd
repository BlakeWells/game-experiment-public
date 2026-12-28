extends Node
## Development only: walls that nobody touched stay as they are to the pixel, changed ones come out whole, and the ducts that
## DuctMaker builds from the tables are those of the game. Saves pictures of every look and of some changes to user://painter.

var _wrong := 0
var _folder := "user://painter/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_folder)
	_untouched()
	_changed()
	_looks()
	_ducts()
	_new_duct()
	print("ok painter" if _wrong == 0 else "WRONG %d" % _wrong)
	get_tree().quit()


func _bad(what: String) -> void:
	_wrong += 1
	print("WRONG ", what)


func _data(short: String) -> Dictionary:
	var level := (load(Building.place(short)) as PackedScene).instantiate() as Level
	var data := MapCodec.take(level)
	level.free()
	return data


## Pixels that differ, leaving out those one cannot see.
func _off(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size():
		return -1
	var x := a.get_data()
	var y := b.get_data()
	if x == y:
		return 0
	var off := 0
	for i in range(0, x.size(), 4):
		if x[i + 3] != y[i + 3] or x[i + 3] and (absi(x[i] - y[i]) > 1 or absi(x[i + 1] - y[i + 1]) > 1 or absi(x[i + 2] - y[i + 2]) > 1):
			off += 1
	return off


func _untouched() -> void:
	var rooms := 0
	var known := 0
	var slowest := 0
	for file in DirAccess.get_files_at("res://scenes"):
		var short := file.trim_suffix(".remap").get_basename()
		if short in ["main", "balcony"]:
			continue
		var data := _data(short)
		data.wall = JSON.parse_string(JSON.stringify(WallPainter.recipe_of(data)))
		var began := Time.get_ticks_msec()
		var off := _off(WallPainter.paint(data), WallLooks.picture(data.wall.base))
		slowest = maxi(slowest, Time.get_ticks_msec() - began)
		if off:
			_bad("%s is not the same: %d pixels" % [short, off])
		if WallPainter.ENDS.has(data.wall.kind):
			for room: Dictionary in data.wall.rooms:
				rooms += 1
				known += 0 if room.seen.is_empty() else 1
				if not room.seen:
					print("  not recognized: %s %d to %d" % [short, room.from, room.to])
		var doors: Array = data.nodes.filter(func(node: Dictionary) -> bool: return node.k == "side_door" and data.wall.kind == "flat").map(func(node: Dictionary) -> int: return int(MapCodec.place_of(node).x))
		for x: int in doors:
			if not data.wall.rooms.any(func(room: Dictionary) -> bool: return absi(room.to - x) < 3):
				_bad("%s has an inner door at %d without a wall" % [short, x])
	print("%d of %d rooms recognized, slowest picture %d ms" % [known, rooms, slowest])


func _save(image: Image, called: String) -> void:
	var on := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	on.fill(Color("c832c8"))
	on.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	on.save_png(_folder + called + ".png")


func _changed() -> void:
	# everything that opens the wall is taken away: only bare walls are left
	for short: String in ["apt_2504", "office_apartment", "hall_26_north", "hallway", "flat_nurse", "apt_2401_closet"]:
		var data := _data(short)
		data.wall = WallPainter.recipe_of(data)
		data.nodes = data.nodes.filter(func(node: Dictionary) -> bool: return node.n == "Wall")
		var bare := WallPainter.paint(data)
		_save(bare, "bare_" + short)
		if _holes(bare):
			_bad("%s still has holes in its wall" % short)
	# rooms made wider, moved, painted and divided
	for short: String in ["apt_2504", "hall_24_north", "office_apartment", "apt_2401_closet", "stairs_25", "roof"]:
		var data := _data(short)
		var recipe := WallPainter.recipe_of(data)
		data.wall = recipe
		WallPainter.widen(recipe, 0, 90)
		if recipe.kind != "stairs" and recipe.kind != "roof":
			WallPainter.split(recipe, recipe.rooms[-1].from + 150)
			recipe.rooms[-1].look = {"hall": "hall_23", "closet": "bath_blue"}.get(recipe.kind, "paper_green")
			recipe.rooms[-1].floor = "carpet_red"
		else:
			recipe.rooms[-1].look = "tint_green"
		for node: Dictionary in data.nodes: # what stands behind the first room moves along
			if node.has("p") and node.p.has("position") and node.n != "Wall" and MapCodec.place_of(node).x > recipe.rooms[0].from + 330:
				node.p.position.xy[0] += 90
		var began := Time.get_ticks_msec()
		var image := WallPainter.paint(data)
		print("%s changed in %d ms" % [short, Time.get_ticks_msec() - began])
		if image.get_width() != recipe.to - recipe.from:
			_bad(short + " has the wrong width")
		_save(image, "changed_" + short)
	# a new flat with one of everything
	var fresh := {name = "New", level = {width = 1500.0, ceiling = 112.0}, nodes = WallPainter.empty_nodes("flat", 1500.0), wall = WallPainter.new_recipe("flat", 1500.0, "paper_blue", "oak")}
	WallPainter.split(fresh.wall, 420)
	WallPainter.split(fresh.wall, 900)
	fresh.wall.rooms[0].look = "bath_red"
	fresh.wall.rooms[0].floor = "tiles_white"
	fresh.wall.rooms[2].look = {id = "plaster_blue", color = "705a80"}
	for one: Array in [[100, 144], [480, 532, 535, 587], [1000, 1054, 1056, 1110]]:
		fresh.nodes.append({n = "Light%d" % one[0], k = "window_light", p = {panes = {"points": range(0, one.size(), 2).map(func(i: int) -> Array: return [one[i], one[i + 1]])}}})
	fresh.nodes.append({n = "FrontDoor", k = "Sprite2D", p = {texture = {"art": "res://art/door.png"}, centered = false, position = {"xy": [1300, 145]}}})
	_save(WallPainter.paint(fresh), "new_flat")
	var hall := {name = "New", level = {width = 1500.0}, nodes = WallPainter.empty_nodes("hall", 1500.0), wall = WallPainter.new_recipe("hall", 1500.0, "hall_24", "hall_24")}
	hall.nodes.append({n = "Door1", k = "Sprite2D", p = {texture = {"art": "res://art/door.png"}, centered = false, position = {"xy": [200, 143]}}})
	hall.nodes.append({n = "LookLift", k = "lift", p = {position = {"xy": [600, 200]}}})
	hall.nodes.append({n = "Niche1", k = "closet", p = {bare = true, position = {"xy": [800, 298]}}})
	hall.nodes.append({n = "Big", k = "window_light", p = {panes = {"points": [[1000, 1058], [1062, 1120], [1124, 1182], [1186, 1244]]}}})
	_save(WallPainter.paint(hall), "new_hall")
	_save(WallPainter.paint({name = "New", level = {width = 300.0, ceiling = 150.0}, nodes = [], wall = WallPainter.new_recipe("closet", 300.0)}), "new_closet")


func _holes(image: Image) -> bool:
	for y in range(100, 292, 6):
		for x in range(0, image.get_width(), 5):
			if image.get_pixel(x, y).a < 1.0:
				return true
	return false


func _looks() -> void:
	var sheet := Image.create_empty(1600, 210 * 6, false, Image.FORMAT_RGBA8)
	var i := 0
	for one: Array in WallLooks.WALLS:
		var image := Image.create_empty(196, 400, false, Image.FORMAT_RGBA8)
		WallLooks.shell(image, 0, 196, one[2] == "Halls")
		WallLooks.wall(image, 0, 196, 85 if one[2] == "Halls" else 112, one[3], 0)
		WallLooks.ground(image, 0, 196, WallLooks.FLOORS[i % WallLooks.FLOORS.size()][3], 0)
		sheet.blit_rect(image, Rect2i(0, 145, 196, 205), Vector2i(i % 8 * 200, i / 8 * 210))
		i += 1
	sheet.save_png(_folder + "looks.png")
	for kind: String in ["flat", "hall", "closet", "stairs", "roof", "duct"]:
		for one: Dictionary in WallPainter.looks(kind):
			WallPainter.swatch(one.id)
		for one: Dictionary in WallPainter.floors(kind):
			WallPainter.swatch(one.id, true)


## The ducts that are kept in files are older than the openings on the stairs, which come into them when they are loaded.
func _ducts() -> void:
	var stairs := {}
	for room: String in Building.VENTS.keys():
		if room.begins_with("stairs"):
			stairs[room] = Building.VENTS[room]
			Building.VENTS.erase(room)
	for ring: Array in Building.HALLS.values():
		for hall: String in ring:
			var short := Building.duct_by(hall)
			var there := _data(short)
			var made := DuctMaker.make(hall)
			var built := MapCodec.build(made)
			var bare := MapCodec.take(built) # without what every node has anyway
			built.free()
			var texture: String = there.nodes[0].p.texture.art
			there.nodes[0].p.erase("texture")
			for a: Array in [[there.level, bare.level, "level"]] + there.nodes.map(func(node: Dictionary) -> Array: return [node, MapCodec.called(bare, node.n), node.n]):
				if not _alike(_through(a[0]), _through(a[1])):
					_bad("%s %s: %s, made %s" % [short, a[2], a[0], a[1]])
			if made.nodes.size() != there.nodes.size():
				_bad("%s has %d nodes, made %d" % [short, there.nodes.size(), made.nodes.size()])
			var image := WallPainter.paint(made)
			var off := _off(image, WallLooks.picture(texture))
			if off < 0 or off > image.get_width() * 20:
				_bad("%s looks different: %d pixels" % [short, off])
			if short in ["duct_25", "duct_25_west", "duct_26"]:
				_save(image, short)
	Building.VENTS.merge(stairs)


func _through(what: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(what))


## A table of a hall that ends in 0.5 or an order of keys makes no difference.
func _alike(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(func(key: String) -> bool: return b.has(key) and _alike(a[key], b[key]))
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(func(i: int) -> bool: return _alike(a[i], b[i]))
	if a is float and b is float:
		return absf(a - b) < 0.001
	return typeof(a) == typeof(b) and a == b


## A floor that was never there, with a single hall.
func _new_duct() -> void:
	var halls: Dictionary = Building.HALLS
	var risers: Array = Building.RISERS
	if halls.is_read_only():
		print("the floors cannot be changed yet, so no new duct")
		return
	halls[27] = ["hall_27_north"]
	Building.WIDTHS["hall_27_north"] = 1600.0
	var at := []
	for i in 9:
		var room := "apt_27%02d" % (i + 1)
		var x := DuctMaker.duct_x("hall_27_north", 200.0 + i * 30.0, room)
		Building.ROOMS[room] = [room.trim_prefix("apt_"), "hall_27_north", 200.0 + i * 30.0, 100.0, 5]
		Building.VENTS[room] = ["loose", 100.0, x]
		at.append(x)
	risers.append(["duct_26", 440.0, "duct_27", DuctMaker.duct_x("hall_27_north", 1500.0)])
	var made := DuctMaker.make("hall_27_north")
	var image := WallPainter.paint(made)
	_save(image, "duct_27")
	at.sort()
	for i in range(1, at.size()):
		if at[i] - at[i - 1] < DuctMaker.APART:
			_bad("two grilles stand on each other: %s" % [at])
	if made.level.has("left_to") or image.get_width() < at[-1] + 60 or made.nodes.size() != 1 + 9 * 4 + 2:
		_bad("the new duct is not right: %s" % made.level)
	print("new duct %d wide, openings at %s" % [image.get_width(), at])
