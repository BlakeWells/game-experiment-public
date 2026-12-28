class_name MapSettings
extends VBoxContainer
## What is true for a whole place, or for the whole map.

var editor: MapEditor


func _init(whose: MapEditor) -> void:
	editor = whose


func _line(label: String, now: String, does: Callable) -> void:
	var one := MapLook.button(MapLook.plain("%s: %s" % [label, now if now else "nothing"]), does)
	one.clip_text = true
	one.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(one)


func _steps(label: String, now: float, by: float, from: float, to: float, does: Callable) -> void:
	add_child(MapLook.row([
		MapLook.wide(MapLook.label(label, MapLook.INK, true)),
		MapLook.button("-", func() -> void: does.call(snappedf(clampf(now - by, from, to), 0.001))),
		MapLook.label(str(int(now)) if by >= 1.0 else String.num(now, 2)),
		MapLook.button("+", func() -> void: does.call(snappedf(clampf(now + by, from, to), 0.001))),
	]))


func show_place(short: String) -> void:
	MapLook.empty(self)
	var data := editor.here()
	var usual := MapCodec.defaults("level")
	var get_it := func(called: String) -> Variant: return data.level.get(called, usual[called])
	var give := func(value: Variant, called: String) -> void: editor.change_place(func(about: Dictionary) -> void: about.level[called] = value)
	add_child(MapLook.head(MapPlan.name_of(short, data)))
	_line("Name beside the watch", get_it.call("place_name"), func() -> void: editor.asks.write("Name beside the watch", get_it.call("place_name"), give.bind("place_name")))
	var tables := GameMap.tables_of(editor.map)
	if tables.rooms.has(short):
		var room: Array = tables.rooms[short]
		_line("Number on its door", room[0], func() -> void: editor.asks.write("Number on its door", room[0], editor.number_flat.bind(short)))
		_steps("Kicks its front door takes, 0 is broken already", room[4], 1.0, 0.0, 30.0, func(value: float) -> void: editor.change_map(func(map: Dictionary) -> void: map.get_or_add("blows", {})[short] = int(value)))
		var below: String = tables.below.get(short, "")
		if data.nodes.any(func(node: Dictionary) -> bool: return node.k == "balcony_door"):
			_line("A rope from the balcony goes down to", MapPlan.name_of(below, editor.map.places.get(below, {})) if below else "", func() -> void:
				var flats: Array = tables.rooms.keys().filter(func(one: String) -> bool: return one != short and MapBuilder.number_of(tables.rooms[one][1]) == MapBuilder.number_of(room[1]) - 1)
				editor.asks.pick("Balcony below", flats.map(func(one: String) -> Dictionary: return {label = MapPlan.name_of(one, editor.map.places.get(one, {})), value = one}), func(one: String) -> void:
					editor.change_map(func(map: Dictionary) -> void: map.get_or_add("below", {})[short] = one), "It needs a balcony too."))
		add_child(MapLook.switch("Has its own battery", short in tables.own_power, func(on: bool) -> void:
			editor.change_map(func(map: Dictionary) -> void:
				var all: Array = map.get_or_add("own_power", tables.own_power.duplicate())
				all.erase(short)
				if on:
					all.append(short))))
	add_child(MapLook.gap())
	_steps("Light that is left in the dark", get_it.call("gloom"), 0.02, 0.0, 1.0, give.bind("gloom"))
	_steps("Smoke in the air", get_it.call("haze"), 0.2, 0.0, 2.0, give.bind("haze"))
	_steps("Shine of the floor", get_it.call("reflection"), 0.1, 0.0, 1.0, give.bind("reflection"))
	_steps("Bad air, 1 needs a mask", data.get("air", 0.0), 0.25, 0.0, 1.0, func(value: float) -> void: editor.change_place(func(about: Dictionary) -> void: about.air = value))
	add_child(MapLook.gap())
	_steps("One can walk from", get_it.call("walk_from"), 10.0, -4000.0, 6000.0, give.bind("walk_from"))
	_steps("and to", get_it.call("walk_to"), 10.0, -4000.0, 6000.0, give.bind("walk_to"))
	add_child(MapLook.gap())
	if editor.map.get("base", "") == "original" and ResourceLoader.exists(Building.place(short)):
		add_child(MapLook.button("Back to how the game has it", func() -> void: editor.asks.confirm("Undo everything in here?", "This place will be as in the game again. The rest of the map stays.", "Undo it all", func() -> void: editor.reset_place(short))))


