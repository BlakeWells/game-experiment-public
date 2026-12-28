class_name MapDetails
extends VBoxContainer
## What is chosen, and everything about it that can be changed. Every line here is a property of one of its parts, by the name
## that MapCatalogue has for it.

const COLORS := ["ffffff", "fff2d8", "ffc98a", "ff9a4a", "ff5a3c", "c8281e", "ffe25a", "9fe07a", "4ab878", "5ac8c0", "8fd0ff", "4a86d8", "7a5ad8", "d88ac8", "8a8f98", "3a3f48", "14161a", "6b4a30"]

var editor: MapEditor


func _init(whose: MapEditor) -> void:
	editor = whose


func show_things(chosen: Array) -> void:
	MapLook.empty(self)
	var data: Dictionary = editor.here()
	if chosen.is_empty() or data.is_empty():
		return
	if chosen.size() > 1:
		add_child(MapLook.head("%d things" % chosen.size()))
		_add_buttons(chosen)
		add_child(MapLook.button("Join into one thing", func() -> void: editor.join_things(chosen), "From now on they move together."))
		return
	var of: String = chosen[0]
	var parts := MapCatalogue.parts_of(data, of)
	if parts.is_empty():
		return
	var title := MapLook.label(MapLook.plain(MapCatalogue.label_of(data, of)), MapLook.PICKED, true)
	add_child(title)
	_add_buttons(chosen)
	if parts.any(func(node: Dictionary) -> bool: return node.k in ["room_door", "locked_door", "wedged_door"]) and MapLinks.is_hall(GameMap.tables_of(editor.map), editor.place):
		add_child(MapLook.button("Choose what is behind it", func() -> void: editor.ways.ask_door(parts)))
	var walls := parts.filter(func(node: Dictionary) -> bool: return node.k == "weak_wall")
	if walls:
		add_child(MapLook.button("Choose what is behind it", func() -> void: editor.ways.ask_wall(walls[0])))
	for node: Dictionary in parts:
		_add_lines(node, parts)
	if parts.filter(func(node: Dictionary) -> bool: return not node.has("in")).size() > 1:
		add_child(MapLook.button("Take apart", func() -> void: editor.take_apart(of), "Its parts can be moved one by one."))


func _add_buttons(chosen: Array) -> void:
	add_child(MapLook.flow([
		MapLook.button("Copy", func() -> void: editor.double_things(chosen), "Ctrl D. Ctrl C and Ctrl V copy to another place."),
		MapLook.button("Mirror", func() -> void: editor.mirror_things(chosen), "M"),
		MapLook.button("Front", func() -> void: editor.lift_things(chosen, true), "Page up. In front of everything else."),
		MapLook.button("Back", func() -> void: editor.lift_things(chosen, false), "Page down. Behind everything else."),
		MapLook.button("Remove", func() -> void: editor.remove_things(chosen), "Delete"),
	]))
	var data: Dictionary = editor.here()
	var box := MapCatalogue.box_of_all(MapCatalogue.parts_of(data, chosen[0]))
	add_child(MapLook.label("At %d, %d" % [box.position.x, box.end.y], MapLook.DIM))


func _add_lines(node: Dictionary, parts: Array) -> void:
	var called: Array = MapCatalogue.properties_of(node.k)
	if node.k in ["Sprite2D", "ColorRect"] and parts.size() > 1 and node != MapCatalogue.main_of(parts):
		return
	var lines := []
	for property: String in called:
		var line := _line(node, property)
		if line:
			lines.append(line)
	if lines.is_empty():
		return
	add_child(MapLook.gap(2))
	if parts.size() > 1 and not node.k in ["Sprite2D", "ColorRect"]:
		add_child(MapLook.label(MapCatalogue._read().kinds.get(node.k, {label = node.k}).label, MapLook.DIM, true))
	for line: Control in lines:
		add_child(line)


func value_of(node: Dictionary, property: String) -> Variant:
	return MapCodec.to_value(node.p[property]) if node.p.has(property) else MapCodec.defaults(node.k).get(property)


