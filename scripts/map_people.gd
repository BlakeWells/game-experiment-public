class_name MapPeople
extends HBoxContainer
## The page of the map maker for everybody who lives in the building: groups, who is whose enemy, and the people one by
## one, and those whom the game itself brings (see Cast). The list is at the left, whatever is chosen at the right. All of it is kept in the map under "factions" and "people",
## in the same words as maps/factions.json. Whoever is not in Cast was put there by hand.

const LIST_WIDE := 170.0
## How one group stands to another, as it is shown, and the number behind it.
const STANDS := [["Enemies", -1.0], ["Wary", -0.3], ["Do not care", 0.0], ["Friends", 0.6]]
const DOES := {
	"holds": ["Stays at home", "Guards it, and only goes out for food or when something is wrong"], "roams": ["Walks about", "Through the halls near home, and back"],
	"loots": ["Searches flats", "One after the other, wherever a door is open"], "hunts": ["Hunts enemies", "Goes where they were seen or heard, breaks doors, takes their homes"],
}
const NATURE := {"brave": "Courage", "aim": "Aim", "careful": "Quiet and careful", "curious": "Curious"}
const BODIES := ["man", "woman", "old"]
## Groups that the game needs. They can be changed, not removed.
const FIXED := ["military", "mimics", "survivors"]

var editor: MapEditor
## "group", "person" or "cast", and which one.
var chosen: Array = []
var _list := VBoxContainer.new()
var _page := VBoxContainer.new()


func _init(whose: MapEditor) -> void:
	editor = whose
	var left := PanelContainer.new()
	left.custom_minimum_size.x = LIST_WIDE
	left.add_child(MapLook.scroll(_list))
	add_child(left)
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(MapLook.scroll(_page))
	add_child(right)


# --- what the map says ------------------------------------------------------------------------------------------------------

func groups() -> Dictionary:
	return Factions.read(editor.map).factions


func people() -> Array:
	return editor.map.get("people", [])


## Everything that changes goes through here, so that Undo has it.
func change(what: Callable) -> void:
	editor.change_map(func(map: Dictionary) -> void:
		map.factions = map.get("factions", {}).duplicate(true)
		map.people = map.get("people", []).duplicate(true)
		what.call(map))


func set_group(id: String, called: String, value: Variant) -> void:
	change(func(map: Dictionary) -> void: map.factions.get_or_add(id, {})[called] = value)


func set_person(id: String, called: String, value: Variant) -> void:
	change(func(map: Dictionary) -> void:
		for one: Dictionary in map.people:
			if one.id == id:
				one[called] = value)


## Two groups stand to each other like that, from both sides.
func set_feeling(one: String, other: String, much: float) -> void:
	change(func(map: Dictionary) -> void:
		for pair: Array in [[one, other], [other, one]]:
			map.factions.get_or_add(pair[0], {}).get_or_add("feels", {})[pair[1]] = much)


func feeling(one: String, other: String) -> int:
	var feels: Dictionary = groups()[one].get("feels", {})
	var much: float = feels.get(other, feels.get(Faction.OTHERS, 0.0))
	return 0 if much <= Faction.HOSTILE else (1 if much < -0.05 else (3 if much >= Faction.FRIENDLY else 2))


func new_name(words: String, taken: Array) -> String:
	var id := words.strip_edges().to_snake_case().validate_filename().replace(" ", "_")
	id = id if id else "new"
	var full := id
	var number := 2
	while full in taken:
		full = "%s_%d" % [id, number]
		number += 1
	return full


func add_group(words: String) -> void:
	if words.strip_edges() == "":
		return
	var id := new_name(words, groups().keys())
	chosen = ["group", id]
	change(func(map: Dictionary) -> void: map.factions[id] = {name = words.strip_edges(), wants = "", feels = {"mimics": -1.0}})


## Its people go with it.
func remove_group(id: String) -> void:
	chosen = []
	change(func(map: Dictionary) -> void:
		map.factions.erase(id)
		for other: String in map.factions:
			map.factions[other].get("feels", {}).erase(id)
		map.people = map.people.filter(func(one: Dictionary) -> bool: return one.get("faction", "") != id))


func add_person(words: String, group: String) -> void:
	if words.strip_edges() == "":
		return
	var id := new_name(words, people().map(func(one: Dictionary) -> String: return one.id))
	chosen = ["person", id]
	change(func(map: Dictionary) -> void: map.people.append({id = id, name = words.strip_edges(), faction = group}))


