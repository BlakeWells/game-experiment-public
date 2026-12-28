class_name MapEditor
extends Control
## The map maker: all maps, the building of one, and each of its places. The pages show things and ask for changes, and every
## change goes through here, so that all of them can be undone and all are saved.

const SCENE := "res://maps/map_editor.tscn"
const GAME := "res://scenes/main.tscn"
const TRIAL := "user://map_test.save"
const SAVE_AFTER := 1.5
const UNDOS := 60
const LEFT_WIDE := 158.0
const RIGHT_WIDE := 150.0
const LARGEST := 1024

enum Page { SHELF, PLAN, PLACE, PEOPLE }

## What is being changed. It stays while something is tried out in the game.
static var map := {}
static var place := ""
static var _before: Array = []
static var _after: Array = []
static var _at := NAN
static var _own_save := ""
static var _copied := {}

var page := Page.SHELF
var asks := MapAsks.new()
var ways: MapWays

var _bar := HBoxContainer.new()
var _body := HBoxContainer.new()
var _said := MapLook.label("", MapLook.INK)
var _kept := MapLook.label("", MapLook.DIM)
var _shelf: MapShelf
var _plan := MapPlan.new()
var _about: MapSettings
var _canvas := MapCanvas.new()
var _things: MapThings
var _details: MapDetails
var _walls: MapWalls
var _settings: MapSettings
var _people: MapPeople
var _mode := "things"
var _dirty := 0.0
var _says := 0.0
var _peeks := {}


# --- opening and leaving ---

## From the game into the map maker. The game was saved before.
static func enter(tree: SceneTree) -> void:
	tree.paused = false
	tree.change_scene_to_file(SCENE)


## From a trial in the game back to where one was.
static func come_back(tree: SceneTree) -> void:
	_end_trial()
	enter(tree)


static func _end_trial() -> void:
	if _own_save:
		SaveGame.file = _own_save
		_own_save = ""
	GameMap.trying = {}
	GameMap.next = GameMap.wanted()
	SaveGame.pending = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = MapLook.theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Settings.open()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.volume, 0.0001)))
	ways = MapWays.new(self)
	_shelf = MapShelf.new(self)
	_about = MapSettings.new(self)
	_settings = MapSettings.new(self)
	_people = MapPeople.new(self)
	_things = MapThings.new(self)
	_details = MapDetails.new(self)
	_walls = MapWalls.new(self, _canvas)
	_canvas.editor = self
	_canvas.picked.connect(func() -> void: _details_again())
	_canvas.room_picked.connect(_walls.fill)
	_plan.picked.connect(_about.show_part)
	_plan.entered.connect(open_place)
	var all := VBoxContainer.new()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.offset_left = 4.0
	all.offset_top = 3.0
	all.offset_right = -4.0
	all.offset_bottom = -2.0
	add_child(all)
	all.add_child(_bar)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(_body)
	_said.clip_text = true
	all.add_child(MapLook.row([MapLook.wide(_said), _kept]))
	add_child(asks)
	get_window().files_dropped.connect(_dropped)
	get_window().size_changed.connect(_fit)
	_fit()
	if map and place and here():
		GameMap.use(map)
		open_place(place, _at)
	elif map:
		GameMap.use(map)
		_go(Page.PLAN)
	else:
		_go(Page.SHELF)


func _exit_tree() -> void:
	_save_now()
	for one: Control in [_shelf, _plan, _about, _canvas, _things, _details, _walls, _settings, _people]:
		if not one.is_inside_tree():
			one.queue_free()
	get_window().content_scale_factor = 1.0


func _fit() -> void:
	get_window().content_scale_factor = MapLook.zoom_for(Vector2(get_window().size))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_now()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), MapLook.BACK)


func _process(delta: float) -> void:
	if _dirty > 0.0:
		_dirty -= delta
		if _dirty <= 0.0:
			_save_now()
	_says -= delta
	if _says < 0.0 and _said.text:
		_said.text = ""


## Back into the game, where it was left.
func leave() -> void:
	_save_now()
	map = {}
	place = ""
	_before.clear()
	_after.clear()
	_to_the_game(false)


func _to_the_game(new_one: bool) -> void:
	_end_trial()
	SaveGame.pending = {}
	GameMap.use({})
	Menu.shown = false
	Menu.asks_who = new_one
	get_tree().change_scene_to_file(GAME)


func say(words: String) -> void:
	if words:
		_said.text = MapLook.plain(words)
		_says = 4.0 + words.length() / 12.0


# --- the pages ---

func _go(to: Page) -> void:
	page = to
	_canvas.hold("")
	_clear_body()
	match page:
		Page.SHELF:
			_shelf.fill()
			_body.add_child(_shelf)
			_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Page.PLAN:
			_plan.chosen = ""
			_plan.show_map(map)
			_about.show_map()
			_body.add_child(MapLook.scroll(_plan))
			_body.add_child(_side(MapLook.scroll(_about), 190.0))
		Page.PEOPLE:
			_people.fill()
			_people.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_body.add_child(_people)
		Page.PLACE:
			_show_mode()
	_fill_bar()


