class_name MapThings
extends VBoxContainer
## The palette: everything that can stand in a place, by kind and by name. Click one, then click where it goes.

const CELL := Vector2(64, 58)
const OWN := "own"
const RECENT := 12

static var category := "living"
static var recent: Array = []

var editor: MapEditor
var _search := LineEdit.new()
var _kinds := Button.new()
var _grid := HFlowContainer.new()
var _drawn := {}


func _init(whose: MapEditor) -> void:
	editor = whose
	_kinds = MapLook.button("", _pick_kind, "Which things are shown")
	MapLook.wide(_kinds)
	add_child(_kinds)
	_search.placeholder_text = "Search everything"
	_search.clear_button_enabled = false
	_search.text_changed.connect(func(_words: String) -> void: fill())
	add_child(_search)
	add_child(MapLook.scroll(_grid))
	fill()


func _pick_kind() -> void:
	var from := [{label = "Used last", value = "recent"}, {label = "My own pictures", value = OWN, note = str(editor.map.pictures.size())}]
	for one: Dictionary in MapCatalogue.categories():
		from.append({label = one.label, value = one.id, note = str(MapCatalogue.pieces(one.id).size())})
	editor.asks.pick("Things", from, func(id: String) -> void:
		category = id
		_search.text = ""
		fill())


func fill() -> void:
	MapLook.empty(_grid)
	var wanted := _search.text.strip_edges()
	var label := "Everything" if wanted else {"recent": "Used last", OWN: "My own pictures"}.get(category, "") as String
	if label == "":
		for one: Dictionary in MapCatalogue.categories():
			if one.id == category:
				label = one.label
	_kinds.text = label + "  v"
	if category == OWN and not wanted:
		_grid.add_child(MapLook.button("Bring in a picture", editor.bring_picture, "A PNG file. You can also drop it onto the window."))
		for called: String in editor.map.pictures:
			_grid.add_child(_cell("own:" + called, called, GameMap.own_picture(called)))
		return
	var all: Array = recent.map(MapCatalogue.piece) if category == "recent" and not wanted else MapCatalogue.pieces("" if wanted else category, wanted)
	for one: Dictionary in all:
		if one:
			_grid.add_child(_cell(one.id, one.label, null))


func _cell(id: String, words: String, picture: Texture2D) -> Control:
	var one := Button.new()
	one.custom_minimum_size = CELL
	one.tooltip_text = words
	one.focus_mode = Control.FOCUS_NONE
	one.pressed.connect(func() -> void: editor.hold(id))
	one.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and id.begins_with("own:"):
			editor.drop_picture(id.trim_prefix("own:")))
	one.draw.connect(func() -> void:
		var shown := picture if picture else MapCatalogue.picture(id) # only drawn once it is on the screen
		if shown:
			var room := CELL - Vector2(8, 18)
			var by := minf(minf(room.x / shown.get_width(), room.y / shown.get_height()), 2.0)
			var wide := (shown.get_size() * by).floor()
			one.draw_texture_rect(shown, Rect2(((CELL.x - wide.x) / 2.0), 3.0 + (room.y - wide.y) / 2.0, wide.x, wide.y), false)
		var short := MapLook.plain(words)
		while BagScreen.FONT.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > CELL.x - 6.0:
			short = short.left(-1)
		one.draw_string(BagScreen.FONT, Vector2(3, CELL.y - 5.0), short, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MapLook.INK))
	return one


static func used(id: String) -> void:
	recent.erase(id)
	recent.push_front(id)
	recent = recent.slice(0, RECENT)