func double_person(id: String) -> void:
	var one: Dictionary = person(id).duplicate(true)
	one.id = new_name(one.name, people().map(func(other: Dictionary) -> String: return other.id))
	chosen = ["person", one.id]
	change(func(map: Dictionary) -> void: map.people.append(one))


func remove_person(id: String) -> void:
	chosen = []
	change(func(map: Dictionary) -> void: map.people = map.people.filter(func(one: Dictionary) -> bool: return one.id != id))


## One value of somebody the game brings. The original is not kept, so that the map follows when the game changes it.
func set_cast(who: String, key: String, value: Variant) -> void:
	editor.change_map(func(map: Dictionary) -> void:
		map.cast = map.get("cast", {}).duplicate(true)
		var one: Dictionary = map.cast.get_or_add(who, {})
		one[key] = value
		if _is_same(value, Cast.first(who, key)):
			one.erase(key)
		if one.is_empty():
			map.cast.erase(who))


static func _is_same(one: Variant, other: Variant) -> bool:
	if other is float or other is int:
		return is_equal_approx(one, other)
	return one == other


func set_back(who: String) -> void:
	editor.change_map(func(map: Dictionary) -> void:
		map.cast = map.get("cast", {}).duplicate(true)
		map.cast.erase(who))


func changed_of(who: String) -> Dictionary:
	return editor.map.get("cast", {}).get(who, {})


func person(id: String) -> Dictionary:
	for one: Dictionary in people():
		if one.id == id:
			return one
	return {}


# --- the list ---------------------------------------------------------------------------------------------------------------

func fill() -> void:
	MapLook.empty(_list)
	var all := groups()
	_list.add_child(MapLook.head("Groups"))
	for id: String in all:
		_list.add_child(_choice(all[id].get("short", all[id].get("name", id)), ["group", id]))
	_list.add_child(MapLook.button("Add a group", func() -> void: editor.asks.write("What are they called?", "", add_group)))
	_list.add_child(MapLook.gap())
	_list.add_child(MapLook.head("People"))
	for id: String in all:
		var theirs := people().filter(func(one: Dictionary) -> bool: return one.get("faction", "") == id)
		if theirs or id in Cast.WHO.values():
			_list.add_child(MapLook.label(MapLook.plain(all[id].get("short", all[id].get("name", id))), MapLook.DIM))
		for who: String in Cast.WHO:
			if Cast.WHO[who] == id:
				_list.add_child(_choice("  " + Cast.called(who) + (" *" if changed_of(who) else ""), ["cast", who]))
		for one: Dictionary in theirs:
			_list.add_child(_choice("  " + one.name, ["person", one.id]))
	_list.add_child(MapLook.button("Add somebody", _ask_person))
	MapLook.empty(_page)
	if chosen and chosen[0] == "group" and all.has(chosen[1]):
		_show_group(chosen[1], all)
	elif chosen and chosen[0] == "person" and person(chosen[1]):
		_show_person(person(chosen[1]), all)
	elif chosen and chosen[0] == "cast":
		_show_cast(chosen[1])
	else:
		_page.add_child(MapLook.head("Who lives here"))
		_page.add_child(MapLook.label("Add a group, say who its enemies are, and give it people. In the game they see, hear and remember for themselves, look for food, talk, hide, fight, and can lose their home. They go on with that where nobody sees them.\n\nThose who are in the game already can be changed as well: the three of the helicopter, the Father and its converts. A star says that somebody is not as in the original.", MapLook.INK, true))


func _choice(words: String, what: Array) -> Button:
	var one := MapLook.switch(MapLook.plain(words), chosen == what, func(_on: bool) -> void:
		chosen = what
		fill.call_deferred())
	one.clip_text = true
	one.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return one


func _ask_person() -> void:
	var all := groups()
	var from := all.keys().filter(func(id: String) -> bool: return id != "mimics").map(func(id: String) -> Dictionary: return {label = all[id].get("name", id), value = id})
	editor.asks.pick("Which group?", from, func(id: String) -> void:
		editor.asks.write("What is their name?", "", add_person.bind(id)), "Add a group first when it is not here.")


# --- one group -------------------------------------------------------------------------------------------------------------

func _line(label: String, now: String, does: Callable, tip := "") -> void:
	var one := MapLook.button(MapLook.plain("%s: %s" % [label, now if now else "nothing"]), does, tip)
	one.clip_text = true
	one.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_page.add_child(one)