## The pages are kept, the frames around them are not.
func _clear_body() -> void:
	for one: Control in [_shelf, _plan, _about, _canvas, _things, _details, _walls, _settings, _people]:
		if one.get_parent():
			one.get_parent().remove_child(one)
	MapLook.empty(_body)


func _side(what: Control, wide: float) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size.x = wide
	box.clip_contents = true
	box.add_child(what)
	return box


func _show_mode() -> void:
	_clear_body()
	_canvas.rooms_mode = _mode == "rooms"
	_canvas.hold("")
	var tools: Control = {"things": _things, "rooms": _walls}.get(_mode, null)
	_body.add_child(_side(tools if tools else MapLook.scroll(_settings), LEFT_WIDE if tools else 190.0))
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_canvas)
	if _mode == "things":
		_body.add_child(_side(MapLook.scroll(_details), RIGHT_WIDE))
		_things.fill()
	elif _mode == "rooms":
		_walls.fill()
	else:
		_settings.show_place(place)
	_details_again()


func _set_mode(to: String) -> void:
	_mode = to
	_show_mode()
	_fill_bar()


func _fill_bar() -> void:
	MapLook.empty(_bar)
	if page == Page.SHELF:
		_bar.add_child(MapLook.wide(MapLook.head("Map maker")))
		_bar.add_child(MapLook.button("Back to the game", leave))
		return
	_bar.add_child(MapLook.button("Maps", close_map, "All of your maps"))
	if page != Page.PLAN:
		_bar.add_child(MapLook.button("Building", _to_plan, "Esc"))
	if page != Page.PEOPLE:
		_bar.add_child(MapLook.button("People", _to_people, "Groups, who is whose enemy, and everybody who lives here"))
	if page == Page.PLACE:
		for one: Array in [["things", "Things", "1. Put things down and move them"], ["rooms", "Rooms", "2. Walls, floors and how wide the rooms are"], ["place", "Place", "3. Name, light, air"]]:
			_bar.add_child(MapLook.switch(one[1], _mode == one[0], func(_on: bool) -> void: _set_mode(one[0]), one[2]))
	var title := MapLook.head(MapLook.plain(MapPlan.name_of(place, here()) if page == Page.PLACE else map.name))
	title.clip_text = true
	_bar.add_child(MapLook.wide(title))
	if page == Page.PLACE:
		_bar.add_child(MapLook.button("-", func() -> void: _canvas.zoom(-1), "Mouse wheel. Hold the right button to look around."))
		_bar.add_child(MapLook.button("+", func() -> void: _canvas.zoom(1), "Mouse wheel. Hold the right button to look around."))
	var back := MapLook.button("Undo", undo, "Ctrl Z")
	back.disabled = _before.is_empty()
	var forth := MapLook.button("Redo", redo, "Ctrl Y")
	forth.disabled = _after.is_empty()
	_bar.add_child(back)
	_bar.add_child(forth)
	_bar.add_child(MapLook.button("Check", show_check, "What would not work in the game"))
	_bar.add_child(MapLook.button("Play", try_out.bind(place if page == Page.PLACE else "", NAN), "F5. Play from here, and F5 again to come back."))


func _to_people() -> void:
	place = ""
	_go(Page.PEOPLE)


func _to_plan() -> void:
	var was := place
	place = ""
	_go(Page.PLAN)
	_plan.chosen = was if GameMap.is_in(map, was) else ""
	_about.show_part(_plan.chosen)


func open_place(short: String, at := NAN) -> void:
	if short == "" or not GameMap.is_in(map, short):
		say("Another flat stands behind this door in every game.")
		return
	place = short
	_at = NAN
	if here().is_empty():
		place = ""
		say("This place cannot be opened.")
		return
	_go(Page.PLACE)
	_canvas.open(here(), at)
	_canvas.fit.call_deferred(at) # the page has its size only now
	_details_again()


## The place that is open. One that the map has not changed is only looked at until something is.
func here() -> Dictionary:
	if map.is_empty() or place == "":
		return {}
	if map.places.has(place):
		return map.places[place]
	if not _peeks.has(place):
		var data := GameMap.open(map, place).duplicate(true)
		if data:
			MapCatalogue.group(data)
		_peeks[place] = data
	return _peeks[place]