func show_map() -> void:
	MapLook.empty(self)
	var map := editor.map
	var own: bool = map.get("base", "") != "original"
	add_child(MapLook.head(MapLook.plain(map.name)))
	add_child(MapLook.label("The building of the game, changed" if not own else "A building of its own", MapLook.DIM, true))
	add_child(MapLook.gap())
	add_child(MapLook.label("Click a hall or a flat. Click it again to go in.", MapLook.DIM, true))
	add_child(MapLook.flow([
		MapLook.button("Add a floor", editor.ask_floor),
		MapLook.button("Rename", func() -> void: editor.asks.write("Name of the map", map.name, func(words: String) -> void: editor.change_map(func(one: Dictionary) -> void: one.name = words if words.strip_edges() else one.name))),
	]))
	add_child(MapLook.gap())
	add_child(MapLook.head("In the game"))
	_rule("father", "The Father walks here")
	_rule("converts", "He makes others")
	if not own:
		_rule("soldiers", "The soldiers can come")
		_rule("homes_move", "Homes of others move each game")
	_rule("shuffle", "Some things change each game")
	add_child(MapLook.switch("Every career has its own home", _rule_of("home") == "career", func(on: bool) -> void: _set_rule("home", "career" if on else "map"), "Off: everybody starts in the home that is on this map."))
	_steps("Begins on day", _rule_of("day"), 1.0, 1.0, 28.0, func(value: float) -> void: _set_rule("day", int(value)))
	_steps("at the hour", _rule_of("hour"), 1.0, 0.0, 23.0, func(value: float) -> void: _set_rule("hour", value))


func _rule_of(called: String) -> Variant:
	return editor.map.get("rules", {}).get(called, GameMap.RULES[called])


func _set_rule(called: String, value: Variant) -> void:
	editor.change_map(func(map: Dictionary) -> void: map.get_or_add("rules", {})[called] = value)


func _rule(called: String, label: String) -> void:
	add_child(MapLook.switch(label, bool(_rule_of(called)), func(on: bool) -> void: _set_rule(called, on)))


## Something on the plan is chosen: what one can do with it.
func show_part(short: String) -> void:
	if short == "":
		show_map()
		return
	MapLook.empty(self)
	var map := editor.map
	var tables := GameMap.tables_of(map)
	if short.begins_with("floor "):
		var number := short.get_slice(" ", 1).to_int()
		add_child(MapLook.head("Floor %d" % number))
		add_child(MapLook.switch("Has electricity", bool(tables.live.get(number, false)), func(on: bool) -> void:
			editor.change_map(func(one: Dictionary) -> void: one.get_or_add("live", {})[str(number)] = on)))
		var sides := MapBuilder.SIDES.filter(func(side: String) -> bool: return not MapBuilder.hall_name(number, side) in tables.halls[number])
		if sides:
			add_child(MapLook.button("Add a hall", func() -> void: editor.asks.pick("Which side?", sides.map(func(side: String) -> Dictionary: return {label = side.capitalize(), value = side}), editor.add_hall.bind(number))))
		if not GameMap.is_in(map, "stairs_%d" % number):
			add_child(MapLook.button("Add stairs", func() -> void: editor.do(func() -> void: MapBuilder.add_stairs(map, number))))
		if not tables.shaft_at.has(number):
			add_child(MapLook.button("Add an elevator", func() -> void: editor.do(func() -> void: MapBuilder.add_lift(map, tables.halls[number][0]))))
		if number != MapBuilder.HOME_FLOOR:
			add_child(MapLook.gap())
			add_child(MapLook.button("Remove this floor", func() -> void: editor.asks.confirm("Remove floor %d?" % number, "All of its halls and flats go too. Undo brings them back.", "Remove it", func() -> void: editor.do(func() -> void: MapBuilder.remove_floor(map, number)))))
		return
	var data: Dictionary = map.places.get(short, {})
	add_child(MapLook.head(MapPlan.name_of(short, data)))
	if not GameMap.is_in(map, short):
		add_child(MapLook.label("Another flat stands behind this door in every game. Change the homes of the careers below instead.", MapLook.DIM, true))
		return
	if map.get("base", "") == "original":
		add_child(MapLook.label("Changed on this map" if map.places.has(short) else "As in the game", MapLook.GOOD if map.places.has(short) else MapLook.DIM))
	add_child(MapLook.button("Go in and change it", editor.open_place.bind(short)))
	add_child(MapLook.button("Play from here", editor.try_out.bind(short, NAN)))
	add_child(MapLook.gap())
	if MapLinks.is_hall(tables, short):
		add_child(MapLook.button("Add a flat", editor.ask_flat.bind(short)))
		if not tables.vents.has(short):
			add_child(MapLook.button("Add a vent near the floor", func() -> void: editor.do(func() -> void: MapBuilder.add_hall_vent(map, short))))
		if short != GameMap.HALL and tables.halls[MapBuilder.number_of(short)].size() > 1:
			add_child(MapLook.button("Remove this hall", func() -> void: editor.asks.confirm("Remove this hall?", "Its flats go too. Undo brings them back.", "Remove it", func() -> void: editor.do(func() -> void: MapBuilder.remove_hall(map, short)))))
	elif short != "office_apartment" and not short.begins_with("flat_"):
		add_child(MapLook.button("Remove it", func() -> void: editor.asks.confirm("Remove %s?" % MapPlan.name_of(short, data), "Undo brings it back.", "Remove it", func() -> void: editor.do(func() -> void:
			MapBuilder.remove_place(map, short)
			MapBuilder.join_stairs(map)))))
	if map.get("base", "") == "original" and map.places.has(short) and ResourceLoader.exists(Building.place(short)):
		add_child(MapLook.button("Back to how the game has it", func() -> void: editor.asks.confirm("Undo everything in there?", "This place will be as in the game again.", "Undo it all", func() -> void: editor.reset_place(short))))