func _show_group(id: String, all: Dictionary) -> void:
	var one: Dictionary = all[id]
	_page.add_child(MapLook.head(MapLook.plain(one.get("name", id))))
	_line("Name", one.get("name", id), func() -> void: editor.asks.write("Name", one.get("name", id), func(words: String) -> void: set_group(id, "name", words if words.strip_edges() else id)))
	_line("What they want", one.get("wants", ""), func() -> void: editor.asks.write("What they want", one.get("wants", ""), func(words: String) -> void: set_group(id, "wants", words), true))
	_line("Their story", one.get("lore", ""), func() -> void: editor.asks.write("Their story", one.get("lore", ""), func(words: String) -> void: set_group(id, "lore", words), true))
	_page.add_child(MapLook.gap())
	_page.add_child(MapLook.head("How they stand to others"))
	for other: String in all:
		if other == id:
			continue
		var now := feeling(id, other)
		var buttons: Array = [_wide_label("Me and other survivors" if other == "survivors" else all[other].get("short", all[other].get("name", other)))]
		for i in STANDS.size():
			buttons.append(MapLook.switch(STANDS[i][0], now == i, func(_on: bool) -> void: set_feeling(id, other, STANDS[i][1])))
		_page.add_child(MapLook.row(buttons))
	_page.add_child(MapLook.label("Counts for both sides. In the game it changes: every wound and every death makes it worse.", MapLook.DIM, true))
	_page.add_child(MapLook.gap())
	if id != "mimics":
		_knows(one.get("knows", []), func(what: Array) -> void: set_group(id, "knows", what))
		_line("Where they live when they have no home of their own", ", ".join(one.get("holds", []).map(_name_of)), func() -> void: editor.asks.pick_some("Homes of this group", _homes(), one.get("holds", []), func(what: Array) -> void: set_group(id, "holds", what)))
		_page.add_child(MapLook.button("Add somebody to this group", func() -> void: editor.asks.write("What is their name?", "", add_person.bind(id))))
	if not id in FIXED:
		_page.add_child(MapLook.gap())
		_page.add_child(MapLook.button("Remove this group", func() -> void: editor.asks.confirm("Remove this group?", "Its people go too. Undo brings them back.", "Remove it", remove_group.bind(id))))


func _wide_label(words: String) -> Control:
	var one := MapLook.label(MapLook.plain(words))
	one.clip_text = true
	one.custom_minimum_size.x = 60.0
	return MapLook.wide(one)


func _knows(now: Array, then: Callable) -> void:
	_line("They know from the start", ", ".join(now.map(func(what: String) -> String: return Mind.LESSONS.get(what, what).trim_suffix(".").to_lower())), func() -> void:
		editor.asks.pick_some("What they know about the monster", Mind.LESSONS.keys().map(func(what: String) -> Dictionary: return {label = Mind.LESSONS[what], value = what}), now, then, "Everything else they have to find out."))


func _homes() -> Array:
	var rooms: Dictionary = GameMap.tables_of(editor.map).rooms
	return rooms.keys().filter(func(room: String) -> bool: return room != Flats.HOME and GameMap.is_in(editor.map, room)).map(func(room: String) -> Dictionary: return {label = _name_of(room), value = room})


func _name_of(room: String) -> String:
	return MapPlan.name_of(room, editor.map.get("places", {}).get(room, {}))


# --- somebody whom the game brings ----------------------------------------------------------------------------------------

func _show_cast(who: String) -> void:
	var changed := changed_of(who)
	var beside := VBoxContainer.new()
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	beside.add_child(MapLook.head(MapLook.plain(Cast.called(who))))
	for words: String in _told_of(who):
		beside.add_child(MapLook.label(MapLook.plain(words), MapLook.INK, true))
	if changed:
		beside.add_child(MapLook.button("Everything back to the original", func() -> void: editor.asks.confirm("Everything back to the original?", "%d values were changed. Undo brings them back." % changed.size(), "Back to the original", set_back.bind(who))))
	else:
		beside.add_child(MapLook.label("Everything is as in the original.", MapLook.DIM, true))
	var picture := _picture_of(who)
	if picture:
		var frame := TextureRect.new()
		frame.texture = picture
		frame.stretch_mode = TextureRect.STRETCH_KEEP
		_page.add_child(MapLook.row([frame, beside]))
	else:
		_page.add_child(beside)
	for part: Array in Cast.about(who):
		_page.add_child(MapLook.gap())
		_page.add_child(MapLook.head(part[0]))
		for one: Dictionary in part[1]:
			_page.add_child(_value(who, one, changed.get(one.key, one.first), changed.has(one.key)))


