class_name Menu
extends Control
## The menu at the start and the one behind Esc. Only here does the game stand still.
## Mouse, or up, down, left, right, Enter and Esc.

enum Page { MAIN, SETTINGS, KEYS, CAREER, LOAD, TELEPORT, NOTES }

const LEFT := 64.0
const TOP := 132.0
const ROW := 19.0
const WIDE := 190.0
const STEPS := 10
## So many saved games are offered. They need more room than the other rows.
const OFFERS := 9
const SAVE_WIDE := 330.0
## Nobody has decided on a name yet.
const TITLE := "FLOOR 25"
const TITLE_SIZE := 40
const KEYS := [
	["A  D", "walk"], ["Shift", "sprint"], ["Ctrl  C", "crouch"], ["E", "use"], ["R", "search"], ["X  Wheel", "next thing"],
	["Right mouse", "look closely"], ["1 - 6", "from a pocket or belt"], ["Left mouse", "hold, aim, let go"], ["F", "flashlight"],
	["Q", "yell, or at my target"], ["Middle mouse", "orders, wheel picks"], ["V", "orders, with a map"], ["Y", "hold your breath"], ["Tab", "bag"], ["B", "body"], ["P", "phone"], ["L", "what I heard, hide talk"], ["M", "minimap"], ["O", "radio"], ["W  S", "lift and lower a pin"], ["F3", "FPS, FPS with times"], ["F11", "full screen"], ["Esc", "this menu"],
	["Right mouse", "aim, with a gun"], ["Left mouse", "shoot, with a gun"], ["R", "reload the gun"],
]
## Of the keys in the left of two columns.
static var key_rows := (KEYS.size() + 1) / 2
const NAMES := {
	"continue": "Continue", "new": "New game", "settings": "Settings", "keys": "Keys", "notes": "Patch notes", "quit": "Quit", "back": "Back", "load": "Load game", "save": "Save game", "title": "Main menu", "teleport": "Teleport", "maker": "Map maker", "resume_maker": "Back to the map maker",
	"volume": "Volume", "brightness": "Brightness", "full": "Full screen", "calm": "Less flicker and glitch", "minimap": "Minimap", "fps": "FPS counter", "developer": "Debug mode",
}

## Set once the program has shown it: after dying or starting over, the game goes straight on.
static var shown := false
## A new game on some map was asked for in the map maker: straight on to who to be.
static var asks_who := false

var page := Page.MAIN
## At the start of the program, before anybody plays.
var at_start := false
var chosen := 0
var _game: Game
var _pointer := Vector2(-1, -1)
var _old := {}
var _saves := []
var _places := []
var _told := ""
## This version went out before all its checks were done.
var _is_rough := false
## Maps that a new game can be played on, the usual building first: [{id, name}].
var _maps := []
## Who to be, asked before a new game.
var careers := CareerPage.new()
var notes := PatchNotes.new()
## Any place at once, in debug mode.
var teleports := TeleportPage.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	add_child(careers)
	careers.left.connect(_go.bind(Page.MAIN))
	careers.started.connect(_begin)
	add_child(notes)
	notes.left.connect(_go.bind(Page.MAIN))
	add_child(teleports)
	teleports.left.connect(_go.bind(Page.MAIN))
	teleports.picked.connect(_teleport)


func setup(game: Game) -> void:
	_game = game


func open(start := false) -> void:
	at_start = start
	_old = SaveGame.read() if start else {"day": _game.clock.day}
	visible = true
	_is_rough = PatchNotes.is_rough()
	if start:
		_maps = [{id = "", name = ""}] + GameMap.shelf()
	_go(Page.CAREER if start and asks_who else Page.MAIN)
	asks_who = false
	if start: # the room behind it has to be drawn once
		for i in 3:
			await get_tree().process_frame
	get_tree().paused = visible


func close() -> void:
	visible = false
	get_tree().paused = false
	if at_start:
		at_start = false
		_game.save()


func rows() -> Array:
	match page:
		Page.SETTINGS: return ["volume", "brightness", "full", "calm", "minimap", "fps", "developer", "back"]
		Page.KEYS, Page.NOTES: return ["back"]
		Page.CAREER: return careers.rows()
		Page.LOAD: return range(_saves.size()).map(func(i: int) -> String: return "save_%d" % i) + ["back"]
		Page.TELEPORT: return teleports.rows()
	if GameMap.trying:
		return ["continue", "resume_maker"] + (["teleport"] if Settings.developer_keys else []) + ["settings", "keys", "quit"]
	if not at_start:
		return ["continue", "save", "load"] + (["teleport"] if Settings.developer_keys else []) + ["settings", "keys", "title", "quit"]
	return (["continue"] if _old else []) + ["new"] + (["map"] if _maps.size() > 1 else []) + (["load"] if _saves else []) + ["maker", "settings", "keys", "notes", "quit"]


