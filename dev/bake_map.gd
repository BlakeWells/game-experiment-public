extends Node
## Development only: brings what a map changes about the game's own building into the scenes themselves, so that everybody
## gets it. After `--`: the map file, and "write" to do it. Without "write" it only lists what is different.
## "not:roof/Air" leaves one thing as it was.
## Doors, vents and stairs that moved also need a new number in the tables of Building; those are named at the end.

const LINKS := ["RoomDoor", "Vent", "SideDoor", "Stairs", "WeakWall", "Closet", "Hatch"]

var _tables := []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var map := GameMap.from_text(FileAccess.get_file_as_string(args[0]))
	print("map %s, base %s, places %s, gone %s, rules %s, own pictures %s" % [map.name, map.get("base", ""), map.places.keys(), map.get("gone", []), map.get("rules", {}), map.get("pictures", {}).keys()])
	GameMap.use(map)
	for short: String in map.places:
		_bake(short, map.places[short], "write" in args)
	for line: String in _tables:
		print("LOOK AT THE TABLES: ", line)
	get_tree().quit()


func _bake(short: String, changed: Dictionary, writes: bool) -> void:
	var after: Dictionary = JSON.parse_string(JSON.stringify(changed))
	var before: Dictionary = JSON.parse_string(JSON.stringify(GameMap.original(short))) # numbers as in the file
	print("== ", short)
	if before.is_empty():
		print("  a new place, it has no scene yet")
		return
	var level := (load(Building.place(short)) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Level
	_change(level, "the place", before.level, after.level, MapCodec.defaults("level"))
	var old := _by_path(before)
	var new := _by_path(after)
	for path: String in old:
		if new.has(path) or _is_left(short, path):
			continue
		print("  - ", path, _what(old[path]))
		_note(short, path, old[path])
		var node := level.get_node_or_null(path)
		if node:
			node.get_parent().remove_child(node)
			node.free()
	for path: String in new:
		if _is_left(short, path):
			continue
		var one: Dictionary = new[path]
		var node := level.get_node_or_null(path)
		if old.has(path) and old[path].k == one.k:
			if node == null:
				if old[path].p != one.p:
					print("  ? ", path, " is made by code and was changed: ", one.p)
					_note(short, path, one)
				continue
			if _change(node, path, old[path].p, one.p, MapCodec.defaults(one.k)):
				_note(short, path, one)
			continue
		print("  + ", path, _what(one))
		_note(short, path, one)
		node = MapCodec.new_of(one.k)
		node.name = one.n
		MapCodec._fill(node, one.get("p", {}))
		for group: String in one.get("g", []):
			node.add_to_group(group, true)
		(level.get_node(one["in"]) if one.has("in") else level).add_child(node)
		node.owner = level
	_order(level, after)
	if JSON.stringify(before.get("wall", {})) != JSON.stringify(after.get("wall", {})):
		print("  ~ walls and floors: ", after.wall.get("rooms", []))
		if writes:
			var file := "res://art/wall_%s.png" % short
			var wall := level.get_node_or_null("Wall") as Sprite2D
			if wall and wall.texture:
				file = wall.texture.resource_path
			WallPainter.paint(after).save_png(ProjectSettings.globalize_path(file))
			print("    painted ", file)
	if writes:
		var scene := PackedScene.new()
		scene.pack(level)
		print("  written: ", error_string(ResourceSaver.save(scene, Building.place(short))))
	level.free()


func _is_left(short: String, path: String) -> bool:
	return "not:%s/%s" % [short, path] in OS.get_cmdline_user_args()


func _by_path(data: Dictionary) -> Dictionary:
	var all := {}
	for one: Dictionary in data.nodes:
		all[(one["in"] + "/" if one.has("in") else "") + one.n] = one
	return all


func _change(node: Node, path: String, was: Dictionary, now: Dictionary, usual: Dictionary) -> bool:
	var any := false
	for called: String in was.merged(now):
		if JSON.stringify(was.get(called)) == JSON.stringify(now.get(called)):
			continue
		any = true
		print("  ~ %s.%s: %s -> %s" % [path, called, was.get(called), now.get(called)])
		if now.has(called):
			MapCodec.give(node, called, now[called])
		else:
			node.set(called, usual.get(called))
	return any


## Later ones stand in front of earlier ones.
func _order(level: Level, after: Dictionary) -> void:
	var at := 0
	for one: Dictionary in after.nodes:
		var node := level.get_node_or_null(NodePath(one.n)) if not one.has("in") else null
		if node:
			level.move_child(node, at)
			at += 1


func _what(one: Dictionary) -> String:
	return " (%s) %s" % [one.k, one.get("p", {})]


func _note(short: String, path: String, one: Dictionary) -> void:
	if one.k.to_pascal_case() in LINKS:
		_tables.append("%s, %s (%s)" % [short, path, one.k])