func _told_of(who: String) -> Array:
	if who == "father":
		return ["It lives on floor 23, may move to 22 or 25 every week, and hunts by sound, by smell, and by light. It gets stronger with every day and with everybody it eats."]
	if who == "civilian":
		return ["Some of the residents live through the first week. Who they are is drawn for each game: they look for food and water, are loud, board up their doors, move, beg or rob, and mostly die. Nobody comes along with me.", "Those who shall always be there are added one by one with Add somebody."] + (["A map of its own like this one has only the people that are added to it."] if editor.map.get("base", "") != "original" else [])
	if who == "convert":
		return ["People it has turned. Which ones differs from game to game, so this is for all of them."]
	var one := Cast.roster(who)
	return [one.role + ".", one.how] + (["On a building of its own like this one no helicopter comes."] if editor.map.get("base", "") != "original" else [])


## One line: what it is, less, the value, more, and the original when it is not that any more.
func _value(who: String, one: Dictionary, now: Variant, is_changed: bool) -> Control:
	var give := func(value: Variant) -> void: set_cast(who, one.key, value)
	var all: Array = []
	match one.kind:
		"switch":
			all = [_wide_label(one.words), MapLook.switch("Yes" if now else "No", now, give)]
		"lines":
			all = [_long(one, now, func() -> void: editor.asks.write(one.words, "\n".join(now), func(words: String) -> void:
				var lines := Array(words.split("\n", false)).filter(func(line: String) -> bool: return line.strip_edges() != "")
				give.call(lines if lines else one.first), true, one.tip))]
		"knows":
			all = [_long(one, now, func() -> void: editor.asks.pick_some(one.words, Mind.LESSONS.keys().map(func(what: String) -> Dictionary: return {label = Mind.LESSONS[what], value = what}), now, give, one.tip))]
		"learned":
			all = [_long(one, now, func() -> void: editor.asks.pick_some(one.words, Mimic.ABILITIES.keys().map(func(what: String) -> Dictionary: return {label = Mimic.ABILITIES[what], value = what}), now, give, one.tip))]
		_:
			var step := func(way: float) -> void: give.call(clampf(snappedf(now + way * one.by, 0.001), one.from, one.to))
			var shown := MapLook.label(Cast.words(one, now), MapLook.INK)
			shown.custom_minimum_size.x = 44.0
			shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			all = [_wide_label(one.words), MapLook.button("-", step.bind(-1.0)), shown, MapLook.button("+", step.bind(1.0))]
	var back := MapLook.button("Original: " + ("other words" if one.kind == "lines" else Cast.words(one, one.first) if one.first is not Array or one.first else "nothing"), func() -> void: give.call(one.first), "Back to that")
	back.custom_minimum_size.x = 104.0
	back.clip_text = true
	if not is_changed: # it keeps its room, so that nothing jumps
		back.modulate.a = 0.0
		back.disabled = true
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := MapLook.row(all + [back])
	line.tooltip_text = one.tip
	return line


func _long(one: Dictionary, now: Array, does: Callable) -> Button:
	var words := Cast.words(one, now)
	var button := MapLook.button(MapLook.plain("%s: %s" % [one.words, words if words else "nothing"]), does, one.tip)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


## From the side, as they stand.
func _picture_of(who: String) -> Texture2D:
	var part := AtlasTexture.new()
	if who in ["pilot", "james", "conner"]:
		part.atlas = load("res://art/soldier_%s.png" % who)
		part.region = Rect2(Vector2.ZERO, Soldier.PICTURE)
	elif who == "father":
		part.atlas = load("res://art/mimic.png")
		var cell := part.atlas.get_size() / Vector2(Mimic.COLUMNS, Mimic.ROWS)
		var at: int = Mimic.CLIPS.walk[0]
		part.region = Rect2(Vector2(at % Mimic.COLUMNS, at / Mimic.COLUMNS) * cell, cell)
	else:
		return null
	return part


# --- one person -------------------------------------------------------------------------------------------------------------