func box(i: int) -> Rect2:
	if page == Page.CAREER:
		return careers.box(i)
	if page == Page.NOTES:
		return notes.back_box()
	if page == Page.TELEPORT:
		return teleports.box(i)
	if page == Page.LOAD:
		return Rect2(LEFT, TOP + i * ROW, SAVE_WIDE, ROW - 3.0)
	return Rect2(LEFT, (TOP + (key_rows + 1) * 15.0 if page == Page.KEYS else TOP) + i * ROW, WIDE, ROW - 3.0)


## What a row says.
func words(row: String) -> String:
	if row.begins_with("save_"):
		var one: Dictionary = _saves[row.trim_prefix("save_").to_int()]
		return "Day %d,  %s    %s" % [one.day, _clock(one.hour), _place(one.place)]
	if row == "map":
		return "Map: " + GameMap.next.get("name", "usual building").left(24)
	return NAMES[row]


func _clock(hour: float) -> String:
	return "%02d:%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)]


func _place(path: String) -> String:
	var short := Building.short(path)
	if short == "office_apartment":
		return "Home"
	if short == "hallway":
		return "Hall 25 North"
	if short.ends_with("_up"):
		return short.trim_prefix("apt_").trim_suffix("_up") + " upstairs"
	return Building.ROOMS[short][0] if Building.ROOMS.has(short) else short.capitalize()


## Every apartment, then halls and what else there is, as long as the building knows it.
func _list_places() -> void:
	_places = Building.ROOMS.keys().map(func(short: String) -> String: return Building.place(short))
	_places.sort_custom(func(a: String, b: String) -> bool: return _place(b) != "Home" and (_place(a) == "Home" or _place(a) < _place(b)))
	for floor_number: int in Building.HALLS:
		for short: String in Building.HALLS[floor_number]:
			_places.append(Building.place(short))
	for short: String in Building.WIDTHS:
		if not Building.place(short) in _places and not short.begins_with("duct"):
			_places.append(Building.place(short))
	_places = _places.filter(func(path: String) -> bool: return Flats.exists(path))


func _go(to: Page) -> void:
	_told = ""
	_saves = SaveGame.shelved(OFFERS)
	page = to
	chosen = 0
	careers.visible = false
	notes.visible = false
	teleports.visible = false
	if to == Page.TELEPORT:
		_list_places()
		teleports.open(_game, _places)
	if to == Page.NOTES:
		notes.open()
	if to == Page.CAREER:
		careers.open("Day %d stays under Load game." % _old.get("day", 1) if _old else "")


func _process(_delta: float) -> void:
	if not visible:
		return
	size = get_viewport_rect().size
	scale = Vector2.ONE * BagScreen.zoom_for(size)
	_game.cursor.show_as(Cursor.Look.HAND, int(maxf(1.0, scale.x)))
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		_pointer = (event as InputEventMouse).position / BagScreen.zoom_for(get_viewport_rect().size)
		if page == Page.CAREER:
			var pressed := event as InputEventMouseButton
			if pressed and pressed.pressed and pressed.button_index == MOUSE_BUTTON_LEFT:
				careers.click(_pointer)
			else:
				careers.point(_pointer)
			return
		if page == Page.NOTES:
			if event is InputEventMouseButton:
				notes.mouse(event, _pointer)
			return
		if page == Page.TELEPORT:
			if event is InputEventMouseButton:
				teleports.mouse(event, _pointer)
			else:
				teleports.point(_pointer)
			return
		for i in rows().size():
			if box(i).has_point(_pointer):
				chosen = i
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and box(chosen).has_point(_pointer):
			var part := (_pointer.x - _bar(chosen).position.x) / _bar(chosen).size.x
			if rows()[chosen] in ["volume", "brightness"]:
				if part > -0.1:
					_set_bar(clampf(roundf(part * STEPS) / STEPS, 0.0, 1.0))
			else:
				_press(rows()[chosen])
	elif event is InputEventKey and event.pressed:
		_key(event)


