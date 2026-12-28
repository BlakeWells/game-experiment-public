extends Node
## Development only: every place of the game survives being taken apart into a map file and put together again.

var _wrong := 0


func _ready() -> void:
	_round_trip()
	_tables()
	print("ok maps" if _wrong == 0 else "WRONG %d" % _wrong)
	get_tree().quit()


func _bad(what: String) -> void:
	_wrong += 1
	print("WRONG ", what)


func _round_trip() -> void:
	var size := 0
	for file in DirAccess.get_files_at("res://scenes"):
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tscn"):
			continue
		var level := (load("res://scenes/" + file) as PackedScene).instantiate()
		if not level is Level:
			print("not a place: ", file)
			level.free()
			continue
		var text := JSON.stringify(MapCodec.take(level))
		size += text.length()
		var again := MapCodec.build(JSON.parse_string(text))
		_same(file, level, again)
		if JSON.stringify(MapCodec.take(again)) != text:
			_bad(file + " is not the same the second time")
		level.free()
		again.free()
	print("%d KB" % (size / 1024))


func _same(where: String, a: Node, b: Node) -> void:
	if a.get_child_count() != b.get_child_count():
		_bad("%s has %d nodes and then %d" % [where, a.get_child_count(), b.get_child_count()])
		return
	if a.name != b.name or a.get_groups().size() != b.get_groups().size() or MapCodec.kind_of(a) != MapCodec.kind_of(b):
		_bad("%s is %s" % [where, b.name])
	for one: Dictionary in a.get_property_list():
		if one.usage & PROPERTY_USAGE_STORAGE and one.name != "script":
			var x: Variant = a.get(one.name)
			var y: Variant = b.get(one.name)
			if x is ShaderMaterial and y is ShaderMaterial:
				if x.shader != y.shader:
					_bad("%s shader" % where)
			elif x is float or x is Vector2 or x is Color:
				if not is_equal_approx(x, y) if x is float else not x.is_equal_approx(y):
					_bad("%s %s: %s, then %s" % [where, one.name, x, y])
			elif x != y:
				_bad("%s %s: %s, then %s" % [where, one.name, x, y])
	for i in a.get_child_count():
		_same("%s/%s" % [where, a.get_child(i).name], a.get_child(i), b.get_child(i))


## Read back from the places themselves, the tables of the building are those that were written by hand.
func _tables() -> void:
	GameMap.first_tables()
	var first := GameMap.first_tables()
	var all := {}
	for file in DirAccess.get_files_at("res://scenes"):
		var short := file.trim_suffix(".remap").trim_suffix(".tscn")
		if short in ["main", "balcony"] or short.begins_with("duct"):
			continue
		all[short] = GameMap.original(short)
	var read := GameMap.tables_of({format = 1, id = "a", name = "a", base = "original", places = all})
	for called: String in first:
		var a: Variant = first[called]
		var b: Variant = read[called]
		if a is Array:
			for one: Variant in a:
				if not one in b and not (one[0] != "" and [one[2], one[3], one[0], one[1]] in b):
					_bad("%s: %s is gone" % [called, one])
			for one: Variant in b:
				if not one in a and not [one[2], one[3], one[0], one[1]] in a:
					_bad("%s: %s is new" % [called, one])
		else:
			for key: Variant in a:
				if not b.has(key) or a[key] != b[key]:
					_bad("%s %s: %s, then %s" % [called, key, a[key], b.get(key)])
			for key: Variant in b:
				if not a.has(key):
					_bad("%s %s: %s is new" % [called, key, b[key]])
	for career: String in FlatTable.ALL:
		var was: Dictionary = FlatTable.ALL[career]
		var now := MapLinks.facts(all[career], all.get(career + "_closet", {}))
		for key: String in ["width", "door", "vent", "closet"]:
			if was[key] != now[key]:
				_bad("%s %s: %s, then %s" % [career, key, was[key], now[key]])