func _show_person(kept: Dictionary, all: Dictionary) -> void:
	var one := Folk.DATA.merged(kept, true)
	var id: String = one.id
	var give := func(value: Variant, called: String) -> void: set_person(id, called, value)
	var picture := TextureRect.new()
	picture.texture = _picture(one)
	picture.stretch_mode = TextureRect.STRETCH_KEEP
	var beside := VBoxContainer.new()
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(MapLook.row([picture, beside]))
	var page := _page
	_page = beside # the first lines stand beside the picture
	_page.add_child(MapLook.head(MapLook.plain(one.name)))
	_line("Name", one.name, func() -> void: editor.asks.write("Name", one.name, func(words: String) -> void: give.call(words if words.strip_edges() else one.name, "name")))
	_line("Group", all.get(one.faction, {}).get("name", "none"), func() -> void: editor.asks.pick("Which group?", all.keys().filter(func(group: String) -> bool: return group != "mimics").map(func(group: String) -> Dictionary: return {label = all[group].get("name", group), value = group}), give.bind("faction")))
	_line("Clothes", Careers.ALL.get(one.career, {}).get("name", one.career), func() -> void: editor.asks.pick("Dressed like", Careers.ORDER.map(func(career: String) -> Dictionary: return {label = Careers.ALL[career].name, value = career, picture = Wardrobe.photo(career, one.woman, {})}), give.bind("career")))
	_line("Body", Wardrobe.BUILDS.get(one.body, "Woman" if one.woman else "Man"), func() -> void: editor.asks.pick("Which body?", BODIES.map(func(body: String) -> Dictionary: return {label = Wardrobe.BUILDS.get(body, body.capitalize()), value = body, picture = _face(one, body)}), _give_body.bind(id)))
	_page.add_child(MapLook.row([MapLook.switch("Vest", one.vest, give.bind("vest"), "Bullets do less"), MapLook.switch("Flashlight", one.light, give.bind("light")), MapLook.switch("Medic", one.medic, give.bind("medic"), "Heals others up to %d percent. The rest takes sleep" % roundi(Needs.HEALS_AWAKE * 100.0))]))
	_page = page
	_page.add_child(MapLook.gap())
	_page.add_child(MapLook.head("What they do"))
	for what: String in DOES:
		_page.add_child(MapLook.switch(DOES[what][0], one.does == what, func(_on: bool) -> void: give.call(what, "does"), DOES[what][1]))
	_page.add_child(MapLook.label("Or they look after themselves: they search drawers, drink, call out, beg, trade and more.", MapLook.DIM, true))
	for what: String in Living.WAYS:
		_page.add_child(MapLook.switch(Living.WAYS[what].name, one.does == what, func(_on: bool) -> void: give.call(what, "does"), Living.WAYS[what].note))
	_page.add_child(MapLook.gap())
	_line("Home", _name_of(one.home) if one.home else "looks for one", func() -> void: editor.asks.pick("Where do they live?", [{label = "They look for one themselves", value = ""}] + _homes(), give.bind("home"), "They have the key. Several can live in one flat."))
	_line("Goes about with", ", ".join(_company(one)) if _company(one) else "nobody", func() -> void: editor.asks.pick("Who with?", [{label = "Alone", value = ""}] + people().filter(func(other: Dictionary) -> bool: return other.id != id and other.get("faction", "") == one.faction).map(func(other: Dictionary) -> Dictionary: return {label = other.name, value = other.id}), join.bind(id)))
	_steps("Comes on day", one.day, 1.0, 1.0, 28.0, give.bind("day"))
	_steps("Goes to sleep at", one.sleeps[0], 1.0, 0.0, 23.0, func(value: float) -> void: give.call([value, one.sleeps[1]], "sleeps"))
	_steps("and gets up at", one.sleeps[1], 0.5, 0.0, 23.5, func(value: float) -> void: give.call([one.sleeps[0], value], "sleeps"))
	_page.add_child(MapLook.gap())
	_page.add_child(MapLook.head("What they have"))
	_page.add_child(MapLook.switch("A pistol", one.gun in ["p12", "colt"], func(on: bool) -> void: give.call("p12" if on else "", "gun")))
	if one.gun:
		_steps("Rounds in it", one.rounds, 1.0, 0.0, 6.0, give.bind("rounds"))
	_steps("Meals", one.rations, 1.0, 0.0, 9.0, give.bind("rations"))
	_steps("Bottles of water", one.water, 1.0, 0.0, 9.0, give.bind("water"))
	_page.add_child(MapLook.gap())
	_page.add_child(MapLook.head("What they are like"))
	for what: String in NATURE:
		_steps(NATURE[what], one[what], 0.1, 0.0, 1.0, give.bind(what))
	if Living.WAYS.has(one.does):
		_steps("Loud", one.loud, 0.1, 0.0, 1.0, give.bind("loud"))
		_steps("Turns on others when hungry", one.temper, 0.1, 0.0, 1.0, give.bind("temper"))
		_steps("Meals and bottles a day", one.eats, 0.1, 0.0, 4.0, give.bind("eats"))
	_steps("Intelligence", one.intelligence, 1.0, 1.0, Stats.MOST, give.bind("intelligence"))
	_knows(one.knows, give.bind("knows"))
	_line("What they say", "; ".join(one.lines), func() -> void: editor.asks.write("What they say", "\n".join(one.lines), func(words: String) -> void:
		give.call(Array(words.split("\n", false)), "lines"), true, "One line each. What they saw and heard they tell by themselves."))
	_page.add_child(MapLook.gap())
	_page.add_child(MapLook.flow([MapLook.button("Another one like this", double_person.bind(id)), MapLook.button("Remove", func() -> void: editor.asks.confirm("Remove %s?" % MapLook.plain(one.name), "Undo brings them back.", "Remove", remove_person.bind(id)))]))