func _key(event: InputEventKey) -> void:
	if page == Page.CAREER and event.physical_keycode != KEY_F11:
		careers.key(event.physical_keycode, event.is_echo())
		return
	if page == Page.NOTES and event.physical_keycode != KEY_F11:
		notes.key(event.physical_keycode, event.is_echo())
		return
	if page == Page.TELEPORT and event.physical_keycode != KEY_F11:
		teleports.key(event.physical_keycode, event.is_echo())
		return
	var row: String = rows()[chosen]
	match event.physical_keycode:
		KEY_UP, KEY_W: chosen = posmod(chosen - 1, rows().size())
		KEY_DOWN, KEY_S: chosen = posmod(chosen + 1, rows().size())
		KEY_LEFT, KEY_A: _nudge(row, -1)
		KEY_RIGHT, KEY_D: _nudge(row, 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE:
			if not event.is_echo():
				_press(row)
		KEY_F11:
			if not event.is_echo():
				Settings.switch_full_screen(_game)
		KEY_ESCAPE:
			if event.is_echo():
				return
			if page != Page.MAIN:
				_go(Page.MAIN)
			elif not at_start:
				close()


func _nudge(row: String, by: int) -> void:
	if row in ["volume", "brightness"]:
		_set_bar(clampf(roundf(share(row) * STEPS + by) / STEPS, 0.0, 1.0))
	elif row == "map":
		_next_map(by)
	elif row in ["full", "calm", "minimap", "fps", "developer"]:
		_press(row)


## How far a bar is filled.
func share(row: String) -> float:
	return Settings.volume if row == "volume" else inverse_lerp(Settings.BRIGHTNESS.x, Settings.BRIGHTNESS.y, Settings.brightness)


func _set_bar(to: float) -> void:
	if rows()[chosen] == "volume":
		Settings.volume = to
	else:
		Settings.brightness = lerpf(Settings.BRIGHTNESS.x, Settings.BRIGHTNESS.y, to)
	_changed()


func _changed() -> void:
	Settings.keep()
	Settings.use(_game)


## The game goes on from there. The one that was played until now is kept.
func _load(from: String) -> void:
	var kept := SaveGame.read(from)
	if kept.is_empty():
		_told = "This one cannot be read."
		return
	if not at_start:
		_game.save()
	SaveGame.shelve()
	SaveGame.pending = kept
	_restart()


## A new game with whoever was picked. An older one stays under Load game.
func _begin() -> void:
	begin_as(careers.result())


func begin_as(who: Dictionary) -> void:
	SaveGame.shelve()
	SaveGame.pending = {}
	SaveGame.set_aside()
	Careers.next = who
	_restart()


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func back_to_title() -> void:
	SaveGame.pending = {}
	shown = false
	_restart()


## Which map a new game is played on.
func _next_map(by: int) -> void:
	var ids := _maps.map(func(one: Dictionary) -> String: return one.id)
	GameMap.use_for_new_games(ids[posmod(ids.find(GameMap.next.get("id", "")) + by, ids.size())])


func _teleport(path: String, x: float) -> void:
	if _game.teleport(path, x):
		close()
	else:
		teleports.told = "Not now."


func _press(row: String) -> void:
	if row.begins_with("save_"):
		_load(_saves[row.trim_prefix("save_").to_int()].file)
		return
	match row:
		"load": _go(Page.LOAD)
		"teleport": _go(Page.TELEPORT)
		"save":
			var done := _game.save() and SaveGame.shelve()
			_go(Page.MAIN)
			_told = "Saved." if done else "Not now."
		"title":
			_game.save()
			back_to_title()
		"continue":
			if at_start:
				SaveGame.pending = SaveGame.read()
				_restart()
			else:
				close()
		"new": _go(Page.CAREER)
		"map": _next_map(1)
		"maker":
			if not at_start:
				_game.save()
			MapEditor.enter(get_tree())
		"resume_maker": MapEditor.come_back(get_tree())
		"settings": _go(Page.SETTINGS)
		"keys": _go(Page.KEYS)
		"notes": _go(Page.NOTES)
		"back": _go(Page.MAIN)
		"quit":
			if not at_start:
				_game.save()
			get_tree().quit()
		"full": Settings.switch_full_screen(_game)
		"calm":
			Settings.calm = not Settings.calm
			_changed()
		"minimap":
			Settings.minimap = not Settings.minimap
			_changed()
		"fps":
			Settings.fps = not Settings.fps
			_changed()
		"developer":
			Settings.developer_keys = not Settings.developer_keys
			_changed()


## Written whenever the game is handed over.
static func _version() -> String:
	return FileAccess.get_file_as_string("res://version.txt").strip_edges()


func _bar(i: int) -> Rect2:
	return Rect2(box(i).position + Vector2(106, 6), Vector2(78, 4))


func _draw() -> void:
	var whole := size / scale
	draw_rect(Rect2(Vector2.ZERO, whole), Color(0.02, 0.025, 0.035, 0.62))
	if page in [Page.CAREER, Page.NOTES, Page.TELEPORT]:
		draw_rect(Rect2(Vector2.ZERO, whole), BagScreen.FILL)
		return
	draw_rect(Rect2(LEFT - 14.0, 0, _wide(), whole.y), BagScreen.FILL)
	if at_start and page == Page.MAIN:
		_write(Vector2(LEFT, TOP - 58.0), TITLE, BagScreen.INK, TITLE_SIZE)
	if page == Page.MAIN: # so that one can tell whether an update arrived
		_write(Vector2(LEFT, whole.y - 14.0), "Version " + _version(), BagScreen.DIM)
		if _is_rough:
			_write(Vector2(LEFT + PatchNotes.wide_of("Version " + _version() + "  "), whole.y - 14.0), PatchNotes.ROUGH, PatchNotes.ROUGH_INK)
	var head: Array = _head()
	_write(Vector2(LEFT, TOP - 34.0), head[0], BagScreen.INK)
	_write(Vector2(LEFT, TOP - 20.0), head[1], BagScreen.DIM)
	draw_rect(Rect2(LEFT, TOP - 9.0, _wide() - 28.0, 1), BagScreen.LINE)
	if page == Page.KEYS:
		for i in KEYS.size():
			var at := Vector2(LEFT + (i / key_rows) * 200.0, TOP + 9.0 + (i % key_rows) * 15.0)
			_write(at, KEYS[i][0], BagScreen.INK)
			_write(at + Vector2(68, 0), KEYS[i][1], BagScreen.DIM)
	for i in rows().size():
		var row: String = rows()[i]
		var at := box(i)
		if i == chosen:
			draw_rect(at, Color(BagScreen.LINE, 0.45))
			draw_rect(Rect2(at.position, Vector2(2, at.size.y)), BagScreen.INK)
		_write(at.position + Vector2(8, 11), words(row), BagScreen.INK if i == chosen else BagScreen.DIM)
		if row.begins_with("save_"):
			_write(at.position + Vector2(230, 11), _saves[i].since, BagScreen.DIM)
		if row in ["volume", "brightness"]:
			draw_rect(_bar(i), BagScreen.LINE)
			draw_rect(Rect2(_bar(i).position, Vector2(roundf(_bar(i).size.x * share(row)), 4)), BagScreen.INK)
		elif row in ["full", "calm", "minimap", "fps", "developer"]:
			var on: bool = {"full": Settings.is_full(), "calm": Settings.calm, "minimap": Settings.minimap, "fps": Settings.fps, "developer": Settings.developer_keys}[row]
			_write(at.position + Vector2(168, 11), "On" if on else "Off", BagScreen.INK if on else BagScreen.DIM)


func _wide() -> float:
	match page:
		Page.KEYS: return 420.0
		Page.LOAD: return SAVE_WIDE + 28.0
	return maxf(WIDE, 210.0 if at_start else WIDE) + 28.0


## Two lines above the choices.
func _head() -> Array:
	match page:
		Page.SETTINGS: return ["Settings", ""]
		Page.KEYS: return ["Keys", ""]
		Page.LOAD: return ["Load game", _told if _told else ("The game you play now is kept." if _saves else "Nothing saved yet.")]
	if at_start:
		return ["Day %d,  %s" % [_old.day, _clock(_old.hour)], _place(_old.place)] if _old else ["Floor 25", "The lift is out of order."]
	var day := "Day %d,  %s" % [_game.clock.day, _clock(_game.clock.hour)]
	if _told:
		return [day, _told]
	return [day, "Quitting does not save now." if _game.is_seized() else "Quitting saves the game."]


func _write(at: Vector2, what: String, color: Color, tall := 10) -> void:
	draw_string(BagScreen.FONT, at + Vector2.ONE * tall / 10.0, what, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Color(0, 0, 0, 0.6))
	draw_string(BagScreen.FONT, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)