func _details_again() -> void:
	if page != Page.PLACE or _mode != "things":
		return
	if _canvas.chosen:
		_details.show_things(_canvas.chosen)
		return
	MapLook.empty(_details)
	_details.add_child(MapLook.label("Pick something on the left and click where it goes. Click a thing to change it, pull it to move it.", MapLook.DIM, true))
	_details.add_child(MapLook.switch("Show lights and marks", _canvas.shows_help, func(on: bool) -> void:
		_canvas.shows_help = on
		_canvas.refresh()))
	var out := []
	for node: Dictionary in here().get("nodes", []):
		var there := MapCodec.leads(node)
		if there and not there in out and not there.begins_with("duct") and GameMap.is_in(map, there):
			out.append(there)
	for side: String in ["left_to", "right_to"]:
		var there := Building.short(here().level.get(side, ""))
		if there and not there in out:
			out.append(there)
	if out:
		_details.add_child(MapLook.gap())
		_details.add_child(MapLook.head("From here to"))
		for there: String in out:
			_details.add_child(MapLook.button(MapLook.plain(MapPlan.name_of(there, map.places.get(there, {}))), open_place.bind(there)))


# --- every change ---

## Before a change. With a name only that place will be changed, otherwise it may be anything.
func remember(short := "") -> void:
	if map.is_empty():
		return
	if place and not map.places.has(place) and _peeks.has(place) and (short == place or short == ""):
		_push()
		map.places[place] = _peeks[place]
		_peeks.erase(place)
	else:
		_push()
	if short:
		map.places[short] = map.places[short].duplicate(true)
	else:
		for part: String in map:
			if part != "pictures" and (map[part] is Dictionary or map[part] is Array):
				map[part] = map[part].duplicate(true)
	_after.clear()


func _push() -> void:
	var kept := map.duplicate()
	kept.places = map.places.duplicate()
	kept.pictures = map.pictures.duplicate()
	_before.append(kept)
	if _before.size() > UNDOS:
		_before.pop_front()


## After a change. `structural`: other places or the building may be different too.
func changed(structural := false) -> void:
	_dirty = SAVE_AFTER
	_kept.text = "Saving"
	if structural:
		GameMap.use(map)
	if page == Page.PLACE:
		if not GameMap.is_in(map, place) or here().is_empty():
			_to_plan()
			return
		_canvas.data = here()
		_canvas.refresh()
		match _mode:
			"things": _details_again()
			"rooms": _walls.fill()
			"place": _settings.show_place(place)
	elif page == Page.PLAN:
		_plan.show_map(map)
		if _plan.chosen and (_plan.chosen.begins_with("floor ") and MapBuilder.halls_of(map, _plan.chosen.get_slice(" ", 1).to_int()) or GameMap.is_in(map, _plan.chosen)):
			_about.show_part(_plan.chosen)
		else:
			_plan.chosen = ""
			_about.show_map()
	elif page == Page.PEOPLE:
		_people.fill()
	_fill_bar()


## Something of MapBuilder that may touch several places.
func do(what: Callable) -> void:
	remember()
	what.call()
	changed(true)


func change_map(what: Callable) -> void:
	remember()
	what.call(map)
	changed(true)


func change_place(what: Callable) -> void:
	remember(place)
	what.call(here())
	changed(true)


func undo() -> void:
	_step(_before, _after)


func redo() -> void:
	_step(_after, _before)


func _step(from: Array, to: Array) -> void:
	if from.is_empty():
		return
	var now := map.duplicate()
	now.places = map.places.duplicate()
	now.pictures = map.pictures.duplicate()
	to.append(now)
	var old: Dictionary = from.pop_back()
	map.clear()
	map.merge(old)
	MapCatalogue.forget_own()
	GameMap.use(map)
	_things.fill()
	changed(true)


func _save_now() -> void:
	if _dirty == 0.0 or map.is_empty():
		return
	_dirty = 0.0
	_kept.text = "Saved" if GameMap.write(map) else "Could not be saved!"
	if map.id == GameMap.next.get("id", ""):
		GameMap.next = map.duplicate(true)


# --- things in a place ---

func hold(piece: String) -> void:
	_canvas.hold(piece)
	var about := MapCatalogue.piece(piece)
	say("%s. Click where it goes. Shift puts down several, Alt frees the height, Esc lets go." % about.get("label", ""))


func put_piece(piece: String, at: Vector2, again: bool) -> void:
	remember(place)
	var data := here()
	var nodes := MapCatalogue.make(piece, at, MapBuilder.taken(data))
	if nodes.is_empty():
		return
	data.nodes.append_array(nodes)
	MapThings.used(piece)
	if not again:
		_canvas.hold("")
		_canvas.chosen = [nodes[0].of]
	var ways_there: bool = nodes.any(func(node: Dictionary) -> bool: return node.k in MapCatalogue.WAYS + ["closet", "light_switch", "generator", "junction_box"])
	if ways_there: # these may change other places too
		for short: String in map.places:
			if short != place:
				map.places[short] = map.places[short].duplicate(true)
		for part: String in ["drops", "risers", "halls", "below"]:
			if map.has(part):
				map[part] = map[part].duplicate(true)
		GameMap.use(map)
		say(ways.settle(nodes))
	changed(ways_there)