static func _with_body(one: Dictionary, body: String) -> Dictionary:
	return one.merged({woman = body == "woman" or body in Wardrobe.HER_BUILDS, body = body if Wardrobe.BUILDS.has(body) or body in Wardrobe.HER_BUILDS else ""}, true)


func _give_body(body: String, id: String) -> void:
	change(func(map: Dictionary) -> void:
		for one: Dictionary in map.people:
			if one.id == id:
				one.merge({woman = body == "woman" or body in Wardrobe.HER_BUILDS, body = body if Wardrobe.BUILDS.has(body) or body in Wardrobe.HER_BUILDS else ""}, true))


func _face(one: Dictionary, body: String) -> Texture2D:
	var part := _picture(_with_body(one, body)) as AtlasTexture
	part.region = Rect2(Vector2(30, 0), Vector2(46, 46))
	return part


func _picture(one: Dictionary) -> Texture2D:
	var whole := Folk.dressed(one)
	var part := AtlasTexture.new()
	part.atlas = whole
	part.region = Rect2(Vector2.ZERO, Wardrobe.FRAME)
	return part


## Names of those who go about with them.
func _company(one: Dictionary) -> Array:
	var with := band_of(one)
	return people().filter(func(other: Dictionary) -> bool: return other.id != one.id and band_of(other) == with).map(func(other: Dictionary) -> String: return other.name)


static func band_of(one: Dictionary) -> String:
	return one.band if one.get("band", "") else one.id


## Goes about with `other` from now on, or with nobody.
func join(other: String, id: String) -> void:
	set_person(id, "band", band_of(person(other)) if other else "alone_" + id)


func _steps(label: String, now: float, by: float, from: float, to: float, does: Callable) -> void:
	_page.add_child(MapLook.row([
		_wide_label(label),
		MapLook.button("-", func() -> void: does.call(snappedf(clampf(now - by, from, to), 0.001))),
		MapLook.label(str(int(now)) if by >= 1.0 else String.num(now, 1)),
		MapLook.button("+", func() -> void: does.call(snappedf(clampf(now + by, from, to), 0.001))),
	]))


# --- what would not work ------------------------------------------------------------------------------------------------------

## For MapCheck: [words].
static func problems(map: Dictionary) -> Array:
	var found := []
	var all: Dictionary = Factions.read(map).factions
	var rooms: Dictionary = GameMap.tables_of(map).rooms
	for one: Dictionary in map.get("people", []):
		if not all.has(one.get("faction", "")):
			found.append("%s belongs to a group that is gone." % one.name)
		if one.get("home", "") and (not rooms.has(one.home) or not GameMap.is_in(map, one.home)):
			found.append("%s has a home that is not on this map. They will look for another one." % one.name)
		if one.get("does", "") == "hunts" and not one.get("gun", ""):
			found.append("%s hunts without a gun, and will mostly run." % one.name)
		if one.get("does", "") == "hunts" and all.has(one.get("faction", "")) and not all.keys().any(func(other: String) -> bool: return other != "mimics" and Faction.new(one.faction, all[one.faction]).is_hostile_to(other)):
			found.append("%s hunts, but that group has no enemies." % one.name)
	return found
