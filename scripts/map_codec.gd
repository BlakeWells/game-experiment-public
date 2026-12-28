class_name MapCodec
extends RefCounted
## Turns a place into plain data and back, so that a map is one text file that the game and the map maker both read.
## A place is {name, level = {...}, nodes = [...]}. A node is {n = name, k = kind, in = the node it hangs under, p = what
## differs from a new one, g = groups, of = the piece it belongs to in the map maker}. The kind is a script in scripts/,
## or one of the plain kinds of Godot below.

const PLAIN := ["Sprite2D", "ColorRect", "Marker2D", "Node2D"]
const SCRIPTS := "res://scripts/%s.gd"
## Everything else in a map file is refused: it may come from somebody else.
const FROM := ["res://art/", "res://shaders/"]

static var _fresh := {}


static func kind_of(node: Node) -> String:
	var script := node.get_script() as Script
	return script.resource_path.get_file().get_basename() if script else node.get_class()


static func is_kind(kind: String) -> bool:
	return kind in PLAIN or kind.is_valid_identifier() and ResourceLoader.exists(SCRIPTS % kind)


static func new_of(kind: String) -> Node:
	match kind:
		"Sprite2D": return Sprite2D.new()
		"ColorRect": return ColorRect.new()
		"Marker2D": return Marker2D.new()
		"Node2D": return Node2D.new()
	if not is_kind(kind):
		return null
	var script := load(SCRIPTS % kind) as GDScript
	if script == null or not script.can_instantiate() or not ClassDB.is_parent_class(script.get_instance_base_type(), "CanvasItem"):
		return null
	return script.new()


## What a new one of a kind has, by property. Only what a scene would keep.
static func defaults(kind: String) -> Dictionary:
	if not _fresh.has(kind):
		var node := new_of(kind)
		var all := {}
		if node:
			for one: Dictionary in node.get_property_list():
				if one.usage & PROPERTY_USAGE_STORAGE and not one.name in ["script", "transform", "global_position"]:
					all[one.name] = node.get(one.name)
			node.free()
		_fresh[kind] = all
	return _fresh[kind]


# --- a place into data ---

static func take(level: Level) -> Dictionary:
	var out := {name = str(level.name), level = _differs(level, "level"), nodes = []}
	_take_below(level, level, out.nodes)
	return out


static func _take_below(root: Node, node: Node, to: Array) -> void:
	for child in node.get_children():
		if child.owner != root:
			continue
		var kind := kind_of(child)
		var one := {n = str(child.name), k = kind, p = _differs(child, kind)}
		if node != root:
			one["in"] = str(root.get_path_to(node))
		var groups := child.get_groups().filter(func(group: StringName) -> bool: return not str(group).begins_with("_")).map(func(group: StringName) -> String: return str(group))
		if groups:
			one.g = groups
		to.append(one)
		_take_below(root, child, to)


static func _differs(node: Node, kind: String) -> Dictionary:
	var out := {}
	var usual := defaults(kind)
	for called: String in usual:
		var now: Variant = node.get(called)
		if typeof(now) == typeof(usual[called]) and now == usual[called]:
			continue
		var kept: Variant = to_plain(now)
		if kept != null:
			out[called] = kept
	return out


static func to_plain(value: Variant) -> Variant:
	match typeof(value):
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING: return value
		TYPE_STRING_NAME: return str(value)
		TYPE_VECTOR2, TYPE_VECTOR2I: return {"xy": [value.x, value.y]}
		TYPE_RECT2: return {"box": [value.position.x, value.position.y, value.size.x, value.size.y]}
		TYPE_COLOR: return {"rgba": [value.r, value.g, value.b, value.a].map(func(part: float) -> float: return snappedf(part, 0.0001))}
		TYPE_NODE_PATH: return {"to": str(value)}
		TYPE_PACKED_STRING_ARRAY: return {"list": Array(value)}
		TYPE_PACKED_VECTOR2_ARRAY: return {"points": Array(value).map(func(at: Vector2) -> Array: return [at.x, at.y])}
		TYPE_ARRAY:
			if value.all(func(one: Variant) -> bool: return one is NodePath) and (value as Array).get_typed_builtin() == TYPE_NODE_PATH:
				return {"tos": value.map(func(one: NodePath) -> String: return str(one))}
			return {"list": value.map(func(one: Variant) -> Variant: return str(one) if one is StringName else one)}
		TYPE_OBJECT:
			if value is Texture2D and value.resource_path:
				return {"art": value.resource_path}
			if value is ShaderMaterial and value.shader:
				var with := {}
				for one: Dictionary in value.shader.get_shader_uniform_list():
					var set_to: Variant = value.get_shader_parameter(one.name)
					if set_to != null:
						with[one.name] = to_plain(set_to)
				return {"shader": value.shader.resource_path, "with": with}
	return null