func _tops(data: Dictionary, of: String) -> Array:
	return MapCatalogue.parts_of(data, of).filter(func(node: Dictionary) -> bool: return not node.has("in"))


func move_things(ofs: Array, by: Vector2) -> void:
	remember(place)
	for of: String in ofs:
		for node: Dictionary in _tops(here(), of):
			MapCatalogue._shift(node, by)
	changed(_is_way(ofs))


## Whether the tables of the building look at any of these.
func _is_way(ofs: Array) -> bool:
	return ofs.any(func(of: String) -> bool: return MapCatalogue.parts_of(here(), of).any(func(node: Dictionary) -> bool: return node.k in MapCatalogue.WAYS))


func remove_things(ofs: Array) -> void:
	if ofs.is_empty():
		return
	remember(place)
	var structural := _is_way(ofs)
	var data := here()
	for of: String in ofs.duplicate():
		MapBuilder.take_out(data, MapCatalogue.parts_of(data, of))
	_canvas.chosen.clear()
	changed(structural)
	say("Removed. Ctrl Z brings it back.")


func double_things(ofs: Array) -> void:
	copy_things(ofs)
	paste_things(24.0)


func copy_things(ofs: Array) -> void:
	if ofs.is_empty():
		return
	var data := here()
	_copied = {parts = ofs.map(func(of: String) -> Array: return MapCatalogue.parts_of(data, of).duplicate(true)), place = place}


## `by`: how far to the right, or NAN for under the mouse.
func paste_things(by := NAN) -> void:
	if _copied.is_empty():
		return
	remember(place)
	var data := here()
	var all := []
	for parts: Array in _copied.parts:
		all.append_array(parts)
	var step := by
	if is_nan(by):
		var box := MapCatalogue.box_of_all(all)
		step = _canvas.to_place(_canvas.get_local_mouse_position() if Rect2(Vector2.ZERO, _canvas.size).has_point(_canvas.get_local_mouse_position()) else _canvas.size / 2.0).x - box.get_center().x
	var names := MapBuilder.taken(data)
	var made := []
	for parts: Array in _copied.parts:
		var nodes := MapCatalogue.copy(parts, Vector2(roundf(step), 0), names)
		data.nodes.append_array(nodes)
		made.append(nodes[0].of)
	_canvas.holds = ""
	_canvas.chosen = made
	changed(_is_way(made))
	if _is_way(made):
		say("Choose where the copy leads, on the right.")


func mirror_things(ofs: Array) -> void:
	remember(place)
	var all := []
	for of: String in ofs:
		all.append_array(_tops(here(), of))
	var middle := MapCatalogue.box_of_all(all).get_center().x
	for node: Dictionary in all:
		var box := MapCatalogue.box_of(node)
		MapCatalogue._shift(node, Vector2(roundf(2.0 * (middle - box.get_center().x)), 0))
		if MapCodec.defaults(node.k).has("flip_h"):
			node.p.flip_h = not node.p.get("flip_h", false)
	changed(_is_way(ofs))


## In front of everything or behind it.
func lift_things(ofs: Array, front: bool) -> void:
	remember(place)
	var data := here()
	var moved := []
	for of: String in ofs:
		moved.append_array(MapCatalogue.parts_of(data, of))
	var rest: Array = data.nodes.filter(func(node: Dictionary) -> bool: return not node in moved)
	if front:
		var end := rest.size()
		while end > 0 and rest[end - 1].n == "FrontRail":
			end -= 1
		data.nodes = rest.slice(0, end) + moved + rest.slice(end)
	else:
		var from := 0
		while from < rest.size() and rest[from].n == "Wall":
			from += 1
		data.nodes = rest.slice(0, from) + moved + rest.slice(from)
	changed()


func join_things(ofs: Array) -> void:
	remember(place)
	for of: String in ofs:
		for node: Dictionary in MapCatalogue.parts_of(here(), of):
			node.of = ofs[0]
	_canvas.chosen = [ofs[0]]
	changed()


func take_apart(of: String) -> void:
	remember(place)
	for node: Dictionary in MapCatalogue.parts_of(here(), of):
		if node.has("in"):
			node.of = node["in"].get_slice("/", 0)
		else:
			node.of = node.n
	_canvas.chosen.clear()
	changed()


## One property of one node. `kept`: how it is written in the map, when that is known already.
func change(node: Dictionary, property: String, value: Variant, kept: Variant = null) -> void:
	remember(place)
	for one: Dictionary in here().nodes:
		if one.n == node.n and one.get("in", "") == node.get("in", ""):
			if kept == null and typeof(value) == typeof(MapCodec.defaults(one.k).get(property)) and value == MapCodec.defaults(one.k).get(property):
				one.p.erase(property)
			else:
				one.p[property] = kept if kept != null else MapCodec.to_plain(value)
			break
	changed(node.k in MapCatalogue.WAYS)