func _line(node: Dictionary, property: String) -> Control:
	var label := MapCatalogue.label_of_property(node.k, property)
	var now: Variant = value_of(node, property)
	var set_to := func(value: Variant) -> void: editor.change(node, property, value)
	match MapCatalogue.way_to_edit(node.k, property):
		"yes":
			return MapLook.switch(label, bool(now), set_to)
		"number":
			return _number(label, float(now), now is int, set_to)
		"size":
			return _number("Size", absf((now as Vector2).x), false, func(value: float) -> void: set_to.call(Vector2(value * signf(now.x), value * signf(now.y))))
		"text":
			return _long_button("%s: %s" % [label, str(now) if str(now) else "nothing"], func() -> void: editor.asks.write(label, str(now), set_to))
		"long":
			return _long_button("%s: %s" % [label, str(now).replace("\n", " ") if str(now) else "nothing"], func() -> void: editor.asks.write(label, str(now), set_to, true))
		"list":
			var all := Array(now)
			return _long_button("%s: %d" % [label, all.size()], func() -> void: editor.asks.write(label, "\n---\n".join(all), func(words: String) -> void:
				set_to.call(PackedStringArray(Array(words.split("\n---\n")).map(func(one: String) -> String: return one.strip_edges()).filter(func(one: String) -> bool: return one != ""))), true, "A line with --- between two of them."))
		"items":
			return _items(node, label, Array(now), set_to)
		"choice":
			var from := MapCatalogue.choices(node.k, property)
			var words := str(now)
			for one: Dictionary in from:
				if str(one.value) == str(now):
					words = one.label
			return _long_button("%s: %s" % [label, words if words else "nothing"], func() -> void: editor.asks.pick(label, from, set_to))
		"color":
			return _color(label, now, set_to)
		"lights":
			return _long_button("%s: %d" % [label, now.size()], func() -> void: _pick_lamps(node, label))
		"place":
			var there := Building.short(str(now))
			if there:
				return MapLook.button("Go there: " + MapLook.plain(MapPlan.name_of(there, editor.map.places.get(there, {}))), func() -> void: editor.open_place(there))
			return MapLook.label("Leads nowhere yet", MapLook.BAD)
	return null


func _long_button(words: String, does: Callable) -> Button:
	var one := MapLook.button(MapLook.plain(words), does, MapLook.plain(words))
	one.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	one.clip_text = true
	return one


func _number(label: String, now: float, whole: bool, set_to: Callable) -> Control:
	var step := 1.0 if whole or absf(now) >= 10.0 else 0.1
	var give := func(value: float) -> void: set_to.call(int(value) if whole else snappedf(value, 0.001))
	var field := LineEdit.new()
	field.text = String.num(now, 3)
	field.custom_minimum_size.x = 38.0
	field.text_submitted.connect(func(words: String) -> void:
		if words.is_valid_float():
			give.call(words.to_float()))
	var box := HBoxContainer.new()
	box.add_child(MapLook.wide(MapLook.label(label, MapLook.INK, true)))
	box.add_child(MapLook.button("-", func() -> void: give.call(now - step)))
	box.add_child(field)
	box.add_child(MapLook.button("+", func() -> void: give.call(now + step)))
	return box


func _items(node: Dictionary, label: String, all: Array, set_to: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_child(MapLook.label("%s:" % label, MapLook.INK, true))
	for i in all.size():
		var id: String = all[i]
		var line := MapLook.button(MapLook.plain(Item.new(id).title() if Item.ALL.has(id.get_slice(":", 0)) else id), func() -> void:
			var fewer := all.duplicate()
			fewer.remove_at(i)
			set_to.call(PackedStringArray(fewer)), "Click to take it out")
		var icon := "res://art/clothes/icon_%s.png" % id.get_slice(":", 0)
		if ResourceLoader.exists(icon):
			line.icon = load(icon)
		box.add_child(line)
	if all.size() < Stash.SPOTS:
		box.add_child(MapLook.button("Put something in", func() -> void:
			var from := MapCatalogue.choices("stash", "holds")
			for one: Dictionary in from:
				var icon := "res://art/clothes/icon_%s.png" % one.value
				if ResourceLoader.exists(icon):
					one.picture = load(icon)
			editor.asks.pick("Put in", from, func(id: String) -> void: set_to.call(PackedStringArray(all + [id])))))
	if node.k == "stash" and node.p.get("on_floor", false):
		box.get_child(0).queue_free()
	return box


func _color(label: String, now: Color, set_to: Callable) -> Control:
	return editor.color_button(label, now, set_to)


func _pick_lamps(node: Dictionary, label: String) -> void:
	var data: Dictionary = editor.here()
	var from := []
	for one: Dictionary in data.nodes:
		if one.k == "pixel_light" and one.p.get("kind", 0) != PixelLight.Kind.DOOR_GAP:
			from.append({label = "%s, at %d" % [MapCatalogue.label_of(data, one.get("of", one.n)), MapCodec.place_of(one).x], value = NodePath("../" + one.n)})
	editor.asks.pick_some(label, from, Array(value_of(node, "lights")).map(func(path: Variant) -> NodePath: return NodePath(str(path))), func(all: Array) -> void: editor.change(node, "lights", all, {tos = all.map(func(path: NodePath) -> String: return str(path))}))
