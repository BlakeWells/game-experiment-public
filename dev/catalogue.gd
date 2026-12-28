extends Node
## Development only: every picture is in the palette of the map maker or left out for a reason, every piece works in the running
## game, and the things of the old places fall apart into the right parts. Give a folder for a picture of each category.

const EACH := 1300.0
const HERE := "apt_2406"

var _wrong := 0
var _checked := {}


func _ready() -> void:
	_pictures_are_known()
	_names_stay_apart()
	_old_places_fall_apart()
	_words()
	await _pieces_work()
	print("ok catalogue, %d pieces" % MapCatalogue.pieces().size() if _wrong == 0 else "WRONG %d" % _wrong)
	get_tree().quit()


func _bad(what: String) -> void:
	_wrong += 1
	print("WRONG ", what)


func _pictures_are_known() -> void:
	var used := {}
	for one: Dictionary in MapCatalogue.pieces():
		if one.category == "new": # found by itself, see _add_unlabelled
			continue
		for part: Dictionary in one.nodes:
			used[MapCatalogue.art_of(part)] = true
		if not MapCatalogue.categories().any(func(category: Dictionary) -> bool: return category.id == one.category):
			_bad("%s is in no category" % one.id)
	var kinds: Dictionary = MapCatalogue._read().kinds
	for kind: String in kinds:
		used[kinds[kind].art] = true
	for file in DirAccess.get_files_at("res://art"):
		if not file.ends_with(".import"):
			continue
		var art := file.trim_suffix(".import").get_basename()
		if used.has(art) or art.begins_with("litter_") or file.trim_suffix(".import").get_extension() != "png":
			continue
		if not MapCatalogue.left_out().keys().any(func(name: String) -> bool: return art.match(name)):
			_bad("art/%s.png has no label" % art)
	for id: String in Item.ALL:
		if MapCatalogue.piece("item_" + id).is_empty():
			_bad("item %s is not in the palette" % id)


func _names_stay_apart() -> void:
	for one: Dictionary in MapCatalogue.pieces():
		var taken := {}
		var all := []
		for i in 3:
			all += MapCatalogue.make(one.id, Vector2(100 + i * 200, one.y), taken)
		var names := {}
		for part: Dictionary in all:
			if part.has("in"):
				continue
			if names.has(part.n):
				_bad("%s: two are called %s" % [one.id, part.n])
			names[part.n] = part.of
		for part: Dictionary in all:
			for kept: Variant in part.p.values():
				if kept is Dictionary:
					for path: String in [kept.to] if kept.has("to") else kept.get("tos", []):
						if names.get(path.trim_prefix("../"), "") != part.of:
							_bad("%s: %s points at %s" % [one.id, part.n, path])
		var image := MapCatalogue.image_of(one.nodes)
		if image == null or image.is_invisible():
			_bad("%s has no picture" % one.id)


func _old_places_fall_apart() -> void:
	var things := 0
	for file in DirAccess.get_files_at("res://scenes"):
		var level := (load("res://scenes/" + file) as PackedScene).instantiate()
		if level is Level:
			var data := MapCodec.take(level)
			MapCatalogue.group(data)
			var by := {}
			for one: Dictionary in data.nodes:
				if not one.has("of"):
					_bad("%s: %s belongs to nothing" % [file, one.n])
					continue
				(by.get_or_add(one.of, []) as Array).append(one)
			for of: String in by:
				things += 1
				if not by[of].any(func(one: Dictionary) -> bool: return one.n == of and not one.has("in")):
					_bad("%s: there is no %s" % [file, of])
				if MapCatalogue.label_of(data, of) == "":
					_bad("%s: %s has no name" % [file, of])
				var wide := MapCatalogue.box_of_all(by[of]).size.x
				if by[of].size() > 1 and wide > 340.0:
					_bad("%s: %s is %d wide" % [file, of, wide])
				var ways: Array = by[of].filter(func(one: Dictionary) -> bool: return one.k in ["room_door", "locked_door", "vent", "bed", "toilet", "balcony_door"])
				if ways.size() > 1:
					_bad("%s: %s does two things" % [file, of])
		level.free()
	print("%d things in the old places" % things)


## Whatever has a name for people exists on its kind.
func _words() -> void:
	var all: Dictionary = MapCatalogue._read().properties
	for kind: String in all:
		for called: String in all[kind]:
			if kind != "any" and not MapCodec.defaults(kind).has(called):
				_bad("%s has no %s" % [kind, called])
			elif kind != "any" and all[kind][called].shown == "choice" and MapCatalogue.choices(kind, called).is_empty():
				_bad("%s %s has no choices" % [kind, called])


func _pieces_work() -> void:
	SaveGame.file = "user://catalogue_test.save"
	Menu.shown = true
	SaveGame.forget(SaveGame.file)
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	game.mimic.set_process(false)
	var old := (load("res://scenes/%s.tscn" % HERE) as PackedScene).instantiate()
	var empty := MapCodec.take(old)
	old.free()
	empty.nodes = empty.nodes.filter(func(one: Dictionary) -> bool: return one.n == "Wall")
	empty.level.power = true
	for category: Dictionary in MapCatalogue.categories():
		var here: Array = MapCatalogue.pieces(category.id)
		var page := 0
		while here:
			page += 1
			var data := empty.duplicate(true)
			var taken := {Wall = true}
			var x := 100.0
			while here and x + float(here[0].size[0]) < EACH:
				var one: Dictionary = here.pop_front()
				var wide := maxf(one.size[0], 24.0)
				data.nodes += MapCatalogue.make(one.id, Vector2(roundf(x + wide / 2.0), one.y), taken)
				x += wide + 12.0
			for i in 6:
				data.nodes.append({n = "TestLamp%d" % i, k = "pixel_light", p = {position = {"xy": [120.0 + i * 220.0, 117.0]}, energy = 1.3, reach = 420.0, spread = 1.5, needs_power = false}})
			for part: Dictionary in data.nodes: # a switch on the wall is given its lamps in the map maker
				if part.k == "light_switch" and not part.p.has("lights"):
					part.p.lights = {"tos": ["../TestLamp0"]}
			await _live_in(game, data, "%s_%d" % [category.id, page])
	SaveGame.forget(SaveGame.file)
	game.queue_free()
	await get_tree().process_frame


func _live_in(game: Game, data: Dictionary, called: String) -> void:
	var path := Building.place(HERE)
	game._show(Building.place("hallway"))
	if game._places.has(path):
		game._places[path].free()
	var level := MapCodec.build(JSON.parse_string(JSON.stringify(data)))
	level.scene_file_path = path
	game._places[path] = level
	game.hauling.fit_out(level, path)
	game.actions.fit_out(level, path)
	if level.get_child_count() < data.nodes.filter(func(one: Dictionary) -> bool: return not one.has("in")).size():
		_bad("%s: something was not built" % called)
	game.resume(path, 60.0)
	for i in 2:
		await get_tree().process_frame
	SaveGame.keep_place(level)
	for node in level.get_children():
		if node is Interactable:
			node.prompt()
			node.seen_as()
			node.second_prompt()
			node.is_known()
	if OS.get_cmdline_user_args().size() > 0:
		for light: Node in level.get_children():
			if light is PixelLight:
				light.switched_on = true
		for i in 3:
			game.resume(path, 220.0 + i * 420.0)
			await get_tree().create_timer(0.25).timeout
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_cmdline_user_args()[0], called, i])