# --- rooms ---

func _shift_from(x: float, by: float) -> void:
	var data := here()
	for node: Dictionary in data.nodes:
		if not node.has("in") and node.n != "Wall" and MapCatalogue.box_of(node).get_center().x >= x:
			MapCatalogue._shift(node, Vector2(by, 0))
	data.level.width = data.level.get("width", MapCodec.defaults("level").width) + by
	data.level.walk_to = data.level.get("walk_to", MapCodec.defaults("level").walk_to) + by


func widen_room(i: int, by: int) -> void:
	remember(place)
	var recipe: Dictionary = here().wall
	var x: float = recipe.rooms[i].to
	var done := WallPainter.widen(recipe, i, by)
	_shift_from(x - 1.0, done)
	changed(true)


func _has_wall(recipe: Dictionary, i: int) -> bool:
	return recipe.rooms[i + 1].from > recipe.rooms[i].to


func _doors_at(x: float) -> Array:
	return here().nodes.filter(func(node: Dictionary) -> bool: return node.k in ["side_door", "bunker_door"] and absf(MapCodec.place_of(node).x - x) < 14.0)


func split_room(i: int, wall: bool) -> void:
	var room: Dictionary = here().wall.rooms[i]
	var x := int((room.from + room.to) / 2.0)
	if not WallPainter.split(here().wall.duplicate(true), x, wall):
		say("This room is too narrow for that.")
		return
	remember(place)
	var data := here()
	WallPainter.split(data.wall, x, wall)
	if wall:
		MapBuilder.put(data, "door_room", x)
	changed(true)
	say("Pull the handle to move it.")


func merge_rooms(i: int) -> void:
	remember(place)
	var data := here()
	if _has_wall(data.wall, i):
		for door: Dictionary in _doors_at(data.wall.rooms[i].to):
			MapBuilder.take_out(data, MapBuilder.whole_group(data, door))
	WallPainter.merge(data.wall, i)
	changed(true)


func move_border(i: int, x: float) -> void:
	remember(place)
	var recipe: Dictionary = here().wall
	var was: float = recipe.rooms[i].to
	var doors := _doors_at(was) if _has_wall(recipe, i) else []
	var by := WallPainter.move_border(recipe, i, int(x)) - was
	for door: Dictionary in doors:
		for node: Dictionary in MapBuilder.whole_group(here(), door):
			if not node.has("in"):
				MapCatalogue._shift(node, Vector2(by, 0))
	changed(true)


func paint_room(i: int, look: Variant, floors: bool) -> void:
	remember(place)
	here().wall.rooms[i]["floor" if floors else "look"] = look
	changed()


# --- the building ---

func number_flat(number: String, short: String) -> void:
	number = number.strip_edges().left(6)
	if number == "":
		return
	var hall: String = GameMap.tables_of(map).rooms[short][1]
	do(func() -> void:
		var outside := MapBuilder.edit(map, hall)
		var data := MapBuilder.edit(map, short)
		for node: Dictionary in outside.nodes.duplicate():
			if MapCodec.leads(node) == short:
				var door := MapBuilder.whole_group(outside, node)
				if map.base != "original":
					data.number = number
					MapBuilder.name_door(outside, door, short, number)
					MapBuilder.move_in(map, short, hall)
				for one: Dictionary in door: # in the building of the game only the sign changes: a lot goes by the names there
					if one.k == "pixel_text":
						one.p.text = number
				data.level.place_name = "Apartment " + number)


func reset_place(short: String) -> void:
	do(func() -> void:
		map.places.erase(short)
		_peeks.erase(short))


func add_hall(side: String, number: int) -> void:
	do(func() -> void: MapBuilder.add_hall(map, number, side, MapBuilder._like(number, side)))
	say("The new hall is part of the way round the floor.")


func ask_flat(hall: String) -> void:
	var from := [{label = "An empty flat", value = [""]}]
	for short: String in GameMap.tables_of(map).rooms:
		if map.places.has(short):
			from.append({label = "Like: " + MapPlan.name_of(short, map.places[short]), value = [short, false], note = "copied from this map"})
	for short: String in MapWays.FURNISHED:
		from.append({label = "Like: " + MapPlan.name_of(short), value = [short, true], note = "copied from the game"})
	asks.pick("What kind of flat?", from, func(what: Array) -> void:
		var made := [""]
		do(func() -> void: made[0] = MapBuilder.add_flat(map, hall, what[0], NAN, what.size() > 1 and what[1]))
		if made[0]:
			_plan.chosen = made[0]
			_about.show_part(made[0])
			say("%s has a door in this hall now. Move it in the hall." % MapPlan.name_of(made[0], map.places[made[0]])))