# --- data into a place ---

static func build(data: Dictionary, painted: Texture2D = null) -> Level:
	var level := Level.new()
	level.name = data.get("name", "Place")
	level.visibility_layer = 15
	_fill(level, data.get("level", {}))
	for one: Dictionary in data.get("nodes", []):
		var node := new_of(one.k)
		if node == null:
			push_warning("The map has something this version does not know: %s" % one.k)
			continue
		node.name = one.n
		_fill(node, one.get("p", {}))
		for group: String in one.get("g", []):
			node.add_to_group(group, true)
		var under: Node = level.get_node_or_null(one["in"]) if one.has("in") else level
		if under == null:
			node.free()
			continue
		under.add_child(node)
		node.owner = level
		if painted and one.n == "Wall" and node is Sprite2D:
			node.texture = painted
	return level


static func _fill(node: Node, with: Dictionary) -> void:
	for called: String in with:
		give(node, called, with[called])


static func give(node: Object, called: String, kept: Variant) -> void:
	var value: Variant = to_value(kept)
	var now: Variant = node.get(called)
	if now is Array:
		now.clear()
		for one: Variant in value:
			now.append(one)
		node.set(called, now)
	elif now is PackedStringArray:
		node.set(called, PackedStringArray(Array(value).map(func(one: Variant) -> String: return str(one))))
	else:
		node.set(called, value)


static func to_value(kept: Variant) -> Variant:
	if not kept is Dictionary:
		return kept
	if kept.has("xy"):
		return Vector2(kept.xy[0], kept.xy[1])
	if kept.has("box"):
		return Rect2(kept.box[0], kept.box[1], kept.box[2], kept.box[3])
	if kept.has("rgba"):
		return Color(kept.rgba[0], kept.rgba[1], kept.rgba[2], kept.rgba[3])
	if kept.has("to"):
		return NodePath(kept.to)
	if kept.has("tos"):
		return kept.tos.map(func(one: String) -> NodePath: return NodePath(one))
	if kept.has("list"):
		return kept.list
	if kept.has("points"):
		return PackedVector2Array(kept.points.map(func(at: Array) -> Vector2: return Vector2(at[0], at[1])))
	if kept.has("art"):
		return picture(kept.art)
	if kept.has("shader"):
		var look := ShaderMaterial.new()
		look.shader = load(kept.shader) if _is_ours(kept.shader) else null
		for called: String in kept.get("with", {}):
			look.set_shader_parameter(called, to_value(kept.with[called]))
		return look
	return null


static func _is_ours(path: String) -> bool:
	return FROM.any(func(folder: String) -> bool: return path.begins_with(folder)) and not ".." in path and ResourceLoader.exists(path)


## A picture of the game, or one of the map's own ("own:<name>").
static func picture(path: String) -> Texture2D:
	if path.begins_with("own:"):
		return GameMap.own_picture(path.trim_prefix("own:"))
	return load(path) as Texture2D if _is_ours(path) else null


# --- reading data without building it ---

static func place_of(node: Dictionary) -> Vector2:
	var p: Dictionary = node.get("p", {})
	if p.has("position"):
		return Vector2(p.position.xy[0], p.position.xy[1])
	return Vector2(p.get("offset_left", 0.0), p.get("offset_top", 0.0))


## The short name of the place that a door leads to, or "".
static func leads(node: Dictionary) -> String:
	return Building.short(node.get("p", {}).get("leads_to", ""))


static func called(data: Dictionary, name: String) -> Dictionary:
	for node: Dictionary in data.nodes:
		if node.n == name and not node.has("in"):
			return node
	return {}


static func of_kind(data: Dictionary, kind: String) -> Array:
	return data.nodes.filter(func(node: Dictionary) -> bool: return node.k == kind)