func ask_floor() -> void:
	var floors: Array = MapBuilder.floors_of(map).keys()
	floors.sort()
	var from := []
	for number in range(floors[-1] + 1, floors[0] - 2, -1):
		if not number in floors and number >= MapBuilder.LOWEST and number <= MapBuilder.HIGHEST:
			from.append({label = "Floor %d" % number, value = number, note = "on top" if number > floors[-1] else ("below all others" if number < floors[0] else "between")})
	asks.pick("Which floor?", from, func(number: int) -> void:
		_ask_plan("Floor %d" % number, false, func(plan: Dictionary) -> void:
			do(func() -> void:
				MapBuilder.add_floor(map, number, plan.sides, plan.flats, plan.furnished)
				MapBuilder.join_stairs(map))))


## Numbers and a yes for a new floor or a whole building.
func _ask_plan(title: String, whole: bool, then: Callable) -> void:
	var plan := {name = "My building", above = 0, below = 1, sides = 2, flats = 2, furnished = true}
	asks.form(title, "", 170.0 if whole else 110.0, func(box: VBoxContainer, done: Callable) -> void:
		if whole:
			var field := LineEdit.new()
			field.text = plan.name
			field.text_changed.connect(func(words: String) -> void: plan.name = words)
			box.add_child(field)
		for line: Array in ([["above", "Floors above yours", 0, 8], ["below", "Floors below yours", 0, 8]] if whole else []) + [["sides", "Halls on each floor", 1, 4], ["flats", "Flats along each hall", 0, 4]]:
			var shown := MapLook.label(str(plan[line[0]]))
			var step := func(by: int) -> void:
				plan[line[0]] = clampi(plan[line[0]] + by, line[2], line[3])
				shown.text = str(plan[line[0]])
			box.add_child(MapLook.row([MapLook.wide(MapLook.label(line[1])), MapLook.button("-", step.bind(-1)), shown, MapLook.button("+", step.bind(1))]))
		box.add_child(MapLook.switch("With furniture from the game", true, func(on: bool) -> void: plan.furnished = on))
		box.add_child(MapLook.button("Build it", func() -> void: done.call(plan))), then)


# --- whole maps ---

func new_original() -> void:
	asks.write("Name of the map", "My version", func(words: String) -> void: _start(MapBuilder.original(words if words.strip_edges() else "My version")))


func ask_own() -> void:
	_ask_plan("New building", true, func(plan: Dictionary) -> void: _start(MapBuilder.own(plan.name if plan.name.strip_edges() else "My building", plan)))


func _start(what: Dictionary) -> void:
	GameMap.write(what)
	_show_map(what)


func open_map(id: String) -> void:
	var file := GameMap.file_of(id)
	var what := GameMap.read(file)
	if what.is_empty():
		say("This map cannot be read.")
		return
	DirAccess.copy_absolute(file, file + ".before") # as it was before today
	_show_map(what)


func _show_map(what: Dictionary) -> void:
	for part: String in ["pictures", "rules"]:
		what.get_or_add(part, {})
	what.get_or_add("gone", [])
	what.get_or_add("base", "")
	map = what
	place = ""
	_before.clear()
	_after.clear()
	_peeks.clear()
	_kept.text = ""
	MapCatalogue.forget_own()
	GameMap.use(map)
	_things.fill()
	_go(Page.PLAN)


func close_map() -> void:
	_save_now()
	map = {}
	place = ""
	_before.clear()
	_after.clear()
	_kept.text = ""
	_go(Page.SHELF)


func use_map(id: String) -> void:
	GameMap.use_for_new_games(id)
	_shelf.fill()


func play_map(id: String) -> void:
	GameMap.next = GameMap.read(GameMap.file_of(id))
	GameMap.plays = id
	_to_the_game(true)


func copy_map(id: String) -> void:
	var what := GameMap.read(GameMap.file_of(id))
	if what:
		what.id = GameMap.new_id()
		what.name += " copy"
		GameMap.write(what)
	_shelf.fill()


func delete_map(id: String) -> void:
	for ending: String in ["", ".old", ".before"]:
		DirAccess.remove_absolute(GameMap.file_of(id) + ending)
	if GameMap.next.get("id", "") == id:
		GameMap.next = {}
	_shelf.fill()


func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(GameMap.FOLDER)
	OS.shell_open(ProjectSettings.globalize_path(GameMap.FOLDER))


func _ask_file(title: String, called: String, filters: Array, saves: bool, then: Callable) -> void:
	var window := FileDialog.new()
	window.use_native_dialog = true
	window.access = FileDialog.ACCESS_FILESYSTEM
	window.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saves else FileDialog.FILE_MODE_OPEN_FILES
	window.title = title
	window.filters = PackedStringArray(filters)
	window.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	window.current_file = called
	if saves:
		window.file_selected.connect(then)
	else:
		window.files_selected.connect(func(files: PackedStringArray) -> void:
			for file in files:
				then.call(file))
	window.visibility_changed.connect(func() -> void:
		if not window.visible:
			window.queue_free.call_deferred())
	add_child(window)
	window.popup_centered_ratio(0.8)


func export_map(id: String) -> void:
	var what := GameMap.read(GameMap.file_of(id))
	_ask_file("Save the map", what.name.validate_filename() + GameMap.END, ["*.json;Maps"], true, func(to: String) -> void:
		if not to.ends_with(".json"):
			to += GameMap.END
		say("Saved as " + to.get_file() + "." if DirAccess.copy_absolute(GameMap.file_of(id), to) == OK else "It could not be saved there."))


func bring_map() -> void:
	_ask_file("Bring in maps", "", ["*.json;Maps"], false, take_map)


## A map from somewhere else. One that is there already is only replaced when that is wanted.
func take_map(from: String) -> void:
	var what := GameMap.read(from)
	if what.is_empty():
		say("%s is not a map of this game." % from.get_file())
		return
	what.id = what.id.validate_filename()
	var keep := func(replaces: bool) -> void:
		if not replaces:
			what.id = GameMap.new_id()
		GameMap.write(what)
		if page == Page.SHELF:
			_shelf.fill()
		say("%s is on the list now." % what.name)
	if FileAccess.file_exists(GameMap.file_of(what.id)):
		asks.pick("This map is here already: " + MapLook.plain(what.name), [{label = "Keep both", value = false}, {label = "Replace the one that is here", value = true}], func(replaces: bool) -> void:
			if replaces and map.get("id", "") == what.id:
				close_map()
			keep.call(replaces))
	else:
		keep.call(true)


# --- own pictures ---

func bring_picture() -> void:
	_ask_file("Bring in pictures", "", ["*.png,*.jpg,*.webp;Pictures"], false, take_picture)


func take_picture(from: String) -> void:
	if map.is_empty():
		say("Open a map first. Pictures belong to a map.")
		return
	var image := Image.new()
	if image.load(from) != OK:
		say("%s cannot be read." % from.get_file())
		return
	if maxi(image.get_width(), image.get_height()) > LARGEST:
		say("%s is too large. %d pixels are the most, and things here are 20 to 200." % [from.get_file(), LARGEST])
		return
	var called := from.get_file().get_basename().to_lower().replace(" ", "_").validate_node_name().left(30)
	remember()
	map.pictures[called] = Marshalls.raw_to_base64(image.save_png_to_buffer())
	MapCatalogue.forget_own()
	MapThings.category = MapThings.OWN
	GameMap.use(map)
	changed(true)
	_things.fill()
	say("%s is under My own pictures." % called)


func drop_picture(called: String) -> void:
	asks.confirm("Remove the picture %s?" % called, "Where it hangs there will be nothing.", "Remove it", func() -> void:
		remember()
		map.pictures.erase(called)
		MapCatalogue.forget_own()
		changed(true)
		_things.fill())


func _dropped(files: PackedStringArray) -> void:
	for file in files:
		if file.get_extension().to_lower() == "json":
			take_map(file)
		else:
			take_picture(file)


# --- trying it out ---

func show_check() -> void:
	var found := MapCheck.run(map)
	if found.is_empty():
		say("Everything is in order.")
		return
	asks.pick("%d to look at" % found.size(), found.map(func(one: Dictionary) -> Dictionary: return {label = ("! " if one.bad else "") + (MapPlan.name_of(one.place, map.places.get(one.place, {})) + ": " if one.place else "") + one.words, value = one}), func(one: Dictionary) -> void:
		if one.place:
			open_place(one.place, one.x), "Lines with ! would not work in the game. Click one to go there.")


## Straight into the game at this spot, with a game of its own. The one that is being played is not touched.
func try_out(short := "", x := NAN) -> void:
	_save_now()
	if page == Page.PLACE and is_nan(x):
		x = _canvas.to_place(_canvas.size / 2.0).x
		_at = x
	if short == "":
		short = "office_apartment"
	_own_save = SaveGame.file
	SaveGame.file = TRIAL
	for ending: String in ["", ".old", ".before"]:
		DirAccess.remove_absolute(TRIAL + ending)
	SaveGame.start_new()
	var career := short.trim_prefix("flat_").trim_suffix("_closet").trim_suffix("_up")
	Careers.next = {chosen = career, seed = 1} if short.begins_with("flat_") and Careers.ALL.has(career) else {}
	GameMap.next = map
	GameMap.trying = {place = short, x = x}
	Menu.shown = true
	get_tree().change_scene_to_file(GAME)


# --- keys ---

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or asks.visible:
		return
	var typing := get_viewport().gui_get_focus_owner()
	if key.physical_keycode == KEY_F11:
		get_window().mode = Window.MODE_WINDOWED if get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
	elif typing is LineEdit or typing is TextEdit:
		if key.keycode == KEY_ESCAPE:
			get_viewport().gui_release_focus()
		else:
			return
	elif not _key(key):
		return
	if is_inside_tree(): # F5 has left already
		get_viewport().set_input_as_handled()


func _key(key: InputEventKey) -> bool:
	if page == Page.SHELF:
		return false
	if key.is_command_or_control_pressed():
		match key.keycode:
			KEY_Z when key.shift_pressed: redo()
			KEY_Z: undo()
			KEY_Y: redo()
			KEY_S:
				_dirty = 1.0
				_save_now()
			KEY_D when page == Page.PLACE and _canvas.chosen: double_things(_canvas.chosen)
			KEY_C when page == Page.PLACE: copy_things(_canvas.chosen)
			KEY_X when page == Page.PLACE:
				copy_things(_canvas.chosen)
				remove_things(_canvas.chosen)
			KEY_V when page == Page.PLACE: paste_things()
			KEY_A when page == Page.PLACE and _mode == "things": _canvas.choose_all()
			_: return false
		return true
	if key.keycode == KEY_F5 and not key.echo:
		try_out(place)
		return true
	if page == Page.PEOPLE:
		if key.keycode == KEY_ESCAPE:
			_to_plan()
			return true
		return false
	if page == Page.PLAN:
		if key.keycode == KEY_ESCAPE:
			close_map()
			return true
		return false
	var chosen := _canvas.chosen
	var far := 10.0 if key.shift_pressed else 1.0
	match key.keycode:
		KEY_ESCAPE:
			if _canvas.holds:
				_canvas.hold("")
			elif chosen:
				chosen.clear()
				_canvas.picked.emit()
				_canvas.refresh()
			else:
				_to_plan()
		KEY_1: _set_mode("things")
		KEY_2: _set_mode("rooms")
		KEY_3: _set_mode("place")
		KEY_DELETE, KEY_BACKSPACE: remove_things(chosen)
		KEY_LEFT when chosen: move_things(chosen, Vector2(-far, 0))
		KEY_RIGHT when chosen: move_things(chosen, Vector2(far, 0))
		KEY_UP when chosen: move_things(chosen, Vector2(0, -far))
		KEY_DOWN when chosen: move_things(chosen, Vector2(0, far))
		KEY_LEFT, KEY_A: _canvas.pan(60.0)
		KEY_RIGHT, KEY_D: _canvas.pan(-60.0)
		KEY_PAGEUP when chosen: lift_things(chosen, true)
		KEY_PAGEDOWN when chosen: lift_things(chosen, false)
		KEY_M when chosen: mirror_things(chosen)
		KEY_G when chosen.size() > 1: join_things(chosen.duplicate())
		_: return false
	return true


# --- colours ---

func color_button(label: String, now: Color, then: Callable) -> Button:
	var one := MapLook.button("     " + label, func() -> void: pick_color(label, now, then))
	one.draw.connect(func() -> void: one.draw_rect(Rect2(4, 3, 11, one.size.y - 6.0), Color(now, 1.0)))
	return one


func pick_color(title: String, now: Color, then: Callable) -> void:
	var state := {color = now}
	asks.form(title, "", 190.0, func(box: VBoxContainer, done: Callable) -> void:
		var shown := ColorRect.new()
		shown.color = now
		shown.custom_minimum_size.y = 22.0
		var sliders: Array[HSlider] = []
		var field := LineEdit.new()
		var take := func(color: Color) -> void:
			state.color = Color(color, now.a)
			shown.color = Color(color, 1.0)
			field.text = color.to_html(false)
		var grid := HFlowContainer.new()
		for hex: String in MapDetails.COLORS:
			var one := Button.new()
			one.custom_minimum_size = Vector2(26, 18)
			one.focus_mode = Control.FOCUS_NONE
			one.draw.connect(func() -> void: one.draw_rect(Rect2(2, 2, 22, 14), Color(hex)))
			one.pressed.connect(func() -> void:
				take.call(Color(hex))
				for i in 3:
					sliders[i].set_value_no_signal([Color(hex).h, Color(hex).s, Color(hex).v][i]))
			grid.add_child(one)
		box.add_child(shown)
		box.add_child(grid)
		for i in 3:
			var one := HSlider.new()
			one.max_value = 1.0
			one.step = 0.01
			one.value = [now.h, now.s, now.v][i]
			one.focus_mode = Control.FOCUS_NONE
			one.value_changed.connect(func(_value: float) -> void: take.call(Color.from_hsv(sliders[0].value, sliders[1].value, sliders[2].value)))
			sliders.append(one)
			var name_of := MapLook.label(["Color", "Strength", "Brightness"][i])
			name_of.custom_minimum_size.x = 60.0
			box.add_child(MapLook.row([name_of, MapLook.wide(one)]))
		field.text = now.to_html(false)
		field.text_submitted.connect(func(words: String) -> void:
			if words.is_valid_html_color():
				take.call(Color(words)))
		box.add_child(MapLook.row([MapLook.wide(field), MapLook.button("Done", func() -> void: done.call(state.color))])), then)
